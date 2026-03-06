import SwiftUI

struct MarkdownPreviewView: View {
    let content: String
    @Environment(MarkdownService.self) private var markdownService
    @State private var rendered = AttributedString("")
    @State private var renderTask: Task<Void, Never>?

    var body: some View {
        ScrollView {
            Text(rendered)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        #if os(macOS)
        .background(Color(nsColor: .textBackgroundColor))
        #else
        .background(Color(uiColor: .systemBackground))
        #endif
        .task(id: content) {
            renderTask?.cancel()
            renderTask = Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(200))
                guard !Task.isCancelled else { return }
                rendered = markdownService.renderForPreview(content)
            }
        }
    }
}
