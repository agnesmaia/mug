import SwiftUI

struct PanelView: View {
    @Environment(AppStore.self) private var store
    @State private var tab: Tab = .today

    private enum Tab: Hashable { case today, chat }

    var body: some View {
        VStack(spacing: 0) {
            header
            Picker("", selection: $tab) {
                Text("Hoje").tag(Tab.today)
                Text("Chat").tag(Tab.chat)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 12)
            .padding(.bottom, 8)

            Divider()

            Group {
                switch tab {
                case .today: todayTab
                case .chat:  ChatView()
                }
            }
            .frame(maxHeight: .infinity)

            Divider()
            footer
        }
        .frame(width: 360)
        .frame(minHeight: 320, maxHeight: 560)
        .task { store.refresh() }
    }

    private var header: some View {
        HStack {
            Text(Formatters.longWeekday(Date()).capitalizedFirst)
                .font(.headline)
            Spacer()
            Button { store.refresh() } label: {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(.borderless)
            .help("Atualizar")
            .accessibilityLabel("Atualizar")

            SettingsLink {
                Image(systemName: "gearshape")
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Configurações")
        }
        .padding(12)
    }

    private var todayTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if store.token.isEmpty {
                    setupBanner
                } else if store.backendDown {
                    banner(text: store.error ?? "Servidor indisponível.", systemImage: "exclamationmark.triangle.fill", color: .orange)
                } else if let error = store.error {
                    banner(text: error, systemImage: "info.circle.fill", color: .red)
                }
                AgendaSection()
                Divider()
                TasksSection()
            }
            .padding(12)
        }
    }

    private var setupBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "hand.wave.fill").foregroundStyle(Color.accentColor)
                Text("Bem-vindo ao Mug ☕").font(.callout).bold()
            }
            Text("Configure o endereço e o token do backend pra começar. Se você rodou o setup.sh, é só conferir.")
                .font(.callout)
                .foregroundStyle(.secondary)
            SettingsLink {
                Label("Abrir Configurações", systemImage: "gearshape")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
    }

    private func banner(text: String, systemImage: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: systemImage).foregroundStyle(color)
            Text(text).font(.callout)
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
    }

    private var footer: some View {
        HStack {
            Spacer()
            Button("Sair") { NSApp.terminate(nil) }
                .buttonStyle(.borderless)
                .font(.callout)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}

extension String {
    /// Primeira letra maiúscula, preservando o resto (para a data por extenso).
    var capitalizedFirst: String {
        guard let first else { return self }
        return first.uppercased() + dropFirst()
    }
}
