# CoachIOSApp

Coach-side iOS replica of the Android `CoachAndroidApp` (SMART Physio IMU
tracker suite). Same 5-tab workflow — Devices, Athletes, Session, Live,
History — built with SwiftUI + modern Swift concurrency.

## Feature parity

| Android file | iOS equivalent |
|---|---|
| `CoachViewModel.kt` + `StateFlow<CoachUiState>` | `UI/CoachViewModel.swift` (`@MainActor` + `@Published`) |
| `data/AppRepository.kt` (JSON in `filesDir`) | `Data/AppRepository.swift` (JSON in Application Support) |
| `data/Models.kt` (`@Serializable`) | `Data/Models.swift` (`Codable`) |
| `data/ReportExporter.kt` (CSV) + `PdfReportGenerator.kt` | `Data/ReportExporter.swift` + `PDFReportGenerator.swift` |
| `network/NetworkHelper.kt` (subnet detect) | `Network/NetworkHelper.swift` (`getifaddrs` + CaptiveNetwork) |
| `network/SensorApi.kt` (OkHttp + UDP) | `Network/SensorApi.swift` (`URLSession` + `Network.NWConnection`) |
| `ui/theme/Color.kt`, `Theme.kt` | `UI/Theme/Palette.swift`, `Shapes.swift`, `Typography.swift` |
| `ui/components/Components.kt` | `UI/Components/*.swift` |
| `ui/CoachApp.kt` + 5 screens | `UI/CoachView.swift` + `UI/Screens/*.swift` |

## Build

Requires Xcode 15+ and iOS 17+ deployment target.

### Option A — open with xcodegen (recommended)

```bash
brew install xcodegen        # one-time
cd CoachIOSApp
xcodegen                     # generates CoachIOSApp.xcodeproj
open CoachIOSApp.xcodeproj
```

### Option B — open as Swift Package sources

Drag the `CoachIOSApp/` sources into a new Xcode iOS App target.

## Network endpoints consumed

* `GET /status` — discovery + live polling
* `POST /settings` — profile sync (team, player, jersey, position, odr, session, cal_delay)
* `POST /session/start` (`label=…`)
* `POST /session/stop`
* `POST /calibrate`
* `GET  /storage/status`, `GET /storage/files` (exposed in API, used by future screens)
* UDP broadcast on port **5555** → `255.255.255.255`, `192.168.4.255`, plus any detected `ifa_broadcast`
  * `{"cmd":"SESSION_START","t0_unix_ms":…,"label":…}`
  * `{"cmd":"SESSION_STOP"}`

ESP32 AP-mode default `192.168.4.1` is always included in the scan target set.

## Permissions (Info.plist)

* `NSLocalNetworkUsageDescription` — for local-network sensor discovery
* `NSBonjourServices` — `_http._tcp`
* `NSLocationWhenInUseUsageDescription` — required to read SSID on iOS 13+
* `NSAppTransportSecurity` → `NSAllowsLocalNetworking = true` (ESP32 uses HTTP)

Enable the **Access WiFi Information** capability in Xcode to read the SSID.

## Logo

The app logo lives in `Assets.xcassets/smartphysio.imageset/smartphysio.png`,
copied from `DeviceManager_v2/public/SmartPhysio.png`.
