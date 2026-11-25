import Foundation

/// Formatadores em pt-BR usados pela interface.
enum Formatters {
    static let ptBR = Locale(identifier: "pt_BR")

    /// "quarta-feira, 25 de novembro"
    static func longWeekday(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = ptBR
        f.dateFormat = "EEEE, d 'de' MMMM"
        return f.string(from: date)
    }

    /// "14:30"
    static func time(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = ptBR
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

    /// "sex 15:00"
    static func shortDayTime(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = ptBR
        f.dateFormat = "EEE HH:mm"
        return f.string(from: date)
    }

    /// Contagem regressiva humana: "em 12 min", "em 2 h", "agora".
    static func countdown(to date: Date, from now: Date = Date()) -> String {
        let seconds = Int(date.timeIntervalSince(now))
        if seconds <= 0 { return "agora" }
        let minutes = seconds / 60
        if minutes < 1 { return "em instantes" }
        if minutes < 60 { return "em \(minutes) min" }
        let hours = minutes / 60
        let rest = minutes % 60
        if rest == 0 { return "em \(hours) h" }
        return "em \(hours) h \(rest) min"
    }
}
