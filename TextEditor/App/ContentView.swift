import SwiftUI

struct ContentView: View {
    @Environment(GitHubAuthService.self) private var authService
    @Environment(DocumentService.self) private var documentService
    @Environment(EditorSettings.self) private var settings
    @State private var columnVisibility: NavigationSplitViewVisibility = .automatic
    @State private var showAuthSheet = false
    @State private var showFileImporter = false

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
        .task {
            _ = await authService.restoreSession()
        }
        .preferredColorScheme(settings.colorScheme)
        #if os(iOS)
        .onKeyPress(.init("n"), phases: .down) { _ in
            documentService.createNewDocument()
            return .handled
        }
        #endif
    }
}
