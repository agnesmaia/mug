import SwiftUI

/// Paleta e componentes de estilo compartilhados — tema "café".
extension Color {
    /// Teal do ícone — cor de destaque/interação.
    static let mugTeal = Color(red: 0.26, green: 0.60, blue: 0.58)
    /// Café — usado em acentos quentes.
    static let coffee = Color(red: 0.42, green: 0.27, blue: 0.17)
    /// Fundo dos cards (sutilmente elevado).
    static let cardBackground = Color(nsColor: .controlBackgroundColor)
}

/// Container em "card" com cantos arredondados e borda fina.
struct Card<Content: View>: View {
    var padding: CGFloat = 14
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.cardBackground, in: RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
            )
    }
}

/// Cabeçalho de seção: ícone + título, com conteúdo opcional à direita.
struct SectionHeader<Trailing: View>: View {
    let title: String
    let systemImage: String
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.mugTeal)
            Text(title)
                .font(.subheadline.weight(.semibold))
            Spacer(minLength: 0)
            trailing
        }
    }
}

extension SectionHeader where Trailing == EmptyView {
    init(_ title: String, systemImage: String) {
        self.init(title: title, systemImage: systemImage) { EmptyView() }
    }
}
