import AppKit
import SwiftUI

/// Gerencia a janela principal como um `NSWindow` que hospeda a UI SwiftUI.
///
/// Fazemos isso em AppKit (em vez de um `WindowGroup`) porque, com um
/// `MenuBarExtra` presente, o SwiftUI não abre a janela do grupo de forma
/// confiável no lançamento. Assim temos controle total: abrir no início, ao
/// clicar no Dock e pelo botão "Abrir janela" do popover.
@MainActor
final class MainWindowController {
    static let shared = MainWindowController()

    private var window: NSWindow?

    /// Abre a janela principal (ou traz à frente, se já existir).
    func show() {
        if let window {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let hosting = NSHostingController(rootView: MainWindowView().environment(AppStore.shared))
        let window = NSWindow(contentViewController: hosting)
        window.title = "Mug"
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.setContentSize(NSSize(width: 520, height: 640))
        window.isReleasedWhenClosed = false // fechar só esconde; dá pra reabrir
        window.center()
        window.setFrameAutosaveName("MugMainWindow")

        self.window = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
