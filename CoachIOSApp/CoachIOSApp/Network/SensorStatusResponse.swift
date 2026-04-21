import Foundation

/// DTO matching `SensorApi.kt` → `SensorStatusResponse`.
struct SensorStatusResponse: Decodable {
    let device_id: String?
    let firmware: String?
    let wifi_mode: String?
    let wifi_ssid: String?
    let team: String?
    let player: String?
    let jersey: Int?
    let position: String?
    let odr: Int?
    let session: String?
    let session_time: Int?
    let player_load: Float?
    let pl_per_min: Float?
    let pl_peak: Float?
    let zone: Int?
    let estimated_speed: Float?
    let cumulative_distance: Float?
    let high_intensity_distance: Float?
    let jump_count: Int?
    let high_rotation_count: Int?
    let temp: Float?
    let samples: Int?
    let t0_synced: Bool?
    let battery_pct: Float?
    let sd_ok: Bool?
    let cal_valid: Bool?
    let clock_synced: Bool?
    let state: String?

    func toSensorDevice(ipAddress: String,
                        existing: SensorDevice?) -> SensorDevice {
        var s = existing ?? SensorDevice()
        s.id = (device_id?.isEmpty == false ? device_id! : ipAddress)
        s.ipAddress = ipAddress
        s.team = team ?? s.team
        s.player = player ?? s.player
        s.jersey = jersey ?? s.jersey
        s.position = position ?? s.position
        s.odr = odr ?? s.odr
        s.sessionLabel = session ?? s.sessionLabel
        s.sessionTimeSeconds = session_time ?? 0
        s.playerLoad = player_load ?? 0
        s.playerLoadPerMin = pl_per_min ?? 0
        s.playerLoadPeak = pl_peak ?? 0
        s.intensityZone = zone ?? 0
        s.estimatedSpeedMps = estimated_speed ?? 0
        s.cumulativeDistanceM = cumulative_distance ?? 0
        s.highIntensityDistanceM = high_intensity_distance ?? 0
        s.jumpCount = jump_count ?? 0
        s.highRotationCount = high_rotation_count ?? 0
        s.temperatureC = temp
        s.sampleCount = samples ?? 0
        s.t0Synced = t0_synced ?? false
        s.batteryPct = battery_pct
        s.wifiMode = wifi_mode ?? ""
        s.wifiSsid = wifi_ssid ?? ""
        s.firmware = firmware ?? ""
        s.sdOk = sd_ok ?? false
        s.calValid = cal_valid ?? false
        s.clockSynced = clock_synced ?? false
        s.state = state ?? "unknown"
        s.isConnected = true
        s.lastSeenEpochMs = Int64(Date().timeIntervalSince1970 * 1000)
        return s
    }
}

struct StorageStatus: Decodable {
    let total_mb: Int?
    let free_mb: Int?
    let used_mb: Int?
}

struct StorageFiles: Decodable {
    let files: [StorageFile]
}

struct StorageFile: Decodable, Identifiable, Hashable {
    var id: String { name }
    let name: String
    let size: Int
}
