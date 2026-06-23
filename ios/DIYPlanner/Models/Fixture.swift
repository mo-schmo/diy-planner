import Foundation

/// A fixed object inside the room (toilet, sink, vanity, door, window).
/// Returned by RoomPlan with a metric bounding box.
public struct Fixture: Identifiable, Codable, Equatable, Hashable {
    public let id: UUID
    public var kind: FixtureKind
    public var sizeMeters: Point3   // (width, height, depth)
    public var centerMeters: Point3 // world-space center
    public var rotationYRadians: Double // around vertical axis

    public init(
        id: UUID = UUID(),
        kind: FixtureKind,
        sizeMeters: Point3,
        centerMeters: Point3,
        rotationYRadians: Double = 0
    ) {
        self.id = id
        self.kind = kind
        self.sizeMeters = sizeMeters
        self.centerMeters = centerMeters
        self.rotationYRadians = rotationYRadians
    }
}

public enum FixtureKind: String, Codable, CaseIterable, Sendable {
    case toilet
    case sink
    case bathtub
    case shower
    case vanity
    case storage
    case door
    case window
    case other
}
