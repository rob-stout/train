# Back-test harness fixture

`synthetic-fixture.csv` is a 21-day synthetic daily-sample sequence
(cold start -> a build-up week -> a hard/travel week with two missing
lnRMSSD readings -> a recovery week) used by `BackTestHarnessTests` to
demonstrate the T3.5 harness end-to-end (PLAN §3, §5 "Back-test harness").

## Input CSV schema

```
date,actualSleepMinutes,lnRMSSD,rhr,respiratoryRate,dailyZoneWeightedMinutes
```

- `date` — `yyyy-MM-dd`, UTC, one row per day.
- `actualSleepMinutes` — minutes slept that night, or blank if unknown.
- `lnRMSSD` — already-computed lnRMSSD for the night (see
  `docs/algorithm-spec.md` §3 for how this is derived from a raw
  beat-to-beat series upstream), or blank if unavailable.
- `rhr` — sleeping resting heart rate (bpm), or blank.
- `respiratoryRate` — breaths/min, or blank.
- `dailyZoneWeightedMinutes` — the day's total zone-weighted-minutes
  (spec §6.1), already aggregated from that day's workout(s)' raw HR
  samples. `0` for a rest day.

**This is a first-pass, deliberately simplified schema** — it models one
aggregated sample per day, not Rob's real HealthKit export (which will be
raw beat-to-beat series + per-workout HR streams). Once Rob's actual export
format is known, a small converter step maps it into this CSV shape (or the
harness's `DailyRecord` type directly) — that conversion isn't built yet,
by design (PLAN: "Rob's real export gets run later"). The pipeline logic in
`BackTestPipeline` doesn't need to change either way; only the parsing step
would.

## Output CSV schema

```
date,recoveryPercent,band,confidence,strain
```

One row per input day, in the same order — PLAN §3 T3.5's required
"date, recovery, band, confidence, strain" daily-score CSV.

## Running it

```sh
swift run backtest-cli ../TestVectors/backtest/synthetic-fixture.csv /tmp/out.csv
```

(from `Packages/TrainAlgorithms/BackTestHarness/` — the harness is a
separate nested SPM package there, depending on the parent `TrainAlgorithms`
package via a local path dependency, so that `Packages/TrainAlgorithms`'s
own `xcodebuild test -scheme TrainAlgorithms` gate stays on exactly one
library + one test target; see the comment in `../Package.swift`.)
`BackTestHarnessTests` runs the same pipeline in-process against this
fixture and asserts basic invariants (bounded recovery/strain, band
consistency, no crashes on the missing-data days) — that's the automated
"demonstrates it end-to-end" coverage; this file is for manual/CLI use once
Rob has a real export to run.
