import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

@MainActor @Observable
class GitHubAuthService {
    private(set) var isAuthenticated = false
    private(set) var currentUser: GitHubUser?
    private(set) var authMethod: AuthMethod?
    private(set) var isPolling = false
    private(set) var storedRepositories: [StoredRepository] = []

    private let keychain = KeychainHelper.shared
    private let userDefaults = UserDefaults.standard
    @ObservationIgnored @AppStorage("github.clientId") var clientId: String = ""

    var hasClientId: Bool {
        !clientId.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private enum Keys {
        static let authToken = "github.authToken"
        static let authMethod = "github.authMethod"
        static let userData = "github.userData"
        static let storedRepos = "github.storedRepos"
    }

    func getToken() throws -> String {
        guard let method = authMethod else {
            throw GitHubAuthError.invalidToken
        }
        return method.token
    }

    // MARK: - Repository Management

    func addRepository(_ githubRepo: GitHubRepository) {
        // Check if already exists
        if storedRepositories.contains(where: { $0.repoId == githubRepo.id }) {
            return
        }
        
        let newRepo = StoredRepository(
            from: githubRepo,
            sortOrder: storedRepositories.count
        )
        storedRepositories.append(newRepo)
        saveRepositories()
    }

    func removeRepository(id: UUID) {
        storedRepositories.removeAll { $0.id == id }
        // Reorder
        for (index, _) in storedRepositories.enumerated() {
            storedRepositories[index].sortOrder = index
        }
        saveRepositories()
    }

    func removeRepositoryByRepoId(_ repoId: Int) {
        storedRepositories.removeAll { $0.repoId == repoId }
        for (index, _) in storedRepositories.enumerated() {
            storedRepositories[index].sortOrder = index
        }
        saveRepositories()
    }

    func updateRepository(_ repository: StoredRepository) {
        if let index = storedRepositories.firstIndex(where: { $0.id == repository.id }) {
            storedRepositories[index] = repository
            saveRepositories()
        }
    }

    func reorderRepositories(from source: IndexSet, to destination: Int) {
        storedRepositories.move(fromOffsets: source, toOffset: destination)
        // Update sort orders
        for (index, _) in storedRepositories.enumerated() {
            storedRepositories[index].sortOrder = index
        }
        saveRepositories()
    }

    func fetchAvailableRepositories() async throws -> [GitHubRepository] {
        let url = URL(string: "https://api.github.com/user/repos?per_page=100&sort=updated&type=all")!
        var request = URLRequest(url: url)
        request.setValue("Bearer \(try getToken())", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        let (data, _) = try await URLSession.shared.data(for: request)
        let repos = try JSONDecoder().decode([GitHubRepository].self, from: data)
        return repos
    }

    private func saveRepositories() {
        if let data = try? JSONEncoder().encode(storedRepositories) {
            userDefaults.set(data, forKey: Keys.storedRepos)
        }
    }

    private func loadRepositories() {
        guard let data = userDefaults.data(forKey: Keys.storedRepos),
              let repos = try? JSONDecoder().decode([StoredRepository].self, from: data) else {
            return
        }
        storedRepositories = repos.sorted { $0.sortOrder < $1.sortOrder }
    }

    // MARK: - Device Flow

    func startDeviceFlow() async throws -> DeviceCodeResponse {
        var request = URLRequest(url: URL(string: "https://github.com/login/device/code")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpBody = "client_id=\(clientId)&scope=repo".data(using: .utf8)

        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(DeviceCodeResponse.self, from: data)
    }

    func pollForToken(deviceCode: String, interval: Int) async throws {
        isPolling = true
        defer { isPolling = false }

        var currentInterval = interval

        while !Task.isCancelled {
            try await Task.sleep(for: .seconds(currentInterval))

            var request = URLRequest(url: URL(string: "https://github.com/login/oauth/access_token")!)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            request.httpBody = [
                "client_id=\(clientId)",
                "device_code=\(deviceCode)",
                "grant_type=urn:ietf:params:oauth:grant-type:device_code",
            ].joined(separator: "&").data(using: .utf8)

            let (data, _) = try await URLSession.shared.data(for: request)
            let response = try JSONDecoder().decode(AccessTokenResponse.self, from: data)

            switch response.error {
            case nil:
                guard let token = response.accessToken else {
                    throw GitHubAuthError.unexpectedResponse
                }
                try await authenticate(token: token, method: .deviceFlow(token: token))
                return

            case "authorization_pending":
                continue

            case "slow_down":
                currentInterval = (response.interval ?? currentInterval) + 5
                continue

            case "expired_token":
                throw GitHubAuthError.deviceCodeExpired

            case "access_denied":
                throw GitHubAuthError.accessDenied

            default:
                throw GitHubAuthError.unknown(response.error ?? "unknown")
            }
        }
    }

    // MARK: - PAT

    func authenticateWithPAT(_ token: String) async throws {
        let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw GitHubAuthError.invalidToken }
        try await authenticate(token: trimmed, method: .personalAccessToken(token: trimmed))
    }

    // MARK: - Session

    func restoreSession() async -> Bool {
        guard let token = try? keychain.readString(key: Keys.authToken) else { return false }

        do {
            let user = try await fetchUser(token: token)
            let storedMethodData = try? keychain.read(key: Keys.authMethod)
            let method: AuthMethod = if let data = storedMethodData,
                                        let decoded = try? JSONDecoder().decode(AuthMethod.self, from: data) {
                decoded
            } else {
                .personalAccessToken(token: token)
            }

            currentUser = user
            authMethod = method
            isAuthenticated = true
            loadRepositories()
            return true
        } catch {
            try? keychain.delete(key: Keys.authToken)
            try? keychain.delete(key: Keys.authMethod)
            return false
        }
    }

    func logout() {
        try? keychain.delete(key: Keys.authToken)
        try? keychain.delete(key: Keys.authMethod)
        try? keychain.delete(key: Keys.userData)
        userDefaults.removeObject(forKey: Keys.storedRepos)
        isAuthenticated = false
        currentUser = nil
        authMethod = nil
        storedRepositories = []
    }

    // MARK: - Private

    private func authenticate(token: String, method: AuthMethod) async throws {
        let user = try await fetchUser(token: token)
        try keychain.save(token, for: Keys.authToken)

        if let methodData = try? JSONEncoder().encode(method) {
            try? keychain.save(methodData, for: Keys.authMethod)
        }

        currentUser = user
        authMethod = method
        isAuthenticated = true
        loadRepositories()
    }

    private func fetchUser(token: String) async throws -> GitHubUser {
        var request = URLRequest(url: URL(string: "https://api.github.com/user")!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw GitHubAuthError.unexpectedResponse }

        if http.statusCode == 401 { throw GitHubAuthError.invalidToken }
        guard http.statusCode == 200 else { throw GitHubAuthError.unexpectedResponse }

        return try JSONDecoder().decode(GitHubUser.self, from: data)
    }
}
