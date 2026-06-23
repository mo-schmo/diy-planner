import XCTest
@testable import DIYPlanner

/// Decoder smoke test for the bundled catalog. If anyone breaks the schema,
/// this test fails before runtime.
final class CatalogTests: XCTestCase {

    func testBundledCatalogDecodes() throws {
        let url = try XCTUnwrap(
            Bundle(for: type(of: self)).url(forResource: "catalog", withExtension: "json")
                ?? Bundle.main.url(forResource: "catalog", withExtension: "json")
        )
        let data = try Data(contentsOf: url)
        let file = try JSONDecoder().decode(CatalogFileForTest.self, from: data)
        XCTAssertGreaterThan(file.materials.count, 0)
        for m in file.materials {
            XCTAssertFalse(m.id.isEmpty)
            XCTAssertGreaterThan(m.coverage.perUnitMeters2, 0)
            XCTAssertGreaterThan(m.pricing.pricePerUnitUSD, 0)
        }
    }
}

private struct CatalogFileForTest: Codable {
    let version: Int
    let materials: [Material]
}
