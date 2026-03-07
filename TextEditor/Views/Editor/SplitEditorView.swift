import SwiftUI

struct SplitEditorView: View {
    @Binding var document: Document
    @Environment(EditorSettings.self) private var settings
    @State private var showCommitSheet = false

    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var sizeClass
    #endif

    var body: some View {
        ZStack(alignment: .bottom) {
            editorContent
            EditorToolbar(document: $document, showCommitSheet: $showCommitSheet)
                .padding(.bottom, 12)
        }
        .sheet(isPresented: $showCommitSheet) {
            CommitSheetView(document: document)
        }
        .onReceive(NotificationCenter.default.publisher(for: .showCommitSheet)) { _ in
            if document.isGitHub && document.isModified {
                showCommitSheet = true
            }
        }
    }

    @ViewBuilder
    private var editorContent: some View {
        if settings.showPreview {
            #if os(macOS)
            HSplitView {
                MarkdownEditorView(document: $document)
                MarkdownPreviewView(content: document.content)
            }
            #else
            if sizeClass == .compact {
                TabView {
                    Tab("Edit", systemImage: "pencil") {
                        MarkdownEditorView(document: $document)
                    }
                    Tab("Preview", systemImage: "eye") {
                        MarkdownPreviewView(content: document.content)
                    }
                }
                .tabBarMinimizeBehavior(.onScrollDown)
            } else {
                HStack(spacing: 0) {
                    MarkdownEditorView(document: $document)
                    Divider()
                    MarkdownPreviewView(content: document.content)
                }
            }
            #endif
        } else {
            MarkdownEditorView(document: $document)
        }
    }
}
