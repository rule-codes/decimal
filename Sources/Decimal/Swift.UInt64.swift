extension Swift::UInt64: Decimal.Coefficient.Magnitude {

    var tenth: (quotient: Self, remainder: Self) {
        quotientAndRemainder(dividingBy: 10)
    }
}

extension Swift::UInt64 {

    public init?(exactly value: Decimal.Format64) {
        guard value.test.finite, let integer: Self = Decimal.Coefficient.integer(value.test.zero ? 0 : value.coefficient, exponent: value.quantum, sign: value.sign) else {
            return nil
        }
        self = integer
    }
}

extension Swift::UInt64 {

    public init?(exactly value: Decimal.Format128) {
        guard value.test.finite, let integer: Self = Decimal.Coefficient.integer(value.test.zero ? 0 : value.coefficient, exponent: value.quantum, sign: value.sign) else {
            return nil
        }
        self = integer
    }
}
