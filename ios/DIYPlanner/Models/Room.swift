import Foundation

/// The scanned room. Bounding dimensions are derived from RoomPlan's
/// `CapturedRoom` and stored in meters (the SI unit RoomPlan uses).
public struct Room: Codable, Equatable, Hashable {
    public let id: UUID
    public let projectId: UUID
    public var widthMeters: Double
    public var lengthMeters: Double
    public var heightMeters: Double
    public var surfaces: [Surface]
    public var fixtures: [Fixture]
    /// Path (relative to the project folder) to the USDZ mesh produced by RoomPlan.
    public var usdzRelativePath: String

    public init(
        id: UUID = UUID(),
        projectId: UUID,
        widthMeters: Double,
        lengthMeters: Double,
        heightMeters: Double,
        surfaces: [Surface] = [],
        fixtures: [Fixture] = [],
        usdzRelativePath: String = "room.usdz"
    ) {
        self.id = id
        self.projectId = projectId
        self.widthMeters = widthMeters
        self.lengthMeters = lengthMeters
        self.heightMeters = heightMeters
        self.surfaces = surfaces
        self.fixtures = fixtures
        self.usdzRelativePath = usdzRelativePath
    }

    public var floorAreaMeters2: Double { widthMeters * lengthMeters }
}
