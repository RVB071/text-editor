import SwiftUI

struct EditorToolbar: View {
    @Binding var document: Document
    @Binding var showCommitSheet: Bool
    @Environment(EditorSettings.self) private var settings
    @Namespace private var toolbarNamespace

    var body: some View {
        GlassEffectContainer(spacing: 6) {
            HStack(spacing: 6) {
                ForEach(MarkdownFormat.toolbarFormats) { format in
                    Button {
                        format.insertIntoDocument(&document)
                    } label: {
                        Image(systemName: format.iconName)
                            .frame(width: 34, height: 34)
                    }
                    .glassEffect(.regular.interactive())
                    .glassEffectID(format.rawValue, in: toolbarNamespace)
                }

                Spacer().frame(width: 12)

                // Word count
                Text("\(wordCount) words")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)

                Spacer().frame(width: 4)

                // Find & Replace
                Button {
                    NotificationCenter.default.post(name: .toggleFind, object: nil)
                } label: {
                    Image(systemName: "magnifyingglass")
                        .frame(width: 34, height: 34)
                }
                .glassEffect(.regular.interactive())
                .glassEffectID("find", in: toolbarNamespace)

                // Preview toggle
                Button {
                    settings.showPreview.toggle()
                } label: {
                    Image(systemName: settings.showPreview ? "eye.fill" : "eye")
                        .frame(width: 34, height: 34)
                }
                .glassEffect(
                    settings.showPreview
                        ? .regular.tint(Color.accentColor).interactive()
                        : .regular.interactive()
                )
                .glassEffectID("preview-toggle", in: toolbarNamespace)

                if document.isGitHub {
                    Button {
                        showCommitSheet = true
                    } label: {
                        Image(systemName: "arrow.up.circle")
                            .frame(width: 34, height: 34)
                    }
                    .glassEffect(.regular.tint(.green).interactive())
                    .glassEffectID("commit", in: toolbarNamespace)
                    .disabled(!document.isModified)
                }
            }
            .padding(.horizontal, 12)
        }
        .symbolRenderingMode(.monochrome)
    }

    private var wordCount: Int {
        document.content.split(whereSeparator: \.isWhitespace).count
    }
}
