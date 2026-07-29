import SwiftUI
import TrainCore

/// Zones/FTP settings (T4.1) — automatic (derived from max HR) or manual
/// per-zone entry, plus cycling FTP for the `ftpZone` metric view.
struct HRZoneSettingsView: View {
    let hrZoneStore: HRZoneConfigStore

    @State private var source: HRZoneSource
    @State private var maxHRText: String
    @State private var ftpText: String
    @State private var manualZones: [HRZone]

    init(hrZoneStore: HRZoneConfigStore) {
        self.hrZoneStore = hrZoneStore
        let config = hrZoneStore.config
        _source = State(initialValue: config.source)
        _maxHRText = State(initialValue: config.maxHRBPM.map { String(Int($0)) } ?? "")
        _ftpText = State(initialValue: config.ftpWatts.map { String(Int($0)) } ?? "")
        _manualZones = State(initialValue: config.zones.isEmpty
            ? (1...5).map { HRZone(number: $0, lowerBoundBPM: 0, upperBoundBPM: 0) }
            : config.zones)
    }

    var body: some View {
        Form {
            Section("Zone Source") {
                Picker("Source", selection: $source) {
                    Text("Automatic (from Max HR)").tag(HRZoneSource.automatic)
                    Text("Manual").tag(HRZoneSource.manual)
                }
                .pickerStyle(.segmented)
            }

            if source == .automatic {
                Section("Max Heart Rate") {
                    TextField("Max HR (bpm)", text: $maxHRText)
                        .keyboardType(.numberPad)
                }
            } else {
                Section("Zones (bpm)") {
                    ForEach($manualZones, id: \.number) { $zone in
                        HStack {
                            Text("Zone \(zone.number)")
                            Spacer()
                            TextField("Low", value: $zone.lowerBoundBPM, format: .number)
                                .keyboardType(.numberPad)
                                .frame(width: 60)
                            Text("–")
                            TextField("High", value: $zone.upperBoundBPM, format: .number)
                                .keyboardType(.numberPad)
                                .frame(width: 60)
                        }
                    }
                }
            }

            Section("Cycling FTP") {
                TextField("FTP (watts)", text: $ftpText)
                    .keyboardType(.numberPad)
            }
        }
        .navigationTitle("Zones & FTP")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
            }
        }
    }

    private func save() {
        let maxHR = Double(maxHRText)
        let ftp = Double(ftpText)
        let zones = source == .automatic
            ? maxHR.map { HRZoneConfigStore.zones(fromMaxHR: $0) } ?? []
            : manualZones

        hrZoneStore.update(HRZoneConfig(source: source, maxHRBPM: maxHR, zones: zones, ftpWatts: ftp))
    }
}
