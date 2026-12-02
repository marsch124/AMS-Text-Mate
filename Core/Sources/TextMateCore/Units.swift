import Foundation

public enum Units {
    public struct Result: Equatable {
        public let value: Double
        public let unit: String
        /// e.g. "26.5 lb": 1 decimal from 10 up, 2 below, no trailing zeros.
        public var text: String {
            let d = abs(value) >= 10 ? 1 : 2
            return NumberText.trimmed(value, decimals: d) + " " + unit
        }
    }

    private static let table: [String: (String, (Double) -> Double)] = {
        var t: [String: (String, (Double) -> Double)] = [:]
        func add(_ names: [String], _ out: String, _ f: @escaping (Double) -> Double) { for n in names { t[n] = (out, f) } }
        add(["kg", "kgs", "kilo", "kilos"], "lb") { $0 * 2.2046226218 }
        add(["lb", "lbs", "pound", "pounds"], "kg") { $0 / 2.2046226218 }
        add(["g"], "oz") { $0 / 28.349523125 }
        add(["oz"], "g") { $0 * 28.349523125 }
        add(["km"], "mi") { $0 / 1.609344 }
        add(["mi", "mile", "miles"], "km") { $0 * 1.609344 }
        add(["m"], "ft") { $0 / 0.3048 }
        add(["ft", "foot", "feet", "'"], "m") { $0 * 0.3048 }
        add(["cm"], "in") { $0 / 2.54 }
        add(["in", "inch", "inches", "\"", "”", "″"], "cm") { $0 * 2.54 }
        add(["c", "°c"], "°F") { $0 * 9 / 5 + 32 }
        add(["f", "°f"], "°C") { ($0 - 32) * 5 / 9 }
        add(["l", "liter", "litre", "liters", "litres"], "gal") { $0 / 3.785411784 }
        add(["gal", "gallon", "gallons"], "l") { $0 * 3.785411784 }
        add(["km/h", "kmh", "kph"], "mph") { $0 / 1.609344 }
        add(["mph"], "km/h") { $0 * 1.609344 }
        return t
    }()

    public static func convert(_ s: String) -> Result? {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "−", with: "-")
        guard let m = t.range(of: #"^-?\d+([.,]\d+)?"#, options: .regularExpression) else { return nil }
        let number = String(t[m]).replacingOccurrences(of: ",", with: ".")
        let unit = t[m.upperBound...].trimmingCharacters(in: .whitespaces).lowercased()
        guard let value = Double(number), let (out, f) = table[unit] else { return nil }
        return Result(value: f(value), unit: out)
    }
}
