import SwiftUI
import MugKit

struct AgendaSection: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Agenda")
                .font(.subheadline).bold()
                .foregroundStyle(.secondary)

            if store.summary.events.isEmpty {
                Text("Nada na agenda hoje")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(store.summary.events) { event in
                    EventRow(event: event, isNext: event.id == store.nextEvent?.id)
                }
            }
        }
    }
}

private struct EventRow: View {
    let event: EventDTO
    let isNext: Bool

    var body: some View {
        TimelineView(.everyMinute) { context in
            let now = context.date
            let isPast = event.endsAt < now
            HStack(alignment: .top, spacing: 8) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(isNext ? Color.accentColor : Color.secondary.opacity(0.4))
                    .frame(width: 3)

                VStack(alignment: .leading, spacing: 2) {
                    Text(event.title)
                        .font(isNext ? .body.bold() : .body)
                        .foregroundStyle(isPast ? .secondary : .primary)
                    HStack(spacing: 6) {
                        Text("\(Formatters.time(event.startsAt))–\(Formatters.time(event.endsAt))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if isNext && !isPast {
                            Text(Formatters.countdown(to: event.startsAt, from: now))
                                .font(.caption.bold())
                                .foregroundStyle(Color.accentColor)
                        }
                        if let location = event.location, !location.isEmpty {
                            Text(location).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                Spacer(minLength: 0)
                if let url = event.meetingURL {
                    Button("Entrar") { NSWorkspace.shared.open(url) }
                        .buttonStyle(.borderless)
                        .font(.caption)
                }
            }
            .padding(.vertical, 2)
        }
    }
}
