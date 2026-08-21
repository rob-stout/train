import SwiftUI
import TrainCore
import TrainMetricViews

/// T4.4 stub: renders `RecoveryScore`/`StrainScore` from `ScoreProviding`
/// fixture data. Lane 3 swaps in the real pipeline later by supplying a
/// conforming provider — this view's body doesn't change.
struct DashboardView: View {
    let scoreProvider: any ScoreProviding

    @State private var recovery: RecoveryScore?
    @State private var strain: StrainScore?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    recoveryCard
                    strainCard
                }
                .padding()
            }
            .navigationTitle("Dashboard")
            .task { await load() }
        }
    }

    private var recoveryCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("RECOVERY").font(.caption.bold()).foregroundStyle(.secondary)
            if let recovery {
                HStack(alignment: .firstTextBaseline) {
                    Text("\(Int(recovery.percent))%").font(.system(size: 40, weight: .bold, design: .rounded))
                    Circle().fill(color(for: recovery.band)).frame(width: 12, height: 12)
                }
            }
            // Band copy has one home (DesignTokens.RecoveryBand), which maps the
            // no-score case to `.noData` — so the cold-start string isn't a
            // second, drift-prone literal here.
            Text(DesignTokens.RecoveryBand(recovery?.band).guidance)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(RoundedRectangle(cornerRadius: 16).fill(.thinMaterial))
    }

    private var strainCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("STRAIN TODAY").font(.caption.bold()).foregroundStyle(.secondary)
            if let strain {
                Text(String(format: "%.1f", strain.dayStrain))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
            } else {
                Text("No workouts yet today.").foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(RoundedRectangle(cornerRadius: 16).fill(.thinMaterial))
    }

    private func load() async {
        recovery = await scoreProvider.latestRecoveryScore()
        strain = await scoreProvider.latestStrainScore()
    }

    private func color(for band: RecoveryBand) -> Color {
        switch band {
        case .green: return .green
        case .yellow: return .yellow
        case .red: return .red
        }
    }
}
