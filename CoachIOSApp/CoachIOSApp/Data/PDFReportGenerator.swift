import Foundation
import UIKit

enum PDFReportGenerator {
    // A4 @ 72 DPI
    private static let pageWidth: CGFloat = 595
    private static let pageHeight: CGFloat = 842
    private static let margin: CGFloat = 40

    static func teamSummary(athletes: [Athlete],
                            sessions: [SessionRecord],
                            teamFilter: String?,
                            reportDate: Date?) -> Data {
        let rect = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        let renderer = UIGraphicsPDFRenderer(bounds: rect)

        let filtered = sessions.filter { s in
            let tMatch = (teamFilter == nil || teamFilter == "All"
                          || s.team == teamFilter)
            guard let d = reportDate else { return tMatch }
            let sd = Date(timeIntervalSince1970:
                            TimeInterval(s.startedAtEpochMs) / 1000)
            let f = DateFormatter(); f.dateFormat = "yyyyMMdd"
            return tMatch && f.string(from: sd) == f.string(from: d)
        }

        let map = Dictionary(uniqueKeysWithValues: athletes.map { ($0.id, $0) })
        let grouped = Dictionary(grouping: filtered) {
            $0.athleteId ?? "unassigned"
        }
        let rows: [(String, Int, Double, Double, Double, Double, Int)] = grouped
            .map { aid, list in
                let a = map[aid]
                let latest = list.max { $0.startedAtEpochMs < $1.startedAtEpochMs }
                let jerseyPart = (a?.jersey ?? latest?.jersey)
                    .map { "#\($0) " } ?? ""
                let name = a?.name ?? latest?.athleteName ?? "Unknown"
                return ("\(jerseyPart)\(name)",
                        list.count,
                        Double(list.reduce(0) { $0 + $1.durationMs }) / 60000.0,
                        list.reduce(0.0) { $0 + Double($1.playerLoad) },
                        list.reduce(0.0) { $0 + Double($1.cumulativeDistanceM) },
                        list.reduce(0.0) { $0 + Double($1.highIntensityDistanceM) },
                        list.reduce(0) { $0 + $1.jumpCount })
            }
            .sorted { $0.3 > $1.3 }

        return renderer.pdfData { ctx in
            ctx.beginPage()
            drawHeader(teamFilter: teamFilter, reportDate: reportDate)

            var y: CGFloat = 140
            drawTableHeader(y: y); y += 22

            for row in rows {
                if y > pageHeight - margin - 30 {
                    ctx.beginPage(); y = margin
                    drawTableHeader(y: y); y += 22
                }
                drawRow(row, y: y); y += 18
            }

            let total = rows.count
            let totalMin = rows.reduce(0.0) { $0 + $1.2 }
            y += 12
            let summary = "Players: \(total)   Total minutes: "
                + String(format: "%.1f", totalMin)
            NSAttributedString(string: summary, attributes: [
                .font: UIFont.boldSystemFont(ofSize: 11),
                .foregroundColor: UIColor(white: 0.2, alpha: 1)
            ]).draw(at: CGPoint(x: margin, y: y))
        }
    }

    private static func drawHeader(teamFilter: String?, reportDate: Date?) {
        NSAttributedString(string: "SMART Physio — Team Summary",
                           attributes: [
                            .font: UIFont.boldSystemFont(ofSize: 22),
                            .foregroundColor: UIColor(red: 0.12, green: 0.16,
                                                      blue: 0.22, alpha: 1)
                           ])
            .draw(at: CGPoint(x: margin, y: margin))

        let subtitle: String = {
            var parts: [String] = []
            if let t = teamFilter, !t.isEmpty, t != "All" {
                parts.append("Team: \(t)")
            } else { parts.append("All teams") }
            if let d = reportDate {
                let f = DateFormatter()
                f.dateStyle = .medium
                parts.append("Date: \(f.string(from: d))")
            }
            return parts.joined(separator: "   ·   ")
        }()
        NSAttributedString(string: subtitle, attributes: [
            .font: UIFont.systemFont(ofSize: 11),
            .foregroundColor: UIColor.darkGray
        ]).draw(at: CGPoint(x: margin, y: margin + 30))

        let stamp = DateFormatter.localizedString(
            from: Date(), dateStyle: .medium, timeStyle: .short)
        NSAttributedString(string: "Generated \(stamp)", attributes: [
            .font: UIFont.systemFont(ofSize: 10),
            .foregroundColor: UIColor.gray
        ]).draw(at: CGPoint(x: margin, y: margin + 48))

        // Teal divider line
        let ctx = UIGraphicsGetCurrentContext()
        ctx?.setStrokeColor(UIColor(red: 0.18, green: 0.83,
                                    blue: 0.78, alpha: 1).cgColor)
        ctx?.setLineWidth(2)
        ctx?.move(to: CGPoint(x: margin, y: margin + 72))
        ctx?.addLine(to: CGPoint(x: pageWidth - margin, y: margin + 72))
        ctx?.strokePath()
    }

    private static func drawTableHeader(y: CGFloat) {
        let header = String(format: "%-26@ %-8@ %-10@ %-10@ %-12@ %-8@",
                            "Player" as NSString, "Sessions" as NSString,
                            "Minutes" as NSString, "Load" as NSString,
                            "Distance m" as NSString, "Jumps" as NSString)
        NSAttributedString(string: header, attributes: [
            .font: UIFont(name: "Menlo-Bold", size: 10)
                ?? UIFont.boldSystemFont(ofSize: 10),
            .foregroundColor: UIColor(white: 0.15, alpha: 1)
        ]).draw(at: CGPoint(x: margin, y: y))
    }

    private static func drawRow(
        _ row: (String, Int, Double, Double, Double, Double, Int),
        y: CGFloat
    ) {
        let line = String(
            format: "%-26@ %-8d %-10.1f %-10.1f %-12.0f %-8d",
            (row.0 as NSString), row.1, row.2, row.3, row.4, row.6)
        NSAttributedString(string: line, attributes: [
            .font: UIFont(name: "Menlo", size: 10)
                ?? UIFont.systemFont(ofSize: 10),
            .foregroundColor: UIColor(white: 0.12, alpha: 1)
        ]).draw(at: CGPoint(x: margin, y: y))
    }
}
