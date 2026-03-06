import SwiftUI

struct GitHubAuthView: View {
    @Environment(GitHubAuthService.self) private var authService
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var patToken = ""
    @State private var deviceCode: DeviceCodeResponse?
    @State private var pollTask: Task<Void, Never>?
    @State private var errorMessage: String?
    @State private var isAuthenticating = false

    var body: some View {
        NavigationStack {
            Form {
                if let code = deviceCode {
                    deviceCodeSection(code)
                } else {
                    deviceFlowSection
                    patSection
                }

                if let error = errorMessage {
                    Section {
                        Label(error, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Connect to GitHub")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        pollTask?.cancel()
                        dismiss()
                    }
                }
            }
            .onChange(of: authService.isAuthenticated) {
                if authService.isAuthenticated { dismiss() }
            }
        }
        #if os(macOS)
        .frame(minWidth: 400, minHeight: 350)
        #endif
    }

    private var deviceFlowSection: some View {
        Section("Sign in with GitHub") {
            Button {
                startDeviceFlow()
            } label: {
                HStack {
                    Image(systemName: "person.badge.key")
                    Text("Connect with GitHub")
                }
            }
            .buttonStyle(.glassProminent)
            .disabled(isAuthenticating)
        }
    }

    @ViewBuilder
    private func deviceCodeSection(_ code: DeviceCodeResponse) -> some View {
        Section("Enter this code on GitHub") {
            Text(code.userCode)
                .font(.system(size: 32, weight: .bold, design: .monospaced))
                .frame(maxWidth: .infinity)
                .textSelection(.enabled)

            Button("Copy Code") {
                #if os(macOS)
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(code.userCode, forType: .string)
                #else
                UIPasteboard.general.string = code.userCode
                #endif
            }

            Button("Open GitHub") {
                if let url = URL(string: code.verificationUri) {
                    openURL(url)
                }
            }
            .buttonStyle(.glassProminent)

            if authService.isPolling {
                HStack {
                    ProgressView()
                    Text("Waiting for authorization…")
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var patSection: some View {
        Section("Or use a Personal Access Token") {
            TextField("ghp_xxxxxxxxxxxx", text: $patToken)
                .textFieldStyle(.roundedBorder)
                #if os(iOS)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                #endif

            Button("Connect with Token") {
                authenticateWithPAT()
            }
            .disabled(patToken.trimmingCharacters(in: .whitespaces).isEmpty || isAuthenticating)
        }
    }

    private func startDeviceFlow() {
        isAuthenticating = true
        errorMessage = nil

        Task {
            do {
                let response = try await authService.startDeviceFlow()
                deviceCode = response

                pollTask = Task {
                    do {
                        try await authService.pollForToken(
                            deviceCode: response.deviceCode,
                            interval: response.interval
                        )
                    } catch {
                        if !Task.isCancelled {
                            errorMessage = error.localizedDescription
                            deviceCode = nil
                        }
                    }
                    isAuthenticating = false
                }
            } catch {
                errorMessage = error.localizedDescription
                isAuthenticating = false
            }
        }
    }

    private func authenticateWithPAT() {
        isAuthenticating = true
        errorMessage = nil

        Task {
            do {
                try await authService.authenticateWithPAT(patToken)
            } catch {
                errorMessage = error.localizedDescription
            }
            isAuthenticating = false
        }
    }
}
