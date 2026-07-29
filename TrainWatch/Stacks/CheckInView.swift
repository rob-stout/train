import SwiftUI
import TrainCore
import TrainStacksKit

/// DESIGN/03 §2.3 — full-screen check-in takeover. Exactly two secondary
/// targets (`[RC-2][RC-3]`); no auto-accept in Phase 1 (§2.5's ring stays
/// unbuilt-in-UI here — `autoAcceptEnabled` is threaded through but always
/// `false`, so this view never renders it, per §2.5 "zero visual footprint
/// in Phase 1").
struct CheckInView: View {
    let summary: CheckInSummary
    let isLuminanceReduced: Bool
    let onConfirmNext: () -> Void
    let onDifferent: () -> Void
    let onStillOn: () -> Void

    /// §5.3.2 — guards a double-tap on Next from advancing twice.
    @State private var hasConfirmed = false

    private var headerText: String {
        summary.isFinal ? "LAST STATION DONE" : "\(summary.justFinishedType.displayName.uppercased()) DONE"
    }

    private var nextLabel: String {
        summary.isFinal ? "Finish Workout" : summary.suggestedNext.displayName
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 4) {
                Text(headerText)
                    .font(.caption2)
                    .foregroundStyle(isLuminanceReduced ? .tertiary : .secondary)

                Text(StacksFormatting.clock(summary.duration))
                    .font(isLuminanceReduced ? .system(size: 34, weight: .regular) : .system(size: 34, weight: .bold))
                    .monospacedDigit()

                if let statLine = StacksFormatting.statLine(avgHR: summary.avgHR, calories: summary.calories) {
                    Text(statLine)
                        .font(.caption)
                        .foregroundStyle(isLuminanceReduced ? .tertiary : .secondary)
                }
            }
            .padding(.top, 8)

            Spacer(minLength: 8)

            VStack(spacing: 4) {
                if !summary.isFinal {
                    Text("NEXT")
                        .font(.caption2)
                        .foregroundStyle(isLuminanceReduced ? .tertiary : .secondary)
                }
                Button {
                    confirmOnce { onConfirmNext() }
                } label: {
                    Text(nextLabel)
                        .font(.title3.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .tint(isLuminanceReduced ? Color.clear : Color.accentColor)
                .foregroundStyle(isLuminanceReduced ? Color.secondary : Color.white)
                .disabled(hasConfirmed)
            }
            .padding(.horizontal, 8)

            Spacer(minLength: 8)

            HStack(spacing: 1) {
                Button {
                    confirmOnce { onStillOn() }
                } label: {
                    Text("Still on \(summary.justFinishedType.displayName)")
                        .font(.system(size: 12))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)

                Divider()

                Button {
                    // Not wrapped in `confirmOnce`: opening the picker
                    // isn't itself an irreversible confirm — the user can
                    // cancel the sheet and land back on this same check-in,
                    // so `hasConfirmed` must not latch until a station is
                    // actually picked (which arrives via a fresh `onDifferent`
                    // picker-sheet flow the host view owns, not this tap).
                    onDifferent()
                } label: {
                    Text("Different")
                        .font(.system(size: 12))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
            }
            .foregroundStyle(isLuminanceReduced ? .tertiary : .primary)
            .frame(height: 44)
            // Safe to disable both once `hasConfirmed` latches: that now
            // only happens via Next/Finish or "Still on", both of which
            // dismiss this screen — "Different" never sets it.
            .disabled(hasConfirmed)
        }
    }

    /// `hasConfirmed` is only latched by the two irreversible exits (Next/
    /// Finish Workout, "Still on {Segment}"). A "Different" picker selection
    /// dismisses this screen entirely (the host swaps it out once the
    /// engine's phase leaves `.checkIn`), so it never needs this guard.
    private func confirmOnce(_ action: () -> Void) {
        guard !hasConfirmed else { return }
        hasConfirmed = true
        action()
    }
}

#Preview("Default") {
    CheckInView(
        summary: CheckInSummary(justFinishedType: .rower, duration: 287, avgHR: 158, calories: 61, suggestedNext: .floor, isFinal: false),
        isLuminanceReduced: false,
        onConfirmNext: {}, onDifferent: {}, onStillOn: {}
    )
}

#Preview("Final") {
    CheckInView(
        summary: CheckInSummary(justFinishedType: .rower, duration: 287, avgHR: 158, calories: 61, suggestedNext: .floor, isFinal: true),
        isLuminanceReduced: false,
        onConfirmNext: {}, onDifferent: {}, onStillOn: {}
    )
}
