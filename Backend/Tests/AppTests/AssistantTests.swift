import XCTVapor
import Foundation
@testable import App
import MugKit

final class AssistantTests: XCTestCase {
    /// Sem chave da Anthropic → captura cai no fallback e cria tarefa com o texto.
    func testCaptureFallbackWithoutKey() async throws {
        let app = try await TestSupport.makeApp()
        defer { Task { try? await app.asyncShutdown() } }

        try await app.test(.POST, "api/capture", headers: TestSupport.authHeaders, beforeRequest: { req in
            try req.content.encode(CaptureRequest(text: "ligar pro dentista", timeZone: "America/Sao_Paulo", now: Date()))
        }, afterResponse: { res async throws in
            XCTAssertEqual(res.status, .ok)
            let resp = try res.content.decode(CaptureResponse.self)
            XCTAssertEqual(resp.kind, .task)
            XCTAssertEqual(resp.task?.title, "ligar pro dentista")
            XCTAssertNil(resp.task?.dueDate)
        })
    }

    /// Com IA (mock) → captura usa a tool save_item para criar um compromisso.
    func testCaptureCreatesEventViaTool() async throws {
        let starts = "2026-11-27T15:00:00-03:00"
        let mock = ScriptedClaude([
            ClaudeResponse(
                content: [.toolUse(id: "t1", name: "save_item", input: [
                    "kind": "event",
                    "title": "Dentista",
                    "starts_at": JSONValue.string(starts),
                ])],
                stop_reason: "tool_use"
            )
        ])
        let app = try await TestSupport.makeApp(claude: mock)
        defer { Task { try? await app.asyncShutdown() } }

        try await app.test(.POST, "api/capture", headers: TestSupport.authHeaders, beforeRequest: { req in
            try req.content.encode(CaptureRequest(text: "dentista sexta 15h", timeZone: "America/Sao_Paulo", now: Date()))
        }, afterResponse: { res async throws in
            XCTAssertEqual(res.status, .ok)
            let resp = try res.content.decode(CaptureResponse.self)
            XCTAssertEqual(resp.kind, .event)
            XCTAssertEqual(resp.event?.title, "Dentista")
            // Duração padrão de 1h.
            let event = try XCTUnwrap(resp.event)
            XCTAssertEqual(event.endsAt.timeIntervalSince(event.startsAt), 3600, accuracy: 1)
        })
    }

    /// Chat sem IA configurada → 503.
    func testChatWithoutKeyReturns503() async throws {
        let app = try await TestSupport.makeApp()
        defer { Task { try? await app.asyncShutdown() } }

        try await app.test(.POST, "api/chat", headers: TestSupport.authHeaders, beforeRequest: { req in
            try req.content.encode(ChatRequest(messages: [ChatMessageDTO(role: .user, content: "oi")], timeZone: "America/Sao_Paulo", now: Date()))
        }, afterResponse: { res async in
            XCTAssertEqual(res.status, .serviceUnavailable)
        })
    }

    /// Loop de tool use: cria tarefa via tool e devolve texto final; didChangeData = true.
    func testChatToolLoopCreatesTask() async throws {
        let mock = ScriptedClaude([
            ClaudeResponse(
                content: [.toolUse(id: "t1", name: "create_task", input: ["title": "pagar o boleto"])],
                stop_reason: "tool_use"
            ),
            ClaudeResponse(
                content: [.text("Pronto, criei a tarefa de pagar o boleto. ☕")],
                stop_reason: "end_turn"
            ),
        ])
        let app = try await TestSupport.makeApp(claude: mock)
        defer { Task { try? await app.asyncShutdown() } }

        try await app.test(.POST, "api/chat", headers: TestSupport.authHeaders, beforeRequest: { req in
            try req.content.encode(ChatRequest(messages: [ChatMessageDTO(role: .user, content: "cria uma tarefa pra pagar o boleto")], timeZone: "America/Sao_Paulo", now: Date()))
        }, afterResponse: { res async throws in
            XCTAssertEqual(res.status, .ok)
            let resp = try res.content.decode(ChatResponse.self)
            XCTAssertTrue(resp.didChangeData)
            XCTAssertTrue(resp.reply.contains("boleto"))
        })

        // Verifica que a tarefa foi mesmo criada.
        try await app.test(.GET, "api/tasks", headers: TestSupport.authHeaders) { res async throws in
            let list = try res.content.decode([TaskDTO].self)
            XCTAssertEqual(list.count, 1)
            XCTAssertEqual(list.first?.title, "pagar o boleto")
        }
    }
}
