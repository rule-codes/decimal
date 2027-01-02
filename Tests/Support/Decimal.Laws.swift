public import Decimal

extension Decimal {
    public enum Laws {}
}

extension Decimal.Laws {
    public static func interchange<Format: Decimal.Layout>(_: Format.Type) -> Bool {
        let lowest = Int(Format.exponent.min.rawValue)
        let highest = Int(Format.exponent.max.rawValue)
        return lowest < highest
            && Format.bias == -lowest
            && lowest + highest == 3 - 2 * Format.precision.rawValue
    }

    public static func classification<Format: Decimal.Layout>(_ values: [Format]) -> Bool {
        values.allSatisfy { value in
            let number = value.classification != .quiet && value.classification != .signaling
            let copy = value
            return (value == copy) == number
        }
    }
}
