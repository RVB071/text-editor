import SwiftUI

struct MarkdownEditorView: View {
    @Binding var document: Document
    @Environment(MarkdownService.self) private var markdownService
    @Environment(EditorSettings.self) private var settings

    @State private var attributedText = AttributedString("")
    @State private var highlightTask: Task<Void, Never>?
    @State private var isUpdatingFromHighlight = false

    var body: some View {
        TextEditor(text: $attributedText)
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
            .onAppear {
                attributedText = markdownService.highlightForEditor(document.content)
            }
            .onChange(of: attributedText) {
                guard !isUpdatingFromHighlight else { return }

                let plainText = String(attributedText.characters)
                guard plainText != document.content else { return }

                document.content = plainText
                document.isModified = true

                highlightTask?.cancel()
                highlightTask = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(200))
                    guard !Task.isCancelled else { return }

                    isUpdatingFromHighlight = true
                    attributedText = markdownService.highlightForEditor(document.content)
                    isUpdatingFromHighlight = false
                }
            }
    }
}
