import Foundation

/// Loads the bundled material catalog from `Resources/catalog.json` and
/// exposes typed lookups. v1.1 will add periodic CDN refresh.
public final class CatalogService {

    public private(set) var materials: [Material] = []
    public private(set) var byId: [String: Material] = [:]

    public init() {}

    public func loadBundled() throws {
        guard let url = Bundle.main.url(forResource: "catalog", withExtension: "json") else {
            throw CatalogError.missingBundleResource
        }
        let data = try Data(contentsOf: url)
        let decoded = try JSONDecoder().decode(CatalogFile.self, from: data)
        self.materials = decoded.materials
        self.byId = Dictionary(uniqueKeysWithValues: decoded.materials.map { ($0.id, $0) })
    }

    public func materials(of type: MaterialType) -> [Material] {
        materials.filter { $0.type == type }
    }

    public func material(id: String) -> Material? {
        byId[id]
    }
}

private struct CatalogFile: Codable {
    let version: Int
    let materials: [Material]
}

public enum CatalogError: Error {
    case missingBundleResource
}
