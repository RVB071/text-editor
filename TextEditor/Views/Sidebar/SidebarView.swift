import SwiftUI

struct SidebarView: View {
    @Environment(GitHubAuthService.self) private var authService
    @Environment(GitHubService.self) private var gitHubService
    @Environment(DocumentService.self) private var documentService

    @Binding var showAuthSheet: Bool
    @State private var repositories: [GitHubRepository] = []
    @State private var selectedRepo: GitHubRepository?
    @State private var fileTree: [GitHubFile] = []
    @State private var isLoadingTree = false
    @State private var showFileImporter = false
    @State private var searchText = ""

    var body: some View {
        List {
            LocalFilesSection(showFileImporter: $showFileImporter)

            if authService.isAuthenticated {
                Section("GitHub Repositories") {
                    RepositoryListView(
                        repositories: filteredRepos,
                        selectedRepo: $selectedRepo
                    )
                }

                if let repo = selectedRepo {
                    Section(repo.name) {
                        if isLoadingTree {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                        } else {
                            FileTreeView(files: fileTree) { file in
                                Task {
                                    try? await documentService.openGitHubFile(
                                        repo: repo,
                                        file: file,
                                        gitHubService: gitHubService
                                    )
                                }
                            }
                        }
                    }
                }
            } else {
                Section("GitHub") {
                    Button("Connect to GitHub", systemImage: "person.badge.key") {
                        showAuthSheet = true
                    }
                }
            }
        }
        .navigationTitle("Explorer")
        .searchable(text: $searchText, prompt: "Search files & repos")
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [.plainText, .text, .sourceCode],
            allowsMultipleSelection: true
        ) { result in
            handleFileImport(result)
        }
        .task {
            if authService.isAuthenticated { await loadRepos() }
        }
        .onChange(of: authService.isAuthenticated) {
            if authService.isAuthenticated {
                Task { await loadRepos() }
            } else {
                repositories = []
                selectedRepo = nil
                fileTree = []
            }
        }
        .onChange(of: selectedRepo) {
            Task { await loadFileTree() }
        }
    }

    private var filteredRepos: [GitHubRepository] {
        guard !searchText.isEmpty else { return repositories }
        return repositories.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    private func loadRepos() async {
        do {
            repositories = try await gitHubService.listRepositories()
        } catch {
            repositories = []
        }
    }

    private func loadFileTree() async {
        guard let repo = selectedRepo else {
            fileTree = []
            return
        }
        isLoadingTree = true
        defer { isLoadingTree = false }

        do {
            fileTree = try await gitHubService.getFileTree(repo: repo)
        } catch {
            fileTree = []
        }
    }

    private func handleFileImport(_ result: Result<[URL], Error>) {
        guard let urls = try? result.get() else { return }
        for url in urls {
            guard url.startAccessingSecurityScopedResource() else { continue }
            defer { url.stopAccessingSecurityScopedResource() }
            try? documentService.openLocalFile(url: url)
        }
    }
}
