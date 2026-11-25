import Fluent

struct CreateTaskItem: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema("tasks")
            .id()
            .field("title", .string, .required)
            .field("notes", .string)
            .field("due_date", .datetime)
            .field("priority", .string, .required)
            .field("is_done", .bool, .required)
            .field("completed_at", .datetime)
            .field("created_at", .datetime)
            .field("updated_at", .datetime)
            .create()
    }

    func revert(on database: any Database) async throws {
        try await database.schema("tasks").delete()
    }
}
