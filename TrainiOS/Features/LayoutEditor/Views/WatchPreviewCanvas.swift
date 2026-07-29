import SwiftUI
import TrainCore

/// Whether a filled tile is tappable (compose mode, §3.3) or purely
/// inspection (preview-for-type mode, §3.4).
public enum PreviewInteractionMode {
    case editable(onTapSlot: (Int) -> Void, onTapEmptySlot: () -> Void)
    case readOnly
}

/// The watch-shaped live-preview-as-editor canvas (DESIGN/02 §4). Renders
/// at the paired watch's real canvas size, honors the 1–3 large / 4–6
/// medium-grid rule, the 3-slot hero/equal arrangement, and the 5-slot
/// wide-footer layout — through `LayoutPreviewRendering` so the real
/// `TrainMetricViews` tiles drop in later without touching this file.
public struct WatchPreviewCanvas<Renderer: LayoutPreviewRendering>: View {
    public let page: MetricPage
    public let canvasSize: WatchCanvasSize
    public let renderer: Renderer
    public let threeSlotArrangement: ThreeSlotArrangement
    public let interaction: PreviewInteractionMode

    public enum ThreeSlotArrangement {
        case stackedThirds
        case heroPlusTwo
    }

    public init(
        page: MetricPage,
        canvasSize: WatchCanvasSize,
        renderer: Renderer,
        threeSlotArrangement: ThreeSlotArrangement = .stackedThirds,
        interaction: PreviewInteractionMode = .readOnly
    ) {
        self.page = page
        self.canvasSize = canvasSize
        self.renderer = renderer
        self.threeSlotArrangement = threeSlotArrangement
        self.interaction = interaction
    }

    public var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: canvasSize.size.width * 0.28, style: .continuous)
                .fill(Color.black)
                .overlay(
                    RoundedRectangle(cornerRadius: canvasSize.size.width * 0.28, style: .continuous)
                        .strokeBorder(Color(.separator), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.15), radius: 6, y: 3)

            content
                .clipShape(RoundedRectangle(cornerRadius: canvasSize.size.width * 0.28, style: .continuous))
        }
        .frame(width: canvasSize.size.width, height: canvasSize.size.height)
    }

    @ViewBuilder
    private var content: some View {
        switch page.slots.count {
        case 1:
            slotButton(index: 0) { renderer.tile(for: page.slots[0], layoutStyle: .large) }
        case 2:
            VStack(spacing: 1) {
                slotButton(index: 0) { renderer.tile(for: page.slots[0], layoutStyle: .large) }
                divider(vertical: false)
                slotButton(index: 1) { renderer.tile(for: page.slots[1], layoutStyle: .large) }
            }
        case 3:
            threeSlotContent
        default:
            mediumGrid
        }
    }

    @ViewBuilder
    private var threeSlotContent: some View {
        switch threeSlotArrangement {
        case .stackedThirds:
            VStack(spacing: 1) {
                ForEach(0..<3, id: \.self) { index in
                    if index > 0 { divider(vertical: false) }
                    slotButton(index: index) { renderer.tile(for: page.slots[index], layoutStyle: .large) }
                }
            }
        case .heroPlusTwo:
            VStack(spacing: 1) {
                slotButton(index: 0) { renderer.tile(for: page.slots[0], layoutStyle: .large) }
                    .frame(height: canvasSize.size.height * 0.6)
                divider(vertical: false)
                HStack(spacing: 1) {
                    slotButton(index: 1) { renderer.tile(for: page.slots[1], layoutStyle: .large) }
                    divider(vertical: true)
                    slotButton(index: 2) { renderer.tile(for: page.slots[2], layoutStyle: .large) }
                }
            }
        }
    }

    /// 4/5/6-slot medium grid. **Deviation note (DESIGN/02 §0 preamble):**
    /// spec 01's 4/5/6-slot grid recipes were under revision (§2.5a,
    /// R13–R15) at the time this was built; this canvas implements the
    /// baseline 2×2 / 2×2+footer / 3×2 arrangement from §2.5's diagrams
    /// and inherits Lane 2's shared grid components once they land, per
    /// DESIGN/02 §0's own note that this document needs no change when
    /// they do.
    @ViewBuilder
    private var mediumGrid: some View {
        switch page.slots.count {
        case 4:
            VStack(spacing: 1) {
                gridRow(indices: [0, 1])
                divider(vertical: false)
                gridRow(indices: [2, 3])
            }
        case 5:
            VStack(spacing: 1) {
                gridRow(indices: [0, 1]).frame(height: canvasSize.size.height * 0.4)
                divider(vertical: false)
                gridRow(indices: [2, 3]).frame(height: canvasSize.size.height * 0.35)
                divider(vertical: false)
                slotButton(index: 4) { renderer.tile(for: page.slots[4], layoutStyle: .mediumGrid) }
            }
        default:
            VStack(spacing: 1) {
                gridRow(indices: [0, 1])
                divider(vertical: false)
                gridRow(indices: [2, 3])
                divider(vertical: false)
                gridRow(indices: [4, 5])
            }
        }
    }

    private func gridRow(indices: [Int]) -> some View {
        HStack(spacing: 1) {
            ForEach(indices, id: \.self) { index in
                if index != indices.first { divider(vertical: true) }
                slotButton(index: index) { renderer.tile(for: page.slots[index], layoutStyle: .mediumGrid) }
            }
        }
    }

    private func divider(vertical: Bool) -> some View {
        Rectangle()
            .fill(Color(.separator).opacity(0.5))
            .frame(width: vertical ? 1 : nil, height: vertical ? nil : 1)
    }

    @ViewBuilder
    private func slotButton<Content: View>(index: Int, @ViewBuilder content: () -> Content) -> some View {
        switch interaction {
        case .readOnly:
            content()
        case .editable(let onTapSlot, _):
            Button { onTapSlot(index) } label: { content() }
                .buttonStyle(.plain)
                .contentShape(Rectangle())
                .frame(minWidth: 44, minHeight: 44)
        }
    }
}
