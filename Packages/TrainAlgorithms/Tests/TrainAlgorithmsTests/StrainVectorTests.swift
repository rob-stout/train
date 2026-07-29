import Testing
import Foundation
@testable import TrainAlgorithms

/// Strain vector cases have heterogeneous shapes by `id` (single-series
/// cases, a two-workout composition case, and a band-lookup-only case), so
/// this file parses the raw JSON dictionary rather than a single fixed
/// `Decodable` shape. Helpers below throw (via `#require`) instead of
/// force-unwrapping, even though this is test-only code.
struct StrainVectorTests {
    private func loadRawCases() throws -> [[String: Any]] {
        let url = vectorsFileURL()
        let data = try Data(contentsOf: url)
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        return try #require(json?["cases"] as? [[String: Any]])
    }

    private func vectorsFileURL(file: StaticString = #filePath) -> URL {
        URL(fileURLWithPath: "\(file)")
            .deletingLastPathComponent() // StrainVectorTests.swift -> TrainAlgorithmsTests/
            .deletingLastPathComponent() // TrainAlgorithmsTests/ -> Tests/
            .deletingLastPathComponent() // Tests/ -> package root
            .appendingPathComponent("TestVectors/strain/strain-vectors.json")
    }

    private func field<T>(_ dict: [String: Any], _ key: String, as type: T.Type = T.self) throws -> T {
        try #require(dict[key] as? T, "missing/mistyped field '\(key)'")
    }

    private func zones(from raw: [[String: Any]]) throws -> HRZoneSet {
        try HRZoneSet(zones: raw.map {
            AlgorithmHRZone(
                number: try field($0, "number"),
                lowerBoundBPM: try field($0, "lowerBoundBPM"),
                upperBoundBPM: try field($0, "upperBoundBPM")
            )
        })
    }

    private func samples(from raw: [[String: Any]]) throws -> [HeartRateSample] {
        try raw.map {
            let timestampString: String = try field($0, "timestamp")
            let timestamp = try #require(VectorDateParsing.iso(timestampString), "bad timestamp \(timestampString)")
            let bpm: Double
            if let doubleBPM: Double = try? field($0, "bpm") {
                bpm = doubleBPM
            } else {
                bpm = try Double(field($0, "bpm", as: Int.self))
            }
            return HeartRateSample(timestamp: timestamp, bpm: bpm)
        }
    }

    @Test func goldenVectorsMatch() throws {
        let cases = try loadRawCases()
        #expect(!cases.isEmpty)

        for vectorCase in cases {
            let id: String = try field(vectorCase, "id")
            let expected: [String: Any] = try field(vectorCase, "expected")

            switch id {
            case "daily-strain-target-by-band":
                try assertStrainTargets(expected)
            case "two-workouts-same-day-compression-property":
                try assertTwoWorkoutComposition(vectorCase, expected)
            default:
                try assertSingleSeries(id: id, vectorCase, expected)
            }
        }
    }

    /// Every non-target strain case pins the step-hold cap explicitly — it's
    /// part of the cross-platform contract, not an implicit default the Kotlin
    /// port could guess differently (spec §6.1).
    private func maxStepHold(_ vectorCase: [String: Any]) throws -> Double {
        if let value: Double = try? field(vectorCase, "maxStepHoldSeconds") { return value }
        return try Double(field(vectorCase, "maxStepHoldSeconds", as: Int.self))
    }

    private func assertSingleSeries(id: String, _ vectorCase: [String: Any], _ expected: [String: Any]) throws {
        let rawSamples: [[String: Any]] = try field(vectorCase, "samples")
        let rawZones: [[String: Any]] = try field(vectorCase, "zones")
        let zoneSet = try zones(from: rawZones)
        let hrSamples = try samples(from: rawSamples)

        let weightedMinutes = Strain.zoneWeightedMinutes(
            samples: hrSamples,
            zones: zoneSet,
            maxStepHoldSeconds: try maxStepHold(vectorCase)
        )
        let strain = Strain.strain(fromWeightedMinutes: weightedMinutes)

        let expectedWeightedMinutes: Double = try field(expected, "zoneWeightedMinutes")
        let expectedStrain: Double = try field(expected, "strain")

        #expect(approxEqual(weightedMinutes, expectedWeightedMinutes), "\(id): zoneWeightedMinutes")
        #expect(approxEqual(strain, expectedStrain), "\(id): strain")
    }

    private func assertTwoWorkoutComposition(_ vectorCase: [String: Any], _ expected: [String: Any]) throws {
        let rawZones: [[String: Any]] = try field(vectorCase, "zones")
        let zoneSet = try zones(from: rawZones)

        let workoutA: [String: Any] = try field(vectorCase, "workoutA")
        let workoutB: [String: Any] = try field(vectorCase, "workoutB")
        let samplesA = try samples(from: try field(workoutA, "samples"))
        let samplesB = try samples(from: try field(workoutB, "samples"))
        let cap = try maxStepHold(vectorCase)

        let wmA = Strain.zoneWeightedMinutes(samples: samplesA, zones: zoneSet, maxStepHoldSeconds: cap)
        let wmB = Strain.zoneWeightedMinutes(samples: samplesB, zones: zoneSet, maxStepHoldSeconds: cap)
        let strainA = Strain.strain(fromWeightedMinutes: wmA)
        let strainB = Strain.strain(fromWeightedMinutes: wmB)
        let dayStrain = Strain.strain(fromWeightedMinutes: wmA + wmB)

        let expectedDayStrain: Double = try field(expected, "dayStrain")
        let expectedSum: Double = try field(expected, "sumOfPerWorkoutStrain")

        #expect(approxEqual(dayStrain, expectedDayStrain), "dayStrain")
        #expect(approxEqual(strainA + strainB, expectedSum), "sumOfPerWorkoutStrain")

        // The log-scale compression property this vector exists to assert:
        #expect(dayStrain < strainA + strainB, "day strain must compress below the sum of independently-compressed per-workout strains")
    }

    private func assertStrainTargets(_ expected: [String: Any]) throws {
        for (bandName, band) in [("green", RecoveryBand.green), ("yellow", .yellow), ("red", .red)] {
            let range: [String: Any] = try field(expected, bandName)
            let target = Strain.dailyStrainTarget(for: band)
            #expect(approxEqual(target.lowerBound, try field(range, "lowerBound")), "\(bandName) lowerBound")
            #expect(approxEqual(target.upperBound, try field(range, "upperBound")), "\(bandName) upperBound")
        }
    }

    // MARK: - Property tests (PLAN §5: bounds, monotonicity, never crashes)

    @Test func strainIsAlwaysBounded() {
        #expect(Strain.strain(fromWeightedMinutes: 0) == 0)
        #expect(Strain.strain(fromWeightedMinutes: -100) == 0) // never crashes on invalid input
        let huge = Strain.strain(fromWeightedMinutes: 1_000_000)
        // Asymptotic bound: strictly < maxStrain for any finite real input,
        // but at this magnitude exp(-weightedMinutes/tau) underflows to
        // exactly 0.0 in Double precision, so the floating-point result can
        // legitimately equal maxStrain -- assert the inclusive bound.
        #expect(huge >= 0 && huge <= Strain.maxStrain)
    }

    @Test func moreZoneWeightedMinutesNeverLowersStrain() {
        let lower = Strain.strain(fromWeightedMinutes: 100)
        let higher = Strain.strain(fromWeightedMinutes: 200)
        #expect(higher >= lower)
    }

    @Test func singleSampleNeverCrashes() {
        let zoneSet = HRZoneSet.defaultZones(maxHRBPM: 190)
        let result = Strain.zoneWeightedMinutes(samples: [HeartRateSample(timestamp: Date(), bpm: 140)], zones: zoneSet)
        #expect(result == 0)
    }

    @Test func emptySamplesNeverCrashes() {
        let zoneSet = HRZoneSet.defaultZones(maxHRBPM: 190)
        #expect(Strain.zoneWeightedMinutes(samples: [], zones: zoneSet) == 0)
    }

    /// PLAN §5 permutation-invariance: a time integral is a property of the
    /// set of readings, so shuffling the array must not change it.
    @Test func sampleOrderDoesNotChangeWeightedMinutes() {
        let zoneSet = HRZoneSet.defaultZones(maxHRBPM: 190)
        let start = Date(timeIntervalSinceReferenceDate: 0)
        let ordered = (0..<40).map {
            HeartRateSample(timestamp: start.addingTimeInterval(Double($0) * 60), bpm: 100 + Double($0 % 7) * 12)
        }
        let reference = Strain.zoneWeightedMinutes(samples: ordered, zones: zoneSet)
        #expect(reference > 0)

        var generator = SystemRandomNumberGenerator()
        for _ in 0..<20 {
            let shuffled = ordered.shuffled(using: &generator)
            #expect(Strain.zoneWeightedMinutes(samples: shuffled, zones: zoneSet) == reference)
        }
        #expect(Strain.zoneWeightedMinutes(samples: ordered.reversed(), zones: zoneSet) == reference)
    }

    /// A coverage hole must not be credited as sustained effort — spec §6.1.
    @Test func longCoverageGapIsClampedToMaxStepHold() {
        let zoneSet = HRZoneSet.defaultZones(maxHRBPM: 190)
        let start = Date(timeIntervalSinceReferenceDate: 0)
        let acrossAGap = [
            HeartRateSample(timestamp: start, bpm: 160),                                  // Z4, weight 8
            HeartRateSample(timestamp: start.addingTimeInterval(3 * 3600), bpm: 160)
        ]
        // 300s cap => 5 min x weight 8 = 40, not 180 min x 8 = 1440.
        #expect(approxEqual(Strain.zoneWeightedMinutes(samples: acrossAGap, zones: zoneSet), 40))
    }
}
