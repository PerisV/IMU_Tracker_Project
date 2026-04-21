import Foundation

enum ReportExporter {
    static func exportIndividualCSV(athlete: Athlete,
                                    sessions: [SessionRecord]) -> URL? {
        var out = "athlete,team,jersey,position,session_label,tags,notes,"
            + "start_time,end_time,duration_minutes,sensor_id,sensor_ip\n"
        for s in sessions.sorted(by: { $0.startedAtEpochMs > $1.startedAtEpochMs }) {
            let row: [String] = [
                athlete.name, athlete.team,
                "\(athlete.jersey)", athlete.position,
                s.sessionLabel,
                s.tags.joined(separator: " | "),
                s.notes,
                fmt(s.startedAtEpochMs), fmt(s.endedAtEpochMs),
                String(format: "%.1f", Double(s.durationMs) / 60000.0),
                s.sensorId, s.sensorIp,
            ]
            out.append(row.map(csvEscape).joined(separator: ",") + "\n")
        }
        return write(text: out,
                     name: "individual_\(slug(athlete.name))_\(timestamp()).csv")
    }

    static func exportTeamCSV(athletes: [Athlete],
                              sessions: [SessionRecord],
                              teamFilter: String?,
                              reportDate: Date? = nil) -> URL? {
        var out = "team,athlete,jersey,position,sessions_recorded,"
            + "total_minutes,last_session,tags_used\n"
        let map = Dictionary(uniqueKeysWithValues: athletes.map { ($0.id, $0) })
        let filtered = sessions.filter { s in
            let tMatch = (teamFilter == nil || teamFilter == "All"
                          || s.team == teamFilter)
            let dMatch = reportDate == nil
                || isSameDay(Date(timeIntervalSince1970:
                        TimeInterval(s.startedAtEpochMs) / 1000),
                             reportDate!)
            return tMatch && dMatch
        }
        let grouped = Dictionary(grouping: filtered) { $0.athleteId ?? "unassigned" }
        for (aid, list) in grouped {
            let a = map[aid]
            let latest = list.max { $0.startedAtEpochMs < $1.startedAtEpochMs }
            let minutes = Double(list.reduce(0) { $0 + $1.durationMs }) / 60000.0
            let tagSummary = Set(list.flatMap { $0.tags })
                .sorted().joined(separator: " | ")
            let row = [
                a?.team ?? latest?.team ?? "",
                a?.name ?? latest?.athleteName ?? "",
                (a.map { "\($0.jersey)" }
                    ?? (latest?.jersey.map { "\($0)" } ?? "")),
                a?.position ?? "",
                "\(list.count)",
                String(format: "%.1f", minutes),
                latest.map { fmt($0.startedAtEpochMs) } ?? "",
                tagSummary,
            ]
            out.append(row.map(csvEscape).joined(separator: ",") + "\n")
        }
        let tName = (teamFilter?.isEmpty == false && teamFilter != "All"
                     ? teamFilter! : "all_teams").lowercased()
        let dateSuffix = reportDate.map { "_" + dateKey($0) } ?? ""
        return write(text: out,
                     name: "team_summary_\(slug(tName))\(dateSuffix)_\(timestamp()).csv")
    }

    static func exportTeamPDF(athletes: [Athlete],
                              sessions: [SessionRecord],
                              teamFilter: String?,
                              reportDate: Date? = nil) -> URL? {
        let data = PDFReportGenerator.teamSummary(
            athletes: athletes, sessions: sessions,
            teamFilter: teamFilter, reportDate: reportDate)
        let tName = (teamFilter?.isEmpty == false && teamFilter != "All"
                     ? teamFilter! : "all_teams").lowercased()
        let dateSuffix = reportDate.map { "_" + dateKey($0) } ?? ""
        return writeBinary(
            data: data,
            name: "team_summary_\(slug(tName))\(dateSuffix)_\(timestamp()).pdf")
    }

    static func fmt(_ ms: Int64) -> String {
        if ms <= 0 { return "—" }
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm"
        return f.string(from: Date(timeIntervalSince1970:
                                    TimeInterval(ms) / 1000))
    }
    private static func timestamp() -> String {
        let f = DateFormatter(); f.dateFormat = "yyyyMMdd_HHmmss"
        return f.string(from: Date())
    }
    private static func dateKey(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "yyyyMMdd"
        return f.string(from: d)
    }
    private static func isSameDay(_ a: Date, _ b: Date) -> Bool {
        dateKey(a) == dateKey(b)
    }
    private static func slug(_ s: String) -> String {
        s.lowercased().replacingOccurrences(of: " ", with: "_")
            .filter { $0.isLetter || $0.isNumber || $0 == "_" }
    }
    private static func csvEscape(_ s: String) -> String {
        if s.contains(",") || s.contains("\"") || s.contains("\n") {
            return "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return s
    }
    @discardableResult
    private static func write(text: String, name: String) -> URL? {
        let url = reportsDir().appendingPathComponent(name)
        try? text.data(using: .utf8)?.write(to: url, options: .atomic)
        return url
    }
    @discardableResult
    private static func writeBinary(data: Data, name: String) -> URL? {
        let url = reportsDir().appendingPathComponent(name)
        try? data.write(to: url, options: .atomic)
        return url
    }
    private static func reportsDir() -> URL {
        let dir = FileManager.default.urls(for: .cachesDirectory,
                                           in: .userDomainMask)[0]
            .appendingPathComponent("reports")
        try? FileManager.default.createDirectory(at: dir,
                                                 withIntermediateDirectories: true)
        return dir
    }
}
