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

## Structure (populated by Lane 3, T3.1-T3.3)

- `rmssd/` — beat-to-beat interval lists → lnRMSSD, including artifact/gap cases.
- `baselines/` — sample sequences → rolling mean/SD, including cold-start windows.
- `recovery/` — overnight sample + baseline → recovery percent/band/confidence,
  including nominal, missing-input, and cold-start cases.
- `strain/` — synthetic HR-zone time traces → day strain, including the
  log-scale compression property.
- `sleep/` — sleep-stage sequences → need/debt/performance sequences.

## Contract rules

1. Every vector file is plain JSON, no Swift- or Kotlin-specific types.
2. A vector's expected output is the acceptance criterion — if the
   implementation and a vector disagree, the spec is reviewed and either the
   vector is confirmed correct (fix the code) or the spec + vector are
   updated together (never silently patch just the code).
3. Property-test parameters (e.g. "higher lnRMSSD vs. baseline never lowers
   recovery") live here as data (thresholds/ranges), not as
   platform-specific test code, so both platforms encode the same invariants.
