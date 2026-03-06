import Foundation

enum MarkdownFormat: String, CaseIterable, Identifiable {
    case heading
    case bold
    case italic
    case code
    case link
    case list
    case quote

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .heading: "number"
        case .bold: "bold"
        case .italic: "italic"
        case .code: "chevron.left.forwardslash.chevron.right"
        case .link: "link"
        case .list: "list.bullet"
        case .quote: "text.quote"
        }
    }

    static var toolbarFormats: [MarkdownFormat] {
        [.heading, .bold, .italic, .code, .link, .list, .quote]
    }

    func insertIntoDocument(_ document: inout Document) {
        let insertion: String
        switch self {
        case .heading:
            insertion = "\n## "
        case .bold:
            insertion = "****"
        case .italic:
            insertion = "__"
        case .code:
            insertion = "``"
        case .link:
            insertion = "[text](url)"
        case .list:
            insertion = "\n- "
        case .quote:
            insertion = "\n> "
        }

        document.content.append(insertion)
        document.isModified = true
    }
}
