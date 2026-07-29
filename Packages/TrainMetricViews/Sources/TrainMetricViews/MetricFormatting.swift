import Foundation
import TrainCore

/// Formatting grammar for tile numerals/units/labels, DESIGN/01 §4.11, plus
/// the short-label forms §2.4's "Short label" column defines for 5–6-slot
/// cells (and every 4-slot cell — see `GridRecipe.fourSlotSuppressesUnit`).
/// **R13 (§2.4's short-label column) is final** (2026-07-28) — the table
/// below transcribes it verbatim. R14 (5-slot row heights) and R15 (4-slot
/// suppression breakpoint) both went through a re-verification pass (F1/F2)
/// after this file's short-label table was written; see `GridRecipe.swift`
/// for their current, empirically-settled values — R14 is 32/32/36% and
/// R15's case-by-case breakpoint was superseded by universal 4-slot
/// suppression once this package's own glyph measurement showed the
/// spec's provisional 45mm branch doesn't clear at any canvas size.
public enum MetricFormatting {

    // MARK: - §4.11 numeral truncation grammar

    /// `elapsedTime` / any duration value: `MM:SS` under 1hr, `H:MM:SS` past
    /// 1hr (dropping the leading zero hour digit only under 10hr), `H:MM`
    /// (drop seconds) past 100hr. `compact: true` forces the 6-slot-cell
    /// `H:MM` form regardless of elapsed (§2.5's "6-slot cell rule" item 3).
    public static func formatDuration(_ seconds: TimeInterval, compact: Bool = false) -> String {
        let total = max(0, Int(seconds.rounded()))
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60

        if compact && h > 0 {
            return String(format: "%d:%02d", h, m)
        }
        if h == 0 {
            return String(format: "%d:%02d", m, s)
        }
        if h < 10 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        if h < 100 {
            return String(format: "%d:%02d", h, m) // past 10hr: drop seconds per "shrink floor" precedence
        }
        return String(format: "%d:%02d", h, m)
    }

    /// `distance`: 0.00–9.99 → 2 decimals, 10.0–99.9 → 1 decimal, 100+ →
    /// integer.
    public static func formatDistance(_ value: Double) -> String {
        switch abs(value) {
        case ..<10: return String(format: "%.2f", value)
        case ..<100: return String(format: "%.1f", value)
        default: return String(format: "%.0f", value)
        }
    }

    /// `calories`/generic large-integer counters: integer, comma-free, up to
    /// 4 digits; 5+ digits switch to the `X.Yk` grammar.
    public static func formatLargeCount(_ value: Double) -> String {
        let intValue = Int(value.rounded())
        if abs(intValue) < 10_000 {
            return "\(intValue)"
        }
        return formatThousandsCompact(Double(intValue))
    }

    /// The shared `X.Yk` truncation grammar (§4.11: "one truncation grammar
    /// reused everywhere") — used by `calories` past 4 digits and
    /// `elevationGain` past 4 digits.
    public static func formatThousandsCompact(_ value: Double) -> String {
        let thousands = value / 1000
        return String(format: "%.1fk", thousands)
    }

    /// `pace` / `rollingPace` / `pacer` target: `M'SS"`, capped at `59:59+`
    /// if pace exceeds that (GPS drift edge case) rather than rolling into
    /// hours (which would be misread as a different unit).
    public static func formatPace(secondsPerUnit: Double) -> String {
        guard secondsPerUnit.isFinite, secondsPerUnit >= 0 else { return "–\u{2009}–" }
        if secondsPerUnit >= 3600 {
            return "59:59+"
        }
        let total = Int(secondsPerUnit.rounded())
        let m = total / 60
        let s = total % 60
        if m >= 60 {
            return "59:59+"
        }
        return String(format: "%d'%02d\"", m, s)
    }

    /// `elevationGain`: integer + explicit sign, `X.Yk` past 4 digits.
    public static func formatElevation(_ feet: Double) -> String {
        let intValue = Int(feet.rounded())
        if abs(intValue) < 10_000 {
            return intValue >= 0 ? "+\(intValue)" : "\(intValue)"
        }
        let compact = formatThousandsCompact(Double(intValue))
        return feet >= 0 ? "+\(compact)" : "-\(compact.replacingOccurrences(of: "-", with: ""))"
    }

    /// Generic integer formatter (heartRate, cadence, cyclingPower/Cadence,
    /// runningPower) — 3-digit physiological ceiling, scale-to-fit alone
    /// suffices per §4.11.
    public static func formatInteger(_ value: Double) -> String {
        "\(Int(value.rounded()))"
    }

    /// Generic one/two-decimal formatter for small-magnitude values
    /// (strideLength, verticalOscillation, cyclingSpeed, liveStrain).
    public static func formatDecimal(_ value: Double, places: Int) -> String {
        String(format: "%.\(places)f", value)
    }

    // MARK: - Units

    /// Value-area unit suffix (`type.unit`), e.g. "bpm", "mi", "/mi". `nil`
    /// where the tile's own value string already carries it (pace, elevation
    /// sign) or where there is no unit (`liveStrain`, zone tiles).
    public static func unitSuffix(for kind: MetricKind) -> String? {
        switch kind {
        case .heartRate: return "bpm"
        case .pace, .rollingPace, .pacer: return "/mi"
        case .distance: return "mi"
        case .cadence: return "spm"
        case .strideLength: return "m"
        case .groundContact: return "ms"
        case .verticalOscillation: return "cm"
        case .runningPower: return "W"
        case .calories, .activeCalories: return "cal"
        case .elapsedTime: return nil
        case .elevationGain: return "ft"
        case .cyclingPower: return "W"
        case .cyclingCadence: return "rpm"
        case .cyclingSpeed: return "mph"
        case .ftpZone: return "W"
        case .hrZone: return "bpm"
        case .liveStrain, .splits, .segments, .activityRings, .stackSegment: return nil
        }
    }

    /// Tile caption (`type.label`), e.g. "HEART RATE". `rollingPace` reads
    /// "AVG PACE" not "PACE" per §2.4. `calories`/`activeCalories` read
    /// "TOTAL CAL"/"ACTIVE CAL".
    public static func label(for kind: MetricKind) -> String {
        switch kind {
        case .rollingPace: return "AVG PACE"
        case .calories: return "TOTAL CAL"
        case .activeCalories: return "ACTIVE CAL"
        default: return kind.displayName.uppercased()
        }
    }

    /// **Canonical short-label form (§2.4's "Short label" column, exhaustive
    /// by design, R13 — landed on main 2026-07-28).** Used by every 5–6-slot
    /// grid cell and every 4-slot grid cell (`GridRecipe.fourSlotSuppressesUnit`
    /// — universal, per this package's own empirical settlement of F1's
    /// owed 45mm audit) where the unit is folded into the label and the
    /// whole thing must fit `type.label.s` (11pt, hard floor) in the cell's
    /// content width. Also read by `DESIGN/02`'s metric picker and
    /// `DESIGN/03`'s Stacks views.
    /// `runningPower`/`cyclingPower` intentionally share `PWR W` — mutually
    /// exclusive by workout type, same concept in different domains (review
    /// ruling Q1's reasoning, reapplied). **Final, not provisional** — this
    /// table is the R13 resolution itself, not an estimate pending one.
    public static func shortLabel(for kind: MetricKind) -> String {
        switch kind {
        case .heartRate: return "HR BPM"
        case .hrZone: return "HR ZONE"
        case .pace: return "PACE /MI"
        case .rollingPace: return "AVG /MI"
        case .distance: return "DIST MI"
        case .cadence: return "CAD SPM"
        case .strideLength: return "STRIDE M"
        case .groundContact: return "GCT MS"
        case .verticalOscillation: return "VO CM"
        case .runningPower: return "PWR W"
        case .calories: return "CAL"
        case .activeCalories: return "ACT CAL"
        case .elapsedTime: return "TIME"
        case .elevationGain: return "ELEV FT"
        case .splits: return "SPLITS"
        case .segments: return "SEGMENTS"
        case .cyclingPower: return "PWR W"
        case .cyclingCadence: return "CAD RPM"
        case .cyclingSpeed: return "SPD MPH"
        case .ftpZone: return "FTP ZONE"
        case .liveStrain: return "STRAIN"
        case .activityRings: return "RINGS"
        case .pacer: return "PACER"
        case .stackSegment: return "STACK"
        }
    }

    /// Formats `value.number` into the tile's value-area string per §4.11,
    /// given the kind's unit style. Doesn't apply unit suffix — callers
    /// render numeral and unit as separate text runs (baseline-aligned per
    /// §2.3 anatomy A).
    public static func numeralString(for kind: MetricKind, number: Double, compactDuration: Bool = false) -> String {
        switch kind.unitStyle {
        case .heartRate, .cadence, .power:
            return formatInteger(number)
        case .pace:
            return formatPace(secondsPerUnit: number)
        case .distance:
            if kind == .cyclingSpeed { return formatDecimal(number, places: 1) }
            return formatDistance(number)
        case .length:
            return formatDecimal(number, places: kind == .strideLength ? 2 : 1)
        case .duration:
            if kind == .groundContact { return formatInteger(number) }
            return formatDuration(number, compact: compactDuration)
        case .energy:
            return formatLargeCount(number)
        case .elevation:
            return formatElevation(number)
        case .percentage:
            return formatInteger(number)
        case .count:
            return formatDecimal(number, places: 1) // liveStrain: one decimal, e.g. "11.4"
        case .none:
            return formatInteger(number)
        }
    }

    // MARK: - §6 VoiceOver — expanded spoken forms

    /// `accessibilityValue` expanded spoken form — never the glanceable
    /// abbreviation (§6: "152 beats per minute," not "152 bpm").
    public static func spokenValue(for kind: MetricKind, value: MetricValue) -> String {
        switch value.availability {
        case .acquiring:
            return "\(kind.displayName), acquiring"
        case .acquisitionFailed:
            return "\(kind.displayName), check fit"
        case .unavailable:
            return "\(kind.displayName), not available for this workout"
        case .live, .held:
            guard let number = value.number else {
                return "\(kind.displayName), no data"
            }
            return spokenNumber(for: kind, number: number, value: value)
        }
    }

    private static func spokenNumber(for kind: MetricKind, number: Double, value: MetricValue) -> String {
        switch kind {
        case .heartRate:
            return "\(Int(number.rounded())) beats per minute"
        case .hrZone:
            let zone = value.secondaryNumber ?? 0
            return "Heart rate zone \(zone) of 5"
        case .ftpZone:
            let zone = value.secondaryNumber ?? 0
            return "Power zone \(zone) of 5"
        case .pace, .rollingPace:
            let total = Int(number.rounded())
            let m = total / 60
            let s = total % 60
            let prefix = kind == .rollingPace ? "Average pace " : ""
            return "\(prefix)\(m) minutes \(s) seconds per mile"
        case .distance:
            return "\(String(format: "%.1f", number)) miles"
        case .cadence:
            return "\(Int(number.rounded())) steps per minute"
        case .strideLength:
            return "\(String(format: "%.2f", number)) meter stride length"
        case .groundContact:
            return "\(Int(number.rounded())) millisecond ground contact time"
        case .verticalOscillation:
            return "\(String(format: "%.1f", number)) centimeter vertical oscillation"
        case .runningPower, .cyclingPower:
            return "\(Int(number.rounded())) watts"
        case .calories, .activeCalories:
            return "\(Int(number.rounded())) calories"
        case .elapsedTime:
            return spokenDuration(number)
        case .elevationGain:
            return "\(Int(number.rounded())) feet elevation gain"
        case .cyclingCadence:
            return "\(Int(number.rounded())) revolutions per minute"
        case .cyclingSpeed:
            return "\(String(format: "%.1f", number)) miles per hour"
        case .liveStrain:
            let band = DesignTokens.StrainBand.band(forStrain: number)
            return "Strain \(String(format: "%.1f", number)), \(band.label.capitalized)"
        case .pacer:
            let ahead = number <= 0
            let magnitude = Int(abs(number).rounded())
            return "\(magnitude) seconds \(ahead ? "ahead of" : "behind") target pace"
        case .splits, .segments, .activityRings, .stackSegment:
            return kind.displayName
        }
    }

    private static func spokenDuration(_ seconds: TimeInterval) -> String {
        let total = Int(seconds.rounded())
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        var parts: [String] = []
        if h > 0 { parts.append("\(h) hour\(h == 1 ? "" : "s")") }
        if m > 0 || h > 0 { parts.append("\(m) minute\(m == 1 ? "" : "s")") }
        parts.append("\(s) second\(s == 1 ? "" : "s")")
        return parts.joined(separator: " ")
    }
}
