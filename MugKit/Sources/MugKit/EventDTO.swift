import Foundation

/// Representação de um compromisso trafegado entre app e backend.
public struct EventDTO: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID?
    public var title: String
    public var startsAt: Date
    public var endsAt: Date
    public var location: String?
    public var meetingURL: URL?        // link de Meet/Zoom etc.
    public var notes: String?

    public init(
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
        self.meetingURL = meetingURL
        self.notes = notes
    }
}

/// Atualização parcial de um compromisso (todos os campos opcionais).
public struct EventPatch: Codable, Sendable, Hashable {
    public var title: String?
    public var startsAt: Date?
    public var endsAt: Date?
    public var location: String?
    public var meetingURL: URL?
    public var notes: String?

    public init(
        title: String? = nil,
        startsAt: Date? = nil,
        endsAt: Date? = nil,
        location: String? = nil,
        meetingURL: URL? = nil,
        notes: String? = nil
    ) {
        self.title = title
        self.startsAt = startsAt
        self.endsAt = endsAt
        self.location = location
        self.meetingURL = meetingURL
        self.notes = notes
    }
}
