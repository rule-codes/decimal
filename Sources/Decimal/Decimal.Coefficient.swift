import Division
import Rounding

extension Decimal {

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

    static func increments(
        _ rounding: Rounding::Rounding,
        sign: FloatingPointSign,
        odd: Bool,
        fraction: Order.Comparison?
    ) -> Bool {
        do {
            return try rounding.increments(sign: sign == .minus ? .minus : .plus, parity: odd ? .odd : .even, fraction: fraction)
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

    static func overflowsToInfinity(sign: FloatingPointSign, rounding: Rounding::Rounding) -> Bool {
        do {
            return try rounding.increments(sign: sign == .minus ? .minus : .plus, parity: .odd, fraction: .greater)
        } catch {
            return true
        }
    }

    static func greatestCoefficient(precision: Decimal.Precision) -> UInt128 {
        var power: UInt128 = 1
        for _ in 0..<Int(precision) {
            power *= 10
        }
        return power - 1
    }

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
            roundUp = try context.rounding.increments(sign: sign == .minus ? .minus : .plus, parity: quotient.low & 1 == 1 ? .odd : .even, fraction: comparison)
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
