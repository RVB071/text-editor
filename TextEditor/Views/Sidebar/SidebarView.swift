import SwiftUI

struct SidebarView: View {
    @Environment(GitHubAuthService.self) private var authService
    @Environment(GitHubService.self) private var gitHubService
    @Environment(DocumentService.self) private var documentService

    @Binding var showAuthSheet: Bool
    @State private var selectedStoredRepo: StoredRepository?
    @State private var fileTree: [GitHubFile] = []
    @State private var isLoadingTree = false
    @State private var showFileImporter = false
    @State private var searchText = ""
    @State private var showRepoPicker = false
    @State private var showRepoCustomize = false
    @State private var showSettings = false
    @State private var fileTreeError: String?

    var body: some View {
        List {
            LocalFilesSection(showFileImporter: $showFileImporter)

            if authService.isAuthenticated {
                Section {
                    ForEach(authService.storedRepositories) { repo in
                        StoredRepoRow(
                            repo: repo,
                            isSelected: selectedStoredRepo?.id == repo.id
                        ) {
                            selectedStoredRepo = repo
                        }
                        .onTapGesture {
                            selectedStoredRepo = repo
                        }
                        .contextMenu {
                            Button {
                                showRepoCustomize = true
                            } label: {
                                Label("Customize", systemImage: "pencil")
                            }

                            Button(role: .destructive) {
                                authService.removeRepository(id: repo.id)
                                if selectedStoredRepo?.id == repo.id {
                                    selectedStoredRepo = nil
                                    fileTree = []
                                }
                            } label: {
                                Label("Remove", systemImage: "trash")
                            }
                        }
                        .sheet(isPresented: $showRepoCustomize) {
                            if let repo = selectedStoredRepo {
                                RepoCustomizeView(repository: repo)
                            }
                        }
                    }
                    .onMove { source, destination in
                        authService.reorderRepositories(from: source, to: destination)
                    }

                    Button {
                        showRepoPicker = true
                    } label: {
                        Label("Add Repository", systemImage: "plus.circle")
                    }
                } header: {
                    HStack {
                        Text("Repositories")
                        Spacer()
                        Button {
                            showRepoPicker = true
                        } label: {
                            Image(systemName: "plus.circle")
                        }
                    }
                }

                if let storedRepo = selectedStoredRepo {
                    Section(storedRepo.displayName) {
                        if isLoadingTree {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                        } else {
                            FileTreeView(files: fileTree) { file in
                                Task {
                                    let githubRepo = GitHubRepository(
                                        id: storedRepo.repoId,
                                        name: storedRepo.name,
                                        fullName: storedRepo.fullName,
                                        owner: GitHubRepository.GitHubOwner(login: storedRepo.owner, avatarUrl: storedRepo.ownerAvatarUrl),
                                        isPrivate: storedRepo.isPrivate,
                                        defaultBranch: storedRepo.defaultBranch,
                                        description: storedRepo.repoDescription,
                                        htmlUrl: storedRepo.htmlUrl
                                    )
                                    do {
                                        try await documentService.openGitHubFile(
                                            repo: githubRepo,
                                            file: file,
                                            gitHubService: gitHubService
                                        )
                                    } catch {
                                        documentService.errorMessage = error.localizedDescription
                                    }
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
        .sheet(isPresented: $showRepoPicker) {
            RepoPickerView()
        }
        .onChange(of: selectedStoredRepo) {
            Task { await loadFileTree() }
        }
        .alert("Failed to Load File Tree", isPresented: .init(
            get: { fileTreeError != nil },
            set: { if !$0 { fileTreeError = nil } }
        )) {
            Button("Retry") {
                Task { await loadFileTree() }
            }
            Button("OK", role: .cancel) {}
        } message: {
            if let error = fileTreeError {
                Text(error)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .fileTreeNeedsRefresh)) { _ in
            Task { await loadFileTree() }
        }
        #if os(iOS)
        .sheet(isPresented: $showSettings) {
            NavigationStack {
                SettingsView()
                    .navigationTitle("Settings")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showSettings = false }
                        }
                    }
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
            }
        }
        #endif
    }

    private func loadFileTree() async {
        guard let storedRepo = selectedStoredRepo else {
            fileTree = []
            return
        }
        isLoadingTree = true
        defer { isLoadingTree = false }

        let githubRepo = GitHubRepository(
            id: storedRepo.repoId,
            name: storedRepo.name,
            fullName: storedRepo.fullName,
            owner: GitHubRepository.GitHubOwner(login: storedRepo.owner, avatarUrl: storedRepo.ownerAvatarUrl),
            isPrivate: storedRepo.isPrivate,
            defaultBranch: storedRepo.defaultBranch,
            description: storedRepo.repoDescription,
            htmlUrl: storedRepo.htmlUrl
        )

        do {
            fileTree = try await gitHubService.getFileTree(repo: githubRepo)
        } catch {
            fileTree = []
            fileTreeError = error.localizedDescription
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

struct StoredRepoRow: View {
    let repo: StoredRepository
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 10) {
                Image(systemName: repo.iconName)
                    .foregroundStyle(Color(hex: repo.iconColor) ?? .blue)
                    .frame(width: 24)

                VStack(alignment: .leading, spacing: 2) {
                    Text(repo.displayName)
                        .font(.body)
                        .lineLimit(1)

                    if repo.displayName != repo.name {
                        Text(repo.name)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                Spacer()

                if repo.isPrivate {
                    Image(systemName: "lock.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.caption)
                        .foregroundStyle(.tint)
                }
            }
        }
        .buttonStyle(.plain)
    }
}
