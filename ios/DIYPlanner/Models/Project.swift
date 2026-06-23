import Foundation

/// A user's design project, containing a single scanned room and a set of
/// material assignments applied to its surfaces.
public struct Project: Identifiable, Codable, Equatable, Hashable {
    public let id: UUID
    public var name: String
    public var createdAt: Date
    public var updatedAt: Date
    public var units: Units
    /// Extra material to order to account for cuts, breakage, and pattern matching.
    /// Stored as a fraction (0.10 == 10 %).
    public var wasteFactor: Double

    public init(
        id: UUID = UUID(),
        name: String,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        units: Units = .imperial,
        wasteFactor: Double = 0.10
    ) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.units = units
        self.wasteFactor = wasteFactor
    }
}

public enum Units: String, Codable, CaseIterable, Sendable {
    case metric
    case imperial
}
