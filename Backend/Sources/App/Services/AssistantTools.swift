import Vapor
import Fluent
import Foundation
import MugKit

/// Resultado da execução de uma tool.
struct ToolOutcome {
    var result: String      // JSON ou texto devolvido como tool_result
    var isWrite: Bool       // true se alterou dados
    var isError: Bool
}

/// Definições e execução das tools usadas por captura e chat.
enum AssistantTools {

    // MARK: - Tool de captura

    static var saveItemTool: ClaudeTool {
        ClaudeTool(
            name: "save_item",
            description: "Salva uma tarefa ou um compromisso a partir do texto do usuário.",
            input_schema: [
                "type": "object",
                "properties": [
                    "kind": ["type": "string", "enum": ["task", "event"]],
                    "title": ["type": "string", "description": "Título curto, sem a parte de data."],
                    "due_date": ["type": "string", "description": "ISO 8601 com fuso; prazo da tarefa."],
                    "priority": ["type": "string", "enum": ["low", "normal", "high"]],
                    "starts_at": ["type": "string", "description": "ISO 8601 com fuso; início do compromisso."],
                    "ends_at": ["type": "string", "description": "ISO 8601 com fuso; fim do compromisso."],
                    "location": ["type": "string"],
                ],
                "required": ["kind", "title"],
            ]
        )
    }

    // MARK: - Tools do chat

    static var chatTools: [ClaudeTool] {
        [
            ClaudeTool(name: "list_tasks", description: "Lista tarefas. include_done inclui as concluídas.",
                       input_schema: ["type": "object", "properties": ["include_done": ["type": "boolean"]]]),
            ClaudeTool(name: "list_events", description: "Lista compromissos que sobrepõem o intervalo [start, end).",
                       input_schema: ["type": "object",
                                      "properties": ["start": ["type": "string"], "end": ["type": "string"]],
                                      "required": ["start", "end"]]),
            ClaudeTool(name: "create_task", description: "Cria uma tarefa.",
                       input_schema: ["type": "object",
                                      "properties": ["title": ["type": "string"],
                                                     "due_date": ["type": "string"],
                                                     "priority": ["type": "string", "enum": ["low", "normal", "high"]],
                                                     "notes": ["type": "string"]],
                                      "required": ["title"]]),
            ClaudeTool(name: "update_task", description: "Atualiza uma tarefa pelo id.",
                       input_schema: ["type": "object",
                                      "properties": ["id": ["type": "string"],
                                                     "title": ["type": "string"],
                                                     "due_date": ["type": "string"],
                                                     "priority": ["type": "string", "enum": ["low", "normal", "high"]],
                                                     "is_done": ["type": "boolean"]],
                                      "required": ["id"]]),
            ClaudeTool(name: "delete_task", description: "Apaga uma tarefa pelo id.",
                       input_schema: ["type": "object", "properties": ["id": ["type": "string"]], "required": ["id"]]),
            ClaudeTool(name: "create_event", description: "Cria um compromisso.",
                       input_schema: ["type": "object",
                                      "properties": ["title": ["type": "string"],
                                                     "starts_at": ["type": "string"],
                                                     "ends_at": ["type": "string"],
                                                     "location": ["type": "string"],
                                                     "meeting_url": ["type": "string"]],
                                      "required": ["title", "starts_at", "ends_at"]]),
            ClaudeTool(name: "update_event", description: "Atualiza um compromisso pelo id.",
                       input_schema: ["type": "object",
                                      "properties": ["id": ["type": "string"],
                                                     "title": ["type": "string"],
                                                     "starts_at": ["type": "string"],
                                                     "ends_at": ["type": "string"],
                                                     "location": ["type": "string"]],
                                      "required": ["id"]]),
            ClaudeTool(name: "delete_event", description: "Apaga um compromisso pelo id.",
                       input_schema: ["type": "object", "properties": ["id": ["type": "string"]], "required": ["id"]]),
        ]
    }

    // MARK: - Execução

    static func execute(_ name: String, _ input: JSONValue, on db: any Database, timeZone: TimeZone) async -> ToolOutcome {
        do {
            switch name {
            case "list_tasks":   return try await listTasks(input, on: db)
            case "list_events":  return try await listEvents(input, on: db, timeZone: timeZone)
            case "create_task":  return try await createTask(input, on: db, timeZone: timeZone)
            case "update_task":  return try await updateTask(input, on: db, timeZone: timeZone)
            case "delete_task":  return try await deleteTask(input, on: db)
            case "create_event": return try await createEvent(input, on: db, timeZone: timeZone)
            case "update_event": return try await updateEvent(input, on: db, timeZone: timeZone)
            case "delete_event": return try await deleteEvent(input, on: db)
            default:
                return ToolOutcome(result: "Tool desconhecida: \(name)", isWrite: false, isError: true)
            }
        } catch {
            return ToolOutcome(result: "Erro: \(errorMessage(error))", isWrite: false, isError: true)
        }
    }

    // MARK: - Implementações

    private static func listTasks(_ input: JSONValue, on db: any Database) async throws -> ToolOutcome {
        let args = try decode(ListTasksArgs.self, from: input)
        let query = TaskItem.query(on: db)
        if args.include_done != true {
            query.filter(\.$isDone == false)
        }
        let tasks = try await query.sort(\.$createdAt, .ascending).all().map { $0.toDTO() }
        return ToolOutcome(result: try encodeJSON(tasks), isWrite: false, isError: false)
    }

    private static func listEvents(_ input: JSONValue, on db: any Database, timeZone: TimeZone) async throws -> ToolOutcome {
        let args = try decode(ListEventsArgs.self, from: input)
        guard let start = ISODate.parseFlexible(args.start, timeZone: timeZone),
              let end = ISODate.parseFlexible(args.end, timeZone: timeZone) else {
            return ToolOutcome(result: "Datas inválidas em start/end.", isWrite: false, isError: true)
        }
        let events = try await EventController.overlapping(start, end, on: db).map { $0.toDTO() }
        return ToolOutcome(result: try encodeJSON(events), isWrite: false, isError: false)
    }

    private static func createTask(_ input: JSONValue, on db: any Database, timeZone: TimeZone) async throws -> ToolOutcome {
        let args = try decode(CreateTaskArgs.self, from: input)
        let title = args.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else {
            return ToolOutcome(result: "Título vazio.", isWrite: false, isError: true)
        }
        let task = TaskItem(
            title: title,
            notes: args.notes,
            dueDate: args.due_date.flatMap { ISODate.parseFlexible($0, timeZone: timeZone) },
            priority: args.priority.flatMap(TaskPriority.init(rawValue:)) ?? .normal
        )
        try await task.save(on: db)
        return ToolOutcome(result: try encodeJSON(task.toDTO()), isWrite: true, isError: false)
    }

    private static func updateTask(_ input: JSONValue, on db: any Database, timeZone: TimeZone) async throws -> ToolOutcome {
        let args = try decode(UpdateTaskArgs.self, from: input)
        guard let id = UUID(uuidString: args.id),
              let task = try await TaskItem.find(id, on: db) else {
            return ToolOutcome(result: "Tarefa não encontrada.", isWrite: false, isError: true)
        }
        if let title = args.title { task.title = title }
        if let due = args.due_date, let date = ISODate.parseFlexible(due, timeZone: timeZone) { task.dueDate = date }
        if let priority = args.priority.flatMap(TaskPriority.init(rawValue:)) { task.priorityValue = priority }
        if let isDone = args.is_done {
            task.isDone = isDone
            task.completedAt = isDone ? Date() : nil
        }
        try await task.save(on: db)
        return ToolOutcome(result: try encodeJSON(task.toDTO()), isWrite: true, isError: false)
    }

    private static func deleteTask(_ input: JSONValue, on db: any Database) async throws -> ToolOutcome {
        let args = try decode(DeleteArgs.self, from: input)
        guard let id = UUID(uuidString: args.id),
              let task = try await TaskItem.find(id, on: db) else {
            return ToolOutcome(result: "Tarefa não encontrada.", isWrite: false, isError: true)
        }
        try await task.delete(on: db)
        return ToolOutcome(result: #"{"deleted":true}"#, isWrite: true, isError: false)
    }

    private static func createEvent(_ input: JSONValue, on db: any Database, timeZone: TimeZone) async throws -> ToolOutcome {
        let args = try decode(CreateEventArgs.self, from: input)
        let title = args.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty,
              let start = ISODate.parseFlexible(args.starts_at, timeZone: timeZone),
              let end = ISODate.parseFlexible(args.ends_at, timeZone: timeZone) else {
            return ToolOutcome(result: "Dados inválidos para o compromisso.", isWrite: false, isError: true)
        }
        guard end >= start else {
            return ToolOutcome(result: "O fim não pode ser antes do início.", isWrite: false, isError: true)
        }
        let event = Event(
            title: title,
            startsAt: start,
            endsAt: end,
            location: args.location,
            meetingURL: args.meeting_url.flatMap(URL.init(string:))
        )
        try await event.save(on: db)
        return ToolOutcome(result: try encodeJSON(event.toDTO()), isWrite: true, isError: false)
    }

    private static func updateEvent(_ input: JSONValue, on db: any Database, timeZone: TimeZone) async throws -> ToolOutcome {
        let args = try decode(UpdateEventArgs.self, from: input)
        guard let id = UUID(uuidString: args.id),
              let event = try await Event.find(id, on: db) else {
            return ToolOutcome(result: "Compromisso não encontrado.", isWrite: false, isError: true)
        }
        if let title = args.title { event.title = title }
        if let s = args.starts_at, let date = ISODate.parseFlexible(s, timeZone: timeZone) { event.startsAt = date }
        if let e = args.ends_at, let date = ISODate.parseFlexible(e, timeZone: timeZone) { event.endsAt = date }
        if let location = args.location { event.location = location }
        guard event.endsAt >= event.startsAt else {
            return ToolOutcome(result: "O fim não pode ser antes do início.", isWrite: false, isError: true)
        }
        try await event.save(on: db)
        return ToolOutcome(result: try encodeJSON(event.toDTO()), isWrite: true, isError: false)
    }

    private static func deleteEvent(_ input: JSONValue, on db: any Database) async throws -> ToolOutcome {
        let args = try decode(DeleteArgs.self, from: input)
        guard let id = UUID(uuidString: args.id),
              let event = try await Event.find(id, on: db) else {
            return ToolOutcome(result: "Compromisso não encontrado.", isWrite: false, isError: true)
        }
        try await event.delete(on: db)
        return ToolOutcome(result: #"{"deleted":true}"#, isWrite: true, isError: false)
    }

    // MARK: - Helpers

    private static func decode<T: Decodable>(_ type: T.Type, from input: JSONValue) throws -> T {
        let data = try JSONEncoder().encode(input)
        return try JSONDecoder().decode(T.self, from: data)
    }

    private static func encodeJSON<T: Encodable>(_ value: T) throws -> String {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(value)
        return String(decoding: data, as: UTF8.self)
    }

    private static func errorMessage(_ error: any Error) -> String {
        if let abort = error as? Abort { return abort.reason }
        return "\(error)"
    }

    // MARK: - Arg structs

    private struct ListTasksArgs: Decodable { var include_done: Bool? }
    private struct ListEventsArgs: Decodable { var start: String; var end: String }
    private struct CreateTaskArgs: Decodable { var title: String; var due_date: String?; var priority: String?; var notes: String? }
    private struct UpdateTaskArgs: Decodable { var id: String; var title: String?; var due_date: String?; var priority: String?; var is_done: Bool? }
    private struct DeleteArgs: Decodable { var id: String }
    private struct CreateEventArgs: Decodable { var title: String; var starts_at: String; var ends_at: String; var location: String?; var meeting_url: String? }
    private struct UpdateEventArgs: Decodable { var id: String; var title: String?; var starts_at: String?; var ends_at: String?; var location: String? }
}

// MARK: - System prompts (pt-BR)

enum SystemPrompts {
    private static func nowDescription(_ now: Date, _ tz: TimeZone) -> String {
        let human = DateFormatter()
        human.locale = Locale(identifier: "pt_BR")
        human.timeZone = tz
        human.dateFormat = "EEEE, d 'de' MMMM 'de' yyyy, HH:mm"

        let iso = ISO8601DateFormatter()
        iso.timeZone = tz
        iso.formatOptions = [.withInternetDateTime]

        return "Agora: \(human.string(from: now)) (ISO: \(iso.string(from: now))). Fuso do usuário: \(tz.identifier)."
    }

    static func capture(now: Date, tz: TimeZone) -> String {
        """
        Você converte um texto curto em português em uma tarefa ou um compromisso, \
        chamando a tool save_item.
        \(nowDescription(now, tz))

        Regras:
        - Horário específico + algo que acontece num momento ("reunião", "consulta", \
        "almoço com", "call") → kind = "event". Se a duração não for dita, use 1 hora.
        - Os demais casos → kind = "task".
        - Expressões como "sexta" significam a PRÓXIMA sexta-feira a partir de agora.
        - Datas (due_date, starts_at, ends_at) devem ser ISO 8601 COM fuso do usuário.
        - O título deve ser curto e NÃO conter a parte de data/hora.
        """
    }

    static func chat(now: Date, tz: TimeZone) -> String {
        """
        Você é a Mug, assistente pessoal do usuário: concisa, simpática e com leve bom \
        humor (sem exagerar nas piadas de café). Responda sempre em português do Brasil.
        \(nowDescription(now, tz))

        - Use as tools para consultar e alterar os dados reais; não invente tarefas nem \
        compromissos.
        - Ao criar/alterar/apagar algo, confirme em UMA frase o que você fez.
        - Datas passadas às tools devem ser ISO 8601 com o fuso do usuário.
        - Para "hoje", calcule o intervalo do dia local a partir de agora.
        """
    }
}
