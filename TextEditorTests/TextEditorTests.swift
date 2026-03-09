import Testing
@testable import TextEditor

// MARK: - MarkdownFormat Tests

@Test func markdownFormatHasCorrectIcons() {
    #expect(MarkdownFormat.bold.iconName == "bold")
    #expect(MarkdownFormat.italic.iconName == "italic")
    #expect(MarkdownFormat.heading.iconName == "number")
    #expect(MarkdownFormat.strikethrough.iconName == "strikethrough")
    #expect(MarkdownFormat.code.iconName == "chevron.left.forwardslash.chevron.right")
    #expect(MarkdownFormat.codeBlock.iconName == "curlybraces")
    #expect(MarkdownFormat.link.iconName == "link")
    #expect(MarkdownFormat.list.iconName == "list.bullet")
    #expect(MarkdownFormat.taskList.iconName == "checklist")
    #expect(MarkdownFormat.quote.iconName == "text.quote")
    #expect(MarkdownFormat.horizontalRule.iconName == "minus")
}

@Test func markdownFormatToolbarFormats() {
    let toolbar = MarkdownFormat.toolbarFormats
    #expect(toolbar.count == 9)
    #expect(toolbar.contains(.heading))
    #expect(toolbar.contains(.bold))
    #expect(toolbar.contains(.italic))
    #expect(toolbar.contains(.strikethrough))
    #expect(!toolbar.contains(.horizontalRule))
    #expect(!toolbar.contains(.codeBlock))
}

@Test func markdownFormatInsertion() {
    var doc = Document()
    MarkdownFormat.bold.insertIntoDocument(&doc)
    #expect(doc.content == "****")
    #expect(doc.isModified)

    var doc2 = Document()
    MarkdownFormat.heading.insertIntoDocument(&doc2)
    #expect(doc2.content == "## ")

    var doc3 = Document()
    MarkdownFormat.strikethrough.insertIntoDocument(&doc3)
    #expect(doc3.content == "~~~~")

    var doc4 = Document()
    MarkdownFormat.taskList.insertIntoDocument(&doc4)
    #expect(doc4.content == "- [ ] ")

    var doc5 = Document()
    MarkdownFormat.horizontalRule.insertIntoDocument(&doc5)
    #expect(doc5.content == "---\n")
}

// MARK: - Document Tests

@Test func documentDefaultsToUntitled() {
    let doc = Document()
    #expect(doc.displayName == "Untitled")
    #expect(doc.isModified == false)
    #expect(!doc.isGitHub)
    #expect(!doc.isLocal)
}

@Test func documentSourceEquality() {
    let source1: Document.DocumentSource = .untitled
    let source2: Document.DocumentSource = .untitled
    #expect(source1 == source2)

    let url1 = URL(fileURLWithPath: "/tmp/test.md")
    let url2 = URL(fileURLWithPath: "/tmp/test.md")
    let local1: Document.DocumentSource = .local(url: url1)
    let local2: Document.DocumentSource = .local(url: url2)
    #expect(local1 == local2)

    // Different sources should not be equal
    #expect(source1 != local1)
}

@Test func documentDisplayName() {
    let doc1 = Document(title: "Test", source: .untitled)
    #expect(doc1.displayName == "Test")

    let doc2 = Document(title: "", source: .untitled)
    #expect(doc2.displayName == "Untitled")
}

// MARK: - DocumentService Tests

@Test func documentServiceCreatesNewDocument() {
    let service = DocumentService()
    service.createNewDocument()

    #expect(service.openDocuments.count == 1)
    #expect(service.activeDocumentId != nil)
}

@Test func documentServiceCloseDocument() {
    let service = DocumentService()
    service.createNewDocument()
    let id = service.activeDocumentId!

    let closed = service.closeDocument(id: id)
    #expect(closed == true)
    #expect(service.openDocuments.isEmpty)
    #expect(service.activeDocumentId == nil)
}

@Test func documentServicePreventsClosingModifiedDocument() {
    let service = DocumentService()
    service.createNewDocument()
    let id = service.activeDocumentId!
    service.updateContent(id: id, content: "changed")

    let closed = service.closeDocument(id: id)
    #expect(closed == false)
    #expect(service.openDocuments.count == 1)
}

@Test func documentServiceForceCloseDocument() {
    let service = DocumentService()
    service.createNewDocument()
    let id = service.activeDocumentId!
    service.updateContent(id: id, content: "changed")

    service.forceCloseDocument(id: id)
    #expect(service.openDocuments.isEmpty)
    #expect(service.activeDocumentId == nil)
}

@Test func documentServiceTabManagement() {
    let service = DocumentService()
    service.createNewDocument()
    let id1 = service.activeDocumentId!

    service.createNewDocument()
    let id2 = service.activeDocumentId!

    #expect(service.openDocuments.count == 2)
    #expect(service.activeDocumentId == id2)

    service.activateDocument(id: id1)
    #expect(service.activeDocumentId == id1)
}

@Test func documentServiceHasUnsavedChanges() {
    let service = DocumentService()
    #expect(!service.hasUnsavedChanges)

    service.createNewDocument()
    #expect(!service.hasUnsavedChanges)

    service.updateContent(id: service.activeDocumentId!, content: "test")
    #expect(service.hasUnsavedChanges)
}

@Test func documentServiceRecentFiles() {
    let service = DocumentService()
    #expect(service.recentFiles.isEmpty)

    service.clearRecentFiles()
    #expect(service.recentFiles.isEmpty)
}

// MARK: - StoredRepository Tests

@Test func storedRepositoryConversion() {
    let repo = GitHubRepository(
        id: 123,
        name: "test-repo",
        fullName: "user/test-repo",
        owner: GitHubRepository.GitHubOwner(login: "user", avatarUrl: "https://example.com/avatar"),
        isPrivate: false,
        defaultBranch: "main",
        description: "A test repo",
        htmlUrl: "https://github.com/user/test-repo"
    )

    let stored = StoredRepository(from: repo)
    #expect(stored.name == "test-repo")
    #expect(stored.fullName == "user/test-repo")
    #expect(stored.owner == "user")
    #expect(stored.defaultBranch == "main")
    #expect(!stored.isPrivate)

    let converted = stored.toGitHubRepository()
    #expect(converted.id == repo.id)
    #expect(converted.name == repo.name)
    #expect(converted.fullName == repo.fullName)
    #expect(converted.owner.login == repo.owner.login)
    #expect(converted.defaultBranch == repo.defaultBranch)
}

// MARK: - EditorSettings Tests

@Test func editorSettingsDefaults() {
    let settings = EditorSettings()
    #expect(settings.fontSize == 15)
    #expect(settings.fontFamily == "SF Mono")
    #expect(settings.wordWrap == true)
    #expect(settings.showPreview == true)
    #expect(settings.tabSize == 4)
    #expect(settings.autoSaveEnabled == true)
}

@Test func editorSettingsAppearanceMode() {
    let settings = EditorSettings()
    #expect(settings.appearanceMode == .system)
    #expect(settings.colorScheme == nil)

    settings.appearanceMode = .dark
    #expect(settings.appearanceModeRaw == "dark")
    #expect(settings.colorScheme == .dark)

    settings.appearanceMode = .light
    #expect(settings.colorScheme == .light)
}

// MARK: - Color Hex Tests

@Test func colorHexParsing() {
    let blue = Color(hex: "#007AFF")
    #expect(blue != nil)

    let red = Color(hex: "FF0000")
    #expect(red != nil)

    let invalid = Color(hex: "not-a-color")
    #expect(invalid == nil)

    let empty = Color(hex: "")
    #expect(empty == nil)
}

// MARK: - GitHubFile Tests

@Test func gitHubFileTypeDetection() {
    let mdFile = GitHubFile(name: "README.md", path: "README.md", type: .file, sha: "abc", size: 100, children: nil)
    #expect(mdFile.isTextFile)

    let swiftFile = GitHubFile(name: "App.swift", path: "App.swift", type: .file, sha: "def", size: 200, children: nil)
    #expect(swiftFile.isTextFile)

    let pngFile = GitHubFile(name: "icon.png", path: "icon.png", type: .file, sha: "ghi", size: 300, children: nil)
    #expect(!pngFile.isTextFile)

    let dir = GitHubFile(name: "src", path: "src", type: .dir, sha: "jkl", size: nil, children: [])
    #expect(dir.type == .dir)
}
