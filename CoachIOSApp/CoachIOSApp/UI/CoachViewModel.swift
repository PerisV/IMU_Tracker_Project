import Foundation
import Observation

@Observable
@MainActor
final class CoachViewModel {
    private let repository = AppRepository()
    private let sensorApi = SensorApi()

    var ui: CoachUiState = CoachUiState()

    init() {
        let saved = repository.loadState()
        let athletes = Self.removeLegacySeeded(saved.athletes)
        let net = NetworkHelper.detectNetwork()
        let prefixes = net.prefixes.isEmpty ? ["192.168.4"] : net.prefixes
        let broadcasts = net.broadcastAddresses.isEmpty
            ? ["192.168.4.255"] : net.broadcastAddresses
        let restored = saved.sensors.map { s in
            Self.syncSensorWithRoster(
                sensor: s, athletes: athletes,
                preferredAthleteId: s.assignedAthleteId,
                keepSelected: s.selected)
        }
        ui = CoachUiState(
            athletes: athletes,
            sensors: restored,
            sessions: saved.sessions.sorted { $0.startedAtEpochMs > $1.startedAtEpochMs },
            availableTags: saved.tagLibrary.isEmpty
                ? defaultTagLibrary() : saved.tagLibrary,
            scanPrefix: prefixes.first ?? "192.168.4",
            networkSsid: net.ssid,
            networkPrefixes: prefixes,
            networkBroadcastAddresses: broadcasts,
            isHotspot: net.isHotspot,
            statusMessage: "Loaded coach workspace.")
        if athletes.count != saved.athletes.count { persistState() }
    }

    // MARK: - trivial setters

    func updateScanPrefix(_ v: String)     { ui.scanPrefix = v }
    func updateManualSensorIp(_ v: String) { ui.manualSensorIp = v }
    func updateSessionLabel(_ v: String)   { ui.sessionLabel = v }
    func updateSessionNotes(_ v: String)   { ui.sessionNotes = v }
    func updateReportDate(_ d: Date?)      { ui.selectedReportDate = d }

    func toggleTag(_ tag: String) {
        if ui.selectedTags.contains(tag) { ui.selectedTags.remove(tag) }
        else { ui.selectedTags.insert(tag) }
    }

    func addCustomTag(_ tag: String) {
        let clean = tag.trimmingCharacters(in: .whitespacesAndNewlines)
        if clean.isEmpty { return }
        var lib = Set(ui.availableTags); lib.insert(clean)
        ui.availableTags = Array(lib).sorted()
        ui.selectedTags.insert(clean)
        persistState()
    }

    // MARK: - roster

    func addAthlete(team: String, name: String, jersey: Int, position: String) {
        let t = team.trimmingCharacters(in: .whitespacesAndNewlines)
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty || n.isEmpty {
            ui.statusMessage = "Team and athlete name are required."
            return
        }
        let pos = position.trimmingCharacters(in: .whitespacesAndNewlines)
        let athlete = Athlete(team: t, name: n,
                              jersey: max(1, min(99, jersey)),
                              position: pos.isEmpty ? "CM" : pos)
        ui.athletes = (ui.athletes + [athlete]).sorted {
            ($0.team, $0.jersey) < ($1.team, $1.jersey)
        }
        ui.statusMessage = "Added \(athlete.name) to the roster."
        persistState()
    }

    func deleteAthlete(athleteId: String) {
        ui.sensors = ui.sensors.map { s in
            var m = s
            if m.assignedAthleteId == athleteId { m.assignedAthleteId = nil }
            return m
        }
        ui.athletes.removeAll { $0.id == athleteId }
        ui.statusMessage = "Removed athlete from roster."
        persistState()
    }

    func toggleSensorSelection(sensorId: String, isSelected: Bool) {
        ui.sensors = ui.sensors.map { s in
            var m = s
            if m.id == sensorId { m.selected = isSelected }
            return m
        }
        persistState()
    }

    // MARK: - assignment

    func assignSensor(sensorId: String, athleteId: String?) {
        guard let sensor = ui.sensors.first(where: { $0.id == sensorId }) else { return }
        let athlete = ui.athletes.first(where: { $0.id == athleteId })

        ui.sensors = ui.sensors.map { existing in
            guard existing.id == sensorId else { return existing }
            var local = existing
            if let a = athlete {
                local.team = a.team
                local.player = a.name
                local.jersey = a.jersey
                local.position = a.position
                local.assignedAthleteId = a.id
                local.selected = true
            } else {
                local.player = ""
                local.jersey = nil
                local.assignedAthleteId = nil
                local.selected = false
            }
            return Self.syncSensorWithRoster(
                sensor: local, athletes: ui.athletes,
                preferredAthleteId: athleteId,
                keepSelected: local.selected)
        }
        ui.isBusy = sensor.isConnected && athlete != nil
        if athlete == nil {
            ui.statusMessage = "Sensor unassigned."
        } else if sensor.isConnected {
            ui.statusMessage = "Syncing \(athlete!.name) to \(sensor.id)..."
        } else {
            ui.statusMessage = "Assigned \(athlete!.name). Reconnect the sensor to sync it."
        }
        persistState()

        guard sensor.isConnected, let athlete else { return }
        Task { await self.syncProfile(sensor: sensor, athlete: athlete) }
    }
}
