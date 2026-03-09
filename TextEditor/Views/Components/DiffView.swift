import SwiftUI

struct DiffView: View {
    let original: String
    let modified: String

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(Array(diffLines.enumerated()), id: \.offset) { _, line in
                    HStack(spacing: 0) {
                        Text(line.prefix)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(line.color)
                            .frame(width: 20)

                        Text(line.text)
                            .font(.system(.caption2, design: .monospaced))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 1)
                    .background(line.backgroundColor)
                }
            }
            .padding(.vertical, 8)
        }
    }

    private var diffLines: [DiffLine] {
        let origLines = original.components(separatedBy: "\n")
        let modLines = modified.components(separatedBy: "\n")
        var result: [DiffLine] = []

        let maxCount = max(origLines.count, modLines.count)
        for i in 0..<maxCount {
            let origLine = i < origLines.count ? origLines[i] : nil
            let modLine = i < modLines.count ? modLines[i] : nil

            if origLine == modLine {
                result.append(DiffLine(prefix: " ", text: origLine ?? "", type: .unchanged))
            } else {
                if let orig = origLine {
                    result.append(DiffLine(prefix: "-", text: orig, type: .removed))
                }
                if let mod = modLine {
                    result.append(DiffLine(prefix: "+", text: mod, type: .added))
                }
            }
        }
        return result
    }
}

private struct DiffLine {
    let prefix: String
    let text: String
    let type: DiffType

    enum DiffType {
        case unchanged, added, removed
    }

    var color: Color {
        switch type {
        case .unchanged: .secondary
        case .added: .green
        case .removed: .red
        }
    }

    var backgroundColor: Color {
        switch type {
        case .unchanged: .clear
        case .added: .green.opacity(0.1)
        case .removed: .red.opacity(0.1)
        }
    }
}
