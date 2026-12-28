import AppKit
import CoreGraphics
import Foundation

public struct WeatherSnapshot: Equatable {
    public let temperatureC: Double
    public let summary: String
    public let city: String
    public let offline: Bool
}

/// Renders all Phase 3 official widgets (CPU, RAM, Storage, Battery, Network,
/// Date, Calendar, Countdown, Custom Text, Weather) directly via AppKit/CoreGraphics
/// using real macOS system metrics and graceful offline handling for Weather.
public final class SystemWidgetView: NSView {
    private var widget: WidgetInstance = WidgetInstance.defaultClock()
    private var metrics: SystemMetricsSnapshot?
    private var cpuHistory: [Double] = []
    private var weather: WeatherSnapshot?
    private var lastWeatherFetch: Date?
    private var isFetchingWeather = false

    public override var isOpaque: Bool { false }
    public override var isFlipped: Bool { true }

    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
    }

    public func configure(widget: WidgetInstance) {
        self.widget = widget
        if widget.kind == .weather {
            maybeFetchWeather()
        }
        needsDisplay = true
    }

    public func refreshMetrics() {
        switch widget.kind {
        case .cpu, .ram, .storage, .battery, .network:
            metrics = SystemMetricsCollector.shared.sample()
            cpuHistory = SystemMetricsCollector.shared.recentCPUHistory()
            needsDisplay = true
        case .weather:
            maybeFetchWeather()
        case .date, .calendar, .countdown, .customText, .clock:
            needsDisplay = true
        }
    }

    private func maybeFetchWeather() {
        if isFetchingWeather { return }
        if let last = lastWeatherFetch, Date().timeIntervalSince(last) < 900 { return }
        let lat = widget.data?.weatherLatitude ?? 37.7749
        let lon = widget.data?.weatherLongitude ?? -122.4194
        let city = widget.data?.weatherCity ?? "Local Weather"
        let urlStr = "https://api.open-meteo.com/v1/forecast?latitude=\(lat)&longitude=\(lon)&current=temperature_2m,weather_code"
        guard let url = URL(string: urlStr) else {
            weather = WeatherSnapshot(temperatureC: 0, summary: "Invalid location", city: city, offline: true)
            return
        }
        isFetchingWeather = true
        let task = URLSession.shared.dataTask(with: url) { [weak self] data, _, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.isFetchingWeather = false
                self.lastWeatherFetch = Date()
                if error != nil || data == nil {
                    self.weather = WeatherSnapshot(temperatureC: 0, summary: "Offline — unavailable", city: city, offline: true)
                    self.needsDisplay = true
                    return
                }
                if let data = data,
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let current = json["current"] as? [String: Any],
                   let temp = current["temperature_2m"] as? Double {
                    let code = current["weather_code"] as? Int ?? 0
                    self.weather = WeatherSnapshot(
                        temperatureC: temp,
                        summary: Self.describeWeatherCode(code),
                        city: city,
                        offline: false
                    )
                } else {
                    self.weather = WeatherSnapshot(temperatureC: 0, summary: "Unavailable", city: city, offline: true)
                }
                self.needsDisplay = true
            }
        }
        task.resume()
    }

    private static func describeWeatherCode(_ code: Int) -> String {
        switch code {
        case 0: return "Clear"
        case 1, 2: return "Partly Cloudy"
        case 3: return "Overcast"
        case 45, 48: return "Foggy"
        case 51...67: return "Rain"
        case 71...77: return "Snow"
        case 80...82: return "Showers"
        case 95...99: return "Thunderstorm"
        default: return "Conditions"
        }
    }

    public override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.saveGState()
        ctx.setAlpha(CGFloat(max(0.05, min(1.0, widget.appearance.opacity))))

        let pad = CGFloat(max(0, widget.appearance.padding))
        let rect = bounds.insetBy(dx: pad, dy: pad)
        guard rect.width > 12 && rect.height > 12 else {
            ctx.restoreGState()
            return
        }

        let primary = NSColor.fromHex(widget.appearance.textColor)
        let secondary = NSColor.fromHex(widget.appearance.secondaryColor)
        let accent = NSColor.fromHex(widget.appearance.accentColor)

        switch widget.kind {
        case .cpu:
            let snap = metrics ?? SystemMetricsCollector.shared.sample()
            drawMetricCard(
                ctx: ctx,
                rect: rect,
                label: "CPU · \(snap.cpuCores) CORES",
                value: String(format: "%.0f%%", snap.cpuPercent),
                subtitle: "Mach host processor load",
                fraction: snap.cpuPercent / 100.0,
                sparkline: cpuHistory.map { $0 / 100.0 },
                primary: primary,
                secondary: secondary,
                accent: accent
            )
        case .ram:
            let snap = metrics ?? SystemMetricsCollector.shared.sample()
            let used = SystemMetricsCollector.formatBytes(snap.ramUsedBytes)
            let total = SystemMetricsCollector.formatBytes(snap.ramTotalBytes)
            drawMetricCard(
                ctx: ctx,
                rect: rect,
                label: "MEMORY",
                value: String(format: "%.0f%%", snap.ramPercent),
                subtitle: "\(used) / \(total)",
                fraction: snap.ramPercent / 100.0,
                sparkline: [],
                primary: primary,
                secondary: secondary,
                accent: accent
            )
        case .storage:
            let snap = metrics ?? SystemMetricsCollector.shared.sample()
            let free = SystemMetricsCollector.formatBytes(snap.storageFreeBytes)
            let total = SystemMetricsCollector.formatBytes(snap.storageTotalBytes)
            drawMetricCard(
                ctx: ctx,
                rect: rect,
                label: "STORAGE · APFS",
                value: free,
                subtitle: "free of \(total)",
                fraction: snap.storageUsedPercent / 100.0,
                sparkline: [],
                primary: primary,
                secondary: secondary,
                accent: accent
            )
        case .battery:
            let snap = metrics ?? SystemMetricsCollector.shared.sample()
            if snap.batteryPresent, let pct = snap.batteryPercent {
                drawMetricCard(
                    ctx: ctx,
                    rect: rect,
                    label: "BATTERY",
                    value: "\(pct)%",
                    subtitle: snap.batteryCharging ? "Charging" : "On Battery",
                    fraction: Double(pct) / 100.0,
                    sparkline: [],
                    primary: primary,
                    secondary: secondary,
                    accent: accent
                )
            } else {
                drawMetricCard(
                    ctx: ctx,
                    rect: rect,
                    label: "POWER",
                    value: "AC",
                    subtitle: "Desktop power source",
                    fraction: 1.0,
                    sparkline: [],
                    primary: primary,
                    secondary: secondary,
                    accent: accent
                )
            }
        case .network:
            let snap = metrics ?? SystemMetricsCollector.shared.sample()
            let down = SystemMetricsCollector.formatRate(snap.networkRxBytesPerSec)
            let up = SystemMetricsCollector.formatRate(snap.networkTxBytesPerSec)
            drawMetricCard(
                ctx: ctx,
                rect: rect,
                label: "NETWORK",
                value: "↓ \(down)",
                subtitle: "↑ \(up)  ·  BSD getifaddrs",
                fraction: min(1.0, snap.networkRxBytesPerSec / (25.0 * 1_048_576.0)),
                sparkline: [],
                primary: primary,
                secondary: secondary,
                accent: accent
            )
        case .date:
            drawDateCard(rect: rect, primary: primary, secondary: secondary, accent: accent)
        case .calendar:
            drawCalendarCard(ctx: ctx, rect: rect, primary: primary, secondary: secondary, accent: accent)
        case .countdown:
            drawCountdownCard(rect: rect, primary: primary, secondary: secondary, accent: accent)
        case .customText:
            drawCustomTextCard(rect: rect, primary: primary, secondary: secondary, accent: accent)
        case .weather:
            drawWeatherCard(rect: rect, primary: primary, secondary: secondary, accent: accent)
        case .clock:
            break
        }

        ctx.restoreGState()
    }

    private func resolvedFont(size: CGFloat, weight: NSFont.Weight, monospacedDigits: Bool = false) -> NSFont {
        let family = widget.appearance.fontFamily.trimmingCharacters(in: .whitespacesAndNewlines)
        var base: NSFont
        if family == "SF Mono" || family == "Menlo" {
            base = NSFont(name: family == "Menlo" ? "Menlo-Regular" : "SFMono-Regular", size: size)
                ?? NSFont.monospacedSystemFont(ofSize: size, weight: weight)
        } else if family.isEmpty || family == "SF Pro Display" || family == "System" {
            base = monospacedDigits
                ? NSFont.monospacedDigitSystemFont(ofSize: size, weight: weight)
                : NSFont.systemFont(ofSize: size, weight: weight)
        } else {
            base = NSFontManager.shared.font(
                withFamily: family,
                traits: weight.rawValue >= NSFont.Weight.semibold.rawValue ? .boldFontMask : [],
                weight: weight.rawValue >= NSFont.Weight.bold.rawValue ? 9 : (weight.rawValue <= NSFont.Weight.light.rawValue ? 3 : 5),
                size: size
            ) ?? NSFont.systemFont(ofSize: size, weight: weight)
        }
        if monospacedDigits {
            let desc = base.fontDescriptor.addingAttributes([
                .featureSettings: [[
                    NSFontDescriptor.FeatureKey.typeIdentifier: kNumberSpacingType,
                    NSFontDescriptor.FeatureKey.selectorIdentifier: kMonospacedNumbersSelector
                ]]
            ])
            return NSFont(descriptor: desc, size: size) ?? base
        }
        return base
    }

    private func drawMetricCard(
        ctx: CGContext,
        rect: NSRect,
        label: String,
        value: String,
        subtitle: String,
        fraction: Double,
        sparkline: [Double],
        primary: NSColor,
        secondary: NSColor,
        accent: NSColor
    ) {
        let labelStr = NSAttributedString(string: label, attributes: [
            .font: resolvedFont(size: 10, weight: .semibold),
            .foregroundColor: secondary,
            .kern: 1.8
        ])
        let valueStr = NSAttributedString(string: value, attributes: [
            .font: resolvedFont(size: min(36, max(22, rect.height * 0.34)), weight: widget.appearance.fontWeight.nsWeight, monospacedDigits: true),
            .foregroundColor: primary
        ])
        let subStr = NSAttributedString(string: subtitle, attributes: [
            .font: resolvedFont(size: 11, weight: .regular),
            .foregroundColor: secondary.withAlphaComponent(0.9)
        ])

        labelStr.draw(at: NSPoint(x: rect.minX, y: rect.minY))
        valueStr.draw(at: NSPoint(x: rect.minX, y: rect.minY + 18))
        subStr.draw(at: NSPoint(x: rect.minX, y: rect.maxY - 26))

        // Crisp circular gauge arc on top-right when no sparkline is drawn
        if sparkline.count < 2 && rect.width >= 180 && rect.height >= 80 {
            let r: CGFloat = 18
            let c = CGPoint(x: rect.maxX - r - 2, y: rect.minY + r + 14)
            ctx.saveGState()
            ctx.setStrokeColor(primary.withAlphaComponent(0.14).cgColor)
            ctx.setLineWidth(3.0)
            ctx.strokeEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
            ctx.setStrokeColor(accent.cgColor)
            ctx.setLineCap(.round)
            ctx.beginPath()
            let start = -CGFloat.pi / 2
            let end = start + CGFloat(max(0.03, min(1.0, fraction))) * 2 * CGFloat.pi
            ctx.addArc(center: c, radius: r, startAngle: start, endAngle: end, clockwise: false)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Glass sheen top highlight
        ctx.saveGState()
        ctx.setStrokeColor(primary.withAlphaComponent(0.14).cgColor)
        ctx.setLineWidth(0.75)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: rect.minX, y: rect.minY - 8))
        ctx.addLine(to: CGPoint(x: rect.maxX, y: rect.minY - 8))
        ctx.strokePath()
        ctx.restoreGState()

        // Progress bar
        let barRect = CGRect(x: rect.minX, y: rect.maxY - 6, width: rect.width, height: 4.5)
        let bgPath = CGPath(roundedRect: barRect, cornerWidth: 2.25, cornerHeight: 2.25, transform: nil)
        ctx.setFillColor(primary.withAlphaComponent(0.14).cgColor)
        ctx.addPath(bgPath)
        ctx.fillPath()

        let fillW = max(4.5, barRect.width * CGFloat(max(0.0, min(1.0, fraction))))
        let fillRect = CGRect(x: barRect.minX, y: barRect.minY, width: fillW, height: barRect.height)
        let fillPath = CGPath(roundedRect: fillRect, cornerWidth: 2.25, cornerHeight: 2.25, transform: nil)
        ctx.setFillColor(accent.cgColor)
        ctx.addPath(fillPath)
        ctx.fillPath()

        // Optional real sparkline for CPU
        if sparkline.count >= 2 && rect.width > 120 {
            let spW = min(96, rect.width * 0.44)
            let spH: CGFloat = 30
            let spRect = CGRect(x: rect.maxX - spW, y: rect.minY + 20, width: spW, height: spH)
            ctx.saveGState()
            ctx.setStrokeColor(accent.withAlphaComponent(0.92).cgColor)
            ctx.setLineWidth(1.6)
            ctx.setLineJoin(.round)
            ctx.setLineCap(.round)
            ctx.beginPath()
            for (idx, val) in sparkline.enumerated() {
                let x = spRect.minX + spRect.width * CGFloat(idx) / CGFloat(max(1, sparkline.count - 1))
                let y = spRect.maxY - spRect.height * CGFloat(max(0.04, min(1.0, val)))
                if idx == 0 { ctx.move(to: CGPoint(x: x, y: y)) } else { ctx.addLine(to: CGPoint(x: x, y: y)) }
            }
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    private func drawDateCard(rect: NSRect, primary: NSColor, secondary: NSColor, accent: NSColor) {
        let now = Date()
        let dayDf = DateFormatter(); dayDf.dateFormat = "EEEE"
        let fullDf = DateFormatter(); fullDf.dateFormat = "d MMMM, yyyy"
        let dayStr = NSAttributedString(string: dayDf.string(from: now).uppercased(), attributes: [
            .font: NSFont.systemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: accent,
            .kern: 3.0
        ])
        let dateStr = NSAttributedString(string: fullDf.string(from: now), attributes: [
            .font: NSFont.systemFont(ofSize: min(32, max(18, rect.height * 0.34)), weight: .light),
            .foregroundColor: primary
        ])
        let totalH = dayStr.size().height + 6 + dateStr.size().height
        let y = rect.midY - totalH / 2.0
        dayStr.draw(at: NSPoint(x: rect.minX, y: y))
        dateStr.draw(at: NSPoint(x: rect.minX, y: y + dayStr.size().height + 6))
    }

    private func drawCalendarCard(ctx: CGContext, rect: NSRect, primary: NSColor, secondary: NSColor, accent: NSColor) {
        let now = Date()
        let cal = Calendar.current
        let monthDf = DateFormatter(); monthDf.dateFormat = "MMMM yyyy"
        let header = NSAttributedString(string: monthDf.string(from: now).uppercased(), attributes: [
            .font: NSFont.systemFont(ofSize: 11, weight: .semibold),
            .foregroundColor: accent,
            .kern: 2.0
        ])
        header.draw(at: NSPoint(x: rect.minX, y: rect.minY))

        let colW = rect.width / 7.0
        let startY = rect.minY + 24
        let symbols = ["S", "M", "T", "W", "T", "F", "S"]
        let p = NSMutableParagraphStyle(); p.alignment = .center
        for (i, sym) in symbols.enumerated() {
            NSAttributedString(string: sym, attributes: [
                .font: NSFont.systemFont(ofSize: 10, weight: .semibold),
                .foregroundColor: secondary.withAlphaComponent(0.7),
                .paragraphStyle: p
            ]).draw(in: NSRect(x: rect.minX + CGFloat(i) * colW, y: startY, width: colW, height: 16))
        }

        let comps = cal.dateComponents([.year, .month, .day], from: now)
        let today = comps.day ?? 1
        guard let firstOfMonth = cal.date(from: DateComponents(year: comps.year, month: comps.month, day: 1)),
              let range = cal.range(of: .day, in: .month, for: firstOfMonth) else { return }
        let startWeekday = cal.component(.weekday, from: firstOfMonth) - 1
        let rowH = max(18, (rect.maxY - startY - 22) / 6.0)

        for day in range {
            let offset = startWeekday + day - 1
            let col = offset % 7
            let row = offset / 7
            let cell = NSRect(x: rect.minX + CGFloat(col) * colW, y: startY + 20 + CGFloat(row) * rowH, width: colW, height: rowH)
            if day == today {
                let d = min(colW, rowH) - 2
                ctx.setFillColor(accent.cgColor)
                ctx.fillEllipse(in: CGRect(x: cell.midX - d / 2.0, y: cell.midY - d / 2.0, width: d, height: d))
            }
            NSAttributedString(string: "\(day)", attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: day == today ? .bold : .regular),
                .foregroundColor: day == today ? NSColor.fromHex("#090B10") : primary,
                .paragraphStyle: p
            ]).draw(in: NSRect(x: cell.minX, y: cell.midY - 7, width: cell.width, height: 14))
        }
    }

    private func drawCountdownCard(rect: NSRect, primary: NSColor, secondary: NSColor, accent: NSColor) {
        let title = (widget.data?.countdownTitle ?? "COUNTDOWN").uppercased()
        let targetStr = widget.data?.countdownTarget ?? "2027-01-01T00:00:00Z"
        let formatter = ISO8601DateFormatter()
        let target = formatter.date(from: targetStr) ?? Date().addingTimeInterval(86400)
        let diff = max(0, target.timeIntervalSinceNow)
        let days = Int(diff / 86400)
        let hours = Int((diff.truncatingRemainder(dividingBy: 86400)) / 3600)
        let mins = Int((diff.truncatingRemainder(dividingBy: 3600)) / 60)

        NSAttributedString(string: title, attributes: [
            .font: NSFont.systemFont(ofSize: 10, weight: .semibold),
            .foregroundColor: accent,
            .kern: 2.2
        ]).draw(at: NSPoint(x: rect.minX, y: rect.minY))

        NSAttributedString(string: "\(days)d  \(String(format: "%02d", hours))h  \(String(format: "%02d", mins))m", attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: min(32, max(18, rect.height * 0.30)), weight: .light),
            .foregroundColor: primary
        ]).draw(at: NSPoint(x: rect.minX, y: rect.minY + 22))

        let targetDf = DateFormatter(); targetDf.dateStyle = .medium
        NSAttributedString(string: "Target: \(targetDf.string(from: target))", attributes: [
            .font: NSFont.systemFont(ofSize: 11),
            .foregroundColor: secondary
        ]).draw(at: NSPoint(x: rect.minX, y: rect.maxY - 18))
    }

    private func drawCustomTextCard(rect: NSRect, primary: NSColor, secondary: NSColor, accent: NSColor) {
        let subtitle = widget.data?.customSubtitle ?? ""
        let text = widget.data?.customText ?? "Your desktop. Your rules."
        let p = NSMutableParagraphStyle()
        switch widget.appearance.alignment {
        case .leading: p.alignment = .left
        case .center: p.alignment = .center
        case .trailing: p.alignment = .right
        }
        let body = NSAttributedString(string: text, attributes: [
            .font: NSFont.systemFont(ofSize: min(34, max(16, CGFloat(widget.appearance.fontSize) * 0.42)), weight: widget.appearance.fontWeight.nsWeight),
            .foregroundColor: primary,
            .paragraphStyle: p
        ])
        let bodyH = body.boundingRect(with: rect.size, options: [.usesLineFragmentOrigin]).height
        let startY = rect.midY - bodyH / 2.0
        if !subtitle.isEmpty {
            NSAttributedString(string: subtitle.uppercased(), attributes: [
                .font: NSFont.systemFont(ofSize: 10, weight: .semibold),
                .foregroundColor: accent,
                .kern: 2.2,
                .paragraphStyle: p
            ]).draw(in: NSRect(x: rect.minX, y: startY - 18, width: rect.width, height: 16))
        }
        body.draw(in: NSRect(x: rect.minX, y: startY, width: rect.width, height: bodyH + 8))
    }

    private func drawWeatherCard(rect: NSRect, primary: NSColor, secondary: NSColor, accent: NSColor) {
        let city = (weather?.city ?? widget.data?.weatherCity ?? "Weather").uppercased()
        NSAttributedString(string: city, attributes: [
            .font: NSFont.systemFont(ofSize: 10, weight: .semibold),
            .foregroundColor: accent,
            .kern: 2.0
        ]).draw(at: NSPoint(x: rect.minX, y: rect.minY))

        let tempText = weather.map { $0.offline ? "—" : String(format: "%.0f°C", $0.temperatureC) } ?? "…"
        NSAttributedString(string: tempText, attributes: [
            .font: NSFont.systemFont(ofSize: min(40, max(24, rect.height * 0.36)), weight: .light),
            .foregroundColor: primary
        ]).draw(at: NSPoint(x: rect.minX, y: rect.minY + 18))

        let summary = weather?.summary ?? "Fetching live weather…"
        NSAttributedString(string: summary, attributes: [
            .font: NSFont.systemFont(ofSize: 12),
            .foregroundColor: secondary
        ]).draw(at: NSPoint(x: rect.minX, y: rect.maxY - 20))
    }
}
