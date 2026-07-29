import TrainCore

/// SF Symbol per `SegmentType`, shared by both the watch and phone UI.
/// DESIGN/03 §6 flags the icon set as an open item ("needs actual SF
/// Symbols selected... placeholder emoji used above for legibility... not a
/// design decision") — this is Lane 5's placeholder choice, swappable
/// without touching call sites once design picks final symbols.
public enum SegmentTypeIconography {
    public static func systemImageName(for type: SegmentType) -> String {
        switch type {
        case .treadmill: return "figure.run"
        case .rower: return "figure.rower"
        case .bike: return "bicycle"
        case .floor: return "figure.core.training"
        case .weights: return "dumbbell.fill"
        case .ski: return "figure.skiing.crosscountry"
        case .transition: return "arrow.triangle.2.circlepath"
        case .custom: return "star.fill"
        }
    }
}
