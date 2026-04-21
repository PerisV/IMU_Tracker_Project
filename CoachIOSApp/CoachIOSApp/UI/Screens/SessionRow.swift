import SwiftUI

struct SessionRow: View {
    let session: SessionRecord

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    SessionPill(text: session.sessionLabel, variant: .teal)
                    Spacer()
                    Text(formatDateTime(session.startedAtEpochMs))
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(Palette.textMuted)
                }
                Text(athleteLine)
                    .font(AppFont.bodyStrong)
                    .foregroundStyle(Palette.textPrimary)
                HStack(spacing: 16) {
                    StatPair(label: "Duration",
                             value: formatDuration(session.durationMs))
                    StatPair(label: "Sensor", value: session.sensorId)
                    Spacer()
                }
                if !session.tags.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(session.tags, id: \.self) { t in
                            Text(t)
                                .font(.system(size: 10, weight: .bold,
                                              design: .rounded))
                                .foregroundStyle(Palette.textSoft)
                                .padding(.horizontal, 8).padding(.vertical, 3)
                                .background(
                                    RoundedRectangle(cornerRadius: 8,
                                                     style: .continuous)
                                        .fill(Color.white.opacity(0.06)))
                        }
                    }
                }
                if !session.notes.isEmpty {
                    Text(session.notes)
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(Palette.textMuted)
                        .lineLimit(2)
                }
            }
        }
    }

    private var athleteLine: String {
        var s = session.athleteName
        if let j = session.jersey { s += "  #\(j)" }
        if !session.team.isEmpty { s += "  ·  \(session.team)" }
        return s
    }

    private func formatDateTime(_ ms: Int64) -> String {
        if ms <= 0 { return "—" }
        let f = DateFormatter()
        f.dateFormat = "dd MMM · HH:mm"
        return f.string(from: Date(timeIntervalSince1970: TimeInterval(ms) / 1000))
    }

    private func formatDuration(_ ms: Int64) -> String {
        let s = ms / 1000
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}

struct DatePickerSheet: View {
    @State var date: Date
    var onOK: (Date) -> Void
    var onCancel: () -> Void

    var body: some View {
        NavigationStack {
            DatePicker("Report Date", selection: $date,
                       displayedComponents: [.date])
                .datePickerStyle(.graphical)
                .padding()
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel", action: onCancel)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("OK") { onOK(date) }
                    }
                }
                .navigationTitle("Report Date")
                .navigationBarTitleDisplayMode(.inline)
        }
    }
}
