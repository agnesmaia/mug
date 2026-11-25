import XCTVapor
import Foundation
@testable import App

enum TestSupport {
    static let token = "test-token"
    static var authHeaders: HTTPHeaders { ["Authorization": "Bearer \(token)"] }

    /// Sobe uma aplicação de teste com SQLite em memória e token fixo.
    static func makeApp(claude: (any ClaudeClienting)? = nil) async throws -> Application {
        setenv("API_TOKEN", token, 1)
        setenv("DATABASE_PATH", ":memory:", 1)
        unsetenv("ANTHROPIC_API_KEY")

        let app = try await Application.make(.testing)
        try await configure(app)
        if let claude {
            app.storage[ClaudeOverrideKey.self] = claude
        } else {
            // Força o cenário "sem IA", mesmo que exista um Backend/.env local
            // com ANTHROPIC_API_KEY (o Vapor carrega o .env automaticamente).
            // Testes nunca devem chamar a API real da Anthropic.
            let model = app.storage[ClaudeConfigKey.self]?.model ?? "test"
            app.storage[ClaudeConfigKey.self] = ClaudeConfig(apiKey: nil, model: model)
        }
        return app
    }

    static func iso(_ date: Date) -> String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f.string(from: date)
    }
}

/// Cliente Claude falso que devolve respostas pré-roteirizadas em sequência.
actor ScriptedClaude: ClaudeClienting {
    private let responses: [ClaudeResponse]
    private var index = 0

    init(_ responses: [ClaudeResponse]) {
        self.responses = responses
    }

    func send(_ request: ClaudeRequest) async throws -> ClaudeResponse {
        defer { index += 1 }
        return responses[Swift.min(index, responses.count - 1)]
    }
}
