import Foundation

struct Athlete: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var team: String = ""
    var name: String = ""
    var jersey: Int = 1
    var position: String = "CM"
}

struct SensorDevice: Codable, Identifiable, Hashable {
    var id: String = ""
    var ipAddress: String = ""
    var team: String = "U16"
    var player: String = ""
    var jersey: Int? = nil
    var position: String = "CM"
    var odr: Int = 100
    var sessionLabel: String = "Training"
    var sessionTimeSeconds: Int = 0
    var playerLoad: Float = 0
    var playerLoadPerMin: Float = 0
    var playerLoadPeak: Float = 0
    var intensityZone: Int = 0
    var estimatedSpeedMps: Float = 0
    var cumulativeDistanceM: Float = 0
    var highIntensityDistanceM: Float = 0
    var jumpCount: Int = 0
    var highRotationCount: Int = 0
    var temperatureC: Float? = nil
    var sampleCount: Int = 0
    var t0Synced: Bool = false
    var batteryPct: Float? = nil
    var wifiMode: String = ""
    var wifiSsid: String = ""
    var firmware: String = ""
    var sdOk: Bool = false
    var calValid: Bool = false
    var clockSynced: Bool = false
    var state: String = "offline"
    var isConnected: Bool = false
    var assignedAthleteId: String? = nil
    var selected: Bool = false
    var lastSeenEpochMs: Int64 = Int64(Date().timeIntervalSince1970 * 1000)
}

struct SessionRecord: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var athleteId: String? = nil
    var athleteName: String = "Unassigned"
    var team: String = ""
    var jersey: Int? = nil
    var position: String = ""
    var sensorId: String = ""
    var sensorIp: String = ""
    var sessionLabel: String = "Training"
    var tags: [String] = []
    var notes: String = ""
    var startedAtEpochMs: Int64 = 0
    var endedAtEpochMs: Int64 = 0
    var durationMs: Int64 = 0
    var playerLoad: Float = 0
    var cumulativeDistanceM: Float = 0
    var highIntensityDistanceM: Float = 0
    var jumpCount: Int = 0
    var highRotationCount: Int = 0
}

struct SavedAppState: Codable {
    var athletes: [Athlete] = []
    var sensors: [SensorDevice] = []
    var sessions: [SessionRecord] = []
    var tagLibrary: [String] = defaultTagLibrary()
}

func defaultTagLibrary() -> [String] {
    ["Warm-up", "Drill", "Conditioning", "Match", "Recovery", "Rehab"]
}
