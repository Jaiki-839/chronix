//! C ABI bindings mirroring `native/macos/include/chronix_native.h`.
//!
//! Link `libChronixNative.a` or `libChronixNative.dylib` when compiling with the
//! `native-macos` feature on Apple Silicon macOS.

use std::ffi::{c_char, c_int};

pub type ChronixNativeEventCallback = Option<extern "C" fn(event_json: *const c_char)>;

#[cfg(all(target_os = "macos", feature = "native-macos"))]
extern "C" {
    pub fn chronix_native_init() -> c_int;
    pub fn chronix_native_set_event_callback(callback: ChronixNativeEventCallback);
    pub fn chronix_native_upsert_widget(widget_json: *const c_char) -> c_int;
    pub fn chronix_native_remove_widget(widget_id: *const c_char) -> c_int;
    pub fn chronix_native_set_visible(widget_id: *const c_char, visible: bool) -> c_int;
    pub fn chronix_native_set_click_through(widget_id: *const c_char, enabled: bool) -> c_int;
    pub fn chronix_native_list_displays_json() -> *mut c_char;
    pub fn chronix_native_list_fonts_json() -> *mut c_char;
    pub fn chronix_native_free_string(ptr: *mut c_char);
    pub fn chronix_native_shutdown();
}
