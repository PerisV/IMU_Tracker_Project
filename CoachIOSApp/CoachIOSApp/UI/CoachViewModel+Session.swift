import Foundation

extension CoachViewModel {
    // MARK: - session start / stop

    func startSelectedSession() {
        let selected = Self.readySessionSensors(state: ui)
        if selected.isEmpty {
            ui.statusMessage = "Assign or select at least one connected sensor."
            return
        }
        ui.isBusy = true
        ui.statusMessage = "Starting session on ready sensors..."

        Task {
            let startTime = Int64(Date().timeIntervalSince1970 * 1000)
            if selected.count > 1 {
                await sensorApi.broadcastSessionStart(
                    label: ui.sessionLabel, t0UnixMs: startTime,
                    broadcastAddresses: ui.networkBroadcastAddresses)
            }
            var ok = Set<String>()
            for s in selected {
                do {
                    try await sensorApi.startSession(
                        ipOrUrl: s.ipAddress, label: ui.sessionLabel)
                    ok.insert(s.id)
                } catch {}
            }
            ui.sensors = ui.sensors.map { s in
                var m = s
                if ok.contains(m.id) {
                    m.state = "RECORDING"
                    m.selected = true
                }
                return m
            }
            ui.isBusy = false
            ui.isSessionRunning = !ok.isEmpty
            ui.activeSessionStartedAt = ok.isEmpty ? nil : startTime
            ui.activeSessionSensorIds = ok
            ui.statusMessage = ok.isEmpty
                ? "Session start failed."
                : "Session started on \(ok.count) sensor(s)."
            persistState()
        }
    }

    func stopActiveSession() {
        guard let startedAt = ui.activeSessionStartedAt else {
            ui.statusMessage = "No active session to stop."; return
        }
        let activeSensors = ui.sensors.filter {
            ui.activeSessionSensorIds.contains($0.id)
        }
        if activeSensors.isEmpty {
            ui.statusMessage = "No active sensors were tracked for this session."
            return
        }
        ui.isBusy = true
        ui.statusMessage = "Stopping session and saving summary..."

        Task {
            await sensorApi.broadcastSessionStop(
                broadcastAddresses: ui.networkBroadcastAddresses)
            for s in activeSensors {
                _ = try? await sensorApi.stopSession(ipOrUrl: s.ipAddress)
            }
            let endedAt = Int64(Date().timeIntervalSince1970 * 1000)
            let newRecords: [SessionRecord] = activeSensors.map { sensor in
                let athlete = ui.athletes.first { $0.id == sensor.assignedAthleteId }
                return SessionRecord(
                    athleteId: athlete?.id,
                    athleteName: athlete?.name
                        ?? (sensor.player.isEmpty ? "Unassigned" : sensor.player),
                    team: athlete?.team ?? sensor.team,
                    jersey: athlete?.jersey ?? sensor.jersey,
                    position: athlete?.position ?? sensor.position,
                    sensorId: sensor.id, sensorIp: sensor.ipAddress,
                    sessionLabel: ui.sessionLabel,
                    tags: ui.selectedTags.sorted(),
                    notes: ui.sessionNotes,
                    startedAtEpochMs: startedAt,
                    endedAtEpochMs: endedAt,
                    durationMs: endedAt - startedAt,
                    playerLoad: sensor.playerLoad,
                    cumulativeDistanceM: sensor.cumulativeDistanceM,
                    highIntensityDistanceM: sensor.highIntensityDistanceM,
                    jumpCount: sensor.jumpCount,
                    highRotationCount: sensor.highRotationCount)
            }
            ui.sessions = (newRecords + ui.sessions)
                .sorted { $0.startedAtEpochMs > $1.startedAtEpochMs }
            ui.sensors = ui.sensors.map { s in
                var m = s
                if ui.activeSessionSensorIds.contains(m.id) { m.state = "IDLE" }
                return m
            }
            ui.isBusy = false
            ui.isSessionRunning = false
            ui.activeSessionStartedAt = nil
            ui.activeSessionSensorIds = []
            ui.selectedTags = []
            ui.sessionNotes = ""
            ui.statusMessage =
                "Session stopped. \(newRecords.count) summary record(s) saved."
            persistState()
        }
    }

    // MARK: - reports

    func exportIndividualReport(athleteId: String) -> URL? {
        guard let athlete = ui.athletes.first(where: { $0.id == athleteId })
        else { return nil }
        let sessions = ui.sessions.filter { $0.athleteId == athleteId }
        let url = ReportExporter.exportIndividualCSV(
            athlete: athlete, sessions: sessions)
        ui.lastExportPath = url?.path
        ui.statusMessage = "Individual report exported for \(athlete.name)."
        return url
    }

    func exportTeamSummary(teamFilter: String?) -> URL? {
        let url = ReportExporter.exportTeamCSV(
            athletes: ui.athletes, sessions: ui.sessions,
            teamFilter: teamFilter, reportDate: ui.selectedReportDate)
        ui.lastExportPath = url?.path
        let suffix = (teamFilter?.isEmpty == false && teamFilter != "All")
            ? " for \(teamFilter!)" : ""
        ui.statusMessage = "Team summary exported\(suffix)."
        return url
    }

    func exportTeamPdf(teamFilter: String?) -> URL? {
        let url = ReportExporter.exportTeamPDF(
            athletes: ui.athletes, sessions: ui.sessions,
            teamFilter: teamFilter, reportDate: ui.selectedReportDate)
        ui.lastExportPath = url?.path
        let suffix = (teamFilter?.isEmpty == false && teamFilter != "All")
            ? " for \(teamFilter!)" : ""
        ui.statusMessage = "Team PDF ready to share\(suffix)."
        return url
    }

    // MARK: - persistence

    func persistState() {
        repository.saveState(SavedAppState(
            athletes: ui.athletes,
            sensors: ui.sensors,
            sessions: ui.sessions,
            tagLibrary: ui.availableTags))
    }
}
