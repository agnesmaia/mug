import Vapor
import MugKit

// MugKit não depende do Vapor (de propósito). Aqui, no backend, declaramos a
// conformância com `Content` para que os DTOs sejam codificados/decodificados
// diretamente nas rotas. Todas as exigências de `Content` têm implementação
// padrão para tipos `Codable & Sendable`.

extension TaskDTO: @retroactive Content {}
extension TaskPatch: @retroactive Content {}
extension EventDTO: @retroactive Content {}
extension EventPatch: @retroactive Content {}
extension TodaySummaryDTO: @retroactive Content {}
extension CaptureRequest: @retroactive Content {}
extension CaptureResponse: @retroactive Content {}
extension ChatMessageDTO: @retroactive Content {}
extension ChatRequest: @retroactive Content {}
extension ChatResponse: @retroactive Content {}
