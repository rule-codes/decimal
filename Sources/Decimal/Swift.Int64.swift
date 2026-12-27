extension Swift::Int64 {

    public init?(exactly value: Decimal.Format64) {
        guard value.test.finite, let integer: Self = Decimal.Coefficient.integer(value.test.zero ? 0 : value.coefficient, exponent: value.quantum, sign: value.sign) else {
            return nil
        }
        self = integer
    }
}

extension Swift::Int64 {

    public init?(exactly value: Decimal.Format128) {
        guard value.test.finite, let integer: Self = Decimal.Coefficient.integer(value.test.zero ? 0 : value.coefficient, exponent: value.quantum, sign: value.sign) else {
            return nil
        }
        self = integer
    }
}
