import SwiftUI

@main
struct TextEditorApp: App {
    @State private var authService: GitHubAuthService
    @State private var gitHubService: GitHubService
    @State private var markdownService = MarkdownService()
    @State private var documentService = DocumentService()
    @State private var editorSettings = EditorSettings()
    @State private var networkMonitor = NetworkMonitor()
    @State private var showKeyboardShortcuts = false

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
                .environment(networkMonitor)
                .task {
                    networkMonitor.start()
                }
                .sheet(isPresented: $showKeyboardShortcuts) {
                    KeyboardShortcutsView()
                }
        }
        #if os(macOS)
        .defaultSize(width: 1200, height: 800)
        .commands {
            editorCommands
        }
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

    #if os(macOS)
    @CommandsBuilder
    private var editorCommands: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New File") {
                documentService.createNewDocument()
            }
            .keyboardShortcut("n", modifiers: .command)

            Button("Open…") {
                NSApp.sendAction(#selector(NSResponder.becomeFirstResponder), to: nil, from: nil)
            }
            .keyboardShortcut("o", modifiers: .command)

            Divider()

            Button("Close Tab") {
                if let id = documentService.activeDocumentId {
                    documentService.forceCloseDocument(id: id)
                }
            }
            .keyboardShortcut("w", modifiers: .command)
            .disabled(documentService.activeDocumentId == nil)
        }

        CommandGroup(replacing: .saveItem) {
            Button("Save") {
                saveActiveDocument()
            }
            .keyboardShortcut("s", modifiers: .command)
            .disabled(documentService.activeDocument?.isModified != true)
        }

        CommandMenu("Format") {
            Button("Bold") {
                applyFormat(.bold)
            }
            .keyboardShortcut("b", modifiers: .command)
            .disabled(documentService.activeDocumentId == nil)

            Button("Italic") {
                applyFormat(.italic)
            }
            .keyboardShortcut("i", modifiers: .command)
            .disabled(documentService.activeDocumentId == nil)

            Button("Code") {
                applyFormat(.code)
            }
            .keyboardShortcut("k", modifiers: [.command, .shift])
            .disabled(documentService.activeDocumentId == nil)

            Divider()

            Button("Heading") {
                applyFormat(.heading)
            }
            .keyboardShortcut("h", modifiers: [.command, .shift])
            .disabled(documentService.activeDocumentId == nil)

            Button("Link") {
                applyFormat(.link)
            }
            .keyboardShortcut("k", modifiers: .command)
            .disabled(documentService.activeDocumentId == nil)

            Button("List") {
                applyFormat(.list)
            }
            .keyboardShortcut("l", modifiers: [.command, .shift])
            .disabled(documentService.activeDocumentId == nil)

            Button("Quote") {
                applyFormat(.quote)
            }
            .keyboardShortcut(".", modifiers: [.command, .shift])
            .disabled(documentService.activeDocumentId == nil)
        }

        CommandGroup(after: .toolbar) {
            Button("Toggle Preview") {
                editorSettings.showPreview.toggle()
            }
            .keyboardShortcut("p", modifiers: [.command, .shift])

            Button("Find") {
                NotificationCenter.default.post(name: .toggleFind, object: nil)
            }
            .keyboardShortcut("f", modifiers: .command)

            Button("Quick Open") {
                NotificationCenter.default.post(name: .showQuickOpen, object: nil)
            }
            .keyboardShortcut("p", modifiers: .command)

            Divider()

            Button("Keyboard Shortcuts") {
                showKeyboardShortcuts = true
            }
            .keyboardShortcut("/", modifiers: [.command, .shift])
        }
    }

    private func applyFormat(_ format: MarkdownFormat) {
        guard let id = documentService.activeDocumentId,
              let idx = documentService.openDocuments.firstIndex(where: { $0.id == id }) else { return }
        var doc = documentService.openDocuments[idx]
        format.insertIntoDocument(&doc)
        documentService.activeDocument = doc
    }

    private func saveActiveDocument() {
        guard let id = documentService.activeDocumentId,
              let doc = documentService.activeDocument else { return }
        if doc.isLocal {
            try? documentService.saveLocalDocument(id: id)
        } else if doc.isGitHub {
            // Post notification so SplitEditorView can show the commit sheet
            NotificationCenter.default.post(name: .showCommitSheet, object: nil)
        }
    }
    #endif
}
