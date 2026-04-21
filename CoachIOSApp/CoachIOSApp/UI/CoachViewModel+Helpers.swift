import Foundation

extension CoachViewModel {
    static func removeLegacySeeded(_ athletes: [Athlete]) -> [Athlete] {
        let legacy: Set<String> = [
            "u16|sam okoro|4|cb",
            "u16|ayo mensah|8|cm",
            "u16|kofi diallo|11|rw",
        ]
        return athletes.filter { a in
            let key = "\(a.team.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())|"
                + "\(a.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())|"
                + "\(a.jersey)|"
                + "\(a.position.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())"
            return !legacy.contains(key)
        }
    }

    static func mergeSensors(existing: [SensorDevice],
                             discovered: [SensorDevice],
                             athletes: [Athlete]) -> [SensorDevice] {
        let keyOf: (SensorDevice) -> String = {
            $0.id.isEmpty ? $0.ipAddress : $0.id
        }
        let existingMap = Dictionary(uniqueKeysWithValues:
            existing.map { (keyOf($0), $0) })
        let discoveredKeys = Set(discovered.map(keyOf))
        var merged: [SensorDevice] = discovered.map { fresh in
            let cur = existingMap[keyOf(fresh)]
            return syncSensorWithRoster(
                sensor: fresh, athletes: athletes,
                preferredAthleteId: cur?.assignedAthleteId
                    ?? fresh.assignedAthleteId,
                keepSelected: cur?.selected ?? fresh.selected)
        }
        for stale in existing where !discoveredKeys.contains(keyOf(stale)) {
            var m = stale
            m.isConnected = false
            m.state = "offline"
            merged.append(syncSensorWithRoster(
                sensor: m, athletes: athletes,
                preferredAthleteId: m.assignedAthleteId,
                keepSelected: m.selected))
        }
        return merged.sorted {
            sortKey($0) < sortKey($1)
        }
    }

    static func upsertSensor(sensors: [SensorDevice],
                             sensor: SensorDevice,
                             athletes: [Athlete]) -> [SensorDevice] {
        let key = sensor.id.isEmpty ? sensor.ipAddress : sensor.id
        var updated = sensors
        let idx = updated.firstIndex {
            ($0.id.isEmpty ? $0.ipAddress : $0.id) == key
        }
        let reconciled = syncSensorWithRoster(
            sensor: sensor, athletes: athletes,
            preferredAthleteId: sensor.assignedAthleteId,
            keepSelected: sensor.selected || (idx.map { updated[$0].selected } ?? false))
        if let idx {
            updated[idx] = reconciled
        } else {
            updated.append(reconciled)
        }
        return updated.sorted { sortKey($0) < sortKey($1) }
    }

    private static func sortKey(_ s: SensorDevice) -> String {
        if !s.player.isEmpty { return s.player }
        if !s.id.isEmpty { return s.id }
        return s.ipAddress
    }

    static func readySessionSensors(state: CoachUiState) -> [SensorDevice] {
        let explicit = state.sensors.filter { $0.selected && $0.isConnected }
        if !explicit.isEmpty { return explicit }
        return state.sensors.filter {
            $0.isConnected
                && ($0.assignedAthleteId != nil || !$0.player.isEmpty)
        }
    }

    static func syncSensorWithRoster(sensor: SensorDevice,
                                     athletes: [Athlete],
                                     preferredAthleteId: String?,
                                     keepSelected: Bool) -> SensorDevice {
        let sensorName = sensor.player.trimmingCharacters(in: .whitespacesAndNewlines)
        let rosterMatch = athletes.first {
            $0.name.trimmingCharacters(in: .whitespacesAndNewlines)
                .caseInsensitiveCompare(sensorName) == .orderedSame
        }
        let final: Athlete? = {
            if sensor.isConnected && !sensorName.isEmpty {
                let pref = preferredAthleteId.flatMap { id in
                    athletes.first { $0.id == id }
                }
                if let pref, pref.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    .caseInsensitiveCompare(sensorName) != .orderedSame {
                    return rosterMatch
                }
                return pref ?? rosterMatch
                    ?? athletes.first { athleteMatchesSensor(athlete: $0, sensor: sensor) }
            } else {
                return preferredAthleteId.flatMap { id in
                    athletes.first { $0.id == id }
                } ?? athletes.first {
                    athleteMatchesSensor(athlete: $0, sensor: sensor)
                }
            }
        }()
        let resolvedId = final?.id
            ?? ((sensor.isConnected && !sensorName.isEmpty) ? nil : preferredAthleteId)
        var m = sensor
        if let f = final {
            m.team = f.team
            m.player = f.name
            m.jersey = f.jersey
            m.position = f.position
        }
        m.assignedAthleteId = resolvedId
        m.selected = keepSelected
            || (sensor.isConnected
                && (resolvedId != nil || !sensor.player.isEmpty))
        return m
    }

    static func athleteMatchesSensor(athlete: Athlete,
                                     sensor: SensorDevice) -> Bool {
        if sensor.player.isEmpty && sensor.jersey == nil { return false }
        let sameName = !sensor.player.isEmpty
            && sensor.player.trimmingCharacters(in: .whitespacesAndNewlines)
                .caseInsensitiveCompare(
                    athlete.name.trimmingCharacters(in: .whitespacesAndNewlines))
                == .orderedSame
        let sameJersey = sensor.jersey != nil && sensor.jersey == athlete.jersey
        let sameTeam = sensor.team.isEmpty || athlete.team.isEmpty
            || sensor.team.trimmingCharacters(in: .whitespacesAndNewlines)
                .caseInsensitiveCompare(
                    athlete.team.trimmingCharacters(in: .whitespacesAndNewlines))
                == .orderedSame
        return sameTeam && (sameName || sameJersey)
    }
}
