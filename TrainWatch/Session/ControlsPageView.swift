import SwiftUI
import TrainWorkoutEngine

/// DESIGN/01 §1.2 — Controls page: End/Pause semicircle pair (top) + Lap/
/// Water Lock secondary row. Tap-then-undo (End pauses, doesn't end) and
/// the Stacks Lap-suppression variation are both implemented per spec;
/// exact geometry (96pt/88pt assembly diameter breakpoints, 2pt seam) is
/// approximated with fixed sizes rather than the full `@ScaledMetric`/
/// device-matrix token system Lane 2 owns.
struct ControlsPageView: View {
    let controller: WorkoutSessionController
    let waterLock: WaterLockController
    /// DESIGN/01 §1.2 "Per-workout-type variation — Stacks": Lap is
    /// suppressed for Stacks sessions (the segment tile is the boundary
    /// control) — the slot renders as an inert spacer, not a re-centred
    /// Water Lock.
    let isStacksSession: Bool
    let onEndTapped: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            primaryRow
            secondaryRow
        }
        .padding(.top, 20)
    }

    private var primaryRow: some View {
        HStack(spacing: 2) {
            Button(action: onEndTapped) {
                ZStack {
                    Color.red
                    Image(systemName: "xmark")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
            .clipShape(HalfCircle(leading: true))
            .accessibilityLabel("End Workout")
            .accessibilityHint("Pauses the workout. Ends automatically in 8 seconds unless you resume.")

            Button(action: togglePause) {
                ZStack {
                    Color.orange
                    Image(systemName: controller.phase == .paused ? "play.fill" : "pause.fill")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
            .clipShape(HalfCircle(leading: false))
            .accessibilityLabel(controller.phase == .paused ? "Resume Workout" : "Pause Workout")
        }
        .frame(width: 96, height: 96)
        .clipShape(Circle())
    }

    private var secondaryRow: some View {
        HStack(spacing: 16) {
            if isStacksSession {
                Color.clear.frame(width: 52, height: 52) // inert spacer, §1.2
            } else {
                Button {
                    Task { try? await controller.recordLap() }
                } label: {
                    Image(systemName: "flag.fill")
                        .font(.system(size: 20))
                }
                .frame(width: 52, height: 52)
                .background(.white.opacity(0.12), in: Circle())
                .accessibilityLabel("Lap")
            }

            if waterLock.isSupported {
                Button {
                    waterLock.engage()
                } label: {
                    Image(systemName: "drop.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(.teal)
                }
                .frame(width: 52, height: 52)
                .background(.white.opacity(0.12), in: Circle())
                .overlay(
                    Circle().strokeBorder(.teal, lineWidth: waterLock.isEngaged ? 2 : 0)
                )
                .accessibilityLabel("Water Lock")
            }
        }
    }

    private func togglePause() {
        Task {
            if controller.phase == .paused {
                try? await controller.resumeFromPause()
            } else {
                try? await controller.pauseForBreak()
            }
        }
    }
}

/// One half of the End/Pause assembly circle — a leading or trailing
/// semicircle whose flat edge sits on the shape's vertical seam.
private struct HalfCircle: Shape {
    let leading: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        let startAngle = Angle.degrees(leading ? 90 : -90)
        let endAngle = Angle.degrees(leading ? 270 : 90)
        path.move(to: center)
        path.addArc(center: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: false)
        path.closeSubpath()
        return path
    }
}
