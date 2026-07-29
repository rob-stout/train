import Testing
import Foundation
@testable import TrainAlgorithms

private struct RecoveryVectorFile: Decodable {
    let cases: [RecoveryCase]
}

private struct RecoveryCase: Decodable {
    let id: String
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
}
