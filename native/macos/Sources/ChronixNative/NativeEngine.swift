import AppKit
import Foundation

public final class NativeEngine {
    public static let shared = NativeEngine()

    private var windows: [String: DesktopWidgetWindow] = [:]
    private var screenObserver: NSObjectProtocol?
    private let encoder = JSONEncoder()
    private var eventHandler: ((NativeWidgetEvent) -> Void)?

    public init() {}

    public func start(eventHandler: ((NativeWidgetEvent) -> Void)? = nil) {
        self.eventHandler = eventHandler
        if screenObserver == nil {
            screenObserver = NotificationCenter.default.addObserver(
                forName: NSApplication.didChangeScreenParametersNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                self?.handleDisplayChange()
            }
        }
    }

    public func sync(widgets: [WidgetInstance]) {
        let desiredIds = Set(widgets.map { $0.id })
        let existingIds = Set(windows.keys)

        // Remove stale windows
        for removedId in existingIds.subtracting(desiredIds) {
            removeWidget(id: removedId)
        }

        // Upsert current widgets
        for widget in widgets {
            upsertWidget(widget)
        }
    }

    public func upsertWidget(_ widget: WidgetInstance) {
        if let existing = windows[widget.id] {
            existing.apply(widget: widget, updateFrame: true)
        } else {
            let win = DesktopWidgetWindow(widget: widget) { [weak self] widgetId, position, reason in
                self?.emit(NativeWidgetEvent(
                    type: reason == "resized" ? "widget.resized" : "widget.moved",
                    widgetId: widgetId,
                    displayId: position.displayId,
                    x: position.x,
                    y: position.y,
                    width: position.width,
                    height: position.height
                ))
            }
            windows[widget.id] = win
        }
    }

    @discardableResult
    public func removeWidget(id: String) -> Bool {
        guard let window = windows.removeValue(forKey: id) else { return false }
        window.shutdown()
        return true
    }

    @discardableResult
    public func setVisible(id: String, visible: Bool) -> Bool {
        guard let window = windows[id] else { return false }
        window.setVisible(visible)
        return true
    }

    @discardableResult
    public func setClickThrough(id: String, enabled: Bool) -> Bool {
        guard let window = windows[id] else { return false }
        window.setClickThrough(enabled)
        return true
    }

    public func activeWindowCount() -> Int {
        windows.count
    }

    public func setEventHandler(_ handler: ((NativeWidgetEvent) -> Void)?) {
        eventHandler = handler
    }

    public func shutdown() {
        for (_, window) in windows {
            window.shutdown()
        }
        windows.removeAll()
        if let observer = screenObserver {
            NotificationCenter.default.removeObserver(observer)
            screenObserver = nil
        }
    }

    private func handleDisplayChange() {
        for (_, window) in windows {
            window.clampToConnectedDisplays()
        }
        emit(NativeWidgetEvent(type: "displays.changed", message: "Connected displays updated"))
    }

    private func emit(_ event: NativeWidgetEvent) {
        eventHandler?(event)
    }

    func encodeEvent(_ event: NativeWidgetEvent) -> String? {
        guard let data = try? encoder.encode(event) else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
