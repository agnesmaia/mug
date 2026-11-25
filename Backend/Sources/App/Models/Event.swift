import Fluent
import Foundation
import MugKit

/// Modelo Fluent de um compromisso.
///
/// `@unchecked Sendable`: mesma justificativa de `TaskItem` — classe Fluent usada
/// apenas dentro do escopo de uma `Request`.
final class Event: Model, @unchecked Sendable {
    static let schema = "events"

    @ID(key: .id) var id: UUID?
    @Field(key: "title") var title: String
    @Field(key: "starts_at") var startsAt: Date
    @Field(key: "ends_at") var endsAt: Date
    @OptionalField(key: "location") var location: String?
    @OptionalField(key: "meeting_url") var meetingURL: String?
    @OptionalField(key: "notes") var notes: String?
    @Timestamp(key: "created_at", on: .create) var createdAt: Date?
    @Timestamp(key: "updated_at", on: .update) var updatedAt: Date?

    init() {}

    init(
        id: UUID? = nil,
        title: String,
        startsAt: Date,
        endsAt: Date,
        location: String? = nil,
        meetingURL: URL? = nil,
        notes: String? = nil
    ) {
        self.id = id
        self.title = title
        self.startsAt = startsAt
        self.endsAt = endsAt
        self.location = location
        self.meetingURL = meetingURL?.absoluteString
        self.notes = notes
    }

    func toDTO() -> EventDTO {
        EventDTO(
            id: id,
            title: title,
            startsAt: startsAt,
            endsAt: endsAt,
            location: location,
            meetingURL: meetingURL.flatMap(URL.init(string:)),
            notes: notes
        )
    }
}
