import SwiftUI

struct ContentView: View {
    @Environment(GitHubAuthService.self) private var authService
    @Environment(DocumentService.self) private var documentService
    @State private var columnVisibility: NavigationSplitViewVisibility = .automatic
    @State private var showAuthSheet = false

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
        .task {
            _ = await authService.restoreSession()
        }
    }
}
