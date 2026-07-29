import Testing
import Foundation
@testable import Train

struct BulkApplyPromptTrackerTests {
    private func makeTracker() -> BulkApplyPromptTracker {
        let suiteName = "BulkApplyPromptTrackerTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        return BulkApplyPromptTracker(defaults: defaults)
    }

    @Test func freshLayoutShouldAutoPrompt() {
        let tracker = makeTracker()
        #expect(tracker.shouldAutoPrompt(for: UUID()) == true)
    }

    @Test func autoPromptsAtMostTwice() {
        let tracker = makeTracker()
        let layoutID = UUID()

        #expect(tracker.shouldAutoPrompt(for: layoutID) == true)
        tracker.recordAutoPresentation(for: layoutID) // first Done
        tracker.recordDecline(for: layoutID)

        #expect(tracker.shouldAutoPrompt(for: layoutID) == true) // once more after a decline
        tracker.recordAutoPresentation(for: layoutID) // second Done
        tracker.recordDecline(for: layoutID)

        #expect(tracker.shouldAutoPrompt(for: layoutID) == false) // never a third time
    }

    @Test func recordDeclineStampsTimestamp() {
        let tracker = makeTracker()
        let layoutID = UUID()

        #expect(tracker.record(for: layoutID).declinedAt == nil)
        tracker.recordDecline(for: layoutID)

        #expect(tracker.record(for: layoutID).declinedAt != nil)
    }

    @Test func recordsAreIndependentPerLayout() {
        let tracker = makeTracker()
        let layoutA = UUID()
        let layoutB = UUID()

        tracker.recordAutoPresentation(for: layoutA)
        tracker.recordAutoPresentation(for: layoutA)

        #expect(tracker.shouldAutoPrompt(for: layoutA) == false)
        #expect(tracker.shouldAutoPrompt(for: layoutB) == true)
    }
}
