import AppKit
import ChronixNative
import Foundation

let args = CommandLine.arguments
if args.contains("--sample-wallpaper") {
    let palette = WallpaperPaletteSampler.sample()
    if let data = try? JSONEncoder().encode(palette), let json = String(data: data, encoding: .utf8) {
        print(json)
    }
    exit(0)
}
if args.contains("--sample-metrics") {
    let _ = SystemMetricsCollector.shared.sample()
    Thread.sleep(forTimeInterval: 0.45)
    let metrics = SystemMetricsCollector.shared.sample()
    if let data = try? JSONEncoder().encode(metrics), let json = String(data: data, encoding: .utf8) {
        print(json)
    }
    exit(0)
}
if args.contains("--pick-wallpaper") {
    let paths = WallpaperImporter.pickFilesInteractive()
    if let data = try? JSONEncoder().encode(paths), let json = String(data: data, encoding: .utf8) {
        print(json)
    } else {
        print("[]")
    }
    exit(0)
}
if let idx = args.firstIndex(of: "--import-wallpaper"), idx + 1 < args.count {
    let srcURL = URL(fileURLWithPath: args[idx + 1])
    do {
        let item = try WallpaperImporter.importFile(sourceURL: srcURL)
        let data = try JSONEncoder().encode(item)
        if let json = String(data: data, encoding: .utf8) {
            print(json)
        }
        exit(0)
    } catch {
        fputs("\(error.localizedDescription)\n", stderr)
        exit(1)
    }
}
if let idx = args.firstIndex(of: "--sync-lockscreen"), idx + 1 < args.count {
    let filePath = args[idx + 1]
    let ext = URL(fileURLWithPath: filePath).pathExtension.lowercased()
    let isVideo = WallpaperImporter.supportedVideoExtensions.contains(ext)
    let item = WallpaperItem(
        id: URL(fileURLWithPath: filePath).deletingPathExtension().lastPathComponent,
        title: "Chronix Wallpaper",
        filePath: filePath,
        mediaType: isVideo ? .video : .image
    )
    let ok = WallpaperImporter.syncDesktopAndLockScreenStill(for: item)
    print(ok ? "{\"ok\":true}" : "{\"ok\":false}")
    exit(ok ? 0 : 1)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
