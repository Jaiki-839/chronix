import Foundation

public typealias ChronixNativeEventCallback = @convention(c) (UnsafePointer<CChar>?) -> Void

private var registeredCallback: ChronixNativeEventCallback?

private func runOnMainSync<T>(_ work: () -> T) -> T {
    if Thread.isMainThread {
        return work()
    }
    return DispatchQueue.main.sync(execute: work)
}

private func allocateCString(_ string: String) -> UnsafeMutablePointer<CChar>? {
    return strdup(string)
}

@_cdecl("chronix_native_init")
public func chronix_native_init() -> Int32 {
    runOnMainSync {
        NativeEngine.shared.start { event in
            guard let cb = registeredCallback,
                  let json = NativeEngine.shared.encodeEvent(event) else { return }
            json.withCString { cStr in
                cb(cStr)
            }
        }
        return 0
    }
}

@_cdecl("chronix_native_set_event_callback")
public func chronix_native_set_event_callback(_ callback: ChronixNativeEventCallback?) {
    registeredCallback = callback
}

@_cdecl("chronix_native_upsert_widget")
public func chronix_native_upsert_widget(_ widgetJson: UnsafePointer<CChar>?) -> Int32 {
    guard let widgetJson = widgetJson else { return -1 }
    let str = String(cString: widgetJson)
    guard let data = str.data(using: .utf8) else { return -1 }
    guard let widget = try? JSONDecoder().decode(WidgetInstance.self, from: data) else {
        return -2
    }
    return runOnMainSync {
        NativeEngine.shared.upsertWidget(widget)
        return 0
    }
}

@_cdecl("chronix_native_remove_widget")
public func chronix_native_remove_widget(_ widgetId: UnsafePointer<CChar>?) -> Int32 {
    guard let widgetId = widgetId else { return -1 }
    let id = String(cString: widgetId)
    return runOnMainSync {
        _ = NativeEngine.shared.removeWidget(id: id)
        return 0
    }
}

@_cdecl("chronix_native_set_visible")
public func chronix_native_set_visible(_ widgetId: UnsafePointer<CChar>?, _ visible: Bool) -> Int32 {
    guard let widgetId = widgetId else { return -1 }
    let id = String(cString: widgetId)
    return runOnMainSync {
        NativeEngine.shared.setVisible(id: id, visible: visible) ? 0 : -3
    }
}

@_cdecl("chronix_native_set_click_through")
public func chronix_native_set_click_through(_ widgetId: UnsafePointer<CChar>?, _ enabled: Bool) -> Int32 {
    guard let widgetId = widgetId else { return -1 }
    let id = String(cString: widgetId)
    return runOnMainSync {
        NativeEngine.shared.setClickThrough(id: id, enabled: enabled) ? 0 : -3
    }
}

@_cdecl("chronix_native_list_displays_json")
public func chronix_native_list_displays_json() -> UnsafeMutablePointer<CChar>? {
    let json: String = runOnMainSync {
        let displays = DisplayManager.connectedDisplays()
        guard let data = try? JSONEncoder().encode(displays),
              let str = String(data: data, encoding: .utf8) else {
            return "[]"
        }
        return str
    }
    return allocateCString(json)
}

@_cdecl("chronix_native_list_fonts_json")
public func chronix_native_list_fonts_json() -> UnsafeMutablePointer<CChar>? {
    let json: String = runOnMainSync {
        let fonts = DisplayManager.installedFontFamilies()
        guard let data = try? JSONEncoder().encode(fonts),
              let str = String(data: data, encoding: .utf8) else {
            return "[]"
        }
        return str
    }
    return allocateCString(json)
}

@_cdecl("chronix_native_sample_wallpaper_palette_json")
public func chronix_native_sample_wallpaper_palette_json() -> UnsafeMutablePointer<CChar>? {
    let json: String = runOnMainSync {
        let palette = WallpaperPaletteSampler.sample()
        guard let data = try? JSONEncoder().encode(palette),
              let str = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return str
    }
    return allocateCString(json)
}

@_cdecl("chronix_native_sample_metrics_json")
public func chronix_native_sample_metrics_json() -> UnsafeMutablePointer<CChar>? {
    let metrics = SystemMetricsCollector.shared.sample()
    guard let data = try? JSONEncoder().encode(metrics),
          let str = String(data: data, encoding: .utf8) else {
        return nil
    }
    return allocateCString(str)
}

@_cdecl("chronix_native_free_string")
public func chronix_native_free_string(_ ptr: UnsafeMutablePointer<CChar>?) {
    if let ptr = ptr {
        free(ptr)
    }
}

@_cdecl("chronix_native_shutdown")
public func chronix_native_shutdown() {
    runOnMainSync {
        NativeEngine.shared.shutdown()
    }
}
