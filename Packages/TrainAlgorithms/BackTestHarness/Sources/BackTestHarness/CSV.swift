import Foundation
import TrainAlgorithms

/// Errors raised while parsing an input CSV.
public enum CSVParsingError: Error, Equatable {
    case missingHeader
    case missingColumn(String)
    case badDate(String, row: Int)
    case badNumber(String, column: String, row: Int)
}

/// Minimal CSV read/write — no external dependency, since `TrainAlgorithms`
/// and its satellite targets stay Foundation-only (PLAN §1). Handles plain
/// comma-separated values with an optional blank field meaning "nil"; not a
/// general-purpose CSV parser (no quoted-field/embedded-comma support) —
/// sufficient for the harness's own numeric daily-sample schema.
public enum DailyRecordCSV {
    static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.calendar = Calendar(identifier: .gregorian)
        return formatter
    }()

    /// Expected header, in order: `date,actualSleepMinutes,lnRMSSD,rhr,
    /// respiratoryRate,dailyZoneWeightedMinutes`. Blank cells (for the
    /// optional columns) decode as `nil`.
    public static func parse(_ csv: String) throws -> [DailyRecord] {
        // `components(separatedBy: .newlines)` (not `split(separator: "\n")`)
        // deliberately: Swift's `String` groups "\r\n" into a single
        // extended grapheme cluster, so splitting on the `Character` "\n"
        // silently fails to break CRLF-terminated lines apart (a common CSV
        // export convention) — `CharacterSet.newlines` operates at the
        // Unicode-scalar level and handles LF/CRLF/CR uniformly.
        var lines = csv
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        guard !lines.isEmpty else { return [] }
        let header = lines.removeFirst().split(separator: ",").map(String.init)

        func columnIndex(_ name: String) throws -> Int {
            guard let index = header.firstIndex(of: name) else {
                throw CSVParsingError.missingColumn(name)
            }
            return index
        }

        let dateIndex = try columnIndex("date")
        let sleepIndex = try columnIndex("actualSleepMinutes")
        let lnRMSSDIndex = try columnIndex("lnRMSSD")
        let rhrIndex = try columnIndex("rhr")
        let respIndex = try columnIndex("respiratoryRate")
        let zoneMinutesIndex = try columnIndex("dailyZoneWeightedMinutes")

        func optionalDouble(_ fields: [String], _ index: Int, column: String, row: Int) throws -> Double? {
            let raw = fields[index].trimmingCharacters(in: .whitespaces)
            guard !raw.isEmpty else { return nil }
            guard let value = Double(raw) else {
                throw CSVParsingError.badNumber(raw, column: column, row: row)
            }
            return value
        }

        var records: [DailyRecord] = []
        records.reserveCapacity(lines.count)

        for (rowOffset, line) in lines.enumerated() {
            let fields = line.split(separator: ",", omittingEmptySubsequences: false).map(String.init)
            let rowNumber = rowOffset + 2 // +1 header, +1 1-indexed

            let dateString = fields[dateIndex].trimmingCharacters(in: .whitespaces)
            guard let date = dateFormatter.date(from: dateString) else {
                throw CSVParsingError.badDate(dateString, row: rowNumber)
            }

            let zoneMinutesRaw = fields[zoneMinutesIndex].trimmingCharacters(in: .whitespaces)
            let zoneMinutes = zoneMinutesRaw.isEmpty ? 0 : (Double(zoneMinutesRaw) ?? 0)

            records.append(DailyRecord(
                date: date,
                actualSleepMinutes: try optionalDouble(fields, sleepIndex, column: "actualSleepMinutes", row: rowNumber),
                lnRMSSD: try optionalDouble(fields, lnRMSSDIndex, column: "lnRMSSD", row: rowNumber),
                rhr: try optionalDouble(fields, rhrIndex, column: "rhr", row: rowNumber),
                respiratoryRate: try optionalDouble(fields, respIndex, column: "respiratoryRate", row: rowNumber),
                dailyZoneWeightedMinutes: zoneMinutes
            ))
        }

        return records
    }
}

/// Writes `[DailyScoreRow]` to the output CSV format: `date,recoveryPercent,
/// band,confidence,strain`.
public enum DailyScoreCSV {
    public static func write(_ rows: [DailyScoreRow]) -> String {
        var lines = ["date,recoveryPercent,band,confidence,strain"]
        for row in rows {
            let dateString = DailyRecordCSV.dateFormatter.string(from: row.date)
            lines.append("\(dateString),\(row.recoveryPercent),\(row.band.rawValue),\(row.confidence),\(row.strain)")
        }
        return lines.joined(separator: "\n") + "\n"
    }
}
