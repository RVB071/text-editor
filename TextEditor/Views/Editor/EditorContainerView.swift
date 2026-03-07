import SwiftUI

struct EditorContainerView: View {
    @Environment(DocumentService.self) private var documentService
    @Environment(EditorSettings.self) private var settings

    var body: some View {
        ZStack {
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
        #if os(macOS)
        .background(Color(nsColor: .textBackgroundColor))
        #else
        .background(Color(uiColor: .systemBackground))
        #endif
    }
}
