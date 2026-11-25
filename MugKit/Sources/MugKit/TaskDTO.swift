import Foundation

/// Prioridade de uma tarefa.
public enum TaskPriority: String, Codable, Sendable, CaseIterable {
    case low
    case normal
    case high
}

/// Representação de uma tarefa trafegada entre app e backend.
public struct TaskDTO: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID?
    public var title: String
    public var notes: String?
    public var dueDate: Date?          // nil = sem prazo
    public var priority: TaskPriority  // padrão .normal
    public var isDone: Bool
    public var completedAt: Date?
    public var createdAt: Date?

    public init(
        id: UUID? = nil,
        title: String,
        notes: String? = nil,
        dueDate: Date? = nil,
        priority: TaskPriority = .normal,
        isDone: Bool = false,
        completedAt: Date? = nil,
        createdAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.dueDate = dueDate
        self.priority = priority
        self.isDone = isDone
        self.completedAt = completedAt
        self.createdAt = createdAt
    }
}

/// Atualização parcial de uma tarefa (todos os campos opcionais).
///
/// Observação: com `Codable` padrão não é possível distinguir "campo ausente"
/// de "campo presente com `null`"; portanto este patch não limpa `dueDate`.
/// Para v1 isso é suficiente (o app alterna `isDone` e ajusta prioridade/título).
public struct TaskPatch: Codable, Sendable, Hashable {
    public var title: String?
    public var notes: String?
    public var dueDate: Date?
    public var priority: TaskPriority?
    public var isDone: Bool?

    public init(
        title: String? = nil,
        notes: String? = nil,
        dueDate: Date? = nil,
        priority: TaskPriority? = nil,
        isDone: Bool? = nil
    ) {
        self.title = title
        self.notes = notes
        self.dueDate = dueDate
        self.priority = priority
        self.isDone = isDone
    }
}
