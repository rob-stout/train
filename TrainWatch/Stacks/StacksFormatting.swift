import Foundation
import TrainCore
import TrainStacksKit

enum StacksFormatting {
    /// "04:12" style elapsed/duration numeral (DESIGN/03 §2.1/§2.3 hero
    /// numerals).
    static func clock(_ interval: TimeInterval) -> String {
        let total = max(0, Int(interval.rounded()))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    /// "3:00–5:00" expected-duration range (§2.1) / "10–12 min" builder
    /// range (§3).
    static func minuteRange(_ range: ClosedRange<TimeInterval>) -> String {
        "\(Int(range.lowerBound / 60))–\(Int(range.upperBound / 60)) min"
    }

    /// Check-in stat line (§2.3): "158 bpm avg · 61 cal", omitting
    /// whichever half is unavailable, and the whole line if both are.
    static func statLine(avgHR: Double?, calories: Double?) -> String? {
        let hrPart = avgHR.map { "\(Int($0.rounded())) bpm avg" }
        let calPart = calories.map { "\(Int($0.rounded())) cal" }
        switch (hrPart, calPart) {
        case let (hr?, cal?): return "\(hr) · \(cal)"
        case let (hr?, nil): return hr
        case let (nil, cal?): return cal
        case (nil, nil): return nil
        }
    }

    /// Template-picker subtitle (§1.2): "8 segments · 4/hr".
    static func templateSubtitle(_ template: StackTemplate) -> String {
        "\(template.segments.count) segments · \(template.rotationsPerHour)/hr"
    }
}
