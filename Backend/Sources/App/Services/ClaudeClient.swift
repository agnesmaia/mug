import Vapor
import Foundation

// MARK: - JSON dinâmico

/// Valor JSON arbitrário, usado para os `input`/`input_schema` das tools.
/// Conformâncias de literal deixam a construção de schemas legível.
indirect enum JSONValue: Codable, Sendable, Hashable {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let b = try? container.decode(Bool.self) {
            self = .bool(b)
        } else if let n = try? container.decode(Double.self) {
            self = .number(n)
        } else if let s = try? container.decode(String.self) {
            self = .string(s)
        } else if let a = try? container.decode([JSONValue].self) {
            self = .array(a)
        } else if let o = try? container.decode([String: JSONValue].self) {
            self = .object(o)
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "JSON inválido.")
        }
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .null: try container.encodeNil()
        case .bool(let b): try container.encode(b)
        case .number(let n): try container.encode(n)
        case .string(let s): try container.encode(s)
        case .array(let a): try container.encode(a)
        case .object(let o): try container.encode(o)
        }
    }
}

extension JSONValue: ExpressibleByNilLiteral, ExpressibleByBooleanLiteral, ExpressibleByIntegerLiteral,
                     ExpressibleByFloatLiteral, ExpressibleByStringLiteral,
                     ExpressibleByArrayLiteral, ExpressibleByDictionaryLiteral {
    init(nilLiteral: ()) { self = .null }
    init(booleanLiteral value: Bool) { self = .bool(value) }
    init(integerLiteral value: Int) { self = .number(Double(value)) }
    init(floatLiteral value: Double) { self = .number(value) }
    init(stringLiteral value: String) { self = .string(value) }
    init(arrayLiteral elements: JSONValue...) { self = .array(elements) }
    init(dictionaryLiteral elements: (String, JSONValue)...) {
        self = .object(Dictionary(uniqueKeysWithValues: elements))
    }
}

// MARK: - Blocos de conteúdo das mensagens

enum ContentBlock: Codable, Sendable {
    case text(String)
    case toolUse(id: String, name: String, input: JSONValue)
    case toolResult(toolUseId: String, content: String, isError: Bool)

    enum CodingKeys: String, CodingKey {
        case type, text, id, name, input, tool_use_id, content, is_error
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let type = try c.decode(String.self, forKey: .type)
        switch type {
        case "text":
            self = .text((try? c.decode(String.self, forKey: .text)) ?? "")
        case "tool_use":
            self = .toolUse(
                id: try c.decode(String.self, forKey: .id),
                name: try c.decode(String.self, forKey: .name),
                input: (try? c.decode(JSONValue.self, forKey: .input)) ?? .object([:])
            )
        case "tool_result":
            self = .toolResult(
                toolUseId: try c.decode(String.self, forKey: .tool_use_id),
                content: (try? c.decode(String.self, forKey: .content)) ?? "",
                isError: (try? c.decode(Bool.self, forKey: .is_error)) ?? false
            )
        default:
            self = .text((try? c.decode(String.self, forKey: .text)) ?? "")
        }
    }

    func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .text(let t):
            try c.encode("text", forKey: .type)
            try c.encode(t, forKey: .text)
        case .toolUse(let id, let name, let input):
            try c.encode("tool_use", forKey: .type)
            try c.encode(id, forKey: .id)
            try c.encode(name, forKey: .name)
            try c.encode(input, forKey: .input)
        case .toolResult(let toolUseId, let content, let isError):
            try c.encode("tool_result", forKey: .type)
            try c.encode(toolUseId, forKey: .tool_use_id)
            try c.encode(content, forKey: .content)
            if isError { try c.encode(true, forKey: .is_error) }
        }
    }
}

// MARK: - Request / Response da Messages API

struct ClaudeMessage: Codable, Sendable {
    var role: String            // "user" | "assistant"
    var content: [ContentBlock]
}

struct ClaudeTool: Codable, Sendable {
    var name: String
    var description: String
    var input_schema: JSONValue
}

struct ClaudeToolChoice: Codable, Sendable {
    var type: String            // "auto" | "tool"
    var name: String?
}

struct ClaudeRequest: Content {
    var model: String
    var max_tokens: Int
    var system: String?
    var messages: [ClaudeMessage]
    var tools: [ClaudeTool]?
    var tool_choice: ClaudeToolChoice?
}

struct ClaudeResponse: Content {
    var content: [ContentBlock]
    var stop_reason: String?

    /// Primeiro bloco `tool_use` com o nome dado, se houver.
    func firstToolUse(named name: String) -> (id: String, input: JSONValue)? {
        for block in content {
            if case let .toolUse(id, toolName, input) = block, toolName == name {
                return (id, input)
            }
        }
        return nil
    }

    /// Texto concatenado de todos os blocos de texto.
    var joinedText: String {
        content.compactMap { if case let .text(t) = $0 { return t } else { return nil } }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - Cliente

/// Abstração sobre a Messages API para permitir mock nos testes.
protocol ClaudeClienting: Sendable {
    func send(_ request: ClaudeRequest) async throws -> ClaudeResponse
}

/// Implementação real usando o `Client` do Vapor.
///
/// `@unchecked Sendable`: a instância é criada e consumida dentro do escopo de
/// uma única `Request`; o `Client` subjacente não é compartilhado entre tasks.
struct LiveClaudeClient: ClaudeClienting, @unchecked Sendable {
    let client: any Client
    let apiKey: String
    let model: String
    let logger: Logger

    func send(_ request: ClaudeRequest) async throws -> ClaudeResponse {
        var headers = HTTPHeaders()
        headers.add(name: "x-api-key", value: apiKey)
        headers.add(name: "anthropic-version", value: "2023-06-01")
        headers.contentType = .json

        let response = try await client.post("https://api.anthropic.com/v1/messages", headers: headers) { out in
            try out.content.encode(request)
        }

        guard response.status == .ok else {
            let body = response.body.map { String(buffer: $0) } ?? "<sem corpo>"
            // Nunca logamos a chave — apenas status e corpo de erro da API.
            logger.error("Erro da API Claude: status=\(response.status.code) body=\(body)")
            throw Abort(.serviceUnavailable, reason: "A IA respondeu com erro.")
        }

        do {
            return try response.content.decode(ClaudeResponse.self)
        } catch {
            logger.error("Falha ao decodificar resposta da Claude: \(error)")
            throw Abort(.serviceUnavailable, reason: "Resposta inesperada da IA.")
        }
    }
}

/// Resolve o cliente Claude (mock de teste tem prioridade; senão, cliente real).
enum ClaudeProvider {
    static func client(for req: Request) -> (any ClaudeClienting)? {
        if let override = req.application.storage[ClaudeOverrideKey.self] {
            return override
        }
        guard let config = req.application.storage[ClaudeConfigKey.self],
              let key = config.apiKey, !key.isEmpty else {
            return nil
        }
        return LiveClaudeClient(client: req.client, apiKey: key, model: config.model, logger: req.logger)
    }

    static func model(for req: Request) -> String {
        req.application.storage[ClaudeConfigKey.self]?.model ?? "claude-sonnet-5-5"
    }
}
