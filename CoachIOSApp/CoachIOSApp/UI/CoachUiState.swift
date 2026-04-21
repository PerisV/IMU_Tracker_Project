import Foundation

struct CoachUiState {
    var athletes: [Athlete] = []
    var sensors: [SensorDevice] = []
    var sessions: [SessionRecord] = []
    var availableTags: [String] = defaultTagLibrary()
    var selectedTags: Set<String> = []
    var scanPrefix: String = "192.168.4"
    var networkSsid: String = "Wi-Fi"
    var networkPrefixes: [String] = ["192.168.4"]
    var networkBroadcastAddresses: [String] = ["192.168.4.255"]
    var manualSensorIp: String = ""
    var sessionLabel: String = "Training"
    var sessionNotes: String = ""
    var isHotspot: Bool = false
    var isScanning: Bool = false
    var isBusy: Bool = false
    var isSessionRunning: Bool = false
    var activeSessionStartedAt: Int64? = nil
    var activeSessionSensorIds: Set<String> = []
    var statusMessage: String = "Ready for sensor discovery."
    var lastExportPath: String? = nil
    var selectedReportDate: Date? = nil
}
