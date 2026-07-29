import Foundation
import Testing
import TrainCore
import TrainMetricViews
import TrainWorkoutEngine
@testable import TrainWatch

/// The seam Lane 1's `LiveMetricsStore` and Lane 2's `TrainMetricViews`
/// meet at — a silent mis-mapping here would show the wrong numeral/
/// availability on every live watch tile with no test elsewhere to catch it
/// (neither package can see the other's types).
struct LiveMetricsSourceAdapterTests {
    @Test func scalarBecomesLiveWithNoSecondaryNumber() {
        let result = LiveMetricsSourceAdapter.convert(.scalar(152))
        #expect(result.availability == .live)
        #expect(result.number == 152)
        #expect(result.secondaryNumber == nil)
    }

    @Test func durationCarriesRawSecondsAsTheNumber() {
        let result = LiveMetricsSourceAdapter.convert(.duration(925))
        #expect(result.availability == .live)
        #expect(result.number == 925) // MetricFormatting dispatches seconds→mm:ss from kind.unitStyle, not here
    }

    @Test func zoneCarriesRawValueAndIndexButDropsTotal() {
        let result = LiveMetricsSourceAdapter.convert(.zone(index: 3, total: 5, value: 162))
        #expect(result.availability == .live)
        #expect(result.number == 162)
        #expect(result.secondaryNumber == 3)
    }

    @Test func signedDurationCarriesRawSeconds() {
        let result = LiveMetricsSourceAdapter.convert(.signedDuration(-12))
        #expect(result.availability == .live)
        #expect(result.number == -12)
    }

    @Test func textBecomesUnavailableRatherThanCoercedIntoANumber() {
        let result = LiveMetricsSourceAdapter.convert(.text("n/a"))
        #expect(result.availability == .unavailable)
        #expect(result.number == nil)
    }

    @Test func acquiringAndUnavailablePassThrough() {
        #expect(LiveMetricsSourceAdapter.convert(.acquiring).availability == .acquiring)
        #expect(LiveMetricsSourceAdapter.convert(.unavailable).availability == .unavailable)
    }

    @Test func valueForwardsThroughARealLiveMetricsStore() {
        let store = LiveMetricsStore()
        store.update(.heartRate, value: .scalar(140))
        let adapter = LiveMetricsSourceAdapter(store: store)

        let value = adapter.value(for: .heartRate)
        #expect(value?.availability == .live)
        #expect(value?.number == 140)
    }

    @Test func kindNeverUpdatedReturnsNil() {
        let store = LiveMetricsStore()
        let adapter = LiveMetricsSourceAdapter(store: store)
        #expect(adapter.value(for: .cyclingPower) == nil)
    }

    /// Composite accessors have no data source in `LiveMetricsStore` — the
    /// adapter must fall back to `MetricSource`'s empty/nil defaults, not
    /// crash or fabricate content.
    @Test func compositeAccessorsAreEmptyByDefault() {
        let adapter = LiveMetricsSourceAdapter(store: LiveMetricsStore())
        #expect(adapter.listRows(for: .splits).isEmpty)
        #expect(adapter.activityRingProgress() == nil)
        #expect(adapter.stackSegmentInfo() == nil)
        #expect(adapter.pacerDelta() == nil)
    }
}
