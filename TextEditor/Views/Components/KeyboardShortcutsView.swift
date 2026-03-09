import SwiftUI

struct KeyboardShortcutsView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("File") {
                    shortcutRow("New File", shortcut: "⌘N")
                    shortcutRow("Open File", shortcut: "⌘O")
                    shortcutRow("Save", shortcut: "⌘S")
                    shortcutRow("Close Tab", shortcut: "⌘W")
                }

                Section("Format") {
                    shortcutRow("Bold", shortcut: "⌘B")
                    shortcutRow("Italic", shortcut: "⌘I")
                    shortcutRow("Code", shortcut: "⌘⇧K")
                    shortcutRow("Heading", shortcut: "⌘⇧H")
                    shortcutRow("Link", shortcut: "⌘K")
                    shortcutRow("List", shortcut: "⌘⇧L")
                    shortcutRow("Quote", shortcut: "⌘⇧.")
                }

                Section("View") {
                    shortcutRow("Toggle Preview", shortcut: "⌘⇧P")
                    shortcutRow("Find", shortcut: "⌘F")
                    shortcutRow("Quick Open", shortcut: "⌘P")
                    shortcutRow("Keyboard Shortcuts", shortcut: "⌘?")
                }
            }
            .navigationTitle("Keyboard Shortcuts")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 400, minHeight: 350)
        #endif
    }

    private func shortcutRow(_ action: String, shortcut: String) -> some View {
        HStack {
            Text(action)
            Spacer()
            Text(shortcut)
                .font(.system(.body, design: .monospaced))
                .foregroundStyle(.secondary)
        }
    }
}
