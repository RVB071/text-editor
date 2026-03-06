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
}
