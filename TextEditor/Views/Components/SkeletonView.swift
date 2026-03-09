import SwiftUI

struct SkeletonView: View {
    let lineCount: Int
    @State private var isAnimating = false

    init(lineCount: Int = 6) {
        self.lineCount = lineCount
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(0..<lineCount, id: \.self) { index in
                RoundedRectangle(cornerRadius: 4)
                    .fill(.quaternary)
                    .frame(height: 12)
                    .frame(maxWidth: widthForIndex(index))
                    .opacity(isAnimating ? 0.4 : 0.8)
            }
        }
        .padding(.horizontal, 4)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                isAnimating = true
            }
        }
    }

    private func widthForIndex(_ index: Int) -> CGFloat {
        let widths: [CGFloat] = [200, 160, 180, 140, 190, 120, 170, 150]
        return widths[index % widths.count]
    }
}
