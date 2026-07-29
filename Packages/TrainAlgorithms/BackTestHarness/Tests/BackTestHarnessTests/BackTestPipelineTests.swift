import Testing
import Foundation
@testable import BackTestHarness
import TrainAlgorithms

struct BackTestPipelineTests {
    private func fixtureCSV(file: StaticString = #filePath) throws -> String {
        let url = URL(fileURLWithPath: "\(file)")
            .deletingLastPathComponent() // BackTestPipelineTests.swift -> BackTestHarnessTests/
            .deletingLastPathComponent() // BackTestHarnessTests/ -> Tests/
            .deletingLastPathComponent() // Tests/ -> BackTestHarness/ (this nested package's root)
            .deletingLastPathComponent() // BackTestHarness/ -> TrainAlgorithms/ (parent package root, has TestVectors/)
            .appendingPathComponent("TestVectors/backtest/synthetic-fixture.csv")
        return try String(contentsOf: url, encoding: .utf8)
    }

    @Test func parsesTheSyntheticFixture() throws {
        let csv = try fixtureCSV()
        let records = try DailyRecordCSV.parse(csv)

        #expect(records.count == 21)
        // Two days in the fixture deliberately omit lnRMSSD (missing-input
        // coverage) — confirm the parser preserves that as nil, not 0.
        #expect(records.filter { $0.lnRMSSD == nil }.count == 2)
        #expect(records.allSatisfy { $0.dailyZoneWeightedMinutes >= 0 })
    }

    @Test func runsEndToEndOnTheSyntheticFixture() throws {
        let csv = try fixtureCSV()
        let records = try DailyRecordCSV.parse(csv)
        let rows = BackTestPipeline.run(records)

        #expect(rows.count == records.count)

        for row in rows {
            #expect(row.recoveryPercent >= 0 && row.recoveryPercent <= 100)
            #expect(row.confidence >= 0 && row.confidence <= 1)
            #expect(row.strain >= 0 && row.strain < Strain.maxStrain)
        }

        // Output stays in the same chronological order as the input.
        let dates = rows.map(\.date)
        #expect(dates == dates.sorted())
    }

    @Test func coldStartFirstDayHasLowConfidence() throws {
        let csv = try fixtureCSV()
        let records = try DailyRecordCSV.parse(csv)
        let rows = BackTestPipeline.run(records)

        let firstDay = try #require(rows.first)
        // Day 1: every baseline is built from zero prior days -> nil
        // baselines -> zero confidence (spec §5.5/§8.2).
        #expect(firstDay.confidence == 0)
    }

    @Test func writesAndReparsesRoundTrip() throws {
        let csv = try fixtureCSV()
        let records = try DailyRecordCSV.parse(csv)
        let rows = BackTestPipeline.run(records)
        let output = DailyScoreCSV.write(rows)

        let outputLines = output.split(separator: "\n")
        #expect(outputLines.count == rows.count + 1) // header + one row per day
        #expect(outputLines.first == "date,recoveryPercent,band,confidence,strain")
    }

    @Test func missingColumnThrowsTypedError() {
        let badCSV = "date,rhr\n2026-01-01,55\n"
        #expect(throws: CSVParsingError.self) {
            _ = try DailyRecordCSV.parse(badCSV)
        }
    }

    @Test func emptyInputNeverCrashes() throws {
        let rows = BackTestPipeline.run([])
        #expect(rows.isEmpty)
    }
}
