import SwiftUI

struct NewFileSheet: View {
    let repo: GitHubRepository
    let branch: String
    @Environment(GitHubService.self) private var gitHubService
    @Environment(DocumentService.self) private var documentService
    @Environment(\.dismiss) private var dismiss

    @State private var fileName = ""
    @State private var initialContent = ""
    @State private var isCreating = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("File Name") {
                    TextField("example.md", text: $fileName)
                        .autocorrectionDisabled()
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        #endif
                }

                Section("Initial Content (optional)") {
                    TextEditor(text: $initialContent)
                        .frame(minHeight: 100)
                        .font(.system(.body, design: .monospaced))
                }

                if let error = errorMessage {
                    Section {
                        Label(error, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("New File")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        Task { await createFile() }
                    }
                    .disabled(fileName.trimmingCharacters(in: .whitespaces).isEmpty || isCreating)
                }
            }
            .interactiveDismissDisabled(isCreating)
        }
        #if os(macOS)
        .frame(minWidth: 400, minHeight: 300)
        #endif
    }

    private func createFile() async {
        isCreating = true
        errorMessage = nil

        let trimmedName = fileName.trimmingCharacters(in: .whitespaces)
        do {
            _ = try await gitHubService.createFile(
                repo: repo,
                path: trimmedName,
                content: initialContent,
                message: "Create \(trimmedName)",
                branch: branch
            )
            NotificationCenter.default.post(name: .fileTreeNeedsRefresh, object: nil)
            documentService.showSuccess("Created \(trimmedName)")
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
        isCreating = false
    }
}
