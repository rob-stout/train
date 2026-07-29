import Testing
import Foundation
@testable import TrainAlgorithms

private struct BaselineVectorFile: Decodable {
    let cases: [BaselineCase]
}

private struct BaselineCase: Decodable {
    let id: String
    let metric: BaselineMetricKind
    let windowDays: Int
    let minimumSettledSampleCount: Int
    let historyDates: [String]
    let historyValues: [Double]
    let asOfDate: String
    let expected: BaselineExpected?
}

private struct BaselineExpected: Decodable {
    let metric: BaselineMetricKind
    let mean: Double
    let sd: Double
    let windowDays: Int
    let sampleCount: Int
}

struct BaselineVectorTests {
    private func loadVectors() throws -> BaselineVectorFile {
        try TestVectorLoading.load(BaselineVectorFile.self, relativePath: "baselines/baseline-vectors.json")
    }

    @Test func goldenVectorsMatch() throws {
        let file = try loadVectors()
        #expect(!file.cases.isEmpty)

        for vectorCase in file.cases {
            let history = try zip(vectorCase.historyDates, vectorCase.historyValues).map { dateString, value in
                let date = try #require(VectorDateParsing.day(dateString), "\(vectorCase.id): bad date \(dateString)")
                return BaselineSample(date: date, value: value)
            }
            let asOf = try #require(VectorDateParsing.day(vectorCase.asOfDate), "\(vectorCase.id): bad asOfDate")
            let config = BaselineConfig(windowDays: vectorCase.windowDays, minimumSettledSampleCount: vectorCase.minimumSettledSampleCount)

            let actual = Baselines.compute(metric: vectorCase.metric, history: history, asOf: asOf, config: config)

            switch (actual, vectorCase.expected) {
            case (nil, nil):
                break
            case let (.some(actual), .some(expected)):
                #expect(approxEqual(actual.mean, expected.mean), "\(vectorCase.id): mean")
                #expect(approxEqual(actual.sd, expected.sd), "\(vectorCase.id): sd")
                #expect(actual.windowDays == expected.windowDays, "\(vectorCase.id): windowDays")
                #expect(actual.sampleCount == expected.sampleCount, "\(vectorCase.id): sampleCount")
            default:
                Issue.record("\(vectorCase.id): niliability mismatch")
            }
        }
    }

    @Test func emptyHistoryNeverCrashes() {
        let result = Baselines.compute(metric: .lnRMSSD, history: [], asOf: Date())
        #expect(result == nil)
    }

    /// PLAN §5 permutation-invariance: mean/SD over a window are set
    /// statistics, so the order history arrives in must not change them.
    @Test func historyOrderDoesNotChangeBaseline() throws {
        let asOf = try #require(VectorDateParsing.day("2026-01-20"))
        let history = try (0..<12).map { offset in
            let date = try #require(VectorDateParsing.day(String(format: "2026-01-%02d", offset + 8)))
            return BaselineSample(date: date, value: 3.0 + Double(offset % 5) * 0.03)
        }
        let reference = try #require(Baselines.compute(metric: .lnRMSSD, history: history, asOf: asOf))

        var generator = SystemRandomNumberGenerator()
        for _ in 0..<20 {
            let shuffled = Baselines.compute(metric: .lnRMSSD, history: history.shuffled(using: &generator), asOf: asOf)
            #expect(shuffled == reference)
        }
    }

    /// The window is half-open `(asOf - windowDays, asOf]` — exactly
    /// `windowDays` daily samples, not `windowDays + 1` (spec §4.2).
    @Test func windowHoldsExactlyWindowDaysOfDailySamples() throws {
        let asOf = try #require(VectorDateParsing.day("2026-02-01"))
        // 20 consecutive daily samples ending on `asOf`; only the trailing 14
        // (asOf itself plus the 13 days before it) may land in the window.
        let history = (0..<20).map { offset in
            BaselineSample(date: asOf.addingTimeInterval(Double(-offset) * 86_400), value: Double(offset))
        }
        let baseline = try #require(Baselines.compute(metric: .lnRMSSD, history: history, asOf: asOf))
        #expect(baseline.sampleCount == 14)
    }
}
