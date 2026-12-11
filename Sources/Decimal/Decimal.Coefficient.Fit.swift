extension Decimal.Coefficient {

    enum Fit: Sendable, Hashable {

        case finite(coefficient: UInt128, exponent: Decimal.Exponent)

        case infinite
    }
}
