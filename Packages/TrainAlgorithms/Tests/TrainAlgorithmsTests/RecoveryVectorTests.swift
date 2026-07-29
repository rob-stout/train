import Testing
import Foundation
@testable import TrainAlgorithms

private struct RecoveryVectorFile: Decodable {
    let cases: [RecoveryCase]
}

private struct RecoveryCase: Decodable {
    let id: String
    let hrvSource: HRVSource?
    let sample: SampleDict
    let baselines: BaselinesDict
    let expected: RecoveryExpected
}

private struct SampleDict: Decodable {
    let lnRMSSD: Double?
    let rhr: Double?
    let respiratoryRate: Double?
    let sleepPerformance: Double?
}

private struct BaselineStat: Decodable {
    let mean: Double
    let sd: Double
    let sampleCount: Int
}

private struct BaselinesDict: Decodable {
    let lnRMSSD: BaselineStat?
    let rhr: BaselineStat?
    let respiratoryRate: BaselineStat?
    let sleepPerformance: BaselineStat?
}

private struct RecoveryExpected: Decodable {
    let percent: Double
    let band: RecoveryBand
    let inputsUsed: [RecoveryInput]
    let confidence: Double
}

struct RecoveryVectorTests {
    private func loadVectors() throws -> RecoveryVectorFile {
        try TestVectorLoading.load(RecoveryVectorFile.self, relativePath: "recovery/recovery-vectors.json")
    }

    private func makeBaseline(_ metric: BaselineMetricKind, _ stat: BaselineStat?) -> AlgorithmBaseline? {
        guard let stat else { return nil }
        return AlgorithmBaseline(metric: metric, mean: stat.mean, sd: stat.sd, windowDays: 14, sampleCount: stat.sampleCount)
    }

    @Test func goldenVectorsMatch() throws {
        let file = try loadVectors()
        #expect(!file.cases.isEmpty)

        for vectorCase in file.cases {
            let input = OvernightInput(
                lnRMSSD: vectorCase.sample.lnRMSSD,
                hrvSource: vectorCase.hrvSource,
                rhr: vectorCase.sample.rhr,
                respiratoryRate: vectorCase.sample.respiratoryRate,
                sleepPerformance: vectorCase.sample.sleepPerformance
            )
            let baselines = BaselineSet(
                lnRMSSD: makeBaseline(.lnRMSSD, vectorCase.baselines.lnRMSSD),
                rhr: makeBaseline(.rhr, vectorCase.baselines.rhr),
                respiratoryRate: makeBaseline(.respiratoryRate, vectorCase.baselines.respiratoryRate),
                sleepPerformance: makeBaseline(.sleepPerformance, vectorCase.baselines.sleepPerformance)
            )

            let result = Recovery.score(sample: input, baselines: baselines)

            #expect(approxEqual(result.percent, vectorCase.expected.percent, tolerance: 1e-4), "\(vectorCase.id): percent")
            #expect(result.band == vectorCase.expected.band, "\(vectorCase.id): band")
            #expect(result.inputsUsed == Set(vectorCase.expected.inputsUsed), "\(vectorCase.id): inputsUsed")
            #expect(approxEqual(result.confidence, vectorCase.expected.confidence, tolerance: 1e-4), "\(vectorCase.id): confidence")
        }
    }

    // MARK: - Property tests (PLAN §5)

    @Test func neverCrashesWithNoInputsOrBaselines() {
        let result = Recovery.score(sample: OvernightInput(), baselines: BaselineSet())
        #expect(result.percent == 50)
        #expect(result.confidence == 0)
        #expect(result.inputsUsed.isEmpty)
    }

    @Test func percentIsAlwaysBounded() {
        let extreme = OvernightInput(lnRMSSD: 10, rhr: -50, respiratoryRate: 100, sleepPerformance: 500)
        let baselines = BaselineSet(
            lnRMSSD: AlgorithmBaseline(metric: .lnRMSSD, mean: 3, sd: 0.01, windowDays: 14, sampleCount: 20),
            rhr: AlgorithmBaseline(metric: .rhr, mean: 55, sd: 0.01, windowDays: 30, sampleCount: 20),
            respiratoryRate: AlgorithmBaseline(metric: .respiratoryRate, mean: 14, sd: 0.01, windowDays: 30, sampleCount: 20),
            sleepPerformance: AlgorithmBaseline(metric: .sleepPerformance, mean: 85, sd: 0.01, windowDays: 14, sampleCount: 20)
        )
        let result = Recovery.score(sample: extreme, baselines: baselines)
        #expect(result.percent >= 0 && result.percent <= 100)
        #expect(result.confidence >= 0 && result.confidence <= 1)
    }

    /// Higher lnRMSSD relative to baseline never lowers recovery — PLAN §5
    /// monotonicity property.
    @Test func higherLnRMSSDNeverLowersRecovery() {
        let baseline = AlgorithmBaseline(metric: .lnRMSSD, mean: 3.1, sd: 0.1, windowDays: 14, sampleCount: 20)
        let baselines = BaselineSet(lnRMSSD: baseline)

        let lower = Recovery.score(sample: OvernightInput(lnRMSSD: 3.0), baselines: baselines)
        let higher = Recovery.score(sample: OvernightInput(lnRMSSD: 3.2), baselines: baselines)

        #expect(higher.percent >= lower.percent)
    }

    /// Higher RHR relative to baseline (worse recovery input) never raises
    /// recovery — the inverse-direction monotonicity check.
    @Test func higherRHRNeverRaisesRecovery() {
        let baseline = AlgorithmBaseline(metric: .rhr, mean: 55, sd: 2, windowDays: 30, sampleCount: 20)
        let baselines = BaselineSet(rhr: baseline)

        let lower = Recovery.score(sample: OvernightInput(rhr: 50), baselines: baselines)
        let higher = Recovery.score(sample: OvernightInput(rhr: 60), baselines: baselines)

        #expect(higher.percent <= lower.percent)
    }

    /// Elevated respiratory rate never *raises* recovery, and a rate below
    /// baseline is never a penalty — spec §5.1's elevation-only dead band.
    @Test func respiratoryRateOnlyPenalisesElevationBeyondTheDeadBand() {
        let baseline = AlgorithmBaseline(metric: .respiratoryRate, mean: 14, sd: 0.8, windowDays: 30, sampleCount: 40)
        let baselines = BaselineSet(respiratoryRate: baseline)

        let atBaseline = Recovery.score(sample: OvernightInput(respiratoryRate: 14), baselines: baselines)
        let wellBelow = Recovery.score(sample: OvernightInput(respiratoryRate: 11), baselines: baselines)
        let insideDeadBand = Recovery.score(sample: OvernightInput(respiratoryRate: 14.35), baselines: baselines)
        let elevated = Recovery.score(sample: OvernightInput(respiratoryRate: 17), baselines: baselines)

        #expect(atBaseline.percent == 50)
        #expect(wellBelow.percent == 50, "a low respiratory rate is not a recovery deficit")
        #expect(insideDeadBand.percent == 50, "changes inside ±0.5 SD are noise, not signal")
        #expect(elevated.percent < 50)
    }

    /// The SDNN fallback keeps its blend weight (it's still the night's best
    /// HRV signal) and is discounted in confidence only — spec §5.5.
    @Test func sdnnFallbackDiscountsConfidenceNotScore() {
        let baselines = BaselineSet(
            lnRMSSD: AlgorithmBaseline(metric: .lnRMSSD, mean: 3.1, sd: 0.1, windowDays: 14, sampleCount: 20)
        )
        let raw = Recovery.score(sample: OvernightInput(lnRMSSD: 3.3, hrvSource: .beatToBeat), baselines: baselines)
        let fallback = Recovery.score(sample: OvernightInput(lnRMSSD: 3.3, hrvSource: .sdnnFallback), baselines: baselines)
        let unflagged = Recovery.score(sample: OvernightInput(lnRMSSD: 3.3), baselines: baselines)

        #expect(fallback.percent == raw.percent)
        #expect(fallback.confidence < raw.confidence)
        #expect(approxEqual(fallback.confidence, raw.confidence * Recovery.sdnnFallbackConfidenceFactor))
        #expect(unflagged.confidence == raw.confidence, "an absent source flag means beat-to-beat, not penalised")
    }

    /// PLAN §5: the score must not depend on Swift's per-process Set/Dictionary
    /// hash seed. Repeated scoring of identical inputs must be bit-identical.
    @Test func scoreIsBitReproducibleAcrossRepeatedEvaluation() {
        let sample = OvernightInput(lnRMSSD: 3.27, rhr: 52.4, respiratoryRate: 15.3, sleepPerformance: 91.5)
        let baselines = BaselineSet(
            lnRMSSD: AlgorithmBaseline(metric: .lnRMSSD, mean: 3.1, sd: 0.13, windowDays: 14, sampleCount: 14),
            rhr: AlgorithmBaseline(metric: .rhr, mean: 55, sd: 2.3, windowDays: 30, sampleCount: 30),
            respiratoryRate: AlgorithmBaseline(metric: .respiratoryRate, mean: 14.2, sd: 0.77, windowDays: 30, sampleCount: 30),
            sleepPerformance: AlgorithmBaseline(metric: .sleepPerformance, mean: 85, sd: 6.1, windowDays: 14, sampleCount: 14)
        )
        let reference = Recovery.score(sample: sample, baselines: baselines)
        for _ in 0..<100 {
            let repeated = Recovery.score(sample: sample, baselines: baselines)
            #expect(repeated.percent == reference.percent)
            #expect(repeated.confidence == reference.confidence)
        }
    }
}
