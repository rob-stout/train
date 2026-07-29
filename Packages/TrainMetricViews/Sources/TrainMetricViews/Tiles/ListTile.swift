import SwiftUI
import TrainCore

/// Anatomy C — the scrolling list tile shared by `splits` and `segments`
/// (§2.4). Both use the same row grammar; `segments` additionally carries an
/// avg-HR detail column (DESIGN/03 §2.2).
public struct ListTile: View {
    var kind: MetricKind
    var rows: [MetricListRow]
    var context: TileRenderContext

    public init(kind: MetricKind, rows: [MetricListRow], context: TileRenderContext) {
        self.kind = kind
        self.rows = rows
        self.context = context
    }

    /// Visible rows without scrolling: 3 Active, 2 AOD (§2.4 splits row —
    /// "row 3 dropped to save luminance"; DESIGN/03 §2.2 same rule).
    private var visibleRowCount: Int { context.isAOD ? 2 : 3 }

    public var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.spaceSM) {
            Text(MetricFormatting.label(for: kind))
                .font(DesignTokens.labelFont)
                .tracking(DesignTokens.labelFontSize * DesignTokens.labelTracking)
                .foregroundStyle(DesignTokens.textTertiary(isAOD: context.isAOD))

            if rows.isEmpty {
                Text("—")
                    .font(DesignTokens.bodyFont)
                    .foregroundStyle(DesignTokens.textTertiary(isAOD: context.isAOD))
            } else {
                ForEach(Array(rows.prefix(visibleRowCount).enumerated()), id: \.element.id) { index, row in
                    rowView(row, isNewest: index == 0)
                }
                if rows.count > visibleRowCount {
                    Text("⌄ scroll")
                        .font(DesignTokens.captionSmallFont)
                        .foregroundStyle(DesignTokens.textTertiary(isAOD: context.isAOD))
                }
            }
        }
        .padding(DesignTokens.tileInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .singleAccessibilityElement(label: kind.displayName, value: spokenRows)
    }

    private func rowView(_ row: MetricListRow, isNewest: Bool) -> some View {
        HStack {
            Text(row.primaryLabel)
                .foregroundStyle(rowColor(isNewest: isNewest, isProvisional: row.isProvisional))
            Spacer()
            Text(MetricFormatting.formatDuration(row.duration))
                .foregroundStyle(rowColor(isNewest: isNewest, isProvisional: row.isProvisional))
            if let detail = row.detail {
                Text(detail)
                    .foregroundStyle(DesignTokens.textSecondary)
            }
        }
        .font(DesignTokens.bodyFont)
        .lineLimit(1)
    }

    private func rowColor(isNewest: Bool, isProvisional: Bool) -> Color {
        if isProvisional { return DesignTokens.textTertiary(isAOD: context.isAOD) }
        return isNewest ? DesignTokens.textPrimary : DesignTokens.textSecondary
    }

    private var spokenRows: String {
        guard !rows.isEmpty else { return "No \(kind.displayName.lowercased()) recorded yet" }
        return rows.prefix(visibleRowCount).map { row -> String in
            let duration = MetricFormatting.formatDuration(row.duration)
            if let detail = row.detail {
                return "\(row.primaryLabel), \(duration), \(detail)"
            }
            return "\(row.primaryLabel), \(duration)"
        }.joined(separator: "; ")
    }
}
