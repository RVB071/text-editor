import SwiftUI

struct DocumentTabsView: View {
    @Environment(DocumentService.self) private var documentService
    @Namespace private var tabNamespace

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            GlassEffectContainer(spacing: 4) {
                HStack(spacing: 4) {
                    ForEach(documentService.openDocuments) { doc in
                        TabItemView(
                            document: doc,
                            isActive: doc.id == documentService.activeDocumentId
                        ) {
                            documentService.activateDocument(id: doc.id)
                        } onClose: {
                            documentService.forceCloseDocument(id: doc.id)
                        }
                        .glassEffect(
                            doc.id == documentService.activeDocumentId
                                ? .regular.tint(Color.accentColor)
                                : .regular
                        )
                        .glassEffectID(doc.id.uuidString, in: tabNamespace)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
            }
        }
    }
}

private struct TabItemView: View {
    let document: Document
    let isActive: Bool
    let onActivate: () -> Void
    let onClose: () -> Void

    var body: some View {
        Button(action: onActivate) {
            HStack(spacing: 6) {
                if document.isModified {
                    Circle()
                        .fill(.primary)
                        .frame(width: 6, height: 6)
                }

                Text(document.displayName)
                    .font(.callout)
                    .lineLimit(1)

                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
        .buttonStyle(.plain)
    }
}
