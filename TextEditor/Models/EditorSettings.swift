import SwiftUI

@MainActor @Observable
class EditorSettings {
    @ObservationIgnored @AppStorage("editorFontSize") var fontSize: Double = 15
    @ObservationIgnored @AppStorage("editorFontFamily") var fontFamily: String = "SF Mono"
    @ObservationIgnored @AppStorage("showLineNumbers") var showLineNumbers: Bool = false
    @ObservationIgnored @AppStorage("wordWrap") var wordWrap: Bool = true
    @ObservationIgnored @AppStorage("showPreview") var showPreview: Bool = true
    @ObservationIgnored @AppStorage("tabSize") var tabSize: Int = 4

    var editorFont: Font {
        .system(size: fontSize, design: .monospaced)
    }

    var editorUIFont: PlatformFont {
        #if os(macOS)
        return NSFont.monospacedSystemFont(ofSize: fontSize, weight: .regular)
        #else
        return UIFont.monospacedSystemFont(ofSize: fontSize, weight: .regular)
        #endif
    }
}

#if os(macOS)
typealias PlatformFont = NSFont
#else
typealias PlatformFont = UIFont
#endif
