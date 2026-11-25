import Fluent
import Foundation
import MugKit

/// Modelo Fluent de uma tarefa.
///
/// `@unchecked Sendable`: os modelos Fluent são classes mutáveis cujos property
/// wrappers não são `Sendable`. Cada instância é usada apenas dentro do escopo
/// de uma única `Request` e nunca compartilhada entre tasks concorrentes.
final class TaskItem: Model, @unchecked Sendable {
    static let schema = "tasks"

    @ID(key: .id) var id: UUID?
    @Field(key: "title") var title: String
    @OptionalField(key: "notes") var notes: String?
    @OptionalField(key: "due_date") var dueDate: Date?
    @Field(key: "priority") var priority: String
    @Field(key: "is_done") var isDone: Bool
    @OptionalField(key: "completed_at") var completedAt: Date?
    @Timestamp(key: "created_at", on: .create) var createdAt: Date?
    @Timestamp(key: "updated_at", on: .update) var updatedAt: Date?

    init() {}

    init(
        id: UUID? = nil,
        title: String,
        notes: String? = nil,
        dueDate: Date? = nil,
        priority: TaskPriority = .normal,
        isDone: Bool = false,
        completedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.dueDate = dueDate
        self.priority = priority.rawValue
        self.isDone = isDone
        self.completedAt = completedAt
    }

    var priorityValue: TaskPriority {
        get { TaskPriority(rawValue: priority) ?? .normal }
        set { priority = newValue.rawValue }
    }

    func toDTO() -> TaskDTO {
        TaskDTO(
            id: id,
            title: title,
            notes: notes,
            dueDate: dueDate,
            priority: priorityValue,
            isDone: isDone,
            completedAt: completedAt,
            createdAt: createdAt
        )
    }
}
