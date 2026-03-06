import SwiftUI

@main
struct TextEditorApp: App {
    @State private var authService: GitHubAuthService
    @State private var gitHubService: GitHubService
    @State private var markdownService = MarkdownService()
    @State private var documentService = DocumentService()
    @State private var editorSettings = EditorSettings()

    init() {
        let auth = GitHubAuthService()
        let github = GitHubService(authService: auth)
        _authService = State(initialValue: auth)
        _gitHubService = State(initialValue: github)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(authService)
                .environment(gitHubService)
                .environment(markdownService)
                .environment(documentService)
                .environment(editorSettings)
        }
        #if os(macOS)
        .defaultSize(width: 1200, height: 800)
        #endif

        #if os(macOS)
        Settings {
            SettingsView()
                .environment(authService)
                .environment(editorSettings)
                .environment(gitHubService)
        }
        #endif
    }
}
