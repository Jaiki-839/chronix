pub mod ffi;
pub mod scheduler;

use chronix_config::{WidgetInstance, WidgetPosition};
use thiserror::Error;

#[derive(Debug, Error)]
pub enum EngineError {
    #[error("Native bridge error code {0}")]
    NativeError(i32),
    #[error("Serialization error: {0}")]
    Serialization(#[from] serde_json::Error),
    #[error("Invalid C string")]
    InvalidCString,
    #[error("Native macOS backend is unavailable on this platform/build")]
    UnsupportedPlatform,
}

#[derive(Debug, Clone)]
pub struct DisplayInfo {
    pub id: String,
    pub name: String,
    pub is_primary: bool,
    pub width: f64,
    pub height: f64,
    pub scale_factor: f64,
}

/// Abstract window backend so engine logic stays cleanly testable off-screen or without AppKit.
pub trait NativeWindowBackend: Send + Sync {
    fn initialize(&self) -> Result<(), EngineError>;
    fn upsert_widget(&self, widget: &WidgetInstance) -> Result<(), EngineError>;
    fn remove_widget(&self, widget_id: &str) -> Result<(), EngineError>;
    fn set_visible(&self, widget_id: &str, visible: bool) -> Result<(), EngineError>;
    fn set_click_through(&self, widget_id: &str, enabled: bool) -> Result<(), EngineError>;
    fn clamp_position(&self, pos: &WidgetPosition, display_w: f64, display_h: f64) -> WidgetPosition {
        let w = pos.width.clamp(120.0, display_w.max(120.0));
        let h = pos.height.clamp(64.0, display_h.max(64.0));
        let x = pos.x.clamp(0.0, (display_w - w).max(0.0));
        let y = pos.y.clamp(0.0, (display_h - h).max(0.0));
        WidgetPosition {
            display_id: pos.display_id.clone(),
            x,
            y,
            width: w,
            height: h,
        }
    }
    fn shutdown(&self);
}

#[derive(Default)]
pub struct NoopBackend;

impl NativeWindowBackend for NoopBackend {
    fn initialize(&self) -> Result<(), EngineError> {
        Ok(())
    }

    fn upsert_widget(&self, _widget: &WidgetInstance) -> Result<(), EngineError> {
        Ok(())
    }

    fn remove_widget(&self, _widget_id: &str) -> Result<(), EngineError> {
        Ok(())
    }

    fn set_visible(&self, _widget_id: &str, _visible: bool) -> Result<(), EngineError> {
        Ok(())
    }

    fn set_click_through(&self, _widget_id: &str, _enabled: bool) -> Result<(), EngineError> {
        Ok(())
    }

    fn shutdown(&self) {}
}
