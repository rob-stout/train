import Testing
import Foundation
@testable import TrainAlgorithms

private struct SleepVectorFile: Decodable {
    let cases: [SleepCase]
    let bedtimeCases: [BedtimeCase]
}

private struct SleepCase: Decodable {
    let id: String
    let nights: [NightCase]
}

private struct NightCase: Decodable {
    let input: NightInput
    let expected: NightExpected
}

private struct NightInput: Decodable {
    let actualMinutes: Double?
    let baselineMeanMinutes: Double?
    let historyNightCount: Int
    let yesterdayStrain: Double?
    let carriedDebtMinutes: Double
}

private struct NightExpected: Decodable {
    let needMinutes: Double
    let performancePercent: Double?
    let newDebtMinutes: Double?
}

private struct BedtimeCase: Decodable {
    let id: String
    let wakeTimeISO: String
    let needMinutes: Double
    let expectedBedtimeISO: String
}

struct SleepVectorTests {
    private func loadVectors() throws -> SleepVectorFile {
        try TestVectorLoading.load(SleepVectorFile.self, relativePath: "sleep/sleep-vectors.json")
    }

    @Test func goldenNightVectorsMatch() throws {
        let file = try loadVectors()
        #expect(!file.cases.isEmpty)

        for vectorCase in file.cases {
            for (index, night) in vectorCase.nights.enumerated() {
                let input = SleepNightInput(
                    actualMinutes: night.input.actualMinutes,
                    baselineMeanMinutes: night.input.baselineMeanMinutes,
                    historyNightCount: night.input.historyNightCount,
                    yesterdayStrain: night.input.yesterdayStrain,
                    carriedDebtMinutes: night.input.carriedDebtMinutes
                )
                let result = Sleep.night(input)
                let label = "\(vectorCase.id)[\(index)]"

                #expect(approxEqual(result.needMinutes, night.expected.needMinutes), "\(label): needMinutes")

                switch (result.performancePercent, night.expected.performancePercent) {
                case (nil, nil): break
                case let (.some(actual), .some(expected)):
                    #expect(approxEqual(actual, expected, tolerance: 1e-3), "\(label): performancePercent")
                default:
                    Issue.record("\(label): performancePercent niliability mismatch")
                }

                switch (result.newDebtMinutes, night.expected.newDebtMinutes) {
                case (nil, nil): break
                case let (.some(actual), .some(expected)):
                    #expect(approxEqual(actual, expected, tolerance: 1e-3), "\(label): newDebtMinutes")
                default:
                    Issue.record("\(label): newDebtMinutes niliability mismatch")
                }
            }
        }
    }

    @Test func goldenBedtimeVectorsMatch() throws {
        let file = try loadVectors()
        #expect(!file.bedtimeCases.isEmpty)

        for vectorCase in file.bedtimeCases {
            let wakeTime = try #require(VectorDateParsing.iso(vectorCase.wakeTimeISO), "\(vectorCase.id): bad wakeTimeISO")
            let expected = try #require(VectorDateParsing.iso(vectorCase.expectedBedtimeISO), "\(vectorCase.id): bad expectedBedtimeISO")

            let actual = Sleep.bedtime(wakeTime: wakeTime, needMinutes: vectorCase.needMinutes)
            #expect(
                abs(actual.timeIntervalSince(expected)) < 1,
                "\(vectorCase.id): \(actual) != \(expected)"
            )
        }
    }

    // MARK: - Property tests (PLAN §5: bounds, never crashes)

    @Test func needIsAlwaysWithinClampedRange() {
        let extreme = SleepNightInput(
            actualMinutes: nil,
            baselineMeanMinutes: 1000,
            historyNightCount: 30,
            yesterdayStrain: 21,
            carriedDebtMinutes: 1000
        )
        let result = Sleep.night(extreme)
        #expect(result.needMinutes >= Sleep.minimumNeedMinutes)
        #expect(result.needMinutes <= Sleep.maximumNeedMinutes)
    }

    @Test func newDebtNeverExceedsCap() {
        let extreme = SleepNightInput(
            actualMinutes: 0,
            baselineMeanMinutes: 600,
            historyNightCount: 30,
            yesterdayStrain: 21,
            carriedDebtMinutes: 10_000
        )
        let result = Sleep.night(extreme)
        #expect(result.newDebtMinutes.map { $0 <= Sleep.debtCapMinutes } == true)
        #expect(result.newDebtMinutes.map { $0 >= 0 } == true)
    }

    @Test func moreShortfallNeverLowersNextNightsDebt() {
        let base = SleepNightInput(
            actualMinutes: 400,
            baselineMeanMinutes: 480,
            historyNightCount: 20,
            yesterdayStrain: 5,
            carriedDebtMinutes: 0
        )
        let moreShortfall = SleepNightInput(
            actualMinutes: 350,
            baselineMeanMinutes: 480,
            historyNightCount: 20,
            yesterdayStrain: 5,
            carriedDebtMinutes: 0
        )
        let resultBase = Sleep.night(base)
        let resultMoreShortfall = Sleep.night(moreShortfall)
        #expect((resultMoreShortfall.newDebtMinutes ?? 0) >= (resultBase.newDebtMinutes ?? 0))
    }
}
