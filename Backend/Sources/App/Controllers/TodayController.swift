import Vapor
import Fluent
import MugKit

struct TodayController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        routes.get("today", use: today)
    }

    /// GET /api/today?start=ISO&end=ISO
    ///
    /// Tarefas do dia, dado o intervalo local `[start, end)` enviado pelo cliente:
    /// - tarefas não feitas com `dueDate < end` (inclui atrasadas) ou sem prazo;
    /// - mais tarefas feitas com `completedAt` em `[start, end)`.
    func today(_ req: Request) async throws -> TodaySummaryDTO {
        let (start, end) = try req.dateRange()

        // Candidatas não feitas (filtramos o prazo em memória para lidar com nil).
        let notDoneAll = try await TaskItem.query(on: req.db)
            .filter(\.$isDone == false)
            .all()
        let notDone = notDoneAll.filter { task in
            guard let due = task.dueDate else { return true } // sem prazo entra sempre
            return due < end
        }

        // Feitas hoje.
        let doneToday = try await TaskItem.query(on: req.db)
            .filter(\.$isDone == true)
            .filter(\.$completedAt >= start)
            .filter(\.$completedAt < end)
            .sort(\.$completedAt, .ascending)
            .all()

        let sortedNotDone = notDone.sorted { Self.ordersBefore($0, $1, dayStart: start) }

        let tasks = (sortedNotDone + doneToday).map { $0.toDTO() }
        let events = try await EventController.overlapping(start, end, on: req.db).map { $0.toDTO() }

        return TodaySummaryDTO(tasks: tasks, events: events, pendingCount: sortedNotDone.count)
    }

    /// Ordenação das tarefas não feitas:
    /// atrasadas → prioridade (high, normal, low) → dueDate → createdAt.
    static func ordersBefore(_ a: TaskItem, _ b: TaskItem, dayStart: Date) -> Bool {
        let aOverdue = isOverdue(a, dayStart: dayStart)
        let bOverdue = isOverdue(b, dayStart: dayStart)
        if aOverdue != bOverdue { return aOverdue }

        if a.priorityValue != b.priorityValue {
            return priorityRank(a.priorityValue) < priorityRank(b.priorityValue)
        }

        switch (a.dueDate, b.dueDate) {
        case let (x?, y?) where x != y: return x < y
        case (nil, _?): return false   // sem prazo vem depois de quem tem prazo
        case (_?, nil): return true
        default: break
        }

        return (a.createdAt ?? .distantPast) < (b.createdAt ?? .distantPast)
    }

    private static func isOverdue(_ task: TaskItem, dayStart: Date) -> Bool {
        guard let due = task.dueDate else { return false }
        return due < dayStart
    }

    private static func priorityRank(_ p: TaskPriority) -> Int {
        switch p {
        case .high: return 0
        case .normal: return 1
        case .low: return 2
        }
    }
}
