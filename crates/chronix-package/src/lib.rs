use chronix_sdk::{UpdateCadence, WidgetPermission, SDK_API_VERSION};
use semver::{Version, VersionReq};
use serde::{Deserialize, Serialize};
use thiserror::Error;

pub const PACKAGE_FORMAT_VERSION: u32 = 1;
pub const PACKAGE_EXTENSION: &str = "chronix";

#[derive(Debug, Error)]
pub enum PackageError {
    #[error("JSON manifest error: {0}")]
    Json(#[from] serde_json::Error),
    #[error("Unsupported package format version {found} (supported: {expected})")]
    UnsupportedFormat { found: u32, expected: u32 },
    #[error("Invalid package identifier '{0}': use reverse-DNS lowercase ASCII")]
    InvalidId(String),
    #[error("Invalid semver '{0}'")]
    InvalidSemver(String),
    #[error("Incompatible Chronix runtime requirement '{req}' for SDK {runtime}")]
    IncompatibleRuntime { req: String, runtime: String },
    #[error("Invalid update cadence: interval must be >= 1000 ms to protect battery life")]
    UnsafePollingInterval,
    #[error("Package contains disallowed executable entry point '{0}'; v1 supports declarative widgets only")]
    ExecutableEntryDisallowed(String),
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ChronixPackageManifest {
    pub format_version: u32,
    pub id: String,
    pub name: String,
    pub version: String,
    pub author: String,
    pub license: String,
    pub description: String,
    pub chronix_version: String,
    pub kind: PackageKind,
    pub permissions: Vec<WidgetPermission>,
    pub update_cadence: UpdateCadence,
    pub entrypoint: String,
    #[serde(default)]
    pub assets: Vec<String>,
    #[serde(default)]
    pub tags: Vec<String>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum PackageKind {
    Widget,
    Theme,
    Layout,
}

pub fn validate_manifest(manifest: &ChronixPackageManifest) -> Result<(), PackageError> {
    if manifest.format_version != PACKAGE_FORMAT_VERSION {
        return Err(PackageError::UnsupportedFormat {
            found: manifest.format_version,
            expected: PACKAGE_FORMAT_VERSION,
        });
    }

    if !is_valid_package_id(&manifest.id) {
        return Err(PackageError::InvalidId(manifest.id.clone()));
    }

    Version::parse(&manifest.version)
        .map_err(|_| PackageError::InvalidSemver(manifest.version.clone()))?;

    let req = VersionReq::parse(&manifest.chronix_version)
        .map_err(|_| PackageError::InvalidSemver(manifest.chronix_version.clone()))?;
    let runtime = Version::parse(SDK_API_VERSION).unwrap();
    if !req.matches(&runtime) {
        return Err(PackageError::IncompatibleRuntime {
            req: manifest.chronix_version.clone(),
            runtime: SDK_API_VERSION.to_string(),
        });
    }

    if let UpdateCadence::Interval { milliseconds } = manifest.update_cadence {
        if milliseconds < 1000 {
            return Err(PackageError::UnsafePollingInterval);
        }
    }

    let lower = manifest.entrypoint.to_lowercase();
    if !(lower.ends_with(".json") || lower.ends_with(".toml")) {
        return Err(PackageError::ExecutableEntryDisallowed(
            manifest.entrypoint.clone(),
        ));
    }

    Ok(())
}

fn is_valid_package_id(id: &str) -> bool {
    !id.is_empty()
        && id.contains('.')
        && id
            .chars()
            .all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == '.' || c == '-')
        && !id.starts_with('.')
        && !id.ends_with('.')
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn accepts_declarative_manifest() {
        let manifest = ChronixPackageManifest {
            format_version: 1,
            id: "dev.chronix.clock".into(),
            name: "Minimal Clock".into(),
            version: "0.1.0".into(),
            author: "Chronix Contributors".into(),
            license: "MIT".into(),
            description: "Official desktop clock widget".into(),
            chronix_version: ">=0.1.0, <1.0.0".into(),
            kind: PackageKind::Widget,
            permissions: vec![WidgetPermission::SystemTime],
            update_cadence: UpdateCadence::WallClockAligned {
                include_seconds: false,
            },
            entrypoint: "widget.json".into(),
            assets: vec![],
            tags: vec!["clock".into(), "minimal".into()],
        };
        assert!(validate_manifest(&manifest).is_ok());
    }

    #[test]
    fn rejects_executable_entrypoint() {
        let manifest = ChronixPackageManifest {
            format_version: 1,
            id: "com.untrusted.script".into(),
            name: "Unsafe".into(),
            version: "0.1.0".into(),
            author: "Someone".into(),
            license: "MIT".into(),
            description: "Attempted native dylib".into(),
            chronix_version: ">=0.1.0".into(),
            kind: PackageKind::Widget,
            permissions: vec![],
            update_cadence: UpdateCadence::OnConfigChange,
            entrypoint: "plugin.dylib".into(),
            assets: vec![],
            tags: vec![],
        };
        assert!(matches!(
            validate_manifest(&manifest),
            Err(PackageError::ExecutableEntryDisallowed(_))
        ));
    }
}
