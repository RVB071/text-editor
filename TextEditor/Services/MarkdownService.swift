import SwiftUI
import Markdown

@MainActor @Observable
class MarkdownService {

    /// Produces an `AttributedString` for the editor that preserves ALL source characters
    /// with syntax-aware coloring (headings, bold, code, etc.).
    func highlightForEditor(_ source: String) -> AttributedString {
        let document = Markdown.Document(parsing: source)
        var visitor = EditorHighlightVisitor(source: source)
        let result = visitor.visit(document)
        return result
    }

    /// Produces a rich rendered `AttributedString` for the preview pane.
    /// Markdown syntax markers are replaced with formatted text.
    func renderForPreview(_ source: String) -> AttributedString {
        let document = Markdown.Document(parsing: source)
        var visitor = PreviewRenderVisitor()
        let result = visitor.visit(document)
        return result
    }
}
