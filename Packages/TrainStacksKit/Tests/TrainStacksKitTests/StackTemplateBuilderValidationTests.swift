import Testing
import Foundation
import TrainCore
@testable import TrainStacksKit

@Suite("StackTemplateBuilderValidation")
struct StackTemplateBuilderValidationTests {
    @Test("Save requires a non-empty trimmed name and at least 1 segment")
    func saveValidity() {
        #expect(StackTemplateBuilderValidation.isValid(name: "My Class", segments: [.treadmill]) == true)
        #expect(StackTemplateBuilderValidation.isValid(name: "   ", segments: [.treadmill]) == false)
        #expect(StackTemplateBuilderValidation.isValid(name: "", segments: [.treadmill]) == false)
        #expect(StackTemplateBuilderValidation.isValid(name: "My Class", segments: []) == false)
    }

    @Test("1-segment nudge only at exactly 1 segment")
    func singleSegmentNudge() {
        #expect(StackTemplateBuilderValidation.showsSingleSegmentNudge(segments: [.treadmill]) == true)
        #expect(StackTemplateBuilderValidation.showsSingleSegmentNudge(segments: []) == false)
        #expect(StackTemplateBuilderValidation.showsSingleSegmentNudge(segments: [.treadmill, .floor]) == false)
    }

    @Test("name collision is case/whitespace-insensitive and excludes self on edit")
    func nameCollision() {
        let existing = ["Barry's — Full", "OTF — 3G"]
        #expect(StackTemplateBuilderValidation.isNameCollision(name: "barry's — full", existingNames: existing))
        #expect(StackTemplateBuilderValidation.isNameCollision(name: "  OTF — 3G  ", existingNames: existing))
        #expect(!StackTemplateBuilderValidation.isNameCollision(name: "My New Class", existingNames: existing))
        #expect(!StackTemplateBuilderValidation.isNameCollision(
            name: "OTF — 3G", existingNames: existing, excluding: "OTF — 3G"
        ))
    }
}

@Suite("StackTemplatePlausibility")
struct StackTemplatePlausibilityTests {
    @Test("4/hr worked example matches RC-7's corrected derivation")
    func fourPerHourWorkedExample() {
        let priors = TimingPriors.derived(fromRotationsPerHour: 4)
        let plausibility = StackTemplatePlausibility.derive(segmentCount: 4, timingPriors: priors)
        #expect(plausibility.segmentCount == 4)
        #expect(plausibility.transitionCount == 3) // gaps between, never after the last
        #expect(plausibility.segmentDuration == 660) // midpoint of 10-12 min = 11:00
        #expect(plausibility.transitionDuration == 240) // midpoint of 3-5 min = 4:00
        #expect(plausibility.total == 4 * 660 + 3 * 240)
    }

    @Test("3/hr worked example")
    func threePerHourWorkedExample() {
        let priors = TimingPriors.derived(fromRotationsPerHour: 3)
        let plausibility = StackTemplatePlausibility.derive(segmentCount: 6, timingPriors: priors)
        #expect(plausibility.segmentDuration == 960) // midpoint of 15-17 min = 16:00
        #expect(plausibility.transitionCount == 5)
    }

    @Test("a single-segment template has zero transitions")
    func singleSegmentNoTransitions() {
        let priors = TimingPriors.derived(fromRotationsPerHour: 4)
        let plausibility = StackTemplatePlausibility.derive(segmentCount: 1, timingPriors: priors)
        #expect(plausibility.transitionCount == 0)
    }
}
