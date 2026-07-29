import Testing
@testable import TrainCore

struct BundledTemplatesTests {

    @Test func starterScreenLayoutsLoad() throws {
        let layouts = try BundledTemplates.starterScreenLayouts()
        let names = Set(layouts.map(\.name))
        #expect(names == ["Run", "Lift", "HIIT", "Stacks"])
        for layout in layouts {
            #expect(layout.isStarterTemplate)
            #expect(!layout.pages.isEmpty)
        }
    }

    @Test func stackPresetsLoad() throws {
        let presets = try BundledTemplates.stackPresets()
        let names = Set(presets.map(\.name))
        #expect(names == ["Barry's Bootcamp", "Orangetheory"])
        for preset in presets {
            #expect(!preset.segments.isEmpty)
            #expect(preset.timingPriors == TimingPriors.derived(fromRotationsPerHour: preset.rotationsPerHour))
        }
    }
}
