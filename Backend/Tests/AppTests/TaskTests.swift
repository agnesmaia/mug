import XCTVapor
import Foundation
@testable import App
import MugKit

final class TaskTests: XCTestCase {
    func testCRUDAndValidations() async throws {
        let app = try await TestSupport.makeApp()
        defer { Task { try? await app.asyncShutdown() } }

        // 401 sem token.
        try await app.test(.GET, "api/tasks") { res async in
            XCTAssertEqual(res.status, .unauthorized)
        }

        // Cria.
        var createdID: UUID?
        let newTask = TaskDTO(title: "  Pagar boleto  ", priority: .high)
        try await app.test(.POST, "api/tasks", headers: TestSupport.authHeaders, beforeRequest: { req in
            try req.content.encode(newTask)
        }, afterResponse: { res async throws in
            XCTAssertEqual(res.status, .created)
            let dto = try res.content.decode(TaskDTO.self)
            XCTAssertEqual(dto.title, "Pagar boleto") // trim aplicado
            XCTAssertEqual(dto.priority, .high)
            XCTAssertFalse(dto.isDone)
            createdID = dto.id
        })
        let id = try XCTUnwrap(createdID)

        // Título vazio → 400.
        try await app.test(.POST, "api/tasks", headers: TestSupport.authHeaders, beforeRequest: { req in
            try req.content.encode(TaskDTO(title: "   "))
        }, afterResponse: { res async in
            XCTAssertEqual(res.status, .badRequest)
        })

        // Lista (default não inclui feitas).
        try await app.test(.GET, "api/tasks", headers: TestSupport.authHeaders) { res async throws in
            XCTAssertEqual(res.status, .ok)
            let list = try res.content.decode([TaskDTO].self)
            XCTAssertEqual(list.count, 1)
        }

        // Marca como feita → completedAt preenchido.
        try await app.test(.PATCH, "api/tasks/\(id)", headers: TestSupport.authHeaders, beforeRequest: { req in
            try req.content.encode(TaskPatch(isDone: true))
        }, afterResponse: { res async throws in
            XCTAssertEqual(res.status, .ok)
            let dto = try res.content.decode(TaskDTO.self)
            XCTAssertTrue(dto.isDone)
            XCTAssertNotNil(dto.completedAt)
        })

        // Desmarca → completedAt limpo.
        try await app.test(.PATCH, "api/tasks/\(id)", headers: TestSupport.authHeaders, beforeRequest: { req in
            try req.content.encode(TaskPatch(isDone: false))
        }, afterResponse: { res async throws in
            let dto = try res.content.decode(TaskDTO.self)
            XCTAssertFalse(dto.isDone)
            XCTAssertNil(dto.completedAt)
        })

        // PATCH inexistente → 404.
        try await app.test(.PATCH, "api/tasks/\(UUID())", headers: TestSupport.authHeaders, beforeRequest: { req in
            try req.content.encode(TaskPatch(title: "x"))
        }, afterResponse: { res async in
            XCTAssertEqual(res.status, .notFound)
        })

        // Apaga → 204.
        try await app.test(.DELETE, "api/tasks/\(id)", headers: TestSupport.authHeaders) { res async in
            XCTAssertEqual(res.status, .noContent)
        }

        // DELETE inexistente → 404.
        try await app.test(.DELETE, "api/tasks/\(id)", headers: TestSupport.authHeaders) { res async in
            XCTAssertEqual(res.status, .notFound)
        }
    }
}
