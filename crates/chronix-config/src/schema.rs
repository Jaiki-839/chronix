use serde::{Deserialize, Serialize};

pub const CONFIG_SCHEMA_VERSION: u32 = 1;

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ChronixConfig {
    pub schema_version: u32,
    pub active_theme_id: String,
    pub launch_at_login: bool,
    pub show_menu_bar_icon: bool,
    pub widgets: Vec<WidgetInstance>,
    #[serde(default)]
    pub wallpaper: WallpaperSettings,
}

impl Default for ChronixConfig {
    fn default() -> Self {
        Self {
            schema_version: CONFIG_SCHEMA_VERSION,
            active_theme_id: "obsidian-glass".to_string(),
            launch_at_login: false,
            show_menu_bar_icon: true,
            widgets: vec![WidgetInstance::default_clock("clock-primary")],
            wallpaper: WallpaperSettings::default(),
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Default)]
#[serde(rename_all = "snake_case")]
pub enum WallpaperMediaType {
    #[default]
    Video,
    Image,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Default)]
#[serde(rename_all = "snake_case")]
pub enum WallpaperFitMode {
    #[default]
    Fill,
    Fit,
    Stretch,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Default)]
#[serde(rename_all = "snake_case")]
pub enum WallpaperAutoChange {
    #[default]
    Off,
    Shuffle,
    DayNight,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Default)]
#[serde(rename_all = "snake_case")]
pub enum WallpaperEffect {
    #[default]
    None,
    Snow,
    Rain,
    Sakura,
    Fireflies,
    Stars,
    Aurora,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct WallpaperItem {
    pub id: String,
    pub title: String,
    pub file_path: String,
    #[serde(default)]
    pub thumbnail_path: Option<String>,
    pub media_type: WallpaperMediaType,
    pub width: u32,
    pub height: u32,
    pub file_size_bytes: u64,
    pub duration_seconds: f64,
    #[serde(default)]
    pub added_at_epoch: f64,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct WallpaperSettings {
    pub enabled: bool,
    pub paused: bool,
    #[serde(default)]
    pub active_id: Option<String>,
    #[serde(default)]
    pub items: Vec<WallpaperItem>,
    #[serde(default)]
    pub auto_change: WallpaperAutoChange,
    #[serde(default = "default_true")]
    pub muted: bool,
    #[serde(default = "default_one")]
    pub playback_speed: f64,
    #[serde(default)]
    pub fit_mode: WallpaperFitMode,
    #[serde(default = "default_true")]
    pub pause_when_covered: bool,
    #[serde(default = "default_true")]
    pub pause_on_low_battery: bool,
    #[serde(default = "default_true")]
    pub pause_in_low_power_mode: bool,
    #[serde(default = "default_true")]
    pub sync_lock_screen_still: bool,
    #[serde(default)]
    pub effect: WallpaperEffect,
    #[serde(default = "default_half")]
    pub effect_intensity: f64,
    #[serde(default)]
    pub parallax_3d: bool,
}

fn default_true() -> bool {
    true
}

fn default_one() -> f64 {
    1.0
}

fn default_half() -> f64 {
    0.55
}

impl Default for WallpaperSettings {
    fn default() -> Self {
        Self {
            enabled: false,
            paused: false,
            active_id: None,
            items: Vec::new(),
            auto_change: WallpaperAutoChange::Off,
            muted: true,
            playback_speed: 1.0,
            fit_mode: WallpaperFitMode::Fill,
            pause_when_covered: true,
            pause_on_low_battery: true,
            pause_in_low_power_mode: true,
            sync_lock_screen_still: true,
            effect: WallpaperEffect::None,
            effect_intensity: 0.55,
            parallax_3d: false,
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum WidgetKind {
    Clock,
    Date,
    Calendar,
    Weather,
    Cpu,
    Ram,
    Storage,
    Battery,
    Network,
    Countdown,
    CustomText,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum WindowLayerMode {
    Wallpaper,
    Desktop,
    Floating,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum SpacesMode {
    AllSpaces,
    ActiveSpace,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct WidgetPosition {
    pub display_id: String,
    pub x: f64,
    pub y: f64,
    pub width: f64,
    pub height: f64,
}

impl Default for WidgetPosition {
    fn default() -> Self {
        Self {
            display_id: "primary".to_string(),
            x: 72.0,
            y: 72.0,
            width: 440.0,
            height: 196.0,
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct WidgetInteraction {
    pub click_through: bool,
    pub locked: bool,
    pub layer: WindowLayerMode,
    pub spaces: SpacesMode,
}

impl Default for WidgetInteraction {
    fn default() -> Self {
        Self {
            click_through: false,
            locked: false,
            layer: WindowLayerMode::Desktop,
            spaces: SpacesMode::AllSpaces,
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum TextHorizontalAlignment {
    Leading,
    Center,
    Trailing,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum FontWeightToken {
    Ultralight,
    Thin,
    Light,
    Regular,
    Medium,
    Semibold,
    Bold,
    Heavy,
    Black,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum TypographyStylePreset {
    Minimal,
    Editorial,
    Technical,
    Display,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum BlurMaterialToken {
    None,
    UnderWindow,
    HudWindow,
    Popover,
    Sidebar,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Default)]
#[serde(rename_all = "snake_case")]
pub enum WidgetAnimationPreset {
    #[default]
    None,
    Float,
    Breathe,
    PulseGlow,
    Shimmer,
    TiltDrift,
    SpringFade,
    Sway,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct WidgetAppearance {
    pub typography_style: TypographyStylePreset,
    pub font_family: String,
    pub font_size: f64,
    pub date_font_size: f64,
    pub font_weight: FontWeightToken,
    pub text_color: String,
    pub secondary_color: String,
    pub accent_color: String,
    pub opacity: f64,
    pub background_color: String,
    pub background_opacity: f64,
    pub border_color: String,
    pub border_width: f64,
    pub corner_radius: f64,
    pub alignment: TextHorizontalAlignment,
    pub padding: f64,
    pub letter_spacing: f64,
    pub line_spacing: f64,
    pub shadow_enabled: bool,
    pub shadow_opacity: f64,
    pub shadow_radius: f64,
    pub blur_enabled: bool,
    pub blur_material: BlurMaterialToken,
    #[serde(default)]
    pub adaptive_wallpaper: bool,
    #[serde(default)]
    pub enable3d: bool,
    #[serde(default)]
    pub tilt_x: f64,
    #[serde(default)]
    pub tilt_y: f64,
    #[serde(default)]
    pub depth3d: f64,
    #[serde(default)]
    pub animation: WidgetAnimationPreset,
    #[serde(default = "default_animation_speed")]
    pub animation_speed: f64,
}

fn default_animation_speed() -> f64 {
    1.0
}

impl Default for WidgetAppearance {
    fn default() -> Self {
        Self {
            typography_style: TypographyStylePreset::Minimal,
            font_family: "SF Pro Display".to_string(),
            font_size: 88.0,
            date_font_size: 18.0,
            font_weight: FontWeightToken::Light,
            text_color: "#F5F7FA".to_string(),
            secondary_color: "#A9B2C3".to_string(),
            accent_color: "#7DD3FC".to_string(),
            opacity: 0.96,
            background_color: "#0E1117".to_string(),
            background_opacity: 0.0,
            border_color: "#FFFFFF".to_string(),
            border_width: 0.0,
            corner_radius: 22.0,
            alignment: TextHorizontalAlignment::Leading,
            padding: 20.0,
            letter_spacing: -1.5,
            line_spacing: 6.0,
            shadow_enabled: true,
            shadow_opacity: 0.42,
            shadow_radius: 14.0,
            blur_enabled: false,
            blur_material: BlurMaterialToken::HudWindow,
            adaptive_wallpaper: false,
            enable3d: false,
            tilt_x: 0.0,
            tilt_y: 0.0,
            depth3d: 12.0,
            animation: WidgetAnimationPreset::None,
            animation_speed: 1.0,
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum ClockMode {
    Digital,
    Analog,
    Hybrid,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Default)]
#[serde(rename_all = "snake_case")]
pub enum ClockSkinStyle {
    #[default]
    Standard,
    Mond,
    Anurati,
    Elegance,
    SimpleClean,
    NeonHorizon,
    HorizonSplit,
    OrbitMinimal,
    ChronoEditorial,
    GlassDock,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ClockSettings {
    pub mode: ClockMode,
    #[serde(default)]
    pub skin_style: ClockSkinStyle,
    pub use24_hour: bool,
    pub show_seconds: bool,
    pub show_am_pm: bool,
    pub show_day: bool,
    pub show_date: bool,
    pub show_timezone: bool,
    pub date_format: String,
    pub timezone: String,
    pub tabular_digits: bool,
}

impl Default for ClockSettings {
    fn default() -> Self {
        Self {
            mode: ClockMode::Digital,
            skin_style: ClockSkinStyle::Standard,
            use24_hour: true,
            show_seconds: false,
            show_am_pm: true,
            show_day: true,
            show_date: true,
            show_timezone: false,
            date_format: "EEEE, MMMM d, yyyy".to_string(),
            timezone: "system".to_string(),
            tabular_digits: true,
        }
    }
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize, Default)]
#[serde(rename_all = "camelCase")]
pub struct WidgetDataConfig {
    #[serde(skip_serializing_if = "Option::is_none")]
    pub custom_text: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub custom_subtitle: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub countdown_title: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub countdown_target: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub weather_city: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub weather_latitude: Option<f64>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub weather_longitude: Option<f64>,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct WidgetInstance {
    pub id: String,
    pub name: String,
    pub kind: WidgetKind,
    pub enabled: bool,
    pub position: WidgetPosition,
    pub interaction: WidgetInteraction,
    pub appearance: WidgetAppearance,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub clock: Option<ClockSettings>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub data: Option<WidgetDataConfig>,
}

impl WidgetInstance {
    pub fn default_clock(id: impl Into<String>) -> Self {
        Self {
            id: id.into(),
            name: "Desktop Clock".to_string(),
            kind: WidgetKind::Clock,
            enabled: true,
            position: WidgetPosition::default(),
            interaction: WidgetInteraction::default(),
            appearance: WidgetAppearance::default(),
            clock: Some(ClockSettings::default()),
            data: None,
        }
    }

    pub fn default_for_kind(id: impl Into<String>, name: impl Into<String>, kind: WidgetKind) -> Self {
        let mut appearance = WidgetAppearance::default();
        let (width, height, clock, data) = match kind {
            WidgetKind::Clock => (440.0, 196.0, Some(ClockSettings::default()), None),
            WidgetKind::Date => {
                appearance.font_size = 42.0;
                appearance.date_font_size = 15.0;
                (300.0, 120.0, Some(ClockSettings::default()), None)
            }
            WidgetKind::Calendar => {
                appearance.background_opacity = 0.28;
                appearance.border_width = 1.0;
                appearance.blur_enabled = true;
                (290.0, 270.0, Some(ClockSettings::default()), None)
            }
            WidgetKind::Weather => {
                appearance.background_opacity = 0.26;
                appearance.border_width = 1.0;
                appearance.blur_enabled = true;
                (
                    290.0,
                    150.0,
                    None,
                    Some(WidgetDataConfig {
                        weather_city: Some("San Francisco".into()),
                        weather_latitude: Some(37.7749),
                        weather_longitude: Some(-122.4194),
                        ..Default::default()
                    }),
                )
            }
            WidgetKind::Cpu | WidgetKind::Ram | WidgetKind::Storage | WidgetKind::Battery | WidgetKind::Network => {
                appearance.background_opacity = 0.30;
                appearance.border_width = 1.0;
                appearance.blur_enabled = true;
                appearance.corner_radius = 16.0;
                (260.0, 132.0, None, None)
            }
            WidgetKind::Countdown => {
                appearance.background_opacity = 0.24;
                appearance.border_width = 1.0;
                appearance.blur_enabled = true;
                (
                    320.0,
                    148.0,
                    None,
                    Some(WidgetDataConfig {
                        countdown_title: Some("New Year".into()),
                        countdown_target: Some("2027-01-01T00:00:00Z".into()),
                        ..Default::default()
                    }),
                )
            }
            WidgetKind::CustomText => (
                360.0,
                110.0,
                None,
                Some(WidgetDataConfig {
                    custom_text: Some("Your desktop. Your rules.".into()),
                    custom_subtitle: Some("CHRONIX".into()),
                    ..Default::default()
                }),
            ),
        };
        Self {
            id: id.into(),
            name: name.into(),
            kind,
            enabled: true,
            position: WidgetPosition {
                display_id: "primary".to_string(),
                x: 84.0,
                y: 84.0,
                width,
                height,
            },
            interaction: WidgetInteraction::default(),
            appearance,
            clock,
            data,
        }
    }
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ThemeDefinition {
    pub schema_version: u32,
    pub id: String,
    pub name: String,
    pub author: String,
    pub version: String,
    pub description: String,
    pub appearance: WidgetAppearance,
}
