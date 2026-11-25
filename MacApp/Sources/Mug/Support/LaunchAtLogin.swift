import ServiceManagement

/// Abstração sobre `SMAppService.mainApp`. Só funciona quando o app está
/// empacotado como `.app`; fora disso, lançar/remover falha e devolvemos o erro.
enum LaunchAtLogin {
    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    /// Retorna nil em caso de sucesso ou uma mensagem de erro amigável.
    static func set(_ enabled: Bool) -> String? {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            return nil
        } catch {
            return "Só funciona com o app empacotado como .app. (\(error.localizedDescription))"
        }
    }
}
