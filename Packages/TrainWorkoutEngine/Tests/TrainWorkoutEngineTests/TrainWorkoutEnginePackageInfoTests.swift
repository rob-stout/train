import Testing
@testable import TrainWorkoutEngine

struct TrainWorkoutEnginePackageInfoTests {
    @Test func packageBuildsAndLinksTrainCore() {
        #expect(TrainWorkoutEnginePackageInfo.name == "TrainWorkoutEngine")
        #expect(TrainWorkoutEnginePackageInfo.sampleWorkoutType.isOutdoor)
    }
}
