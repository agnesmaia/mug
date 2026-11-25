import SwiftUI

/// Navegação por dia: ‹ [Hoje/Amanhã/data] › + botão "Hoje" quando aplicável.
struct DayNavigator: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        HStack(spacing: 6) {
            Button { store.goToPreviousDay() } label: {
                Image(systemName: "chevron.left")
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Dia anterior")

            Text(store.viewDateLabel)
                .font(.subheadline.weight(.semibold))
                .frame(minWidth: 150)
                .multilineTextAlignment(.center)

            Button { store.goToNextDay() } label: {
                Image(systemName: "chevron.right")
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Próximo dia")

            if !store.isViewingToday {
                Button("Hoje") { store.goToToday() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .tint(.mugTeal)
                    .padding(.leading, 4)
            }
        }
        .font(.body)
    }
}
