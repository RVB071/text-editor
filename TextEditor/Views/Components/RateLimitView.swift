import SwiftUI

struct RateLimitView: View {
    @Environment(GitHubService.self) private var gitHubService

    var body: some View {
        if let remaining = gitHubService.rateLimitRemaining {
            HStack(spacing: 4) {
                Circle()
                    .fill(remaining > 100 ? .green : remaining > 10 ? .yellow : .red)
                    .frame(width: 6, height: 6)
                Text("\(remaining) API calls")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
