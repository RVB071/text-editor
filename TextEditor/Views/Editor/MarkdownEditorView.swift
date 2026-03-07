import SwiftUI

struct MarkdownEditorView: View {
    @Binding var document: Document
    @Environment(EditorSettings.self) private var settings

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
        #if os(iOS)
        .textInputAutocapitalization(.never)
        #endif
        #if os(macOS)
        .background(Color(nsColor: .textBackgroundColor))
        #else
        .background(Color(uiColor: .systemBackground))
        #endif
    }
}
