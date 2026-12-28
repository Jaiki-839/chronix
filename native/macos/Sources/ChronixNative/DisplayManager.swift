import AppKit
import CoreGraphics
import Foundation

public enum DisplayManager {
    public static func persistentDisplayId(for screen: NSScreen) -> String {
        guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
            return "primary"
        }
        let cgDisplayId = CGDirectDisplayID(number.uint32Value)
        if let uuid = CGDisplayCreateUUIDFromDisplayID(cgDisplayId)?.takeRetainedValue() {
            return CFUUIDCreateString(nil, uuid) as String
        }
        return "display-\(cgDisplayId)"
    }

    public static func connectedDisplays() -> [DisplayDescriptor] {
        let screens = NSScreen.screens
        let primary = screens.first
        return screens.map { screen in
            let id = persistentDisplayId(for: screen)
            let isPrimary = (screen == primary)
            let frame = screen.frame
            let visible = screen.visibleFrame
            return DisplayDescriptor(
                id: id,
                name: screen.localizedName,
                isPrimary: isPrimary,
                x: Double(frame.origin.x),
                y: Double(frame.origin.y),
                width: Double(frame.size.width),
                height: Double(frame.size.height),
                visibleX: Double(visible.origin.x),
                visibleY: Double(visible.origin.y),
                visibleWidth: Double(visible.size.width),
                visibleHeight: Double(visible.size.height),
                scaleFactor: Double(screen.backingScaleFactor)
            )
        }
    }

    public static func screen(for displayId: String) -> NSScreen? {
        let screens = NSScreen.screens
        guard !screens.isEmpty else { return nil }
        if displayId == "primary" {
            return screens.first
        }
        return screens.first(where: { persistentDisplayId(for: $0) == displayId }) ?? screens.first
    }

    /// Converts top-left relative coordinates `(x, y)` inside the target display's visible frame
    /// into AppKit bottom-left global screen coordinates, safely clamped to keep the widget reachable.
    public static func appKitFrame(for position: WidgetPosition) -> (frame: NSRect, screen: NSScreen?) {
        let targetScreen = screen(for: position.displayId)
        guard let screen = targetScreen else {
            return (NSRect(x: position.x, y: position.y, width: position.width, height: position.height), nil)
        }
        let visible = screen.visibleFrame
        let clampedW = max(120.0, min(position.width, Double(visible.width)))
        let clampedH = max(64.0, min(position.height, Double(visible.height)))
        let clampedRelX = max(0.0, min(position.x, Double(visible.width) - clampedW))
        let clampedRelY = max(0.0, min(position.y, Double(visible.height) - clampedH))

        let originX = visible.origin.x + CGFloat(clampedRelX)
        let originY = visible.origin.y + visible.height - CGFloat(clampedRelY) - CGFloat(clampedH)
        return (NSRect(x: originX, y: originY, width: CGFloat(clampedW), height: CGFloat(clampedH)), screen)
    }

    /// Converts an AppKit global frame back into persistent display-UUID + top-left relative coordinates.
    public static func widgetPosition(from appKitFrame: NSRect) -> WidgetPosition {
        let center = NSPoint(x: appKitFrame.midX, y: appKitFrame.midY)
        let screen = NSScreen.screens.first(where: { $0.frame.contains(center) }) ?? NSScreen.main ?? NSScreen.screens.first
        guard let screen = screen else {
            return WidgetPosition(
                displayId: "primary",
                x: Double(appKitFrame.origin.x),
                y: Double(appKitFrame.origin.y),
                width: Double(appKitFrame.width),
                height: Double(appKitFrame.height)
            )
        }
        let visible = screen.visibleFrame
        let relX = max(0.0, min(Double(appKitFrame.origin.x - visible.origin.x), Double(visible.width - appKitFrame.width)))
        let relY = max(0.0, min(Double(visible.maxY - appKitFrame.maxY), Double(visible.height - appKitFrame.height)))
        return WidgetPosition(
            displayId: persistentDisplayId(for: screen),
            x: (relX * 10).rounded() / 10,
            y: (relY * 10).rounded() / 10,
            width: (Double(appKitFrame.width) * 10).rounded() / 10,
            height: (Double(appKitFrame.height) * 10).rounded() / 10
        )
    }

    public static func installedFontFamilies() -> [String] {
        var families = NSFontManager.shared.availableFontFamilies
        if !families.contains("SF Pro Display") {
            families.insert("SF Pro Display", at: 0)
        }
        if !families.contains("SF Mono") {
            families.insert("SF Mono", at: 1)
        }
        return families.sorted()
    }
}
