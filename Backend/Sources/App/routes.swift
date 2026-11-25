import Vapor

func routes(_ app: Application) throws {
    // Health check, sem autenticação.
    app.get("health") { _ in
        ["status": "ok"]
    }

    let token = app.storage[APITokenKey.self] ?? ""
    let api = app.grouped("api").grouped(BearerAuthMiddleware(token: token))

    try api.register(collection: TaskController())
    try api.register(collection: EventController())
    try api.register(collection: TodayController())
    try api.register(collection: CaptureController())
    try api.register(collection: ChatController())
}
