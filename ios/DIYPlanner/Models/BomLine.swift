import Foundation

/// One line in a Bill of Materials. Produced by `BomCalculator` and rendered
/// in the BoM view + PDF export.
public struct BomLine: Identifiable, Codable, Equatable, Hashable {
    public let id: UUID
    public let materialId: String
    public let materialDisplayName: String
    /// Whole units to purchase, after rounding up. Always >= 1.
    public let quantity: Int
    public let unitName: String
    /// Total area covered by this line, in square meters (for display).
    public let coveredAreaMeters2: Double
    public let pieces: Int?
    public let subtotalUSD: Double
    public let waste: WasteBreakdown

    public init(
        id: UUID = UUID(),
        materialId: String,
        materialDisplayName: String,
        quantity: Int,
        unitName: String,
        coveredAreaMeters2: Double,
        pieces: Int?,
        subtotalUSD: Double,
        waste: WasteBreakdown
    ) {
        self.id = id
        self.materialId = materialId
        self.materialDisplayName = materialDisplayName
        self.quantity = quantity
        self.unitName = unitName
        self.coveredAreaMeters2 = coveredAreaMeters2
        self.pieces = pieces
        self.subtotalUSD = subtotalUSD
        self.waste = waste
    }
}

public struct WasteBreakdown: Codable, Equatable, Hashable, Sendable {
    /// Net surface area requiring coverage, in square meters.
    public let netMeters2: Double
    /// Waste factor applied (e.g., 0.10).
    public let factor: Double
    /// Net + waste, before rounding up to whole boxes.
    public let withWasteMeters2: Double
    /// Final purchased coverage (rounded up to whole boxes).
    public let purchasedMeters2: Double

    public init(
        netMeters2: Double,
        factor: Double,
        withWasteMeters2: Double,
        purchasedMeters2: Double
    ) {
        self.netMeters2 = netMeters2
        self.factor = factor
        self.withWasteMeters2 = withWasteMeters2
        self.purchasedMeters2 = purchasedMeters2
    }
}

/// The full BoM for a project, plus its grand total.
public struct BillOfMaterials: Codable, Equatable, Hashable {
    public let projectId: UUID
    public let lines: [BomLine]
    public let totalUSD: Double
    public let generatedAt: Date

    public init(projectId: UUID, lines: [BomLine], totalUSD: Double, generatedAt: Date = Date()) {
        self.projectId = projectId
        self.lines = lines
        self.totalUSD = totalUSD
        self.generatedAt = generatedAt
    }
}
