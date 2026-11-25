import SwiftUI
import MugKit

struct ChatView: View {
    @Environment(AppStore.self) private var store
    @State private var input = ""

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        if store.chatMessages.isEmpty {
                            Text("Pergunte à Mug sobre o seu dia, ou peça pra criar tarefas e compromissos. ☕")
                                .font(.callout)
                                .foregroundStyle(.secondary)
                                .padding(.top, 8)
                        }
                        ForEach(store.chatMessages) { message in
                            ChatBubble(message: message).id(message.id)
                        }
                        if store.isChatThinking {
                            HStack(spacing: 6) {
                                ProgressView().controlSize(.small)
                                Text("pensando…")
                                    .font(.callout).italic()
                                    .foregroundStyle(.secondary)
                            }
                        }
                        if let chatError = store.chatError {
                            Text(chatError)
                                .font(.callout)
                                .foregroundStyle(.red)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                }
                .onChange(of: store.chatMessages.count) {
                    if let last = store.chatMessages.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }

            Divider()

            HStack(spacing: 8) {
                Button {
                    store.newChat()
                } label: {
                    Image(systemName: "square.and.pencil")
                }
                .buttonStyle(.borderless)
                .help("Nova conversa")

                TextField("Pergunte à Mug…", text: $input)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(send)

                Button(action: send) {
                    Image(systemName: "paperplane.fill")
                }
                .buttonStyle(.borderless)
                .disabled(store.isChatThinking || input.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(10)
        }
    }

    private func send() {
        let text = input
        input = ""
        store.sendChat(text)
    }
}

private struct ChatBubble: View {
    let message: ChatMessageDTO

    private var isUser: Bool { message.role == .user }

    var body: some View {
        HStack {
            if isUser { Spacer(minLength: 32) }
            Text(message.content)
                .padding(.horizontal, 11)
                .padding(.vertical, 8)
                .background(
                    isUser ? AnyShapeStyle(Color.mugTeal) : AnyShapeStyle(Color.primary.opacity(0.07)),
                    in: RoundedRectangle(cornerRadius: 13)
                )
                .foregroundStyle(isUser ? Color.white : Color.primary)
                .textSelection(.enabled)
            if !isUser { Spacer(minLength: 32) }
        }
    }
}
