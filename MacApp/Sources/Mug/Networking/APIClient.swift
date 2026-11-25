import Foundation
import MugKit

/// Erros de rede mapeados para mensagens em pt-BR.
enum APIError: LocalizedError, Equatable {
    case invalidURL
    case noConnection
    case unauthorized
    case aiUnavailable
    case server(String)
    case decoding

    var errorDescription: String? {
        switch self {
        case .invalidURL:    return "Endereço do servidor inválido."
        case .noConnection:  return "Sem conexão com o servidor da Mug."
        case .unauthorized:  return "Não autorizado — confira o token nas configurações."
        case .aiUnavailable: return "Configure a ANTHROPIC_API_KEY no backend para usar o chat."
        case .server(let m): return m.isEmpty ? "Erro no servidor." : m
        case .decoding:      return "Resposta inesperada do servidor."
        }
    }
}

/// Cliente de rede tipado para o backend da Mug.
actor APIClient {
    private var baseURL: URL
    private var token: String
    private let session: URLSession
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(baseURL: URL, token: String) {
        self.baseURL = baseURL
        self.token = token
        self.session = URLSession(configuration: .ephemeral)
        self.encoder = JSONEncoder()
        self.encoder.dateEncodingStrategy = .iso8601
        self.decoder = JSONDecoder()
        self.decoder.dateDecodingStrategy = .iso8601
    }

    func configure(baseURL: URL, token: String) {
        self.baseURL = baseURL
        self.token = token
    }

    // MARK: - Endpoints

    func health() async throws -> Bool {
        let (status, _) = try await raw(method: "GET", path: "/health", authed: false, body: Optional<Int>.none)
        return status == 200
    }

    func today(start: Date, end: Date) async throws -> TodaySummaryDTO {
        try await get("/api/today", query: ["start": iso(start), "end": iso(end)])
    }

    func tasks(includeDone: Bool) async throws -> [TaskDTO] {
        try await get("/api/tasks", query: ["includeDone": includeDone ? "true" : "false"])
    }

    func createTask(_ task: TaskDTO) async throws -> TaskDTO {
        try await send(method: "POST", path: "/api/tasks", body: task)
    }

    func patchTask(id: UUID, _ patch: TaskPatch) async throws -> TaskDTO {
        try await send(method: "PATCH", path: "/api/tasks/\(id.uuidString)", body: patch)
    }

    func deleteTask(id: UUID) async throws {
        _ = try await raw(method: "DELETE", path: "/api/tasks/\(id.uuidString)", authed: true, body: Optional<Int>.none)
    }

    func events(start: Date, end: Date) async throws -> [EventDTO] {
        try await get("/api/events", query: ["start": iso(start), "end": iso(end)])
    }

    func capture(_ request: CaptureRequest) async throws -> CaptureResponse {
        try await send(method: "POST", path: "/api/capture", body: request)
    }

    func chat(_ request: ChatRequest) async throws -> ChatResponse {
        try await send(method: "POST", path: "/api/chat", body: request)
    }

    // MARK: - Núcleo

    private func get<Out: Decodable>(_ path: String, query: [String: String]) async throws -> Out {
        let (status, data) = try await raw(method: "GET", path: path, query: query, authed: true, body: Optional<Int>.none)
        try check(status, data)
        return try decode(data)
    }

    private func send<In: Encodable, Out: Decodable>(method: String, path: String, body: In) async throws -> Out {
        let (status, data) = try await raw(method: method, path: path, authed: true, body: body)
        try check(status, data)
        return try decode(data)
    }

    private func decode<Out: Decodable>(_ data: Data) throws -> Out {
        do { return try decoder.decode(Out.self, from: data) }
        catch { throw APIError.decoding }
    }

    private func check(_ status: Int, _ data: Data) throws {
        switch status {
        case 200...299: return
        case 401:       throw APIError.unauthorized
        case 503:       throw APIError.aiUnavailable
        default:        throw APIError.server(Self.reason(from: data))
        }
    }

    /// Executa a requisição crua e devolve (statusCode, data).
    private func raw<In: Encodable>(
        method: String,
        path: String,
        query: [String: String] = [:],
        authed: Bool,
        body: In?
    ) async throws -> (Int, Data) {
        guard var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false) else {
            throw APIError.invalidURL
        }
        if !query.isEmpty {
            components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        guard let url = components.url else { throw APIError.invalidURL }

        var request = URLRequest(url: url)
        request.httpMethod = method
        if authed {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try encoder.encode(body)
        }

        do {
            let (data, response) = try await session.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            return (status, data)
        } catch {
            throw APIError.noConnection
        }
    }

    private static func reason(from data: Data) -> String {
        struct VaporError: Decodable { let reason: String? }
        if let decoded = try? JSONDecoder().decode(VaporError.self, from: data), let reason = decoded.reason {
            return reason
        }
        return ""
    }

    private func iso(_ date: Date) -> String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f.string(from: date)
    }
}
