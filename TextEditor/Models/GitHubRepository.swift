import Foundation

struct GitHubRepository: Identifiable, Codable, Hashable, Sendable {
    let id: Int
    let name: String
    let fullName: String
    let owner: GitHubOwner
    let isPrivate: Bool
    let defaultBranch: String
    let description: String?
    let htmlUrl: String?

    struct GitHubOwner: Codable, Hashable, Sendable {
        let login: String
        let avatarUrl: String

        enum CodingKeys: String, CodingKey {
            case login
            case avatarUrl = "avatar_url"
        }
    }

    enum CodingKeys: String, CodingKey {
        case id, name, owner, description
        case fullName = "full_name"
        case isPrivate = "private"
        case defaultBranch = "default_branch"
        case htmlUrl = "html_url"
    }
}
