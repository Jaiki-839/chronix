import AppKit
import ChronixNative
import Foundation

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let configStore = ConfigStore()
    private let engine = NativeEngine.shared
    private var config = ChronixConfig()
    private var statusItem: NSStatusItem?
    private var statusMenu: NSMenu?
    private var statsMenuItem: NSMenuItem?
    private var statsTimer: Timer?
    private var inspectorController: QuickInspectorWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        loadInitialConfig()
        WallpaperEngine.shared.start()
        WallpaperEngine.shared.apply(settings: config.wallpaper)
        engine.start { [weak self] event in
            self?.handleNativeEvent(event)
        }
        engine.sync(widgets: config.widgets)
        setupMenuBar()
        watchConfigFile()
    }

    func applicationWillTerminate(_ notification: Notification) {
        configStore.stopWatching()
        WallpaperEngine.shared.shutdown()
        engine.shutdown()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        ensureMenuBarIconVisible()
        if !flag {
            openInspector()
        }
        return true
    }

    private func ensureMenuBarIconVisible() {
        if let existing = statusItem {
            existing.isVisible = true
            rebuildMenu()
        } else {
            setupMenuBar()
        }
    }

    private func loadInitialConfig() {
        do {
            config = try configStore.loadOrCreate()
        } catch {
            NSLog("[Chronix] Failed to load config (%@); falling back to defaults.", error.localizedDescription)
            config = ChronixConfig()
        }
        if config.widgets.isEmpty {
            config.widgets = [WidgetInstance.defaultClock()]
            saveConfigQuietly()
        }
    }

    private func watchConfigFile() {
        configStore.startWatching { [weak self] updated in
            guard let self = self else { return }
            self.config = updated
            WallpaperEngine.shared.apply(settings: updated.wallpaper)
            self.engine.sync(widgets: updated.widgets)
            self.inspectorController?.reload(config: updated)
            self.rebuildMenu()
        }
    }

    private func handleNativeEvent(_ event: NativeWidgetEvent) {
        guard event.type == "widget.moved" || event.type == "widget.resized",
              let widgetId = event.widgetId,
              let idx = config.widgets.firstIndex(where: { $0.id == widgetId }),
              let x = event.x, let y = event.y, let w = event.width, let h = event.height else {
            return
        }
        config.widgets[idx].position = WidgetPosition(
            displayId: event.displayId ?? config.widgets[idx].position.displayId,
            x: x,
            y: y,
            width: w,
            height: h
        )
        saveConfigQuietly()
        inspectorController?.reload(config: config)
    }

    func updateConfig(_ mutate: (inout ChronixConfig) -> Void) {
        mutate(&config)
        WallpaperEngine.shared.apply(settings: config.wallpaper)
        engine.sync(widgets: config.widgets)
        saveConfigQuietly()
        rebuildMenu()
    }

    private func saveConfigQuietly() {
        do {
            try configStore.save(config)
        } catch {
            NSLog("[Chronix] Failed to save config: %@", error.localizedDescription)
        }
    }

    // MARK: - Menu Bar

    private func setupMenuBar() {
        if let existing = statusItem {
            NSStatusBar.system.removeStatusItem(existing)
            statusItem = nil
        }
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.autosaveName = "dev.chronix.menubar.visible.v2"
        item.isVisible = true
        if let button = item.button {
            if let image = NSImage(systemSymbolName: "clock.fill", accessibilityDescription: "Chronix") {
                image.isTemplate = true
                button.image = image
                button.imagePosition = .imageOnly
            } else {
                button.title = "◷"
            }
            button.toolTip = "Chronix — Your desktop. Your rules."
        }
        statusItem = item
        rebuildMenu()
        NSLog("[Chronix] Status item created: isVisible=%@ frame=%@", item.isVisible ? "true" : "false", NSStringFromRect(item.button?.window?.frame ?? .zero))
    }

    private func rebuildMenu() {
        let menu = NSMenu()
        menu.delegate = self
        let titleItem = NSMenuItem(title: "Chronix · v0.1.0", action: nil, keyEquivalent: "")
        titleItem.isEnabled = false
        menu.addItem(titleItem)

        // Wallpaper Quick Controls (Wallsflow-style)
        if !config.wallpaper.items.isEmpty {
            menu.addItem(.separator())
            let wpHeader = NSMenuItem(
                title: config.wallpaper.enabled
                    ? (WallpaperEngine.shared.currentPauseReason().map { "Wallpaper · Paused (\($0))" } ?? "Wallpaper · Playing")
                    : "Wallpaper · Off",
                action: nil,
                keyEquivalent: ""
            )
            wpHeader.isEnabled = false
            menu.addItem(wpHeader)

            let pauseItem = NSMenuItem(
                title: config.wallpaper.paused ? "Resume Wallpaper" : "Pause Wallpaper",
                action: #selector(toggleWallpaperPause),
                keyEquivalent: "p"
            )
            pauseItem.target = self
            menu.addItem(pauseItem)

            let randomItem = NSMenuItem(title: "Random Wallpaper", action: #selector(randomWallpaper), keyEquivalent: "")
            randomItem.target = self
            menu.addItem(randomItem)

            let muteItem = NSMenuItem(
                title: config.wallpaper.muted ? "Unmute Audio" : "Mute Audio",
                action: #selector(toggleWallpaperMute),
                keyEquivalent: ""
            )
            muteItem.target = self
            menu.addItem(muteItem)

            let toggleLiveItem = NSMenuItem(
                title: config.wallpaper.enabled ? "Turn Off Live Wallpaper" : "Turn On Live Wallpaper",
                action: #selector(toggleWallpaperEnabled),
                keyEquivalent: ""
            )
            toggleLiveItem.target = self
            menu.addItem(toggleLiveItem)

            let snowItem = NSMenuItem(title: "Let It Snow", action: #selector(toggleLetItSnow), keyEquivalent: "")
            snowItem.target = self
            snowItem.state = config.wallpaper.effect == .snow ? .on : .off
            menu.addItem(snowItem)

            let revealStillItem = NSMenuItem(title: "Reveal Lock Screen Still in Finder", action: #selector(revealLockScreenStill), keyEquivalent: "")
            revealStillItem.target = self
            menu.addItem(revealStillItem)
        }

        menu.addItem(.separator())

        let customizeItem = NSMenuItem(title: "Customize Clock…", action: #selector(openInspector), keyEquivalent: ",")
        customizeItem.target = self
        menu.addItem(customizeItem)

        if let primary = config.widgets.first {
            let visibleTitle = primary.enabled ? "Hide Clock Widget" : "Show Clock Widget"
            let visibleItem = NSMenuItem(title: visibleTitle, action: #selector(togglePrimaryVisibility), keyEquivalent: "h")
            visibleItem.target = self
            menu.addItem(visibleItem)

            let ctItem = NSMenuItem(title: "Click-Through Mode", action: #selector(togglePrimaryClickThrough), keyEquivalent: "t")
            ctItem.target = self
            ctItem.state = primary.interaction.clickThrough ? .on : .off
            menu.addItem(ctItem)

            let lockItem = NSMenuItem(title: "Lock Position", action: #selector(togglePrimaryLock), keyEquivalent: "l")
            lockItem.target = self
            lockItem.state = primary.interaction.locked ? .on : .off
            menu.addItem(lockItem)

            let layerMenu = NSMenu()
            for mode in WindowLayerMode.allCases {
                let label: String
                switch mode {
                case .wallpaper: label = "Behind Desktop Icons"
                case .desktop: label = "Desktop Layer (Default)"
                case .floating: label = "Floating Above Apps"
                }
                let entry = NSMenuItem(title: label, action: #selector(selectLayer(_:)), keyEquivalent: "")
                entry.target = self
                entry.representedObject = mode.rawValue
                entry.state = primary.interaction.layer == mode ? .on : .off
                layerMenu.addItem(entry)
            }
            let layerRoot = NSMenuItem(title: "Window Layer", action: nil, keyEquivalent: "")
            layerRoot.submenu = layerMenu
            menu.addItem(layerRoot)

            menu.addItem(.separator())

            let skinMenu = NSMenu()
            let currentSkin = primary.clock?.skinStyle ?? .standard
            for s in ClockSkinStyle.allCases {
                let entry = NSMenuItem(title: s.displayName, action: #selector(selectSkinStyle(_:)), keyEquivalent: "")
                entry.target = self
                entry.representedObject = s.rawValue
                entry.state = currentSkin == s ? .on : .off
                skinMenu.addItem(entry)
            }
            let skinRoot = NSMenuItem(title: "Desktop Skin", action: nil, keyEquivalent: "")
            skinRoot.submenu = skinMenu
            menu.addItem(skinRoot)

            let modeMenu = NSMenu()
            let currentMode = primary.clock?.mode ?? .digital
            for m in ClockMode.allCases {
                let entry = NSMenuItem(title: m.rawValue.capitalized, action: #selector(selectClockMode(_:)), keyEquivalent: "")
                entry.target = self
                entry.representedObject = m.rawValue
                entry.state = currentMode == m ? .on : .off
                modeMenu.addItem(entry)
            }
            let modeRoot = NSMenuItem(title: "Clock Style", action: nil, keyEquivalent: "")
            modeRoot.submenu = modeMenu
            menu.addItem(modeRoot)

            let secItem = NSMenuItem(title: "Show Seconds", action: #selector(toggleSeconds), keyEquivalent: "")
            secItem.target = self
            secItem.state = (primary.clock?.showSeconds ?? false) ? .on : .off
            menu.addItem(secItem)

            let h24Item = NSMenuItem(title: "24-Hour Format", action: #selector(toggle24Hour), keyEquivalent: "")
            h24Item.target = self
            h24Item.state = (primary.clock?.use24Hour ?? true) ? .on : .off
            menu.addItem(h24Item)
        }

        menu.addItem(.separator())

        let adaptItem = NSMenuItem(title: "Match Wallpaper Colors", action: #selector(matchWallpaperColors), keyEquivalent: "w")
        adaptItem.target = self
        menu.addItem(adaptItem)

        let addWidgetMenu = NSMenu()
        let widgetChoices: [(String, WidgetKind)] = [
            ("Clock (Day + Date + Time)", .clock),
            ("Date", .date),
            ("Calendar", .calendar),
            ("CPU Monitor", .cpu),
            ("RAM Monitor", .ram),
            ("Storage Monitor", .storage),
            ("Battery Monitor", .battery),
            ("Network Monitor", .network),
            ("Weather", .weather),
            ("Countdown", .countdown),
            ("Custom Text", .customText),
        ]
        for (title, kind) in widgetChoices {
            let item = NSMenuItem(title: title, action: #selector(addWidgetByMenu(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = kind.rawValue
            addWidgetMenu.addItem(item)
        }
        let addWidgetRoot = NSMenuItem(title: "Add Widget", action: nil, keyEquivalent: "")
        addWidgetRoot.submenu = addWidgetMenu
        menu.addItem(addWidgetRoot)

        let addClockItem = NSMenuItem(title: "Add Clock Widget", action: #selector(addClockWidget), keyEquivalent: "n")
        addClockItem.target = self
        menu.addItem(addClockItem)

        let revealConfigItem = NSMenuItem(title: "Reveal Config JSON in Finder", action: #selector(revealConfig), keyEquivalent: "")
        revealConfigItem.target = self
        menu.addItem(revealConfigItem)

        let reloadItem = NSMenuItem(title: "Reload Config", action: #selector(reloadConfig), keyEquivalent: "r")
        reloadItem.target = self
        menu.addItem(reloadItem)

        menu.addItem(.separator())

        let usage = SelfProcessMonitor.shared.sample()
        let usageItem = NSMenuItem(
            title: String(format: "Using %.1f%% CPU · %.0f MB RAM", usage.cpuPercent, usage.memoryMB),
            action: nil,
            keyEquivalent: ""
        )
        usageItem.isEnabled = false
        statsMenuItem = usageItem
        menu.addItem(usageItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Quit Chronix", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusMenu = menu
        statusItem?.menu = menu
    }

    // MARK: - NSMenuDelegate (Live CPU/RAM ONLY while menu is open)

    func menuWillOpen(_ menu: NSMenu) {
        updateStatsMenuTitle()
        statsTimer?.invalidate()
        let timer = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateStatsMenuTitle()
        }
        RunLoop.main.add(timer, forMode: .common)
        statsTimer = timer
    }

    func menuDidClose(_ menu: NSMenu) {
        statsTimer?.invalidate()
        statsTimer = nil
    }

    private func updateStatsMenuTitle() {
        let usage = SelfProcessMonitor.shared.sample()
        statsMenuItem?.title = String(format: "Using %.1f%% CPU · %.0f MB RAM", usage.cpuPercent, usage.memoryMB)
    }

    @objc private func openInspector() {
        if inspectorController == nil {
            inspectorController = QuickInspectorWindowController(
                config: config,
                onChange: { [weak self] updated in
                    guard let self = self else { return }
                    self.config = updated
                    self.engine.sync(widgets: updated.widgets)
                    self.saveConfigQuietly()
                    self.rebuildMenu()
                }
            )
        } else {
            inspectorController?.reload(config: config)
        }
        NSApp.activate(ignoringOtherApps: true)
        inspectorController?.showWindow(nil)
        inspectorController?.window?.makeKeyAndOrderFront(nil)
    }

    @objc private func togglePrimaryVisibility() {
        guard !config.widgets.isEmpty else { return }
        updateConfig { $0.widgets[0].enabled.toggle() }
        inspectorController?.reload(config: config)
    }

    @objc private func togglePrimaryClickThrough() {
        guard !config.widgets.isEmpty else { return }
        updateConfig { $0.widgets[0].interaction.clickThrough.toggle() }
        inspectorController?.reload(config: config)
    }

    @objc private func togglePrimaryLock() {
        guard !config.widgets.isEmpty else { return }
        updateConfig { $0.widgets[0].interaction.locked.toggle() }
        inspectorController?.reload(config: config)
    }

    @objc private func selectLayer(_ sender: NSMenuItem) {
        guard !config.widgets.isEmpty,
              let raw = sender.representedObject as? String,
              let layer = WindowLayerMode(rawValue: raw) else { return }
        updateConfig { $0.widgets[0].interaction.layer = layer }
        inspectorController?.reload(config: config)
    }

    @objc private func selectSkinStyle(_ sender: NSMenuItem) {
        guard !config.widgets.isEmpty,
              let raw = sender.representedObject as? String,
              let skin = ClockSkinStyle(rawValue: raw) else { return }
        updateConfig {
            var clock = $0.widgets[0].clock ?? ClockSettings()
            clock.mode = .digital
            clock.skinStyle = skin
            $0.widgets[0].clock = clock
            if skin == .mond || skin == .anurati {
                $0.widgets[0].position.width = max($0.widgets[0].position.width, 540)
                $0.widgets[0].position.height = max($0.widgets[0].position.height, 210)
            }
        }
        inspectorController?.reload(config: config)
    }

    @objc private func selectClockMode(_ sender: NSMenuItem) {
        guard !config.widgets.isEmpty,
              let raw = sender.representedObject as? String,
              let mode = ClockMode(rawValue: raw) else { return }
        updateConfig {
            var clock = $0.widgets[0].clock ?? ClockSettings()
            clock.mode = mode
            $0.widgets[0].clock = clock
        }
        inspectorController?.reload(config: config)
    }

    @objc private func toggleSeconds() {
        guard !config.widgets.isEmpty else { return }
        updateConfig {
            var clock = $0.widgets[0].clock ?? ClockSettings()
            clock.showSeconds.toggle()
            $0.widgets[0].clock = clock
        }
        inspectorController?.reload(config: config)
    }

    @objc private func toggle24Hour() {
        guard !config.widgets.isEmpty else { return }
        updateConfig {
            var clock = $0.widgets[0].clock ?? ClockSettings()
            clock.use24Hour.toggle()
            $0.widgets[0].clock = clock
        }
        inspectorController?.reload(config: config)
    }

    @objc private func matchWallpaperColors() {
        let palette = WallpaperPaletteSampler.sample()
        updateConfig { cfg in
            for i in cfg.widgets.indices {
                cfg.widgets[i].appearance.textColor = palette.textColor
                cfg.widgets[i].appearance.secondaryColor = palette.secondaryColor
                cfg.widgets[i].appearance.accentColor = palette.accentColor
                cfg.widgets[i].appearance.backgroundColor = palette.backgroundColor
                cfg.widgets[i].appearance.borderColor = palette.borderColor
                cfg.widgets[i].appearance.adaptiveWallpaper = true
            }
        }
        inspectorController?.reload(config: config)
    }

    @objc private func addWidgetByMenu(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let kind = WidgetKind(rawValue: raw) else { return }
        let offset = Double((config.widgets.count % 6) * 42)
        let newId = "\(kind.rawValue)-\(String(UUID().uuidString.prefix(8)).lowercased())"
        var w: WidgetInstance
        if kind == .clock {
            w = WidgetInstance.defaultClock(id: newId)
            w.name = "Clock \(config.widgets.count + 1)"
            w.position.width = 520
            w.position.height = 220
        } else {
            var app = WidgetAppearance()
            app.backgroundOpacity = (kind == .customText || kind == .date) ? 0.0 : 0.30
            app.borderWidth = (kind == .customText || kind == .date) ? 0.0 : 1.0
            app.blurEnabled = (kind != .customText && kind != .date)
            app.cornerRadius = 16
            let size: (Double, Double) = {
                switch kind {
                case .calendar: return (290, 270)
                case .date: return (300, 120)
                case .customText: return (360, 110)
                case .countdown: return (320, 148)
                case .weather: return (290, 150)
                default: return (260, 132)
                }
            }()
            w = WidgetInstance(
                id: newId,
                name: sender.title,
                kind: kind,
                enabled: true,
                position: WidgetPosition(displayId: "primary", x: 72 + offset, y: 72 + offset, width: size.0, height: size.1),
                interaction: WidgetInteraction(),
                appearance: app,
                clock: nil,
                data: WidgetDataConfig(
                    customText: kind == .customText ? "Your desktop. Your rules." : nil,
                    customSubtitle: kind == .customText ? "CHRONIX" : nil,
                    countdownTitle: kind == .countdown ? "New Year" : nil,
                    countdownTarget: kind == .countdown ? "2027-01-01T00:00:00Z" : nil,
                    weatherCity: kind == .weather ? "San Francisco" : nil,
                    weatherLatitude: kind == .weather ? 37.7749 : nil,
                    weatherLongitude: kind == .weather ? -122.4194 : nil
                )
            )
        }
        w.position.x = 72 + offset
        w.position.y = 72 + offset
        updateConfig { $0.widgets.append(w) }
        inspectorController?.reload(config: config)
    }

    @objc private func addClockWidget() {
        let offset = Double((config.widgets.count % 5) * 48)
        let newId = "clock-\(String(UUID().uuidString.prefix(8)).lowercased())"
        var clock = WidgetInstance.defaultClock(id: newId)
        clock.name = "Clock \(config.widgets.count + 1)"
        clock.position.x = 72 + offset
        clock.position.y = 72 + offset
        updateConfig { $0.widgets.append(clock) }
        inspectorController?.reload(config: config)
    }

    @objc private func revealConfig() {
        NSWorkspace.shared.activateFileViewerSelecting([configStore.fileURL])
    }

    @objc private func reloadConfig() {
        loadInitialConfig()
        engine.sync(widgets: config.widgets)
        inspectorController?.reload(config: config)
        rebuildMenu()
    }

    @objc private func toggleWallpaperPause() {
        updateConfig { $0.wallpaper.paused.toggle() }
    }

    @objc private func toggleWallpaperMute() {
        updateConfig { $0.wallpaper.muted.toggle() }
    }

    @objc private func toggleWallpaperEnabled() {
        updateConfig { $0.wallpaper.enabled.toggle() }
    }

    @objc private func toggleLetItSnow() {
        updateConfig {
            $0.wallpaper.effect = ($0.wallpaper.effect == .snow) ? .none : .snow
        }
    }

    @objc private func revealLockScreenStill() {
        let wp = config.wallpaper
        guard let active = wp.activeId.flatMap({ id in wp.items.first(where: { $0.id == id }) }) ?? wp.items.first,
              let stillURL = WallpaperImporter.extractLockScreenStill(from: active) else {
            return
        }
        NSWorkspace.shared.activateFileViewerSelecting([stillURL])
        if let url = URL(string: "x-apple.systempreferences:com.apple.Wallpaper-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func randomWallpaper() {
        updateConfig { cfg in
            guard cfg.wallpaper.items.count > 1 else { return }
            let others = cfg.wallpaper.items.filter { $0.id != cfg.wallpaper.activeId }
            if let pick = others.randomElement() {
                cfg.wallpaper.activeId = pick.id
                cfg.wallpaper.enabled = true
                cfg.wallpaper.paused = false
            }
        }
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
