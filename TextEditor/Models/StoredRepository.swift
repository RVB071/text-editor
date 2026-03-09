import Foundation
import SwiftUI
#if canImport(AppKit)
import AppKit
#endif

struct StoredRepository: Identifiable, Codable, Hashable {
    let id: UUID
    let repoId: Int  // GitHub repo ID
    let name: String
    let fullName: String
    let owner: String
    let ownerAvatarUrl: String
    let isPrivate: Bool
    let defaultBranch: String
    let repoDescription: String?
    let htmlUrl: String?
    
    // Custom metadata
    var displayName: String
    var iconName: String
    var iconColor: String  // Hex color like "#FF5733"
    var sortOrder: Int
    
    init(
        id: UUID = UUID(),
        repoId: Int,
        name: String,
        fullName: String,
        owner: String,
        ownerAvatarUrl: String,
        isPrivate: Bool,
        defaultBranch: String,
        repoDescription: String?,
        htmlUrl: String?,
        displayName: String? = nil,
        iconName: String = "folder.fill",
        iconColor: String = "#007AFF",
        sortOrder: Int = 0
    ) {
        self.id = id
        self.repoId = repoId
        self.name = name
        self.fullName = fullName
        self.owner = owner
        self.ownerAvatarUrl = ownerAvatarUrl
        self.isPrivate = isPrivate
        self.defaultBranch = defaultBranch
        self.repoDescription = repoDescription
        self.htmlUrl = htmlUrl
        self.displayName = displayName ?? name
        self.iconName = iconName
        self.iconColor = iconColor
        self.sortOrder = sortOrder
    }
    
    init(from githubRepo: GitHubRepository, sortOrder: Int = 0) {
        self.id = UUID()
        self.repoId = githubRepo.id
        self.name = githubRepo.name
        self.fullName = githubRepo.fullName
        self.owner = githubRepo.owner.login
        self.ownerAvatarUrl = githubRepo.owner.avatarUrl
        self.isPrivate = githubRepo.isPrivate
        self.defaultBranch = githubRepo.defaultBranch
        self.repoDescription = githubRepo.description
        self.htmlUrl = githubRepo.htmlUrl
        self.displayName = githubRepo.name
        self.iconName = "folder.fill"
        self.iconColor = "#007AFF"
        self.sortOrder = sortOrder
    }
    
    var color: Color {
        Color(hex: iconColor) ?? .blue
    }

    func toGitHubRepository() -> GitHubRepository {
        GitHubRepository(
            id: repoId,
            name: name,
            fullName: fullName,
            owner: GitHubRepository.GitHubOwner(login: owner, avatarUrl: ownerAvatarUrl),
            isPrivate: isPrivate,
            defaultBranch: defaultBranch,
            description: repoDescription,
            htmlUrl: htmlUrl
        )
    }
}

extension Color {
    init?(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")
        
        var rgb: UInt64 = 0
        guard Scanner(string: hexSanitized).scanHexInt64(&rgb) else { return nil }
        
        let r = Double((rgb & 0xFF0000) >> 16) / 255.0
        let g = Double((rgb & 0x00FF00) >> 8) / 255.0
        let b = Double(rgb & 0x0000FF) / 255.0
        
        self.init(red: r, green: g, blue: b)
    }
    
    #if canImport(AppKit)
    func toHex() -> String {
        guard let components = NSColor(self).cgColor.components, components.count >= 3 else {
            return "#007AFF"
        }
        let r = Int(components[0] * 255)
        let g = Int(components[1] * 255)
        let b = Int(components[2] * 255)
        return String(format: "#%02X%02X%02X", r, g, b)
    }
    #else
    func toHex() -> String {
        guard let components = UIColor(self).cgColor.components, components.count >= 3 else {
            return "#007AFF"
        }
        let r = Int(components[0] * 255)
        let g = Int(components[1] * 255)
        let b = Int(components[2] * 255)
        return String(format: "#%02X%02X%02X", r, g, b)
    }
    #endif
}

#if canImport(AppKit)
extension Color {
    init(nsColor: NSColor) {
        self.init(nsColor)
    }
}
#endif
