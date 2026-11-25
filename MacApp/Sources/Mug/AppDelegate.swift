import AppKit
import KeyboardShortcuts

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    // Usamos willFinishLaunching (e não didFinishLaunching) porque, com o
    // @NSApplicationDelegateAdaptor do SwiftUI, o didFinishLaunching às vezes
    // não é chamado — o adaptor é instalado tarde demais. O willFinishLaunching
    // é confiável para registrar o atalho global e iniciar as atualizações.
    func applicationWillFinishLaunching(_ notification: Notification) {
        KeyboardShortcuts.onKeyUp(for: .quickCapture) {
            MainActor.assumeIsolated {
                QuickCapturePanel.shared.toggle()
            }
        }

        AppStore.shared.refresh()
        AppStore.shared.startAutoRefresh()
    }

    // Reabre a janela principal ao clicar no ícone do Dock sem janelas visíveis.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        true
    }
}
