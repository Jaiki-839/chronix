import AppKit
import CoreText
import Foundation

public final class ClockContentView: NSView {
    private var appearanceConfig = WidgetAppearance()
    private var clockSettings = ClockSettings()
    private var lastSnapshot: RenderedClockSnapshot?
    private let shadowLayer = NSShadow()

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

    public func configure(appearance: WidgetAppearance, clock: ClockSettings) {
        let changed = (appearance != appearanceConfig || clock != clockSettings)
        appearanceConfig = appearance
        clockSettings = clock
        if changed {
            lastSnapshot = nil
            needsDisplay = true
        }
    }

    public func updateTime(date: Date = Date()) {
        let snapshot = ClockFormatter.format(date: date, settings: clockSettings)
        if snapshot != lastSnapshot {
            lastSnapshot = snapshot
            needsDisplay = true
        }
    }

    public override func draw(_ dirtyRect: NSRect) {
        guard let snapshot = lastSnapshot ?? Optional(ClockFormatter.format(date: Date(), settings: clockSettings)) else {
            return
        }
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.saveGState()
        ctx.setAlpha(CGFloat(max(0.05, min(1.0, appearanceConfig.opacity))))

        let pad = CGFloat(max(0, appearanceConfig.padding))
        let contentRect = bounds.insetBy(dx: pad, dy: pad)
        guard contentRect.width > 10 && contentRect.height > 10 else {
            ctx.restoreGState()
            return
        }

        switch clockSettings.mode {
        case .digital:
            switch clockSettings.skinStyle {
            case .standard:
                drawDigital(snapshot: snapshot, in: contentRect)
            case .mond:
                drawMondSkin(snapshot: snapshot, in: contentRect, ctx: ctx, stencil: false)
            case .anurati:
                drawMondSkin(snapshot: snapshot, in: contentRect, ctx: ctx, stencil: true)
            case .elegance:
                drawEleganceSkin(snapshot: snapshot, in: contentRect, ctx: ctx)
            case .simpleClean:
                drawSimpleCleanSkin(snapshot: snapshot, in: contentRect, ctx: ctx)
            case .neonHorizon:
                drawNeonHorizonSkin(snapshot: snapshot, in: contentRect, ctx: ctx)
            case .horizonSplit:
                drawHorizonSplitSkin(snapshot: snapshot, in: contentRect, ctx: ctx)
            case .orbitMinimal:
                drawOrbitMinimalSkin(snapshot: snapshot, in: contentRect, ctx: ctx)
            case .chronoEditorial:
                drawChronoEditorialSkin(snapshot: snapshot, in: contentRect, ctx: ctx)
            case .glassDock:
                drawGlassDockSkin(snapshot: snapshot, in: contentRect, ctx: ctx)
            }
        case .analog:
            drawAnalog(snapshot: snapshot, in: contentRect, ctx: ctx)
        case .hybrid:
            let dialSize = min(contentRect.height, contentRect.width * 0.38)
            let dialRect = NSRect(
                x: contentRect.minX,
                y: contentRect.midY - dialSize / 2.0,
                width: dialSize,
                height: dialSize
            )
            drawAnalog(snapshot: snapshot, in: dialRect, ctx: ctx)
            let textGap: CGFloat = 20
            let textRect = NSRect(
                x: dialRect.maxX + textGap,
                y: contentRect.minY,
                width: max(40, contentRect.width - dialSize - textGap),
                height: contentRect.height
            )
            drawDigital(snapshot: snapshot, in: textRect)
        }

        ctx.restoreGState()
    }

    // MARK: - Rainmeter-Inspired Skins

    private func makeShadow() -> NSShadow? {
        guard appearanceConfig.shadowEnabled else { return nil }
        let s = NSShadow()
        s.shadowColor = NSColor.black.withAlphaComponent(CGFloat(max(0, min(1, appearanceConfig.shadowOpacity))))
        s.shadowBlurRadius = CGFloat(max(0, appearanceConfig.shadowRadius))
        s.shadowOffset = NSSize(width: 0, height: -2)
        return s
    }

    private func drawMondSkin(snapshot: RenderedClockSnapshot, in rect: NSRect, ctx: CGContext, stencil: Bool) {
        let primary = NSColor.fromHex(appearanceConfig.textColor)
        let secondary = NSColor.fromHex(appearanceConfig.secondaryColor)
        let accent = NSColor.fromHex(appearanceConfig.accentColor)

        let weekdayH = min(rect.height * 0.44, max(28, CGFloat(appearanceConfig.fontSize) * 0.62))
        let dateFontSize = max(11, CGFloat(appearanceConfig.dateFontSize) * 0.88)
        let timeFontSize = max(12, CGFloat(appearanceConfig.dateFontSize) * 0.94)
        let totalH = weekdayH + 14 + dateFontSize + 10 + timeFontSize
        let startY = rect.minY + max(0, (rect.height - totalH) / 2.0)

        let weekdayRect = NSRect(x: rect.minX, y: startY, width: rect.width, height: weekdayH)
        ctx.saveGState()
        if appearanceConfig.shadowEnabled {
            ctx.setShadow(
                offset: CGSize(width: 0, height: -2),
                blur: CGFloat(max(0, appearanceConfig.shadowRadius * 0.9)),
                color: NSColor.black.withAlphaComponent(CGFloat(max(0, min(1, appearanceConfig.shadowOpacity)))).cgColor
            )
        }
        if GeometricGlyphRenderer.canRender(snapshot.weekdayText) {
            GeometricGlyphRenderer.draw(
                text: snapshot.weekdayText,
                in: weekdayRect,
                color: primary.cgColor,
                trackingRatio: stencil ? 0.92 : 0.72,
                stencilStyle: stencil,
                ctx: ctx
            )
        } else {
            let p = NSMutableParagraphStyle()
            p.alignment = .center
            var attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: weekdayH * 0.82, weight: .light),
                .foregroundColor: primary,
                .kern: stencil ? 14 : 9,
                .paragraphStyle: p
            ]
            if let sh = makeShadow() { attrs[.shadow] = sh }
            NSAttributedString(string: snapshot.weekdayText, attributes: attrs).draw(in: weekdayRect)
        }
        ctx.restoreGState()

        let centerPara = NSMutableParagraphStyle()
        centerPara.alignment = .center

        let dateLine = stencil
            ? (snapshot.dateText?.uppercased() ?? snapshot.shortDateText)
            : snapshot.shortDateText

        var dateAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: dateFontSize, weight: .medium),
            .foregroundColor: secondary,
            .kern: stencil ? 4.2 : 3.2,
            .paragraphStyle: centerPara
        ]
        if let sh = makeShadow() { dateAttrs[.shadow] = sh }
        let dateRect = NSRect(x: rect.minX, y: weekdayRect.maxY + 14, width: rect.width, height: dateFontSize + 8)
        NSAttributedString(string: dateLine, attributes: dateAttrs).draw(in: dateRect)

        let fullTime = snapshot.amPmText.map { "\(snapshot.timeText) \($0)" } ?? snapshot.timeText
        let tzPart = snapshot.timezoneBadge.map { "  ·  \($0)" } ?? ""
        let timeFormatted = stencil ? "\(fullTime)\(tzPart)" : "- \(fullTime)\(tzPart) -"
        var timeAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: timeFontSize, weight: .regular),
            .foregroundColor: stencil ? accent : primary.withAlphaComponent(0.90),
            .kern: stencil ? 2.6 : 1.8,
            .paragraphStyle: centerPara
        ]
        if let sh = makeShadow() { timeAttrs[.shadow] = sh }
        let timeRect = NSRect(x: rect.minX, y: dateRect.maxY + 6, width: rect.width, height: timeFontSize + 8)
        NSAttributedString(string: timeFormatted, attributes: timeAttrs).draw(in: timeRect)
    }

    private func drawEleganceSkin(snapshot: RenderedClockSnapshot, in rect: NSRect, ctx: CGContext) {
        let primary = NSColor.fromHex(appearanceConfig.textColor)
        let secondary = NSColor.fromHex(appearanceConfig.secondaryColor)
        let accent = NSColor.fromHex(appearanceConfig.accentColor)

        let timeFont = resolveTimeFont(size: CGFloat(max(24, min(appearanceConfig.fontSize, Double(rect.height) * 0.56))))
        var timeAttrs: [NSAttributedString.Key: Any] = [
            .font: timeFont,
            .foregroundColor: primary,
            .kern: appearanceConfig.letterSpacing
        ]
        if let sh = makeShadow() { timeAttrs[.shadow] = sh }
        let timeStr = NSAttributedString(string: snapshot.timeText, attributes: timeAttrs)
        let timeSize = timeStr.size()

        let dividerX = rect.minX + timeSize.width + 20
        let startY = rect.midY - timeSize.height / 2.0
        timeStr.draw(in: NSRect(x: rect.minX, y: startY, width: timeSize.width + 4, height: timeSize.height + 4))

        // Vertical hairline divider
        ctx.saveGState()
        ctx.setStrokeColor(accent.withAlphaComponent(0.75).cgColor)
        ctx.setLineWidth(1.5)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: dividerX, y: rect.midY - max(22, timeSize.height * 0.36)))
        ctx.addLine(to: CGPoint(x: dividerX, y: rect.midY + max(22, timeSize.height * 0.36)))
        ctx.strokePath()
        ctx.restoreGState()

        let rightX = dividerX + 20
        let rightW = max(40, rect.maxX - rightX)
        let dayFont = NSFont.systemFont(ofSize: max(12, CGFloat(appearanceConfig.dateFontSize) * 1.15), weight: .semibold)
        var dayAttrs: [NSAttributedString.Key: Any] = [
            .font: dayFont,
            .foregroundColor: primary,
            .kern: 3.0
        ]
        if let sh = makeShadow() { dayAttrs[.shadow] = sh }
        let dayStr = NSAttributedString(string: snapshot.weekdayText, attributes: dayAttrs)

        let dateStr = NSAttributedString(
            string: [snapshot.shortDateText, snapshot.amPmText, snapshot.timezoneBadge].compactMap { $0 }.joined(separator: "  ·  "),
            attributes: [
                .font: NSFont.systemFont(ofSize: max(10, CGFloat(appearanceConfig.dateFontSize) * 0.72), weight: .regular),
                .foregroundColor: secondary,
                .kern: 1.5
            ]
        )
        let blockH = dayStr.size().height + 6 + dateStr.size().height
        let blockY = rect.midY - blockH / 2.0
        dayStr.draw(in: NSRect(x: rightX, y: blockY, width: rightW, height: dayStr.size().height + 4))
        dateStr.draw(in: NSRect(x: rightX, y: blockY + dayStr.size().height + 6, width: rightW, height: dateStr.size().height + 4))
    }

    private func drawSimpleCleanSkin(snapshot: RenderedClockSnapshot, in rect: NSRect, ctx: CGContext) {
        let primary = NSColor.fromHex(appearanceConfig.textColor)
        let secondary = NSColor.fromHex(appearanceConfig.secondaryColor)
        let accent = NSColor.fromHex(appearanceConfig.accentColor)

        let dayFont = NSFont.systemFont(ofSize: max(18, CGFloat(appearanceConfig.fontSize) * 0.42), weight: .bold)
        let dayStr = NSAttributedString(
            string: snapshot.weekdayText,
            attributes: [
                .font: dayFont,
                .foregroundColor: primary,
                .kern: 4.5,
                .shadow: makeShadow() as Any
            ].compactMapValues { $0 }
        )
        let daySize = dayStr.size()

        let metaFont = NSFont.monospacedDigitSystemFont(ofSize: max(12, CGFloat(appearanceConfig.dateFontSize) * 0.9), weight: .medium)
        let fullTime = snapshot.amPmText.map { "\(snapshot.timeText) \($0)" } ?? snapshot.timeText
        let metaText = [snapshot.shortDateText, fullTime, snapshot.timezoneBadge].compactMap { $0 }.joined(separator: "   |   ")
        let metaStr = NSAttributedString(
            string: metaText,
            attributes: [
                .font: metaFont,
                .foregroundColor: secondary,
                .kern: 1.8
            ]
        )
        let metaSize = metaStr.size()
        let totalH = daySize.height + 16 + metaSize.height
        let startY = rect.midY - totalH / 2.0

        dayStr.draw(in: NSRect(x: rect.minX, y: startY, width: rect.width, height: daySize.height + 4))

        // Crisp accent rule
        let ruleY = startY + daySize.height + 8
        ctx.saveGState()
        ctx.setStrokeColor(accent.cgColor)
        ctx.setLineWidth(2.0)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: rect.minX, y: ruleY))
        ctx.addLine(to: CGPoint(x: rect.minX + min(rect.width * 0.42, 160), y: ruleY))
        ctx.strokePath()
        ctx.restoreGState()

        metaStr.draw(in: NSRect(x: rect.minX, y: ruleY + 8, width: rect.width, height: metaSize.height + 4))
    }

    private func drawNeonHorizonSkin(snapshot: RenderedClockSnapshot, in rect: NSRect, ctx: CGContext) {
        let primary = NSColor.fromHex(appearanceConfig.textColor)
        let secondary = NSColor.fromHex(appearanceConfig.secondaryColor)
        let accent = NSColor.fromHex(appearanceConfig.accentColor)

        let p = NSMutableParagraphStyle()
        p.alignment = .center

        let timeFont = NSFont.monospacedSystemFont(ofSize: CGFloat(max(26, min(appearanceConfig.fontSize * 0.85, Double(rect.height) * 0.48))), weight: .semibold)
        var timeAttrs: [NSAttributedString.Key: Any] = [
            .font: timeFont,
            .foregroundColor: primary,
            .kern: 2.0,
            .paragraphStyle: p
        ]
        let glow = NSShadow()
        glow.shadowColor = accent.withAlphaComponent(0.65)
        glow.shadowBlurRadius = 18
        glow.shadowOffset = .zero
        timeAttrs[.shadow] = glow

        let timeStr = NSAttributedString(string: snapshot.timeText, attributes: timeAttrs)
        let timeSize = timeStr.size()

        let dayDate = [snapshot.weekdayText, snapshot.shortDateText, snapshot.amPmText, snapshot.timezoneBadge]
            .compactMap { $0 }
            .joined(separator: "  ·  ")
        let subStr = NSAttributedString(
            string: dayDate,
            attributes: [
                .font: NSFont.monospacedSystemFont(ofSize: max(10, CGFloat(appearanceConfig.dateFontSize) * 0.78), weight: .medium),
                .foregroundColor: secondary,
                .kern: 2.8,
                .paragraphStyle: p
            ]
        )
        let subSize = subStr.size()
        let totalH = timeSize.height + 16 + subSize.height
        let startY = rect.midY - totalH / 2.0

        timeStr.draw(in: NSRect(x: rect.minX, y: startY, width: rect.width, height: timeSize.height + 6))

        let barY = startY + timeSize.height + 8
        let barW = min(rect.width * 0.56, 220)
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 10, color: accent.withAlphaComponent(0.75).cgColor)
        ctx.setFillColor(accent.cgColor)
        ctx.fill(CGRect(x: rect.midX - barW / 2.0, y: barY, width: barW, height: 2.0))
        ctx.restoreGState()

        subStr.draw(in: NSRect(x: rect.minX, y: barY + 8, width: rect.width, height: subSize.height + 6))
    }

    private func drawHorizonSplitSkin(snapshot: RenderedClockSnapshot, in rect: NSRect, ctx: CGContext) {
        let primary = NSColor.fromHex(appearanceConfig.textColor)
        let secondary = NSColor.fromHex(appearanceConfig.secondaryColor)
        let accent = NSColor.fromHex(appearanceConfig.accentColor)

        let parts = snapshot.timeText.split(separator: ":").map(String.init)
        let hourPart = parts.first ?? snapshot.timeText
        let minPart = parts.count >= 2 ? parts[1] : ""

        let p = NSMutableParagraphStyle()
        p.alignment = .center
        let numFont = NSFont.systemFont(ofSize: max(28, min(CGFloat(appearanceConfig.fontSize) * 0.92, rect.height * 0.56)), weight: .thin)
        var attrs: [NSAttributedString.Key: Any] = [
            .font: numFont,
            .foregroundColor: primary,
            .kern: 2.0,
            .paragraphStyle: p
        ]
        if let sh = makeShadow() { attrs[.shadow] = sh }

        let hStr = NSAttributedString(string: hourPart, attributes: attrs)
        let mStr = NSAttributedString(string: minPart, attributes: attrs)
        let numH = hStr.size().height
        let centerW = min(rect.width * 0.34, 150)
        let sideW = max(50, (rect.width - centerW) / 2.0)

        hStr.draw(in: NSRect(x: rect.minX, y: rect.midY - numH / 2.0, width: sideW, height: numH + 6))
        mStr.draw(in: NSRect(x: rect.maxX - sideW, y: rect.midY - numH / 2.0, width: sideW, height: numH + 6))

        let midX = rect.midX
        let dayAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: max(10, CGFloat(appearanceConfig.dateFontSize) * 0.78), weight: .semibold),
            .foregroundColor: accent,
            .kern: 2.6,
            .paragraphStyle: p
        ]
        let dateAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: max(9, CGFloat(appearanceConfig.dateFontSize) * 0.65), weight: .medium),
            .foregroundColor: secondary,
            .kern: 1.8,
            .paragraphStyle: p
        ]
        let dayStr = NSAttributedString(string: String(snapshot.weekdayText.prefix(3)), attributes: dayAttrs)
        let dateStr = NSAttributedString(string: snapshot.shortDateText, attributes: dateAttrs)

        let lineYTop = rect.midY - 22
        let lineYBot = rect.midY + 22
        ctx.saveGState()
        ctx.setStrokeColor(primary.withAlphaComponent(0.28).cgColor)
        ctx.setLineWidth(1.0)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: midX - centerW * 0.36, y: lineYTop))
        ctx.addLine(to: CGPoint(x: midX + centerW * 0.36, y: lineYTop))
        ctx.move(to: CGPoint(x: midX - centerW * 0.36, y: lineYBot))
        ctx.addLine(to: CGPoint(x: midX + centerW * 0.36, y: lineYBot))
        ctx.strokePath()
        ctx.restoreGState()

        dayStr.draw(in: NSRect(x: midX - centerW / 2.0, y: rect.midY - 16, width: centerW, height: 18))
        dateStr.draw(in: NSRect(x: midX - centerW / 2.0, y: rect.midY + 2, width: centerW, height: 16))
    }

    private func drawOrbitMinimalSkin(snapshot: RenderedClockSnapshot, in rect: NSRect, ctx: CGContext) {
        let primary = NSColor.fromHex(appearanceConfig.textColor)
        let secondary = NSColor.fromHex(appearanceConfig.secondaryColor)
        let accent = NSColor.fromHex(appearanceConfig.accentColor)

        let side = min(rect.width, rect.height)
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outerR = max(28, side / 2.0 - 8)
        let midR = outerR - 10

        func drawArc(radius: CGFloat, fraction: Double, width: CGFloat, color: NSColor) {
            ctx.saveGState()
            ctx.setStrokeColor(primary.withAlphaComponent(0.10).cgColor)
            ctx.setLineWidth(width)
            ctx.strokeEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
            let start = -Double.pi / 2.0
            let end = start + max(0.04, min(1.0, fraction)) * 2.0 * Double.pi
            ctx.setStrokeColor(color.cgColor)
            ctx.setLineWidth(width)
            ctx.setLineCap(.round)
            ctx.beginPath()
            ctx.addArc(center: center, radius: radius, startAngle: CGFloat(start), endAngle: CGFloat(end), clockwise: false)
            ctx.strokePath()
            ctx.restoreGState()
        }

        drawArc(radius: outerR, fraction: snapshot.minuteAngle / (2.0 * Double.pi), width: 3.0, color: accent)
        drawArc(radius: midR, fraction: snapshot.hourAngle / (2.0 * Double.pi), width: 2.2, color: primary.withAlphaComponent(0.75))
        if clockSettings.showSeconds {
            drawArc(radius: midR - 9, fraction: snapshot.secondAngle / (2.0 * Double.pi), width: 1.4, color: secondary.withAlphaComponent(0.85))
        }

        let p = NSMutableParagraphStyle()
        p.alignment = .center
        let tSize = max(18, outerR * 0.44)
        let tStr = NSAttributedString(
            string: snapshot.timeText,
            attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: tSize, weight: .light),
                .foregroundColor: primary,
                .paragraphStyle: p
            ]
        )
        let dStr = NSAttributedString(
            string: String(snapshot.weekdayText.prefix(3)) + (snapshot.amPmText.map { " · \($0)" } ?? ""),
            attributes: [
                .font: NSFont.systemFont(ofSize: max(9, outerR * 0.14), weight: .semibold),
                .foregroundColor: accent,
                .kern: 2.2,
                .paragraphStyle: p
            ]
        )
        let totalH = tStr.size().height + 2 + dStr.size().height
        tStr.draw(in: NSRect(x: center.x - outerR, y: center.y - totalH / 2.0, width: outerR * 2, height: tStr.size().height + 4))
        dStr.draw(in: NSRect(x: center.x - outerR, y: center.y - totalH / 2.0 + tStr.size().height + 2, width: outerR * 2, height: dStr.size().height + 4))
    }

    private func drawChronoEditorialSkin(snapshot: RenderedClockSnapshot, in rect: NSRect, ctx: CGContext) {
        let primary = NSColor.fromHex(appearanceConfig.textColor)
        let secondary = NSColor.fromHex(appearanceConfig.secondaryColor)
        let accent = NSColor.fromHex(appearanceConfig.accentColor)

        let p = NSMutableParagraphStyle()
        p.alignment = .center

        let serifBase = NSFont.systemFont(ofSize: max(30, min(CGFloat(appearanceConfig.fontSize) * 0.92, rect.height * 0.52)), weight: .light)
        let serifFont = serifBase.fontDescriptor.withDesign(.serif).flatMap { NSFont(descriptor: $0, size: serifBase.pointSize) } ?? serifBase

        var tAttrs: [NSAttributedString.Key: Any] = [
            .font: serifFont,
            .foregroundColor: primary,
            .kern: -1.5,
            .paragraphStyle: p
        ]
        if let sh = makeShadow() { tAttrs[.shadow] = sh }
        let tStr = NSAttributedString(string: snapshot.timeText, attributes: tAttrs)

        let pillText = "\(snapshot.weekdayText)  •  \(snapshot.shortDateText)"
        let pillStr = NSAttributedString(
            string: pillText,
            attributes: [
                .font: NSFont.systemFont(ofSize: max(9, CGFloat(appearanceConfig.dateFontSize) * 0.72), weight: .semibold),
                .foregroundColor: accent,
                .kern: 2.0,
                .paragraphStyle: p
            ]
        )
        let pillSize = pillStr.size()
        let pillW = min(rect.width - 12, pillSize.width + 26)
        let pillH = pillSize.height + 10
        let totalH = tStr.size().height + 12 + pillH
        let startY = rect.midY - totalH / 2.0

        tStr.draw(in: NSRect(x: rect.minX, y: startY, width: rect.width, height: tStr.size().height + 6))

        let pillRect = CGRect(x: rect.midX - pillW / 2.0, y: startY + tStr.size().height + 10, width: pillW, height: pillH)
        let path = CGPath(roundedRect: pillRect, cornerWidth: pillH / 2.0, cornerHeight: pillH / 2.0, transform: nil)
        ctx.saveGState()
        ctx.setFillColor(primary.withAlphaComponent(0.08).cgColor)
        ctx.addPath(path)
        ctx.fillPath()
        ctx.setStrokeColor(secondary.withAlphaComponent(0.28).cgColor)
        ctx.setLineWidth(1.0)
        ctx.addPath(path)
        ctx.strokePath()
        ctx.restoreGState()

        pillStr.draw(in: NSRect(x: pillRect.minX, y: pillRect.minY + 5, width: pillRect.width, height: pillSize.height + 2))
    }

    private func drawGlassDockSkin(snapshot: RenderedClockSnapshot, in rect: NSRect, ctx: CGContext) {
        let primary = NSColor.fromHex(appearanceConfig.textColor)
        let secondary = NSColor.fromHex(appearanceConfig.secondaryColor)
        let accent = NSColor.fromHex(appearanceConfig.accentColor)

        let fullTime = snapshot.amPmText.map { "\(snapshot.timeText) \($0)" } ?? snapshot.timeText
        let timeStr = NSAttributedString(
            string: fullTime,
            attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: max(18, min(CGFloat(appearanceConfig.fontSize) * 0.44, rect.height * 0.42)), weight: .semibold),
                .foregroundColor: primary
            ]
        )
        let metaStr = NSAttributedString(
            string: "\(String(snapshot.weekdayText.prefix(3)))  ·  \(snapshot.shortDateText)",
            attributes: [
                .font: NSFont.systemFont(ofSize: max(11, CGFloat(appearanceConfig.dateFontSize) * 0.80), weight: .medium),
                .foregroundColor: secondary,
                .kern: 1.4
            ]
        )

        let dotD: CGFloat = 8
        let gap: CGFloat = 14
        let totalW = dotD + gap + timeStr.size().width + gap + 1 + gap + metaStr.size().width
        var x = rect.midX - totalW / 2.0

        ctx.saveGState()
        ctx.setFillColor(accent.cgColor)
        ctx.fillEllipse(in: CGRect(x: x, y: rect.midY - dotD / 2.0, width: dotD, height: dotD))
        x += dotD + gap

        timeStr.draw(at: NSPoint(x: x, y: rect.midY - timeStr.size().height / 2.0))
        x += timeStr.size().width + gap

        ctx.setFillColor(primary.withAlphaComponent(0.22).cgColor)
        ctx.fill(CGRect(x: x, y: rect.midY - 12, width: 1, height: 24))
        x += 1 + gap

        metaStr.draw(at: NSPoint(x: x, y: rect.midY - metaStr.size().height / 2.0))
        ctx.restoreGState()
    }

    // MARK: - Digital Rendering

    private func drawDigital(snapshot: RenderedClockSnapshot, in rect: NSRect) {
        let primaryColor = NSColor.fromHex(appearanceConfig.textColor)
        let secondaryColor = NSColor.fromHex(appearanceConfig.secondaryColor)
        let accentColor = NSColor.fromHex(appearanceConfig.accentColor)

        let paragraph = NSMutableParagraphStyle()
        switch appearanceConfig.alignment {
        case .leading: paragraph.alignment = .left
        case .center: paragraph.alignment = .center
        case .trailing: paragraph.alignment = .right
        }
        paragraph.lineBreakMode = .byTruncatingTail

        let timeFont = resolveTimeFont(size: CGFloat(max(16, appearanceConfig.fontSize)))
        let timeString = NSMutableAttributedString()
        var timeAttrs: [NSAttributedString.Key: Any] = [
            .font: timeFont,
            .foregroundColor: primaryColor,
            .kern: appearanceConfig.letterSpacing,
            .paragraphStyle: paragraph
        ]
        if appearanceConfig.shadowEnabled {
            let shadow = NSShadow()
            shadow.shadowColor = NSColor.black.withAlphaComponent(CGFloat(max(0, min(1, appearanceConfig.shadowOpacity))))
            shadow.shadowBlurRadius = CGFloat(max(0, appearanceConfig.shadowRadius))
            shadow.shadowOffset = NSSize(width: 0, height: -2)
            timeAttrs[.shadow] = shadow
        }
        timeString.append(NSAttributedString(string: snapshot.timeText, attributes: timeAttrs))

        if let amPm = snapshot.amPmText {
            let amPmFont = resolveSecondaryFont(size: CGFloat(max(11, appearanceConfig.fontSize * 0.24)), weight: .semibold)
            var amPmAttrs: [NSAttributedString.Key: Any] = [
                .font: amPmFont,
                .foregroundColor: accentColor.withAlphaComponent(0.92),
                .kern: 1.4,
                .baselineOffset: CGFloat(appearanceConfig.fontSize * 0.08)
            ]
            if appearanceConfig.shadowEnabled {
                amPmAttrs[.shadow] = timeAttrs[.shadow]
            }
            timeString.append(NSAttributedString(string: " \(amPm)", attributes: amPmAttrs))
        }

        let dateTextParts = [snapshot.dateText, snapshot.timezoneBadge].compactMap { $0 }.filter { !$0.isEmpty }
        let dateLine = dateTextParts.joined(separator: "  ·  ")
        var dateString: NSAttributedString?
        var dateSize = NSSize.zero
        if !dateLine.isEmpty {
            let dateFont = resolveSecondaryFont(size: CGFloat(max(10, appearanceConfig.dateFontSize)), weight: .medium)
            var dateAttrs: [NSAttributedString.Key: Any] = [
                .font: dateFont,
                .foregroundColor: secondaryColor,
                .kern: appearanceConfig.typographyStyle == .technical ? 1.2 : 0.3,
                .paragraphStyle: paragraph
            ]
            if appearanceConfig.shadowEnabled {
                let s = NSShadow()
                s.shadowColor = NSColor.black.withAlphaComponent(CGFloat(max(0, min(1, appearanceConfig.shadowOpacity * 0.9))))
                s.shadowBlurRadius = CGFloat(max(0, appearanceConfig.shadowRadius * 0.65))
                s.shadowOffset = NSSize(width: 0, height: -1)
                dateAttrs[.shadow] = s
            }
            let attr = NSAttributedString(string: appearanceConfig.typographyStyle == .technical ? dateLine.uppercased() : dateLine, attributes: dateAttrs)
            dateString = attr
            dateSize = attr.boundingRect(with: NSSize(width: rect.width, height: 120), options: [.usesLineFragmentOrigin]).size
        }

        let timeSize = timeString.boundingRect(with: NSSize(width: rect.width, height: rect.height), options: [.usesLineFragmentOrigin]).size
        let gap: CGFloat = dateString == nil ? 0 : CGFloat(max(0, appearanceConfig.lineSpacing))
        let totalHeight = timeSize.height + gap + dateSize.height
        let startY = rect.minY + max(0, (rect.height - totalHeight) / 2.0)

        let timeDrawRect = NSRect(x: rect.minX, y: startY, width: rect.width, height: timeSize.height + 6)
        timeString.draw(in: timeDrawRect)

        if let dateString = dateString {
            let dateDrawRect = NSRect(x: rect.minX, y: startY + timeSize.height + gap, width: rect.width, height: dateSize.height + 6)
            dateString.draw(in: dateDrawRect)
        }
    }

    // MARK: - Analog Rendering

    private func drawAnalog(snapshot: RenderedClockSnapshot, in rect: NSRect, ctx: CGContext) {
        let side = min(rect.width, rect.height)
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = max(16, (side / 2.0) - 4)

        let primary = NSColor.fromHex(appearanceConfig.textColor)
        let secondary = NSColor.fromHex(appearanceConfig.secondaryColor)
        let accent = NSColor.fromHex(appearanceConfig.accentColor)

        ctx.saveGState()

        if appearanceConfig.shadowEnabled {
            ctx.setShadow(
                offset: CGSize(width: 0, height: -2),
                blur: CGFloat(max(0, appearanceConfig.shadowRadius * 0.8)),
                color: NSColor.black.withAlphaComponent(CGFloat(max(0, min(1, appearanceConfig.shadowOpacity * 0.75)))).cgColor
            )
        }

        // Subtle translucent face ring
        let faceRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        ctx.setFillColor(NSColor.fromHex(appearanceConfig.backgroundColor, alpha: max(0.18, appearanceConfig.backgroundOpacity)).cgColor)
        ctx.fillEllipse(in: faceRect)

        ctx.setStrokeColor(primary.withAlphaComponent(0.24).cgColor)
        ctx.setLineWidth(1.5)
        ctx.strokeEllipse(in: faceRect.insetBy(dx: 1, dy: 1))

        // Tick marks
        for i in 0..<60 {
            let isHour = i % 5 == 0
            if !isHour && radius < 48 { continue }
            let angle = (Double(i) / 60.0) * 2.0 * Double.pi - Double.pi / 2.0
            let outerR = radius - 6
            let innerR = isHour ? (radius - (i % 15 == 0 ? 15 : 11)) : (radius - 8)
            let p1 = CGPoint(x: center.x + CGFloat(cos(angle)) * innerR, y: center.y + CGFloat(sin(angle)) * innerR)
            let p2 = CGPoint(x: center.x + CGFloat(cos(angle)) * outerR, y: center.y + CGFloat(sin(angle)) * outerR)
            ctx.setStrokeColor((isHour ? primary : secondary).withAlphaComponent(isHour ? 0.75 : 0.30).cgColor)
            ctx.setLineWidth(isHour ? (i % 15 == 0 ? 2.2 : 1.5) : 0.8)
            ctx.setLineCap(.round)
            ctx.beginPath()
            ctx.move(to: p1)
            ctx.addLine(to: p2)
            ctx.strokePath()
        }

        // Hour hand
        drawHand(ctx: ctx, center: center, angle: snapshot.hourAngle, length: radius * 0.50, tail: radius * 0.08, width: max(3.0, radius * 0.048), color: primary)

        // Minute hand
        drawHand(ctx: ctx, center: center, angle: snapshot.minuteAngle, length: radius * 0.72, tail: radius * 0.10, width: max(2.2, radius * 0.032), color: primary.withAlphaComponent(0.92))

        // Second hand
        if clockSettings.showSeconds {
            drawHand(ctx: ctx, center: center, angle: snapshot.secondAngle, length: radius * 0.80, tail: radius * 0.18, width: max(1.2, radius * 0.016), color: accent)
        }

        // Center cap
        let capRadius = max(3.0, radius * 0.045)
        ctx.setFillColor(clockSettings.showSeconds ? accent.cgColor : primary.cgColor)
        ctx.fillEllipse(in: CGRect(x: center.x - capRadius, y: center.y - capRadius, width: capRadius * 2, height: capRadius * 2))

        ctx.restoreGState()
    }

    private func drawHand(ctx: CGContext, center: CGPoint, angle: Double, length: CGFloat, tail: CGFloat, width: CGFloat, color: NSColor) {
        // Flip coordinate system is top-left (y downward), so 12 o'clock is -pi/2
        let rad = angle - Double.pi / 2.0
        let dx = CGFloat(cos(rad))
        let dy = CGFloat(sin(rad))
        let start = CGPoint(x: center.x - dx * tail, y: center.y - dy * tail)
        let end = CGPoint(x: center.x + dx * length, y: center.y + dy * length)
        ctx.setStrokeColor(color.cgColor)
        ctx.setLineWidth(width)
        ctx.setLineCap(.round)
        ctx.beginPath()
        ctx.move(to: start)
        ctx.addLine(to: end)
        ctx.strokePath()
    }

    // MARK: - Font Resolution

    private func resolveTimeFont(size: CGFloat) -> NSFont {
        let weight = appearanceConfig.fontWeight.nsWeight
        let baseFont: NSFont
        let family = appearanceConfig.fontFamily.trimmingCharacters(in: .whitespacesAndNewlines)

        if appearanceConfig.typographyStyle == .technical || family == "SF Mono" {
            baseFont = NSFont.monospacedSystemFont(ofSize: size, weight: weight)
        } else if appearanceConfig.typographyStyle == .editorial && (family.isEmpty || family == "SF Pro Display") {
            let desc = NSFont.systemFont(ofSize: size, weight: weight).fontDescriptor.withDesign(.serif)
            baseFont = desc.flatMap { NSFont(descriptor: $0, size: size) } ?? NSFont.systemFont(ofSize: size, weight: weight)
        } else if appearanceConfig.typographyStyle == .display && (family.isEmpty || family == "SF Pro Display") {
            let desc = NSFont.systemFont(ofSize: size, weight: weight).fontDescriptor.withDesign(.rounded)
            baseFont = desc.flatMap { NSFont(descriptor: $0, size: size) } ?? NSFont.systemFont(ofSize: size, weight: weight)
        } else if family.isEmpty || family == "SF Pro Display" || family == "System" {
            baseFont = NSFont.systemFont(ofSize: size, weight: weight)
        } else {
            let candidate = NSFontManager.shared.font(
                withFamily: family,
                traits: weight.rawValue >= NSFont.Weight.semibold.rawValue ? .boldFontMask : [],
                weight: nsFontManagerWeight(for: appearanceConfig.fontWeight),
                size: size
            )
            baseFont = candidate ?? NSFont.systemFont(ofSize: size, weight: weight)
        }

        if clockSettings.tabularDigits {
            let tabularDesc = baseFont.fontDescriptor.addingAttributes([
                .featureSettings: [[
                    NSFontDescriptor.FeatureKey.typeIdentifier: kNumberSpacingType,
                    NSFontDescriptor.FeatureKey.selectorIdentifier: kMonospacedNumbersSelector
                ]]
            ])
            return NSFont(descriptor: tabularDesc, size: size) ?? baseFont
        }
        return baseFont
    }

    private func resolveSecondaryFont(size: CGFloat, weight: NSFont.Weight) -> NSFont {
        if appearanceConfig.typographyStyle == .technical {
            return NSFont.monospacedSystemFont(ofSize: size, weight: weight)
        }
        return NSFont.systemFont(ofSize: size, weight: weight)
    }

    private func nsFontManagerWeight(for token: FontWeightToken) -> Int {
        switch token {
        case .ultralight: return 1
        case .thin: return 2
        case .light: return 3
        case .regular: return 5
        case .medium: return 6
        case .semibold: return 8
        case .bold: return 9
        case .heavy: return 10
        case .black: return 12
        }
    }
}
