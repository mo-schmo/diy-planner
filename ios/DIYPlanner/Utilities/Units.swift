import Foundation

/// Tiny conversion helpers. The app stores everything in SI units (meters,
/// millimeters, kilograms, USD) and converts only at the UI edge.
public enum UnitConversion {
    public static let metersPerInch = 0.0254
    public static let metersPerFoot = 0.3048
    public static let inchesPerMeter = 1.0 / metersPerInch
    public static let feetPerMeter = 1.0 / metersPerFoot

    public static func meters(fromInches inches: Double) -> Double {
        inches * metersPerInch
    }

    public static func inches(fromMeters meters: Double) -> Double {
        meters * inchesPerMeter
    }

    public static func meters2(fromFeet2 ft2: Double) -> Double {
        ft2 * metersPerFoot * metersPerFoot
    }

    public static func feet2(fromMeters2 m2: Double) -> Double {
        m2 * feetPerMeter * feetPerMeter
    }
}
