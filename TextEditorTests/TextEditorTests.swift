import Testing
@testable import TextEditor

@Test func markdownFormatHasCorrectIcons() {
    #expect(MarkdownFormat.bold.iconName == "bold")
    #expect(MarkdownFormat.italic.iconName == "italic")
    #expect(MarkdownFormat.heading.iconName == "number")
}

@Test func documentDefaultsToUntitled() {
    let doc = Document()
    #expect(doc.displayName == "Untitled")
    #expect(doc.isModified == false)
    #expect(!doc.isGitHub)
    #expect(!doc.isLocal)
}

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
