import Testing
import Foundation
@testable import TrainWorkoutEngine
import TrainCore

@MainActor
struct WorkoutSessionControllerTests {
    private func makeController(endUndoWindow: TimeInterval = 0.05) -> (WorkoutSessionController, MockWorkoutSessionBacking, InMemorySessionRecoveryStore) {
        let backing = MockWorkoutSessionBacking()
        let recoveryStore = InMemorySessionRecoveryStore()
        let controller = WorkoutSessionController(
            backing: backing,
            recoveryStore: recoveryStore,
            endUndoWindow: endUndoWindow
        )
        return (controller, backing, recoveryStore)
    }

    private var runningType: WorkoutTypeID {
        WorkoutTypeID(activityTypeRawValue: KnownActivityType.running, isOutdoor: false)
    }

    @Test func startTransitionsToRunningAndPersists() async throws {
        let (controller, backing, recoveryStore) = makeController()
        try await controller.start(workoutType: runningType)

        #expect(controller.phase == .running)
        #expect(backing.calls == [.start(runningType)])
        #expect(try recoveryStore.load()?.phase == .running)
        #expect(controller.consumePendingHaptic() == .start)
    }

    @Test func pauseForBreakDoesNotOpenUndoWindow() async throws {
        let (controller, backing, _) = makeController()
        try await controller.start(workoutType: runningType)
        _ = controller.consumePendingHaptic()

        try await controller.pauseForBreak()

        #expect(controller.phase == .paused)
        #expect(controller.endUndoDeadline == nil)
        #expect(backing.calls.last == .pause)
        #expect(controller.consumePendingHaptic() == .stop)
    }

    @Test func endTapPausesWithoutEnding() async throws {
        let (controller, backing, _) = makeController(endUndoWindow: 10)
        try await controller.start(workoutType: runningType)

        try await controller.beginEndUndoWindow()

        #expect(controller.phase == .paused)
        #expect(controller.endUndoDeadline != nil)
        #expect(!backing.calls.contains(.end))
        #expect(backing.calls.contains(.pause))
    }

    @Test func resumeWithinUndoWindowCancelsCommit() async throws {
        let (controller, backing, _) = makeController(endUndoWindow: 0.1)
        try await controller.start(workoutType: runningType)
        try await controller.beginEndUndoWindow()

        try await controller.cancelEndUndo()
        #expect(controller.phase == .running)
        #expect(controller.endUndoDeadline == nil)

        // Wait past where the auto-commit would have fired, and confirm it
        // didn't — the cancellation must actually stop the scheduled task.
        try await Task.sleep(for: .seconds(0.3))
        #expect(!backing.calls.contains(.end))
    }

    @Test func undoWindowElapsingCommitsEnd() async throws {
        let (controller, backing, recoveryStore) = makeController(endUndoWindow: 0.05)
        try await controller.start(workoutType: runningType)
        try await controller.beginEndUndoWindow()

        try await Task.sleep(for: .seconds(0.3))

        #expect(controller.phase == .ended)
        #expect(backing.calls.contains(.end))
        #expect(try recoveryStore.load() == nil)
    }

    @Test func explicitCommitEndClearsRecoveryRecord() async throws {
        let (controller, backing, recoveryStore) = makeController(endUndoWindow: 10)
        try await controller.start(workoutType: runningType)
        try await controller.beginEndUndoWindow()

        let summary = try await controller.commitEnd()

        #expect(controller.phase == .ended)
        #expect(summary.workoutID == backing.endResultToReturn.workoutID)
        #expect(try recoveryStore.load() == nil)
    }

    @Test func recoverActiveWorkoutSessionRestoresPhaseFromPersistedRecord() async throws {
        let backing = MockWorkoutSessionBacking()
        backing.recoveredSessionToReturn = (runningType, .running)
        let recoveryStore = InMemorySessionRecoveryStore()
        let startDate = Date().addingTimeInterval(-120)
        try recoveryStore.save(PersistedSessionRecord(workoutType: runningType, phase: .running, startDate: startDate))
        let controller = WorkoutSessionController(backing: backing, recoveryStore: recoveryStore)

        let recovered = try await controller.recoverActiveWorkoutSession()

        #expect(recovered?.workoutType == runningType)
        #expect(recovered?.phase == .running)
        #expect(controller.phase == .running)
        #expect(backing.calls.contains(.recoverActiveSession))
    }

    @Test func recoverActiveWorkoutSessionReturnsNilWhenHealthKitHasNoLiveSession() async throws {
        let backing = MockWorkoutSessionBacking()
        backing.recoveredSessionToReturn = nil
        let recoveryStore = InMemorySessionRecoveryStore()
        try recoveryStore.save(PersistedSessionRecord(workoutType: runningType, phase: .running, startDate: Date()))
        let controller = WorkoutSessionController(backing: backing, recoveryStore: recoveryStore)

        let recovered = try await controller.recoverActiveWorkoutSession()

        #expect(recovered == nil)
        #expect(try recoveryStore.load() == nil)
    }

    @Test func recoverActiveWorkoutSessionReturnsNilWhenNothingPersisted() async throws {
        let (controller, backing, _) = makeController()
        let recovered = try await controller.recoverActiveWorkoutSession()
        #expect(recovered == nil)
        #expect(!backing.calls.contains(.recoverActiveSession))
    }

    @Test func elapsedTimeFreezesImmediatelyOnPause() async throws {
        let (controller, _, _) = makeController()
        try await controller.start(workoutType: runningType)
        try await Task.sleep(for: .seconds(0.2))
        try await controller.pauseForBreak()

        guard case .duration(let frozen)? = controller.metricsStore.value(for: .elapsedTime) else {
            Issue.record("expected a duration value")
            return
        }
        try await Task.sleep(for: .seconds(0.2))
        guard case .duration(let stillFrozen)? = controller.metricsStore.value(for: .elapsedTime) else {
            Issue.record("expected a duration value")
            return
        }
        #expect(frozen == stillFrozen)
    }

    @Test func lapRecordsEventAndFiresClickHaptic() async throws {
        let (controller, backing, _) = makeController()
        try await controller.start(workoutType: runningType)
        _ = controller.consumePendingHaptic()

        try await controller.recordLap()

        #expect(backing.calls.contains(.recordEvent(.lap)))
        #expect(controller.consumePendingHaptic() == .lap)
    }
}
