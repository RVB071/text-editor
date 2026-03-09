import SwiftUI
#if canImport(AppKit)
import AppKit
#endif

struct ExportView: View {
    let content: String
    let fileName: String
    @Environment(\.dismiss) private var dismiss
    @State private var showFileExporter = false
    @State private var exportedHTML = ""

    var body: some View {
        NavigationStack {
            List {
                Section("Export Options") {
                    Button {
                        copyAsHTML()
                    } label: {
                        Label("Copy as HTML", systemImage: "doc.on.clipboard")
                    }

                    Button {
                        exportedHTML = generateHTML()
                        showFileExporter = true
                    } label: {
                        Label("Export as HTML File", systemImage: "square.and.arrow.up")
                    }
                }

                Section("Preview") {
                    Text(generateHTML().prefix(500))
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(15)
                }
            }
            .navigationTitle("Export")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .fileExporter(
                isPresented: $showFileExporter,
                document: HTMLDocument(content: exportedHTML),
                contentType: .html,
                defaultFilename: fileName.replacingOccurrences(of: ".md", with: ".html")
            ) { _ in }
        }
        #if os(macOS)
        .frame(minWidth: 400, minHeight: 300)
        #endif
    }

    private func copyAsHTML() {
        let html = generateHTML()
        #if os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(html, forType: .string)
        #else
        UIPasteboard.general.string = html
        #endif
    }

    private func generateHTML() -> String {
        // Simple markdown-to-HTML conversion for basic elements
        var html = content
        // Headers
        html = html.replacingOccurrences(of: "(?m)^### (.+)$", with: "<h3>$1</h3>", options: .regularExpression)
        html = html.replacingOccurrences(of: "(?m)^## (.+)$", with: "<h2>$1</h2>", options: .regularExpression)
        html = html.replacingOccurrences(of: "(?m)^# (.+)$", with: "<h1>$1</h1>", options: .regularExpression)
        // Bold and italic
        html = html.replacingOccurrences(of: "\\*\\*(.+?)\\*\\*", with: "<strong>$1</strong>", options: .regularExpression)
        html = html.replacingOccurrences(of: "_(.+?)_", with: "<em>$1</em>", options: .regularExpression)
        // Code
        html = html.replacingOccurrences(of: "`(.+?)`", with: "<code>$1</code>", options: .regularExpression)
        // Line breaks
        html = html.replacingOccurrences(of: "\n\n", with: "</p><p>")
        html = html.replacingOccurrences(of: "\n", with: "<br>")

        return """
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset=\"utf-8\">
            <meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">
            <title>\(fileName)</title>
            <style>
                body { font-family: -apple-system, system-ui, sans-serif; max-width: 800px; margin: 0 auto; padding: 20px; line-height: 1.6; }
                code { background: #f4f4f4; padding: 2px 6px; border-radius: 4px; font-size: 0.9em; }
                pre { background: #f4f4f4; padding: 16px; border-radius: 8px; overflow-x: auto; }
                blockquote { border-left: 4px solid #ddd; margin: 0; padding-left: 16px; color: #666; }
            </style>
        </head>
        <body>
            <p>\(html)</p>
        </body>
        </html>
        """
    }
}

import UniformTypeIdentifiers

struct HTMLDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.html] }

    var content: String

    init(content: String) {
        self.content = content
    }

    init(configuration: ReadConfiguration) throws {
        if let data = configuration.file.regularFileContents {
            content = String(data: data, encoding: .utf8) ?? ""
        } else {
            content = ""
        }
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(content.utf8))
    }
}
