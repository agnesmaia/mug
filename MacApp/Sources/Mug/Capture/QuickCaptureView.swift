import SwiftUI

/// Conteúdo SwiftUI do painel de captura rápida.
struct QuickCaptureView: View {
    var onClose: () -> Void

    @State private var text = ""
    @State private var confirmation: String?
    @State private var sending = false
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(nsImage: MugIcon.image(level: 2, steam: false))
                .resizable()
                .frame(width: 22, height: 22)
                .foregroundStyle(.secondary)

            if let confirmation {
                Text(confirmation)
                    .font(.title3)
                    .lineLimit(2)
                Spacer(minLength: 0)
            } else {
                TextField("Ex.: ligar pro dentista sexta 15h", text: $text)
                    .textFieldStyle(.plain)
                    .font(.title3)
                    .focused($focused)
                    .onSubmit(submit)
                    .disabled(sending)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .frame(width: 460)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.quaternary))
        .onAppear { focused = true }
        .onExitCommand(perform: onClose)
    }

    private func submit() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !sending else { return }
        sending = true
        Task {
            let message = await AppStore.shared.capture(text: trimmed)
            confirmation = message
            try? await Task.sleep(for: .seconds(1.5))
            onClose()
        }
    }
}
