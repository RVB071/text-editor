import SwiftUI

struct GitHubAuthView: View {
    @Environment(GitHubAuthService.self) private var authService
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var clientIdInput = ""
    @State private var patToken = ""
    @State private var deviceCode: DeviceCodeResponse?
    @State private var pollTask: Task<Void, Never>?
    @State private var errorMessage: String?
    @State private var isAuthenticating = false

    var body: some View {
        NavigationStack {
            Form {
                if !authService.hasClientId {
                    clientIdSetupSection
                } else if let code = deviceCode {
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
            .onAppear {
                clientIdInput = authService.clientId
            }
        }
        #if os(macOS)
        .frame(minWidth: 450, minHeight: 420)
        #endif
    }

    // MARK: - Client ID Setup

    private var clientIdSetupSection: some View {
        Group {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    Label("GitHub OAuth App Required", systemImage: "key.fill")
                        .font(.headline)

                    Text("To connect with GitHub, you need to create a free OAuth App on GitHub and enter the Client ID below.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }

            Section("Setup Instructions") {
                VStack(alignment: .leading, spacing: 10) {
                    stepRow(number: 1, text: "Go to GitHub → Settings → Developer settings → OAuth Apps")
                    stepRow(number: 2, text: "Click \"New OAuth App\"")
                    stepRow(number: 3, text: "Fill in any name and URL (e.g. http://localhost)")
                    stepRow(number: 4, text: "Enable \"Device Flow\" under the app settings")
                    stepRow(number: 5, text: "Copy the Client ID and paste it below")
                }
                .padding(.vertical, 4)

                Button("Open GitHub Developer Settings") {
                    if let url = URL(string: "https://github.com/settings/developers") {
                        openURL(url)
                    }
                }
                .buttonStyle(.glassProminent)
            }

            Section("Client ID") {
                TextField("Ov23li...", text: $clientIdInput)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(.body, design: .monospaced))
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    #endif

                Button("Save & Continue") {
                    let trimmed = clientIdInput.trimmingCharacters(in: .whitespaces)
                    guard !trimmed.isEmpty else { return }
                    authService.clientId = trimmed
                }
                .disabled(clientIdInput.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    private func stepRow(number: Int, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.caption.bold())
                .frame(width: 22, height: 22)
                .background(Circle().fill(.quaternary))

            Text(text)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Device Flow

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

    // MARK: - PAT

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

    // MARK: - Actions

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
