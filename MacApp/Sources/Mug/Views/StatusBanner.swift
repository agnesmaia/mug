import SwiftUI

/// Banner de estado (boas-vindas/sem token, servidor fora, erro) compartilhado
/// pela janela principal e pelo popover da barra de menus. Não renderiza nada
/// quando está tudo certo.
struct StatusBanner: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        if store.token.isEmpty {
            setupBanner
        } else if store.backendDown {
            banner(text: store.error ?? "Servidor indisponível.", systemImage: "exclamationmark.triangle.fill", color: .orange)
        } else if let error = store.error {
            banner(text: error, systemImage: "info.circle.fill", color: .red)
        }
    }

    private var setupBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "hand.wave.fill").foregroundStyle(Color.accentColor)
                Text("Bem-vindo ao Mug ☕").font(.callout).bold()
            }
            Text("Configure o endereço e o token do backend pra começar. Se você rodou o setup.sh, é só conferir.")
                .font(.callout)
                .foregroundStyle(.secondary)
            SettingsLink {
                Label("Abrir Configurações", systemImage: "gearshape")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
    }

    private func banner(text: String, systemImage: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: systemImage).foregroundStyle(color)
            Text(text).font(.callout)
            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
    }
}
