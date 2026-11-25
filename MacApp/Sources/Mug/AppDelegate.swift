import AppKit
import KeyboardShortcuts

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // App "de verdade": aparece no Dock e tem janela principal, além do
        // atalho na barra de menus.
        NSApp.setActivationPolicy(.regular)

        // Atalho global da captura rápida.
        KeyboardShortcuts.onKeyUp(for: .quickCapture) {
            MainActor.assumeIsolated {
                QuickCapturePanel.shared.toggle()
            }
        }

        // Carrega o dia e inicia a atualização periódica.
        AppStore.shared.refresh()
        AppStore.shared.startAutoRefresh()

        // Abre a janela principal no lançamento.
        MainWindowController.shared.show()
    }

    // Reabre a janela principal ao clicar no ícone do Dock.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            MainWindowController.shared.show()
        }
        return true
    }
}
