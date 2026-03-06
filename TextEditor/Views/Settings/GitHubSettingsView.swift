import SwiftUI

struct GitHubSettingsView: View {
    @Environment(GitHubAuthService.self) private var authService
    @State private var showAuthSheet = false

    var body: some View {
        Section("GitHub") {
            if authService.isAuthenticated, let user = authService.currentUser {
                HStack(spacing: 12) {
                    AsyncImage(url: URL(string: user.avatarUrl)) { image in
                        image.resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Image(systemName: "person.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .frame(width: 40, height: 40)
                    .clipShape(Circle())

                    VStack(alignment: .leading, spacing: 2) {
                        Text(user.name ?? user.login)
                            .font(.headline)
                        Text("@\(user.login)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Button("Sign Out", role: .destructive) {
                    authService.logout()
                }
            } else {
                Button("Connect to GitHub") {
                    showAuthSheet = true
                }
                .sheet(isPresented: $showAuthSheet) {
                    GitHubAuthView()
                }
            }
        }
    }
}
