import Testing
import SwiftUI
@testable import TrainMetricViews

/// Guards the token pipeline's two failure modes, both of which are silent:
/// the bundled JSON not resolving (everything quietly falls back to the baked
/// literals, so live editing appears to do nothing), and the generated values
/// drifting from `DESIGN/01`.
struct DesignTokenSourceTests {

    #if DEBUG
    // The DEBUG accessors are only live-tunable if `Bundle.module` actually
    // resolves the resource. If it doesn't, TokenOverrides returns nil for
    // everything and the failure is invisible — hence asserting on the loader
    // directly rather than on a token value that would pass either way.
    @Test func bundledTokenJSONResolvesAndParses() {
        #expect(TokenOverrides.number("space.md") == 12)
        #expect(TokenOverrides.color("color.green") != nil)
    }

    @Test func unknownTokenPathReturnsNilRatherThanTrapping() {
        #expect(TokenOverrides.number("space.nope") == nil)
        #expect(TokenOverrides.number("nope.md") == nil)
        #expect(TokenOverrides.color("color.nope") == nil)
    }
    #endif

    // Spot-check the values most likely to be quietly broken by a bad edit:
    // the §2.1b spacing rule (inset <= gutter), the §2.5 per-step floors, and
    // the 45mm gutter breakpoint.
    @Test func spacingRuleHolds() {
        // §2.1b: internal spacing <= external spacing, at every canvas width.
        #expect(DesignTokens.tileInset <= DesignTokens.gridGutter(canvasWidth: 198))
        #expect(DesignTokens.tileInset <= DesignTokens.gridGutter(canvasWidth: 162))
    }

    @Test func gutterBreakpointSplitsAt45mm() {
        // 45mm is 198pt wide, 49mm Ultra 205pt; 44mm is 184pt and below.
        #expect(DesignTokens.gridGutter(canvasWidth: 205) == DesignTokens.spaceMD)
        #expect(DesignTokens.gridGutter(canvasWidth: 198) == DesignTokens.spaceMD)
        #expect(DesignTokens.gridGutter(canvasWidth: 184) == DesignTokens.spaceSM)
        #expect(DesignTokens.gridGutter(canvasWidth: 162) == DesignTokens.spaceSM)
    }

    @Test func metricRampDescendsAndKeepsItsEffectiveFloors() {
        let ramp: [DesignTokens.MetricNumeralStyle] = [.hero, .xl, .l, .m, .s]
        let sizes = ramp.map(\.baseSize)
        #expect(sizes == sizes.sorted(by: >), "ramp must descend: \(sizes)")

        // §2.5 R6 — the tighter factor per step exists so no cell scales below
        // type.label.s's 11pt floor. That's the invariant worth locking.
        for step in ramp {
            let floor = step.baseSize * step.minimumScaleFactor
            #expect(floor >= DesignTokens.labelSmallFontSize,
                    "\(step) floors at \(floor)pt, under the 11pt label floor")
        }
    }
}
