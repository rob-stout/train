import Testing
@testable import TrainAlgorithms

struct TrainAlgorithmsPackageInfoTests {
    @Test func packageBuilds() {
        #expect(TrainAlgorithmsPackageInfo.name == "TrainAlgorithms")
    }
}
