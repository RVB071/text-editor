import Foundation

@MainActor @Observable
class GitHubService {
    private let authService: GitHubAuthService

    private(set) var rateLimitRemaining: Int?
    private(set) var rateLimitResetDate: Date?

    init(authService: GitHubAuthService) {
        self.authService = authService
    }

    // MARK: - Repositories

    func listRepositories() async throws -> [GitHubRepository] {
        let url = URL(string: "https://api.github.com/user/repos?per_page=100&sort=updated&type=all")!
        let request = try authorizedRequest(url: url)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw GitHubAPIError.networkError("Invalid response")
        }

        updateRateLimit(from: http)
        try handleResponse(http, data: data)

        do {
            return try JSONDecoder.github.decode([GitHubRepository].self, from: data)
        } catch {
            throw GitHubAPIError.decodingError(error.localizedDescription)
        }
    }

    // MARK: - Branches

    func listBranches(repo: GitHubRepository) async throws -> [GitHubBranch] {
        let urlString = "https://api.github.com/repos/\(repo.owner.login)/\(repo.name)/branches?per_page=100"
        guard let url = URL(string: urlString) else {
            throw GitHubAPIError.networkError("Invalid URL")
        }

        let request = try authorizedRequest(url: url)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw GitHubAPIError.networkError("Invalid response")
        }

        updateRateLimit(from: http)
        try handleResponse(http, data: data)

        do {
            return try JSONDecoder.github.decode([GitHubBranch].self, from: data)
        } catch {
            throw GitHubAPIError.decodingError(error.localizedDescription)
        }
    }

    // MARK: - File Tree

    func getFileTree(repo: GitHubRepository, branch: String? = nil) async throws -> [GitHubFile] {
        let ref = branch ?? repo.defaultBranch
        let urlString = "https://api.github.com/repos/\(repo.owner.login)/\(repo.name)/git/trees/\(ref)?recursive=1"
        guard let url = URL(string: urlString) else {
            throw GitHubAPIError.networkError("Invalid URL")
        }

        let request = try authorizedRequest(url: url)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw GitHubAPIError.networkError("Invalid response")
        }

        updateRateLimit(from: http)
        try handleResponse(http, data: data)

        let treeResponse: GitTreeResponse
        do {
            treeResponse = try JSONDecoder.github.decode(GitTreeResponse.self, from: data)
        } catch {
            throw GitHubAPIError.decodingError(error.localizedDescription)
        }

        return buildFileTree(from: treeResponse.tree)
    }

    // MARK: - File Content

    func getFileContent(repo: GitHubRepository, path: String, ref: String? = nil) async throws -> (content: String, sha: String) {
        let encodedPath = path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path
        let branch = ref ?? repo.defaultBranch
        let urlString = "https://api.github.com/repos/\(repo.owner.login)/\(repo.name)/contents/\(encodedPath)?ref=\(branch)"
        guard let url = URL(string: urlString) else {
            throw GitHubAPIError.networkError("Invalid URL")
        }

        let request = try authorizedRequest(url: url)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw GitHubAPIError.networkError("Invalid response")
        }

        updateRateLimit(from: http)
        try handleResponse(http, data: data)

        let fileResponse: GitHubContentResponse
        do {
            fileResponse = try JSONDecoder.github.decode(GitHubContentResponse.self, from: data)
        } catch {
            throw GitHubAPIError.decodingError(error.localizedDescription)
        }

        guard let base64Content = fileResponse.content else {
            throw GitHubAPIError.decodingError("No content in response")
        }

        // GitHub Base64 content has embedded newlines — strip them before decoding
        let cleaned = base64Content.replacingOccurrences(of: "\n", with: "")
        guard let decoded = Data(base64Encoded: cleaned),
              let content = String(data: decoded, encoding: .utf8) else {
            throw GitHubAPIError.decodingError("Failed to decode Base64 content")
        }

        return (content, fileResponse.sha)
    }

    // MARK: - Create File

    func createFile(repo: GitHubRepository, path: String, content: String, message: String, branch: String) async throws -> String {
        let encodedPath = path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path
        let urlString = "https://api.github.com/repos/\(repo.owner.login)/\(repo.name)/contents/\(encodedPath)"
        guard let url = URL(string: urlString) else {
            throw GitHubAPIError.networkError("Invalid URL")
        }

        var request = try authorizedRequest(url: url, method: "PUT")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let base64Content = Data(content.utf8).base64EncodedString()
        let body: [String: String] = [
            "message": message,
            "content": base64Content,
            "branch": branch,
        ]

        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw GitHubAPIError.networkError("Invalid response")
        }

        updateRateLimit(from: http)
        try handleResponse(http, data: data)

        let saveResponse = try JSONDecoder.github.decode(GitHubSaveResponse.self, from: data)
        return saveResponse.content.sha
    }

    // MARK: - Delete File

    func deleteFile(repo: GitHubRepository, path: String, sha: String, message: String, branch: String) async throws {
        let encodedPath = path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path
        let urlString = "https://api.github.com/repos/\(repo.owner.login)/\(repo.name)/contents/\(encodedPath)"
        guard let url = URL(string: urlString) else {
            throw GitHubAPIError.networkError("Invalid URL")
        }

        var request = try authorizedRequest(url: url, method: "DELETE")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: String] = [
            "message": message,
            "sha": sha,
            "branch": branch,
        ]

        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw GitHubAPIError.networkError("Invalid response")
        }

        updateRateLimit(from: http)
        try handleResponse(http, data: data)
    }

    // MARK: - Commit History

    func getCommitHistory(repo: GitHubRepository, path: String? = nil, branch: String? = nil) async throws -> [GitHubCommit] {
        var urlString = "https://api.github.com/repos/\(repo.owner.login)/\(repo.name)/commits?per_page=30"
        if let path {
            urlString += "&path=\(path.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? path)"
        }
        if let branch {
            urlString += "&sha=\(branch)"
        }
        guard let url = URL(string: urlString) else {
            throw GitHubAPIError.networkError("Invalid URL")
        }

        let request = try authorizedRequest(url: url)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw GitHubAPIError.networkError("Invalid response")
        }

        updateRateLimit(from: http)
        try handleResponse(http, data: data)

        do {
            return try JSONDecoder.github.decode([GitHubCommit].self, from: data)
        } catch {
            throw GitHubAPIError.decodingError(error.localizedDescription)
        }
    }

    // MARK: - Save File (Commit & Push)

    func saveFile(repo: GitHubRepository, path: String, content: String, sha: String, message: String) async throws -> String {
        let encodedPath = path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path
        let urlString = "https://api.github.com/repos/\(repo.owner.login)/\(repo.name)/contents/\(encodedPath)"
        guard let url = URL(string: urlString) else {
            throw GitHubAPIError.networkError("Invalid URL")
        }

        var request = try authorizedRequest(url: url, method: "PUT")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let base64Content = Data(content.utf8).base64EncodedString()
        let body: [String: String] = [
            "message": message,
            "content": base64Content,
            "sha": sha,
            "branch": repo.defaultBranch,
        ]

        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw GitHubAPIError.networkError("Invalid response")
        }

        updateRateLimit(from: http)

        if http.statusCode == 409 {
            // Try to get the current SHA for conflict resolution
            let currentSHA: String?
            if let fileInfo = try? await getFileContent(repo: repo, path: path) {
                currentSHA = fileInfo.sha
            } else {
                currentSHA = nil
            }
            throw GitHubAPIError.conflict(currentSHA: currentSHA)
        }

        try handleResponse(http, data: data)

        let saveResponse: GitHubSaveResponse
        do {
            saveResponse = try JSONDecoder.github.decode(GitHubSaveResponse.self, from: data)
        } catch {
            throw GitHubAPIError.decodingError(error.localizedDescription)
        }

        return saveResponse.content.sha
    }

    // MARK: - Private Helpers

    private func authorizedRequest(url: URL, method: String = "GET") throws -> URLRequest {
        guard authService.isAuthenticated else {
            throw GitHubAPIError.unauthorized
        }

        let token = try authService.getToken()
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        return request
    }

    private func updateRateLimit(from response: HTTPURLResponse) {
        if let remaining = response.value(forHTTPHeaderField: "X-RateLimit-Remaining"),
           let remainingInt = Int(remaining) {
            rateLimitRemaining = remainingInt
        }

        if let reset = response.value(forHTTPHeaderField: "X-RateLimit-Reset"),
           let resetTimestamp = TimeInterval(reset) {
            rateLimitResetDate = Date(timeIntervalSince1970: resetTimestamp)
        }
    }

    private func handleResponse(_ response: HTTPURLResponse, data: Data) throws {
        switch response.statusCode {
        case 200...299:
            return
        case 401:
            throw GitHubAPIError.unauthorized
        case 403:
            if let remaining = rateLimitRemaining, remaining == 0 {
                throw GitHubAPIError.rateLimited(resetDate: rateLimitResetDate)
            }
            throw GitHubAPIError.unauthorized
        case 404:
            throw GitHubAPIError.notFound
        case 409:
            throw GitHubAPIError.conflict(currentSHA: nil)
        case 500...599:
            throw GitHubAPIError.serverError(response.statusCode)
        default:
            throw GitHubAPIError.networkError("HTTP \(response.statusCode)")
        }
    }

    // MARK: - Tree Building

    private func buildFileTree(from entries: [GitTreeEntry]) -> [GitHubFile] {
        var root: [String: GitHubFileNode] = [:]

        for entry in entries {
            let components = entry.path.components(separatedBy: "/")
            insertNode(components: components, entry: entry, into: &root)
        }

        return convertToFiles(root).sorted(by: fileSortOrder)
    }

    private func insertNode(components: [String], entry: GitTreeEntry, into tree: inout [String: GitHubFileNode]) {
        guard let first = components.first else { return }

        if components.count == 1 {
            if tree[first] == nil {
                tree[first] = GitHubFileNode(
                    name: first,
                    path: entry.path,
                    type: entry.type == "tree" ? .dir : .file,
                    sha: entry.sha,
                    size: entry.size
                )
            } else {
                tree[first]?.sha = entry.sha
                tree[first]?.type = entry.type == "tree" ? .dir : .file
                tree[first]?.size = entry.size
            }
        } else {
            if tree[first] == nil {
                let dirPath = components.prefix(1).joined(separator: "/")
                tree[first] = GitHubFileNode(
                    name: first,
                    path: dirPath,
                    type: .dir,
                    sha: "",
                    size: nil
                )
            }
            let remaining = Array(components.dropFirst())
            insertNode(components: remaining, entry: entry, into: &tree[first]!.children)
        }
    }

    private func convertToFiles(_ tree: [String: GitHubFileNode]) -> [GitHubFile] {
        tree.values.map { node in
            GitHubFile(
                name: node.name,
                path: node.path,
                type: node.type,
                sha: node.sha,
                size: node.size,
                children: node.children.isEmpty ? nil : convertToFiles(node.children).sorted(by: fileSortOrder)
            )
        }
    }

    private func fileSortOrder(_ a: GitHubFile, _ b: GitHubFile) -> Bool {
        if a.type != b.type {
            return a.type == .dir
        }
        return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
    }
}

// MARK: - Internal Models

private struct GitHubFileNode {
    let name: String
    let path: String
    var type: GitHubFile.FileType
    var sha: String
    var size: Int?
    var children: [String: GitHubFileNode] = [:]
}

private struct GitTreeResponse: Codable {
    let sha: String
    let tree: [GitTreeEntry]
    let truncated: Bool
}

private struct GitTreeEntry: Codable {
    let path: String
    let mode: String
    let type: String
    let sha: String
    let size: Int?
}

struct GitHubContentResponse: Codable {
    let sha: String
    let content: String?
    let encoding: String?
    let name: String
    let path: String
}

struct GitHubSaveResponse: Codable {
    let content: GitHubSaveContent

    struct GitHubSaveContent: Codable {
        let sha: String
    }
}

// MARK: - JSONDecoder Extension

extension JSONDecoder {
    static let github: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }()
}
