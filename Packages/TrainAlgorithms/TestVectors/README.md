# TrainAlgorithms Test Vectors

This directory is **the cross-platform contract** between the Swift
implementation of recovery/strain/sleep scoring (this package) and the
Kotlin port planned for Phase 4 (Android/Wear OS — see `PLAN.md` §1
"Phasing decision" and §5 "Recovery/strain algorithm spec").

## Why this exists

`TrainAlgorithms` is deliberately Foundation-only — no HealthKit, no
platform UI frameworks — so its logic is a pure function of plain inputs
(heartbeat intervals, quantity readings, dates) to plain outputs (recovery
percent, strain score, sleep debt, etc.). That purity is what makes a
faithful Kotlin re-implementation possible without re-deriving the algorithm
from scratch or drifting from the iOS behavior.

The test vectors in this directory are JSON fixtures: hand-computed
input→output cases (golden vectors) plus property-test parameters
(monotonicity, bounds). **Both platforms' test suites load and assert
against the exact same files.** A vector is only added or changed alongside
a change to `docs/algorithm-spec.md` — the spec and the vectors are the
acceptance test, never code alone (PLAN §5).

## Structure

- `rmssd/rmssd-vectors.json` — beat-to-beat interval lists → lnRMSSD,
  including artifact/gap/pervasive-artifact cases (7 cases).
- `baselines/baseline-vectors.json` — sample sequences → rolling mean/SD,
  including cold-start (single-sample) and half-open-window-boundary cases
  (5 cases). Note the window is `(asOf - windowDays, asOf]` and values are
  summed in ascending order — both are normative for reproducing these
  numbers bit-for-bit (spec §4.2).
- `recovery/recovery-vectors.json` — overnight sample + baselines →
  recovery percent/band/confidence, including nominal, missing-input,
  cold-start, extreme (strongly green/red), SDNN-fallback-confidence, and
  respiratory-rate dead-band cases (9 cases). A case's optional top-level
  `hrvSource` field maps to `OvernightInput.hrvSource` (spec §5.5).
- `strain/strain-vectors.json` — synthetic HR-zone time traces → zone-
  weighted-minutes + strain, including the log-scale compression property
  (day strain vs. sum of per-workout strain), zone-boundary clamping,
  configured-zone-gap resolution, sample-order invariance, and the
  step-hold coverage-gap cap (11 cases). Every non-target case pins
  `maxStepHoldSeconds` explicitly — it is part of the contract, not an
  implicit default the port may guess (spec §6.1).
- `sleep/sleep-vectors.json` — sleep-stage sequences → need/debt/performance,
  including a 3-night compounding-debt sequence, need-ceiling/debt-cap
  clamping, oversleep performance-cap, and bedtime-rounding cases (7 night
  cases + 2 bedtime cases).
- `backtest/` — a synthetic 21-day fixture + schema doc for the T3.5
  back-test harness (`Sources/BackTestHarness`), demonstrating the full
  daily pipeline end-to-end (not itself a golden-vector acceptance file —
  see its own README).

Each vector file is `{ "schemaVersion": Int, "description": String,
"cases": [...] }`; every case carries an `id` and `description` (the "why",
so a Kotlin port author or a future reviewer doesn't have to reverse-engineer
intent from numbers alone) plus the exact input/expected-output shape that
category's pure function takes/returns, per `docs/algorithm-spec.md`.

## Contract rules

1. Every vector file is plain JSON, no Swift- or Kotlin-specific types.
2. A vector's expected output is the acceptance criterion — if the
   implementation and a vector disagree, the spec is reviewed and either the
   vector is confirmed correct (fix the code) or the spec + vector are
   updated together (never silently patch just the code).
3. Property-test parameters (e.g. "higher lnRMSSD vs. baseline never lowers
   recovery") live here as data (thresholds/ranges), not as
   platform-specific test code, so both platforms encode the same invariants.
