import SwiftUI
import MapKit
import CoreLocation
import TrainCore

struct WorkoutHistoryDetailView: View {
    let entry: WorkoutHistoryEntry

    @State private var cameraPosition: MapCameraPosition = .automatic

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let route = entry.route, route.count > 1 {
                    Map(position: $cameraPosition) {
                        MapPolyline(coordinates: route)
                            .stroke(.blue, lineWidth: 3)
                    }
                    .frame(height: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .onAppear {
                        if let region = regionFitting(route) {
                            cameraPosition = .region(region)
                        }
                    }
                }

                summaryGrid

                if !entry.splits.isEmpty {
                    splitsSection
                }

                if let stackSession = entry.stackSession {
                    stackSegmentsSection(stackSession)
                }
            }
            .padding()
        }
        .navigationTitle(entry.displayName)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var summaryGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            statTile("Duration", value: durationLabel)
            if let distance = entry.totalDistanceMeters {
                statTile("Distance", value: String(format: "%.2f mi", distance / 1609.34))
            }
            if let calories = entry.totalEnergyBurnedKcal {
                statTile("Calories", value: "\(Int(calories))")
            }
            if let avgHR = entry.averageHeartRateBPM {
                statTile("Avg HR", value: "\(Int(avgHR)) bpm")
            }
        }
    }

    private func statTile(_ label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label.uppercased()).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title3.bold())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(RoundedRectangle(cornerRadius: 12).fill(.thinMaterial))
    }

    private var splitsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("SPLITS").font(.caption.bold()).foregroundStyle(.secondary)
            ForEach(entry.splits) { split in
                HStack {
                    Text(split.distanceLabel)
                    Spacer()
                    Text(formattedDuration(split.duration))
                    if let hr = split.averageHeartRateBPM {
                        Text("\(Int(hr)) bpm").foregroundStyle(.secondary)
                    }
                }
                .font(.subheadline)
            }
        }
    }

    /// Per-segment Stacks stats read from the persisted `StackSessionState`
    /// (T4.6).
    private func stackSegmentsSection(_ session: StackSessionState) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("SEGMENTS").font(.caption.bold()).foregroundStyle(.secondary)
            ForEach(Array(session.segmentHistory.enumerated()), id: \.offset) { _, segment in
                HStack {
                    Text(segment.type.displayName)
                    Spacer()
                    Text(formattedDuration(segment.end.timeIntervalSince(segment.start)))
                    if let hr = segment.avgHR {
                        Text("\(Int(hr)) bpm").foregroundStyle(.secondary)
                    }
                }
                .font(.subheadline)
            }
        }
    }

    private var durationLabel: String {
        formattedDuration(entry.end.timeIntervalSince(entry.start))
    }

    private func formattedDuration(_ interval: TimeInterval) -> String {
        let formatter = DateComponentsFormatter()
        formatter.unitsStyle = .positional
        formatter.allowedUnits = interval >= 3600 ? [.hour, .minute, .second] : [.minute, .second]
        formatter.zeroFormattingBehavior = .pad
        return formatter.string(from: interval) ?? ""
    }

    private func regionFitting(_ coordinates: [CLLocationCoordinate2D]) -> MKCoordinateRegion? {
        guard !coordinates.isEmpty else { return nil }
        let lats = coordinates.map(\.latitude)
        let lons = coordinates.map(\.longitude)
        guard let minLat = lats.min(), let maxLat = lats.max(),
              let minLon = lons.min(), let maxLon = lons.max() else { return nil }
        let center = CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2, longitude: (minLon + maxLon) / 2)
        let span = MKCoordinateSpan(
            latitudeDelta: max(0.005, (maxLat - minLat) * 1.4),
            longitudeDelta: max(0.005, (maxLon - minLon) * 1.4)
        )
        return MKCoordinateRegion(center: center, span: span)
    }
}
