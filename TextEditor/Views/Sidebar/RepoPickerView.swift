import SwiftUI

struct RepoPickerView: View {
    @Environment(GitHubAuthService.self) private var authService
    @Environment(\.dismiss) private var dismiss
    @State private var availableRepos: [GitHubRepository] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var searchText = ""

    private var filteredRepos: [GitHubRepository] {
        if searchText.isEmpty {
            return availableRepos
        }
        return availableRepos.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.fullName.localizedCaseInsensitiveContains(searchText) ||
            ($0.description?.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading repositories...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error = errorMessage {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.largeTitle)
                            .foregroundStyle(.red)
                        Text(error)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Button("Retry") {
                            Task { await loadRepos() }
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding()
                } else if filteredRepos.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    List(filteredRepos) { repo in
                        RepoPickerRow(
                            repo: repo,
                            isAdded: isRepoAdded(repo),
                            onToggle: { toggleRepo(repo) }
                        )
                    }
                }
            }
            .navigationTitle("Manage Repositories")
            .searchable(text: $searchText, prompt: "Search repositories")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .task {
                await loadRepos()
            }
        }
    }

    private func isRepoAdded(_ repo: GitHubRepository) -> Bool {
        authService.storedRepositories.contains { $0.repoId == repo.id }
    }

    private func toggleRepo(_ repo: GitHubRepository) {
        if isRepoAdded(repo) {
            authService.removeRepositoryByRepoId(repo.id)
        } else {
            authService.addRepository(repo)
        }
    }

    private func loadRepos() async {
        isLoading = true
        errorMessage = nil

        do {
            availableRepos = try await authService.fetchAvailableRepositories()
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
}

// MARK: - Row

private struct RepoPickerRow: View {
    let repo: GitHubRepository
    let isAdded: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(repo.name)
                            .font(.body)
                            .foregroundStyle(.primary)

                        if repo.isPrivate {
                            Image(systemName: "lock.fill")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Text(repo.fullName)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if let desc = repo.description, !desc.isEmpty {
                        Text(desc)
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                            .lineLimit(2)
                    }
                }

                Spacer()

                Image(systemName: isAdded ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isAdded ? Color.accentColor : .secondary)
                    .contentTransition(.symbolEffect(.replace))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
