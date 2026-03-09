import SwiftUI

struct WelcomeView: View {
    @Environment(DocumentService.self) private var documentService
    @State private var showFileImporter = false

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "doc.text")
                .font(.system(size: 64))
                .foregroundStyle(.tertiary)

            Text("TextEditor")
                .font(.largeTitle.bold())

            Text("Open a file or connect a GitHub repository to get started.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 320)

            HStack(spacing: 16) {
                Button("New File") {
                    documentService.createNewDocument()
                }
                .buttonStyle(.glassProminent)

                Button("Open File…") {
                    showFileImporter = true
                }
                .buttonStyle(.glass)
            }

            // Recent Files
            if !documentService.recentFiles.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Recent Files")
                            .font(.headline)

                        Spacer()

                        Button("Clear") {
                            documentService.clearRecentFiles()
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 4)

                    ForEach(documentService.recentFiles.prefix(5)) { recent in
                        Button {
                            openRecentFile(recent)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: recent.source == .local ? "doc.text" : "arrow.triangle.branch")
                                    .foregroundStyle(.secondary)
                                    .frame(width: 16)

                                VStack(alignment: .leading, spacing: 1) {
                                    Text(recent.title)
                                        .font(.callout)
                                        .lineLimit(1)

                                    Text(recent.path)
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                        .lineLimit(1)
                                }

                                Spacer()
                            }
                            .padding(.vertical, 4)
                            .padding(.horizontal, 8)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: 360)
            }

            // Keyboard shortcut hints
            Text("⌘N New File  ⌘O Open  ⌘P Quick Open")
                .font(.caption)
                .foregroundStyle(.tertiary)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [.plainText, .text, .sourceCode],
            allowsMultipleSelection: true
        ) { result in
            guard let urls = try? result.get() else { return }
            for url in urls {
                guard url.startAccessingSecurityScopedResource() else { continue }
                defer { url.stopAccessingSecurityScopedResource() }
                try? documentService.openLocalFile(url: url)
            }
        }
    }

    private func openRecentFile(_ recent: RecentFile) {
        if recent.source == .local {
            let url = URL(fileURLWithPath: recent.path)
            try? documentService.openLocalFile(url: url)
        }
    }
}
