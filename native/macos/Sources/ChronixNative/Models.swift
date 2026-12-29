import Foundation
import AppKit

public let chronixConfigSchemaVersion = 1

// MARK: - Top-Level Configuration

public struct ChronixConfig: Codable, Equatable {
    public var schemaVersion: Int
    public var activeThemeId: String
    public var launchAtLogin: Bool
    public var showMenuBarIcon: Bool
    public var widgets: [WidgetInstance]
    public var wallpaper: WallpaperSettings

    public init(
        schemaVersion: Int = chronixConfigSchemaVersion,
        activeThemeId: String = "obsidian-glass",
        launchAtLogin: Bool = false,
        showMenuBarIcon: Bool = true,
        widgets: [WidgetInstance] = [WidgetInstance.defaultClock()],
        wallpaper: WallpaperSettings = WallpaperSettings()
    ) {
        self.schemaVersion = schemaVersion
        self.activeThemeId = activeThemeId
        self.launchAtLogin = launchAtLogin
        self.showMenuBarIcon = showMenuBarIcon
        self.widgets = widgets
        self.wallpaper = wallpaper
    }

    private enum CodingKeys: String, CodingKey {
        case schemaVersion, activeThemeId, launchAtLogin, showMenuBarIcon, widgets, wallpaper
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try c.decode(Int.self, forKey: .schemaVersion)
        activeThemeId = try c.decode(String.self, forKey: .activeThemeId)
        launchAtLogin = try c.decode(Bool.self, forKey: .launchAtLogin)
        showMenuBarIcon = try c.decode(Bool.self, forKey: .showMenuBarIcon)
        widgets = try c.decode([WidgetInstance].self, forKey: .widgets)
        wallpaper = try c.decodeIfPresent(WallpaperSettings.self, forKey: .wallpaper) ?? WallpaperSettings()
    }
}

// MARK: - Live Wallpaper Settings

public enum WallpaperMediaType: String, Codable, CaseIterable {
    case video
    case image
}

public enum WallpaperFitMode: String, Codable, CaseIterable {
    case fill
    case fit
    case stretch
}

public enum WallpaperAutoChange: String, Codable, CaseIterable {
    case off
    case shuffle
    case dayNight = "day_night"
}

public enum WallpaperEffect: String, Codable, CaseIterable {
    case none
    case snow
    case rain
    case sakura
    case fireflies
    case stars
    case aurora

    public var displayName: String {
        switch self {
        case .none: return "None"
        case .snow: return "Let It Snow"
        case .rain: return "Midnight Rain"
        case .sakura: return "Sakura Petals"
        case .fireflies: return "Fireflies"
        case .stars: return "Starfield"
        case .aurora: return "Aurora Veil"
        }
    }
}

public struct WallpaperItem: Codable, Equatable, Identifiable {
    public var id: String
    public var title: String
    public var filePath: String
    public var thumbnailPath: String?
    public var mediaType: WallpaperMediaType
    public var width: Int
    public var height: Int
    public var fileSizeBytes: UInt64
    public var durationSeconds: Double
    public var addedAtEpoch: Double

    public init(
        id: String,
        title: String,
        filePath: String,
        thumbnailPath: String? = nil,
        mediaType: WallpaperMediaType,
        width: Int = 0,
        height: Int = 0,
        fileSizeBytes: UInt64 = 0,
        durationSeconds: Double = 0,
        addedAtEpoch: Double = Date().timeIntervalSince1970
    ) {
        self.id = id
        self.title = title
        self.filePath = filePath
        self.thumbnailPath = thumbnailPath
        self.mediaType = mediaType
        self.width = width
        self.height = height
        self.fileSizeBytes = fileSizeBytes
        self.durationSeconds = durationSeconds
        self.addedAtEpoch = addedAtEpoch
    }
}

public struct WallpaperSettings: Codable, Equatable {
    public var enabled: Bool
    public var paused: Bool
    public var activeId: String?
    public var items: [WallpaperItem]
    public var autoChange: WallpaperAutoChange
    public var muted: Bool
    public var playbackSpeed: Double
    public var fitMode: WallpaperFitMode
    public var pauseWhenCovered: Bool
    public var pauseOnLowBattery: Bool
    public var pauseInLowPowerMode: Bool
    public var syncLockScreenStill: Bool
    public var effect: WallpaperEffect
    public var effectIntensity: Double
    public var parallax3d: Bool

    public init(
        enabled: Bool = false,
        paused: Bool = false,
        activeId: String? = nil,
        items: [WallpaperItem] = [],
        autoChange: WallpaperAutoChange = .off,
        muted: Bool = true,
        playbackSpeed: Double = 1.0,
        fitMode: WallpaperFitMode = .fill,
        pauseWhenCovered: Bool = true,
        pauseOnLowBattery: Bool = true,
        pauseInLowPowerMode: Bool = true,
        syncLockScreenStill: Bool = true,
        effect: WallpaperEffect = .none,
        effectIntensity: Double = 0.55,
        parallax3d: Bool = false
    ) {
        self.enabled = enabled
        self.paused = paused
        self.activeId = activeId
        self.items = items
        self.autoChange = autoChange
        self.muted = muted
        self.playbackSpeed = playbackSpeed
        self.fitMode = fitMode
        self.pauseWhenCovered = pauseWhenCovered
        self.pauseOnLowBattery = pauseOnLowBattery
        self.pauseInLowPowerMode = pauseInLowPowerMode
        self.syncLockScreenStill = syncLockScreenStill
        self.effect = effect
        self.effectIntensity = effectIntensity
        self.parallax3d = parallax3d
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? false
        paused = try c.decodeIfPresent(Bool.self, forKey: .paused) ?? false
        activeId = try c.decodeIfPresent(String.self, forKey: .activeId)
        items = try c.decodeIfPresent([WallpaperItem].self, forKey: .items) ?? []
        autoChange = try c.decodeIfPresent(WallpaperAutoChange.self, forKey: .autoChange) ?? .off
        muted = try c.decodeIfPresent(Bool.self, forKey: .muted) ?? true
        playbackSpeed = try c.decodeIfPresent(Double.self, forKey: .playbackSpeed) ?? 1.0
        fitMode = try c.decodeIfPresent(WallpaperFitMode.self, forKey: .fitMode) ?? .fill
        pauseWhenCovered = try c.decodeIfPresent(Bool.self, forKey: .pauseWhenCovered) ?? true
        pauseOnLowBattery = try c.decodeIfPresent(Bool.self, forKey: .pauseOnLowBattery) ?? true
        pauseInLowPowerMode = try c.decodeIfPresent(Bool.self, forKey: .pauseInLowPowerMode) ?? true
        syncLockScreenStill = try c.decodeIfPresent(Bool.self, forKey: .syncLockScreenStill) ?? true
        effect = try c.decodeIfPresent(WallpaperEffect.self, forKey: .effect) ?? .none
        effectIntensity = try c.decodeIfPresent(Double.self, forKey: .effectIntensity) ?? 0.55
        parallax3d = try c.decodeIfPresent(Bool.self, forKey: .parallax3d) ?? false
    }
}

// MARK: - Widget Instance

public enum WidgetKind: String, Codable, CaseIterable {
    case clock
    case date
    case calendar
    case weather
    case cpu
    case ram
    case storage
    case battery
    case network
    case countdown
    case customText = "custom_text"
}

public enum WindowLayerMode: String, Codable, CaseIterable {
    case wallpaper  // Below desktop icons (best for click-through)
    case desktop    // Above desktop icons, below normal app windows (default)
    case floating   // Above normal app windows
}

public enum SpacesMode: String, Codable, CaseIterable {
    case allSpaces = "all_spaces"
    case activeSpace = "active_space"
}

public struct WidgetPosition: Codable, Equatable {
    public var displayId: String
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double

    public init(
        displayId: String = "primary",
        x: Double = 80,
        y: Double = 80,
        width: Double = 420,
        height: Double = 190
    ) {
        self.displayId = displayId
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }
}

public struct WidgetInteraction: Codable, Equatable {
    public var clickThrough: Bool
    public var locked: Bool
    public var layer: WindowLayerMode
    public var spaces: SpacesMode

    public init(
        clickThrough: Bool = false,
        locked: Bool = false,
        layer: WindowLayerMode = .desktop,
        spaces: SpacesMode = .allSpaces
    ) {
        self.clickThrough = clickThrough
        self.locked = locked
        self.layer = layer
        self.spaces = spaces
    }
}

public enum TextHorizontalAlignment: String, Codable, CaseIterable {
    case leading
    case center
    case trailing
}

public enum FontWeightToken: String, Codable, CaseIterable {
    case ultralight
    case thin
    case light
    case regular
    case medium
    case semibold
    case bold
    case heavy
    case black

    public var nsWeight: NSFont.Weight {
        switch self {
        case .ultralight: return .ultraLight
        case .thin: return .thin
        case .light: return .light
        case .regular: return .regular
        case .medium: return .medium
        case .semibold: return .semibold
        case .bold: return .bold
        case .heavy: return .heavy
        case .black: return .black
        }
    }
}

public enum TypographyStylePreset: String, Codable, CaseIterable {
    case minimal
    case editorial
    case technical
    case display
}

public enum BlurMaterialToken: String, Codable, CaseIterable {
    case none
    case underWindow = "under_window"
    case hudWindow = "hud_window"
    case popover
    case sidebar

    public var nsMaterial: NSVisualEffectView.Material? {
        switch self {
        case .none: return nil
        case .underWindow: return .underWindowBackground
        case .hudWindow: return .hudWindow
        case .popover: return .popover
        case .sidebar: return .sidebar
        }
    }
}

public enum WidgetAnimationPreset: String, Codable, CaseIterable {
    case none
    case float
    case breathe
    case pulseGlow = "pulse_glow"
    case shimmer
    case tiltDrift = "tilt_drift"
    case springFade = "spring_fade"
    case sway

    public var displayName: String {
        switch self {
        case .none: return "None (Static)"
        case .float: return "Levitate Float"
        case .breathe: return "Calm Breathe"
        case .pulseGlow: return "Neon Pulse Glow"
        case .shimmer: return "Liquid Glass Shimmer"
        case .tiltDrift: return "Spatial 3D Orbit"
        case .springFade: return "Spring Entrance"
        case .sway: return "Gentle Sway"
        }
    }
}

public struct WidgetAppearance: Codable, Equatable {
    public var typographyStyle: TypographyStylePreset
    public var fontFamily: String
    public var fontSize: Double
    public var dateFontSize: Double
    public var fontWeight: FontWeightToken
    public var textColor: String
    public var secondaryColor: String
    public var accentColor: String
    public var opacity: Double
    public var backgroundColor: String
    public var backgroundOpacity: Double
    public var borderColor: String
    public var borderWidth: Double
    public var cornerRadius: Double
    public var alignment: TextHorizontalAlignment
    public var padding: Double
    public var letterSpacing: Double
    public var lineSpacing: Double
    public var shadowEnabled: Bool
    public var shadowOpacity: Double
    public var shadowRadius: Double
    public var blurEnabled: Bool
    public var blurMaterial: BlurMaterialToken
    public var adaptiveWallpaper: Bool
    public var enable3d: Bool
    public var tiltX: Double
    public var tiltY: Double
    public var depth3d: Double
    public var animation: WidgetAnimationPreset
    public var animationSpeed: Double

    public init(
        typographyStyle: TypographyStylePreset = .minimal,
        fontFamily: String = "SF Pro Display",
        fontSize: Double = 88,
        dateFontSize: Double = 18,
        fontWeight: FontWeightToken = .light,
        textColor: String = "#F5F7FA",
        secondaryColor: String = "#A9B2C3",
        accentColor: String = "#7DD3FC",
        opacity: Double = 0.96,
        backgroundColor: String = "#0E1117",
        backgroundOpacity: Double = 0.0,
        borderColor: String = "#FFFFFF",
        borderWidth: Double = 0.0,
        cornerRadius: Double = 22,
        alignment: TextHorizontalAlignment = .leading,
        padding: Double = 20,
        letterSpacing: Double = -1.5,
        lineSpacing: Double = 6,
        shadowEnabled: Bool = true,
        shadowOpacity: Double = 0.42,
        shadowRadius: Double = 14,
        blurEnabled: Bool = false,
        blurMaterial: BlurMaterialToken = .hudWindow,
        adaptiveWallpaper: Bool = false,
        enable3d: Bool = false,
        tiltX: Double = 0.0,
        tiltY: Double = 0.0,
        depth3d: Double = 12.0,
        animation: WidgetAnimationPreset = .none,
        animationSpeed: Double = 1.0
    ) {
        self.typographyStyle = typographyStyle
        self.fontFamily = fontFamily
        self.fontSize = fontSize
        self.dateFontSize = dateFontSize
        self.fontWeight = fontWeight
        self.textColor = textColor
        self.secondaryColor = secondaryColor
        self.accentColor = accentColor
        self.opacity = opacity
        self.backgroundColor = backgroundColor
        self.backgroundOpacity = backgroundOpacity
        self.borderColor = borderColor
        self.borderWidth = borderWidth
        self.cornerRadius = cornerRadius
        self.alignment = alignment
        self.padding = padding
        self.letterSpacing = letterSpacing
        self.lineSpacing = lineSpacing
        self.shadowEnabled = shadowEnabled
        self.shadowOpacity = shadowOpacity
        self.shadowRadius = shadowRadius
        self.blurEnabled = blurEnabled
        self.blurMaterial = blurMaterial
        self.adaptiveWallpaper = adaptiveWallpaper
        self.enable3d = enable3d
        self.tiltX = tiltX
        self.tiltY = tiltY
        self.depth3d = depth3d
        self.animation = animation
        self.animationSpeed = animationSpeed
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        typographyStyle = try c.decode(TypographyStylePreset.self, forKey: .typographyStyle)
        fontFamily = try c.decode(String.self, forKey: .fontFamily)
        fontSize = try c.decode(Double.self, forKey: .fontSize)
        dateFontSize = try c.decode(Double.self, forKey: .dateFontSize)
        fontWeight = try c.decode(FontWeightToken.self, forKey: .fontWeight)
        textColor = try c.decode(String.self, forKey: .textColor)
        secondaryColor = try c.decode(String.self, forKey: .secondaryColor)
        accentColor = try c.decode(String.self, forKey: .accentColor)
        opacity = try c.decode(Double.self, forKey: .opacity)
        backgroundColor = try c.decode(String.self, forKey: .backgroundColor)
        backgroundOpacity = try c.decode(Double.self, forKey: .backgroundOpacity)
        borderColor = try c.decode(String.self, forKey: .borderColor)
        borderWidth = try c.decode(Double.self, forKey: .borderWidth)
        cornerRadius = try c.decode(Double.self, forKey: .cornerRadius)
        alignment = try c.decode(TextHorizontalAlignment.self, forKey: .alignment)
        padding = try c.decode(Double.self, forKey: .padding)
        letterSpacing = try c.decode(Double.self, forKey: .letterSpacing)
        lineSpacing = try c.decode(Double.self, forKey: .lineSpacing)
        shadowEnabled = try c.decode(Bool.self, forKey: .shadowEnabled)
        shadowOpacity = try c.decode(Double.self, forKey: .shadowOpacity)
        shadowRadius = try c.decode(Double.self, forKey: .shadowRadius)
        blurEnabled = try c.decode(Bool.self, forKey: .blurEnabled)
        blurMaterial = try c.decode(BlurMaterialToken.self, forKey: .blurMaterial)
        adaptiveWallpaper = try c.decodeIfPresent(Bool.self, forKey: .adaptiveWallpaper) ?? false
        enable3d = try c.decodeIfPresent(Bool.self, forKey: .enable3d) ?? false
        tiltX = try c.decodeIfPresent(Double.self, forKey: .tiltX) ?? 0.0
        tiltY = try c.decodeIfPresent(Double.self, forKey: .tiltY) ?? 0.0
        depth3d = try c.decodeIfPresent(Double.self, forKey: .depth3d) ?? 12.0
        animation = try c.decodeIfPresent(WidgetAnimationPreset.self, forKey: .animation) ?? .none
        animationSpeed = try c.decodeIfPresent(Double.self, forKey: .animationSpeed) ?? 1.0
    }
}

// MARK: - Clock Config

public enum ClockMode: String, Codable, CaseIterable {
    case digital
    case analog
    case hybrid
}

public enum ClockSkinStyle: String, Codable, CaseIterable {
    case standard
    case mond
    case anurati
    case elegance
    case simpleClean = "simple_clean"
    case neonHorizon = "neon_horizon"
    case horizonSplit = "horizon_split"
    case orbitMinimal = "orbit_minimal"
    case chronoEditorial = "chrono_editorial"
    case glassDock = "glass_dock"

    public var displayName: String {
        switch self {
        case .standard: return "Standard"
        case .mond: return "Mond"
        case .anurati: return "Anurati"
        case .elegance: return "Elegance"
        case .simpleClean: return "Simple Clean"
        case .neonHorizon: return "Neon Horizon"
        case .horizonSplit: return "Horizon Split"
        case .orbitMinimal: return "Orbit Minimal"
        case .chronoEditorial: return "Chrono Editorial"
        case .glassDock: return "Glass Dock"
        }
    }
}

public struct ClockSettings: Codable, Equatable {
    public var mode: ClockMode
    public var skinStyle: ClockSkinStyle
    public var use24Hour: Bool
    public var showSeconds: Bool
    public var showAmPm: Bool
    public var showDay: Bool
    public var showDate: Bool
    public var showTimezone: Bool
    public var dateFormat: String
    public var timezone: String // "system" or IANA identifier e.g. "America/New_York"
    public var tabularDigits: Bool

    public init(
        mode: ClockMode = .digital,
        skinStyle: ClockSkinStyle = .standard,
        use24Hour: Bool = true,
        showSeconds: Bool = false,
        showAmPm: Bool = true,
        showDay: Bool = true,
        showDate: Bool = true,
        showTimezone: Bool = false,
        dateFormat: String = "EEEE, MMMM d, yyyy",
        timezone: String = "system",
        tabularDigits: Bool = true
    ) {
        self.mode = mode
        self.skinStyle = skinStyle
        self.use24Hour = use24Hour
        self.showSeconds = showSeconds
        self.showAmPm = showAmPm
        self.showDay = showDay
        self.showDate = showDate
        self.showTimezone = showTimezone
        self.dateFormat = dateFormat
        self.timezone = timezone
        self.tabularDigits = tabularDigits
    }

    private enum CodingKeys: String, CodingKey {
        case mode, skinStyle, use24Hour, showSeconds, showAmPm, showDay, showDate, showTimezone, dateFormat, timezone, tabularDigits
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        mode = try c.decode(ClockMode.self, forKey: .mode)
        skinStyle = try c.decodeIfPresent(ClockSkinStyle.self, forKey: .skinStyle) ?? .standard
        use24Hour = try c.decode(Bool.self, forKey: .use24Hour)
        showSeconds = try c.decode(Bool.self, forKey: .showSeconds)
        showAmPm = try c.decode(Bool.self, forKey: .showAmPm)
        showDay = try c.decode(Bool.self, forKey: .showDay)
        showDate = try c.decode(Bool.self, forKey: .showDate)
        showTimezone = try c.decode(Bool.self, forKey: .showTimezone)
        dateFormat = try c.decode(String.self, forKey: .dateFormat)
        timezone = try c.decode(String.self, forKey: .timezone)
        tabularDigits = try c.decode(Bool.self, forKey: .tabularDigits)
    }
}

public struct WidgetDataConfig: Codable, Equatable {
    public var customText: String?
    public var customSubtitle: String?
    public var countdownTitle: String?
    public var countdownTarget: String?
    public var weatherCity: String?
    public var weatherLatitude: Double?
    public var weatherLongitude: Double?

    public init(
        customText: String? = nil,
        customSubtitle: String? = nil,
        countdownTitle: String? = nil,
        countdownTarget: String? = nil,
        weatherCity: String? = nil,
        weatherLatitude: Double? = nil,
        weatherLongitude: Double? = nil
    ) {
        self.customText = customText
        self.customSubtitle = customSubtitle
        self.countdownTitle = countdownTitle
        self.countdownTarget = countdownTarget
        self.weatherCity = weatherCity
        self.weatherLatitude = weatherLatitude
        self.weatherLongitude = weatherLongitude
    }
}

public struct WidgetInstance: Codable, Equatable, Identifiable {
    public var id: String
    public var name: String
    public var kind: WidgetKind
    public var enabled: Bool
    public var position: WidgetPosition
    public var interaction: WidgetInteraction
    public var appearance: WidgetAppearance
    public var clock: ClockSettings?
    public var data: WidgetDataConfig?

    public init(
        id: String = UUID().uuidString.lowercased(),
        name: String,
        kind: WidgetKind,
        enabled: Bool = true,
        position: WidgetPosition = WidgetPosition(),
        interaction: WidgetInteraction = WidgetInteraction(),
        appearance: WidgetAppearance = WidgetAppearance(),
        clock: ClockSettings? = nil,
        data: WidgetDataConfig? = nil
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.enabled = enabled
        self.position = position
        self.interaction = interaction
        self.appearance = appearance
        self.clock = clock
        self.data = data
    }

    public static func defaultClock(id: String = "clock-primary") -> WidgetInstance {
        WidgetInstance(
            id: id,
            name: "Desktop Clock",
            kind: .clock,
            enabled: true,
            position: WidgetPosition(displayId: "primary", x: 72, y: 72, width: 440, height: 196),
            interaction: WidgetInteraction(clickThrough: false, locked: false, layer: .desktop, spaces: .allSpaces),
            appearance: WidgetAppearance(),
            clock: ClockSettings()
        )
    }
}

// MARK: - Display & Events

public struct DisplayDescriptor: Codable, Equatable {
    public let id: String
    public let name: String
    public let isPrimary: Bool
    public let x: Double
    public let y: Double
    public let width: Double
    public let height: Double
    public let visibleX: Double
    public let visibleY: Double
    public let visibleWidth: Double
    public let visibleHeight: Double
    public let scaleFactor: Double
}

public struct NativeWidgetEvent: Codable, Equatable {
    public let type: String
    public let widgetId: String?
    public let displayId: String?
    public let x: Double?
    public let y: Double?
    public let width: Double?
    public let height: Double?
    public let message: String?

    public init(
        type: String,
        widgetId: String? = nil,
        displayId: String? = nil,
        x: Double? = nil,
        y: Double? = nil,
        width: Double? = nil,
        height: Double? = nil,
        message: String? = nil
    ) {
        self.type = type
        self.widgetId = widgetId
        self.displayId = displayId
        self.x = x
        self.y = y
        self.width = width
        self.height = height
        self.message = message
    }
}

// MARK: - Color Parsing Utility

public extension NSColor {
    static func fromHex(_ hex: String, alpha: Double = 1.0) -> NSColor {
        var cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("#") {
            cleaned.removeFirst()
        }
        guard cleaned.count == 6 || cleaned.count == 8, let value = UInt64(cleaned, radix: 16) else {
            return NSColor.white.withAlphaComponent(CGFloat(max(0, min(1, alpha))))
        }
        if cleaned.count == 8 {
            let r = CGFloat((value & 0xFF000000) >> 24) / 255.0
            let g = CGFloat((value & 0x00FF0000) >> 16) / 255.0
            let b = CGFloat((value & 0x0000FF00) >> 8) / 255.0
            let a = CGFloat(value & 0x000000FF) / 255.0
            return NSColor(srgbRed: r, green: g, blue: b, alpha: a * CGFloat(max(0, min(1, alpha))))
        }
        let r = CGFloat((value & 0xFF0000) >> 16) / 255.0
        let g = CGFloat((value & 0x00FF00) >> 8) / 255.0
        let b = CGFloat(value & 0x0000FF) / 255.0
        return NSColor(srgbRed: r, green: g, blue: b, alpha: CGFloat(max(0, min(1, alpha))))
    }

    func toHexString() -> String {
        guard let converted = usingColorSpace(.sRGB) else { return "#FFFFFF" }
        let r = Int((converted.redComponent * 255.0).rounded())
        let g = Int((converted.greenComponent * 255.0).rounded())
        let b = Int((converted.blueComponent * 255.0).rounded())
        return String(format: "#%02X%02X%02X", max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)))
    }
}
