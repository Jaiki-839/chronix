import AppKit
import Foundation
import Testing
@testable import ChronixNative

struct ChronixNativeTests {
    @Test func configRoundTripPersistence() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("chronix-test-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let configURL = tempDir.appendingPathComponent("config.json")
        let store = ConfigStore(fileURL: configURL)

        var cfg = ChronixConfig()
        cfg.widgets[0].appearance.textColor = "#7DD3FC"
        cfg.widgets[0].appearance.fontSize = 104
        cfg.widgets[0].interaction.clickThrough = true
        cfg.widgets[0].interaction.layer = .wallpaper
        cfg.widgets[0].clock?.use24Hour = false
        cfg.widgets[0].clock?.showSeconds = true
        cfg.widgets[0].clock?.timezone = "Asia/Tokyo"

        try store.save(cfg)
        let loaded = try store.load()
        #expect(loaded == cfg)
        #expect(loaded.schemaVersion == chronixConfigSchemaVersion)
    }

    @Test func clockFormatting24HourAnd12Hour() throws {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = try #require(TimeZone(identifier: "UTC"))
        let date = try #require(utc.date(from: DateComponents(year: 2026, month: 12, day: 28, hour: 15, minute: 4, second: 9)))

        let s24 = ClockSettings(
            mode: .digital,
            use24Hour: true,
            showSeconds: true,
            showAmPm: false,
            showDay: true,
            showDate: true,
            showTimezone: true,
            dateFormat: "EEEE, MMMM d, yyyy",
            timezone: "UTC"
        )
        let snap24 = ClockFormatter.format(date: date, settings: s24, locale: Locale(identifier: "en_US"))
        #expect(snap24.timeText == "15:04:09")
        #expect(snap24.amPmText == nil)
        #expect(snap24.dateText == "Monday, December 28, 2026")
        #expect(snap24.timezoneBadge != nil)

        let s12 = ClockSettings(
            mode: .digital,
            use24Hour: false,
            showSeconds: false,
            showAmPm: true,
            showDay: false,
            showDate: true,
            showTimezone: false,
            dateFormat: "EEE, MMM d, yyyy",
            timezone: "UTC"
        )
        let snap12 = ClockFormatter.format(date: date, settings: s12, locale: Locale(identifier: "en_US"))
        #expect(snap12.timeText == "3:04")
        #expect(snap12.amPmText == "PM")
        #expect(snap12.dateText == "Dec 28, 2026")
        #expect(snap12.timezoneBadge == nil)
    }

    @Test func analogClockAnglesAreExact() throws {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = try #require(TimeZone(identifier: "UTC"))
        let date = try #require(utc.date(from: DateComponents(year: 2026, month: 12, day: 28, hour: 3, minute: 0, second: 0)))
        let settings = ClockSettings(mode: .analog, timezone: "UTC")
        let snap = ClockFormatter.format(date: date, settings: settings)
        #expect(abs(snap.hourAngle - (Double.pi / 2.0)) < 0.001)
        #expect(abs(snap.minuteAngle) < 0.001)
        #expect(abs(snap.secondAngle) < 0.001)
    }

    @Test func nextTickDelayAlignment() {
        let exactMin = Date(timeIntervalSince1970: 1_700_000_040.0)
        let delayMin = ClockFormatter.nextTickDelay(from: exactMin, showSeconds: false)
        #expect(delayMin > 59.0 && delayMin <= 60.1)

        let midSec = Date(timeIntervalSince1970: 1_700_000_040.25)
        let delaySec = ClockFormatter.nextTickDelay(from: midSec, showSeconds: true)
        #expect(delaySec > 0.7 && delaySec < 0.8)
    }

    @Test func unsupportedSchemaThrows() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("chronix-schema-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tempDir) }
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

        let url = tempDir.appendingPathComponent("config.json")
        let invalid = #"{"schemaVersion":99,"activeThemeId":"x","launchAtLogin":false,"showMenuBarIcon":true,"widgets":[]}"#
        try invalid.write(to: url, atomically: true, encoding: .utf8)

        let store = ConfigStore(fileURL: url)
        #expect(throws: ConfigStoreError.self) {
            _ = try store.load()
        }
    }

    @Test func hexColorRoundTrip() {
        let color = NSColor.fromHex("#7DD3FC")
        #expect(color.toHexString() == "#7DD3FC")
    }

    @Test func cAbiJsonRoundTripMatchesRustSchema() throws {
        let widget = WidgetInstance.defaultClock(id: "clock-abi-test")
        let enc = JSONEncoder()
        let data = try enc.encode(widget)
        let json = try #require(String(data: data, encoding: .utf8))
        #expect(json.contains("\"schemaVersion\"") == false)
        #expect(json.contains("\"use24Hour\":true"))
        #expect(json.contains("\"clickThrough\":false"))
        #expect(json.contains("\"all_spaces\""))
        #expect(json.contains("\"skinStyle\":\"standard\""))
    }

    @Test func geometricGlyphsCoverAllWeekdays() {
        let days = ["MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY", "SUNDAY"]
        for day in days {
            #expect(GeometricGlyphRenderer.canRender(day))
        }
    }

    @Test func legacyClockJsonWithoutSkinStyleDefaultsToStandard() throws {
        let legacy = #"{"mode":"digital","use24Hour":true,"showSeconds":false,"showAmPm":true,"showDay":true,"showDate":true,"showTimezone":false,"dateFormat":"EEEE, MMMM d, yyyy","timezone":"system","tabularDigits":true}"#
        let decoded = try JSONDecoder().decode(ClockSettings.self, from: Data(legacy.utf8))
        #expect(decoded.skinStyle == .standard)
    }

    @Test func systemMetricsReportsRealHardware() {
        let snap = SystemMetricsCollector.shared.sample()
        #expect(snap.cpuCores >= 1)
        #expect(snap.ramTotalBytes > 1_000_000_000)
        #expect(snap.ramPercent >= 0.0 && snap.ramPercent <= 100.0)
        #expect(snap.storageTotalBytes > 1_000_000_000)
    }

    @Test func wallpaperPaletteAdaptsContrastToBrightness() throws {
        func makeSolidImage(r: CGFloat, g: CGFloat, b: CGFloat) throws -> CGImage {
            let ctx = try #require(CGContext(
                data: nil,
                width: 16,
                height: 16,
                bitsPerComponent: 8,
                bytesPerRow: 64,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ))
            ctx.setFillColor(red: r, green: g, blue: b, alpha: 1.0)
            ctx.fill(CGRect(x: 0, y: 0, width: 16, height: 16))
            return try #require(ctx.makeImage())
        }

        let darkImg = try makeSolidImage(r: 0.06, g: 0.14, b: 0.28)
        let darkPal = WallpaperPaletteSampler.extractPalette(from: darkImg)
        #expect(!darkPal.isLightWallpaper)
        #expect(darkPal.textColor == "#F8FAFC")
        #expect(darkPal.sampledSuccessfully)

        let lightImg = try makeSolidImage(r: 0.90, g: 0.92, b: 0.95)
        let lightPal = WallpaperPaletteSampler.extractPalette(from: lightImg)
        #expect(lightPal.isLightWallpaper)
        #expect(lightPal.textColor == "#0F172A")
    }
}
