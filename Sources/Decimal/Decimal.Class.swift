extension Decimal {

    public enum Class: Sendable, Hashable, CaseIterable {

        case quiet

        case signaling

        case infinite

        case zero

        case subnormal

        case normal
    }
}

extension Decimal.Class {

    /// The class of the finite value `coefficient × 10^exponent`: zero, or subnormal when its exponent in
    /// scientific notation falls below `minimum`, else normal.
    @inlinable
    public init<Coefficient: BinaryInteger>(
        coefficient: Coefficient,
        exponent: Decimal.Exponent,
        minimum: Decimal.Exponent
    ) {
        guard coefficient != 0 else {
            self = .zero
            return
        }

        var digits = 1
        var remaining = coefficient
        while remaining >= 10 {
            remaining /= 10
            digits += 1
        }

        let adjustedExponent = Int(exponent) + digits - 1
        self = adjustedExponent < Int(minimum) ? .subnormal : .normal
    }
}
