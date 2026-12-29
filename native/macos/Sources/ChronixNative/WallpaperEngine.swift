import AppKit
import AVFoundation
import CoreGraphics
import Foundation
import QuartzCore

/// Hardware-accelerated 4K live video & image wallpaper engine running directly
/// at `kCGDesktopWindowLevel` (behind Finder icons and Chronix widgets) with
/// GPU particle effects, energy-aware pausing, and optional 3D mouse parallax.
public final class WallpaperEngine {
    public static let shared = WallpaperEngine()

    private var windows: [String: WallpaperWindow] = [:]
    private var settings = WallpaperSettings()
    private var observers: [NSObjectProtocol] = []
    private var energyTimer: DispatchSourceTimer?
    private var parallaxMonitor: Any?
    private var lastSyncedStillId: String?
    public private(set) var pauseReason: String?

    public init() {}

    public func start() {
        registerObservers()
        startEnergyMonitor()
    }

    public func apply(settings: WallpaperSettings) {
        let prev = self.settings
        self.settings = settings

        guard settings.enabled, let activeItem = activeWallpaper(in: settings),
              FileManager.default.fileExists(atPath: activeItem.filePath) else {
            teardownWindows()
            pauseReason = nil
            updateParallaxMonitor(enabled: false)
            return
        }

        // Sync static still frame for macOS Lock Screen continuity when item changes
        if settings.syncLockScreenStill && lastSyncedStillId != activeItem.id {
            lastSyncedStillId = activeItem.id
            DispatchQueue.global(qos: .utility).async {
                _ = WallpaperImporter.syncDesktopAndLockScreenStill(for: activeItem)
            }
        }

        let desiredIds = Set(NSScreen.screens.map { DisplayManager.persistentDisplayId(for: $0) })
        for stale in Set(windows.keys).subtracting(desiredIds) {
            windows.removeValue(forKey: stale)?.shutdown()
        }

        for screen in NSScreen.screens {
            let sid = DisplayManager.persistentDisplayId(for: screen)
            if let existing = windows[sid] {
                existing.setFrame(screen.frame, display: false)
                existing.configure(item: activeItem, settings: settings, itemChanged: prev.activeId != settings.activeId)
            } else {
                let win = WallpaperWindow(screen: screen)
                win.configure(item: activeItem, settings: settings, itemChanged: true)
                win.orderBack(nil)
                windows[sid] = win
            }
        }

        updateParallaxMonitor(enabled: settings.parallax3d)
        evaluatePlaybackState()
    }

    public func currentPauseReason() -> String? {
        pauseReason
    }

    public func shutdown() {
        teardownWindows()
        updateParallaxMonitor(enabled: false)
        energyTimer?.cancel()
        energyTimer = nil
        for obs in observers {
            NSWorkspace.shared.notificationCenter.removeObserver(obs)
            NotificationCenter.default.removeObserver(obs)
        }
        observers.removeAll()
    }

    private func teardownWindows() {
        for (_, win) in windows {
            win.shutdown()
        }
        windows.removeAll()
    }

    private func activeWallpaper(in s: WallpaperSettings) -> WallpaperItem? {
        if let activeId = s.activeId, let match = s.items.first(where: { $0.id == activeId }) {
            return match
        }
        return s.items.first
    }

    private func evaluatePlaybackState() {
        guard settings.enabled, !windows.isEmpty else { return }

        var reason: String? = nil
        if settings.paused {
            reason = "paused"
        } else if settings.pauseInLowPowerMode && ProcessInfo.processInfo.isLowPowerModeEnabled {
            reason = "low power mode"
        } else if settings.pauseOnLowBattery {
            let m = SystemMetricsCollector.shared.sample()
            if m.batteryPresent, let pct = m.batteryPercent, pct < 20, !m.batteryCharging {
                reason = "low battery (\(pct)%)"
            }
        } else if settings.pauseWhenCovered && isActiveAppFullscreen() {
            reason = "screen covered"
        }

        pauseReason = reason
        let shouldPlay = (reason == nil)
        for (_, win) in windows {
            win.setPlaybackActive(shouldPlay, speed: Float(max(0.25, min(2.5, settings.playbackSpeed))))
        }
    }

    private func isActiveAppFullscreen() -> Bool {
        guard let activeApp = NSWorkspace.shared.frontmostApplication,
              activeApp.bundleIdentifier != Bundle.main.bundleIdentifier,
              activeApp.bundleIdentifier != "com.apple.finder" else {
            return false
        }
        guard let screenFrame = NSScreen.main?.frame else { return false }
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return false
        }
        for info in list {
            guard let pid = info[kCGWindowOwnerPID as String] as? Int32, pid == activeApp.processIdentifier,
                  let layer = info[kCGWindowLayer as String] as? Int, layer == 0,
                  let boundsDict = info[kCGWindowBounds as String] as? [String: CGFloat],
                  let w = boundsDict["Width"], let h = boundsDict["Height"] else {
                continue
            }
            if w >= screenFrame.width - 6 && h >= screenFrame.height - 6 {
                return true
            }
        }
        return false
    }

    private func updateParallaxMonitor(enabled: Bool) {
        if let monitor = parallaxMonitor {
            NSEvent.removeMonitor(monitor)
            parallaxMonitor = nil
        }
        guard enabled else {
            for (_, win) in windows {
                win.setParallaxOffset(dx: 0, dy: 0)
            }
            return
        }
        parallaxMonitor = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] _ in
            guard let self = self, let screen = NSScreen.main else { return }
            let loc = NSEvent.mouseLocation
            let nx = Double((loc.x - screen.frame.midX) / max(1, screen.frame.width / 2.0))
            let ny = Double((loc.y - screen.frame.midY) / max(1, screen.frame.height / 2.0))
            let dx = max(-1, min(1, nx)) * -14.0
            let dy = max(-1, min(1, ny)) * -10.0
            for (_, win) in self.windows {
                win.setParallaxOffset(dx: dx, dy: dy)
            }
        }
    }

    private func registerObservers() {
        let nc = NotificationCenter.default
        let wnc = NSWorkspace.shared.notificationCenter

        observers.append(nc.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            guard let self = self else { return }
            self.apply(settings: self.settings)
        })
        observers.append(nc.addObserver(forName: NSNotification.Name.NSProcessInfoPowerStateDidChange, object: nil, queue: .main) { [weak self] _ in
            self?.evaluatePlaybackState()
        })
        observers.append(wnc.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
            self?.windows.values.forEach { $0.setPlaybackActive(false, speed: 0) }
        })
        observers.append(wnc.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.evaluatePlaybackState()
        })
        observers.append(wnc.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] _ in
            self?.evaluatePlaybackState()
        })
    }

    private func startEnergyMonitor() {
        energyTimer?.cancel()
        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now() + .seconds(10), repeating: .seconds(15), leeway: .seconds(2))
        timer.setEventHandler { [weak self] in
            self?.evaluatePlaybackState()
        }
        energyTimer = timer
        timer.resume()
    }
}

final class WallpaperWindow: NSWindow {
    private let rootView = NSView()
    private let mediaHost = CALayer()
    private var playerLayer: AVPlayerLayer?
    private var queuePlayer: AVQueuePlayer?
    private var playerLooper: AVPlayerLooper?
    private var imageLayer: CALayer?
    private var emitterLayer: CAEmitterLayer?
    private var auroraLayer: CAGradientLayer?
    private var loadedItemId: String?

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    init(screen: NSScreen) {
        super.init(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        isOpaque = true
        backgroundColor = .black
        hasShadow = false
        ignoresMouseEvents = true
        isReleasedWhenClosed = false

        rootView.wantsLayer = true
        rootView.layer?.backgroundColor = NSColor.black.cgColor
        rootView.layer?.masksToBounds = true
        rootView.frame = NSRect(origin: .zero, size: screen.frame.size)
        rootView.autoresizingMask = [.width, .height]

        mediaHost.frame = rootView.bounds
        mediaHost.masksToBounds = true
        rootView.layer?.addSublayer(mediaHost)

        contentView = rootView
    }

    override func setFrame(_ frameRect: NSRect, display flag: Bool) {
        super.setFrame(frameRect, display: flag)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        mediaHost.frame = NSRect(origin: .zero, size: frameRect.size)
        playerLayer?.frame = mediaHost.bounds
        imageLayer?.frame = mediaHost.bounds
        emitterLayer?.frame = rootView.bounds
        emitterLayer?.emitterPosition = CGPoint(x: rootView.bounds.midX, y: rootView.bounds.maxY + 10)
        emitterLayer?.emitterSize = CGSize(width: rootView.bounds.width * 1.2, height: 1)
        auroraLayer?.frame = rootView.bounds
        CATransaction.commit()
    }

    func configure(item: WallpaperItem, settings: WallpaperSettings, itemChanged: Bool) {
        let gravity: AVLayerVideoGravity = {
            switch settings.fitMode {
            case .fill: return .resizeAspectFill
            case .fit: return .resizeAspect
            case .stretch: return .resize
            }
        }()

        if itemChanged || loadedItemId != item.id {
            loadedItemId = item.id
            clearMedia()
            let url = URL(fileURLWithPath: item.filePath)
            if item.mediaType == .video {
                let asset = AVURLAsset(url: url)
                let playerItem = AVPlayerItem(asset: asset)
                let player = AVQueuePlayer(playerItem: playerItem)
                player.isMuted = settings.muted
                player.preventsDisplaySleepDuringVideoPlayback = false
                player.actionAtItemEnd = .none
                let looper = AVPlayerLooper(player: player, templateItem: playerItem)

                let layer = AVPlayerLayer(player: player)
                layer.frame = mediaHost.bounds
                layer.videoGravity = gravity
                mediaHost.addSublayer(layer)

                self.queuePlayer = player
                self.playerLooper = looper
                self.playerLayer = layer
            } else {
                let layer = CALayer()
                layer.frame = mediaHost.bounds
                layer.contentsGravity = {
                    switch settings.fitMode {
                    case .fill: return .resizeAspectFill
                    case .fit: return .resizeAspect
                    case .stretch: return .resize
                    }
                }()
                if let img = NSImage(contentsOf: url) {
                    layer.contents = img
                }
                mediaHost.addSublayer(layer)
                self.imageLayer = layer
            }
        } else {
            playerLayer?.videoGravity = gravity
            queuePlayer?.isMuted = settings.muted
        }

        queuePlayer?.isMuted = settings.muted
        applyEffect(settings.effect, intensity: settings.effectIntensity)
    }

    func setPlaybackActive(_ active: Bool, speed: Float) {
        if active {
            queuePlayer?.playImmediately(atRate: max(0.25, speed))
        } else {
            queuePlayer?.pause()
        }
    }

    func setParallaxOffset(dx: Double, dy: Double) {
        CATransaction.begin()
        CATransaction.setAnimationDuration(0.16)
        var t = CATransform3DIdentity
        t = CATransform3DScale(t, 1.045, 1.045, 1.0)
        t = CATransform3DTranslate(t, CGFloat(dx), CGFloat(dy), 0)
        mediaHost.transform = t
        CATransaction.commit()
    }

    func shutdown() {
        clearMedia()
        emitterLayer?.removeFromSuperlayer()
        emitterLayer = nil
        auroraLayer?.removeFromSuperlayer()
        auroraLayer = nil
        orderOut(nil)
        close()
    }

    private func clearMedia() {
        queuePlayer?.pause()
        playerLooper?.disableLooping()
        playerLooper = nil
        playerLayer?.removeFromSuperlayer()
        playerLayer = nil
        queuePlayer = nil
        imageLayer?.removeFromSuperlayer()
        imageLayer = nil
    }

    private func applyEffect(_ effect: WallpaperEffect, intensity: Double) {
        emitterLayer?.removeFromSuperlayer()
        emitterLayer = nil
        auroraLayer?.removeFromSuperlayer()
        auroraLayer = nil

        let clamped = max(0.15, min(1.0, intensity))
        guard let rootLayer = rootView.layer else { return }

        switch effect {
        case .none:
            return
        case .aurora:
            let g = CAGradientLayer()
            g.frame = rootLayer.bounds
            g.colors = [
                NSColor(srgbRed: 0.08, green: 0.85, blue: 0.65, alpha: 0.22 * clamped).cgColor,
                NSColor(srgbRed: 0.24, green: 0.45, blue: 0.96, alpha: 0.18 * clamped).cgColor,
                NSColor.clear.cgColor
            ]
            g.locations = [0.0, 0.45, 1.0]
            g.startPoint = CGPoint(x: 0.0, y: 1.0)
            g.endPoint = CGPoint(x: 1.0, y: 0.0)
            let anim = CABasicAnimation(keyPath: "startPoint")
            anim.fromValue = CGPoint(x: 0.0, y: 1.0)
            anim.toValue = CGPoint(x: 0.7, y: 0.8)
            anim.duration = 9.0
            anim.autoreverses = true
            anim.repeatCount = .infinity
            g.add(anim, forKey: "aurora.drift")
            rootLayer.addSublayer(g)
            auroraLayer = g
        case .snow, .rain, .sakura, .fireflies, .stars:
            let emitter = CAEmitterLayer()
            emitter.frame = rootLayer.bounds
            emitter.emitterShape = effect == .stars || effect == .fireflies ? .rectangle : .line
            emitter.emitterPosition = effect == .stars || effect == .fireflies
                ? CGPoint(x: rootLayer.bounds.midX, y: rootLayer.bounds.midY)
                : CGPoint(x: rootLayer.bounds.midX, y: rootLayer.bounds.maxY + 12)
            emitter.emitterSize = effect == .stars || effect == .fireflies
                ? rootLayer.bounds.size
                : CGSize(width: rootLayer.bounds.width * 1.2, height: 1)

            let cell = CAEmitterCell()
            cell.contents = particleImage(for: effect)
            switch effect {
            case .snow:
                cell.birthRate = Float(28 * clamped)
                cell.lifetime = 14
                cell.velocity = 42
                cell.velocityRange = 22
                cell.emissionLongitude = -.pi / 2
                cell.emissionRange = 0.25
                cell.scale = 0.22
                cell.scaleRange = 0.14
                cell.alphaRange = 0.35
                cell.color = NSColor.white.withAlphaComponent(0.85).cgColor
            case .rain:
                cell.birthRate = Float(95 * clamped)
                cell.lifetime = 2.6
                cell.velocity = 540
                cell.velocityRange = 140
                cell.emissionLongitude = -.pi / 2 - 0.16
                cell.emissionRange = 0.03
                cell.scale = 0.32
                cell.color = NSColor(srgbRed: 0.72, green: 0.88, blue: 1.0, alpha: 0.45).cgColor
            case .sakura:
                cell.birthRate = Float(14 * clamped)
                cell.lifetime = 16
                cell.velocity = 36
                cell.velocityRange = 18
                cell.emissionLongitude = -.pi / 2 - 0.2
                cell.emissionRange = 0.35
                cell.spin = 1.4
                cell.spinRange = 1.8
                cell.scale = 0.28
                cell.scaleRange = 0.12
                cell.color = NSColor(srgbRed: 1.0, green: 0.72, blue: 0.82, alpha: 0.82).cgColor
            case .fireflies:
                cell.birthRate = Float(12 * clamped)
                cell.lifetime = 6.5
                cell.velocity = 14
                cell.velocityRange = 10
                cell.emissionRange = .pi * 2
                cell.scale = 0.24
                cell.scaleRange = 0.14
                cell.alphaSpeed = -0.14
                cell.color = NSColor(srgbRed: 0.99, green: 0.85, blue: 0.42, alpha: 0.88).cgColor
            case .stars:
                cell.birthRate = Float(22 * clamped)
                cell.lifetime = 5.0
                cell.velocity = 6
                cell.emissionRange = .pi * 2
                cell.scale = 0.14
                cell.scaleRange = 0.10
                cell.alphaSpeed = -0.18
                cell.color = NSColor.white.withAlphaComponent(0.9).cgColor
            default:
                break
            }
            emitter.emitterCells = [cell]
            rootLayer.addSublayer(emitter)
            emitterLayer = emitter
        }
    }

    private func particleImage(for effect: WallpaperEffect) -> CGImage? {
        let size = effect == .rain ? CGSize(width: 4, height: 42) : CGSize(width: 24, height: 24)
        let img = NSImage(size: size)
        img.lockFocus()
        if effect == .rain {
            NSColor.white.setFill()
            NSBezierPath(roundedRect: NSRect(origin: .zero, size: size), xRadius: 2, yRadius: 2).fill()
        } else if effect == .sakura {
            NSColor.white.setFill()
            NSBezierPath(ovalIn: NSRect(x: 4, y: 2, width: 16, height: 20)).fill()
        } else {
            let grad = NSGradient(starting: .white, ending: NSColor.white.withAlphaComponent(0))
            grad?.draw(in: NSRect(origin: .zero, size: size), relativeCenterPosition: .zero)
        }
        img.unlockFocus()
        return img.cgImage(forProposedRect: nil, context: nil, hints: nil)
    }
}
