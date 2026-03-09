import SwiftUI

struct MarkdownEditorView: View {
    @Binding var document: Document
    @Environment(EditorSettings.self) private var settings
    @State private var showFind = false

    var body: some View {
        TextEditor(text: Binding(
            get: { document.content },
            set: { newValue in
                guard newValue != document.content else { return }
                document.content = newValue
                document.isModified = true
            }
        ))
        .font(settings.editorFont)
        .fontDesign(.monospaced)
        .scrollContentBackground(.hidden)
        .autocorrectionDisabled()
        .findNavigator(isPresented: $showFind)
        .findDisabled(false)
        .replaceDisabled(false)
        #if os(iOS)
        .textInputAutocapitalization(.never)
        #endif
        #if os(macOS)
        .background(Color(nsColor: .textBackgroundColor))
        #else
        .background(Color(uiColor: .systemBackground))
        #endif
        .onReceive(NotificationCenter.default.publisher(for: .toggleFind)) { _ in
            showFind.toggle()
        }
    }
}
