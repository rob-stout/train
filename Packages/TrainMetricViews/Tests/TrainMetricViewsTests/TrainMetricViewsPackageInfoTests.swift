import Testing
@testable import TrainMetricViews

struct TrainMetricViewsPackageInfoTests {
    @Test func packageBuildsAndLinksTrainCore() {
        #expect(TrainMetricViewsPackageInfo.name == "TrainMetricViews")
        #expect(TrainMetricViewsPackageInfo.sampleMetricKind.displayName == "Heart Rate")
    }
}
