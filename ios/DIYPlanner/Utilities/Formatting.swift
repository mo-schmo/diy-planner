import Foundation

/// User-facing formatters that respect the project's `Units` setting.
public enum Format {
    public static func length(_ meters: Double, units: Units) -> String {
        switch units {
        case .metric:
            return String(format: "%.2f m", meters)
        case .imperial:
            let totalInches = UnitConversion.inches(fromMeters: meters)
            let feet = Int(totalInches / 12.0)
            let inches = totalInches.truncatingRemainder(dividingBy: 12.0)
            return String(format: "%d' %.1f\"", feet, inches)
        }
    }

    public static func area(_ meters2: Double, units: Units) -> String {
        switch units {
        case .metric:
            return String(format: "%.2f m\u{00B2}", meters2)
        case .imperial:
            return String(format: "%.1f ft\u{00B2}", UnitConversion.feet2(fromMeters2: meters2))
        }
    }

    public static func currency(_ usd: Double) -> String {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = "USD"
        return f.string(from: NSNumber(value: usd)) ?? "$\(usd)"
    }
}
