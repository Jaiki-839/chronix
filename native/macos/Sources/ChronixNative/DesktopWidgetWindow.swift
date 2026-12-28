import AppKit
import CoreGraphics
import Foundation

public final class WidgetContainerView: NSView {
    private let effectView = NSVisualEffectView()
    private let tintView = NSView()
    private let clockView = ClockContentView()
    private let systemView = SystemWidgetView()
    private let shimmerLayer = CAGradientLayer()
    private let resizeGrip = ResizeGripView()
    private let hoverOutlineLayer = CALayer()
    private var trackingArea: NSTrackingArea?

    public var isLocked: Bool = false {
        didSet { updateInteractiveChrome() }
    }
    public var isClickThrough: Bool = false {
        didSet { updateInteractiveChrome() }
    }
    public var onDragEnded: ((NSRect) -> Void)?
    public var onResizeEnded: ((NSRect) -> Void)?

    private var isHovered = false
    private var dragStartMouseScreen = NSPoint.zero
    private var dragStartWindowOrigin = NSPoint.zero
    private var isDragging = false

    private var isResizing = false
    private var resizeStartMouseScreen = NSPoint.zero
    private var resizeStartWindowFrame = NSRect.zero

    public override var isOpaque: Bool { false }
    public override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupHierarchy()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupHierarchy()
    }

    private func setupHierarchy() {
        wantsLayer = true
        layer?.masksToBounds = true
        layer?.backgroundColor = NSColor.clear.cgColor

        effectView.blendingMode = .behindWindow
        effectView.state = .active
        effectView.wantsLayer = true
        effectView.autoresizingMask = [.width, .height]
        effectView.frame = bounds
        addSubview(effectView)

        tintView.wantsLayer = true
        tintView.autoresizingMask = [.width, .height]
        tintView.frame = bounds
        addSubview(tintView)

        clockView.autoresizingMask = [.width, .height]
        clockView.frame = bounds
        addSubview(clockView)

        systemView.autoresizingMask = [.width, .height]
        systemView.frame = bounds
        systemView.isHidden = true
        addSubview(systemView)

        shimmerLayer.colors = [
            NSColor.clear.cgColor,
            NSColor.white.withAlphaComponent(0.18).cgColor,
            NSColor.clear.cgColor
        ]
        shimmerLayer.locations = [0.0, 0.5, 1.0]
        shimmerLayer.startPoint = CGPoint(x: 0.0, y: 0.2)
        shimmerLayer.endPoint = CGPoint(x: 1.0, y: 0.8)
        shimmerLayer.isHidden = true
        layer?.addSublayer(shimmerLayer)

        hoverOutlineLayer.borderWidth = 1.0
        hoverOutlineLayer.borderColor = NSColor(srgbRed: 0.49, green: 0.83, blue: 0.99, alpha: 0.55).cgColor
        hoverOutlineLayer.backgroundColor = NSColor.clear.cgColor
        hoverOutlineLayer.isHidden = true
        layer?.addSublayer(hoverOutlineLayer)

        resizeGrip.frame = NSRect(x: bounds.width - 18, y: 0, width: 18, height: 18)
        resizeGrip.autoresizingMask = [.minXMargin, .maxYMargin]
        resizeGrip.isHidden = true
        addSubview(resizeGrip)
    }

    public override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        hoverOutlineLayer.frame = bounds
        hoverOutlineLayer.cornerRadius = layer?.cornerRadius ?? 0
        shimmerLayer.frame = bounds
        shimmerLayer.cornerRadius = layer?.cornerRadius ?? 0
        CATransaction.commit()
    }

    public override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let existing = trackingArea {
            removeTrackingArea(existing)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingArea = area
    }

    public func apply(widget: WidgetInstance) {
        var resolvedAppearance = widget.appearance
        if resolvedAppearance.adaptiveWallpaper {
            let palette = WallpaperPaletteSampler.sample(for: window?.screen)
            // Only override user colors when a real wallpaper was actually readable.
            if palette.sampledSuccessfully {
                resolvedAppearance.textColor = palette.textColor
                resolvedAppearance.secondaryColor = palette.secondaryColor
                resolvedAppearance.accentColor = palette.accentColor
                resolvedAppearance.backgroundColor = palette.backgroundColor
                resolvedAppearance.borderColor = palette.borderColor
            }
        }
        isLocked = widget.interaction.locked
        isClickThrough = widget.interaction.clickThrough

        let radius = CGFloat(max(0, resolvedAppearance.cornerRadius))
        layer?.cornerRadius = radius
        layer?.cornerCurve = .continuous
        effectView.wantsLayer = true
        effectView.layer?.cornerRadius = radius
        effectView.layer?.cornerCurve = .continuous
        effectView.layer?.masksToBounds = true
        tintView.wantsLayer = true
        tintView.layer?.cornerRadius = radius
        tintView.layer?.cornerCurve = .continuous
        tintView.layer?.masksToBounds = true

        if resolvedAppearance.blurEnabled {
            let material = resolvedAppearance.blurMaterial.nsMaterial ?? .hudWindow
            effectView.isHidden = false
            effectView.blendingMode = .behindWindow
            effectView.state = .active
            effectView.material = material
            effectView.alphaValue = CGFloat(max(0.15, min(1.0, resolvedAppearance.opacity)))
        } else {
            effectView.isHidden = true
        }

        let bgColor = NSColor.fromHex(resolvedAppearance.backgroundColor, alpha: resolvedAppearance.backgroundOpacity)
        tintView.layer?.backgroundColor = bgColor.cgColor

        if resolvedAppearance.borderWidth > 0 {
            tintView.layer?.borderWidth = CGFloat(resolvedAppearance.borderWidth)
            tintView.layer?.borderColor = NSColor.fromHex(resolvedAppearance.borderColor, alpha: 0.42).cgColor
        } else {
            tintView.layer?.borderWidth = 0
            tintView.layer?.borderColor = nil
        }

        // Real 3D perspective tilt & depth shadow via Core Animation
        apply3DTransform(
            enabled: resolvedAppearance.enable3d,
            tiltX: resolvedAppearance.tiltX,
            tiltY: resolvedAppearance.tiltY,
            depth: resolvedAppearance.depth3d
        )

        // GPU-composited animations (zero idle polling CPU cost)
        applyAnimation(
            preset: resolvedAppearance.animation,
            speed: resolvedAppearance.animationSpeed,
            accentHex: resolvedAppearance.accentColor
        )

        if widget.kind == .clock {
            clockView.isHidden = false
            systemView.isHidden = true
            let clockSettings = widget.clock ?? ClockSettings()
            clockView.configure(appearance: resolvedAppearance, clock: clockSettings)
            clockView.updateTime(date: Date())
        } else {
            clockView.isHidden = true
            systemView.isHidden = false
            var adapted = widget
            adapted.appearance = resolvedAppearance
            systemView.configure(widget: adapted)
            systemView.refreshMetrics()
        }
    }

    private func apply3DTransform(enabled: Bool, tiltX: Double, tiltY: Double, depth: Double) {
        guard let rootLayer = layer else { return }
        CATransaction.begin()
        CATransaction.setAnimationDuration(0.18)
        let centerAnchor = CGPoint(x: 0.5, y: 0.5)
        let prevPos = CGPoint(x: bounds.midX, y: bounds.midY)
        rootLayer.anchorPoint = centerAnchor
        rootLayer.position = prevPos

        if enabled && (abs(tiltX) > 0.1 || abs(tiltY) > 0.1 || depth > 0.1) {
            var t = CATransform3DIdentity
            t.m34 = -1.0 / 900.0
            let rx = CGFloat(max(-28, min(28, tiltX)) * .pi / 180.0)
            let ry = CGFloat(max(-28, min(28, tiltY)) * .pi / 180.0)
            let scale = max(0.84, 1.0 - (abs(rx) + abs(ry)) * 0.12)
            t = CATransform3DRotate(t, rx, 1, 0, 0)
            t = CATransform3DRotate(t, ry, 0, 1, 0)
            t = CATransform3DScale(t, scale, scale, 1.0)
            rootLayer.transform = t

            // Crisp floating depth shadow scaled to 3D elevation
            let clampedDepth = CGFloat(max(0, min(40, depth)))
            rootLayer.masksToBounds = false
            rootLayer.shadowColor = NSColor.black.cgColor
            rootLayer.shadowOpacity = Float(min(0.65, 0.22 + clampedDepth / 80.0))
            rootLayer.shadowRadius = max(4, clampedDepth * 0.65)
            rootLayer.shadowOffset = CGSize(width: -ry * clampedDepth * 0.6, height: -clampedDepth * 0.38)
        } else {
            rootLayer.transform = CATransform3DIdentity
            rootLayer.masksToBounds = true
            rootLayer.shadowOpacity = 0
        }
        CATransaction.commit()
    }

    private func applyAnimation(preset: WidgetAnimationPreset, speed: Double, accentHex: String) {
        guard let rootLayer = layer else { return }
        rootLayer.removeAnimation(forKey: "chronix.anim")
        rootLayer.removeAnimation(forKey: "chronix.anim.opacity")
        rootLayer.removeAnimation(forKey: "chronix.anim.glow")
        rootLayer.removeAnimation(forKey: "chronix.anim.glowOpacity")
        shimmerLayer.removeAllAnimations()
        shimmerLayer.isHidden = true

        let clampedSpeed = max(0.35, min(2.5, speed))
        let baseDuration = 1.0 / clampedSpeed

        switch preset {
        case .none:
            break
        case .float:
            let anim = CABasicAnimation(keyPath: "transform.translation.y")
            anim.fromValue = -6.0
            anim.toValue = 6.0
            anim.duration = 2.8 * baseDuration
            anim.autoreverses = true
            anim.repeatCount = .infinity
            anim.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            rootLayer.add(anim, forKey: "chronix.anim")
        case .breathe:
            let scale = CABasicAnimation(keyPath: "transform.scale")
            scale.fromValue = 0.98
            scale.toValue = 1.022
            scale.duration = 3.2 * baseDuration
            scale.autoreverses = true
            scale.repeatCount = .infinity
            scale.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            rootLayer.add(scale, forKey: "chronix.anim")

            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 0.80
            fade.toValue = 1.0
            fade.duration = 3.2 * baseDuration
            fade.autoreverses = true
            fade.repeatCount = .infinity
            fade.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            rootLayer.add(fade, forKey: "chronix.anim.opacity")
        case .pulseGlow:
            rootLayer.masksToBounds = false
            rootLayer.shadowColor = NSColor.fromHex(accentHex).cgColor
            rootLayer.shadowOffset = .zero
            let rad = CABasicAnimation(keyPath: "shadowRadius")
            rad.fromValue = 6.0
            rad.toValue = 24.0
            rad.duration = 2.2 * baseDuration
            rad.autoreverses = true
            rad.repeatCount = .infinity
            rad.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            rootLayer.add(rad, forKey: "chronix.anim.glow")

            let op = CABasicAnimation(keyPath: "shadowOpacity")
            op.fromValue = 0.20
            op.toValue = 0.78
            op.duration = 2.2 * baseDuration
            op.autoreverses = true
            op.repeatCount = .infinity
            op.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            rootLayer.add(op, forKey: "chronix.anim.glowOpacity")
        case .shimmer:
            shimmerLayer.isHidden = false
            let sweep = CABasicAnimation(keyPath: "locations")
            sweep.fromValue = [-0.6, -0.3, 0.0]
            sweep.toValue = [1.0, 1.3, 1.6]
            sweep.duration = 2.8 * baseDuration
            sweep.repeatCount = .infinity
            sweep.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            shimmerLayer.add(sweep, forKey: "chronix.shimmer")
        case .tiltDrift:
            let kf = CAKeyframeAnimation(keyPath: "transform")
            func tilted(_ rxDeg: CGFloat, _ ryDeg: CGFloat) -> NSValue {
                var t = CATransform3DIdentity
                t.m34 = -1.0 / 900.0
                t = CATransform3DRotate(t, rxDeg * .pi / 180.0, 1, 0, 0)
                t = CATransform3DRotate(t, ryDeg * .pi / 180.0, 0, 1, 0)
                return NSValue(caTransform3D: t)
            }
            kf.values = [tilted(-5, -6), tilted(5, 0), tilted(-5, 6), tilted(5, -6), tilted(-5, -6)]
            kf.duration = 7.2 * baseDuration
            kf.repeatCount = .infinity
            kf.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            rootLayer.add(kf, forKey: "chronix.anim")
        case .springFade:
            let spring = CASpringAnimation(keyPath: "transform.scale")
            spring.fromValue = 0.88
            spring.toValue = 1.0
            spring.mass = 1.0
            spring.stiffness = 220.0
            spring.damping = 18.0
            spring.duration = spring.settlingDuration
            rootLayer.add(spring, forKey: "chronix.anim")

            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 0.0
            fade.toValue = 1.0
            fade.duration = 0.45 * baseDuration
            rootLayer.add(fade, forKey: "chronix.anim.opacity")
        case .sway:
            let sway = CABasicAnimation(keyPath: "transform.translation.x")
            sway.fromValue = -8.0
            sway.toValue = 8.0
            sway.duration = 4.2 * baseDuration
            sway.autoreverses = true
            sway.repeatCount = .infinity
            sway.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            rootLayer.add(sway, forKey: "chronix.anim")
        }
    }

    public func tickClock() {
        if !clockView.isHidden {
            clockView.updateTime(date: Date())
        } else {
            systemView.refreshMetrics()
        }
    }

    private func updateInteractiveChrome() {
        let showChrome = isHovered && !isLocked && !isClickThrough
        hoverOutlineLayer.isHidden = !showChrome
        resizeGrip.isHidden = !showChrome
    }

    public override func mouseEntered(with event: NSEvent) {
        isHovered = true
        updateInteractiveChrome()
    }

    public override func mouseExited(with event: NSEvent) {
        if !isDragging && !isResizing {
            isHovered = false
            updateInteractiveChrome()
        }
    }

    public override func mouseDown(with event: NSEvent) {
        guard !isLocked && !isClickThrough, let window = window else { return }
        let localPoint = convert(event.locationInWindow, from: nil)
        let mouseScreen = NSEvent.mouseLocation

        if resizeGrip.frame.insetBy(dx: -6, dy: -6).contains(localPoint) {
            isResizing = true
            resizeStartMouseScreen = mouseScreen
            resizeStartWindowFrame = window.frame
            NSCursor.crosshair.push()
        } else {
            isDragging = true
            dragStartMouseScreen = mouseScreen
            dragStartWindowOrigin = window.frame.origin
            NSCursor.closedHand.push()
        }
    }

    public override func mouseDragged(with event: NSEvent) {
        guard let window = window else { return }
        let currentScreen = NSEvent.mouseLocation

        if isResizing {
            let dx = currentScreen.x - resizeStartMouseScreen.x
            let dy = currentScreen.y - resizeStartMouseScreen.y
            let newWidth = max(180, resizeStartWindowFrame.width + dx)
            let newHeight = max(90, resizeStartWindowFrame.height - dy)
            let newOriginY = resizeStartWindowFrame.maxY - newHeight
            window.setFrame(NSRect(x: resizeStartWindowFrame.origin.x, y: newOriginY, width: newWidth, height: newHeight), display: true)
        } else if isDragging {
            let dx = currentScreen.x - dragStartMouseScreen.x
            let dy = currentScreen.y - dragStartMouseScreen.y
            window.setFrameOrigin(NSPoint(x: dragStartWindowOrigin.x + dx, y: dragStartWindowOrigin.y + dy))
        }
    }

    public override func mouseUp(with event: NSEvent) {
        guard let window = window else { return }
        if isResizing {
            isResizing = false
            NSCursor.pop()
            onResizeEnded?(window.frame)
        } else if isDragging {
            isDragging = false
            NSCursor.pop()
            onDragEnded?(window.frame)
        }
        updateInteractiveChrome()
    }
}

final class ResizeGripView: NSView {
    override var isOpaque: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.setStrokeColor(NSColor(srgbRed: 0.49, green: 0.83, blue: 0.99, alpha: 0.85).cgColor)
        ctx.setLineWidth(1.5)
        ctx.setLineCap(.round)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 6, y: 4))
        ctx.addLine(to: CGPoint(x: 14, y: 12))
        ctx.move(to: CGPoint(x: 10, y: 4))
        ctx.addLine(to: CGPoint(x: 14, y: 8))
        ctx.strokePath()
    }
}

/// Real borderless, transparent, desktop-level NSWindow tailored for Rainmeter-style macOS widgets.
public final class DesktopWidgetWindow: NSWindow {
    public let widgetId: String
    public let containerView: WidgetContainerView
    private let scheduler = ClockScheduler()
    private var currentConfig: WidgetInstance

    public override var canBecomeKey: Bool { false }
    public override var canBecomeMain: Bool { false }

    public init(
        widget: WidgetInstance,
        onGeometryChanged: @escaping (String, WidgetPosition, String) -> Void
    ) {
        self.widgetId = widget.id
        self.currentConfig = widget
        let (initialFrame, _) = DisplayManager.appKitFrame(for: widget.position)
        self.containerView = WidgetContainerView(frame: NSRect(origin: .zero, size: initialFrame.size))

        super.init(
            contentRect: initialFrame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isReleasedWhenClosed = false
        isMovable = false
        isMovableByWindowBackground = false
        hidesOnDeactivate = false
        acceptsMouseMovedEvents = true
        contentView = containerView

        containerView.onDragEnded = { [weak self] frame in
            guard let self = self else { return }
            let pos = DisplayManager.widgetPosition(from: frame)
            self.currentConfig.position = pos
            onGeometryChanged(self.widgetId, pos, "moved")
        }

        containerView.onResizeEnded = { [weak self] frame in
            guard let self = self else { return }
            let pos = DisplayManager.widgetPosition(from: frame)
            self.currentConfig.position = pos
            onGeometryChanged(self.widgetId, pos, "resized")
        }

        apply(widget: widget, updateFrame: true)
    }

    public func apply(widget: WidgetInstance, updateFrame: Bool = true) {
        currentConfig = widget

        if updateFrame {
            let (targetFrame, _) = DisplayManager.appKitFrame(for: widget.position)
            setFrame(targetFrame, display: false)
        }

        applyWindowLevel(widget.interaction.layer)
        applySpacesBehavior(widget.interaction.spaces, layer: widget.interaction.layer)
        ignoresMouseEvents = widget.interaction.clickThrough

        containerView.apply(widget: widget)

        let showSeconds = widget.kind == .clock ? (widget.clock?.showSeconds ?? false) : true
        if widget.enabled {
            orderFrontRegardless()
            scheduler.start(showSeconds: showSeconds) { [weak self] in
                self?.containerView.tickClock()
            }
        } else {
            scheduler.stop()
            orderOut(nil)
        }
    }

    public func clampToConnectedDisplays() {
        let (targetFrame, _) = DisplayManager.appKitFrame(for: currentConfig.position)
        setFrame(targetFrame, display: true)
    }

    public func setClickThrough(_ enabled: Bool) {
        currentConfig.interaction.clickThrough = enabled
        ignoresMouseEvents = enabled
        containerView.isClickThrough = enabled
    }

    public func setVisible(_ visible: Bool) {
        currentConfig.enabled = visible
        if visible {
            orderFrontRegardless()
            scheduler.start(showSeconds: currentConfig.clock?.showSeconds ?? false) { [weak self] in
                self?.containerView.tickClock()
            }
        } else {
            scheduler.stop()
            orderOut(nil)
        }
    }

    public func shutdown() {
        scheduler.stop()
        orderOut(nil)
        close()
    }

    private func applyWindowLevel(_ mode: WindowLayerMode) {
        switch mode {
        case .wallpaper:
            // Behind Finder desktop icons (best for pure ambient click-through widgets)
            level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) - 1)
        case .desktop:
            // Above desktop icons for direct dragging, below every normal application window
            level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        case .floating:
            level = .floating
        }
    }

    private func applySpacesBehavior(_ spaces: SpacesMode, layer: WindowLayerMode) {
        // NOTE: `.canJoinAllSpaces` and `.moveToActiveSpace` are mutually exclusive in AppKit.
        var behavior: NSWindow.CollectionBehavior = [.stationary, .ignoresCycle]
        switch spaces {
        case .allSpaces:
            behavior.insert(.canJoinAllSpaces)
        case .activeSpace:
            behavior.insert(.moveToActiveSpace)
        }
        if layer == .floating {
            behavior.insert(.fullScreenAuxiliary)
        }
        collectionBehavior = behavior
    }
}
