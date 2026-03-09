import SwiftUI
#if canImport(AppKit)
import AppKit
#else
import UIKit
#endif

struct FileTreeView: View {
    let files: [GitHubFile]
    let onFileSelected: (GitHubFile) -> Void
    var repo: GitHubRepository? = nil
    var branch: String? = nil

    var body: some View {
        ForEach(sortedFiles) { file in
            if file.type == .dir {
                DisclosureGroup {
                    if let children = file.children {
                        FileTreeView(
                            files: children,
                            onFileSelected: onFileSelected,
                            repo: repo,
                            branch: branch
                        )
                    }
                } label: {
                    Label(file.name, systemImage: "folder.fill")
                        .foregroundStyle(.primary)
                }
                .contextMenu {
                    Button {
                        copyToClipboard(file.path)
                    } label: {
                        Label("Copy Path", systemImage: "doc.on.doc")
                    }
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
                .contextMenu {
                    Button {
                        copyToClipboard(file.path)
                    } label: {
                        Label("Copy Path", systemImage: "doc.on.doc")
                    }

                    if repo != nil {
                        Button {
                            NotificationCenter.default.post(
                                name: .showCommitHistory,
                                object: file.path
                            )
                        } label: {
                            Label("View History", systemImage: "clock.arrow.circlepath")
                        }
                    }
                }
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

    private func copyToClipboard(_ text: String) {
        #if os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #else
        UIPasteboard.general.string = text
        #endif
    }
}
