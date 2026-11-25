import XCTVapor
import Foundation
@testable import App
import MugKit

final class TodayTests: XCTestCase {
    func testTodayRuleAndOrdering() async throws {
        let app = try await TestSupport.makeApp()
        defer { Task { try? await app.asyncShutdown() } }

        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let end = start.addingTimeInterval(86_400)

        // A: atrasada (ontem), não feita, prioridade normal.
        let a = TaskItem(title: "A atrasada", dueDate: start.addingTimeInterval(-3600), priority: .normal)
        try await a.save(on: app.db)
        // B: sem prazo, não feita, normal.
        let b = TaskItem(title: "B sem prazo", priority: .normal)
        try await b.save(on: app.db)
        // C: prazo hoje, não feita, alta.
        let c = TaskItem(title: "C hoje alta", dueDate: start.addingTimeInterval(3600), priority: .high)
        try await c.save(on: app.db)
        // D: feita hoje.
        let d = TaskItem(title: "D feita hoje", isDone: true, completedAt: start.addingTimeInterval(100))
        try await d.save(on: app.db)
        // E: feita ontem (não deve aparecer).
        let e = TaskItem(title: "E feita ontem", isDone: true, completedAt: start.addingTimeInterval(-100))
        try await e.save(on: app.db)
        // F: prazo no futuro além de hoje (não deve aparecer).
        let f = TaskItem(title: "F futura", dueDate: end.addingTimeInterval(100_000), priority: .high)
        try await f.save(on: app.db)

        try await app.test(.GET, "api/today?start=\(TestSupport.iso(start))&end=\(TestSupport.iso(end))", headers: TestSupport.authHeaders) { res async throws in
            XCTAssertEqual(res.status, .ok)
            let summary = try res.content.decode(TodaySummaryDTO.self)

            let titles = summary.tasks.map(\.title)
            // E e F excluídas; D (feita) no fim.
            XCTAssertEqual(titles, ["A atrasada", "C hoje alta", "B sem prazo", "D feita hoje"])
            XCTAssertEqual(summary.pendingCount, 3)
        }
    }
}
