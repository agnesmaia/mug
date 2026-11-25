import SwiftUI
import KeyboardShortcuts

struct SettingsView: View {
    @Environment(AppStore.self) private var store

    @State private var launchAtLogin = LaunchAtLogin.isEnabled
    @State private var launchWarning: String?
    @State private var testResult: String?
    @State private var testing = false

    var body: some View {
        @Bindable var store = store

        Form {
            Section("Servidor") {
                TextField("URL do backend", text: $store.baseURLString)
                    .textContentType(.URL)
                SecureField("Token da API", text: $store.token)

                HStack {
                    Button("Testar conexão") { test() }
                        .disabled(testing)
                    if testing { ProgressView().controlSize(.small) }
                    if let testResult {
                        Text(testResult)
                            .font(.callout)
                            .foregroundStyle(testResult.hasPrefix("OK") ? .green : .red)
                    }
                }
            }

            Section("Captura rápida") {
                KeyboardShortcuts.Recorder("Atalho:", name: .quickCapture)
            }

            Section("Início de sessão") {
                Toggle("Abrir ao iniciar sessão", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, newValue in
                        launchWarning = LaunchAtLogin.set(newValue)
                        if launchWarning != nil {
                            launchAtLogin = LaunchAtLogin.isEnabled
                        }
                    }
                if let launchWarning {
                    Text(launchWarning).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .padding(.vertical, 8)
    }

    private func test() {
        testing = true
        testResult = nil
        Task {
            defer { testing = false }
            await store.performRefresh()
            if store.backendDown {
                testResult = store.error ?? "Sem conexão."
            } else if let error = store.error {
                testResult = error
            } else {
                testResult = "OK — conectado (\(store.summary.events.count) eventos, \(store.pendingCount) pendentes)."
            }
        }
    }
}
