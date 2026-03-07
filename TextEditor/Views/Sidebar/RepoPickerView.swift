import SwiftUI

struct RepoPickerView: View {
    @Environment(GitHubAuthService.self) private var authService
    @Environment(\.dismiss) private var dismiss
    @State private var availableRepos: [GitHubRepository] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading repositories...")
                } else if let error = errorMessage {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.largeTitle)
                            .foregroundStyle(.red)
                        Text(error)
                            .foregroundStyle(.secondary)
                        Button("Retry") {
                            Task { await loadRepos() }
                        }
                    }
                } else {
                    List(availableRepos) { repo in
                        let isAdded = authService.storedRepositories.contains { $0.repoId == repo.id }
                        
                        Button {
                            authService.addRepository(repo)
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(repo.name)
                                            .font(.body)
                                        if repo.isPrivate {
                                            Image(systemName: "lock.fill")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    
                                    if let desc = repo.description, !desc.isEmpty {
                                        Text(desc)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                    }
                                }
                                
                                Spacer()
                                
                                if isAdded {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(.tint)
                                }
                            }
                        }
                        .disabled(isAdded)
                    }
                }
            }
            .navigationTitle("Add Repository")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .task {
                await loadRepos()
            }
        }
    }

    private func loadRepos() async {
        isLoading = true
        errorMessage = nil
        
        do {
            availableRepos = try await authService.fetchAndAddRepositories()
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
}
