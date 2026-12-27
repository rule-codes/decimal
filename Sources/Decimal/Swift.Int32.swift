extension Swift::Int32 {

    public init?(exactly value: Decimal.Format32) {
        guard value.test.finite, let integer: Self = Decimal.Coefficient.integer(value.test.zero ? 0 : value.coefficient, exponent: value.quantum, sign: value.sign) else {
            return nil
        }
        self = integer
    }
}
