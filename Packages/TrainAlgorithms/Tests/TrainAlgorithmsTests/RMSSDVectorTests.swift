import Testing
import Foundation
@testable import TrainAlgorithms

private struct RMSSDVectorFile: Decodable {
    let cases: [RMSSDCase]
}

private struct RMSSDCase: Decodable {
    let id: String
    let intervalsMS: [Double]
    let expected: RMSSDResult?
}

struct RMSSDVectorTests {
    private func loadVectors() throws -> RMSSDVectorFile {
        try TestVectorLoading.load(RMSSDVectorFile.self, relativePath: "rmssd/rmssd-vectors.json")
    }

    @Test func goldenVectorsMatch() throws {
        let file = try loadVectors()
        #expect(!file.cases.isEmpty)

        for vectorCase in file.cases {
            let actual = RMSSD.lnRMSSD(from: vectorCase.intervalsMS)

            switch (actual, vectorCase.expected) {
            case (nil, nil):
                break // both agree: insufficient/unreliable data
            case let (.some(actual), .some(expected)):
                #expect(
                    approxEqual(actual.rmssdMS, expected.rmssdMS),
                    "\(vectorCase.id): rmssdMS \(actual.rmssdMS) != \(expected.rmssdMS)"
                )
                #expect(
                    approxEqual(actual.lnRMSSD, expected.lnRMSSD),
                    "\(vectorCase.id): lnRMSSD \(actual.lnRMSSD) != \(expected.lnRMSSD)"
                )
                #expect(actual.validDiffCount == expected.validDiffCount, "\(vectorCase.id): validDiffCount")
                #expect(
                    actual.discardedDiffCount == expected.discardedDiffCount,
                    "\(vectorCase.id): discardedDiffCount"
                )
            default:
                Issue.record("\(vectorCase.id): expected niliability mismatch — actual: \(String(describing: actual)), expected: \(String(describing: vectorCase.expected))")
            }
        }
    }

    // MARK: - Property tests (PLAN §5: missing-data never crashes, bounds)

    @Test func emptyIntervalsNeverCrashes() {
        #expect(RMSSD.lnRMSSD(from: []) == nil)
    }

    @Test func singleIntervalNeverCrashes() {
        #expect(RMSSD.lnRMSSD(from: [800]) == nil)
    }

    @Test func allZeroIntervalsNeverCrashes() {
        #expect(RMSSD.lnRMSSD(from: Array(repeating: 0, count: 40)) == nil)
    }

    @Test func negativeIntervalsNeverCrash() {
        #expect(RMSSD.lnRMSSD(from: Array(repeating: -800, count: 40)) == nil)
    }
}
