extension Decimal.Text where Value == Decimal.Format128 {

    public func render(
        appending buffer: inout [UInt8],
        notation: Decimal.Notation = .plain
    ) {
        render(coefficient: base.coefficient, exponent: base.quantum, notation: notation, appending: &buffer)
    }
}
