import SwiftUI

struct RepositoryListView: View {
    let repositories: [GitHubRepository]
    @Binding var selectedRepo: GitHubRepository?

    var body: some View {
        ForEach(repositories, id: \.id) { repo in
            repoRow(repo)
        }
    }

    private func repoRow(_ repo: GitHubRepository) -> some View {
        let isSelected = selectedRepo?.id == repo.id

        return Button {
            withAnimation(.spring(duration: 0.25)) {
                selectedRepo = isSelected ? nil : repo
            }
        } label: {
            HStack {
                Image(systemName: repo.isPrivate ? "lock.fill" : "book.closed")
                    .foregroundStyle(.secondary)
                    .frame(width: 20)

                VStack(alignment: .leading, spacing: 2) {
                    Text(repo.name)
                        .font(.body)
                        .lineLimit(1)

                    if let desc = repo.description, !desc.isEmpty {
                        Text(desc)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(.tint)
                        .font(.caption)
                }
            }
        }
        .buttonStyle(.plain)
    }
}
