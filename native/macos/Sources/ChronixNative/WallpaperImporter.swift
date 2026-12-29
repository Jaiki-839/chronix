import AppKit
import AVFoundation
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

public enum WallpaperImporter {
    public static var storageDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        return base.appendingPathComponent("Chronix/Wallpapers", isDirectory: true)
    }

    public static var thumbnailsDirectory: URL {
        storageDirectory.appendingPathComponent("Thumbnails", isDirectory: true)
    }

    public static let supportedVideoExtensions: Set<String> = ["mp4", "mov", "m4v", "qt"]
    public static let supportedImageExtensions: Set<String> = ["png", "jpg", "jpeg", "heic", "heif", "webp", "tiff", "gif"]

    public static func ensureDirectories() throws {
        try FileManager.default.createDirectory(at: storageDirectory, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: thumbnailsDirectory, withIntermediateDirectories: true)
    }

    public static func importFile(sourceURL: URL) throws -> WallpaperItem {
        try ensureDirectories()
        let ext = sourceURL.pathExtension.lowercased()
        let isVideo = supportedVideoExtensions.contains(ext)
        let isImage = supportedImageExtensions.contains(ext)
        guard isVideo || isImage else {
            throw NSError(domain: "ChronixWallpaper", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Unsupported format '.\(ext)'. Use MP4, MOV, M4V, PNG, JPG, HEIC, or WEBP."
            ])
        }

        let id = "wp-\(String(UUID().uuidString.prefix(8)).lowercased())"
        let cleanTitle = sourceURL.deletingPathExtension().lastPathComponent
        let destURL = storageDirectory.appendingPathComponent("\(id).\(ext)")
        if FileManager.default.fileExists(atPath: destURL.path) {
            try FileManager.default.removeItem(at: destURL)
        }
        try FileManager.default.copyItem(at: sourceURL, to: destURL)

        let attrs = try FileManager.default.attributesOfItem(atPath: destURL.path)
        let fileSize = (attrs[.size] as? NSNumber)?.uint64Value ?? 0
        let thumbURL = thumbnailsDirectory.appendingPathComponent("\(id).jpg")

        var width = 0
        var height = 0
        var duration = 0.0
        var savedThumb: String? = nil

        if isVideo {
            let asset = AVURLAsset(url: destURL)
            let durSec = CMTimeGetSeconds(asset.duration)
            if durSec.isFinite && durSec > 0 {
                duration = (durSec * 10).rounded() / 10
            }
            if let track = asset.tracks(withMediaType: .video).first {
                let transformed = track.naturalSize.applying(track.preferredTransform)
                width = Int(abs(transformed.width).rounded())
                height = Int(abs(transformed.height).rounded())
            }
            let gen = AVAssetImageGenerator(asset: asset)
            gen.appliesPreferredTrackTransform = true
            gen.maximumSize = CGSize(width: 960, height: 540)
            let frameTime = CMTime(seconds: min(0.5, max(0.0, duration * 0.1)), preferredTimescale: 600)
            if let cgImage = try? gen.copyCGImage(at: frameTime, actualTime: nil),
               saveJPEG(cgImage: cgImage, to: thumbURL, quality: 0.82) {
                savedThumb = thumbURL.path
            }
        } else {
            if let src = CGImageSourceCreateWithURL(destURL as CFURL, nil) {
                if let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any] {
                    width = (props[kCGImagePropertyPixelWidth] as? Int) ?? 0
                    height = (props[kCGImagePropertyPixelHeight] as? Int) ?? 0
                }
                let opts: [CFString: Any] = [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceThumbnailMaxPixelSize: 960
                ]
                if let thumb = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary),
                   saveJPEG(cgImage: thumb, to: thumbURL, quality: 0.82) {
                    savedThumb = thumbURL.path
                }
            }
        }

        return WallpaperItem(
            id: id,
            title: cleanTitle,
            filePath: destURL.path,
            thumbnailPath: savedThumb,
            mediaType: isVideo ? .video : .image,
            width: width,
            height: height,
            fileSizeBytes: fileSize,
            durationSeconds: duration,
            addedAtEpoch: Date().timeIntervalSince1970
        )
    }

    public static func extractLockScreenStill(from item: WallpaperItem) -> URL? {
        try? ensureDirectories()
        let outURL = storageDirectory.appendingPathComponent("\(item.id)-still.jpg")
        let srcURL = URL(fileURLWithPath: item.filePath)
        if item.mediaType == .image {
            return srcURL
        }
        let asset = AVURLAsset(url: srcURL)
        let gen = AVAssetImageGenerator(asset: asset)
        gen.appliesPreferredTrackTransform = true
        let durSec = CMTimeGetSeconds(asset.duration)
        let t = CMTime(seconds: (durSec.isFinite && durSec > 0) ? min(1.0, durSec * 0.15) : 0, preferredTimescale: 600)
        guard let cg = try? gen.copyCGImage(at: t, actualTime: nil),
              saveJPEG(cgImage: cg, to: outURL, quality: 0.90) else {
            return nil
        }
        return outURL
    }

    public static func syncDesktopAndLockScreenStill(for item: WallpaperItem) -> Bool {
        guard let stillURL = extractLockScreenStill(from: item) else { return false }
        var ok = false
        for screen in NSScreen.screens {
            do {
                try NSWorkspace.shared.setDesktopImageURL(stillURL, for: screen, options: [:])
                ok = true
            } catch {
                NSLog("[Chronix] Could not set desktop still: %@", error.localizedDescription)
            }
        }
        return ok
    }

    public static func pickFilesInteractive() -> [String] {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        app.activate(ignoringOtherApps: true)

        let panel = NSOpenPanel()
        panel.title = "Choose 4K Video or Image Wallpaper"
        panel.message = "Supports MP4, MOV, M4V (up to 4K), HEIC, PNG, JPG, and WEBP."
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        var types: [UTType] = [.mpeg4Movie, .quickTimeMovie, .movie, .png, .jpeg, .heic, .tiff, .gif]
        if let webp = UTType(filenameExtension: "webp") {
            types.append(webp)
        }
        panel.allowedContentTypes = types
        guard panel.runModal() == .OK else { return [] }
        return panel.urls.map { $0.path }
    }

    private static func saveJPEG(cgImage: CGImage, to url: URL, quality: Double) -> Bool {
        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil) else {
            return false
        }
        CGImageDestinationAddImage(dest, cgImage, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        return CGImageDestinationFinalize(dest)
    }
}
