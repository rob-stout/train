import Testing
import Foundation
@testable import TrainStacksKit

@Suite("CheckInStaleTracker")
struct CheckInStaleTrackerTests {
    @Test("fires exactly once, only after the 10-minute threshold, on wrist-raise")
    func firesOncePastThreshold() {
        let presentedAt = Date(timeIntervalSince1970: 0)
        var clock = presentedAt
        let tracker = CheckInStaleTracker(presentedAt: presentedAt, now: { clock })

        clock = presentedAt.addingTimeInterval(60) // 1 min in — before threshold
        #expect(tracker.wristRaised() == false)

        clock = presentedAt.addingTimeInterval(601) // just past 10 min
        #expect(tracker.wristRaised() == true)

        clock = presentedAt.addingTimeInterval(700) // later wrist-raise, already fired
        #expect(tracker.wristRaised() == false)
    }

    @Test("never fires if the wrist is never raised past threshold")
    func neverFiresWithoutWristRaise() {
        let presentedAt = Date(timeIntervalSince1970: 0)
        let tracker = CheckInStaleTracker(presentedAt: presentedAt, now: { presentedAt.addingTimeInterval(60) })
        #expect(tracker.wristRaised() == false)
    }
}
