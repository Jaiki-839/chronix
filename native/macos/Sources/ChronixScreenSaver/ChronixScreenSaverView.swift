import AppKit
import AVFoundation
import Foundation
import os.log
import ScreenSaver

private let saverLog = OSLog(subsystem: "dev.chronix.screensaver", category: "playback")

private struct BundledMeta: Decodable {
    let mediaType: String
    let fileName: String
    let playbackSpeed: Double?
    let fitMode: String?
}

/// Real macOS ScreenSaverView that plays Chronix's active 4K live wallpaper
/// directly from its own bundle `Contents/Resources/` so macOS's sandboxed
/// `legacyScreenSaver` process ALWAYS has read access with zero TCC denial.
@objc(ChronixScreenSaverView)
public final class ChronixScreenSaverView: ScreenSaverView {
    private var queuePlayer: AVQueuePlayer?
    private var playerLooper: AVPlayerLooper?
    private var playerLayer: AVPlayerLayer?
    private var imageLayer: CALayer?
    private var fallbackLabel: NSTextField?

    public override var isOpaque: Bool { true }

    public override init?(frame: NSRect, isPreview: Bool) {
        super.init(frame: frame, isPreview: isPreview)
        commonInit()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    private func commonInit() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.cgColor
        animationTimeInterval = 1.0 / 30.0
        loadActiveWallpaper()
    }

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil {
            if queuePlayer == nil && imageLayer == nil {
                loadActiveWallpaper()
            }
            updateLayerFrames()
            queuePlayer?.play()
        }
    }

    public override func startAnimation() {
        super.startAnimation()
        if queuePlayer == nil && imageLayer == nil {
            loadActiveWallpaper()
        }
        updateLayerFrames()
        queuePlayer?.play()
        os_log("ChronixLive startAnimation invoked (hasPlayer=%d)", log: saverLog, type: .info, queuePlayer != nil ? 1 : 0)
    }

    public override func stopAnimation() {
        queuePlayer?.pause()
        super.stopAnimation()
    }

    public override func animateOneFrame() {
        if let player = queuePlayer, player.rate == 0 {
            player.play()
        }
    }

    public override func layout() {
        super.layout()
        updateLayerFrames()
    }

    private func updateLayerFrames() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        playerLayer?.frame = bounds
        imageLayer?.frame = bounds
        CATransaction.commit()
    }

    private func loadActiveWallpaper() {
        teardown()
        let bundle = Bundle(for: ChronixScreenSaverView.self)
        guard let resURL = bundle.resourceURL else {
            showFallback("Chronix Live\nMissing Resources")
            return
        }

        // 1. Primary path: bundled active wallpaper inside ChronixLive.saver/Contents/Resources/
        //    (always readable inside macOS legacyScreenSaver sandbox).
        var targetURL: URL? = nil
        var mediaType = "video"
        var speed: Float = 1.0
        var fitMode = "fill"

        let metaURL = resURL.appendingPathComponent("meta.json")
        if let data = try? Data(contentsOf: metaURL),
           let meta = try? JSONDecoder().decode(BundledMeta.self, from: data) {
            let candidate = resURL.appendingPathComponent(meta.fileName)
            if FileManager.default.fileExists(atPath: candidate.path) {
                targetURL = candidate
                mediaType = meta.mediaType
                speed = Float(max(0.25, min(2.5, meta.playbackSpeed ?? 1.0)))
                fitMode = meta.fitMode ?? "fill"
            }
        }

        if targetURL == nil {
            for ext in ["mp4", "mov", "m4v"] {
                let c = resURL.appendingPathComponent("active.\(ext)")
                if FileManager.default.fileExists(atPath: c.path) {
                    targetURL = c
                    mediaType = "video"
                    break
                }
            }
        }

        guard let url = targetURL else {
            showFallback("Chronix Live\nClick 'Update Lock Screen Video' in Chronix Studio")
            return
        }

        let gravity: AVLayerVideoGravity = {
            switch fitMode {
            case "fit": return .resizeAspect
            case "stretch": return .resize
            default: return .resizeAspectFill
            }
        }()

        if mediaType == "video" {
            let asset = AVURLAsset(url: url)
            let item = AVPlayerItem(asset: asset)
            let player = AVQueuePlayer(playerItem: item)
            player.isMuted = true
            player.actionAtItemEnd = .none
            player.preventsDisplaySleepDuringVideoPlayback = false
            let looper = AVPlayerLooper(player: player, templateItem: item)

            let pLayer = AVPlayerLayer(player: player)
            pLayer.frame = bounds
            pLayer.videoGravity = gravity
            layer?.addSublayer(pLayer)

            self.queuePlayer = player
            self.playerLooper = looper
            self.playerLayer = pLayer
            player.playImmediately(atRate: speed)
            os_log("ChronixLive loaded bundled video: %{public}@", log: saverLog, type: .info, url.lastPathComponent)
        } else {
            let imgLayer = CALayer()
            imgLayer.frame = bounds
            imgLayer.contentsGravity = {
                switch fitMode {
                case "fit": return .resizeAspect
                case "stretch": return .resize
                default: return .resizeAspectFill
                }
            }()
            imgLayer.contents = NSImage(contentsOf: url)
            layer?.addSublayer(imgLayer)
            self.imageLayer = imgLayer
        }
    }

    private func showFallback(_ text: String) {
        let label = NSTextField(labelWithString: text)
        label.alignment = .center
        label.textColor = NSColor(white: 0.9, alpha: 1.0)
        label.font = NSFont.systemFont(ofSize: isPreview ? 10 : 22, weight: .light)
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: centerXAnchor),
            label.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
        fallbackLabel = label
    }

    private func teardown() {
        queuePlayer?.pause()
        playerLooper?.disableLooping()
        playerLooper = nil
        playerLayer?.removeFromSuperlayer()
        playerLayer = nil
        queuePlayer = nil
        imageLayer?.removeFromSuperlayer()
        imageLayer = nil
        fallbackLabel?.removeFromSuperview()
        fallbackLabel = nil
    }
}
