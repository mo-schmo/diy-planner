import Foundation

/// Pure-Swift BoM math. Stateless. Easily unit-tested.
///
/// The math:
///   1. Each surface's net area is its `areaMeters2`.
///   2. Multiply by `(1 + wasteFactor)` to account for cuts and breakage.
///   3. Tile coverage shrinks slightly with grout joints; we adjust effective
///      coverage downward by `(tileWidth + grout) * (tileHeight + grout) /
///      (tileWidth * tileHeight)`. (More grout -> more boxes to cover same area.)
///   4. Divide by the material's per-unit coverage and round UP to the nearest
///      whole purchase unit.
///   5. Multiply by `pricePerUnitUSD`.
///
/// Surfaces sharing the same material+pattern combine into a single line so
/// the user buys one inventory of tile rather than per-wall.
public struct BomCalculator {

    public init() {}

    public func compute(
        project: Project,
        room: Room,
        assignments: [Assignment],
        catalog: [String: Material]
    ) -> BillOfMaterials {

        // group surfaces by material id so a single tile choice across
        // multiple walls becomes one purchase line.
        var areaByMaterial: [String: (net: Double, grout: Double)] = [:]

        for assignment in assignments {
            guard let material = catalog[assignment.materialId] else { continue }
            guard let surface = room.surfaces.first(where: { $0.id == assignment.surfaceId }) else { continue }

            let net = surface.areaMeters2
            let groutAdjustment = groutAreaPenalty(
                material: material,
                groutWidthMillimeters: assignment.groutWidthMillimeters
            )

            let existing = areaByMaterial[material.id] ?? (net: 0, grout: 0)
            areaByMaterial[material.id] = (
                net: existing.net + net,
                grout: existing.grout + (net * groutAdjustment)
            )
        }

        var lines: [BomLine] = []
        var total: Double = 0

        for (materialId, areas) in areaByMaterial {
            guard let material = catalog[materialId] else { continue }

            let netWithWaste = (areas.net + areas.grout) * (1.0 + project.wasteFactor)
            let unitsNeeded = Int(ceil(netWithWaste / material.coverage.perUnitMeters2))
            let purchasedArea = Double(unitsNeeded) * material.coverage.perUnitMeters2
            let pieces = material.coverage.piecesPerUnit.map { $0 * unitsNeeded }
            let subtotal = Double(unitsNeeded) * material.pricing.pricePerUnitUSD

            let line = BomLine(
                materialId: materialId,
                materialDisplayName: material.displayName,
                quantity: unitsNeeded,
                unitName: material.coverage.unitName,
                coveredAreaMeters2: purchasedArea,
                pieces: pieces,
                subtotalUSD: subtotal,
                waste: WasteBreakdown(
                    netMeters2: areas.net,
                    factor: project.wasteFactor,
                    withWasteMeters2: netWithWaste,
                    purchasedMeters2: purchasedArea
                )
            )
            lines.append(line)
            total += subtotal
        }

        // Stable order: highest cost first, then alpha for ties.
        lines.sort { lhs, rhs in
            if lhs.subtotalUSD == rhs.subtotalUSD {
                return lhs.materialDisplayName < rhs.materialDisplayName
            }
            return lhs.subtotalUSD > rhs.subtotalUSD
        }

        return BillOfMaterials(projectId: project.id, lines: lines, totalUSD: total)
    }

    /// Returns the *fractional* extra coverage required for a given grout joint
    /// (e.g., 0.04 means 4% more material to fill the same area), based on the
    /// real tile dimensions.
    ///
    /// Formula: ((w + g) * (h + g) - w*h) / (w*h)  with all values in mm.
    /// Returns 0 for non-tile materials (paint, etc.).
    private func groutAreaPenalty(material: Material, groutWidthMillimeters: Double) -> Double {
        guard isTileLike(material.type) else { return 0 }
        let w = material.dimensionsMillimeters.width
        let h = material.dimensionsMillimeters.height
        guard w > 0, h > 0 else { return 0 }
        let g = groutWidthMillimeters
        let withGrout = (w + g) * (h + g)
        let bare = w * h
        return (withGrout - bare) / bare
    }

    private func isTileLike(_ type: MaterialType) -> Bool {
        switch type {
        case .floorTile, .wallTile, .lvt, .naturalStone:
            return true
        case .paint, .grout:
            return false
        }
    }
}
