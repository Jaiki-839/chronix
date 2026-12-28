import AppKit
import ChronixNative
import Foundation

final class QuickInspectorWindowController: NSWindowController {
    private var config: ChronixConfig
    private let onChange: (ChronixConfig) -> Void
    private var selectedIndex: Int = 0
    private var isReloading = false

    private let widgetPopup = NSPopUpButton()
    private let skinStylePopup = NSPopUpButton()
    private let clockModePopup = NSPopUpButton()
    private let use24HourCheck = NSButton(checkboxWithTitle: "24-Hour", target: nil, action: nil)
    private let secondsCheck = NSButton(checkboxWithTitle: "Seconds", target: nil, action: nil)
    private let dateCheck = NSButton(checkboxWithTitle: "Show Date", target: nil, action: nil)
    private let dayCheck = NSButton(checkboxWithTitle: "Show Day", target: nil, action: nil)
    private let tzBadgeCheck = NSButton(checkboxWithTitle: "TZ Badge", target: nil, action: nil)
    private let timezonePopup = NSPopUpButton()
    private let dateFormatField = NSTextField()

    private let fontFamilyPopup = NSPopUpButton()
    private let presetPopup = NSPopUpButton()
    private let weightPopup = NSPopUpButton()
    private let alignmentPopup = NSPopUpButton()
    private let fontSizeSlider = NSSlider(value: 88, minValue: 28, maxValue: 180, target: nil, action: nil)
    private let opacitySlider = NSSlider(value: 0.96, minValue: 0.15, maxValue: 1.0, target: nil, action: nil)
    private let bgOpacitySlider = NSSlider(value: 0.0, minValue: 0.0, maxValue: 0.95, target: nil, action: nil)
    private let textColorWell = NSColorWell()
    private let secondaryColorWell = NSColorWell()
    private let bgColorWell = NSColorWell()
    private let shadowCheck = NSButton(checkboxWithTitle: "Shadow", target: nil, action: nil)
    private let blurCheck = NSButton(checkboxWithTitle: "Liquid Glass Blur", target: nil, action: nil)

    private let layerPopup = NSPopUpButton()
    private let spacesPopup = NSPopUpButton()
    private let clickThroughCheck = NSButton(checkboxWithTitle: "Click-Through", target: nil, action: nil)
    private let lockCheck = NSButton(checkboxWithTitle: "Lock Position", target: nil, action: nil)
    private let visibleCheck = NSButton(checkboxWithTitle: "Visible", target: nil, action: nil)

    init(config: ChronixConfig, onChange: @escaping (ChronixConfig) -> Void) {
        self.config = config
        self.onChange = onChange

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 640),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Chronix — Native Clock Inspector"
        window.appearance = NSAppearance(named: .darkAqua)
        window.backgroundColor = NSColor(srgbRed: 0.07, green: 0.08, blue: 0.11, alpha: 0.96)
        window.isReleasedWhenClosed = false
        window.center()

        super.init(window: window)
        buildUI()
        reload(config: config)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func reload(config: ChronixConfig) {
        self.config = config
        guard !config.widgets.isEmpty else { return }
        if selectedIndex >= config.widgets.count {
            selectedIndex = 0
        }
        isReloading = true
        defer { isReloading = false }

        widgetPopup.removeAllItems()
        for w in config.widgets {
            widgetPopup.addItem(withTitle: w.name)
        }
        widgetPopup.selectItem(at: selectedIndex)

        let w = config.widgets[selectedIndex]
        let clock = w.clock ?? ClockSettings()

        skinStylePopup.selectItem(withTitle: clock.skinStyle.displayName)
        clockModePopup.selectItem(withTitle: clock.mode.rawValue.capitalized)
        use24HourCheck.state = clock.use24Hour ? .on : .off
        secondsCheck.state = clock.showSeconds ? .on : .off
        dateCheck.state = clock.showDate ? .on : .off
        dayCheck.state = clock.showDay ? .on : .off
        tzBadgeCheck.state = clock.showTimezone ? .on : .off
        dateFormatField.stringValue = clock.dateFormat
        selectPopup(timezonePopup, matching: clock.timezone)

        selectPopup(fontFamilyPopup, matching: w.appearance.fontFamily)
        selectPopup(presetPopup, matching: w.appearance.typographyStyle.rawValue)
        selectPopup(weightPopup, matching: w.appearance.fontWeight.rawValue)
        selectPopup(alignmentPopup, matching: w.appearance.alignment.rawValue)
        fontSizeSlider.doubleValue = w.appearance.fontSize
        opacitySlider.doubleValue = w.appearance.opacity
        bgOpacitySlider.doubleValue = w.appearance.backgroundOpacity
        textColorWell.color = NSColor.fromHex(w.appearance.textColor)
        secondaryColorWell.color = NSColor.fromHex(w.appearance.secondaryColor)
        bgColorWell.color = NSColor.fromHex(w.appearance.backgroundColor)
        shadowCheck.state = w.appearance.shadowEnabled ? .on : .off
        blurCheck.state = w.appearance.blurEnabled ? .on : .off

        selectPopup(layerPopup, matching: w.interaction.layer.rawValue)
        selectPopup(spacesPopup, matching: w.interaction.spaces.rawValue)
        clickThroughCheck.state = w.interaction.clickThrough ? .on : .off
        lockCheck.state = w.interaction.locked ? .on : .off
        visibleCheck.state = w.enabled ? .on : .off
    }

    private func buildUI() {
        guard let contentView = window?.contentView else { return }

        let scroll = NSScrollView(frame: contentView.bounds)
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        scroll.autoresizingMask = [.width, .height]

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        stack.edgeInsets = NSEdgeInsets(top: 18, left: 20, bottom: 20, right: 20)
        stack.translatesAutoresizingMaskIntoConstraints = false

        let docView = FlippedDocumentView()
        docView.translatesAutoresizingMaskIntoConstraints = false
        docView.addSubview(stack)
        scroll.documentView = docView
        contentView.addSubview(scroll)

        NSLayoutConstraint.activate([
            docView.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor),
            stack.topAnchor.constraint(equalTo: docView.topAnchor),
            stack.leadingAnchor.constraint(equalTo: docView.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: docView.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: docView.bottomAnchor)
        ])

        // Populate popups
        skinStylePopup.addItems(withTitles: ClockSkinStyle.allCases.map { $0.displayName })
        clockModePopup.addItems(withTitles: ClockMode.allCases.map { $0.rawValue.capitalized })
        populateTimezonePopup()
        fontFamilyPopup.addItems(withTitles: DisplayManager.installedFontFamilies())
        presetPopup.addItems(withTitles: TypographyStylePreset.allCases.map { $0.rawValue })
        weightPopup.addItems(withTitles: FontWeightToken.allCases.map { $0.rawValue })
        alignmentPopup.addItems(withTitles: TextHorizontalAlignment.allCases.map { $0.rawValue })
        layerPopup.addItems(withTitles: WindowLayerMode.allCases.map { $0.rawValue })
        spacesPopup.addItems(withTitles: SpacesMode.allCases.map { $0.rawValue })

        // Wire actions
        widgetPopup.target = self
        widgetPopup.action = #selector(selectedWidgetChanged)

        let controls: [NSControl] = [
            skinStylePopup, clockModePopup, use24HourCheck, secondsCheck, dateCheck, dayCheck, tzBadgeCheck,
            timezonePopup, dateFormatField, fontFamilyPopup, presetPopup, weightPopup,
            alignmentPopup, fontSizeSlider, opacitySlider, bgOpacitySlider, textColorWell,
            secondaryColorWell, bgColorWell, shadowCheck, blurCheck, layerPopup,
            spacesPopup, clickThroughCheck, lockCheck, visibleCheck
        ]
        for control in controls {
            control.target = self
            control.action = #selector(controlChanged)
        }
        fontSizeSlider.isContinuous = true
        opacitySlider.isContinuous = true
        bgOpacitySlider.isContinuous = true

        stack.addArrangedSubview(row("Widget", widgetPopup))
        stack.addArrangedSubview(sectionHeader("Clock"))
        stack.addArrangedSubview(row("Skin", skinStylePopup))
        stack.addArrangedSubview(row("Style", clockModePopup))
        stack.addArrangedSubview(inlineChecks([use24HourCheck, secondsCheck, tzBadgeCheck]))
        stack.addArrangedSubview(inlineChecks([dayCheck, dateCheck]))
        stack.addArrangedSubview(row("Timezone", timezonePopup))
        stack.addArrangedSubview(row("Date Format", dateFormatField))

        stack.addArrangedSubview(sectionHeader("Appearance"))
        stack.addArrangedSubview(row("Typography", presetPopup))
        stack.addArrangedSubview(row("Font", fontFamilyPopup))
        stack.addArrangedSubview(row("Weight", weightPopup))
        stack.addArrangedSubview(row("Alignment", alignmentPopup))
        stack.addArrangedSubview(row("Size", fontSizeSlider))
        stack.addArrangedSubview(row("Opacity", opacitySlider))
        stack.addArrangedSubview(row("Background", bgOpacitySlider))
        stack.addArrangedSubview(colorRow([("Text", textColorWell), ("Date", secondaryColorWell), ("Tint", bgColorWell)]))
        stack.addArrangedSubview(inlineChecks([shadowCheck, blurCheck]))

        stack.addArrangedSubview(sectionHeader("Desktop Behavior"))
        stack.addArrangedSubview(row("Layer", layerPopup))
        stack.addArrangedSubview(row("Spaces", spacesPopup))
        stack.addArrangedSubview(inlineChecks([visibleCheck, clickThroughCheck, lockCheck]))

        let resetBtn = NSButton(title: "Reset Position", target: self, action: #selector(resetPosition))
        let removeBtn = NSButton(title: "Remove Widget", target: self, action: #selector(removeCurrentWidget))
        let btnRow = NSStackView(views: [resetBtn, removeBtn])
        btnRow.orientation = .horizontal
        btnRow.spacing = 10
        stack.addArrangedSubview(btnRow)
    }

    private func populateTimezonePopup() {
        var zones = ["system", "UTC", "America/New_York", "America/Los_Angeles", "Europe/London", "Europe/Berlin", "Asia/Kolkata", "Asia/Tokyo", "Asia/Singapore", "Australia/Sydney"]
        let localId = TimeZone.current.identifier
        if !zones.contains(localId) {
            zones.insert(localId, at: 1)
        }
        timezonePopup.addItems(withTitles: zones)
    }

    private func selectPopup(_ popup: NSPopUpButton, matching value: String) {
        if let idx = popup.itemTitles.firstIndex(where: { $0.caseInsensitiveCompare(value) == .orderedSame }) {
            popup.selectItem(at: idx)
        } else if popup.numberOfItems > 0 {
            popup.selectItem(at: 0)
        }
    }

    private func sectionHeader(_ title: String) -> NSTextField {
        let label = NSTextField(labelWithString: title.uppercased())
        label.font = NSFont.systemFont(ofSize: 11, weight: .semibold)
        label.textColor = NSColor(srgbRed: 0.49, green: 0.83, blue: 0.99, alpha: 0.85)
        return label
    }

    private func row(_ title: String, _ control: NSView) -> NSStackView {
        let label = NSTextField(labelWithString: title)
        label.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        label.textColor = NSColor(white: 0.82, alpha: 1.0)
        label.widthAnchor.constraint(equalToConstant: 96).isActive = true
        control.widthAnchor.constraint(greaterThanOrEqualToConstant: 240).isActive = true
        let h = NSStackView(views: [label, control])
        h.orientation = .horizontal
        h.spacing = 12
        h.alignment = .centerY
        return h
    }

    private func inlineChecks(_ checks: [NSButton]) -> NSStackView {
        let h = NSStackView(views: checks)
        h.orientation = .horizontal
        h.spacing = 14
        return h
    }

    private func colorRow(_ pairs: [(String, NSColorWell)]) -> NSStackView {
        let views = pairs.map { title, well -> NSView in
            well.widthAnchor.constraint(equalToConstant: 38).isActive = true
            well.heightAnchor.constraint(equalToConstant: 24).isActive = true
            let lbl = NSTextField(labelWithString: title)
            lbl.font = NSFont.systemFont(ofSize: 11)
            lbl.textColor = NSColor(white: 0.75, alpha: 1.0)
            let pair = NSStackView(views: [lbl, well])
            pair.orientation = .horizontal
            pair.spacing = 6
            return pair
        }
        let h = NSStackView(views: views)
        h.orientation = .horizontal
        h.spacing = 18
        return h
    }

    @objc private func selectedWidgetChanged() {
        selectedIndex = max(0, widgetPopup.indexOfSelectedItem)
        reload(config: config)
    }

    @objc private func controlChanged() {
        guard !isReloading, selectedIndex < config.widgets.count else { return }
        var w = config.widgets[selectedIndex]
        if w.kind == .clock {
            var clock = w.clock ?? ClockSettings()
            if let skinTitle = skinStylePopup.titleOfSelectedItem,
               let skin = ClockSkinStyle.allCases.first(where: { $0.displayName == skinTitle }) {
                clock.skinStyle = skin
            }
            if let modeTitle = clockModePopup.titleOfSelectedItem?.lowercased(), let mode = ClockMode(rawValue: modeTitle) {
                clock.mode = mode
            }
            clock.use24Hour = use24HourCheck.state == .on
            clock.showSeconds = secondsCheck.state == .on
            clock.showDate = dateCheck.state == .on
            clock.showDay = dayCheck.state == .on
            clock.showTimezone = tzBadgeCheck.state == .on
            clock.dateFormat = dateFormatField.stringValue
            clock.timezone = timezonePopup.titleOfSelectedItem ?? "system"
            w.clock = clock
        }

        if let presetRaw = presetPopup.titleOfSelectedItem, let preset = TypographyStylePreset(rawValue: presetRaw) {
            w.appearance.typographyStyle = preset
        }
        if let font = fontFamilyPopup.titleOfSelectedItem {
            w.appearance.fontFamily = font
        }
        if let weightRaw = weightPopup.titleOfSelectedItem, let weight = FontWeightToken(rawValue: weightRaw) {
            w.appearance.fontWeight = weight
        }
        if let alignRaw = alignmentPopup.titleOfSelectedItem, let align = TextHorizontalAlignment(rawValue: alignRaw) {
            w.appearance.alignment = align
        }
        w.appearance.fontSize = fontSizeSlider.doubleValue.rounded()
        w.appearance.opacity = opacitySlider.doubleValue
        w.appearance.backgroundOpacity = bgOpacitySlider.doubleValue
        w.appearance.textColor = textColorWell.color.toHexString()
        w.appearance.secondaryColor = secondaryColorWell.color.toHexString()
        w.appearance.backgroundColor = bgColorWell.color.toHexString()
        w.appearance.shadowEnabled = shadowCheck.state == .on
        w.appearance.blurEnabled = blurCheck.state == .on

        if let layerRaw = layerPopup.titleOfSelectedItem, let layer = WindowLayerMode(rawValue: layerRaw) {
            w.interaction.layer = layer
        }
        if let spacesRaw = spacesPopup.titleOfSelectedItem, let spaces = SpacesMode(rawValue: spacesRaw) {
            w.interaction.spaces = spaces
        }
        w.interaction.clickThrough = clickThroughCheck.state == .on
        w.interaction.locked = lockCheck.state == .on
        w.enabled = visibleCheck.state == .on

        config.widgets[selectedIndex] = w
        onChange(config)
    }

    @objc private func resetPosition() {
        guard selectedIndex < config.widgets.count else { return }
        config.widgets[selectedIndex].position = WidgetPosition(displayId: "primary", x: 72, y: 72, width: 440, height: 196)
        onChange(config)
    }

    @objc private func removeCurrentWidget() {
        guard config.widgets.count > 1, selectedIndex < config.widgets.count else { return }
        config.widgets.remove(at: selectedIndex)
        selectedIndex = max(0, selectedIndex - 1)
        onChange(config)
        reload(config: config)
    }
}

private final class FlippedDocumentView: NSView {
    override var isFlipped: Bool { true }
}
