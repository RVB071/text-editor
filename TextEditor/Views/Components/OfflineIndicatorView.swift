import SwiftUI

struct OfflineIndicatorView: View {
    @Environment(NetworkMonitor.self) private var networkMonitor

    var body: some View {
        if !networkMonitor.isConnected {
            HStack(spacing: 6) {
                Image(systemName: "wifi.slash")
                Text("Offline")
            }
            .font(.caption.weight(.medium))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(.red.opacity(0.85), in: Capsule())
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }
}
