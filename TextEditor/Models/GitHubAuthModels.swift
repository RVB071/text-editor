import Foundation

// MARK: - Device Flow

struct DeviceCodeResponse: Codable, Sendable {
    let deviceCode: String
    let userCode: String
    let verificationUri: String
    let expiresIn: Int
    let interval: Int

    enum CodingKeys: String, CodingKey {
        case deviceCode = "device_code"
        case userCode = "user_code"
        case verificationUri = "verification_uri"
        case expiresIn = "expires_in"
        case interval
    }
}

struct AccessTokenResponse: Codable, Sendable {
    let accessToken: String?
    let tokenType: String?
    let scope: String?
    let error: String?
    let errorDescription: String?
    let interval: Int?

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case tokenType = "token_type"
        case scope, error, interval
        case errorDescription = "error_description"
    }
}

// MARK: - User

struct GitHubUser: Codable, Identifiable, Sendable {
    let id: Int
    let login: String
    let avatarUrl: String
    let name: String?
    let email: String?
    let bio: String?
    let publicRepos: Int?

    enum CodingKeys: String, CodingKey {
        case id, login, name, email, bio
        case avatarUrl = "avatar_url"
        case publicRepos = "public_repos"
    }
}


// MARK: - Branch

struct GitHubBranch: Codable, Identifiable, Sendable {
    let name: String
    var id: String { name }
    let isProtected: Bool

    enum CodingKeys: String, CodingKey {
        case name
        case isProtected = "protected"
    }
}

// MARK: - Commit

struct GitHubCommit: Codable, Identifiable, Sendable {
    let sha: String
    let commit: CommitDetail
    let author: CommitAuthor?

    var id: String { sha }

    struct CommitDetail: Codable, Sendable {
        let message: String
        let author: CommitAuthorInfo

        struct CommitAuthorInfo: Codable, Sendable {
            let name: String
            let date: String
        }
    }

    struct CommitAuthor: Codable, Sendable {
        let login: String
        let avatarUrl: String

        enum CodingKeys: String, CodingKey {
            case login
            case avatarUrl = "avatar_url"
        }
    }
}
// MARK: - Auth Method

enum AuthMethod: Codable, Sendable {
    case deviceFlow(token: String)
    case personalAccessToken(token: String)

    var token: String {
        switch self {
        case .deviceFlow(let t), .personalAccessToken(let t):
            return t
        }
    }
}

// MARK: - Errors

enum GitHubAuthError: LocalizedError, Sendable {
    case deviceCodeExpired
    case accessDenied
    case invalidToken
    case unexpectedResponse
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .deviceCodeExpired: "The authorization code has expired. Please try again."
        case .accessDenied: "Access was denied. Please try again."
        case .invalidToken: "The token is invalid. Please check and try again."
        case .unexpectedResponse: "Received an unexpected response from GitHub."
        case .unknown(let msg): "GitHub error: \(msg)"
        }
    }
}

enum GitHubAPIError: LocalizedError, Sendable {
    case unauthorized
    case notFound
    case conflict(currentSHA: String?)
    case rateLimited(resetDate: Date?)
    case serverError(Int)
    case networkError(String)
    case decodingError(String)

    var errorDescription: String? {
        switch self {
        case .unauthorized: "Authentication required. Please sign in to GitHub."
        case .notFound: "The requested resource was not found."
        case .conflict: "The file has been modified on GitHub. Please pull the latest version."
        case .rateLimited(let date):
            if let date {
                "GitHub API rate limit reached. Resets at \(date.formatted(date: .omitted, time: .shortened))."
            } else {
                "GitHub API rate limit reached. Please wait."
            }
        case .serverError(let code): "GitHub server error (\(code)). Please try again."
        case .networkError(let msg): "Network error: \(msg)"
        case .decodingError(let msg): "Failed to parse GitHub response: \(msg)"
        }
    }
}
