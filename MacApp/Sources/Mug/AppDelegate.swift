import AppKit
import KeyboardShortcuts

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Sem ícone no Dock — vive só na barra de menus.
        NSApp.setActivationPolicy(.accessory)

        // Atalho global da captura rápida.
        KeyboardShortcuts.onKeyUp(for: .quickCapture) {
            MainActor.assumeIsolated {
                QuickCapturePanel.shared.toggle()
            }
        }

        // Carrega o dia e inicia a atualização periódica.
        AppStore.shared.refresh()
        AppStore.shared.startAutoRefresh()
    }
}
