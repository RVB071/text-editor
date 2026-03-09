import SwiftUI

struct CommitHistoryView: View {
    let repo: GitHubRepository
    let filePath: String?
    @Environment(GitHubService.self) private var gitHubService
    @Environment(\.dismiss) private var dismiss

    @State private var commits: [GitHubCommit] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading history…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error = errorMessage {
                    VStack(spacing: 12) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.largeTitle)
                            .foregroundStyle(.red)
                        Text(error)
                            .foregroundStyle(.secondary)
                        Button("Retry") {
                            Task { await loadHistory() }
                        }
                    }
                    .padding()
                } else if commits.isEmpty {
                    ContentUnavailableView("No Commits", systemImage: "clock", description: Text("No commit history found."))
                } else {
                    List(commits) { commit in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(commit.commit.message.components(separatedBy: "\n").first ?? "")
                                .font(.body)
                                .lineLimit(2)

                            HStack(spacing: 8) {
                                if let author = commit.author {
                                    Text(author.login)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                } else {
                                    Text(commit.commit.author.name)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Text(commit.commit.author.date.prefix(10))
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)

                                Spacer()

                                Text(String(commit.sha.prefix(7)))
                                    .font(.system(.caption, design: .monospaced))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
            .navigationTitle(filePath != nil ? "File History" : "Commit History")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task {
                await loadHistory()
            }
        }
        #if os(macOS)
        .frame(minWidth: 500, minHeight: 400)
        #endif
    }

    private func loadHistory() async {
        isLoading = true
        errorMessage = nil
        do {
            commits = try await gitHubService.getCommitHistory(repo: repo, path: filePath)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
