import Vapor
import Fluent
import MugKit

struct TaskController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let tasks = routes.grouped("tasks")
        tasks.get(use: index)
        tasks.post(use: create)
        tasks.patch(":id", use: update)
        tasks.delete(":id", use: delete)
    }

    /// GET /api/tasks?includeDone=bool
    func index(_ req: Request) async throws -> [TaskDTO] {
        let includeDone = (try? req.query.get(Bool.self, at: "includeDone")) ?? false
        let query = TaskItem.query(on: req.db)
        if !includeDone {
            query.filter(\.$isDone == false)
        }
        let items = try await query.sort(\.$createdAt, .ascending).all()
        return items.map { $0.toDTO() }
    }

    /// POST /api/tasks
    func create(_ req: Request) async throws -> Response {
        let dto = try req.content.decode(TaskDTO.self)
        let model = TaskItem(
            title: try Validate.title(dto.title),
            notes: dto.notes,
            dueDate: dto.dueDate,
            priority: dto.priority,
            isDone: dto.isDone,
            completedAt: dto.isDone ? (dto.completedAt ?? Date()) : nil
        )
        try await model.save(on: req.db)
        let response = Response(status: .created)
        try response.content.encode(model.toDTO())
        return response
    }

    /// PATCH /api/tasks/:id
    func update(_ req: Request) async throws -> TaskDTO {
        let id = try req.parameters.require("id", as: UUID.self)
        guard let model = try await TaskItem.find(id, on: req.db) else {
            throw Abort(.notFound, reason: "Tarefa não encontrada.")
        }
        let patch = try req.content.decode(TaskPatch.self)

        if let title = patch.title { model.title = try Validate.title(title) }
        if let notes = patch.notes { model.notes = notes }
        if let dueDate = patch.dueDate { model.dueDate = dueDate }
        if let priority = patch.priority { model.priorityValue = priority }
        if let isDone = patch.isDone {
            model.isDone = isDone
            model.completedAt = isDone ? Date() : nil
        }

        try await model.save(on: req.db)
        return model.toDTO()
    }

    /// DELETE /api/tasks/:id
    func delete(_ req: Request) async throws -> HTTPStatus {
        let id = try req.parameters.require("id", as: UUID.self)
        guard let model = try await TaskItem.find(id, on: req.db) else {
            throw Abort(.notFound, reason: "Tarefa não encontrada.")
        }
        try await model.delete(on: req.db)
        return .noContent
    }
}
