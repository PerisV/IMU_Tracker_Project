import SwiftUI

struct HistoryScreen: View {
    @Bindable var vm: CoachViewModel
    @State private var showDatePicker = false
    @State private var shareItem: ShareItem? = nil
    @State private var showIndividualMenu = false

    var body: some View {
        let filtered = filteredSessions()
        let totalMinutes = Double(filtered.reduce(0) { $0 + $1.durationMs }) / 60_000
        let athleteCount = Set(filtered.compactMap { $0.athleteId }).count

        ScrollView {
            VStack(spacing: 12) {
                Spacer().frame(height: 8)
                dateFilter

                HStack(spacing: 10) {
                    KpiCard(value: "\(filtered.count)",
                            label: "Sessions", accent: Palette.teal)
                    KpiCard(value: "\(athleteCount)",
                            label: "Athletes", accent: Palette.gold)
                    KpiCard(value: String(format: "%.0f", totalMinutes),
                            label: "Total Min", accent: Palette.blue)
                }

                SectionHeader(title: "Export")
                exportRow(filtered: filtered)

                if let path = vm.ui.lastExportPath {
                    Text("Saved: \(path)")
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(Palette.teal)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                SectionHeader(title: vm.ui.selectedReportDate != nil
                              ? "Sessions for \(shortDate(vm.ui.selectedReportDate!))"
                              : "Recent Sessions")
                if filtered.isEmpty {
                    EmptyState(title: "No sessions found",
                               subtitle: vm.ui.selectedReportDate != nil
                               ? "No sessions recorded on this date."
                               : "Start a session from the Session tab to see history here.")
                }
                ForEach(filtered) { s in SessionRow(session: s) }

                Spacer().frame(height: 16)
            }
            .padding(.horizontal, 16)
        }
        .background(Palette.navy.ignoresSafeArea())
        .sheet(isPresented: $showDatePicker) {
            DatePickerSheet(date: vm.ui.selectedReportDate ?? Date()) { d in
                vm.updateReportDate(d)
                showDatePicker = false
            } onCancel: { showDatePicker = false }
                .presentationDetents([.medium])
        }
        .sheet(item: $shareItem) { item in ShareSheet(items: [item.url]) }
    }

    private func exportRow(filtered: [SessionRecord]) -> some View {
        HStack(spacing: 8) {
            TealButton(title: "Team PDF", systemImage: "square.and.arrow.up",
                       enabled: !filtered.isEmpty && !vm.ui.isBusy) {
                if let url = vm.exportTeamPdf(teamFilter: nil) {
                    shareItem = ShareItem(url: url)
                }
            }
            GhostButton(title: "Team CSV", systemImage: "person.3",
                        enabled: !filtered.isEmpty) {
                _ = vm.exportTeamSummary(teamFilter: nil)
            }
            Menu {
                ForEach(vm.ui.athletes) { a in
                    Button("#\(a.jersey) \(a.name)") {
                        _ = vm.exportIndividualReport(athleteId: a.id)
                    }
                }
            } label: {
                GhostButton(title: "Individual", systemImage: "person") {}
                    .allowsHitTesting(false)
            }
            .disabled(vm.ui.athletes.isEmpty || filtered.isEmpty)
        }
    }

    private var dateFilter: some View {
        GlassCard(onTap: { showDatePicker = true }) {
            HStack {
                Image(systemName: "calendar")
                    .foregroundStyle(Palette.teal)
                VStack(alignment: .leading, spacing: 2) {
                    Text("REPORT DATE").font(AppFont.label).tracking(1.2)
                        .foregroundStyle(Palette.textMuted)
                    Text(vm.ui.selectedReportDate.map(longDate) ?? "All Sessions")
                        .font(AppFont.bodyStrong)
                        .foregroundStyle(vm.ui.selectedReportDate != nil
                                         ? Palette.teal : Palette.textPrimary)
                }
                Spacer()
                if vm.ui.selectedReportDate != nil {
                    Button {
                        vm.updateReportDate(nil)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Palette.coral)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func filteredSessions() -> [SessionRecord] {
        guard let date = vm.ui.selectedReportDate else { return vm.ui.sessions }
        let f = DateFormatter(); f.dateFormat = "yyyyMMdd"
        let target = f.string(from: date)
        return vm.ui.sessions.filter {
            f.string(from: Date(timeIntervalSince1970:
                TimeInterval($0.startedAtEpochMs) / 1000)) == target
        }
    }

    private func shortDate(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "dd MMM"; return f.string(from: d)
    }
    private func longDate(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "dd MMM yyyy"; return f.string(from: d)
    }
}

struct ShareItem: Identifiable {
    let url: URL
    var id: String { url.absoluteString }
}
