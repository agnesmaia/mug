import SwiftUI

@main
struct MugApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @State private var store = AppStore.shared

    var body: some Scene {
        // Janela principal — o SwiftUI a abre no lançamento (não depende do
        // delegate, cujo didFinishLaunching nem sempre é chamado via adaptor).
        WindowGroup(id: "main") {
            MainWindowView().environment(store)
        }
        .defaultSize(width: 520, height: 640)
        .windowResizability(.contentMinSize)

        // Atalho rápido na barra de menus.
        MenuBarExtra {
            PanelView().environment(store)
        } label: {
            MenuBarLabel().environment(store)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView().environment(store)
        }
    }
}

/// Rótulo do ícone na barra: caneca + texto conforme o estado do dia.
struct MenuBarLabel: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        // Sem TimelineView aqui: dentro de um MenuBarExtra ele provoca um loop
        // de layout do status item. O rótulo recomputa quando o store muda
        // (inclui a atualização periódica de 60s).
        let now = Date()
        HStack(spacing: 3) {
            Image(nsImage: MugIcon.image(level: store.mugLevel, steam: isSteaming(now)))
            if store.backendDown {
                Image(systemName: "exclamationmark.triangle.fill")
            } else if let text = trailingText(now) {
                Text(text)
            }
        }
    }

    private func minutesToNext(_ now: Date) -> Int? {
        guard let event = store.nextEvent else { return nil }
        return Int(event.startsAt.timeIntervalSince(now) / 60)
    }

    private func isSteaming(_ now: Date) -> Bool {
        guard let minutes = minutesToNext(now) else { return false }
        return minutes >= 0 && minutes <= 30
    }

    private func trailingText(_ now: Date) -> String? {
        if let event = store.nextEvent {
            let minutes = Int(event.startsAt.timeIntervalSince(now) / 60)
            if minutes >= 0 && minutes <= 30 {
                return Formatters.countdown(to: event.startsAt, from: now)
            }
            if minutes > 30 && minutes <= 60 {
                return Formatters.time(event.startsAt)
            }
        }
        if store.pendingCount > 0 {
            return "\(store.pendingCount)"
        }
        return nil
    }
}
