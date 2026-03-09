import SwiftUI

struct ContentView: View {
    @Environment(GitHubAuthService.self) private var authService
    @Environment(DocumentService.self) private var documentService
    @Environment(EditorSettings.self) private var settings
    @State private var columnVisibility: NavigationSplitViewVisibility = .automatic
    @State private var showAuthSheet = false
    @State private var showFileImporter = false

    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var sizeClass
    #endif

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            SidebarView(showAuthSheet: $showAuthSheet)
        } detail: {
            EditorContainerView()
                .backgroundExtensionEffect()
        }
        .sheet(isPresented: $showAuthSheet) {
            GitHubAuthView()
        }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [.plainText, .text, .sourceCode],
            allowsMultipleSelection: true
        ) { result in
            guard let urls = try? result.get() else { return }
            for url in urls {
                guard url.startAccessingSecurityScopedResource() else { continue }
                defer { url.stopAccessingSecurityScopedResource() }
                try? documentService.openLocalFile(url: url)
            }
        }
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            handleDrop(providers)
        }
        .task {
            _ = await authService.restoreSession()
        }
        .preferredColorScheme(settings.colorScheme)
        // Auto-navigate to editor when a document opens (critical for iPhone)
        .onChange(of: documentService.activeDocumentId) {
            #if os(iOS)
            if documentService.activeDocumentId != nil, sizeClass == .compact {
                columnVisibility = .detailOnly
            }
            #endif
        }
        #if os(iOS)
        .onKeyPress(.init("n"), phases: .down) { _ in
            documentService.createNewDocument()
            return .handled
        }
        #endif
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        var handled = false
        for provider in providers {
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                guard let url else { return }
                Task { @MainActor in
                    try? documentService.openLocalFile(url: url)
                }
            }
            handled = true
        }
        return handled
    }
}
