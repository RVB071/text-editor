import Foundation

struct GitHubFile: Identifiable, Hashable, Sendable {
    var id: String { path }
    let name: String
    let path: String
    let type: FileType
    let sha: String
    let size: Int?
    var children: [GitHubFile]?

    enum FileType: String, Codable, Hashable, Sendable {
        case file = "blob"
        case dir = "tree"
    }

    var isMarkdown: Bool {
        let ext = (name as NSString).pathExtension.lowercased()
        return ext == "md" || ext == "markdown" || ext == "mdown" || ext == "mkd"
    }

    var isTextFile: Bool {
        let textExts = ["md", "markdown", "txt", "swift", "js", "ts", "json", "yaml", "yml",
                        "html", "css", "py", "rb", "go", "rs", "toml", "xml", "sh", "bash",
                        "zsh", "env", "gitignore", "dockerfile", "makefile", "csv", "sql",
                        "graphql", "prisma", "tsx", "jsx"]
        let ext = (name as NSString).pathExtension.lowercased()
        let nameLC = name.lowercased()
        return textExts.contains(ext)
            || nameLC == "readme"
            || nameLC == "license"
            || nameLC == "makefile"
            || nameLC == "dockerfile"
            || nameLC == ".gitignore"
            || nameLC == ".env"
    }

    var iconName: String {
        if type == .dir { return "folder.fill" }
        if isMarkdown { return "doc.richtext" }
        if isTextFile { return "doc.text" }
        return "doc"
    }
}
