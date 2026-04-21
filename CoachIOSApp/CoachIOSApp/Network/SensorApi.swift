import Foundation
import Network

/// Swift port of `SensorApi.kt`.
/// - HTTP: `URLSession` with short timeouts (700/900 ms) for discovery,
///   longer (2/3 s) for live polling while the ESP32 is busy recording.
/// - UDP broadcast on port 5555 via `NWConnection`.
final class SensorApi {
    let session: URLSession
    let liveSession: URLSession

    init() {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 0.9
        cfg.timeoutIntervalForResource = 1.5
        self.session = URLSession(configuration: cfg)

        let live = URLSessionConfiguration.ephemeral
        live.timeoutIntervalForRequest = 3.0
        live.timeoutIntervalForResource = 5.0
        self.liveSession = URLSession(configuration: live)
    }

    // MARK: - discovery

    func discoverSensors(prefixes: [String],
                         rememberedIps: [String]) async -> [SensorDevice] {
        var targets = Set<String>()
        targets.insert("192.168.4.1")
        for ip in rememberedIps {
            let t = ip.trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty { targets.insert(t) }
        }
        let re = try! NSRegularExpression(pattern: #"^(\d{1,3}\.){2}\d{1,3}$"#)
        for raw in prefixes {
            let p = raw.trimmingCharacters(in: .whitespaces)
            let range = NSRange(p.startIndex..., in: p)
            if re.firstMatch(in: p, range: range) != nil {
                for h in 1...254 { targets.insert("\(p).\(h)") }
            }
        }

        let hosts = Array(targets)
        return await withTaskGroup(of: SensorDevice?.self) { group in
            for h in hosts {
                group.addTask { await self.fetchStatusOrNil(ipOrUrl: h) }
            }
            var out: [SensorDevice] = []
            for await d in group { if let d { out.append(d) } }
            var seen = Set<String>()
            var deduped: [SensorDevice] = []
            for d in out {
                let k = d.id.isEmpty ? d.ipAddress : d.id
                if seen.insert(k).inserted { deduped.append(d) }
            }
            deduped.sort {
                ($0.player.isEmpty ? $0.ipAddress : $0.player)
                    < ($1.player.isEmpty ? $1.ipAddress : $1.player)
            }
            return deduped
        }
    }

    // MARK: - /status

    func fetchStatusOrNil(ipOrUrl: String) async -> SensorDevice? {
        try? await fetchStatus(ipOrUrl: ipOrUrl, existing: nil, live: false)
    }

    func fetchStatus(ipOrUrl: String,
                     existing: SensorDevice? = nil,
                     live: Bool = false) async throws -> SensorDevice {
        let base = normalizeBaseUrl(ipOrUrl)
        guard let url = URL(string: "\(base)/status") else {
            throw URLError(.badURL)
        }
        let (data, resp) = try await (live ? liveSession : session).data(from: url)
        guard let http = resp as? HTTPURLResponse,
              (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        let dto = try JSONDecoder().decode(SensorStatusResponse.self, from: data)
        let ip = base
            .replacingOccurrences(of: "http://", with: "")
            .replacingOccurrences(of: "https://", with: "")
        return dto.toSensorDevice(ipAddress: ip, existing: existing)
    }

    // MARK: - mutations

    func updateAthleteProfile(ipOrUrl: String, athlete: Athlete,
                              odr: Int = 100,
                              sessionLabel: String = "Training",
                              calDelaySeconds: Int = 120) async throws {
        let fields: [(String, String)] = [
            ("team", athlete.team),
            ("player", athlete.name),
            ("jersey", "\(athlete.jersey)"),
            ("position", athlete.position),
            ("odr", "\(odr)"),
            ("session", sessionLabel),
            ("cal_delay", "\(calDelaySeconds)"),
        ]
        try await postForm(ipOrUrl: ipOrUrl, path: "/settings", fields: fields)
    }

    func startSession(ipOrUrl: String, label: String) async throws {
        try await postForm(ipOrUrl: ipOrUrl, path: "/session/start",
                           fields: [("label", label)])
    }

    func stopSession(ipOrUrl: String) async throws {
        try await postForm(ipOrUrl: ipOrUrl, path: "/session/stop", fields: [])
    }

    func calibrate(ipOrUrl: String) async throws {
        try await postForm(ipOrUrl: ipOrUrl, path: "/calibrate", fields: [])
    }

    // MARK: - /storage

    func fetchStorageStatus(ipOrUrl: String) async throws -> StorageStatus {
        let url = URL(string: "\(normalizeBaseUrl(ipOrUrl))/storage/status")!
        let (data, _) = try await session.data(from: url)
        return try JSONDecoder().decode(StorageStatus.self, from: data)
    }

    func fetchStorageFiles(ipOrUrl: String) async throws -> [StorageFile] {
        let url = URL(string: "\(normalizeBaseUrl(ipOrUrl))/storage/files")!
        let (data, _) = try await session.data(from: url)
        return (try? JSONDecoder().decode(StorageFiles.self, from: data).files)
            ?? []
    }

    // MARK: - UDP broadcast on port 5555

    func broadcastSessionStart(label: String,
                               t0UnixMs: Int64,
                               broadcastAddresses: [String]) async {
        let safe = label.replacingOccurrences(of: "\"", with: "'")
        let payload = "{\"cmd\":\"SESSION_START\",\"t0_unix_ms\":"
            + "\(t0UnixMs),\"label\":\"\(safe)\"}"
        await sendUdpBroadcast(payload: payload, extras: broadcastAddresses)
    }

    func broadcastSessionStop(broadcastAddresses: [String]) async {
        await sendUdpBroadcast(payload: "{\"cmd\":\"SESSION_STOP\"}",
                               extras: broadcastAddresses)
    }

    private func sendUdpBroadcast(payload: String,
                                  extras: [String]) async {
        var hosts = Set<String>(["255.255.255.255", "192.168.4.255"])
        extras.forEach { hosts.insert($0) }
        let data = Data(payload.utf8)
        await withTaskGroup(of: Void.self) { group in
            for host in hosts {
                group.addTask { await self.sendOne(data: data, host: host) }
            }
            for await _ in group {}
        }
    }

    private func sendOne(data: Data, host: String) async {
        await withCheckedContinuation { cont in
            let params = NWParameters.udp
            if let ip = params.defaultProtocolStack.internetProtocol
                as? NWProtocolIP.Options {
                ip.version = .v4
            }
            let conn = NWConnection(
                host: NWEndpoint.Host(host),
                port: NWEndpoint.Port(rawValue: 5555)!,
                using: params)
            var resumed = false
            let finish = { if !resumed { resumed = true; cont.resume() } }

            conn.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    conn.send(content: data, completion: .contentProcessed { _ in
                        conn.cancel(); finish()
                    })
                case .failed, .cancelled:
                    finish()
                default: break
                }
            }
            conn.start(queue: .global(qos: .utility))
            // Hard timeout safety-net
            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 1.5) {
                conn.cancel(); finish()
            }
        }
    }

    // MARK: - helpers

    private func postForm(ipOrUrl: String, path: String,
                          fields: [(String, String)]) async throws {
        let base = normalizeBaseUrl(ipOrUrl)
        guard let url = URL(string: "\(base)\(path)") else {
            throw URLError(.badURL)
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded",
                     forHTTPHeaderField: "Content-Type")
        req.httpBody = fields
            .map { "\(urlEnc($0.0))=\(urlEnc($0.1))" }
            .joined(separator: "&")
            .data(using: .utf8)
        let (_, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse,
              (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
    }

    private func urlEnc(_ s: String) -> String {
        s.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? s
    }

    private func normalizeBaseUrl(_ ip: String) -> String {
        let t = ip.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        if t.hasPrefix("http://") || t.hasPrefix("https://") { return t }
        return "http://\(t)"
    }
}
