import Testing
import Foundation
import TrainCore
@testable import TrainMetricViews

struct VoiceOverTests {

    // §6: expanded spoken form, never the glanceable abbreviation.

    @Test func heartRateSpeaksExpandedUnit() {
        let value = MetricValue.live(152)
        #expect(MetricFormatting.spokenValue(for: .heartRate, value: value) == "152 beats per minute")
    }

    @Test func paceSpeaksMinutesAndSecondsPerMile() {
        let value = MetricValue.live(8 * 60 + 42)
        #expect(MetricFormatting.spokenValue(for: .pace, value: value) == "8 minutes 42 seconds per mile")
    }

    @Test func distanceSpeaksRoundedMiles() {
        let value = MetricValue.live(3.42)
        #expect(MetricFormatting.spokenValue(for: .distance, value: value) == "3.4 miles")
    }

    @Test func hrZoneSpeaksZoneNotFillFraction() {
        let value = MetricValue.live(152, secondaryNumber: 3)
        #expect(MetricFormatting.spokenValue(for: .hrZone, value: value) == "Heart rate zone 3 of 5")
    }

    @Test func liveStrainSpeaksNumeralAndBand() {
        let value = MetricValue.live(11.4)
        #expect(MetricFormatting.spokenValue(for: .liveStrain, value: value) == "Strain 11.4, Moderate")
    }

    @Test func pacerSpeaksAheadOrBehindWithSign() {
        let ahead = MetricValue.live(-12)
        let behind = MetricValue.live(8)
        #expect(MetricFormatting.spokenValue(for: .pacer, value: ahead) == "12 seconds ahead of target pace")
        #expect(MetricFormatting.spokenValue(for: .pacer, value: behind) == "8 seconds behind target pace")
    }

    // §4 states speak their state, not silence or a raw em-dash.

    @Test func acquiringSpeaksAcquiring() {
        let value = MetricValue.acquiring()
        #expect(MetricFormatting.spokenValue(for: .heartRate, value: value) == "Heart Rate, acquiring")
    }

    @Test func acquisitionFailedSpeaksCheckFit() {
        let value = MetricValue(availability: .acquisitionFailed)
        #expect(MetricFormatting.spokenValue(for: .heartRate, value: value) == "Heart Rate, check fit")
    }

    @Test func unavailableSpeaksNotAvailableForThisWorkout() {
        let value = MetricValue.unavailable()
        #expect(MetricFormatting.spokenValue(for: .cyclingPower, value: value) == "Power, not available for this workout")
    }

    @Test func heldValueSpeaksAsIfLive() {
        // §4.4 / §6: a stale-but-held value speaks as if live — no VoiceOver
        // equivalent to a glance, so no benefit to exposing the hold window.
        let live = MetricValue.live(152)
        let held = MetricValue(availability: .held(since: Date()), number: 152)
        #expect(MetricFormatting.spokenValue(for: .heartRate, value: held) == MetricFormatting.spokenValue(for: .heartRate, value: live))
    }

    @Test func elapsedTimeSpeaksFullyExpandedDuration() {
        let value = MetricValue.live(62 * 60 + 18)
        #expect(MetricFormatting.spokenValue(for: .elapsedTime, value: value) == "1 hour 2 minutes 18 seconds")
    }
}
