import Testing
@testable import TrainWorkoutEngine
import TrainCore

struct WorkoutMetricMappingTests {
    @Test func elapsedTimeWrapsAsDuration() {
        #expect(WorkoutMetricMapping.value(rawValue: 42, for: .elapsedTime) == .duration(42))
    }

    @Test func groundContactWrapsAsDuration() {
        #expect(WorkoutMetricMapping.value(rawValue: 224, for: .groundContact) == .duration(224))
    }

    @Test func heartRateWrapsAsScalar() {
        #expect(WorkoutMetricMapping.value(rawValue: 152, for: .heartRate) == .scalar(152))
    }
}
