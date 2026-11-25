import Vapor
import Fluent
import FluentSQLiteDriver

/// Erros de configuração que impedem o servidor de subir.
enum ConfigError: Error, CustomStringConvertible {
    case missingAPIToken

    var description: String {
        switch self {
        case .missingAPIToken:
            return "API_TOKEN não configurado. Defina-o no ambiente ou em Backend/.env antes de subir o servidor."
        }
    }
}

// MARK: - Chaves de armazenamento da aplicação

struct APITokenKey: StorageKey { typealias Value = String }
struct ClaudeConfigKey: StorageKey { typealias Value = ClaudeConfig }

/// Permite injetar um `ClaudeClienting` falso nos testes.
struct ClaudeOverrideKey: StorageKey { typealias Value = any ClaudeClienting }

/// Configuração da integração com a Claude.
struct ClaudeConfig: Sendable {
    var apiKey: String?
    var model: String
}

public func configure(_ app: Application) async throws {
    // JSON com datas em ISO 8601 (mesma estratégia do app).
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    ContentConfiguration.global.use(encoder: encoder, for: .json)
    ContentConfiguration.global.use(decoder: decoder, for: .json)

    // Banco SQLite.
    let dbPath = Environment.get("DATABASE_PATH") ?? "db.sqlite"
    if dbPath == ":memory:" {
        app.databases.use(.sqlite(.memory), as: .sqlite)
    } else {
        app.databases.use(.sqlite(.file(dbPath)), as: .sqlite)
    }

    app.migrations.add(CreateTaskItem())
    app.migrations.add(CreateEvent())
    try await app.autoMigrate()

    // Token obrigatório.
    guard let token = Environment.get("API_TOKEN"), !token.isEmpty else {
        app.logger.critical("\(ConfigError.missingAPIToken.description)")
        throw ConfigError.missingAPIToken
    }
    app.storage[APITokenKey.self] = token

    // Configuração da Claude (chave opcional).
    let model = Environment.get("CLAUDE_MODEL") ?? "claude-sonnet-5-5"
    let apiKey = Environment.get("ANTHROPIC_API_KEY")
    app.storage[ClaudeConfigKey.self] = ClaudeConfig(apiKey: apiKey, model: model)

    // Timeout de 60s para o cliente HTTP (usado ao falar com a Claude).
    app.http.client.configuration.timeout = .init(connect: .seconds(60), read: .seconds(60))

    // Ouvir em 127.0.0.1:8080 por padrão.
    app.http.server.configuration.hostname = Environment.get("HOST") ?? "127.0.0.1"
    app.http.server.configuration.port = Environment.get("PORT").flatMap(Int.init) ?? 8080

    try routes(app)
}
