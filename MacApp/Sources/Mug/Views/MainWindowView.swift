import SwiftUI

/// Janela principal do app: tudo que o popover da barra tem, com mais espaço.
struct MainWindowView: View {
    @Environment(AppStore.self) private var store
    @State private var tab: Tab = .today

    private enum Tab: Hashable { case today, chat }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            TabView(selection: $tab) {
                todayView
                    .tabItem { Label("Hoje", systemImage: "checklist") }
                    .tag(Tab.today)
                ChatView()
                    .tabItem { Label("Chat", systemImage: "bubble.left.and.bubble.right") }
                    .tag(Tab.chat)
            }
            .padding(.top, 6)
        }
        .frame(minWidth: 460, idealWidth: 520, minHeight: 540, idealHeight: 640)
        .task { store.refresh() }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(nsImage: MugIcon.image(level: store.mugLevel, steam: false))
                .resizable().frame(width: 22, height: 22)
                .foregroundStyle(.primary)
            Text(Formatters.longWeekday(Date()).capitalizedFirst)
                .font(.title3).bold()
            Spacer()
            Button { store.refresh() } label: {
                Image(systemName: "arrow.clockwise")
            }
            .help("Atualizar")
            .accessibilityLabel("Atualizar")

            SettingsLink {
                Image(systemName: "gearshape")
            }
            .accessibilityLabel("Configurações")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var todayView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                StatusBanner()
                AgendaSection()
                Divider()
                TasksSection()
            }
            .padding(16)
        }
    }
}
