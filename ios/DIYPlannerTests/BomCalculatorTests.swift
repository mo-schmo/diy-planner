import XCTest
@testable import DIYPlanner

final class BomCalculatorTests: XCTestCase {

    // MARK: - Fixtures

    private let projectId = UUID()

    private var project: Project {
        Project(id: projectId, name: "Test", units: .imperial, wasteFactor: 0.10)
    }

    private func tile(
        id: String = "t1",
        widthMM: Double = 300,
        heightMM: Double = 300,
        coverageM2: Double = 1.0,
        piecesPerUnit: Int = 11,
        priceUSD: Double = 50,
        type: MaterialType = .floorTile
    ) -> Material {
        Material(
            id: id,
            displayName: "Tile \(id)",
            brand: nil,
            type: type,
            dimensionsMillimeters: Dimensions(width: widthMM, height: heightMM, thickness: 8),
            coverage: Coverage(perUnitMeters2: coverageM2, piecesPerUnit: piecesPerUnit, unitName: "box"),
            pricing: Pricing(pricePerUnitUSD: priceUSD)
        )
    }

    private func paint(
        id: String = "p1",
        coverageM2: Double = 30,
        priceUSD: Double = 40
    ) -> Material {
        Material(
            id: id,
            displayName: "Paint \(id)",
            brand: nil,
            type: .paint,
            dimensionsMillimeters: Dimensions(width: 0, height: 0),
            coverage: Coverage(perUnitMeters2: coverageM2, piecesPerUnit: nil, unitName: "gallon"),
            pricing: Pricing(pricePerUnitUSD: priceUSD)
        )
    }

    private func surface(_ kind: SurfaceKind, areaM2: Double) -> Surface {
        Surface(kind: kind, areaMeters2: areaM2)
    }

    private func room(with surfaces: [Surface]) -> Room {
        Room(
            projectId: projectId,
            widthMeters: 3,
            lengthMeters: 3,
            heightMeters: 2.4,
            surfaces: surfaces
        )
    }

    // MARK: - Tests

    func testEmptyAssignmentsProducesEmptyBoM() {
        let calc = BomCalculator()
        let result = calc.compute(project: project, room: room(with: []), assignments: [], catalog: [:])
        XCTAssertTrue(result.lines.isEmpty)
        XCTAssertEqual(result.totalUSD, 0, accuracy: 0.0001)
    }

    func testSingleFloorRoundsUpToWholeBoxesAndAppliesWaste() {
        // 5 m² floor with a tile that covers 1 m² per box, 10% waste => need 5.5,
        // round up to 6 boxes at $50 = $300.
        let calc = BomCalculator()
        let mat = tile(coverageM2: 1.0, priceUSD: 50)
        let s = surface(.floor, areaM2: 5.0)
        let r = room(with: [s])
        let assignments = [Assignment(surfaceId: s.id, materialId: mat.id, groutWidthMillimeters: 0)]

        let result = calc.compute(project: project, room: r, assignments: assignments, catalog: [mat.id: mat])

        XCTAssertEqual(result.lines.count, 1)
        let line = result.lines[0]
        XCTAssertEqual(line.quantity, 6)
        XCTAssertEqual(line.subtotalUSD, 300, accuracy: 0.0001)
        XCTAssertEqual(line.pieces, 11 * 6)
        XCTAssertEqual(line.waste.factor, 0.10, accuracy: 0.0001)
        XCTAssertEqual(line.waste.netMeters2, 5.0, accuracy: 0.0001)
    }

    func testGroutWideningIncreasesBoxCount() {
        // 10x10 cm tile with 10 mm grout adds significant area penalty.
        let calc = BomCalculator()
        let mat = tile(widthMM: 100, heightMM: 100, coverageM2: 1.0, priceUSD: 50)
        let s = surface(.floor, areaM2: 5.0)
        let r = room(with: [s])

        // Same floor area, two different grout widths
        let zeroGrout = [Assignment(surfaceId: s.id, materialId: mat.id, groutWidthMillimeters: 0)]
        let bigGrout = [Assignment(surfaceId: s.id, materialId: mat.id, groutWidthMillimeters: 10)]

        let zeroResult = calc.compute(project: project, room: r, assignments: zeroGrout, catalog: [mat.id: mat])
        let bigResult = calc.compute(project: project, room: r, assignments: bigGrout, catalog: [mat.id: mat])

        XCTAssertGreaterThan(bigResult.lines[0].quantity, zeroResult.lines[0].quantity,
                             "Wider grout joint should require more boxes for the same area")
    }

    func testTwoSurfacesSameMaterialCombineToOneLine() {
        // Two walls, same tile, should produce a single combined BoM line.
        let calc = BomCalculator()
        let mat = tile(coverageM2: 1.0, priceUSD: 50)
        let s1 = surface(.wall, areaM2: 3.0)
        let s2 = surface(.wall, areaM2: 4.0)
        let r = room(with: [s1, s2])
        let assignments = [
            Assignment(surfaceId: s1.id, materialId: mat.id, groutWidthMillimeters: 0),
            Assignment(surfaceId: s2.id, materialId: mat.id, groutWidthMillimeters: 0)
        ]

        let result = calc.compute(project: project, room: r, assignments: assignments, catalog: [mat.id: mat])

        XCTAssertEqual(result.lines.count, 1)
        XCTAssertEqual(result.lines[0].waste.netMeters2, 7.0, accuracy: 0.0001)
        // 7 m² * 1.10 = 7.7, ceil => 8 boxes.
        XCTAssertEqual(result.lines[0].quantity, 8)
    }

    func testPaintCoverageIgnoresGrout() {
        // Paint should never invoke grout math even if grout width is set.
        let calc = BomCalculator()
        let mat = paint(coverageM2: 30, priceUSD: 40)
        let s = surface(.wall, areaM2: 25.0)
        let r = room(with: [s])
        let assignments = [
            Assignment(surfaceId: s.id, materialId: mat.id, groutWidthMillimeters: 5)
        ]

        let result = calc.compute(project: project, room: r, assignments: assignments, catalog: [mat.id: mat])

        XCTAssertEqual(result.lines.count, 1)
        // 25 m² * 1.10 = 27.5, /30 = 0.916..., ceil => 1 gallon.
        XCTAssertEqual(result.lines[0].quantity, 1)
        XCTAssertEqual(result.lines[0].subtotalUSD, 40, accuracy: 0.0001)
        XCTAssertNil(result.lines[0].pieces)
    }

    func testMissingMaterialOrSurfaceIsIgnored() {
        let calc = BomCalculator()
        let mat = tile()
        let s = surface(.floor, areaM2: 5.0)
        let r = room(with: [s])
        let assignments = [
            Assignment(surfaceId: UUID(), materialId: mat.id),  // surface not in room
            Assignment(surfaceId: s.id, materialId: "missing")  // material not in catalog
        ]

        let result = calc.compute(project: project, room: r, assignments: assignments, catalog: [mat.id: mat])

        XCTAssertTrue(result.lines.isEmpty)
        XCTAssertEqual(result.totalUSD, 0, accuracy: 0.0001)
    }

    func testLinesAreOrderedByCostDescending() {
        let calc = BomCalculator()
        let cheap = tile(id: "cheap", coverageM2: 1.0, priceUSD: 10)
        let expensive = tile(id: "expensive", coverageM2: 1.0, priceUSD: 200)
        let s1 = surface(.floor, areaM2: 2.0)
        let s2 = surface(.wall, areaM2: 2.0)
        let r = room(with: [s1, s2])
        let assignments = [
            Assignment(surfaceId: s1.id, materialId: cheap.id, groutWidthMillimeters: 0),
            Assignment(surfaceId: s2.id, materialId: expensive.id, groutWidthMillimeters: 0)
        ]

        let result = calc.compute(
            project: project,
            room: r,
            assignments: assignments,
            catalog: [cheap.id: cheap, expensive.id: expensive]
        )

        XCTAssertEqual(result.lines.first?.materialId, "expensive")
        XCTAssertEqual(result.lines.last?.materialId, "cheap")
    }
}
