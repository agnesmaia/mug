import Vapor
import Foundation
import MugKit

struct ChatController: RouteCollection {
    private static let maxIterations = 8

    func boot(routes: any RoutesBuilder) throws {
        routes.post("chat", use: chat)
    }

    /// POST /api/chat — conversa com tool use em loop (máx. 8 iterações).
    func chat(_ req: Request) async throws -> ChatResponse {
        let chatReq = try req.content.decode(ChatRequest.self)
        guard let claude = ClaudeProvider.client(for: req) else {
            throw Abort(.serviceUnavailable, reason: "IA não configurada")
        }
        let tz = TimeZone(identifier: chatReq.timeZone) ?? .current
        let model = ClaudeProvider.model(for: req)
        let system = SystemPrompts.chat(now: chatReq.now, tz: tz)

        var messages: [ClaudeMessage] = chatReq.messages.map {
            ClaudeMessage(role: $0.role.rawValue, content: [.text($0.content)])
        }
        var didChange = false
        var reply = ""

        for _ in 0..<Self.maxIterations {
            let request = ClaudeRequest(
                model: model,
                max_tokens: 1024,
                system: system,
                messages: messages,
                tools: AssistantTools.chatTools,
                tool_choice: nil
            )
            let response = try await claude.send(request)
            // A Anthropic rejeita blocos de texto vazios ("text content blocks
            // must be non-empty"). Modelos às vezes emitem um texto vazio junto
            // do tool_use; filtramos antes de reenviar o conteúdo.
            let cleaned = response.content.filter { block in
                if case let .text(text) = block {
                    return !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                }
                return true
            }
            messages.append(ClaudeMessage(role: "assistant", content: cleaned))

            guard response.stop_reason == "tool_use" else {
                reply = response.joinedText
                break
            }

            var results: [ContentBlock] = []
            for block in response.content {
                if case let .toolUse(id, name, input) = block {
                    let outcome = await AssistantTools.execute(name, input, on: req.db, timeZone: tz)
                    if outcome.isWrite && !outcome.isError { didChange = true }
                    results.append(.toolResult(toolUseId: id, content: outcome.result, isError: outcome.isError))
                }
            }
            messages.append(ClaudeMessage(role: "user", content: results))
        }

        if reply.isEmpty {
            reply = "Desculpa, me embananei aqui. Pode tentar de novo?"
        }
        return ChatResponse(reply: reply, didChangeData: didChange)
    }
}
