import SwiftUI

struct EditorContainerView: View {
    @Environment(DocumentService.self) private var documentService
    @Environment(EditorSettings.self) private var settings
    @State private var showExport = false

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                if !documentService.openDocuments.isEmpty {
                    DocumentTabsView()
                }

                // Breadcrumb bar
                if let doc = documentService.activeDocument {
                    BreadcrumbBar(document: doc)
                }

                if let id = documentService.activeDocumentId {
                    SplitEditorView(document: documentService.binding(for: id))
                        .id(id)
                } else {
                    WelcomeView()
                }
            }

            // Offline indicator
            VStack {
                OfflineIndicatorView()
                    .padding(.top, 4)
                Spacer()
            }

            // Loading overlay when fetching a GitHub file
            if documentService.isLoadingFile {
                Color.black.opacity(0.25)
                    .ignoresSafeArea()
                VStack(spacing: 12) {
                    ProgressView()
                        .controlSize(.large)
                    if let name = documentService.loadingFileName {
                        Text("Loading \(name)\u{2026}")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(24)
                #if os(macOS)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                #else
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                #endif
            }

            // Success banner
            if let success = documentService.successMessage {
                VStack {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Text(success)
                            .font(.callout.weight(.medium))
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    #if os(macOS)
                    .background(.regularMaterial, in: Capsule())
                    #else
                    .background(.ultraThinMaterial, in: Capsule())
                    #endif
                    .shadow(radius: 4)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    Spacer()
                }
                .padding(.top, 8)
                .animation(.easeInOut, value: documentService.successMessage)
            }
        }
        .alert("Error", isPresented: .init(
            get: { documentService.errorMessage != nil },
            set: { if !$0 { documentService.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            if let error = documentService.errorMessage {
                Text(error)
            }
        }
        .sheet(isPresented: $showExport) {
            if let doc = documentService.activeDocument {
                ExportView(content: doc.content, fileName: doc.displayName)
            }
        }
        #if os(macOS)
        .background(Color(nsColor: .textBackgroundColor))
        #else
        .background(Color(uiColor: .systemBackground))
        #endif
    }
}

// MARK: - Breadcrumb Bar

private struct BreadcrumbBar: View {
    let document: Document

    var body: some View {
        HStack(spacing: 4) {
            breadcrumbContent
            Spacer()
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        #if os(macOS)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.5))
        #else
        .background(Color(uiColor: .secondarySystemBackground).opacity(0.5))
        #endif
    }

    @ViewBuilder
    private var breadcrumbContent: some View {
        switch document.source {
        case .gitHub(let repo, let path, _):
            Text(repo.fullName)
                .fontWeight(.medium)

            let segments = path.components(separatedBy: "/")
            ForEach(Array(segments.enumerated()), id: \.offset) { index, segment in
                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundStyle(.quaternary)

                if index == segments.count - 1 {
                    Text(segment)
                        .fontWeight(.medium)
                } else {
                    Text(segment)
                }
            }

        case .local(let url):
            Image(systemName: "doc.text")
                .font(.caption2)
            Text(url.lastPathComponent)
                .fontWeight(.medium)

        case .untitled:
            Image(systemName: "doc.text")
                .font(.caption2)
            Text("Untitled")
                .fontWeight(.medium)
        }
    }
}
