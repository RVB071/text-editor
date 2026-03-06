import SwiftUI

struct EditorContainerView: View {
    @Environment(DocumentService.self) private var documentService
    @Environment(EditorSettings.self) private var settings

    var body: some View {
        VStack(spacing: 0) {
            if !documentService.openDocuments.isEmpty {
                DocumentTabsView()
            }

            if let id = documentService.activeDocumentId {
                SplitEditorView(document: documentService.binding(for: id))
                    .id(id)
            } else {
                WelcomeView()
            }
        }
        #if os(macOS)
        .background(Color(nsColor: .textBackgroundColor))
        #else
        .background(Color(uiColor: .systemBackground))
        #endif
    }
}
