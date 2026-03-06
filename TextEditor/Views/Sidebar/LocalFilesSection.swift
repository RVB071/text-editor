import SwiftUI

struct LocalFilesSection: View {
    @Binding var showFileImporter: Bool
    @Environment(DocumentService.self) private var documentService

    var body: some View {
        Section("Local Files") {
            Button("Open File…", systemImage: "doc.badge.plus") {
                showFileImporter = true
            }

            let localDocs = documentService.openDocuments.filter(\.isLocal)
            if !localDocs.isEmpty {
                ForEach(localDocs) { doc in
                    Button {
                        documentService.activateDocument(id: doc.id)
                    } label: {
                        Label(doc.displayName, systemImage: doc.isModified ? "doc.text.fill" : "doc.text")
                    }
                }
            }
        }
    }
}
