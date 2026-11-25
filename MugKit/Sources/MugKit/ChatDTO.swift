import Foundation

/// Uma mensagem do chat.
public struct ChatMessageDTO: Codable, Sendable, Hashable, Identifiable {
    public enum Role: String, Codable, Sendable {
        case user
        case assistant
    }

    public var id: UUID
    public var role: Role
    public var content: String

    public init(id: UUID = UUID(), role: Role, content: String) {
        self.id = id
        self.role = role
        self.content = content
    }
}

/// Pedido de chat: histórico de mensagens + contexto temporal.
public struct ChatRequest: Codable, Sendable, Hashable {
    public var messages: [ChatMessageDTO]
    public var timeZone: String
    public var now: Date

    public init(messages: [ChatMessageDTO], timeZone: String, now: Date) {
        self.messages = messages
        self.timeZone = timeZone
        self.now = now
    }
}

/// Resposta do chat.
public struct ChatResponse: Codable, Sendable, Hashable {
    public var reply: String
    public var didChangeData: Bool

    public init(reply: String, didChangeData: Bool) {
        self.reply = reply
        self.didChangeData = didChangeData
    }
}
