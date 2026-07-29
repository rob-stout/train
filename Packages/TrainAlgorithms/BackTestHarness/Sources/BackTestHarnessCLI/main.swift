import Foundation
import BackTestHarness

// Thin CLI wrapper around `BackTestHarness` (PLAN §3 T3.5). All the actual
// logic lives in the `BackTestHarness` library target so it's unit-testable
// without shelling out to a process; this file is just argument handling +
// file I/O.
//
// Usage:
//   swift run backtest-cli <input.csv> <output.csv>
//
// Input CSV columns: date,actualSleepMinutes,lnRMSSD,rhr,respiratoryRate,
// dailyZoneWeightedMinutes (blank cells decode as missing/nil for the
// optional columns). See `TestVectors/backtest/README.md` for the schema
// and a synthetic example; this is a first-pass schema pending Rob's real
// HealthKit export shape.

let arguments = CommandLine.arguments

guard arguments.count == 3 else {
    FileHandle.standardError.write(
        Data("Usage: backtest-cli <input.csv> <output.csv>\n".utf8)
    )
    exit(1)
}

let inputPath = arguments[1]
let outputPath = arguments[2]

do {
    let csv = try String(contentsOfFile: inputPath, encoding: .utf8)
    let records = try DailyRecordCSV.parse(csv)
    let rows = BackTestPipeline.run(records)
    let outputCSV = DailyScoreCSV.write(rows)
    try outputCSV.write(toFile: outputPath, atomically: true, encoding: .utf8)
    print("Wrote \(rows.count) daily scores to \(outputPath)")
} catch {
    FileHandle.standardError.write(Data("backtest-cli failed: \(error)\n".utf8))
    exit(1)
}
