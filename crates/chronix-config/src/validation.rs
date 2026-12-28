use std::collections::HashSet;

use crate::schema::ChronixConfig;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ValidationIssue {
    pub field: String,
    pub message: String,
}

pub fn validate_config(config: &ChronixConfig) -> Vec<ValidationIssue> {
    let mut issues = Vec::new();
    let mut seen_ids = HashSet::new();

    for (idx, widget) in config.widgets.iter().enumerate() {
        let prefix = format!("widgets[{idx}]");
        if widget.id.trim().is_empty() {
            issues.push(ValidationIssue {
                field: format!("{prefix}.id"),
                message: "Widget ID must not be empty".into(),
            });
        } else if !seen_ids.insert(widget.id.clone()) {
            issues.push(ValidationIssue {
                field: format!("{prefix}.id"),
                message: format!("Duplicate widget ID '{}'", widget.id),
            });
        }

        if widget.position.width < 120.0 || widget.position.height < 64.0 {
            issues.push(ValidationIssue {
                field: format!("{prefix}.position"),
                message: "Widget dimensions must be at least 120x64".into(),
            });
        }

        if !(0.0..=1.0).contains(&widget.appearance.opacity) {
            issues.push(ValidationIssue {
                field: format!("{prefix}.appearance.opacity"),
                message: "Opacity must be between 0.0 and 1.0".into(),
            });
        }

        if !(0.0..=1.0).contains(&widget.appearance.background_opacity) {
            issues.push(ValidationIssue {
                field: format!("{prefix}.appearance.backgroundOpacity"),
                message: "Background opacity must be between 0.0 and 1.0".into(),
            });
        }

        if !is_valid_hex_color(&widget.appearance.text_color) {
            issues.push(ValidationIssue {
                field: format!("{prefix}.appearance.textColor"),
                message: format!("Invalid hex color '{}'", widget.appearance.text_color),
            });
        }

        if widget.appearance.font_size < 12.0 || widget.appearance.font_size > 320.0 {
            issues.push(ValidationIssue {
                field: format!("{prefix}.appearance.fontSize"),
                message: "Font size must be between 12 and 320 pt".into(),
            });
        }
    }

    issues
}

pub fn is_valid_hex_color(value: &str) -> bool {
    let hex = value.strip_prefix('#').unwrap_or(value);
    (hex.len() == 6 || hex.len() == 8) && hex.chars().all(|c| c.is_ascii_hexdigit())
}
