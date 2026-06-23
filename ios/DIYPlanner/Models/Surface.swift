import Foundation

/// A planar tileable surface inside a room (a wall, the floor, the ceiling, etc).
/// Areas are in square meters.
public struct Surface: Identifiable, Codable, Equatable, Hashable {
    public let id: UUID
    public var kind: SurfaceKind
    public var areaMeters2: Double
    /// World-space outline of the surface as 3D points.
    /// Used for rendering and for accurate UV calculation.
    public var polygon: [Point3]
    /// Outward-facing normal, used for orienting tile patterns.
    public var normal: Point3
    /// Total length in meters of edges where this surface meets another surface
    /// (e.g., wall-to-floor, wall-to-wall). Useful for trim / bullnose tile counts.
    public var perimeterMeters: Double

    public init(
        id: UUID = UUID(),
        kind: SurfaceKind,
        areaMeters2: Double,
        polygon: [Point3] = [],
        normal: Point3 = Point3(0, 1, 0),
        perimeterMeters: Double = 0
    ) {
        self.id = id
        self.kind = kind
        self.areaMeters2 = areaMeters2
        self.polygon = polygon
        self.normal = normal
        self.perimeterMeters = perimeterMeters
    }
}

public enum SurfaceKind: String, Codable, CaseIterable, Sendable {
    case floor
    case wall
    case ceiling
    case countertop
}

public struct Point3: Codable, Equatable, Hashable, Sendable {
    public var x: Double
    public var y: Double
    public var z: Double

    public init(_ x: Double, _ y: Double, _ z: Double) {
        self.x = x
        self.y = y
        self.z = z
    }
}
