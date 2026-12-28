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

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
