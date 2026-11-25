import Vapor
import Foundation

/// Parsing de datas ISO 8601 vindas de query strings e da IA.
enum ISODate {
    /// Interpreta uma string ISO 8601 que inclui fuso (ex.: `2026-11-25T03:00:00Z`).
    static func parse(_ string: String) -> Date? {
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        if let date = plain.date(from: string) { return date }

        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return fractional.date(from: string)
    }

    /// Parsing tolerante usado para datas geradas pela IA, que podem vir sem fuso.
    /// Quando não há fuso explícito, interpreta na zona do usuário.
    static func parseFlexible(_ string: String, timeZone: TimeZone) -> Date? {
        if let date = parse(string) { return date }

        let patterns = ["yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd'T'HH:mm", "yyyy-MM-dd"]
        for pattern in patterns {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = timeZone
            formatter.dateFormat = pattern
            if let date = formatter.date(from: string) { return date }
        }
        return nil
    }
}

extension Request {
    /// Lê um par `start`/`end` ISO 8601 da query string; ambos obrigatórios.
    func dateRange() throws -> (start: Date, end: Date) {
        guard let startString: String = self.query["start"],
              let start = ISODate.parse(startString) else {
            throw Abort(.badRequest, reason: "Parâmetro 'start' ausente ou inválido (esperado ISO 8601).")
        }
        guard let endString: String = self.query["end"],
              let end = ISODate.parse(endString) else {
            throw Abort(.badRequest, reason: "Parâmetro 'end' ausente ou inválido (esperado ISO 8601).")
        }
        return (start, end)
    }
}

enum Validate {
    /// Valida e normaliza um título (trim); lança 400 se vazio.
    static func title(_ raw: String) throws -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw Abort(.badRequest, reason: "O título não pode ficar vazio.")
        }
        return trimmed
    }

    /// Garante `endsAt >= startsAt`.
    static func interval(start: Date, end: Date) throws {
        guard end >= start else {
            throw Abort(.badRequest, reason: "O fim do compromisso não pode ser antes do início.")
        }
    }
}
