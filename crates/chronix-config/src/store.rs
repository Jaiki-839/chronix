use std::fs;
use std::io::Write;
use std::path::{Path, PathBuf};

use thiserror::Error;
use uuid::Uuid;

use crate::schema::{ChronixConfig, CONFIG_SCHEMA_VERSION};
use crate::validation::{validate_config, ValidationIssue};

#[derive(Debug, Error)]
pub enum ConfigError {
    #[error("I/O error: {0}")]
    Io(#[from] std::io::Error),
    #[error("JSON serialization error: {0}")]
    Json(#[from] serde_json::Error),
    #[error("TOML serialization error: {0}")]
    TomlDe(#[from] toml::de::Error),
    #[error("TOML encode error: {0}")]
    TomlSer(#[from] toml::ser::Error),
    #[error("Unsupported config schema version {found} (expected {expected})")]
    UnsupportedSchema { found: u32, expected: u32 },
    #[error("Config validation failed: {0:?}")]
    Validation(Vec<ValidationIssue>),
}

#[derive(Debug, Clone)]
pub struct ConfigStore {
    path: PathBuf,
}

impl ConfigStore {
    pub fn new(path: impl Into<PathBuf>) -> Self {
        Self { path: path.into() }
    }

    pub fn default_path() -> PathBuf {
        let base = dirs::data_dir()
            .or_else(dirs::config_dir)
            .unwrap_or_else(|| PathBuf::from("."));
        base.join("Chronix").join("config.json")
    }

    pub fn default_store() -> Self {
        Self::new(Self::default_path())
    }

    pub fn path(&self) -> &Path {
        &self.path
    }

    pub fn load_or_create(&self) -> Result<ChronixConfig, ConfigError> {
        if !self.path.exists() {
            let defaults = ChronixConfig::default();
            self.save(&defaults)?;
            return Ok(defaults);
        }
        self.load()
    }

    pub fn load(&self) -> Result<ChronixConfig, ConfigError> {
        let raw = fs::read_to_string(&self.path)?;
        let config: ChronixConfig = match self.path.extension().and_then(|s| s.to_str()) {
            Some("toml") => toml::from_str(&raw)?,
            _ => serde_json::from_str(&raw)?,
        };
        if config.schema_version != CONFIG_SCHEMA_VERSION {
            return Err(ConfigError::UnsupportedSchema {
                found: config.schema_version,
                expected: CONFIG_SCHEMA_VERSION,
            });
        }
        let issues = validate_config(&config);
        if !issues.is_empty() {
            return Err(ConfigError::Validation(issues));
        }
        Ok(config)
    }

    /// Atomic write: write temp sibling file, sync_all, and rename into place.
    pub fn save(&self, config: &ChronixConfig) -> Result<(), ConfigError> {
        if config.schema_version != CONFIG_SCHEMA_VERSION {
            return Err(ConfigError::UnsupportedSchema {
                found: config.schema_version,
                expected: CONFIG_SCHEMA_VERSION,
            });
        }
        let issues = validate_config(config);
        if !issues.is_empty() {
            return Err(ConfigError::Validation(issues));
        }

        if let Some(parent) = self.path.parent() {
            fs::create_dir_all(parent)?;
        }

        let payload = match self.path.extension().and_then(|s| s.to_str()) {
            Some("toml") => toml::to_string_pretty(config)?,
            _ => serde_json::to_string_pretty(config)?,
        };

        let tmp_name = format!(
            ".{}.{}.tmp",
            self.path
                .file_name()
                .and_then(|n| n.to_str())
                .unwrap_or("config.json"),
            Uuid::new_v4()
        );
        let tmp_path = self
            .path
            .parent()
            .unwrap_or_else(|| Path::new("."))
            .join(tmp_name);

        let mut file = fs::File::create(&tmp_path)?;
        file.write_all(payload.as_bytes())?;
        file.sync_all()?;
        drop(file);

        fs::rename(&tmp_path, &self.path)?;
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn json_round_trip_matches_swift_schema() {
        let dir = std::env::temp_dir().join(format!("chronix-cfg-{}", Uuid::new_v4()));
        let path = dir.join("config.json");
        let store = ConfigStore::new(&path);

        let cfg = ChronixConfig::default();
        store.save(&cfg).expect("save should succeed");
        let loaded = store.load().expect("load should succeed");
        assert_eq!(loaded, cfg);

        let raw = fs::read_to_string(&path).unwrap();
        assert!(raw.contains("\"schemaVersion\": 1"));
        assert!(raw.contains("\"use24Hour\": true"));
        let _ = fs::remove_dir_all(&dir);
    }

    #[test]
    fn toml_round_trip() {
        let dir = std::env::temp_dir().join(format!("chronix-cfg-toml-{}", Uuid::new_v4()));
        let path = dir.join("config.toml");
        let store = ConfigStore::new(&path);

        let cfg = ChronixConfig::default();
        store.save(&cfg).expect("toml save should succeed");
        let loaded = store.load().expect("toml load should succeed");
        assert_eq!(loaded, cfg);
        let _ = fs::remove_dir_all(&dir);
    }
}
