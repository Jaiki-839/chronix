import CoreGraphics
import Foundation

/// Vector-drawn futuristic broken-stroke display glyphs inspired by classic
/// Rainmeter Mond / Anurati weekday headers. Zero external font files required;
/// renders razor-sharp on Retina Apple Silicon displays.
public enum GeometricGlyphRenderer {
    public static let supportedLetters: Set<Character> = [
        "A", "D", "E", "F", "H", "I", "M", "N", "O", "R", "S", "T", "U", "W", "Y"
    ]

    public static func canRender(_ text: String) -> Bool {
        let upper = text.uppercased()
        return !upper.isEmpty && upper.allSatisfy { supportedLetters.contains($0) || $0 == " " }
    }

    public static func draw(
        text: String,
        in rect: NSRect,
        color: CGColor,
        strokeWidth: CGFloat? = nil,
        trackingRatio: CGFloat = 0.72,
        stencilStyle: Bool = false,
        ctx: CGContext
    ) {
        let chars = Array(text.uppercased())
        guard !chars.isEmpty else { return }

        let unitHeight = max(14.0, rect.height)
        let glyphW = unitHeight * 0.78
        let gap = unitHeight * trackingRatio
        let totalW = CGFloat(chars.count) * glyphW + CGFloat(max(0, chars.count - 1)) * gap
        let scale = totalW > rect.width ? (rect.width / totalW) : 1.0

        let drawH = unitHeight * scale
        let drawW = glyphW * scale
        let drawGap = gap * scale
        let finalW = CGFloat(chars.count) * drawW + CGFloat(max(0, chars.count - 1)) * drawGap
        var cursorX = rect.midX - finalW / 2.0
        let originY = rect.midY - drawH / 2.0
        let lw = strokeWidth.map { $0 * scale } ?? max(2.2, drawH * (stencilStyle ? 0.085 : 0.115))

        ctx.saveGState()
        ctx.setStrokeColor(color)
        ctx.setLineWidth(lw)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        for ch in chars {
            let box = CGRect(x: cursorX, y: originY, width: drawW, height: drawH)
            if ch != " " {
                drawGlyph(ch, in: box, stencil: stencilStyle, ctx: ctx)
            }
            cursorX += drawW + drawGap
        }

        ctx.restoreGState()
    }

    // Coordinates are normalized to (0..1, 0..1) with top-left origin (isFlipped == true).
    private static func drawGlyph(_ ch: Character, in r: CGRect, stencil: Bool, ctx: CGContext) {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height)
        }

        ctx.beginPath()
        switch ch {
        case "A":
            // Iconic Mond chevron A without crossbar
            ctx.move(to: p(0.08, 0.94))
            ctx.addLine(to: p(0.50, 0.08))
            ctx.addLine(to: p(0.92, 0.94))
        case "D":
            // Open-stem rounded D
            ctx.move(to: p(0.18, 0.08))
            ctx.addLine(to: p(0.48, 0.08))
            ctx.addCurve(to: p(0.48, 0.94), control1: p(0.98, 0.08), control2: p(0.98, 0.94))
            ctx.addLine(to: p(0.18, 0.94))
            if !stencil {
                ctx.move(to: p(0.18, 0.34))
                ctx.addLine(to: p(0.18, 0.68))
            }
        case "E":
            // Minimal detached horizontal bars
            ctx.move(to: p(0.16, 0.08))
            ctx.addLine(to: p(0.84, 0.08))
            ctx.move(to: p(0.16, 0.51))
            ctx.addLine(to: p(0.68, 0.51))
            ctx.move(to: p(0.16, 0.94))
            ctx.addLine(to: p(0.84, 0.94))
        case "F":
            ctx.move(to: p(0.20, 0.94))
            ctx.addLine(to: p(0.20, 0.08))
            ctx.addLine(to: p(0.84, 0.08))
            ctx.move(to: p(0.38, 0.52))
            ctx.addLine(to: p(0.72, 0.52))
        case "H":
            ctx.move(to: p(0.16, 0.08))
            ctx.addLine(to: p(0.16, 0.94))
            ctx.move(to: p(0.84, 0.08))
            ctx.addLine(to: p(0.84, 0.94))
            ctx.move(to: p(0.32, 0.51))
            ctx.addLine(to: p(0.68, 0.51))
        case "I":
            ctx.move(to: p(0.50, 0.08))
            ctx.addLine(to: p(0.50, 0.94))
        case "M":
            ctx.move(to: p(0.08, 0.94))
            ctx.addLine(to: p(0.08, 0.08))
            ctx.addLine(to: p(0.50, 0.56))
            ctx.addLine(to: p(0.92, 0.08))
            ctx.addLine(to: p(0.92, 0.94))
        case "N":
            ctx.move(to: p(0.14, 0.94))
            ctx.addLine(to: p(0.14, 0.08))
            ctx.addLine(to: p(0.86, 0.94))
            ctx.addLine(to: p(0.86, 0.08))
        case "O":
            ctx.addEllipse(in: CGRect(x: r.minX + r.width * 0.08, y: r.minY + r.height * 0.08, width: r.width * 0.84, height: r.height * 0.86))
        case "R":
            // Futuristic R with open left lower stem
            ctx.move(to: p(0.18, 0.08))
            ctx.addLine(to: p(0.56, 0.08))
            ctx.addCurve(to: p(0.56, 0.54), control1: p(0.92, 0.08), control2: p(0.92, 0.54))
            ctx.addLine(to: p(0.26, 0.54))
            ctx.move(to: p(0.50, 0.54))
            ctx.addLine(to: p(0.84, 0.94))
            ctx.move(to: p(0.18, 0.34))
            ctx.addLine(to: p(0.18, 0.94))
        case "S":
            // Clean dual-curve futuristic S
            ctx.move(to: p(0.84, 0.16))
            ctx.addCurve(to: p(0.16, 0.28), control1: p(0.54, 0.0), control2: p(0.12, 0.06))
            ctx.addCurve(to: p(0.52, 0.51), control1: p(0.16, 0.44), control2: p(0.32, 0.48))
            ctx.addCurve(to: p(0.86, 0.74), control1: p(0.72, 0.54), control2: p(0.88, 0.58))
            ctx.addCurve(to: p(0.14, 0.84), control1: p(0.86, 0.96), control2: p(0.42, 1.0))
        case "T":
            ctx.move(to: p(0.08, 0.08))
            ctx.addLine(to: p(0.92, 0.08))
            ctx.move(to: p(0.50, stencil ? 0.26 : 0.20))
            ctx.addLine(to: p(0.50, 0.94))
        case "U":
            ctx.move(to: p(0.16, 0.08))
            ctx.addLine(to: p(0.16, 0.56))
            ctx.addCurve(to: p(0.84, 0.56), control1: p(0.16, 1.02), control2: p(0.84, 1.02))
            ctx.addLine(to: p(0.84, 0.08))
        case "W":
            ctx.move(to: p(0.04, 0.08))
            ctx.addLine(to: p(0.26, 0.94))
            ctx.addLine(to: p(0.50, 0.42))
            ctx.addLine(to: p(0.74, 0.94))
            ctx.addLine(to: p(0.96, 0.08))
        case "Y":
            ctx.move(to: p(0.10, 0.08))
            ctx.addLine(to: p(0.50, 0.54))
            ctx.addLine(to: p(0.90, 0.08))
            ctx.move(to: p(0.50, stencil ? 0.66 : 0.54))
            ctx.addLine(to: p(0.50, 0.94))
        default:
            break
        }
        ctx.strokePath()
    }
}
