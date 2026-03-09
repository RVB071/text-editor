import SwiftUI

struct CommitSheetView: View {
    let document: Document
    @Environment(GitHubService.self) private var gitHubService
    @Environment(DocumentService.self) private var documentService
    @Environment(\.dismiss) private var dismiss

    @State private var message: String
    @State private var isCommitting = false
    @State private var errorMessage: String?
    @State private var showConflictAlert = false
    @State private var conflictSHA: String?
    @State private var showDiff = false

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

                // Preview changes toggle
                Section {
                    DisclosureGroup("Preview Changes", isExpanded: $showDiff) {
                        DiffView(
                            original: "",
                            modified: document.content
                        )
                        .frame(maxHeight: 200)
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
            .alert("Conflict Detected", isPresented: $showConflictAlert) {
                Button("Pull Latest") {
                    Task { await pullLatest() }
                }
                Button("Force Push", role: .destructive) {
                    Task { await forceCommit() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("The file has been modified on GitHub. Pull the latest version or force push your changes.")
            }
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
            NotificationCenter.default.post(name: .fileTreeNeedsRefresh, object: nil)
            dismiss()
        } catch let error as GitHubAPIError {
            if case .conflict(let currentSHA) = error {
                conflictSHA = currentSHA
                showConflictAlert = true
            } else {
                errorMessage = error.localizedDescription
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        isCommitting = false
    }

    private func pullLatest() async {
        guard case .gitHub(let repo, let path, _) = document.source else { return }
        do {
            let (content, sha) = try await gitHubService.getFileContent(repo: repo, path: path)
            // Update the document with the latest content from GitHub
            documentService.updateDocumentAfterPull(id: document.id, content: content, sha: sha, repo: repo, path: path)
            documentService.showSuccess("Pulled latest version")
            dismiss()
        } catch {
            errorMessage = "Failed to pull: \(error.localizedDescription)"
        }
    }

    private func forceCommit() async {
        guard let sha = conflictSHA,
              case .gitHub(let repo, let path, _) = document.source else {
            errorMessage = "Cannot force push without updated SHA"
            return
        }

        isCommitting = true
        errorMessage = nil
        do {
            let newSHA = try await gitHubService.saveFile(
                repo: repo,
                path: path,
                content: document.content,
                sha: sha,
                message: message.trimmingCharacters(in: .whitespaces)
            )
            documentService.updateDocumentAfterSave(id: document.id, sha: newSHA, repo: repo, path: path)
            documentService.showSuccess("Force pushed to \(repo.fullName)")
            NotificationCenter.default.post(name: .fileTreeNeedsRefresh, object: nil)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
        isCommitting = false
    }
}
