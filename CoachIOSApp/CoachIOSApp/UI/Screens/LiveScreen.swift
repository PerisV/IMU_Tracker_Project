import SwiftUI

enum LiveMetric: String, CaseIterable, Identifiable {
    case playerLoad = "Player Load"
    case loadPerMin = "PL / Min"
    case distance   = "Total Distance"
    case hid        = "HID"
    case highRot    = "High Rot Forces"
    case jumps      = "Jumps"
    case battery    = "Battery"

    var id: String { rawValue }

    func value(for s: SensorDevice) -> Float {
        switch self {
        case .playerLoad: return s.playerLoad
        case .loadPerMin: return s.playerLoadPerMin
        case .distance:   return s.cumulativeDistanceM
        case .hid:        return s.highIntensityDistanceM
        case .highRot:    return Float(s.highRotationCount)
        case .jumps:      return Float(s.jumpCount)
        case .battery:    return s.batteryPct ?? 0
        }
    }

    func format(_ v: Float) -> String {
        switch self {
        case .playerLoad, .loadPerMin: return String(format: "%.1f%@", v,
            self == .loadPerMin ? " /min" : "")
        case .distance, .hid: return String(format: "%.0f m", v)
        case .highRot, .jumps: return String(format: "%.0f", v)
        case .battery: return String(format: "%.0f%%", v)
        }
    }
}

struct LiveScreen: View {
    @Bindable var vm: CoachViewModel
    @State private var selected: LiveMetric = .playerLoad
    @State private var timer: Timer? = nil

    var body: some View {
        let monitored = CoachViewModel.readySessionSensors(state: vm.ui)
        let ranking = monitored.map { s -> (SensorDevice, String, Float) in
            (s, displayName(s), selected.value(for: s))
        }.sorted {
            if $0.2 != $1.2 { return $0.2 > $1.2 }
            return $0.1 < $1.1
        }
        let maxVal = ranking.map(\.2).max() ?? 0
        let leader = ranking.first
        let avgBat: Double? = {
            let b = monitored.compactMap { $0.batteryPct }.map(Double.init)
            if b.isEmpty { return nil }
            return b.reduce(0, +) / Double(b.count)
        }()

        ScrollView {
            VStack(spacing: 12) {
                Spacer().frame(height: 8)
                headerCard
                HStack(spacing: 10) {
                    KpiCard(value: "\(monitored.count)",
                            label: "Players", accent: Palette.blue)
                    KpiCard(value: leader.map { selected.format($0.2) } ?? "—",
                            label: selected.rawValue, accent: Palette.teal)
                    KpiCard(value: avgBat.map { String(format: "%.0f%%", $0) } ?? "—",
                            label: "Avg Battery", accent: Palette.gold)
                }

                SectionHeader(title: "Rank By")
                WrapHStack(spacing: 8) {
                    ForEach(LiveMetric.allCases) { m in
                        TagChip(label: m.rawValue, selected: m == selected) {
                            selected = m
                        }
                    }
                }

                SectionHeader(title: "Live Ranking")
                if ranking.isEmpty {
                    EmptyState(title: "No players ready for live monitoring",
                               subtitle: "Assign athletes to connected sensors in Devices, then return here for the ranked live board.")
                } else {
                    ForEach(Array(ranking.enumerated()), id: \.offset) { idx, entry in
                        let progress: Float = maxVal > 0
                            ? min(1, entry.2 / maxVal)
                            : (ranking.count == 1 ? 1 :
                                max(0.2, 1 - Float(idx) / Float(ranking.count)))
                        RankedLiveCard(rank: idx + 1, total: ranking.count,
                                       sensor: entry.0, name: entry.1,
                                       value: selected.format(entry.2),
                                       progress: progress,
                                       sessionRunning: vm.ui.isSessionRunning,
                                       startedAt: vm.ui.activeSessionStartedAt)
                    }
                }
                Spacer().frame(height: 16)
            }
            .padding(.horizontal, 16)
        }
        .background(Palette.navy.ignoresSafeArea())
        .onAppear { vm.refreshLiveMetrics(); startTimer() }
        .onDisappear { timer?.invalidate() }
    }

    private var headerCard: some View {
        GlassCard {
            HStack {
                HStack(spacing: 8) {
                    GlowDot(color: vm.ui.isSessionRunning ? Palette.teal : Palette.gold,
                            glowColor: (vm.ui.isSessionRunning ? Palette.teal : Palette.gold)
                                .opacity(0.65))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(vm.ui.isSessionRunning
                             ? "LIVE SESSION BOARD" : "LIVE MONITOR READY")
                            .font(.system(size: 12, weight: .heavy, design: .rounded))
                            .tracking(1.2)
                            .foregroundStyle(vm.ui.isSessionRunning
                                             ? Palette.teal : Palette.gold)
                        Text(vm.ui.isSessionRunning
                             ? "Auto-refresh every 30s while this tab is open."
                             : "Battery and device state stay live. Start a session for PL, distance, HID and jumps.")
                            .font(.system(size: 11, design: .rounded))
                            .foregroundStyle(Palette.textMuted)
                    }
                }
                Spacer()
                GhostButton(title: "Refresh", systemImage: "arrow.clockwise") {
                    vm.refreshLiveMetrics()
                }
            }
        }
    }

    private func displayName(_ s: SensorDevice) -> String {
        if let a = vm.ui.athletes.first(where: { $0.id == s.assignedAthleteId }) {
            return "#\(a.jersey) \(a.name)"
        }
        if !s.player.isEmpty {
            let j = s.jersey.map { "#\($0) " } ?? ""
            return "\(j)\(s.player)"
        }
        return s.id.isEmpty ? s.ipAddress : s.id
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { _ in
            vm.refreshLiveMetrics()
        }
    }
}
