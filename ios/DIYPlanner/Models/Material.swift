import Foundation

/// A buyable material from the catalog. The dimensions and packaging info are
/// the part the BoM calculator depends on; the PBR textures are how we render it.
public struct Material: Identifiable, Codable, Equatable, Hashable {
    public let id: String
    public var displayName: String
    public var brand: String?
    public var type: MaterialType
    public var dimensionsMillimeters: Dimensions
    public var coverage: Coverage
    public var pricing: Pricing
    public var pbr: PBRTextures?
    public var defaultPattern: TilePattern?
    public var defaultGroutWidthMillimeters: Double?

    public init(
        id: String,
        displayName: String,
        brand: String? = nil,
        type: MaterialType,
        dimensionsMillimeters: Dimensions,
        coverage: Coverage,
        pricing: Pricing,
        pbr: PBRTextures? = nil,
        defaultPattern: TilePattern? = nil,
        defaultGroutWidthMillimeters: Double? = nil
    ) {
        self.id = id
        self.displayName = displayName
        self.brand = brand
        self.type = type
        self.dimensionsMillimeters = dimensionsMillimeters
        self.coverage = coverage
        self.pricing = pricing
        self.pbr = pbr
        self.defaultPattern = defaultPattern
        self.defaultGroutWidthMillimeters = defaultGroutWidthMillimeters
    }
}

public enum MaterialType: String, Codable, CaseIterable, Sendable {
    case floorTile
    case wallTile
    case paint
    case grout
    case lvt          // luxury vinyl tile / wood-look planks
    case naturalStone
}

public struct Dimensions: Codable, Equatable, Hashable, Sendable {
    public var width: Double
    public var height: Double
    public var thickness: Double?

    public init(width: Double, height: Double, thickness: Double? = nil) {
        self.width = width
        self.height = height
        self.thickness = thickness
    }
}

/// Describes how the material is sold and how much of it covers a unit area.
public struct Coverage: Codable, Equatable, Hashable, Sendable {
    /// Area covered by one purchase unit (one box of tile, one gallon of paint, etc.) in square meters.
    public var perUnitMeters2: Double
    /// For tile: pieces per box. For paint: nil. Used to give nicer summaries ("47 tiles").
    public var piecesPerUnit: Int?
    /// Display name of the unit shown to the user ("box", "gallon", "case").
    public var unitName: String

    public init(perUnitMeters2: Double, piecesPerUnit: Int? = nil, unitName: String) {
        self.perUnitMeters2 = perUnitMeters2
        self.piecesPerUnit = piecesPerUnit
        self.unitName = unitName
    }
}

public struct Pricing: Codable, Equatable, Hashable, Sendable {
    public var pricePerUnitUSD: Double
    public var currency: String

    public init(pricePerUnitUSD: Double, currency: String = "USD") {
        self.pricePerUnitUSD = pricePerUnitUSD
        self.currency = currency
    }
}

public struct PBRTextures: Codable, Equatable, Hashable, Sendable {
    public var baseColorAsset: String
    public var normalAsset: String?
    public var roughnessAsset: String?
    public var metallicAsset: String?
    public var aoAsset: String?

    public init(
        baseColorAsset: String,
        normalAsset: String? = nil,
        roughnessAsset: String? = nil,
        metallicAsset: String? = nil,
        aoAsset: String? = nil
    ) {
        self.baseColorAsset = baseColorAsset
        self.normalAsset = normalAsset
        self.roughnessAsset = roughnessAsset
        self.metallicAsset = metallicAsset
        self.aoAsset = aoAsset
    }
}

public enum TilePattern: String, Codable, CaseIterable, Sendable {
    case grid
    case offsetHalf       // running-bond, 50% offset (most common subway)
    case offsetThird      // running-bond, 33% offset
    case herringbone
    case stack
}
