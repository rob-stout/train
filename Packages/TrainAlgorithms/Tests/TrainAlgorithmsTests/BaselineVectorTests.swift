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
}
