import SwiftUI

struct RankedLiveCard: View {
    let rank: Int
    let total: Int
    let sensor: SensorDevice
    let name: String
    let value: String
    let progress: Float
    let sessionRunning: Bool
    let startedAt: Int64?

    var body: some View {
        let accent: Color = progress >= 0.72
            ? Palette.teal
            : (progress >= 0.42 ? Palette.gold : Palette.coral)

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                VStack(spacing: 1) {
                    Text("#\(rank)")
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                        .foregroundStyle(Palette.textPrimary)
                    Text("/\(total)")
                        .font(.system(size: 10, design: .rounded))
                        .foregroundStyle(Palette.textMuted)
                }
                .padding(.horizontal, 10).padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(accent.opacity(0.16)))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(accent.opacity(0.28), lineWidth: 1))

                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(AppFont.titleMedium)
                        .foregroundStyle(Palette.textPrimary)
                    Text(detail)
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(Palette.textMuted)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(value)
                        .font(AppFont.titleMedium)
                        .foregroundStyle(accent)
                    Text(sensor.state.uppercased())
                        .font(AppFont.label)
                        .foregroundStyle(Palette.textMuted)
                }
            }
            LoadBar(progress: progress)
            HStack(spacing: 12) {
                miniMetric("Battery",
                           sensor.batteryPct.map { "\(Int($0))%" } ?? "—")
                miniMetric("Zone", zoneLabel(sensor.intensityZone))
                miniMetric("Time", timeLabel)
                Spacer()
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(LinearGradient(
                    colors: [accent.opacity(0.18), Palette.panelDark.opacity(0.96)],
                    startPoint: .topLeading, endPoint: .bottomTrailing)))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(accent.opacity(0.22), lineWidth: 1))
    }

    private var detail: String {
        let team = sensor.team.isEmpty ? "Team" : sensor.team
        return "\(team)  ·  \(sensor.id.isEmpty ? sensor.ipAddress : sensor.id)"
    }

    private var timeLabel: String {
        let total: Int64 = sensor.sessionTimeSeconds > 0
            ? Int64(sensor.sessionTimeSeconds)
            : (sessionRunning && startedAt != nil
               ? max(0, Int64(Date().timeIntervalSince1970 * 1000
                              - Double(startedAt!)) / 1000)
               : 0)
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    private func zoneLabel(_ z: Int) -> String {
        switch z {
        case 4: return "V.High"
        case 3: return "High"
        case 2: return "Mid"
        case 1: return "Low"
        default: return "Idle"
        }
    }

    private func miniMetric(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(value)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(Palette.textPrimary)
            Text(label.uppercased())
                .font(AppFont.label)
                .foregroundStyle(Palette.textMuted)
        }
    }
}
