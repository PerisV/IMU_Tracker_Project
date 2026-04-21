import SwiftUI

struct SessionScreen: View {
    @Bindable var vm: CoachViewModel
    @State private var customTag = ""
    @State private var elapsedSeconds: Int64 = 0
    @State private var timer: Timer? = nil

    var body: some View {
        let ready = CoachViewModel.readySessionSensors(state: vm.ui)

        ScrollView {
            VStack(spacing: 12) {
                Spacer().frame(height: 8)

                if vm.ui.isSessionRunning { activeBanner }

                SectionHeader(title: "Selected Sensors")
                GlassCard {
                    VStack(alignment: .leading, spacing: 6) {
                        if ready.isEmpty {
                            Text("No connected sensors ready yet — assign or select one in Devices.")
                                .font(.system(size: 12, design: .rounded))
                                .foregroundStyle(Palette.textMuted)
                        } else {
                            ForEach(ready) { s in
                                HStack(spacing: 8) {
                                    GlowDot(color: Palette.teal,
                                            glowColor: Palette.teal.opacity(0.5),
                                            size: 6)
                                    Text(sensorLabel(s))
                                        .font(.system(size: 12, design: .rounded))
                                        .foregroundStyle(Palette.textPrimary)
                                    Spacer()
                                }
                            }
                        }
                    }
                }

                SectionHeader(title: "Configuration")
                GlassTextField(title: "Session Label",
                               text: Binding(get: { vm.ui.sessionLabel },
                                             set: { vm.updateSessionLabel($0) }))

                SectionHeader(title: "Tags")
                tagCloud

                HStack(alignment: .bottom, spacing: 8) {
                    GlassTextField(title: "Custom Tag", text: $customTag)
                    GhostButton(title: "Add", systemImage: "plus",
                                enabled: !customTag.trimmingCharacters(in: .whitespaces).isEmpty
                                         && !vm.ui.isSessionRunning) {
                        vm.addCustomTag(customTag); customTag = ""
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("NOTES").font(AppFont.label).tracking(1.2)
                        .foregroundStyle(Palette.textMuted)
                    TextEditor(text: Binding(get: { vm.ui.sessionNotes },
                                             set: { vm.updateSessionNotes($0) }))
                        .scrollContentBackground(.hidden)
                        .foregroundStyle(Palette.textPrimary)
                        .frame(minHeight: 100)
                        .padding(8)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.white.opacity(0.04)))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(Palette.lineFaint, lineWidth: 1))
                }

                if vm.ui.isSessionRunning {
                    CoralButton(title: vm.ui.isBusy ? "Stopping…" : "Stop Session",
                                systemImage: "stop.fill", enabled: !vm.ui.isBusy) {
                        vm.stopActiveSession()
                    }
                    ForEach(vm.ui.sensors.filter {
                        vm.ui.activeSessionSensorIds.contains($0.id)
                    }) { s in
                        GlassCard {
                            HStack(spacing: 10) {
                                GlowDot(color: s.isConnected ? Palette.teal : Palette.coral)
                                VStack(alignment: .leading) {
                                    Text(s.id).font(AppFont.bodyStrong)
                                        .foregroundStyle(Palette.textPrimary)
                                    Text(s.state)
                                        .font(.system(size: 12, design: .rounded))
                                        .foregroundStyle(s.isConnected ? Palette.teal : Palette.coral)
                                }
                                Spacer()
                            }
                        }
                    }
                } else {
                    TealButton(title: vm.ui.isBusy ? "Starting…" : "Start Session",
                               systemImage: "play.fill",
                               enabled: !vm.ui.isBusy && !ready.isEmpty) {
                        vm.startSelectedSession()
                    }
                }

                Spacer().frame(height: 16)
            }
            .padding(.horizontal, 16)
        }
        .background(Palette.navy.ignoresSafeArea())
        .onAppear(perform: startTimer)
        .onDisappear { timer?.invalidate() }
    }

    private var tagCloud: some View {
        WrapHStack(spacing: 8) {
            ForEach(vm.ui.availableTags, id: \.self) { tag in
                TagChip(label: tag,
                        selected: vm.ui.selectedTags.contains(tag),
                        enabled: !vm.ui.isSessionRunning) {
                    vm.toggleTag(tag)
                }
            }
        }
    }

    private var activeBanner: some View {
        let minutes = elapsedSeconds / 60
        let seconds = elapsedSeconds % 60
        return HStack(spacing: 14) {
            GlowDot(color: Palette.coral,
                    glowColor: Palette.coral.opacity(0.7), size: 14)
            VStack(alignment: .leading, spacing: 2) {
                Text("SESSION ACTIVE")
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .tracking(1.4).foregroundStyle(Palette.coral)
                Text(String(format: "%d:%02d elapsed  ·  %d sensor(s)",
                            minutes, seconds, vm.ui.activeSessionSensorIds.count))
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(Palette.textMuted)
            }
            Spacer()
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(LinearGradient(
                    colors: [Palette.coral.opacity(0.22),
                             Palette.gold.opacity(0.10),
                             Palette.panelDark],
                    startPoint: .topLeading, endPoint: .bottomTrailing)))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Palette.coral.opacity(0.3), lineWidth: 1))
    }

    private func sensorLabel(_ s: SensorDevice) -> String {
        let athlete = vm.ui.athletes.first { $0.id == s.assignedAthleteId }
        var right = ""
        if let a = athlete { right = "  →  #\(a.jersey) \(a.name)" }
        else if !s.player.isEmpty {
            let jersey = s.jersey.map { "#\($0) " } ?? ""
            right = "  →  \(jersey)\(s.player)"
        }
        return "\(s.id.isEmpty ? s.ipAddress : s.id)\(right)"
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if let s = vm.ui.activeSessionStartedAt {
                elapsedSeconds = Int64(Date().timeIntervalSince1970 * 1000 - Double(s)) / 1000
            } else {
                elapsedSeconds = 0
            }
        }
    }
}
