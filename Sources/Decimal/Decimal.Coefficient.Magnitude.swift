extension Decimal.Coefficient {

    protocol Magnitude: FixedWidthInteger, UnsignedInteger {

        var tenth: (quotient: Self, remainder: Self) { get }
    }
}
