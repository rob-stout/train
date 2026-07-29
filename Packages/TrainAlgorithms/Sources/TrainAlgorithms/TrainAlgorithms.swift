import Foundation

/// `TrainAlgorithms` is Foundation-only (no HealthKit, no UIKit/SwiftUI) —
/// see PLAN §1/§5. It implements recovery/strain/sleep scoring as pure
/// functions over plain value types, driven by the JSON fixtures in
/// `TestVectors/` (the cross-platform contract also consumed by the Phase 4
/// Kotlin port).
///
/// Lane 3 (T3.1-T3.3) fills this package in, spec-first
/// (`docs/algorithm-spec.md`), against those test vectors. This file is a
/// placeholder marking the package as buildable before that work lands.
public enum TrainAlgorithmsPackageInfo {
    public static let name = "TrainAlgorithms"
}
