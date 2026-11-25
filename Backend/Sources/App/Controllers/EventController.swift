import Vapor
import Fluent
import MugKit

struct EventController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let events = routes.grouped("events")
        events.get(use: index)
        events.post(use: create)
        events.patch(":id", use: update)
        events.delete(":id", use: delete)
    }

    /// GET /api/events?start=ISO&end=ISO — eventos que sobrepõem o intervalo.
    func index(_ req: Request) async throws -> [EventDTO] {
        let range = try req.dateRange()
        let items = try await Self.overlapping(range.start, range.end, on: req.db)
        return items.map { $0.toDTO() }
    }

    /// Eventos cujo intervalo sobrepõe `[start, end)`, ordenados por início.
    static func overlapping(_ start: Date, _ end: Date, on db: any Database) async throws -> [Event] {
        try await Event.query(on: db)
            .filter(\.$startsAt < end)
            .filter(\.$endsAt > start)
            .sort(\.$startsAt, .ascending)
            .all()
    }

    /// POST /api/events
    func create(_ req: Request) async throws -> Response {
        let dto = try req.content.decode(EventDTO.self)
        try Validate.interval(start: dto.startsAt, end: dto.endsAt)
        let model = Event(
            title: try Validate.title(dto.title),
            startsAt: dto.startsAt,
            endsAt: dto.endsAt,
            location: dto.location,
            meetingURL: dto.meetingURL,
            notes: dto.notes
        )
        try await model.save(on: req.db)
        let response = Response(status: .created)
        try response.content.encode(model.toDTO())
        return response
    }

    /// PATCH /api/events/:id
    func update(_ req: Request) async throws -> EventDTO {
        let id = try req.parameters.require("id", as: UUID.self)
        guard let model = try await Event.find(id, on: req.db) else {
            throw Abort(.notFound, reason: "Compromisso não encontrado.")
        }
        let patch = try req.content.decode(EventPatch.self)

        if let title = patch.title { model.title = try Validate.title(title) }
        if let startsAt = patch.startsAt { model.startsAt = startsAt }
        if let endsAt = patch.endsAt { model.endsAt = endsAt }
        if let location = patch.location { model.location = location }
        if let meetingURL = patch.meetingURL { model.meetingURL = meetingURL.absoluteString }
        if let notes = patch.notes { model.notes = notes }

        try Validate.interval(start: model.startsAt, end: model.endsAt)
        try await model.save(on: req.db)
        return model.toDTO()
    }

    /// DELETE /api/events/:id
    func delete(_ req: Request) async throws -> HTTPStatus {
        let id = try req.parameters.require("id", as: UUID.self)
        guard let model = try await Event.find(id, on: req.db) else {
            throw Abort(.notFound, reason: "Compromisso não encontrado.")
        }
        try await model.delete(on: req.db)
        return .noContent
    }
}
