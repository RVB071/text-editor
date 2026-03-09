import Foundation

enum MarkdownFormat: String, CaseIterable, Identifiable {
    case heading
    case bold
    case italic
    case strikethrough
    case code
    case codeBlock
    case link
    case list
    case taskList
    case quote
    case horizontalRule

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .heading: "number"
        case .bold: "bold"
        case .italic: "italic"
        case .strikethrough: "strikethrough"
        case .code: "chevron.left.forwardslash.chevron.right"
        case .codeBlock: "curlybraces"
        case .link: "link"
        case .list: "list.bullet"
        case .taskList: "checklist"
        case .quote: "text.quote"
        case .horizontalRule: "minus"
        }
    }

    static var toolbarFormats: [MarkdownFormat] {
        [.heading, .bold, .italic, .strikethrough, .code, .link, .list, .taskList, .quote]
    }

    func insertIntoDocument(_ document: inout Document) {
        let needsNewline = !document.content.isEmpty && !document.content.hasSuffix("\n")
        let insertion: String
        switch self {
        case .heading:
            insertion = (needsNewline ? "\n" : "") + "## "
        case .bold:
            insertion = "****"
        case .italic:
            insertion = "__"
        case .strikethrough:
            insertion = "~~~~"
        case .code:
            insertion = "``"
        case .codeBlock:
            insertion = (needsNewline ? "\n" : "") + "```\n\n```"
        case .link:
            insertion = "[text](url)"
        case .list:
            insertion = (needsNewline ? "\n" : "") + "- "
        case .taskList:
            insertion = (needsNewline ? "\n" : "") + "- [ ] "
        case .quote:
            insertion = (needsNewline ? "\n" : "") + "> "
        case .horizontalRule:
            insertion = (needsNewline ? "\n" : "") + "---\n"
        }

        document.content.append(insertion)
        document.isModified = true
    }
}
