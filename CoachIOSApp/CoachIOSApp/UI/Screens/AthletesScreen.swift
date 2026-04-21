import SwiftUI

struct AthletesScreen: View {
    @Bindable var vm: CoachViewModel
    @State private var showForm = false
    @State private var newName = ""
    @State private var newTeam = ""
    @State private var newJersey = "1"
    @State private var newPosition = "CM"

    var body: some View {
        let teams = Set(vm.ui.athletes.map { $0.team }).sorted()
        let assigned = vm.ui.sensors.filter { $0.assignedAthleteId != nil }.count

        ScrollView {
            VStack(spacing: 12) {
                Spacer().frame(height: 8)

                HStack(spacing: 10) {
                    KpiCard(value: "\(vm.ui.athletes.count)",
                            label: "Athletes", accent: Palette.teal)
                    KpiCard(value: "\(teams.count)",
                            label: "Teams", accent: Palette.gold)
                    KpiCard(value: "\(assigned)",
                            label: "Assigned", accent: Palette.blue)
                }

                HStack {
                    SectionHeader(title: "Roster")
                    Spacer()
                    GhostButton(title: showForm ? "Cancel" : "Add Athlete",
                                systemImage: showForm ? "xmark" : "person.badge.plus") {
                        showForm.toggle()
                    }
                }

                if showForm { addForm }

                let grouped = Dictionary(grouping: vm.ui.athletes) { $0.team }
                if grouped.isEmpty {
                    EmptyState(title: "No athletes yet",
                               subtitle: "Add athletes to your roster to assign them to sensors.")
                }
                ForEach(grouped.keys.sorted(), id: \.self) { team in
                    SectionHeader(title: team)
                    ForEach(grouped[team] ?? []) { athlete in
                        AthleteCard(athlete: athlete, vm: vm)
                    }
                }

                Spacer().frame(height: 16)
            }
            .padding(.horizontal, 16)
        }
        .background(Palette.navy.ignoresSafeArea())
    }

    private var addForm: some View {
        GlassPanel {
            VStack(alignment: .leading, spacing: 12) {
                Text("NEW ATHLETE")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .tracking(1.4)
                    .foregroundStyle(Palette.textMuted)
                GlassTextField(title: "Name", text: $newName)
                HStack(spacing: 8) {
                    GlassTextField(title: "Team", text: $newTeam)
                    GlassTextField(title: "Jersey", text: $newJersey,
                                   keyboard: .numberPad)
                        .frame(maxWidth: 80)
                    GlassTextField(title: "Pos", text: $newPosition)
                        .frame(maxWidth: 90)
                }
                TealButton(title: "Save Athlete",
                           enabled: !newName.trimmingCharacters(in: .whitespaces).isEmpty) {
                    let j = Int(newJersey.filter(\.isNumber)) ?? 1
                    vm.addAthlete(team: newTeam, name: newName,
                                  jersey: j, position: newPosition)
                    newName = ""; newTeam = ""; newJersey = "1"
                    showForm = false
                }
            }
        }
    }
}

private struct AthleteCard: View {
    let athlete: Athlete
    @Bindable var vm: CoachViewModel

    var body: some View {
        let sensorCount = vm.ui.sensors.filter {
            $0.assignedAthleteId == athlete.id
        }.count
        let sessionCount = vm.ui.sessions.filter {
            $0.athleteId == athlete.id
        }.count

        GlassCard {
            HStack(spacing: 14) {
                Text("#\(athlete.jersey)")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(Palette.teal)
                    .frame(width: 44, height: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(LinearGradient(
                                colors: [Palette.teal.opacity(0.18),
                                         Palette.blue.opacity(0.12)],
                                startPoint: .leading, endPoint: .trailing))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Palette.teal.opacity(0.2), lineWidth: 1)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(athlete.name)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(Palette.textPrimary)
                    HStack(spacing: 8) {
                        Text(athlete.position)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(Palette.textSoft)
                            .padding(.horizontal, 8).padding(.vertical, 2)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(Color.white.opacity(0.06)))
                        Text("\(sensorCount) sensor · \(sessionCount) sessions")
                            .font(.system(size: 12, design: .rounded))
                            .foregroundStyle(Palette.textMuted)
                    }
                }
                Spacer()
                Button {
                    vm.deleteAthlete(athleteId: athlete.id)
                } label: {
                    Image(systemName: "trash")
                        .padding(10)
                        .background(Palette.coral.opacity(0.15))
                        .foregroundStyle(Palette.coral)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}
