import Foundation

struct Document: Identifiable, Equatable {
    let id: UUID
    var title: String
    var content: String
    var source: DocumentSource
    var isModified: Bool = false
    var lastSavedAt: Date?

    init(id: UUID = UUID(), title: String = "Untitled", content: String = "", source: DocumentSource = .untitled) {
        self.id = id
        self.title = title
        self.content = content
        self.source = source
    }

    enum DocumentSource: Equatable {
        case local(url: URL)
        case gitHub(repo: GitHubRepository, path: String, sha: String)
        case untitled

        static func == (lhs: DocumentSource, rhs: DocumentSource) -> Bool {
            switch (lhs, rhs) {
            case (.untitled, .untitled):
                return true
            case let (.local(lURL), .local(rURL)):
                return lURL == rURL
            case let (.gitHub(lRepo, lPath, lSHA), .gitHub(rRepo, rPath, rSHA)):
                return lRepo.id == rRepo.id && lPath == rPath && lSHA == rSHA
            default:
                return false
            }
        }
    }

    var displayName: String {
        switch source {
        case .local(let url):
            return url.lastPathComponent
        case .gitHub(_, let path, _):
            return (path as NSString).lastPathComponent
        case .untitled:
            return title.isEmpty ? "Untitled" : title
        }
    }

    var isGitHub: Bool {
        if case .gitHub = source { return true }
        return false
    }

    var isLocal: Bool {
        if case .local = source { return true }
        return false
    }
}
