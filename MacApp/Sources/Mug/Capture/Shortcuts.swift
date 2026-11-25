import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    /// Atalho global da captura rápida (padrão ⌥Espaço).
    static let quickCapture = Self("quickCapture", default: .init(.space, modifiers: [.option]))
}
