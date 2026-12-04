import Division
import Rounding

extension Decimal {

    /// Digit counting and rounding of decimal coefficients, shared by the three formats.
    enum Coefficient {}
}

extension Decimal.Coefficient {

    static func digitCount(_ coefficient: UInt64) -> Int {
        var digits = 0
        var temp = coefficient
        while temp > 0 {
            digits += 1
            temp /= 10
        }
        return digits
    }

    static func digitCount(_ coefficient: UInt128) -> Int {
        var digits = 0
        var temp = coefficient
        while temp > 0 {
            digits += 1
            temp /= 10
        }
        return digits
    }
}

extension Decimal.Coefficient {

    static func round(
        coefficient: UInt64,
        exponent: Decimal.Exponent,
        sign: FloatingPointSign,
        rounding: Rounding::Rounding,
        precision: Decimal.Precision,
        sticky: Bool = false
    ) -> (coefficient: UInt32, exponent: Decimal.Exponent, status: Decimal.Status) {
        let c = coefficient
        var e = exponent
        var status: Decimal.Status = .none

        var digits = 0
        var temp = c
        while temp > 0 {
            digits += 1
            temp /= 10
        }

        if digits <= Int(precision) {
            return (UInt32(truncatingIfNeeded: c), e, sticky ? .inexact : status)
        }

        let roundDigits = digits - Int(precision)

        var divisor: UInt64 = 1
        for _ in 0..<roundDigits {
            divisor *= 10
        }

        let quotient = c / divisor
        let remainder = c % divisor
        let halfDivisor = divisor / 2

        let remainderPositive = remainder > 0 || sticky
        let isAboveHalf = remainder > halfDivisor || (sticky && remainder == halfDivisor)
        let isExactHalf = remainder == halfDivisor && !sticky

        let comparison: Order.Comparison? =
            remainderPositive ? (isAboveHalf ? .greater : (isExactHalf ? .equal : .less)) : nil
        let roundUp = increments(
            rounding,
            sign: sign,
            odd: quotient % 2 != 0,
            fraction: comparison
        )

        var result = quotient
        if roundUp {
            result += 1
        }

        if remainderPositive {
            status = .inexact
        }

        e += Decimal.Exponent(rawValue: roundDigits)

        if result > UInt64(Decimal.Format32.coefficientMax()) {
            result /= 10

            e += 1
        }

        return (UInt32(truncatingIfNeeded: result), e, status)
    }

    static func round(
        coefficient: UInt128,
        exponent: Decimal.Exponent,
        sign: FloatingPointSign,
        rounding: Rounding::Rounding,
        precision: Decimal.Precision,
        sticky: Bool = false
    ) -> (coefficient: UInt64, exponent: Decimal.Exponent, status: Decimal.Status) {
        let c = coefficient
        var e = exponent
        var status: Decimal.Status = .none

        var digits = 0
        var temp = c
        while temp > 0 {
            digits += 1
            temp /= 10
        }

        if digits <= Int(precision) {
            return (UInt64(truncatingIfNeeded: c), e, sticky ? .inexact : status)
        }

        let roundDigits = digits - Int(precision)

        var divisor: UInt128 = 1
        for _ in 0..<roundDigits {
            divisor *= 10
        }

        let quotient = c / divisor
        let remainder = c % divisor
        let halfDivisor = divisor / 2

        let remainderPositive = remainder > 0 || sticky
        let isAboveHalf = remainder > halfDivisor || (sticky && remainder == halfDivisor)
        let isExactHalf = remainder == halfDivisor && !sticky

        let comparison: Order.Comparison? =
            remainderPositive ? (isAboveHalf ? .greater : (isExactHalf ? .equal : .less)) : nil
        let roundUp = increments(
            rounding,
            sign: sign,
            odd: quotient % 2 != 0,
            fraction: comparison
        )

        var result = quotient
        if roundUp {
            result += 1
        }

        if remainderPositive {
            status = .inexact
        }

        e += Decimal.Exponent(rawValue: roundDigits)

        if result > UInt128(Decimal.Format64.coefficientMax()) {
            result /= 10

            e += 1
        }

        return (UInt64(truncatingIfNeeded: result), e, status)
    }

    static func round128(
        coefficient: UInt128,
        exponent: Decimal.Exponent,
        sign: FloatingPointSign,
        rounding: Rounding::Rounding,
        precision: Decimal.Precision,
        sticky: Bool = false
    ) -> (coefficient: UInt128, exponent: Decimal.Exponent, status: Decimal.Status) {
        let c = coefficient
        var e = exponent
        var status: Decimal.Status = .none

        var digits = 0
        var temp = c
        while temp > 0 {
            digits += 1
            temp /= 10
        }

        if digits <= Int(precision) {
            return (c, e, sticky ? .inexact : status)
        }

        let roundDigits = digits - Int(precision)

        var divisor: UInt128 = 1
        for _ in 0..<roundDigits {
            divisor *= 10
        }

        let quotient = c / divisor
        let remainder = c % divisor
        let halfDivisor = divisor / 2

        let remainderPositive = remainder > 0 || sticky
        let isAboveHalf = remainder > halfDivisor || (sticky && remainder == halfDivisor)
        let isExactHalf = remainder == halfDivisor && !sticky

        let comparison: Order.Comparison? =
            remainderPositive ? (isAboveHalf ? .greater : (isExactHalf ? .equal : .less)) : nil
        let roundUp = increments(
            rounding,
            sign: sign,
            odd: quotient % 2 != 0,
            fraction: comparison
        )

        var result = quotient
        if roundUp {
            result += 1
        }

        if remainderPositive {
            status = .inexact
        }

        e += Decimal.Exponent(rawValue: roundDigits)

        if result > Decimal.Format128.coefficientMax() {
            result /= 10

            e += 1
        }

        return (result, e, status)
    }
}

extension Decimal.Coefficient {

    /// Whether `rounding` adds one to the magnitude of a quotient whose discarded fraction compares to one half
    /// as `fraction`; exact rounding of an inexact result keeps the quotient.
    static func increments(
        _ rounding: Rounding::Rounding,
        sign: FloatingPointSign,
        odd: Bool,
        fraction: Order.Comparison?
    ) -> Bool {
        do {
            return try rounding.incrementsMagnitude(
                isNegative: sign == .minus,
                integralPartIsOdd: odd,
                fractionComparedToHalf: fraction
            )
        } catch {
            return false
        }
    }
}

extension Decimal.Coefficient {

    static func dropping<Coefficient: FixedWidthInteger & UnsignedInteger>(
        _ digits: Int,
        from coefficient: Coefficient,
        sign: FloatingPointSign,
        rounding: Rounding::Rounding
    ) -> Coefficient {
        guard digits > 0 else {
            return coefficient
        }
        guard digits <= 37 else {
            let up = increments(rounding, sign: sign, odd: false, fraction: coefficient == 0 ? nil : .less)
            return up ? 1 : 0
        }
        var divisor: Int128 = 1
        for _ in 0..<digits {
            divisor *= 10
        }
        let dividend = sign == .minus ? -Int128(coefficient) : Int128(coefficient)
        let quotient: Int128
        do {
            quotient = try Division.rounded(dividend, by: divisor, rounding: rounding).quotient
        } catch {
            quotient = dividend / divisor
        }
        return Coefficient(quotient.magnitude)
    }
}

extension Decimal.Coefficient {

    /// Whether a result that overflows `context` becomes infinity rather than the greatest finite value.
    ///
    /// IEEE 754 §7.4: rounding to nearest and rounding away from zero overflow to infinity; rounding toward zero,
    /// or toward the infinity of the opposite sign, gives the greatest finite magnitude.
    static func overflowsToInfinity(sign: FloatingPointSign, rounding: Rounding::Rounding) -> Bool {
        do {
            return try rounding.incrementsMagnitude(
                isNegative: sign == .minus,
                integralPartIsOdd: true,
                fractionComparedToHalf: .greater
            )
        } catch {
            return true
        }
    }

    /// The greatest finite coefficient at `precision`, `10^precision - 1`.
    static func greatestCoefficient(precision: Decimal.Precision) -> UInt128 {
        var power: UInt128 = 1
        for _ in 0..<Int(precision) {
            power *= 10
        }
        return power - 1
    }

    /// Rounds the exact value `coefficient × 10^exponent` (plus a nonzero part below it when `sticky`) into
    /// `context`, with gradual underflow and IEEE 754 overflow.
    ///
    /// The coefficient is rounded to `context.precision` digits. An exponent that would fall below
    /// `context.exponent.min` rounds the coefficient further, to a subnormal or zero, instead of flushing it to
    /// zero. Underflow is raised when the exact result is tiny (detected before rounding, IEEE 754 §7.5) and
    /// inexact. An exponent above `context.exponent.max` overflows to infinity or to the greatest finite value,
    /// as `context.rounding` decides.
    static func fit(
        coefficient: Decimal.Coefficient.Wide,
        exponent: Decimal.Exponent,
        sign: FloatingPointSign,
        sticky: Bool = false,
        context: Decimal.Context
    ) -> (fit: Fit, status: Decimal.Status) {
        let precision = Int(context.precision)
        guard !coefficient.isZero || sticky else {
            let clamped = Swift.min(Swift.max(exponent, context.exponent.min), context.exponent.max)
            return (.finite(coefficient: 0, exponent: clamped), .none)
        }

        let digits = Swift.max(coefficient.digitCount, 1)
        let leastNormalAdjusted = Int(context.exponent.min) + precision - 1
        let tiny = Int(exponent) + digits - 1 < leastNormalAdjusted
        let drop = Swift.max(digits - precision, Int(context.exponent.min) - Int(exponent), 0)

        let (quotient, comparison) = coefficient.droppingDigits(drop, sticky: sticky)
        var result = quotient
        var resultExponent = exponent + Decimal.Exponent(rawValue: drop)
        let roundUp: Bool
        do {
            roundUp = try context.rounding.incrementsMagnitude(
                isNegative: sign == .minus,
                integralPartIsOdd: quotient.low & 1 == 1,
                fractionComparedToHalf: comparison
            )
        } catch {
            roundUp = false
        }
        if roundUp {
            result = result.adding(Decimal.Coefficient.Wide(1))
            if result > Decimal.Coefficient.Wide(greatestCoefficient(precision: context.precision)) {
                result = result.dividedBy10().quotient
                resultExponent += 1
            }
        }

        var status: Decimal.Status = comparison == nil ? .none : .inexact
        if resultExponent > context.exponent.max {
            status.formUnion([.overflow, .inexact])
            guard overflowsToInfinity(sign: sign, rounding: context.rounding) else {
                return (
                    .finite(
                        coefficient: greatestCoefficient(precision: context.precision),
                        exponent: context.exponent.max
                    ),
                    status
                )
            }
            return (.infinite, status)
        }
        if tiny, status.contains(.inexact) {
            status.formUnion(.underflow)
        }
        return (.finite(coefficient: result.low, exponent: resultExponent), status)
    }
}
