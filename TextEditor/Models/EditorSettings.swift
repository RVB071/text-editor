import SwiftUI

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

@MainActor @Observable
class EditorSettings {
    @ObservationIgnored @AppStorage("editorFontSize") var fontSize: Double = 15
    @ObservationIgnored @AppStorage("editorFontFamily") var fontFamily: String = "SF Mono"
    @ObservationIgnored @AppStorage("showLineNumbers") var showLineNumbers: Bool = false
    @ObservationIgnored @AppStorage("wordWrap") var wordWrap: Bool = true
    @ObservationIgnored @AppStorage("showPreview") var showPreview: Bool = true
    @ObservationIgnored @AppStorage("tabSize") var tabSize: Int = 4
    @ObservationIgnored @AppStorage("appearanceMode") var appearanceModeRaw: String = AppearanceMode.system.rawValue
    @ObservationIgnored @AppStorage("autoSaveEnabled") var autoSaveEnabled: Bool = true

    var appearanceMode: AppearanceMode {
        get { AppearanceMode(rawValue: appearanceModeRaw) ?? .system }
        set { appearanceModeRaw = newValue.rawValue }
    }

    var colorScheme: ColorScheme? {
        appearanceMode.colorScheme
    }

    var editorFont: Font {
        .custom(fontFamily, size: fontSize)
    }

    var editorUIFont: PlatformFont {
        #if os(macOS)
        return NSFont(name: fontFamily, size: fontSize) ?? NSFont.monospacedSystemFont(ofSize: fontSize, weight: .regular)
        #else
        return UIFont(name: fontFamily, size: fontSize) ?? UIFont.monospacedSystemFont(ofSize: fontSize, weight: .regular)
        #endif
    }
}

#if os(macOS)
typealias PlatformFont = NSFont
#else
typealias PlatformFont = UIFont
#endif
