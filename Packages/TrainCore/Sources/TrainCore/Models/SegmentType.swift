import Foundation

/// A station type within a Stacks (circuit-class) template. `custom` covers
/// gym-specific stations (e.g. "Ski Erg", "Sled"). `transition` represents
/// the check-in/movement interval between stations as a first-class entry
/// in the same timeline (see `StackSessionState.segmentHistory`) — Barry's/
/// OTF transitions are real time with their own physiological signature,
/// not a pause, and PLAN §2 already treats them as first-class in
/// `TimingPriors`. `motionSignatureID` identifies the case for Phase 2
/// auto-detection training data — stable across app versions so collected
/// `SegmentCorrection`s stay valid.
///
/// Codable conformance is hand-written (rather than relying on Swift's
/// synthesized enum-with-associated-values format) so the wire shape —
/// `{"type": "treadmill"}` / `{"type": "custom", "name": "Sled"}` — is
/// stable, human-authorable in bundled preset JSON, and predictable across
/// Swift versions.
public enum SegmentType: Hashable, Sendable {
    case treadmill
    case rower
    case bike
    case floor
    case weights
    case ski
    case transition
    case custom(name: String)

    public var motionSignatureID: String {
        switch self {
        case .treadmill: return "treadmill"
        case .rower: return "rower"
        case .bike: return "bike"
        case .floor: return "floor"
        case .weights: return "weights"
        case .ski: return "ski"
        case .transition: return "transition"
        case .custom(let name): return "custom:\(name)"
        }
    }

    public var displayName: String {
        switch self {
        case .treadmill: return "Treadmill"
        case .rower: return "Rower"
        case .bike: return "Bike"
        case .floor: return "Floor"
        case .weights: return "Weights"
        case .ski: return "Ski Erg"
        case .transition: return "Transition"
        case .custom(let name): return name
        }
    }
}

extension SegmentType: Codable {
    private enum CodingKeys: String, CodingKey {
        case type
        case name
    }

    private enum TypeTag: String, Codable {
        case treadmill, rower, bike, floor, weights, ski, transition, custom
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(TypeTag.self, forKey: .type) {
        case .treadmill: self = .treadmill
        case .rower: self = .rower
        case .bike: self = .bike
        case .floor: self = .floor
        case .weights: self = .weights
        case .ski: self = .ski
        case .transition: self = .transition
        case .custom: self = .custom(name: try container.decode(String.self, forKey: .name))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .treadmill: try container.encode(TypeTag.treadmill, forKey: .type)
        case .rower: try container.encode(TypeTag.rower, forKey: .type)
        case .bike: try container.encode(TypeTag.bike, forKey: .type)
        case .floor: try container.encode(TypeTag.floor, forKey: .type)
        case .weights: try container.encode(TypeTag.weights, forKey: .type)
        case .ski: try container.encode(TypeTag.ski, forKey: .type)
        case .transition: try container.encode(TypeTag.transition, forKey: .type)
        case .custom(let name):
            try container.encode(TypeTag.custom, forKey: .type)
            try container.encode(name, forKey: .name)
        }
    }
}
