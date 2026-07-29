import SwiftUI
import TrainCore

/// 3.4 Metric Picker — DESIGN/02 §3.4. Two modes:
/// - **Compose** (from the Editor, no target type known yet): grouped metric
///   list, availability shown as an inline caption, never blocking (D4).
/// - **Preview-for-type** (from Bulk Apply / Workout Type Detail): renders
///   the *real re-flowed watch canvas* for that type (R3) — never a dimmed
///   metric list.
struct MetricPickerView: View {
    enum Mode {
        case compose(allowsRemove: Bool)
        case previewForType(layout: ScreenLayout, workoutType: CuratedWorkoutType, canvasSize: WatchCanvasSize)
    }

    enum Selection {
        case metric(MetricKind)
        case removeSlot
    }

    let mode: Mode
    var onSelect: ((Selection) -> Void)? = nil

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            switch mode {
            case .compose(let allowsRemove):
                composeList(allowsRemove: allowsRemove)
            case .previewForType(let layout, let workoutType, let canvasSize):
                previewForType(layout: layout, workoutType: workoutType, canvasSize: canvasSize)
            }
        }
    }

    // MARK: Compose mode

    private static let categoryOrder: [(title: String, kinds: [MetricKind])] = [
        ("HEART RATE", [.heartRate, .hrZone]),
        ("PACE & DISTANCE", [.pace, .rollingPace, .distance, .elevationGain, .splits]),
        ("RUNNING FORM", [.cadence, .strideLength, .groundContact, .verticalOscillation, .runningPower]),
        ("CYCLING", [.cyclingPower, .cyclingCadence, .cyclingSpeed, .ftpZone]),
        ("EFFORT & ENERGY", [.calories, .activeCalories, .liveStrain, .activityRings]),
        ("TIME", [.elapsedTime]),
        ("STACKS", [.segments, .stackSegment]),
        ("PACER", [.pacer])
    ]

    private func composeList(allowsRemove: Bool) -> some View {
        List {
            ForEach(Self.categoryOrder, id: \.title) { category in
                Section(category.title) {
                    ForEach(category.kinds, id: \.self) { kind in
                        composeRow(kind)
                    }
                }
            }
            if allowsRemove {
                Section {
                    Button(role: .destructive) {
                        onSelect?(.removeSlot)
                        dismiss()
                    } label: {
                        Label("Remove This Slot", systemImage: "trash")
                    }
                }
            }
        }
        .navigationTitle("Choose a Metric")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
    }

    private func composeRow(_ kind: MetricKind) -> some View {
        Button {
            onSelect?(.metric(kind))
            dismiss()
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(kind.displayName).foregroundStyle(.primary)
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(.tertiary).font(.caption)
                }
                if let caption = availabilityCaption(for: kind) {
                    Text(caption).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    /// D4 compose-mode disclosure — informational, never blocking. Every
    /// metric stays tappable regardless of this caption.
    private func availabilityCaption(for kind: MetricKind) -> String? {
        switch kind {
        case .strideLength, .groundContact, .verticalOscillation, .runningPower:
            return "Outdoor running only"
        case .cyclingPower, .cyclingCadence, .cyclingSpeed, .ftpZone:
            return "Requires a paired sensor"
        default:
            return nil
        }
    }

    // MARK: Preview-for-type mode

    private func previewForType(layout: ScreenLayout, workoutType: CuratedWorkoutType, canvasSize: WatchCanvasSize) -> some View {
        let reflowedPages = StructuralReflow.reflow(pages: layout.pages, for: workoutType.id)
        let hiddenCount = StructuralReflow.hiddenTileCount(pages: layout.pages, for: workoutType.id)

        return VStack(spacing: 16) {
            if hiddenCount > 0 {
                Text("\(hiddenCount) tile\(hiddenCount == 1 ? "" : "s") hidden on \(workoutType.name).")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.top)
            }

            if reflowedPages.isEmpty {
                ContentUnavailableView(
                    "No tiles available",
                    systemImage: "applewatch.slash",
                    description: Text("Every tile on this screen is unavailable for \(workoutType.name).")
                )
            } else {
                TabView {
                    ForEach(Array(reflowedPages.enumerated()), id: \.offset) { _, page in
                        WatchPreviewCanvas(page: page, canvasSize: canvasSize, renderer: TrainMetricViewsPreviewRenderer(), interaction: .readOnly)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .frame(height: canvasSize.size.height + 40)
            }
            Spacer()
        }
        .navigationTitle("On \(workoutType.name)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
    }
}
