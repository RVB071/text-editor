import SwiftUI
import Markdown

// MARK: - Editor Highlight Visitor

/// Walks the markdown AST and produces an AttributedString that preserves ALL source characters
/// (including syntax markers) with colored syntax highlighting for the editor.
struct EditorHighlightVisitor: MarkupVisitor {
    typealias Result = AttributedString

    private let source: String

    init(source: String) {
        self.source = source
    }

    // MARK: - Default

    mutating func defaultVisit(_ markup: Markup) -> AttributedString {
        var result = AttributedString()
        for child in markup.children {
            result.append(visit(child))
        }
        return result
    }

    // MARK: - Document

    mutating func visitDocument(_ document: Markdown.Document) -> AttributedString {
        defaultVisit(document)
    }

    // MARK: - Block Elements

    mutating func visitHeading(_ heading: Heading) -> AttributedString {
        guard let range = heading.range else { return defaultVisit(heading) }
        let text = sourceText(for: range)
        var attr = AttributedString(text)
        attr.foregroundColor = .blue
        attr.font = .system(.body, design: .monospaced, weight: .bold)
        return attr
    }

    mutating func visitParagraph(_ paragraph: Paragraph) -> AttributedString {
        var result = AttributedString()
        for child in paragraph.children {
            result.append(visit(child))
        }
        return result
    }

    mutating func visitBlockQuote(_ blockQuote: BlockQuote) -> AttributedString {
        guard let range = blockQuote.range else { return defaultVisit(blockQuote) }
        let text = sourceText(for: range)
        var attr = AttributedString(text)
        attr.foregroundColor = .secondary
        attr.font = .system(.body, design: .monospaced).italic()
        return attr
    }

    mutating func visitCodeBlock(_ codeBlock: CodeBlock) -> AttributedString {
        guard let range = codeBlock.range else { return defaultVisit(codeBlock) }
        let text = sourceText(for: range)
        var attr = AttributedString(text)
        attr.foregroundColor = .orange
        attr.font = .system(.body, design: .monospaced)
        #if os(macOS)
        attr.backgroundColor = Color(nsColor: .controlBackgroundColor)
        #else
        attr.backgroundColor = Color(uiColor: .secondarySystemBackground)
        #endif
        return attr
    }

    mutating func visitThematicBreak(_ thematicBreak: ThematicBreak) -> AttributedString {
        guard let range = thematicBreak.range else {
            return AttributedString("---\n")
        }
        let text = sourceText(for: range)
        var attr = AttributedString(text)
        attr.foregroundColor = .secondary
        return attr
    }

    mutating func visitOrderedList(_ orderedList: OrderedList) -> AttributedString {
        guard let range = orderedList.range else { return defaultVisit(orderedList) }
        let text = sourceText(for: range)
        var attr = AttributedString(text)
        attr.foregroundColor = .primary
        return attr
    }

    mutating func visitUnorderedList(_ unorderedList: UnorderedList) -> AttributedString {
        guard let range = unorderedList.range else { return defaultVisit(unorderedList) }
        let text = sourceText(for: range)
        var attr = AttributedString(text)
        attr.foregroundColor = .primary
        return attr
    }

    mutating func visitListItem(_ listItem: ListItem) -> AttributedString {
        guard let range = listItem.range else { return defaultVisit(listItem) }
        let text = sourceText(for: range)
        var attr = AttributedString(text)
        attr.foregroundColor = .primary
        return attr
    }

    // MARK: - Inline Elements

    mutating func visitText(_ text: Markdown.Text) -> AttributedString {
        AttributedString(text.string)
    }

    mutating func visitStrong(_ strong: Strong) -> AttributedString {
        guard let range = strong.range else { return defaultVisit(strong) }
        let text = sourceText(for: range)
        var attr = AttributedString(text)
        attr.font = .system(.body, design: .monospaced, weight: .bold)
        return attr
    }

    mutating func visitEmphasis(_ emphasis: Emphasis) -> AttributedString {
        guard let range = emphasis.range else { return defaultVisit(emphasis) }
        let text = sourceText(for: range)
        var attr = AttributedString(text)
        attr.font = .system(.body, design: .monospaced).italic()
        return attr
    }

    mutating func visitInlineCode(_ inlineCode: InlineCode) -> AttributedString {
        let text = "`\(inlineCode.code)`"
        var attr = AttributedString(text)
        attr.foregroundColor = .orange
        attr.font = .system(.body, design: .monospaced)
        return attr
    }

    mutating func visitLink(_ link: Markdown.Link) -> AttributedString {
        guard let range = link.range else { return defaultVisit(link) }
        let text = sourceText(for: range)
        var attr = AttributedString(text)
        attr.foregroundColor = .blue
        return attr
    }

    mutating func visitImage(_ image: Markdown.Image) -> AttributedString {
        guard let range = image.range else { return defaultVisit(image) }
        let text = sourceText(for: range)
        var attr = AttributedString(text)
        attr.foregroundColor = .blue
        return attr
    }

    mutating func visitSoftBreak(_ softBreak: SoftBreak) -> AttributedString {
        AttributedString("\n")
    }

    mutating func visitLineBreak(_ lineBreak: LineBreak) -> AttributedString {
        AttributedString("\n")
    }

    // MARK: - Source Text Helper

    private func sourceText(for range: SourceRange) -> String {
        let lines = source.components(separatedBy: "\n")
        let startLine = range.lowerBound.line - 1
        let endLine = range.upperBound.line - 1

        guard startLine >= 0, startLine < lines.count else { return "" }
        guard endLine >= 0, endLine < lines.count else { return "" }

        if startLine == endLine {
            let line = lines[startLine]
            let startIdx = line.index(line.startIndex, offsetBy: min(range.lowerBound.column - 1, line.count))
            let endIdx = line.index(line.startIndex, offsetBy: min(range.upperBound.column - 1, line.count))
            return String(line[startIdx..<endIdx])
        }

        var result = ""
        for lineNum in startLine...endLine {
            let line = lines[lineNum]
            if lineNum == startLine {
                let startIdx = line.index(line.startIndex, offsetBy: min(range.lowerBound.column - 1, line.count))
                result += String(line[startIdx...])
            } else if lineNum == endLine {
                let endIdx = line.index(line.startIndex, offsetBy: min(range.upperBound.column - 1, line.count))
                result += "\n" + String(line[..<endIdx])
            } else {
                result += "\n" + line
            }
        }
        return result
    }
}

// MARK: - Preview Render Visitor

/// Walks the markdown AST and produces a rich AttributedString for rendered preview display.
/// Syntax markers are NOT preserved — this outputs formatted readable text.
struct PreviewRenderVisitor: MarkupVisitor {
    typealias Result = AttributedString

    // MARK: - Default

    mutating func defaultVisit(_ markup: Markup) -> AttributedString {
        var result = AttributedString()
        for child in markup.children {
            result.append(visit(child))
        }
        return result
    }

    // MARK: - Document

    mutating func visitDocument(_ document: Markdown.Document) -> AttributedString {
        var result = AttributedString()
        for (index, child) in document.children.enumerated() {
            result.append(visit(child))
            if index < document.childCount - 1 {
                result.append(AttributedString("\n\n"))
            }
        }
        return result
    }

    // MARK: - Block Elements

    mutating func visitHeading(_ heading: Heading) -> AttributedString {
        var content = AttributedString()
        for child in heading.children {
            content.append(visit(child))
        }

        let fontSize: CGFloat = switch heading.level {
        case 1: 28
        case 2: 24
        case 3: 20
        case 4: 17
        default: 15
        }

        content.font = .system(size: fontSize, weight: .bold)
        return content
    }

    mutating func visitParagraph(_ paragraph: Paragraph) -> AttributedString {
        var result = AttributedString()
        for child in paragraph.children {
            result.append(visit(child))
        }
        result.font = .system(size: 15)
        return result
    }

    mutating func visitBlockQuote(_ blockQuote: BlockQuote) -> AttributedString {
        var content = AttributedString()
        for child in blockQuote.children {
            content.append(visit(child))
        }

        content.foregroundColor = .secondary
        content.font = .system(size: 15).italic()

        var bar = AttributedString("│ ")
        bar.foregroundColor = .secondary

        return bar + content
    }

    mutating func visitCodeBlock(_ codeBlock: CodeBlock) -> AttributedString {
        let code = codeBlock.code.hasSuffix("\n")
            ? String(codeBlock.code.dropLast())
            : codeBlock.code
        var attr = AttributedString(code)
        attr.font = .system(size: 14, design: .monospaced)
        attr.foregroundColor = .orange
        #if os(macOS)
        attr.backgroundColor = Color(nsColor: .controlBackgroundColor)
        #else
        attr.backgroundColor = Color(uiColor: .secondarySystemBackground)
        #endif
        return attr
    }

    mutating func visitThematicBreak(_ thematicBreak: ThematicBreak) -> AttributedString {
        var attr = AttributedString("————————————————")
        attr.foregroundColor = .secondary
        return attr
    }

    mutating func visitOrderedList(_ orderedList: OrderedList) -> AttributedString {
        var result = AttributedString()
        for (index, child) in orderedList.children.enumerated() {
            var prefix = AttributedString("\(orderedList.startIndex + UInt(index)). ")
            prefix.foregroundColor = .secondary
            result.append(prefix)
            result.append(visit(child))
            if index < orderedList.childCount - 1 {
                result.append(AttributedString("\n"))
            }
        }
        return result
    }

    mutating func visitUnorderedList(_ unorderedList: UnorderedList) -> AttributedString {
        var result = AttributedString()
        for (index, child) in unorderedList.children.enumerated() {
            var prefix = AttributedString("• ")
            prefix.foregroundColor = .secondary
            result.append(prefix)
            result.append(visit(child))
            if index < unorderedList.childCount - 1 {
                result.append(AttributedString("\n"))
            }
        }
        return result
    }

    mutating func visitListItem(_ listItem: ListItem) -> AttributedString {
        var result = AttributedString()
        for child in listItem.children {
            result.append(visit(child))
        }
        return result
    }

    // MARK: - Inline Elements

    mutating func visitText(_ text: Markdown.Text) -> AttributedString {
        AttributedString(text.string)
    }

    mutating func visitStrong(_ strong: Strong) -> AttributedString {
        var content = AttributedString()
        for child in strong.children {
            content.append(visit(child))
        }
        content.font = .system(size: 15, weight: .bold)
        return content
    }

    mutating func visitEmphasis(_ emphasis: Emphasis) -> AttributedString {
        var content = AttributedString()
        for child in emphasis.children {
            content.append(visit(child))
        }
        content.font = .system(size: 15).italic()
        return content
    }

    mutating func visitInlineCode(_ inlineCode: InlineCode) -> AttributedString {
        var attr = AttributedString(inlineCode.code)
        attr.font = .system(size: 14, design: .monospaced)
        attr.foregroundColor = .orange
        return attr
    }

    mutating func visitLink(_ link: Markdown.Link) -> AttributedString {
        var content = AttributedString()
        for child in link.children {
            content.append(visit(child))
        }
        content.foregroundColor = .blue
        content.underlineStyle = .single
        if let destination = link.destination, let url = URL(string: destination) {
            content.link = url
        }
        return content
    }

    mutating func visitImage(_ image: Markdown.Image) -> AttributedString {
        let altText = image.plainText
        var attr = AttributedString("[\(altText.isEmpty ? "image" : altText)]")
        attr.foregroundColor = .secondary
        attr.font = .system(size: 15).italic()
        return attr
    }

    mutating func visitSoftBreak(_ softBreak: SoftBreak) -> AttributedString {
        AttributedString(" ")
    }

    mutating func visitLineBreak(_ lineBreak: LineBreak) -> AttributedString {
        AttributedString("\n")
    }
}
