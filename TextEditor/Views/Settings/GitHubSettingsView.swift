import SwiftUI

struct GitHubSettingsView: View {
    @Environment(GitHubAuthService.self) private var authService
    @State private var showAuthSheet = false
    @State private var editingClientId = ""
    @State private var isEditingClientId = false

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

        Section("OAuth App") {
            if isEditingClientId {
                TextField("Client ID", text: $editingClientId)
                    .font(.system(.body, design: .monospaced))
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    #endif

                HStack {
                    Button("Save") {
                        let trimmed = editingClientId.trimmingCharacters(in: .whitespaces)
                        if !trimmed.isEmpty {
                            authService.clientId = trimmed
                        }
                        isEditingClientId = false
                    }
                    .disabled(editingClientId.trimmingCharacters(in: .whitespaces).isEmpty)

                    Button("Cancel", role: .cancel) {
                        isEditingClientId = false
                    }
                }
            } else {
                LabeledContent("Client ID") {
                    if authService.hasClientId {
                        Text(maskedClientId)
                            .font(.system(.body, design: .monospaced))
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Not configured")
                            .foregroundStyle(.tertiary)
                    }
                }

                Button("Change Client ID") {
                    editingClientId = authService.clientId
                    isEditingClientId = true
                }
            }
        }
    }

    private var maskedClientId: String {
        let id = authService.clientId
        if id.count <= 8 { return id }
        let prefix = id.prefix(8)
        return "\(prefix)••••••"
    }
}
