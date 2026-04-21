import SwiftUI

struct SensorCard: View {
    let sensor: SensorDevice
    @Bindable var vm: CoachViewModel
    @State private var showAssign = false

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                header
                metricsRow
                if let pct = sensor.batteryPct {
                    LoadBar(progress: pct / 100)
                        .padding(.leading, 48)
                }
                statusBadges
                assignRow
                actionButtons
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            Button {
                vm.toggleSensorSelection(sensorId: sensor.id,
                                         isSelected: !sensor.selected)
            } label: {
                Image(systemName: sensor.selected
                      ? "checkmark.square.fill" : "square")
                    .font(.system(size: 22))
                    .foregroundStyle(sensor.selected
                                     ? Palette.teal : Palette.textMuted)
            }
            .buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 2) {
                Text(sensor.id.isEmpty ? sensor.ipAddress : sensor.id)
                    .font(AppFont.titleMedium)
                    .foregroundStyle(Palette.textPrimary)
                Text(sensor.ipAddress)
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(Palette.textMuted)
            }
            Spacer()
            GlowDot(color: sensor.isConnected ? Palette.gold : Palette.coral,
                    glowColor: (sensor.isConnected
                                ? Palette.gold : Palette.coral).opacity(0.6))
        }
    }

    private var metricsRow: some View {
        HStack(spacing: 20) {
            MetricChip(label: "STATE", value: sensor.state)
            if let pct = sensor.batteryPct {
                MetricChip(label: "BATTERY", value: "\(Int(pct))%")
            }
            MetricChip(label: "ODR", value: "\(sensor.odr) Hz")
            if !sensor.firmware.isEmpty {
                MetricChip(label: "FW", value: sensor.firmware)
            }
            Spacer()
        }
        .padding(.leading, 48)
    }

    private var statusBadges: some View {
        HStack(spacing: 8) {
            StatusBadge(label: "SD", ok: sensor.sdOk)
            StatusBadge(label: "Cal", ok: sensor.calValid)
            StatusBadge(label: "Clock", ok: sensor.clockSynced)
            Spacer()
        }
        .padding(.leading, 48)
    }

    private var assignRow: some View {
        let assigned = vm.ui.athletes.first { $0.id == sensor.assignedAthleteId }
        let label: String = {
            if let a = assigned { return "#\(a.jersey) \(a.name)" }
            if !sensor.player.isEmpty {
                let jersey = sensor.jersey.map { "#\($0) " } ?? ""
                return "\(jersey)\(sensor.player)"
            }
            return "Assign athlete"
        }()
        return HStack {
            Menu {
                Button("— Unassign —") {
                    vm.assignSensor(sensorId: sensor.id, athleteId: nil)
                }
                ForEach(vm.ui.athletes) { a in
                    Button("#\(a.jersey) \(a.name) (\(a.team))") {
                        vm.assignSensor(sensorId: sensor.id, athleteId: a.id)
                    }
                }
            } label: {
                GhostButton(title: label) {}
                    .allowsHitTesting(false)
            }
            Spacer()
        }
        .padding(.leading, 48)
    }

    private var actionButtons: some View {
        HStack(spacing: 8) {
            Button {
                vm.refreshSensor(sensorId: sensor.id)
            } label: {
                Image(systemName: "arrow.clockwise")
                    .padding(10)
                    .background(Palette.teal.opacity(0.15))
                    .foregroundStyle(Palette.teal)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            Button {
                vm.calibrateSensor(sensorId: sensor.id)
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .padding(10)
                    .background(Palette.gold.opacity(0.1))
                    .foregroundStyle(Palette.gold)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .disabled(!sensor.isConnected)
        }
        .padding(.leading, 48)
    }
}

struct MetricChip: View {
    let label: String
    let value: String
    var body: some View {
        VStack(spacing: 1) {
            Text(value).font(.system(size: 12, weight: .semibold,
                                      design: .rounded))
                .foregroundStyle(Palette.textPrimary)
            Text(label).font(.system(size: 9, weight: .bold, design: .rounded))
                .tracking(1.0)
                .foregroundStyle(Palette.textMuted)
        }
    }
}

struct StatusBadge: View {
    let label: String
    let ok: Bool
    var body: some View {
        HStack(spacing: 4) {
            GlowDot(color: ok ? Palette.teal : Palette.coral,
                    glowColor: (ok ? Palette.teal : Palette.coral).opacity(0.5),
                    size: 6)
            Text(label).font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(ok ? Palette.teal : Palette.coral)
        }
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill((ok ? Palette.teal : Palette.coral).opacity(0.1))
        )
    }
}
