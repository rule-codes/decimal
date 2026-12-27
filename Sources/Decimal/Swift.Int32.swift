extension Swift::Int32 {

    public init?(exactly value: Decimal.Format32) {
        guard value.test.finite, let integer: Self = Decimal.Coefficient.integer(value.canonicalCoefficient, exponent: value.quantum, sign: value.sign) else {
            return nil
        }
        self = integer
    }
}
