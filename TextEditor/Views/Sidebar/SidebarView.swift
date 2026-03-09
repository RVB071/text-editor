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
    @State private var selectedBranch: String?
    @State private var branches: [GitHubBranch] = []
    @State private var showNewFileSheet = false
    @State private var showCommitHistory = false
    @State private var showQuickOpen = false
    @State private var historyFilePath: String?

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
                        .contextMenu {
                            Button {
                                selectedStoredRepo = repo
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
                    Section {
                        if isLoadingTree {
                            SkeletonView()
                        } else if fileTree.isEmpty {
                            Text("No files found")
                                .foregroundStyle(.secondary)
                        } else {
                            FileTreeView(
                                files: filteredFileTree,
                                onFileSelected: { file in
                                    openFile(file, in: storedRepo)
                                },
                                repo: storedRepo.toGitHubRepository(),
                                branch: selectedBranch
                            )
                        }
                    } header: {
                        HStack(spacing: 8) {
                            Text(storedRepo.displayName)

                            Spacer()

                            if !branches.isEmpty {
                                BranchSelectorView(
                                    branches: branches,
                                    selectedBranch: $selectedBranch,
                                    defaultBranch: storedRepo.defaultBranch
                                )
                            }

                            Button {
                                showNewFileSheet = true
                            } label: {
                                Image(systemName: "doc.badge.plus")
                            }

                            Button {
                                showCommitHistory = true
                            } label: {
                                Image(systemName: "clock.arrow.circlepath")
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
        .sheet(isPresented: $showRepoCustomize) {
            if let repo = selectedStoredRepo {
                RepoCustomizeView(repository: repo)
            }
        }
        .sheet(isPresented: $showNewFileSheet) {
            if let storedRepo = selectedStoredRepo {
                NewFileSheet(
                    repo: storedRepo.toGitHubRepository(),
                    branch: selectedBranch ?? storedRepo.defaultBranch
                )
            }
        }
        .sheet(isPresented: $showCommitHistory) {
            if let storedRepo = selectedStoredRepo {
                CommitHistoryView(
                    repo: storedRepo.toGitHubRepository(),
                    filePath: historyFilePath
                )
            }
        }
        .sheet(isPresented: $showQuickOpen) {
            if let storedRepo = selectedStoredRepo {
                QuickOpenView(fileTree: fileTree) { file in
                    openFile(file, in: storedRepo)
                }
            }
        }
        .onChange(of: selectedStoredRepo) {
            selectedBranch = nil
            branches = []
            Task { await loadFileTree() }
        }
        .onChange(of: selectedBranch) {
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
        .onReceive(NotificationCenter.default.publisher(for: .showCommitHistory)) { notification in
            historyFilePath = notification.object as? String
            showCommitHistory = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .showQuickOpen)) { _ in
            showQuickOpen = true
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

    // MARK: - Filtered File Tree

    private var filteredFileTree: [GitHubFile] {
        if searchText.isEmpty { return fileTree }
        return filterFiles(fileTree, matching: searchText)
    }

    private func filterFiles(_ files: [GitHubFile], matching query: String) -> [GitHubFile] {
        files.compactMap { file in
            if file.type == .dir {
                if let children = file.children {
                    let filtered = filterFiles(children, matching: query)
                    if !filtered.isEmpty {
                        return GitHubFile(
                            name: file.name,
                            path: file.path,
                            type: file.type,
                            sha: file.sha,
                            size: file.size,
                            children: filtered
                        )
                    }
                }
                return nil
            } else {
                return file.name.localizedCaseInsensitiveContains(query) ? file : nil
            }
        }
    }

    // MARK: - Actions

    private func openFile(_ file: GitHubFile, in storedRepo: StoredRepository) {
        Task {
            let githubRepo = storedRepo.toGitHubRepository()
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

    private func loadFileTree() async {
        guard let storedRepo = selectedStoredRepo else {
            fileTree = []
            return
        }
        isLoadingTree = true
        defer { isLoadingTree = false }

        let githubRepo = storedRepo.toGitHubRepository()

        do {
            fileTree = try await gitHubService.getFileTree(repo: githubRepo, branch: selectedBranch)

            // Load branches if not yet loaded
            if branches.isEmpty {
                branches = (try? await gitHubService.listBranches(repo: githubRepo)) ?? []
            }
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
