import Foundation
import SwiftUI

@MainActor @Observable
class DocumentService {
    private(set) var openDocuments: [Document] = []
    var activeDocumentId: UUID?

    // Loading & feedback state
    private(set) var isLoadingFile = false
    private(set) var loadingFileName: String?
    var errorMessage: String?
    var successMessage: String?

    var activeDocument: Document? {
        get { openDocuments.first { $0.id == activeDocumentId } }
        set {
            guard let newValue, let idx = openDocuments.firstIndex(where: { $0.id == newValue.id }) else { return }
            openDocuments[idx] = newValue
        }
    }

    var hasUnsavedChanges: Bool {
        openDocuments.contains { $0.isModified }
    }

    // MARK: - Open

    func openLocalFile(url: URL) throws {
        if let existing = openDocuments.first(where: {
            if case .local(let u) = $0.source { return u == url }
            return false
        }) {
            activeDocumentId = existing.id
            return
        }

        let content = try String(contentsOf: url, encoding: .utf8)
        let doc = Document(
            title: url.lastPathComponent,
            content: content,
            source: .local(url: url)
        )
        openDocuments.append(doc)
        activeDocumentId = doc.id
    }

    func openGitHubFile(repo: GitHubRepository, file: GitHubFile, gitHubService: GitHubService) async throws {
        // Already open? Just activate
        if let existing = openDocuments.first(where: {
            if case .gitHub(let r, let p, _) = $0.source {
                return r.id == repo.id && p == file.path
            }
            return false
        }) {
            activeDocumentId = existing.id
            return
        }

        isLoadingFile = true
        loadingFileName = file.name
        defer {
            isLoadingFile = false
            loadingFileName = nil
        }

        let (content, sha) = try await gitHubService.getFileContent(repo: repo, path: file.path)
        let doc = Document(
            title: file.name,
            content: content,
            source: .gitHub(repo: repo, path: file.path, sha: sha)
        )
        openDocuments.append(doc)
        activeDocumentId = doc.id
    }

    func createNewDocument() {
        let doc = Document()
        openDocuments.append(doc)
        activeDocumentId = doc.id
    }

    // MARK: - Tab Management

    func activateDocument(id: UUID) {
        guard openDocuments.contains(where: { $0.id == id }) else { return }
        activeDocumentId = id
    }

    @discardableResult
    func closeDocument(id: UUID) -> Bool {
        guard let idx = openDocuments.firstIndex(where: { $0.id == id }) else { return true }

        let doc = openDocuments[idx]
        if doc.isModified { return false }

        openDocuments.remove(at: idx)

        if activeDocumentId == id {
            if openDocuments.isEmpty {
                activeDocumentId = nil
            } else {
                let newIdx = min(idx, openDocuments.count - 1)
                activeDocumentId = openDocuments[newIdx].id
            }
        }
        return true
    }

    func forceCloseDocument(id: UUID) {
        guard let idx = openDocuments.firstIndex(where: { $0.id == id }) else { return }
        openDocuments.remove(at: idx)
        if activeDocumentId == id {
            activeDocumentId = openDocuments.isEmpty ? nil : openDocuments[min(idx, openDocuments.count - 1)].id
        }
    }

    // MARK: - Content

    func updateContent(id: UUID, content: String) {
        guard let idx = openDocuments.firstIndex(where: { $0.id == id }) else { return }
        openDocuments[idx].content = content
        openDocuments[idx].isModified = true
    }

    // MARK: - Save

    func saveLocalDocument(id: UUID) throws {
        guard let idx = openDocuments.firstIndex(where: { $0.id == id }),
              case .local(let url) = openDocuments[idx].source else { return }

        try openDocuments[idx].content.write(to: url, atomically: true, encoding: .utf8)
        openDocuments[idx].isModified = false
        openDocuments[idx].lastSavedAt = Date()
    }

    func saveGitHubDocument(id: UUID, gitHubService: GitHubService, message: String) async throws {
        guard let idx = openDocuments.firstIndex(where: { $0.id == id }),
              case .gitHub(let repo, let path, let sha) = openDocuments[idx].source else { return }

        let newSHA = try await gitHubService.saveFile(
            repo: repo,
            path: path,
            content: openDocuments[idx].content,
            sha: sha,
            message: message
        )

        openDocuments[idx].source = .gitHub(repo: repo, path: path, sha: newSHA)
        openDocuments[idx].isModified = false
        openDocuments[idx].lastSavedAt = Date()
    }

    // MARK: - Feedback Helpers

    func showSuccess(_ message: String) {
        successMessage = message
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(3))
            if successMessage == message {
                successMessage = nil
            }
        }
    }

    // MARK: - Binding Helper

    func binding(for id: UUID) -> Binding<Document> {
        Binding(
            get: { [weak self] in
                self?.openDocuments.first { $0.id == id } ?? Document()
            },
            set: { [weak self] newValue in
                guard let self, let idx = self.openDocuments.firstIndex(where: { $0.id == id }) else { return }
                self.openDocuments[idx] = newValue
            }
        )
    }
}
