import XCTest
@testable import MugKit

/// Garante que os DTOs sobrevivem a um round-trip JSON com datas em ISO 8601 —
/// a mesma estratégia usada por backend e app.
final class CodingTests: XCTestCase {
    private func makeEncoder() -> JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }

    private func makeDecoder() -> JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }

    func testTaskRoundTrip() throws {
        let task = TaskDTO(
            id: UUID(),
            title: "Revisar contrato",
            notes: "antes do almoço",
            dueDate: Date(timeIntervalSince1970: 1_700_000_000),
            priority: .high,
            isDone: false,
            completedAt: nil,
            createdAt: Date(timeIntervalSince1970: 1_699_000_000)
        )
        let data = try makeEncoder().encode(task)
        let decoded = try makeDecoder().decode(TaskDTO.self, from: data)
        XCTAssertEqual(task, decoded)
    }

    func testTaskDatesAreISO8601Strings() throws {
        let task = TaskDTO(title: "x", dueDate: Date(timeIntervalSince1970: 1_700_000_000))
        let data = try makeEncoder().encode(task)
        let json = String(decoding: data, as: UTF8.self)
        XCTAssertTrue(json.contains("2023-11-14T"), "dueDate deveria ser uma string ISO 8601, veio: \(json)")
    }

    func testEventRoundTrip() throws {
        let event = EventDTO(
            id: UUID(),
            title: "Reunião",
            startsAt: Date(timeIntervalSince1970: 1_700_000_000),
            endsAt: Date(timeIntervalSince1970: 1_700_003_600),
            location: "Sala 3",
            meetingURL: URL(string: "https://meet.example.com/abc"),
            notes: nil
        )
        let data = try makeEncoder().encode(event)
        let decoded = try makeDecoder().decode(EventDTO.self, from: data)
        XCTAssertEqual(event, decoded)
    }

    func testTodaySummaryRoundTrip() throws {
        let summary = TodaySummaryDTO(
            tasks: [TaskDTO(title: "a"), TaskDTO(title: "b", isDone: true, completedAt: Date())],
            events: [EventDTO(title: "e", startsAt: Date(), endsAt: Date().addingTimeInterval(3600))],
            pendingCount: 1
        )
        let data = try makeEncoder().encode(summary)
        let decoded = try makeDecoder().decode(TodaySummaryDTO.self, from: data)
        XCTAssertEqual(summary.pendingCount, decoded.pendingCount)
        XCTAssertEqual(summary.tasks.count, decoded.tasks.count)
        XCTAssertEqual(summary.events.count, decoded.events.count)
    }

    func testCaptureResponseRoundTrip() throws {
        let resp = CaptureResponse(kind: .task, task: TaskDTO(title: "ligar pro dentista"))
        let data = try makeEncoder().encode(resp)
        let decoded = try makeDecoder().decode(CaptureResponse.self, from: data)
        XCTAssertEqual(resp, decoded)
    }

    func testChatRoundTrip() throws {
        let req = ChatRequest(
            messages: [ChatMessageDTO(role: .user, content: "o que eu tenho hoje?")],
            timeZone: "America/Sao_Paulo",
            now: Date(timeIntervalSince1970: 1_700_000_000)
        )
        let data = try makeEncoder().encode(req)
        let decoded = try makeDecoder().decode(ChatRequest.self, from: data)
        XCTAssertEqual(req, decoded)
    }
}
