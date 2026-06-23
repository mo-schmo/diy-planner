import Foundation

/// Links a `Surface` to a chosen `Material` with installation parameters.
/// The full set of assignments for a project is what gets serialized to
/// `assignments.json` next to the room USDZ.
public struct Assignment: Identifiable, Codable, Equatable, Hashable {
    public let id: UUID
    public let surfaceId: UUID
    public var materialId: String
    public var groutWidthMillimeters: Double
    public var pattern: TilePattern
    public var rotationDegrees: Double
    public var offsetMillimeters: Point2

    public init(
        id: UUID = UUID(),
        surfaceId: UUID,
        materialId: String,
        groutWidthMillimeters: Double = 2,
        pattern: TilePattern = .grid,
        rotationDegrees: Double = 0,
        offsetMillimeters: Point2 = Point2(0, 0)
    ) {
        self.id = id
        self.surfaceId = surfaceId
        self.materialId = materialId
        self.groutWidthMillimeters = groutWidthMillimeters
        self.pattern = pattern
        self.rotationDegrees = rotationDegrees
        self.offsetMillimeters = offsetMillimeters
    }
}

public struct Point2: Codable, Equatable, Hashable, Sendable {
    public var x: Double
    public var y: Double

    public init(_ x: Double, _ y: Double) {
        self.x = x
        self.y = y
    }
}
