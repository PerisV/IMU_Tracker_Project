import Foundation

extension CoachViewModel {
    // MARK: - profile sync (assign follow-up)

    func syncProfile(sensor: SensorDevice, athlete: Athlete) async {
        let label = ui.sessionLabel.isEmpty ? sensor.sessionLabel : ui.sessionLabel
        do {
            try await sensorApi.updateAthleteProfile(
                ipOrUrl: sensor.ipAddress, athlete: athlete,
                odr: sensor.odr, sessionLabel: label)
            var existing = sensor
            existing.assignedAthleteId = athlete.id
            existing.selected = true
            let verified = try await sensorApi.fetchStatus(
                ipOrUrl: sensor.ipAddress, existing: existing)
            guard Self.athleteMatchesSensor(athlete: athlete, sensor: verified) else {
                throw URLError(.cannotParseResponse)
            }
            var reconciled = verified
            reconciled.assignedAthleteId = athlete.id
            reconciled.selected = true
            ui.sensors = Self.upsertSensor(sensors: ui.sensors,
                                           sensor: reconciled,
                                           athletes: ui.athletes)
            ui.statusMessage =
                "Assigned #\(athlete.jersey) \(athlete.name) to \(sensor.id)."
        } catch {
            ui.statusMessage =
                "Saved locally, but \(sensor.id) did not confirm the new player."
        }
        ui.isBusy = false
        persistState()
    }

    // MARK: - scan / manual add / refresh

    func scanSensors() {
        let net = NetworkHelper.detectNetwork()
        let prefixes = net.prefixes.isEmpty ? [ui.scanPrefix] : net.prefixes
        let broadcasts = net.broadcastAddresses.isEmpty
            ? ["192.168.4.255"] : net.broadcastAddresses
        let rememberedIps = ui.sensors.map { $0.ipAddress } + [ui.manualSensorIp]

        ui.scanPrefix = prefixes.first ?? ui.scanPrefix
        ui.networkSsid = net.ssid
        ui.networkPrefixes = prefixes
        ui.networkBroadcastAddresses = broadcasts
        ui.isHotspot = net.isHotspot
        ui.isScanning = true
        let scanTargets = prefixes.map { "\($0).*" }.joined(separator: ", ")
        ui.statusMessage = "Scanning \(scanTargets) for IMU sensors..."

        Task {
            let discovered = await sensorApi.discoverSensors(
                prefixes: prefixes, rememberedIps: rememberedIps)
            let merged = Self.mergeSensors(
                existing: ui.sensors, discovered: discovered,
                athletes: ui.athletes)
            ui.sensors = merged
            ui.isScanning = false
            ui.statusMessage = merged.isEmpty
                ? "No sensors found on the current network."
                : "Found \(merged.filter { $0.isConnected }.count) sensor(s)."
            persistState()
        }
    }

    func addOrRefreshManualSensor() {
        let target = ui.manualSensorIp.trimmingCharacters(in: .whitespacesAndNewlines)
        if target.isEmpty {
            ui.statusMessage = "Enter a sensor IP address first."
            return
        }
        ui.isBusy = true
        ui.statusMessage = "Checking sensor at \(target)..."

        Task {
            let current = ui.sensors.first {
                $0.ipAddress == target || $0.id == target
            }
            let refreshed = try? await sensorApi.fetchStatus(
                ipOrUrl: target, existing: current)
            if let refreshed {
                ui.sensors = Self.upsertSensor(
                    sensors: ui.sensors, sensor: refreshed,
                    athletes: ui.athletes)
                ui.statusMessage = "Connected to \(refreshed.id)."
            } else {
                ui.statusMessage = "Could not connect to \(target)."
            }
            ui.isBusy = false
            persistState()
        }
    }

    func refreshSensor(sensorId: String) {
        guard let sensor = ui.sensors.first(where: { $0.id == sensorId })
        else { return }

        Task {
            let refreshed = try? await sensorApi.fetchStatus(
                ipOrUrl: sensor.ipAddress, existing: sensor)
            if let refreshed {
                ui.sensors = Self.upsertSensor(
                    sensors: ui.sensors, sensor: refreshed,
                    athletes: ui.athletes)
                ui.statusMessage = "\(sensor.id) refreshed."
            } else {
                var offline = sensor
                offline.isConnected = false
                offline.state = "offline"
                ui.sensors = Self.upsertSensor(
                    sensors: ui.sensors, sensor: offline,
                    athletes: ui.athletes)
                ui.statusMessage = "\(sensor.id) is offline."
            }
            persistState()
        }
    }

    func refreshLiveMetrics() {
        let targets = Self.readySessionSensors(state: ui).isEmpty
            ? ui.sensors.filter { $0.isConnected }
            : Self.readySessionSensors(state: ui)
        if targets.isEmpty { return }

        Task {
            let refreshed = await withTaskGroup(of: SensorDevice.self) { group in
                for s in targets {
                    group.addTask { [sensorApi] in
                        (try? await sensorApi.fetchStatus(
                            ipOrUrl: s.ipAddress, existing: s, live: true)) ?? s
                    }
                }
                var out: [SensorDevice] = []
                for await d in group { out.append(d) }
                return out
            }
            var merged = ui.sensors
            for s in refreshed {
                merged = Self.upsertSensor(
                    sensors: merged, sensor: s, athletes: ui.athletes)
            }
            ui.sensors = merged
        }
    }

    func calibrateSensor(sensorId: String) {
        guard let sensor = ui.sensors.first(where: { $0.id == sensorId })
        else { return }
        Task {
            do {
                try await sensorApi.calibrate(ipOrUrl: sensor.ipAddress)
                ui.statusMessage = "Calibration restart sent to \(sensor.id)."
            } catch {
                ui.statusMessage = "Calibration command failed for \(sensor.id)."
            }
        }
    }
}
