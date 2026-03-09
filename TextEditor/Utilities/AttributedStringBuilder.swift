import SwiftUI
import Markdown

// MARK: - Editor Highlight Visitor

/// Walks the markdown AST and applies syntax-highlighting attributes to the FULL source string
/// by range, preserving ALL original characters (including inter-block whitespace).
struct EditorHighlightVisitor: MarkupVisitor {
    typealias Result = Void

    private let source: String
    private let sourceLines: [String]
    private var attributed: AttributedString

    /// The highlighted result. Read after calling `visit()`.
    var result: AttributedString { attributed }

    init(source: String) {
        self.source = source
        self.sourceLines = source.components(separatedBy: "\n")

        // Start with the full source as a plain monospaced AttributedString
        var base = AttributedString(source)
        base.font = .system(.body, design: .monospaced)
        base.foregroundColor = .primary
        self.attributed = base
    }

    // MARK: - Default

    mutating func defaultVisit(_ markup: Markup) -> Void {
        for child in markup.children {
            visit(child)
        }
    }

    // MARK: - Document

    mutating func visitDocument(_ document: Markdown.Document) -> Void {
        defaultVisit(document)
    }

    // MARK: - Block Elements

    mutating func visitHeading(_ heading: Heading) -> Void {
        if let range = attributedRange(for: heading.range) {
            attributed[range].foregroundColor = .blue
            attributed[range].font = .system(.body, design: .monospaced, weight: .bold)
        }
    }

    mutating func visitParagraph(_ paragraph: Paragraph) -> Void {
        // Visit children for inline styling (bold, italic, code, links)
        defaultVisit(paragraph)
    }

    mutating func visitBlockQuote(_ blockQuote: BlockQuote) -> Void {
        if let range = attributedRange(for: blockQuote.range) {
            attributed[range].foregroundColor = .secondary
            attributed[range].font = .system(.body, design: .monospaced).italic()
        }
    }

    mutating func visitCodeBlock(_ codeBlock: CodeBlock) -> Void {
        if let range = attributedRange(for: codeBlock.range) {
            attributed[range].foregroundColor = .orange
            attributed[range].font = .system(.body, design: .monospaced)
            #if os(macOS)
            attributed[range].backgroundColor = Color(nsColor: .controlBackgroundColor)
            #else
            attributed[range].backgroundColor = Color(uiColor: .secondarySystemBackground)
            #endif
        }
    }

    mutating func visitThematicBreak(_ thematicBreak: ThematicBreak) -> Void {
        if let range = attributedRange(for: thematicBreak.range) {
            attributed[range].foregroundColor = .secondary
        }
    }

    mutating func visitOrderedList(_ orderedList: OrderedList) -> Void {
        // Visit children for list item styling
        defaultVisit(orderedList)
    }

    mutating func visitUnorderedList(_ unorderedList: UnorderedList) -> Void {
        defaultVisit(unorderedList)
    }

    mutating func visitListItem(_ listItem: ListItem) -> Void {
        defaultVisit(listItem)
    }

    // MARK: - GFM Block Elements

    mutating func visitTable(_ table: Markdown.Table) -> Void {
        if let range = attributedRange(for: table.range) {
            attributed[range].font = .system(.body, design: .monospaced)
        }
    }

    // MARK: - Inline Elements

    mutating func visitText(_ text: Markdown.Text) -> Void {
        // Plain text — no special styling needed
    }

    mutating func visitStrong(_ strong: Strong) -> Void {
        if let range = attributedRange(for: strong.range) {
            attributed[range].font = .system(.body, design: .monospaced, weight: .bold)
        }
    }

    mutating func visitEmphasis(_ emphasis: Emphasis) -> Void {
        if let range = attributedRange(for: emphasis.range) {
            attributed[range].font = .system(.body, design: .monospaced).italic()
        }
    }

    mutating func visitInlineCode(_ inlineCode: InlineCode) -> Void {
        if let range = attributedRange(for: inlineCode.range) {
            attributed[range].foregroundColor = .orange
            attributed[range].font = .system(.body, design: .monospaced)
        }
    }

    mutating func visitLink(_ link: Markdown.Link) -> Void {
        if let range = attributedRange(for: link.range) {
            attributed[range].foregroundColor = .blue
        }
    }

    mutating func visitImage(_ image: Markdown.Image) -> Void {
        if let range = attributedRange(for: image.range) {
            attributed[range].foregroundColor = .blue
        }
    }

    // MARK: - GFM Inline Elements

    mutating func visitStrikethrough(_ strikethrough: Strikethrough) -> Void {
        if let range = attributedRange(for: strikethrough.range) {
            attributed[range].strikethroughStyle = .single
            attributed[range].foregroundColor = .secondary
        }
    }

    mutating func visitSoftBreak(_ softBreak: SoftBreak) -> Void {
        // Preserved in source — no action needed
    }

    mutating func visitLineBreak(_ lineBreak: LineBreak) -> Void {
        // Preserved in source — no action needed
    }

    // MARK: - Source Range → AttributedString Range

    /// Converts a swift-markdown `SourceRange` (1-based line/column) to an `AttributedString` range.
    private func attributedRange(for sourceRange: SourceRange?) -> Range<AttributedString.Index>? {
        guard let sourceRange else { return nil }

        let startLine = sourceRange.lowerBound.line - 1
        let startCol = sourceRange.lowerBound.column - 1
        let endLine = sourceRange.upperBound.line - 1
        let endCol = sourceRange.upperBound.column - 1

        guard startLine >= 0, startLine < sourceLines.count,
              endLine >= 0, endLine < sourceLines.count else {
            return nil
        }

        // Calculate the character offset from the start of the source string
        var startOffset = 0
        for i in 0..<startLine {
            startOffset += sourceLines[i].count + 1 // +1 for \n
        }
        startOffset += min(startCol, sourceLines[startLine].count)

        var endOffset = 0
        for i in 0..<endLine {
            endOffset += sourceLines[i].count + 1
        }
        endOffset += min(endCol, sourceLines[endLine].count)

        guard startOffset <= endOffset, endOffset <= source.count else { return nil }

        // Map character offsets to AttributedString indices
        let attrStart = attributed.index(attributed.startIndex, offsetByCharacters: startOffset)
        let attrEnd = attributed.index(attributed.startIndex, offsetByCharacters: endOffset)

        guard attrStart < attrEnd else { return nil }
        return attrStart..<attrEnd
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
        // Handle task list checkboxes
        if let checkbox = listItem.checkbox {
            let prefix: String = checkbox == .checked ? "☑ " : "☐ "
            var result = AttributedString(prefix)
            result.foregroundColor = checkbox == .checked ? .green : .secondary
            for child in listItem.children {
                result.append(visit(child))
            }
            return result
        }

        var result = AttributedString()
        for child in listItem.children {
            result.append(visit(child))
        }
        return result
    }

    // MARK: - GFM Table Elements

    mutating func visitTable(_ table: Markdown.Table) -> AttributedString {
        var result = AttributedString()
        for (index, child) in table.children.enumerated() {
            result.append(visit(child))
            if index < table.childCount - 1 {
                result.append(AttributedString("\n"))
            }
        }
        return result
    }

    mutating func visitTableHead(_ tableHead: Markdown.Table.Head) -> AttributedString {
        var cells: [AttributedString] = []
        for child in tableHead.children {
            // Table.Head contains cells directly
            cells.append(visit(child))
        }

        var row = AttributedString()
        for (index, cell) in cells.enumerated() {
            if index > 0 {
                var separator = AttributedString(" │ ")
                separator.foregroundColor = .secondary
                row.append(separator)
            }
            var boldCell = cell
            boldCell.font = .system(size: 15, weight: .bold)
            row.append(boldCell)
        }

        // Add separator line
        var separator = AttributedString("\n" + String(repeating: "─", count: 30))
        separator.foregroundColor = .secondary
        row.append(separator)

        return row
    }

    mutating func visitTableBody(_ tableBody: Markdown.Table.Body) -> AttributedString {
        var result = AttributedString()
        for (index, child) in tableBody.children.enumerated() {
            result.append(visit(child))
            if index < tableBody.childCount - 1 {
                result.append(AttributedString("\n"))
            }
        }
        return result
    }

    mutating func visitTableRow(_ tableRow: Markdown.Table.Row) -> AttributedString {
        var cells: [AttributedString] = []
        for child in tableRow.children {
            cells.append(visit(child))
        }

        var row = AttributedString()
        for (index, cell) in cells.enumerated() {
            if index > 0 {
                var separator = AttributedString(" │ ")
                separator.foregroundColor = .secondary
                row.append(separator)
            }
            row.append(cell)
        }
        return row
    }

    mutating func visitTableCell(_ tableCell: Markdown.Table.Cell) -> AttributedString {
        var result = AttributedString()
        for child in tableCell.children {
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
        let displayText = altText.isEmpty ? "image" : altText

        if let source = image.source, let url = URL(string: source) {
            var attr = AttributedString("🖼 \(displayText)")
            attr.foregroundColor = .blue
            attr.underlineStyle = .single
            attr.font = .system(size: 15)
            attr.link = url
            return attr
        } else {
            var attr = AttributedString("🖼 [\(displayText)]")
            attr.foregroundColor = .secondary
            attr.font = .system(size: 15).italic()
            return attr
        }
    }

    // MARK: - GFM Inline Elements

    mutating func visitStrikethrough(_ strikethrough: Strikethrough) -> AttributedString {
        var content = AttributedString()
        for child in strikethrough.children {
            content.append(visit(child))
        }
        content.strikethroughStyle = .single
        return content
    }

    mutating func visitSoftBreak(_ softBreak: SoftBreak) -> AttributedString {
        AttributedString(" ")
    }

    mutating func visitLineBreak(_ lineBreak: LineBreak) -> AttributedString {
        AttributedString("\n")
    }
}
