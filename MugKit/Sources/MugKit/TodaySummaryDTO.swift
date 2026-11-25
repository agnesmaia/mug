import Foundation

/// Resumo do dia: tarefas relevantes e compromissos de hoje.
public struct TodaySummaryDTO: Codable, Sendable, Hashable {
    public var tasks: [TaskDTO]        // ver regra de seleção no backend
    public var events: [EventDTO]      // ordenados por startsAt
    public var pendingCount: Int

    public init(
        tasks: [TaskDTO] = [],
        events: [EventDTO] = [],
        pendingCount: Int = 0
    ) {
        self.tasks = tasks
        self.events = events
        self.pendingCount = pendingCount
    }
}
