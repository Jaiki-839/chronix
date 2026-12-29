#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

use std::sync::Mutex;

use chronix_config::{ChronixConfig, ConfigStore, WallpaperItem, WallpaperSettings, WidgetAppearance, WidgetInstance, WidgetKind, WidgetPosition};
use chronix_core::{official_widget_catalog, ChronixCore, WidgetTypeDescriptor};
use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;
use tauri::State;

fn wallpaper_storage_dir() -> PathBuf {
    let base = dirs_wallpaper_base();
    base.join("Chronix").join("Wallpapers")
}

fn dirs_wallpaper_base() -> PathBuf {
    if let Ok(home) = std::env::var("HOME") {
        PathBuf::from(home).join("Library").join("Application Support")
    } else {
        PathBuf::from(".")
    }
}

fn base64_encode(input: &[u8]) -> String {
    const TABLE: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    let mut out = String::with_capacity((input.len() + 2) / 3 * 4);
    for chunk in input.chunks(3) {
        let b0 = chunk[0] as u32;
        let b1 = if chunk.len() > 1 { chunk[1] as u32 } else { 0 };
        let b2 = if chunk.len() > 2 { chunk[2] as u32 } else { 0 };
        let n = (b0 << 16) | (b1 << 8) | b2;
        out.push(TABLE[((n >> 18) & 63) as usize] as char);
        out.push(TABLE[((n >> 12) & 63) as usize] as char);
        if chunk.len() > 1 {
            out.push(TABLE[((n >> 6) & 63) as usize] as char);
        } else {
            out.push('=');
        }
        if chunk.len() > 2 {
            out.push(TABLE[(n & 63) as usize] as char);
        } else {
            out.push('=');
        }
    }
    out
}

#[tauri::command]
fn pick_wallpaper_files() -> Result<Vec<String>, String> {
    let bin = resolve_chronix_native_binary()
        .ok_or_else(|| "dist/Chronix.app not found; run npm run native:build first.".to_string())?;
    let output = Command::new(bin)
        .arg("--pick-wallpaper")
        .output()
        .map_err(|e| format!("Failed to open file picker: {e}"))?;
    if !output.status.success() {
        return Err(String::from_utf8_lossy(&output.stderr).into_owned());
    }
    serde_json::from_slice(&output.stdout).map_err(|e| format!("Invalid picker response: {e}"))
}

#[tauri::command]
fn import_wallpaper(source_path: String, state: State<'_, AppState>) -> Result<ChronixConfig, String> {
    let bin = resolve_chronix_native_binary()
        .ok_or_else(|| "dist/Chronix.app not found; run npm run native:build first.".to_string())?;
    let output = Command::new(bin)
        .arg("--import-wallpaper")
        .arg(&source_path)
        .output()
        .map_err(|e| format!("Failed to import wallpaper: {e}"))?;
    if !output.status.success() {
        return Err(String::from_utf8_lossy(&output.stderr).trim().to_string());
    }
    let item: WallpaperItem = serde_json::from_slice(&output.stdout)
        .map_err(|e| format!("Invalid wallpaper metadata: {e}"))?;

    let mut core = state.core.lock().map_err(|e| e.to_string())?;
    let mut wp = core.config().wallpaper.clone();
    let item_id = item.id.clone();
    wp.items.insert(0, item);
    wp.active_id = Some(item_id);
    wp.enabled = true;
    wp.paused = false;
    core.update_wallpaper(wp).map_err(|e| e.to_string())?;
    Ok(core.config().clone())
}

#[tauri::command]
fn remove_wallpaper(id: String, state: State<'_, AppState>) -> Result<ChronixConfig, String> {
    let mut core = state.core.lock().map_err(|e| e.to_string())?;
    let mut wp = core.config().wallpaper.clone();
    if let Some(pos) = wp.items.iter().position(|w| w.id == id) {
        let removed = wp.items.remove(pos);
        let _ = fs::remove_file(&removed.file_path);
        if let Some(thumb) = removed.thumbnail_path {
            let _ = fs::remove_file(thumb);
        }
    }
    if wp.active_id.as_deref() == Some(&id) {
        wp.active_id = wp.items.first().map(|w| w.id.clone());
        if wp.active_id.is_none() {
            wp.enabled = false;
        }
    }
    core.update_wallpaper(wp).map_err(|e| e.to_string())?;
    Ok(core.config().clone())
}

#[tauri::command]
fn update_wallpaper_settings(
    wallpaper: WallpaperSettings,
    state: State<'_, AppState>,
) -> Result<ChronixConfig, String> {
    let mut core = state.core.lock().map_err(|e| e.to_string())?;
    core.update_wallpaper(wallpaper).map_err(|e| e.to_string())?;
    Ok(core.config().clone())
}

#[tauri::command]
fn read_thumbnail_data_url(path: String) -> Result<String, String> {
    let root = wallpaper_storage_dir();
    let target = Path::new(&path);
    let canon_root = root.canonicalize().unwrap_or(root);
    let canon_target = target.canonicalize().map_err(|e| e.to_string())?;
    if !canon_target.starts_with(&canon_root) {
        return Err("Access denied outside Chronix wallpaper storage".to_string());
    }
    let bytes = fs::read(canon_target).map_err(|e| e.to_string())?;
    let mime = match target.extension().and_then(|s| s.to_str()).map(|s| s.to_lowercase()).as_deref() {
        Some("png") => "image/png",
        Some("webp") => "image/webp",
        _ => "image/jpeg",
    };
    Ok(format!("data:{mime};base64,{}", base64_encode(&bytes)))
}

#[tauri::command]
fn sync_lock_screen_still(file_path: String) -> Result<bool, String> {
    let bin = resolve_chronix_native_binary()
        .ok_or_else(|| "dist/Chronix.app not found".to_string())?;
    let output = Command::new(bin)
        .arg("--sync-lockscreen")
        .arg(&file_path)
        .output()
        .map_err(|e| format!("Failed to sync Lock Screen still: {e}"))?;
    Ok(output.status.success())
}

fn resolve_saver_bundle() -> Option<PathBuf> {
    let mut candidates = vec![
        PathBuf::from("../../../dist/ChronixLive.saver"),
        PathBuf::from("../../dist/ChronixLive.saver"),
        PathBuf::from("dist/ChronixLive.saver"),
    ];
    if let Ok(exe) = std::env::current_exe() {
        if let Some(macos_dir) = exe.parent() {
            let contents = macos_dir.parent().unwrap_or(macos_dir);
            candidates.insert(0, contents.join("Resources/ChronixLive.saver"));
        }
    }
    candidates.into_iter().find(|c| c.exists())
}

fn installed_saver_path() -> PathBuf {
    if let Ok(home) = std::env::var("HOME") {
        PathBuf::from(home).join("Library").join("Screen Savers").join("ChronixLive.saver")
    } else {
        PathBuf::from("ChronixLive.saver")
    }
}

fn copy_dir_recursive(src: &Path, dst: &Path) -> std::io::Result<()> {
    fs::create_dir_all(dst)?;
    for entry in fs::read_dir(src)? {
        let entry = entry?;
        let target = dst.join(entry.file_name());
        if entry.file_type()?.is_dir() {
            copy_dir_recursive(&entry.path(), &target)?;
        } else {
            fs::copy(entry.path(), target)?;
        }
    }
    Ok(())
}

#[tauri::command]
fn get_runtime_status() -> serde_json::Value {
    let native_running = Command::new("pgrep")
        .args(["-f", "Chronix.app/Contents/MacOS/Chronix"])
        .output()
        .map(|o| o.status.success())
        .unwrap_or(false);
    let saver_installed = installed_saver_path().exists();
    serde_json::json!({
        "nativeAppRunning": native_running,
        "screenSaverInstalled": saver_installed
    })
}

#[tauri::command]
fn install_lock_screen_saver(state: State<'_, AppState>) -> Result<String, String> {
    let src = resolve_saver_bundle()
        .ok_or_else(|| "dist/ChronixLive.saver not found; run scripts/build-screensaver.sh first.".to_string())?;
    let dst = installed_saver_path();
    if dst.exists() {
        let _ = fs::remove_dir_all(&dst);
    }
    copy_dir_recursive(&src, &dst).map_err(|e| format!("Failed to install Screen Saver: {e}"))?;

    // Embed the current active wallpaper inside Contents/Resources so legacyScreenSaver
    // can ALWAYS read and play the 4K video inside macOS's sandbox.
    if let Ok(core) = state.core.lock() {
        let wp = &core.config().wallpaper;
        let active = wp
            .active_id
            .as_deref()
            .and_then(|id| wp.items.iter().find(|i| i.id == id))
            .or_else(|| wp.items.first());
        if let Some(item) = active {
            let res_dir = dst.join("Contents").join("Resources");
            let _ = fs::create_dir_all(&res_dir);
            if let Ok(entries) = fs::read_dir(&res_dir) {
                for entry in entries.flatten() {
                    let name = entry.file_name().to_string_lossy().to_string();
                    if name.starts_with("active.") || name == "meta.json" {
                        let _ = fs::remove_file(entry.path());
                    }
                }
            }
            let ext = Path::new(&item.file_path)
                .extension()
                .and_then(|e| e.to_str())
                .unwrap_or("mp4")
                .to_lowercase();
            let dest_name = format!("active.{ext}");
            let dest_file = res_dir.join(&dest_name);
            let _ = fs::copy(&item.file_path, &dest_file);
            let meta = serde_json::json!({
                "mediaType": item.media_type,
                "fileName": dest_name,
                "playbackSpeed": wp.playback_speed,
                "fitMode": wp.fit_mode,
            });
            let _ = fs::write(res_dir.join("meta.json"), serde_json::to_string_pretty(&meta).unwrap_or_default());
        }
    }

    let _ = Command::new("codesign")
        .args(["--force", "--deep", "--sign", "-"])
        .arg(&dst)
        .output();
    let _ = Command::new("killall").arg("legacyScreenSaver").output();
    let _ = Command::new("open")
        .arg("x-apple.systempreferences:com.apple.ScreenSaver-Settings.extension")
        .spawn();
    Ok(dst.display().to_string())
}

#[tauri::command]
fn open_lock_screen_settings() -> Result<(), String> {
    Command::new("open")
        .arg("x-apple.systempreferences:com.apple.Wallpaper-Settings.extension")
        .spawn()
        .map_err(|e| format!("Failed to open macOS Wallpaper Settings: {e}"))?;
    Ok(())
}

fn resolve_chronix_native_binary() -> Option<PathBuf> {
    let mut candidates = vec![
        PathBuf::from("/Applications/Chronix.app/Contents/MacOS/Chronix"),
        PathBuf::from("../../../dist/Chronix.app/Contents/MacOS/Chronix"),
        PathBuf::from("../../dist/Chronix.app/Contents/MacOS/Chronix"),
        PathBuf::from("dist/Chronix.app/Contents/MacOS/Chronix"),
    ];
    if let Ok(exe) = std::env::current_exe() {
        if let Some(macos_dir) = exe.parent() {
            let contents = macos_dir.parent().unwrap_or(macos_dir);
            candidates.insert(0, contents.join("Resources/Chronix.app/Contents/MacOS/Chronix"));
        }
    }
    candidates.into_iter().find(|c| c.exists())
}

#[tauri::command]
fn sample_wallpaper_palette() -> Result<serde_json::Value, String> {
    let bin = resolve_chronix_native_binary()
        .ok_or_else(|| "dist/Chronix.app not found; run npm run native:build first.".to_string())?;
    let output = Command::new(bin)
        .arg("--sample-wallpaper")
        .output()
        .map_err(|e| format!("Failed to invoke Chronix native helper: {e}"))?;
    if !output.status.success() {
        return Err(String::from_utf8_lossy(&output.stderr).into_owned());
    }
    serde_json::from_slice(&output.stdout).map_err(|e| format!("Invalid palette JSON: {e}"))
}

#[tauri::command]
fn get_system_metrics() -> Result<serde_json::Value, String> {
    let bin = resolve_chronix_native_binary()
        .ok_or_else(|| "dist/Chronix.app not found; run npm run native:build first.".to_string())?;
    let output = Command::new(bin)
        .arg("--sample-metrics")
        .output()
        .map_err(|e| format!("Failed to invoke Chronix native helper: {e}"))?;
    if !output.status.success() {
        return Err(String::from_utf8_lossy(&output.stderr).into_owned());
    }
    serde_json::from_slice(&output.stdout).map_err(|e| format!("Invalid metrics JSON: {e}"))
}

#[tauri::command]
fn add_widget_by_kind(
    kind: WidgetKind,
    name: String,
    state: State<'_, AppState>,
) -> Result<ChronixConfig, String> {
    let mut core = state.core.lock().map_err(|e| e.to_string())?;
    core.add_widget_by_kind(kind, name).map_err(|e| e.to_string())?;
    Ok(core.config().clone())
}

struct AppState {
    core: Mutex<ChronixCore>,
    config_path: String,
}

#[tauri::command]
fn get_config(state: State<'_, AppState>) -> Result<ChronixConfig, String> {
    let core = state.core.lock().map_err(|e| e.to_string())?;
    Ok(core.config().clone())
}

#[tauri::command]
fn get_config_path(state: State<'_, AppState>) -> String {
    state.config_path.clone()
}

#[tauri::command]
fn get_widget_catalog() -> Vec<WidgetTypeDescriptor> {
    official_widget_catalog()
}

#[tauri::command]
fn upsert_widget(widget: WidgetInstance, state: State<'_, AppState>) -> Result<ChronixConfig, String> {
    let mut core = state.core.lock().map_err(|e| e.to_string())?;
    core.upsert_widget(widget).map_err(|e| e.to_string())?;
    Ok(core.config().clone())
}

#[tauri::command]
fn add_clock_widget(name: String, state: State<'_, AppState>) -> Result<ChronixConfig, String> {
    let mut core = state.core.lock().map_err(|e| e.to_string())?;
    core.add_clock_widget(name).map_err(|e| e.to_string())?;
    Ok(core.config().clone())
}

#[tauri::command]
fn remove_widget(widget_id: String, state: State<'_, AppState>) -> Result<ChronixConfig, String> {
    let mut core = state.core.lock().map_err(|e| e.to_string())?;
    core.remove_widget(&widget_id).map_err(|e| e.to_string())?;
    Ok(core.config().clone())
}

#[tauri::command]
fn set_widget_enabled(
    widget_id: String,
    enabled: bool,
    state: State<'_, AppState>,
) -> Result<ChronixConfig, String> {
    let mut core = state.core.lock().map_err(|e| e.to_string())?;
    core.set_enabled(&widget_id, enabled).map_err(|e| e.to_string())?;
    Ok(core.config().clone())
}

#[tauri::command]
fn set_widget_click_through(
    widget_id: String,
    click_through: bool,
    state: State<'_, AppState>,
) -> Result<ChronixConfig, String> {
    let mut core = state.core.lock().map_err(|e| e.to_string())?;
    core.set_click_through(&widget_id, click_through)
        .map_err(|e| e.to_string())?;
    Ok(core.config().clone())
}

#[tauri::command]
fn update_widget_position(
    widget_id: String,
    position: WidgetPosition,
    state: State<'_, AppState>,
) -> Result<ChronixConfig, String> {
    let mut core = state.core.lock().map_err(|e| e.to_string())?;
    core.update_position(&widget_id, position)
        .map_err(|e| e.to_string())?;
    Ok(core.config().clone())
}

#[tauri::command]
fn apply_theme(
    theme_id: String,
    appearance: WidgetAppearance,
    state: State<'_, AppState>,
) -> Result<ChronixConfig, String> {
    let mut core = state.core.lock().map_err(|e| e.to_string())?;
    core.apply_theme_to_all(theme_id, appearance)
        .map_err(|e| e.to_string())?;
    Ok(core.config().clone())
}

#[tauri::command]
fn reload_config(state: State<'_, AppState>) -> Result<ChronixConfig, String> {
    let mut core = state.core.lock().map_err(|e| e.to_string())?;
    core.reload_from_store().map_err(|e| e.to_string())?;
    Ok(core.config().clone())
}

fn main() {
    let store = ConfigStore::default_store();
    let config_path = store.path().display().to_string();
    let core = ChronixCore::from_store(store)
        .expect("Failed to initialize Chronix configuration store");

    tauri::Builder::default()
        .manage(AppState {
            core: Mutex::new(core),
            config_path,
        })
        .invoke_handler(tauri::generate_handler![
            get_config,
            get_config_path,
            get_widget_catalog,
            upsert_widget,
            add_clock_widget,
            add_widget_by_kind,
            sample_wallpaper_palette,
            get_system_metrics,
            pick_wallpaper_files,
            import_wallpaper,
            remove_wallpaper,
            update_wallpaper_settings,
            read_thumbnail_data_url,
            sync_lock_screen_still,
            get_runtime_status,
            install_lock_screen_saver,
            open_lock_screen_settings,
            remove_widget,
            set_widget_enabled,
            set_widget_click_through,
            update_widget_position,
            apply_theme,
            reload_config,
        ])
        .run(tauri::generate_context!())
        .expect("Error while running Chronix Studio");
}
