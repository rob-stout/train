import Testing
import TrainCore
@testable import TrainMetricViews

struct MetricFormattingTests {

    // MARK: - §4.11 elapsedTime

    @Test func durationUnderOneHour() {
        #expect(MetricFormatting.formatDuration(42 * 60 + 18) == "42:18")
    }

    @Test func durationPastOneHourDropsLeadingZero() {
        #expect(MetricFormatting.formatDuration(62 * 60 + 18) == "1:02:18")
    }

    @Test func durationPastTenHoursDropsSeconds() {
        // 10hr 5min 30s -> drop seconds per shrink-floor precedence (§4.11).
        let seconds: Double = 10 * 3600 + 5 * 60 + 30
        #expect(MetricFormatting.formatDuration(seconds) == "10:05")
    }

    @Test func durationCompactModeForSixSlotCells() {
        // §2.5's 6-slot cell rule item 3: H:MM past one hour, never H:MM:SS.
        #expect(MetricFormatting.formatDuration(62 * 60 + 18, compact: true) == "1:02")
    }

    @Test func durationCompactModeUnderOneHourUnaffected() {
        #expect(MetricFormatting.formatDuration(42 * 60 + 18, compact: true) == "42:18")
    }

    // MARK: - distance

    @Test func distanceUnderTenGetsTwoDecimals() {
        #expect(MetricFormatting.formatDistance(3.42) == "3.42")
    }

    @Test func distanceTenToNinetyNineGetsOneDecimal() {
        #expect(MetricFormatting.formatDistance(14.567) == "14.6")
    }

    @Test func distanceOverHundredIsInteger() {
        #expect(MetricFormatting.formatDistance(142.8) == "143")
    }

    // MARK: - calories / large counts, the X.Yk convention

    @Test func caloriesUnderFourDigitsAreIntegerNoComma() {
        #expect(MetricFormatting.formatLargeCount(1240) == "1240")
    }

    @Test func caloriesFiveDigitsSwitchesToCompactK() {
        #expect(MetricFormatting.formatLargeCount(12_400) == "12.4k")
    }

    @Test func thousandsCompactGrammarIsSharedAcrossKinds() {
        // §4.11: "one truncation grammar reused everywhere."
        #expect(MetricFormatting.formatThousandsCompact(12_400) == "12.4k")
        #expect(MetricFormatting.formatThousandsCompact(28_00) == "2.8k")
    }

    // MARK: - pace

    @Test func paceFormatsMinutesSeconds() {
        #expect(MetricFormatting.formatPace(secondsPerUnit: 8 * 60 + 42) == "8'42\"")
    }

    @Test func paceCapsAtFiftyNineFiftyNinePlus() {
        #expect(MetricFormatting.formatPace(secondsPerUnit: 61 * 60) == "59:59+")
    }

    // MARK: - elevation

    @Test func elevationAlwaysShowsSign() {
        #expect(MetricFormatting.formatElevation(284) == "+284")
    }

    @Test func elevationPastFourDigitsUsesCompactK() {
        // "Past 4 digits" = 5+ digits (10,000+), matching the calories
        // threshold — 2800 is itself only 4 digits and stays uncompacted.
        #expect(MetricFormatting.formatElevation(2800) == "+2800")
        #expect(MetricFormatting.formatElevation(12_400) == "+12.4k")
    }

    // MARK: - R13 short-label table (exhaustive, §2.4)

    @Test func shortLabelsMatchLandedSpecTable() {
        let expected: [MetricKind: String] = [
            .heartRate: "HR BPM",
            .hrZone: "HR ZONE",
            .pace: "PACE /MI",
            .rollingPace: "AVG /MI",
            .distance: "DIST MI",
            .cadence: "CAD SPM",
            .strideLength: "STRIDE M",
            .groundContact: "GCT MS",
            .verticalOscillation: "VO CM",
            .runningPower: "PWR W",
            .calories: "CAL",
            .activeCalories: "ACT CAL",
            .elapsedTime: "TIME",
            .elevationGain: "ELEV FT",
            .splits: "SPLITS",
            .segments: "SEGMENTS",
            .cyclingPower: "PWR W",
            .cyclingCadence: "CAD RPM",
            .cyclingSpeed: "SPD MPH",
            .ftpZone: "FTP ZONE",
            .liveStrain: "STRAIN",
            .activityRings: "RINGS",
            .pacer: "PACER",
            .stackSegment: "STACK"
        ]
        for (kind, label) in expected {
            #expect(MetricFormatting.shortLabel(for: kind) == label, "\(kind)")
        }
    }

    @Test func runningAndCyclingPowerShareShortLabel() {
        #expect(MetricFormatting.shortLabel(for: .runningPower) == MetricFormatting.shortLabel(for: .cyclingPower))
    }

    // MARK: - §2.5a worst-case strings at 40mm (162pt) — sanity, not pixel measurement

    @Test func worstCaseStringsRenderToExpectedContent() {
        // 8'42" /mi — pace numeral + unit, unsuppressed form.
        #expect(MetricFormatting.numeralString(for: .pace, number: 8 * 60 + 42) == "8'42\"")
        #expect(MetricFormatting.unitSuffix(for: .pace) == "/mi")
        // 152 bpm
        #expect(MetricFormatting.numeralString(for: .heartRate, number: 152) == "152")
        #expect(MetricFormatting.unitSuffix(for: .heartRate) == "bpm")
        // 3.42 mi
        #expect(MetricFormatting.numeralString(for: .distance, number: 3.42) == "3.42")
        #expect(MetricFormatting.unitSuffix(for: .distance) == "mi")
    }
}
