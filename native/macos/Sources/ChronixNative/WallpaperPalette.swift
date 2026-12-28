import AppKit
import CoreGraphics
import Foundation
import ImageIO

public struct WallpaperPalette: Codable, Equatable {
    public let textColor: String
    public let secondaryColor: String
    public let accentColor: String
    public let backgroundColor: String
    public let borderColor: String
    public let luminance: Double
    public let isLightWallpaper: Bool
    public let sourcePath: String?
    public let sampledSuccessfully: Bool

    public static func fallback(reason: String? = nil) -> WallpaperPalette {
        WallpaperPalette(
            textColor: "#F5F7FA",
            secondaryColor: "#CBD5E1",
            accentColor: "#7DD3FC",
            backgroundColor: "#0E1117",
            borderColor: "#FFFFFF",
            luminance: 0.14,
            isLightWallpaper: false,
            sourcePath: reason,
            sampledSuccessfully: false
        )
    }
}

/// Samples the active macOS desktop wallpaper into a tiny 48x27 RGBA thumbnail
/// via ImageIO and derives a high-contrast, color-harmonized widget palette.
public enum WallpaperPaletteSampler {
    public static func sample(for screen: NSScreen? = NSScreen.main ?? NSScreen.screens.first) -> WallpaperPalette {
        guard let screen = screen,
              let url = NSWorkspace.shared.desktopImageURL(for: screen) else {
            return .fallback(reason: "unavailable")
        }
        guard let image = loadThumbnail(from: url, maxPixelSize: 64) else {
            return .fallback(reason: url.lastPathComponent)
        }
        return extractPalette(from: image, sourcePath: url.path)
    }

    public static func loadThumbnail(from url: URL, maxPixelSize: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
            kCGImageSourceShouldCache: false
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    /// Pure deterministic palette extractor testable with synthetic CGImages.
    public static func extractPalette(from image: CGImage, sourcePath: String? = nil) -> WallpaperPalette {
        let w = 48
        let h = 27
        let bytesPerPixel = 4
        var pixels = [UInt8](repeating: 0, count: w * h * bytesPerPixel)
        let colorSpace = CGColorSpaceCreateDeviceRGB()

        guard let ctx = CGContext(
            data: &pixels,
            width: w,
            height: h,
            bitsPerComponent: 8,
            bytesPerRow: w * bytesPerPixel,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return .fallback(reason: sourcePath)
        }

        ctx.interpolationQuality = .low
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))

        var sumR = 0.0, sumG = 0.0, sumB = 0.0
        var sumLum = 0.0
        var hueBuckets = Array(repeating: (weight: 0.0, r: 0.0, g: 0.0, b: 0.0), count: 12)
        let count = Double(w * h)

        for i in stride(from: 0, to: pixels.count, by: 4) {
            let r = Double(pixels[i]) / 255.0
            let g = Double(pixels[i + 1]) / 255.0
            let b = Double(pixels[i + 2]) / 255.0
            sumR += r; sumG += g; sumB += b
            sumLum += (0.2126 * r + 0.7152 * g + 0.0722 * b)

            let color = NSColor(srgbRed: r, green: g, blue: b, alpha: 1.0)
            var hue: CGFloat = 0, sat: CGFloat = 0, bri: CGFloat = 0, alpha: CGFloat = 0
            color.getHue(&hue, saturation: &sat, brightness: &bri, alpha: &alpha)
            if sat > 0.18 && bri > 0.18 {
                let bucket = min(11, Int(Double(hue) * 12.0))
                let weight = Double(sat * bri)
                hueBuckets[bucket].weight += weight
                hueBuckets[bucket].r += r * weight
                hueBuckets[bucket].g += g * weight
                hueBuckets[bucket].b += b * weight
            }
        }

        let avgR = sumR / count
        let avgG = sumG / count
        let avgB = sumB / count
        let meanLum = sumLum / count
        let isLight = meanLum > 0.58

        // Pick highest saturation-weighted dominant hue bucket as accent
        let bestBucket = hueBuckets.max(by: { $0.weight < $1.weight })
        let rawAccent: NSColor
        if let best = bestBucket, best.weight > 0.5 {
            rawAccent = NSColor(
                srgbRed: best.r / best.weight,
                green: best.g / best.weight,
                blue: best.b / best.weight,
                alpha: 1.0
            )
        } else {
            rawAccent = NSColor(srgbRed: 0.49, green: 0.83, blue: 0.99, alpha: 1.0)
        }

        // Boost accent legibility against wallpaper brightness
        var ah: CGFloat = 0, asat: CGFloat = 0, abri: CGFloat = 0, aa: CGFloat = 0
        rawAccent.getHue(&ah, saturation: &asat, brightness: &abri, alpha: &aa)
        let tunedAccent = NSColor(
            hue: ah,
            saturation: min(0.85, max(0.45, asat)),
            brightness: isLight ? min(0.62, max(0.32, abri * 0.72)) : min(0.98, max(0.76, abri)),
            alpha: 1.0
        )

        let text = isLight ? "#0F172A" : "#F8FAFC"
        let secondary = isLight ? "#334155" : "#CBD5E1"
        let bg = isLight
            ? NSColor(srgbRed: 0.88 + avgR * 0.12, green: 0.90 + avgG * 0.10, blue: 0.92 + avgB * 0.08, alpha: 1.0).toHexString()
            : NSColor(srgbRed: avgR * 0.24, green: avgG * 0.24, blue: avgB * 0.28, alpha: 1.0).toHexString()
        let border = isLight ? "#0F172A" : "#FFFFFF"

        return WallpaperPalette(
            textColor: text,
            secondaryColor: secondary,
            accentColor: tunedAccent.toHexString(),
            backgroundColor: bg,
            borderColor: border,
            luminance: (meanLum * 1000).rounded() / 1000,
            isLightWallpaper: isLight,
            sourcePath: sourcePath,
            sampledSuccessfully: true
        )
    }
}
