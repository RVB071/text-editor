import SwiftUI

struct CommitSheetView: View {
    let document: Document
    @Environment(GitHubService.self) private var gitHubService
    @Environment(DocumentService.self) private var documentService
    @Environment(\.dismiss) private var dismiss

    @State private var message: String
    @State private var isCommitting = false
    @State private var errorMessage: String?

    init(document: Document) {
        self.document = document
        _message = State(initialValue: "Update \(document.displayName)")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Commit Message") {
                    TextField("Describe your changes", text: $message, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section {
                    LabeledContent("File", value: document.displayName)
                    if case .gitHub(let repo, _, _) = document.source {
                        LabeledContent("Repository", value: repo.fullName)
                        LabeledContent("Branch", value: repo.defaultBranch)
                    }
                }

                if let error = errorMessage {
                    Section {
                        Label(error, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Commit & Push")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Commit & Push") {
                        Task { await commit() }
                    }
                    .disabled(message.trimmingCharacters(in: .whitespaces).isEmpty || isCommitting)
                }
            }
            .interactiveDismissDisabled(isCommitting)
        }
        #if os(macOS)
        .frame(minWidth: 400, minHeight: 280)
        #endif
    }

    private func commit() async {
        isCommitting = true
        errorMessage = nil
        do {
            try await documentService.saveGitHubDocument(
                id: document.id,
                gitHubService: gitHubService,
                message: message.trimmingCharacters(in: .whitespaces)
            )
            if case .gitHub(let repo, _, _) = document.source {
                documentService.showSuccess("Pushed to \(repo.fullName)")
            }
            // Notify sidebar to refresh file tree
            NotificationCenter.default.post(name: .fileTreeNeedsRefresh, object: nil)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
        isCommitting = false
    }
}
