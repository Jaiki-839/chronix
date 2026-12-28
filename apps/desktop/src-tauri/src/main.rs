#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

use std::sync::Mutex;

use chronix_config::{ChronixConfig, ConfigStore, WidgetAppearance, WidgetInstance, WidgetKind, WidgetPosition};
use chronix_core::{official_widget_catalog, ChronixCore, WidgetTypeDescriptor};
use std::path::PathBuf;
use std::process::Command;
use tauri::State;

fn resolve_chronix_native_binary() -> Option<PathBuf> {
    let candidates = [
        PathBuf::from("../../../dist/Chronix.app/Contents/MacOS/Chronix"),
        PathBuf::from("../../dist/Chronix.app/Contents/MacOS/Chronix"),
        PathBuf::from("dist/Chronix.app/Contents/MacOS/Chronix"),
    ];
    for c in candidates {
        if c.exists() {
            return Some(c);
        }
    }
    None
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
