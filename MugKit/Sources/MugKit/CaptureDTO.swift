import Foundation

/// Pedido de captura rápida em linguagem natural.
public struct CaptureRequest: Codable, Sendable, Hashable {
    public var text: String
    public var timeZone: String   // ex.: "America/Sao_Paulo"
    public var now: Date

    public init(text: String, timeZone: String, now: Date) {
        self.text = text
        self.timeZone = timeZone
        self.now = now
    }
}

/// Resposta da captura rápida: o item criado (tarefa ou compromisso).
public struct CaptureResponse: Codable, Sendable, Hashable {
    public enum Kind: String, Codable, Sendable {
        case task
        case event
    }

    public var kind: Kind
    public var task: TaskDTO?
    public var event: EventDTO?

    public init(kind: Kind, task: TaskDTO? = nil, event: EventDTO? = nil) {
        self.kind = kind
        self.task = task
        self.event = event
    }
}
