use std::collections::HashMap;

use chronix_config::{
    ChronixConfig, ClockSettings, ConfigError, ConfigStore, WidgetAppearance, WidgetInstance,
    WidgetKind, WidgetPosition,
};
use serde::{Deserialize, Serialize};
use thiserror::Error;
use uuid::Uuid;

#[derive(Debug, Error)]
pub enum CoreError {
    #[error("Widget not found: {0}")]
    WidgetNotFound(String),
    #[error("Widget already exists: {0}")]
    DuplicateWidget(String),
    #[error("Configuration error: {0}")]
    Config(#[from] ConfigError),
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(tag = "type", rename_all = "snake_case")]
pub enum CoreEvent {
    WidgetAdded { widget_id: String },
    WidgetUpdated { widget_id: String },
    WidgetRemoved { widget_id: String },
    WidgetVisibilityChanged { widget_id: String, enabled: bool },
    WidgetGeometryChanged { widget_id: String, position: WidgetPosition },
    ThemeApplied { theme_id: String },
    ConfigSaved,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct WidgetTypeDescriptor {
    pub kind: WidgetKind,
    pub display_name: String,
    pub description: String,
    pub implemented_in_phase: u8,
    pub requires_network: bool,
    pub default_width: f64,
    pub default_height: f64,
}

pub fn official_widget_catalog() -> Vec<WidgetTypeDescriptor> {
    vec![
        WidgetTypeDescriptor {
            kind: WidgetKind::Clock,
            display_name: "Clock".into(),
            description: "Live digital, analog, and hybrid desktop clock with custom typography, timezone, and wall-clock aligned scheduling.".into(),
            implemented_in_phase: 1,
            requires_network: false,
            default_width: 440.0,
            default_height: 196.0,
        },
        WidgetTypeDescriptor {
            kind: WidgetKind::Date,
            display_name: "Date".into(),
            description: "Minimal day, date, month, and year readout.".into(),
            implemented_in_phase: 3,
            requires_network: false,
            default_width: 300.0,
            default_height: 110.0,
        },
        WidgetTypeDescriptor {
            kind: WidgetKind::Calendar,
            display_name: "Calendar".into(),
            description: "Compact monthly calendar with current day highlight.".into(),
            implemented_in_phase: 3,
            requires_network: false,
            default_width: 280.0,
            default_height: 240.0,
        },
        WidgetTypeDescriptor {
            kind: WidgetKind::Weather,
            display_name: "Weather".into(),
            description: "Local conditions with graceful offline handling.".into(),
            implemented_in_phase: 3,
            requires_network: true,
            default_width: 280.0,
            default_height: 150.0,
        },
        WidgetTypeDescriptor {
            kind: WidgetKind::Cpu,
            display_name: "CPU Monitor".into(),
            description: "Real macOS Mach host processor utilization.".into(),
            implemented_in_phase: 3,
            requires_network: false,
            default_width: 240.0,
            default_height: 120.0,
        },
        WidgetTypeDescriptor {
            kind: WidgetKind::Ram,
            display_name: "RAM Monitor".into(),
            description: "Real macOS unified memory pressure and usage.".into(),
            implemented_in_phase: 3,
            requires_network: false,
            default_width: 240.0,
            default_height: 120.0,
        },
        WidgetTypeDescriptor {
            kind: WidgetKind::Storage,
            display_name: "Storage Monitor".into(),
            description: "Real APFS disk capacity and free space.".into(),
            implemented_in_phase: 3,
            requires_network: false,
            default_width: 240.0,
            default_height: 120.0,
        },
        WidgetTypeDescriptor {
            kind: WidgetKind::Battery,
            display_name: "Battery Monitor".into(),
            description: "Real IOKit power source level and charging state.".into(),
            implemented_in_phase: 3,
            requires_network: false,
            default_width: 220.0,
            default_height: 110.0,
        },
        WidgetTypeDescriptor {
            kind: WidgetKind::Network,
            display_name: "Network Monitor".into(),
            description: "Real interface throughput via getifaddrs.".into(),
            implemented_in_phase: 3,
            requires_network: false,
            default_width: 260.0,
            default_height: 120.0,
        },
        WidgetTypeDescriptor {
            kind: WidgetKind::Countdown,
            display_name: "Countdown".into(),
            description: "Target date and event countdown timer.".into(),
            implemented_in_phase: 3,
            requires_network: false,
            default_width: 300.0,
            default_height: 140.0,
        },
        WidgetTypeDescriptor {
            kind: WidgetKind::CustomText,
            display_name: "Custom Text".into(),
            description: "User-authored typography label or motto.".into(),
            implemented_in_phase: 3,
            requires_network: false,
            default_width: 360.0,
            default_height: 100.0,
        },
    ]
}

pub struct ChronixCore {
    config: ChronixConfig,
    store: Option<ConfigStore>,
    index: HashMap<String, usize>,
}

impl ChronixCore {
    pub fn new(config: ChronixConfig) -> Self {
        let mut core = Self {
            config,
            store: None,
            index: HashMap::new(),
        };
        core.rebuild_index();
        core
    }

    pub fn from_store(store: ConfigStore) -> Result<Self, CoreError> {
        let config = store.load_or_create()?;
        let mut core = Self {
            config,
            store: Some(store),
            index: HashMap::new(),
        };
        core.rebuild_index();
        Ok(core)
    }

    pub fn config(&self) -> &ChronixConfig {
        &self.config
    }

    pub fn widgets(&self) -> &[WidgetInstance] {
        &self.config.widgets
    }

    pub fn get_widget(&self, id: &str) -> Option<&WidgetInstance> {
        self.index.get(id).and_then(|&i| self.config.widgets.get(i))
    }

    pub fn add_clock_widget(&mut self, name: impl Into<String>) -> Result<WidgetInstance, CoreError> {
        self.add_widget_by_kind(WidgetKind::Clock, name)
    }

    pub fn add_widget_by_kind(&mut self, kind: WidgetKind, name: impl Into<String>) -> Result<WidgetInstance, CoreError> {
        let short = &Uuid::new_v4().to_string()[..8];
        let prefix = match kind {
            WidgetKind::Clock => "clock",
            WidgetKind::Date => "date",
            WidgetKind::Calendar => "calendar",
            WidgetKind::Weather => "weather",
            WidgetKind::Cpu => "cpu",
            WidgetKind::Ram => "ram",
            WidgetKind::Storage => "storage",
            WidgetKind::Battery => "battery",
            WidgetKind::Network => "network",
            WidgetKind::Countdown => "countdown",
            WidgetKind::CustomText => "text",
        };
        let mut widget = WidgetInstance::default_for_kind(format!("{prefix}-{short}"), name, kind);
        let offset = ((self.config.widgets.len() % 6) as f64) * 38.0;
        widget.position.x = 72.0 + offset;
        widget.position.y = 72.0 + offset;
        self.add_widget(widget.clone())?;
        Ok(widget)
    }

    pub fn add_widget(&mut self, widget: WidgetInstance) -> Result<(), CoreError> {
        if self.index.contains_key(&widget.id) {
            return Err(CoreError::DuplicateWidget(widget.id));
        }
        self.config.widgets.push(widget);
        self.rebuild_index();
        self.persist()
    }

    pub fn upsert_widget(&mut self, widget: WidgetInstance) -> Result<(), CoreError> {
        if let Some(&idx) = self.index.get(&widget.id) {
            self.config.widgets[idx] = widget;
        } else {
            self.config.widgets.push(widget);
            self.rebuild_index();
        }
        self.persist()
    }

    pub fn remove_widget(&mut self, id: &str) -> Result<WidgetInstance, CoreError> {
        let idx = *self
            .index
            .get(id)
            .ok_or_else(|| CoreError::WidgetNotFound(id.to_string()))?;
        let removed = self.config.widgets.remove(idx);
        self.rebuild_index();
        self.persist()?;
        Ok(removed)
    }

    pub fn update_position(&mut self, id: &str, position: WidgetPosition) -> Result<(), CoreError> {
        let idx = *self
            .index
            .get(id)
            .ok_or_else(|| CoreError::WidgetNotFound(id.to_string()))?;
        self.config.widgets[idx].position = position;
        self.persist()
    }

    pub fn update_appearance(&mut self, id: &str, appearance: WidgetAppearance) -> Result<(), CoreError> {
        let idx = *self
            .index
            .get(id)
            .ok_or_else(|| CoreError::WidgetNotFound(id.to_string()))?;
        self.config.widgets[idx].appearance = appearance;
        self.persist()
    }

    pub fn update_clock(&mut self, id: &str, clock: ClockSettings) -> Result<(), CoreError> {
        let idx = *self
            .index
            .get(id)
            .ok_or_else(|| CoreError::WidgetNotFound(id.to_string()))?;
        self.config.widgets[idx].clock = Some(clock);
        self.persist()
    }

    pub fn set_enabled(&mut self, id: &str, enabled: bool) -> Result<(), CoreError> {
        let idx = *self
            .index
            .get(id)
            .ok_or_else(|| CoreError::WidgetNotFound(id.to_string()))?;
        self.config.widgets[idx].enabled = enabled;
        self.persist()
    }

    pub fn set_click_through(&mut self, id: &str, click_through: bool) -> Result<(), CoreError> {
        let idx = *self
            .index
            .get(id)
            .ok_or_else(|| CoreError::WidgetNotFound(id.to_string()))?;
        self.config.widgets[idx].interaction.click_through = click_through;
        self.persist()
    }

    pub fn apply_theme_to_all(&mut self, theme_id: impl Into<String>, appearance: WidgetAppearance) -> Result<(), CoreError> {
        self.config.active_theme_id = theme_id.into();
        for widget in &mut self.config.widgets {
            widget.appearance = appearance.clone();
        }
        self.persist()
    }

    pub fn update_wallpaper(&mut self, wallpaper: chronix_config::WallpaperSettings) -> Result<(), CoreError> {
        self.config.wallpaper = wallpaper;
        self.persist()
    }

    pub fn reload_from_store(&mut self) -> Result<(), CoreError> {
        if let Some(store) = &self.store {
            self.config = store.load_or_create()?;
            self.rebuild_index();
        }
        Ok(())
    }

    fn persist(&self) -> Result<(), CoreError> {
        if let Some(store) = &self.store {
            store.save(&self.config)?;
        }
        Ok(())
    }

    fn rebuild_index(&mut self) {
        self.index.clear();
        for (i, widget) in self.config.widgets.iter().enumerate() {
            self.index.insert(widget.id.clone(), i);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn lifecycle_add_update_remove() {
        let mut core = ChronixCore::new(ChronixConfig::default());
        assert_eq!(core.widgets().len(), 1);
        let added = core.add_clock_widget("Tokyo Clock").unwrap();
        assert_eq!(core.widgets().len(), 2);
        core.set_click_through(&added.id, true).unwrap();
        assert!(core.get_widget(&added.id).unwrap().interaction.click_through);
        core.remove_widget(&added.id).unwrap();
        assert_eq!(core.widgets().len(), 1);
    }
}
