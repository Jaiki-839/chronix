import { ChronixConfig, SystemMetricsSnapshot, WallpaperPalette, WallpaperSettings, WidgetAppearance, WidgetInstance, WidgetKind, WidgetTypeDescriptor } from "./types";

export const DEFAULT_WALLPAPER_SETTINGS: WallpaperSettings = {
  enabled: false,
  paused: false,
  activeId: null,
  items: [],
  autoChange: "off",
  muted: true,
  playbackSpeed: 1.0,
  fitMode: "fill",
  pauseWhenCovered: true,
  pauseOnLowBattery: true,
  pauseInLowPowerMode: true,
  syncLockScreenStill: true,
  effect: "none",
  effectIntensity: 0.55,
  parallax3d: false,
};

export const DEFAULT_CONFIG: ChronixConfig = {
  schemaVersion: 1,
  activeThemeId: "obsidian-glass",
  launchAtLogin: false,
  showMenuBarIcon: true,
  widgets: [
    {
      id: "clock-primary",
      name: "Desktop Clock",
      kind: "clock",
      enabled: true,
      position: { displayId: "primary", x: 72, y: 72, width: 440, height: 196 },
      interaction: { clickThrough: false, locked: false, layer: "desktop", spaces: "all_spaces" },
      appearance: {
        typographyStyle: "minimal",
        fontFamily: "SF Pro Display",
        fontSize: 88,
        dateFontSize: 18,
        fontWeight: "light",
        textColor: "#F5F7FA",
        secondaryColor: "#A9B2C3",
        accentColor: "#7DD3FC",
        opacity: 0.96,
        backgroundColor: "#0E1117",
        backgroundOpacity: 0,
        borderColor: "#FFFFFF",
        borderWidth: 0,
        cornerRadius: 22,
        alignment: "leading",
        padding: 20,
        letterSpacing: -1.5,
        lineSpacing: 6,
        shadowEnabled: true,
        shadowOpacity: 0.42,
        shadowRadius: 14,
        blurEnabled: false,
        blurMaterial: "hud_window",
      },
      clock: {
        mode: "digital",
        skinStyle: "mond",
        use24Hour: false,
        showSeconds: false,
        showAmPm: true,
        showDay: true,
        showDate: true,
        showTimezone: false,
        dateFormat: "d MMMM, yyyy.",
        timezone: "system",
        tabularDigits: true,
      },
    },
  ],
};

export function isTauriRuntime(): boolean {
  return typeof window !== "undefined" && "__TAURI_INTERNALS__" in window;
}

async function invokeTauri<T>(cmd: string, args?: Record<string, unknown>): Promise<T> {
  const { invoke } = await import("@tauri-apps/api/core");
  return invoke<T>(cmd, args);
}

export const chronixApi = {
  async getConfig(): Promise<ChronixConfig> {
    if (!isTauriRuntime()) return DEFAULT_CONFIG;
    return invokeTauri<ChronixConfig>("get_config");
  },
  async getConfigPath(): Promise<string> {
    if (!isTauriRuntime()) return "~/Library/Application Support/Chronix/config.json";
    return invokeTauri<string>("get_config_path");
  },
  async getCatalog(): Promise<WidgetTypeDescriptor[]> {
    if (!isTauriRuntime()) {
      return [
        {
          kind: "clock",
          displayName: "Clock",
          description: "Live digital, analog, and hybrid desktop clock with timezone and wall-clock aligned scheduling.",
          implementedInPhase: 1,
          requiresNetwork: false,
          defaultWidth: 440,
          defaultHeight: 196,
        },
        { kind: "date", displayName: "Date", description: "Minimal day, date, month, and year readout.", implementedInPhase: 3, requiresNetwork: false, defaultWidth: 300, defaultHeight: 110 },
        { kind: "calendar", displayName: "Calendar", description: "Compact monthly calendar with active day indicator.", implementedInPhase: 3, requiresNetwork: false, defaultWidth: 280, defaultHeight: 240 },
        { kind: "weather", displayName: "Weather", description: "Local conditions with graceful offline handling.", implementedInPhase: 3, requiresNetwork: true, defaultWidth: 280, defaultHeight: 150 },
        { kind: "cpu", displayName: "CPU Monitor", description: "Real Mach host_processor_info utilization.", implementedInPhase: 3, requiresNetwork: false, defaultWidth: 240, defaultHeight: 120 },
        { kind: "ram", displayName: "RAM Monitor", description: "Real unified memory statistics via vm_statistics64.", implementedInPhase: 3, requiresNetwork: false, defaultWidth: 240, defaultHeight: 120 },
        { kind: "storage", displayName: "Storage Monitor", description: "Real APFS disk volume capacity.", implementedInPhase: 3, requiresNetwork: false, defaultWidth: 240, defaultHeight: 120 },
        { kind: "battery", displayName: "Battery Monitor", description: "Real IOKit power source level and charge state.", implementedInPhase: 3, requiresNetwork: false, defaultWidth: 220, defaultHeight: 110 },
        { kind: "network", displayName: "Network Monitor", description: "Real interface throughput via getifaddrs.", implementedInPhase: 3, requiresNetwork: false, defaultWidth: 260, defaultHeight: 120 },
        { kind: "countdown", displayName: "Countdown", description: "Target date and event countdown.", implementedInPhase: 3, requiresNetwork: false, defaultWidth: 300, defaultHeight: 140 },
        { kind: "custom_text", displayName: "Custom Text", description: "User-authored typography label.", implementedInPhase: 3, requiresNetwork: false, defaultWidth: 360, defaultHeight: 100 },
      ];
    }
    return invokeTauri<WidgetTypeDescriptor[]>("get_widget_catalog");
  },
  async upsertWidget(widget: WidgetInstance): Promise<ChronixConfig | null> {
    if (!isTauriRuntime()) return null;
    return invokeTauri<ChronixConfig>("upsert_widget", { widget });
  },
  async addClockWidget(name: string): Promise<ChronixConfig | null> {
    if (!isTauriRuntime()) return null;
    return invokeTauri<ChronixConfig>("add_clock_widget", { name });
  },
  async addWidgetByKind(kind: WidgetKind, name: string): Promise<ChronixConfig | null> {
    if (!isTauriRuntime()) return null;
    return invokeTauri<ChronixConfig>("add_widget_by_kind", { kind, name });
  },
  async sampleWallpaperPalette(): Promise<WallpaperPalette | null> {
    if (!isTauriRuntime()) return null;
    return invokeTauri<WallpaperPalette>("sample_wallpaper_palette");
  },
  async getSystemMetrics(): Promise<SystemMetricsSnapshot | null> {
    if (!isTauriRuntime()) return null;
    return invokeTauri<SystemMetricsSnapshot>("get_system_metrics");
  },
  async removeWidget(widgetId: string): Promise<ChronixConfig | null> {
    if (!isTauriRuntime()) return null;
    return invokeTauri<ChronixConfig>("remove_widget", { widgetId });
  },
  async setEnabled(widgetId: string, enabled: boolean): Promise<ChronixConfig | null> {
    if (!isTauriRuntime()) return null;
    return invokeTauri<ChronixConfig>("set_widget_enabled", { widgetId, enabled });
  },
  async setClickThrough(widgetId: string, clickThrough: boolean): Promise<ChronixConfig | null> {
    if (!isTauriRuntime()) return null;
    return invokeTauri<ChronixConfig>("set_widget_click_through", { widgetId, clickThrough });
  },
  async applyTheme(themeId: string, appearance: WidgetAppearance): Promise<ChronixConfig | null> {
    if (!isTauriRuntime()) return null;
    return invokeTauri<ChronixConfig>("apply_theme", { themeId, appearance });
  },
  async reloadConfig(): Promise<ChronixConfig | null> {
    if (!isTauriRuntime()) return null;
    return invokeTauri<ChronixConfig>("reload_config");
  },
  async pickWallpaperFiles(): Promise<string[]> {
    if (!isTauriRuntime()) return [];
    return invokeTauri<string[]>("pick_wallpaper_files");
  },
  async importWallpaper(sourcePath: string): Promise<ChronixConfig | null> {
    if (!isTauriRuntime()) return null;
    return invokeTauri<ChronixConfig>("import_wallpaper", { sourcePath });
  },
  async removeWallpaper(id: string): Promise<ChronixConfig | null> {
    if (!isTauriRuntime()) return null;
    return invokeTauri<ChronixConfig>("remove_wallpaper", { id });
  },
  async updateWallpaperSettings(wallpaper: WallpaperSettings): Promise<ChronixConfig | null> {
    if (!isTauriRuntime()) return null;
    return invokeTauri<ChronixConfig>("update_wallpaper_settings", { wallpaper });
  },
  async readThumbnailDataUrl(path: string): Promise<string | null> {
    if (!isTauriRuntime()) return null;
    return invokeTauri<string>("read_thumbnail_data_url", { path });
  },
  async syncLockScreenStill(filePath: string): Promise<boolean> {
    if (!isTauriRuntime()) return false;
    return invokeTauri<boolean>("sync_lock_screen_still", { filePath });
  },
  async getRuntimeStatus(): Promise<{ nativeAppRunning: boolean; screenSaverInstalled: boolean } | null> {
    if (!isTauriRuntime()) return null;
    return invokeTauri<{ nativeAppRunning: boolean; screenSaverInstalled: boolean }>("get_runtime_status");
  },
  async installLockScreenSaver(): Promise<string | null> {
    if (!isTauriRuntime()) return null;
    return invokeTauri<string>("install_lock_screen_saver");
  },
  async openLockScreenSettings(): Promise<void> {
    if (!isTauriRuntime()) return;
    await invokeTauri<void>("open_lock_screen_settings");
  },
};
