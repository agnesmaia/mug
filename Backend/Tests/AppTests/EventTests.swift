import XCTVapor
import Foundation
@testable import App
import MugKit

final class EventTests: XCTestCase {
    func testCRUDAndOverlap() async throws {
        let app = try await TestSupport.makeApp()
        defer { Task { try? await app.asyncShutdown() } }

        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let end = start.addingTimeInterval(3600)

        // Cria.
        var createdID: UUID?
        try await app.test(.POST, "api/events", headers: TestSupport.authHeaders, beforeRequest: { req in
            try req.content.encode(EventDTO(title: "Reunião", startsAt: start, endsAt: end, location: "Sala 3"))
        }, afterResponse: { res async throws in
            XCTAssertEqual(res.status, .created)
            let dto = try res.content.decode(EventDTO.self)
            XCTAssertEqual(dto.title, "Reunião")
            createdID = dto.id
        })
        let id = try XCTUnwrap(createdID)

        // endsAt < startsAt → 400.
        try await app.test(.POST, "api/events", headers: TestSupport.authHeaders, beforeRequest: { req in
            try req.content.encode(EventDTO(title: "Errado", startsAt: end, endsAt: start))
        }, afterResponse: { res async in
            XCTAssertEqual(res.status, .badRequest)
        })

        // Query que sobrepõe → encontra.
        try await app.test(.GET, "api/events?start=\(TestSupport.iso(start.addingTimeInterval(-1800)))&end=\(TestSupport.iso(start.addingTimeInterval(1800)))", headers: TestSupport.authHeaders) { res async throws in
            let list = try res.content.decode([EventDTO].self)
            XCTAssertEqual(list.count, 1)
        }

        // Query fora do intervalo → vazio.
        try await app.test(.GET, "api/events?start=\(TestSupport.iso(end.addingTimeInterval(3600)))&end=\(TestSupport.iso(end.addingTimeInterval(7200)))", headers: TestSupport.authHeaders) { res async throws in
            let list = try res.content.decode([EventDTO].self)
            XCTAssertEqual(list.count, 0)
        }

        // Apaga → 204.
        try await app.test(.DELETE, "api/events/\(id)", headers: TestSupport.authHeaders) { res async in
            XCTAssertEqual(res.status, .noContent)
        }
    }
}
