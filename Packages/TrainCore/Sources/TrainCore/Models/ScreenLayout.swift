import Foundation

/// A named set of metric pages a user can assign to one or more workout
/// types (see `LayoutAssignment`). Starter templates (Run/Lift/HIIT/Stacks)
/// are shipped as bundled JSON and loaded as `isStarterTemplate == true`.
public struct ScreenLayout: Codable, Identifiable, Hashable, Sendable {
    public var schemaVersion: Int
    public var id: UUID
    public var name: String
    public var pages: [MetricPage]
    public var isStarterTemplate: Bool

    public init(
        id: UUID = UUID(),
        name: String,
        pages: [MetricPage],
        isStarterTemplate: Bool = false,
        schemaVersion: Int = TrainCoreSchema.current
    ) {
        self.schemaVersion = schemaVersion
        self.id = id
        self.name = name
        self.pages = pages
        self.isStarterTemplate = isStarterTemplate
    }
}
