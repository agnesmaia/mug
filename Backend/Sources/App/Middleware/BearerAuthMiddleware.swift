import Vapor

/// Exige `Authorization: Bearer <token>` igual ao token fixo configurado.
struct BearerAuthMiddleware: AsyncMiddleware {
    let token: String

    func respond(to request: Request, chainingTo next: any AsyncResponder) async throws -> Response {
        guard let bearer = request.headers.bearerAuthorization, bearer.token == token else {
            throw Abort(.unauthorized, reason: "Token inválido ou ausente.")
        }
        return try await next.respond(to: request)
    }
}
