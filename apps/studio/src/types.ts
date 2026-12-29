export type WidgetKind =
  | "clock"
  | "date"
  | "calendar"
  | "weather"
  | "cpu"
  | "ram"
  | "storage"
  | "battery"
  | "network"
  | "countdown"
  | "custom_text";

export type WindowLayerMode = "wallpaper" | "desktop" | "floating";
export type SpacesMode = "all_spaces" | "active_space";
export type TextHorizontalAlignment = "leading" | "center" | "trailing";
export type FontWeightToken =
  | "ultralight"
  | "thin"
  | "light"
  | "regular"
  | "medium"
  | "semibold"
  | "bold"
  | "heavy"
  | "black";
export type TypographyStylePreset = "minimal" | "editorial" | "technical" | "display";
export type BlurMaterialToken = "none" | "under_window" | "hud_window" | "popover" | "sidebar";
export type WidgetAnimationPreset =
  | "none"
  | "float"
  | "breathe"
  | "pulse_glow"
  | "shimmer"
  | "tilt_drift"
  | "spring_fade"
  | "sway";
export type ClockMode = "digital" | "analog" | "hybrid";
export type ClockSkinStyle =
  | "standard"
  | "mond"
  | "anurati"
  | "elegance"
  | "simple_clean"
  | "neon_horizon"
  | "horizon_split"
  | "orbit_minimal"
  | "chrono_editorial"
  | "glass_dock";

export interface WallpaperPalette {
  textColor: string;
  secondaryColor: string;
  accentColor: string;
  backgroundColor: string;
  borderColor: string;
  luminance: number;
  isLightWallpaper: boolean;
  sourcePath?: string | null;
  sampledSuccessfully: boolean;
}

export interface SystemMetricsSnapshot {
  cpuPercent: number;
  cpuCores: number;
  ramUsedBytes: number;
  ramTotalBytes: number;
  ramPercent: number;
  storageFreeBytes: number;
  storageTotalBytes: number;
  storageUsedPercent: number;
  batteryPercent: number | null;
  batteryCharging: boolean;
  batteryPresent: boolean;
  networkRxBytesPerSec: number;
  networkTxBytesPerSec: number;
  timestampEpoch: number;
}

export interface WidgetDataConfig {
  customText?: string;
  customSubtitle?: string;
  countdownTitle?: string;
  countdownTarget?: string;
  weatherCity?: string;
  weatherLatitude?: number;
  weatherLongitude?: number;
}

export interface WidgetPosition {
  displayId: string;
  x: number;
  y: number;
  width: number;
  height: number;
}

export interface WidgetInteraction {
  clickThrough: boolean;
  locked: boolean;
  layer: WindowLayerMode;
  spaces: SpacesMode;
}

export interface WidgetAppearance {
  typographyStyle: TypographyStylePreset;
  fontFamily: string;
  fontSize: number;
  dateFontSize: number;
  fontWeight: FontWeightToken;
  textColor: string;
  secondaryColor: string;
  accentColor: string;
  opacity: number;
  backgroundColor: string;
  backgroundOpacity: number;
  borderColor: string;
  borderWidth: number;
  cornerRadius: number;
  alignment: TextHorizontalAlignment;
  padding: number;
  letterSpacing: number;
  lineSpacing: number;
  shadowEnabled: boolean;
  shadowOpacity: number;
  shadowRadius: number;
  blurEnabled: boolean;
  blurMaterial: BlurMaterialToken;
  adaptiveWallpaper?: boolean;
  enable3d?: boolean;
  tiltX?: number;
  tiltY?: number;
  depth3d?: number;
  animation?: WidgetAnimationPreset;
  animationSpeed?: number;
}

export interface ClockSettings {
  mode: ClockMode;
  skinStyle?: ClockSkinStyle;
  use24Hour: boolean;
  showSeconds: boolean;
  showAmPm: boolean;
  showDay: boolean;
  showDate: boolean;
  showTimezone: boolean;
  dateFormat: string;
  timezone: string;
  tabularDigits: boolean;
}

export interface WidgetInstance {
  id: string;
  name: string;
  kind: WidgetKind;
  enabled: boolean;
  position: WidgetPosition;
  interaction: WidgetInteraction;
  appearance: WidgetAppearance;
  clock?: ClockSettings;
  data?: WidgetDataConfig;
}

export type WallpaperMediaType = "video" | "image";
export type WallpaperFitMode = "fill" | "fit" | "stretch";
export type WallpaperAutoChange = "off" | "shuffle" | "day_night";
export type WallpaperEffect =
  | "none"
  | "snow"
  | "rain"
  | "sakura"
  | "fireflies"
  | "stars"
  | "aurora";

export interface WallpaperItem {
  id: string;
  title: string;
  filePath: string;
  thumbnailPath?: string | null;
  mediaType: WallpaperMediaType;
  width: number;
  height: number;
  fileSizeBytes: number;
  durationSeconds: number;
  addedAtEpoch?: number;
}

export interface WallpaperSettings {
  enabled: boolean;
  paused: boolean;
  activeId?: string | null;
  items: WallpaperItem[];
  autoChange: WallpaperAutoChange;
  muted: boolean;
  playbackSpeed: number;
  fitMode: WallpaperFitMode;
  pauseWhenCovered: boolean;
  pauseOnLowBattery: boolean;
  pauseInLowPowerMode: boolean;
  syncLockScreenStill: boolean;
  effect: WallpaperEffect;
  effectIntensity: number;
  parallax3d: boolean;
}

export interface ChronixConfig {
  schemaVersion: number;
  activeThemeId: string;
  launchAtLogin: boolean;
  showMenuBarIcon: boolean;
  widgets: WidgetInstance[];
  wallpaper?: WallpaperSettings;
}

export interface ThemeDefinition {
  schemaVersion: number;
  id: string;
  name: string;
  author: string;
  version: string;
  description: string;
  appearance: WidgetAppearance;
}

export interface WidgetTypeDescriptor {
  kind: WidgetKind;
  displayName: string;
  description: string;
  implementedInPhase: number;
  requiresNetwork: boolean;
  defaultWidth: number;
  defaultHeight: number;
}
