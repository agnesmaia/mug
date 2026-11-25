import Vapor
import Fluent
import Foundation
import MugKit

struct CaptureController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        routes.post("capture", use: capture)
    }

    /// POST /api/capture — transforma texto livre em tarefa ou compromisso.
    func capture(_ req: Request) async throws -> CaptureResponse {
        let capReq = try req.content.decode(CaptureRequest.self)
        let text = capReq.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            throw Abort(.badRequest, reason: "O texto da captura não pode ser vazio.")
        }
        let tz = TimeZone(identifier: capReq.timeZone) ?? .current

        // Sem IA → fallback: cria uma tarefa com o próprio texto.
        guard let claude = ClaudeProvider.client(for: req) else {
            return try await Self.fallbackTask(text: text, on: req.db)
        }

        do {
            let request = ClaudeRequest(
                model: ClaudeProvider.model(for: req),
                max_tokens: 1024,
                system: SystemPrompts.capture(now: capReq.now, tz: tz),
                messages: [ClaudeMessage(role: "user", content: [.text(text)])],
                tools: [AssistantTools.saveItemTool],
                tool_choice: ClaudeToolChoice(type: "tool", name: "save_item")
            )
            let response = try await claude.send(request)
            guard let use = response.firstToolUse(named: "save_item"),
                  let result = try await Self.build(from: use.input, timeZone: tz, on: req.db) else {
                return try await Self.fallbackTask(text: text, on: req.db)
            }
            return result
        } catch {
            req.logger.warning("Captura via IA falhou, usando fallback.")
            return try await Self.fallbackTask(text: text, on: req.db)
        }
    }

    /// Cria uma tarefa simples (fallback quando não há IA ou ela falha).
    private static func fallbackTask(text: String, on db: any Database) async throws -> CaptureResponse {
        let task = TaskItem(title: text)
        try await task.save(on: db)
        return CaptureResponse(kind: .task, task: task.toDTO())
    }

    /// Converte o `input` da tool save_item em um item salvo. Retorna nil se inválido.
    private static func build(from input: JSONValue, timeZone tz: TimeZone, on db: any Database) async throws -> CaptureResponse? {
        let data = try JSONEncoder().encode(input)
        guard let args = try? JSONDecoder().decode(SaveItemArgs.self, from: data) else { return nil }
        let title = args.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return nil }

        switch args.kind {
        case "event":
            guard let startString = args.starts_at,
                  let start = ISODate.parseFlexible(startString, timeZone: tz) else {
                return nil
            }
            let end: Date
            if let endString = args.ends_at, let parsed = ISODate.parseFlexible(endString, timeZone: tz) {
                end = parsed
            } else {
                end = start.addingTimeInterval(3600) // duração padrão 1h
            }
            guard end >= start else { return nil }
            let event = Event(title: title, startsAt: start, endsAt: end, location: args.location)
            try await event.save(on: db)
            return CaptureResponse(kind: .event, event: event.toDTO())

        case "task":
            let task = TaskItem(
                title: title,
                dueDate: args.due_date.flatMap { ISODate.parseFlexible($0, timeZone: tz) },
                priority: args.priority.flatMap(TaskPriority.init(rawValue:)) ?? .normal
            )
            try await task.save(on: db)
            return CaptureResponse(kind: .task, task: task.toDTO())

        default:
            return nil
        }
    }

    private struct SaveItemArgs: Decodable {
        var kind: String
        var title: String
        var due_date: String?
        var priority: String?
        var starts_at: String?
        var ends_at: String?
        var location: String?
    }
}
