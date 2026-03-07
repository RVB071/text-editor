import SwiftUI

struct FileTreeView: View {
    let files: [GitHubFile]
    let onFileSelected: (GitHubFile) -> Void

    var body: some View {
        ForEach(sortedFiles) { file in
            if file.type == .dir {
                DisclosureGroup {
                    if let children = file.children {
                        FileTreeView(files: children, onFileSelected: onFileSelected)
                    }
                } label: {
                    Label(file.name, systemImage: "folder.fill")
                        .foregroundStyle(.primary)
                }
            } else {
                Button {
                    onFileSelected(file)
                } label: {
                    Label(file.name, systemImage: file.iconName)
                        .foregroundStyle(file.isTextFile ? .primary : .secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
                .disabled(!file.isTextFile)
                .buttonStyle(.plain)
            }
        }
    }

    private var sortedFiles: [GitHubFile] {
        files.sorted { lhs, rhs in
            if lhs.type == .dir && rhs.type != .dir { return true }
            if lhs.type != .dir && rhs.type == .dir { return false }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
    }
}
