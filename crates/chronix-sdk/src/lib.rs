use chronix_config::{WidgetAppearance, WidgetKind};
use serde::{Deserialize, Serialize};

pub const SDK_API_VERSION: &str = "0.1.0";

/// Fine-grained capabilities a declarative widget package may request.
/// Untrusted widgets are never granted unrestricted native execution.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum WidgetPermission {
    SystemTime,
    SystemCpu,
    SystemMemory,
    SystemStorage,
    SystemBattery,
    SystemNetwork,
    NetworkHttps,
    LocalConfigRead,
}

/// Declarative widget blueprint used by SDK authors and official Phase 3 widgets.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct WidgetBlueprint {
    pub id: String,
    pub name: String,
    pub version: String,
    pub kind: WidgetKind,
    pub author: String,
    pub description: String,
    pub permissions: Vec<WidgetPermission>,
    pub update_cadence: UpdateCadence,
    pub default_width: f64,
    pub default_height: f64,
    pub default_appearance: WidgetAppearance,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "mode", rename_all = "snake_case")]
pub enum UpdateCadence {
    /// Event-driven or wall-clock aligned (e.g., clock second/minute boundaries).
    WallClockAligned { include_seconds: bool },
    /// Fixed interval in milliseconds (minimum 1000 ms enforced for battery efficiency).
    Interval { milliseconds: u64 },
    /// Static until configuration changes.
    OnConfigChange,
}
