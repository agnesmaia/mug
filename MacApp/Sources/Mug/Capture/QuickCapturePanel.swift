import AppKit
import SwiftUI

/// Painel flutuante da captura rápida, aberto pelo atalho global.
@MainActor
final class QuickCapturePanel: NSObject, NSWindowDelegate {
    static let shared = QuickCapturePanel()
    private var panel: NSPanel?

    func toggle() {
        if panel != nil {
            close()
        } else {
            show()
        }
    }

    func show() {
        let view = QuickCaptureView(onClose: { [weak self] in self?.close() })
        let hosting = NSHostingView(rootView: view)

        let panel = KeyablePanel(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 64),
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isMovableByWindowBackground = true
        panel.contentView = hosting
        panel.delegate = self

        if let screen = NSScreen.main {
            let frame = screen.visibleFrame
            let origin = NSPoint(x: frame.midX - 230, y: frame.maxY - 160)
            panel.setFrameOrigin(origin)
        }

        self.panel = panel
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
    }

    func close() {
        panel?.orderOut(nil)
        panel = nil
    }

    // Fecha ao perder o foco.
    func windowDidResignKey(_ notification: Notification) {
        close()
    }
}

/// NSPanel que pode receber foco de teclado mesmo sendo borderless.
final class KeyablePanel: NSPanel {
    override var canBecomeKey: Bool { true }

    override func cancelOperation(_ sender: Any?) {
        orderOut(nil) // Esc
    }
}
