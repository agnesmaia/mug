import SwiftUI
import MugKit

struct AgendaSection: View {
    @Environment(AppStore.self) private var store

    /// Próximo evento a destacar dentro do dia exibido (o primeiro que ainda não começou).
    private var nextEventID: UUID? {
        let now = Date()
        return store.viewEvents
            .filter { $0.startsAt >= now }
            .min { $0.startsAt < $1.startsAt }?
            .id
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader("Agenda", systemImage: "calendar")

            if store.viewEvents.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "calendar.badge.checkmark").foregroundStyle(.secondary)
                    Text("Nada na agenda").foregroundStyle(.secondary)
                }
                .font(.callout)
                .padding(.vertical, 2)
            } else {
                VStack(spacing: 8) {
                    ForEach(store.viewEvents) { event in
                        EventRow(event: event, isNext: event.id == nextEventID)
                    }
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

            HStack(alignment: .center, spacing: 10) {
                Capsule()
                    .fill(isNext ? Color.mugTeal : Color.secondary.opacity(0.35))
                    .frame(width: 4)

                VStack(alignment: .leading, spacing: 3) {
                    Text(event.title)
                        .font(.body.weight(isNext ? .semibold : .regular))
                        .foregroundStyle(isPast ? .secondary : .primary)
                        .strikethrough(isPast, color: .secondary)

                    HStack(spacing: 6) {
                        Label("\(Formatters.time(event.startsAt))–\(Formatters.time(event.endsAt))",
                              systemImage: "clock")
                            .labelStyle(.titleAndIcon)
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        if let location = event.location, !location.isEmpty {
                            Label(location, systemImage: "mappin.and.ellipse")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }

                Spacer(minLength: 0)

                if isNext && !isPast {
                    Text(Formatters.countdown(to: event.startsAt, from: now))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.mugTeal)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Color.mugTeal.opacity(0.14), in: Capsule())
                }

                if let url = event.meetingURL {
                    Button {
                        NSWorkspace.shared.open(url)
                    } label: {
                        Label("Entrar", systemImage: "video.fill").font(.caption)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.mugTeal)
                    .controlSize(.small)
                }
            }
            .padding(10)
            .background(
                (isNext ? Color.mugTeal.opacity(0.08) : Color.primary.opacity(0.03)),
                in: RoundedRectangle(cornerRadius: 9)
            )
        }
    }
}
