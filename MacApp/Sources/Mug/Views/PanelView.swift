import SwiftUI

struct PanelView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.openWindow) private var openWindow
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
        .tint(.mugTeal)
        .task { store.refresh() }
    }

    private var header: some View {
        HStack(spacing: 9) {
            Image(nsImage: MugIcon.image(level: store.mugLevel, steam: false))
                .resizable().frame(width: 22, height: 22)
                .foregroundStyle(Color.coffee)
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
        VStack(spacing: 0) {
            DayNavigator()
                .padding(.vertical, 6)

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    StatusBanner()
                    Card(padding: 12) { AgendaSection() }
                    Card(padding: 12) { TasksSection() }
                }
                .padding(12)
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 12) {
            Button {
                openWindow(id: "main")
                NSApp.activate(ignoringOtherApps: true)
            } label: {
                Label("Abrir janela", systemImage: "macwindow")
            }
            .buttonStyle(.borderless)
            .font(.callout)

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
