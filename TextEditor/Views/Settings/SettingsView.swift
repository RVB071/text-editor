import SwiftUI

struct SettingsView: View {
    @Environment(EditorSettings.self) private var settings

    var body: some View {
        Form {
            Section("Appearance") {
                Picker("Theme", selection: Bindable(settings).appearanceModeRaw) {
                    ForEach(AppearanceMode.allCases) { mode in
                        Text(mode.displayName).tag(mode.rawValue)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("Editor") {
                Picker("Font", selection: Bindable(settings).fontFamily) {
                    Text("SF Mono").tag("SF Mono")
                    Text("Menlo").tag("Menlo")
                    Text("Monaco").tag("Monaco")
                    Text("Courier New").tag("Courier New")
                }

                HStack {
                    Text("Font Size: \(Int(settings.fontSize))")
                    Slider(value: Bindable(settings).fontSize, in: 10...32, step: 1)
                }

                Toggle("Word Wrap", isOn: Bindable(settings).wordWrap)
                Toggle("Auto-Save Local Files", isOn: Bindable(settings).autoSaveEnabled)
            }

            Section("Preview") {
                Toggle("Show Preview Panel", isOn: Bindable(settings).showPreview)
            }

            GitHubSettingsView()
        }
        #if os(macOS)
        .formStyle(.grouped)
        .frame(minWidth: 450, minHeight: 350)
        #endif
    }
}
