#ifndef CHRONIX_NATIVE_H
#define CHRONIX_NATIVE_H

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/**
 * Callback invoked on state changes originating from native macOS windows
 * (e.g., widget dragged, resized, display topology changed, or visibility toggled).
 *
 * `event_json` is a UTF-8 JSON string owned by the callee for the duration of
 * the callback. Copy it if you need to retain it beyond the call.
 */
typedef void (*ChronixNativeEventCallback)(const char *event_json);

/**
 * Initialize the native AppKit widget engine on the main thread.
 * Returns 0 on success, non-zero error code on failure.
 */
int32_t chronix_native_init(void);

/**
 * Register a callback for native widget/display events. Pass NULL to clear.
 */
void chronix_native_set_event_callback(ChronixNativeEventCallback callback);

/**
 * Create or update a desktop widget window from a UTF-8 JSON WidgetInstance payload.
 * Returns 0 on success, -1 on invalid pointer/UTF-8, -2 on JSON decode error.
 */
int32_t chronix_native_upsert_widget(const char *widget_json);

/**
 * Remove and destroy a desktop widget window by its ID.
 * Returns 0 if removed or not present, -1 on invalid pointer.
 */
int32_t chronix_native_remove_widget(const char *widget_id);

/**
 * Show or hide an existing widget window without destroying it.
 * Returns 0 on success, -1 on invalid pointer, -3 if widget not found.
 */
int32_t chronix_native_set_visible(const char *widget_id, bool visible);

/**
 * Toggle mouse click-through (`ignoresMouseEvents`) on an existing widget window.
 * Returns 0 on success, -1 on invalid pointer, -3 if widget not found.
 */
int32_t chronix_native_set_click_through(const char *widget_id, bool enabled);

/**
 * Return a newly allocated UTF-8 JSON array of connected displays with UUIDs and bounds.
 * Caller must release the returned pointer using `chronix_native_free_string`.
 */
char *chronix_native_list_displays_json(void);

/**
 * Return a newly allocated UTF-8 JSON array of installed macOS font family names.
 * Caller must release the returned pointer using `chronix_native_free_string`.
 */
char *chronix_native_list_fonts_json(void);

/**
 * Sample the active macOS desktop wallpaper and return an adaptive color palette JSON object.
 * Caller must release the returned pointer using `chronix_native_free_string`.
 */
char *chronix_native_sample_wallpaper_palette_json(void);

/**
 * Sample real macOS system metrics (CPU, RAM, Storage, Battery, Network) as JSON.
 * Caller must release the returned pointer using `chronix_native_free_string`.
 */
char *chronix_native_sample_metrics_json(void);

/**
 * Release a string previously allocated and returned by ChronixNative.
 */
void chronix_native_free_string(char *ptr);

/**
 * Close all widget windows, release timers and observers, and reset engine state.
 */
void chronix_native_shutdown(void);

#ifdef __cplusplus
}
#endif

#endif /* CHRONIX_NATIVE_H */
