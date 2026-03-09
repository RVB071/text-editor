import SwiftUI

struct QuickOpenView: View {
    @Environment(DocumentService.self) private var documentService
    @Environment(\.dismiss) private var dismiss

    @State private var searchText = ""
    let fileTree: [GitHubFile]
    let onFileSelected: (GitHubFile) -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search field
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search files…", text: $searchText)
                        .textFieldStyle(.plain)
                        .font(.title3)
                }
                .padding(12)

                Divider()

                // Results
                List {
                    if !documentService.openDocuments.isEmpty {
                        Section("Open Files") {
                            ForEach(filteredOpenDocs) { doc in
                                Button {
                                    documentService.activateDocument(id: doc.id)
                                    dismiss()
                                } label: {
                                    Label(doc.displayName, systemImage: doc.isGitHub ? "doc.richtext" : "doc.text")
                                }
                            }
                        }
                    }

                    if !filteredFiles.isEmpty {
                        Section("Repository Files") {
                            ForEach(filteredFiles) { file in
                                Button {
                                    onFileSelected(file)
                                    dismiss()
                                } label: {
                                    Label(file.name, systemImage: file.iconName)
                                        .foregroundStyle(file.isTextFile ? .primary : .secondary)
                                }
                                .disabled(!file.isTextFile)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Quick Open")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 500, minHeight: 400)
        #endif
    }

    private var filteredOpenDocs: [Document] {
        if searchText.isEmpty { return documentService.openDocuments }
        return documentService.openDocuments.filter {
            $0.displayName.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var filteredFiles: [GitHubFile] {
        let allFiles = flattenFileTree(fileTree)
        if searchText.isEmpty { return allFiles }
        return allFiles.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.path.localizedCaseInsensitiveContains(searchText)
        }
    }

    private func flattenFileTree(_ files: [GitHubFile]) -> [GitHubFile] {
        var result: [GitHubFile] = []
        for file in files {
            if file.type == .file {
                result.append(file)
            }
            if let children = file.children {
                result.append(contentsOf: flattenFileTree(children))
            }
        }
        return result
    }
}
