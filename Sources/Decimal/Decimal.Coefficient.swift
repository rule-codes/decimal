import Rounding

extension Decimal {

    enum Coefficient {}
}

extension Decimal.Coefficient {

    static func digitCount<Coefficient: Magnitude>(_ coefficient: Coefficient) -> Int {
        var digits = 0
        var rest = coefficient
        while rest > 0 {
            digits += 1
            rest = rest.tenth.quotient
        }
        return digits
    }

    static func digitCount(_ coefficient: UInt128) -> Int {
        var digits = 0
        var rest = coefficient
        while rest > UInt128(UInt64.max) {
            digits += 1
            rest /= 10
        }
        return digits + digitCount(UInt64(truncatingIfNeeded: rest))
    }
}

extension Decimal.Coefficient {

    static func multiplied<Coefficient: Magnitude>(_ coefficient: Coefficient, byPowerOf10 count: Int) -> Coefficient {
        var result = coefficient
        var left = count
        while left > 0 {
            result = result &* 10
            left -= 1
        }
        return result
    }

    static func multiplied<Coefficient: Magnitude>(exactly coefficient: Coefficient, byPowerOf10 count: Int) -> Coefficient? {
        var result = coefficient
        var left = count
        while left > 0 {
            let (product, overflow) = result.multipliedReportingOverflow(by: 10)
            guard !overflow else {
                return nil
            }
            result = product
            left -= 1
        }
        return result
    }

    static func padded<Coefficient: Magnitude>(
        _ coefficient: Coefficient,
        byPowerOf10 count: Int,
        precision: Decimal.Precision
    ) -> Coefficient? {
        guard
            coefficient != 0,
            let padded = multiplied(exactly: coefficient, byPowerOf10: count),
            UInt128(truncatingIfNeeded: padded) <= greatestCoefficient(precision: precision)
        else {
            return nil
        }
        return padded
    }

    static func narrowed<Source: BinaryInteger, Coefficient: Magnitude>(
        _ magnitude: Source,
        to _: Coefficient.Type
    ) -> (coefficient: Coefficient, exponent: Int, sticky: Bool) {
        var value = magnitude
        var exponent = 0
        var sticky = false
        if let limit = Source(exactly: Coefficient.max) {
            while value > limit {
                let (quotient, remainder) = value.quotientAndRemainder(dividingBy: 10)
                if remainder != 0 { sticky = true }
                value = quotient
                exponent += 1
            }
        }
        return (Coefficient(truncatingIfNeeded: value), exponent, sticky)
    }

    static func exact<Coefficient: Magnitude>(
        _ magnitude: some BinaryInteger,
        to _: Coefficient.Type,
        precision: Decimal.Precision,
        greatest: Decimal.Exponent
    ) -> (coefficient: Coefficient, exponent: Decimal.Exponent)? {
        let narrow = narrowed(magnitude, to: Coefficient.self)
        let rounded = round(
            coefficient: narrow.coefficient,
            exponent: Decimal.Exponent(clamping: narrow.exponent),
            sign: .plus,
            rounding: .even,
            precision: precision,
            sticky: narrow.sticky
        )
        guard rounded.status == .none, rounded.exponent <= greatest else {
            return nil
        }
        return (rounded.coefficient, rounded.exponent)
    }
}

extension Decimal.Coefficient {

    static func fraction(leading: some BinaryInteger, rest: Bool) -> Order.Comparison? {
        if leading > 5 || (leading == 5 && rest) {
            .greater
        } else if leading == 5 {
            .equal
        } else if leading != 0 || rest {
            .less
        } else {
            nil
        }
    }

    static func dropping<Coefficient: Magnitude>(
        _ count: Int,
        from coefficient: Coefficient,
        sticky: Bool
    ) -> (quotient: Coefficient, fraction: Order.Comparison?) {
        guard count > 0 else {
            return (coefficient, sticky ? .less : nil)
        }
        var value = coefficient
        var leading: Coefficient = 0
        var rest = sticky
        for _ in 0..<count {
            rest = rest || leading != 0
            guard value != 0 else {
                leading = 0
                break
            }
            (value, leading) = value.tenth
        }
        return (value, fraction(leading: leading, rest: rest))
    }

    static func dropping<Coefficient: Magnitude>(
        _ count: Int,
        from coefficient: Coefficient,
        sign: FloatingPointSign,
        rounding: Rounding::Rounding
    ) -> Coefficient {
        let (quotient, fraction) = dropping(count, from: coefficient, sticky: false)
        return increments(rounding, sign: sign, odd: quotient & 1 != 0, fraction: fraction) ? quotient &+ 1 : quotient
    }

    static func round<Coefficient: Magnitude>(
        coefficient: Coefficient,
        exponent: Decimal.Exponent,
        sign: FloatingPointSign,
        rounding: Rounding::Rounding,
        precision: Decimal.Precision,
        sticky: Bool = false
    ) -> (coefficient: Coefficient, exponent: Decimal.Exponent, status: Decimal.Status) {
        let greatest = Coefficient(clamping: greatestCoefficient(precision: precision))
        var value = coefficient
        var kept = exponent
        var leading: Coefficient = 0
        var rest = sticky
        while value > greatest {
            rest = rest || leading != 0
            (value, leading) = value.tenth
            kept += 1
        }
        let fraction = fraction(leading: leading, rest: rest)
        let status: Decimal.Status = fraction == nil ? .none : .inexact
        guard increments(rounding, sign: sign, odd: value & 1 != 0, fraction: fraction) else {
            return (value, kept, status)
        }
        let (result, carried) = incremented(value, greatest: greatest)
        return (result, carried ? kept + 1 : kept, status)
    }

    static func incremented<Coefficient: Magnitude>(
        _ coefficient: Coefficient,
        greatest: Coefficient
    ) -> (coefficient: Coefficient, carried: Bool) {
        let next = coefficient &+ 1
        return next > greatest ? (next.tenth.quotient, true) : (next, false)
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

    static func integer<Coefficient: Magnitude, Result: FixedWidthInteger>(
        _ coefficient: Coefficient,
        exponent: Decimal.Exponent,
        sign: FloatingPointSign
    ) -> Result? {
        guard coefficient != 0 else {
            return 0
        }
        var magnitude = coefficient
        var exponent = Int(exponent)
        while exponent < 0 {
            let (quotient, remainder) = magnitude.tenth
            guard remainder == 0 else {
                return nil
            }
            magnitude = quotient
            exponent += 1
        }
        while exponent > 0 {
            let (product, overflow) = magnitude.multipliedReportingOverflow(by: 10)
            guard !overflow else {
                return nil
            }
            magnitude = product
            exponent -= 1
        }
        guard sign == .minus else {
            return Result(exactly: magnitude)
        }
        guard magnitude <= Result.min.magnitude else {
            return nil
        }
        return 0 &- Result(truncatingIfNeeded: magnitude)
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
        switch precision {
        case .format32: return 9_999_999
        case .format64: return 9_999_999_999_999_999
        case .format128: return 9_999_999_999_999_999_999_999_999_999_999_999
        default: break
        }
        var nines: UInt128 = 0
        var left = Int(precision)
        while left > 0 {
            nines = nines &* 10 &+ 9
            left -= 1
        }
        return nines
    }

    static func fit(
        coefficient: Decimal.Coefficient.Wide,
        exponent: Decimal.Exponent,
        sign: FloatingPointSign,
        sticky: Bool = false,
        context: Decimal.Context
    ) -> (fit: Fit, status: Decimal.Status) {
        let precision = Int(context.precision)
        let digits = Swift.max(coefficient.digitCount, 1)
        let tiny = Int(exponent) &+ digits < Int(context.exponent.min) &+ precision
        let drop = Swift.max(digits &- precision, Int(context.exponent.min) - Int(exponent), 0)

        let (quotient, fraction) = coefficient.droppingDigits(drop, sticky: sticky)
        var result = quotient.low
        var resultExponent = exponent + Decimal.Exponent(clamping: drop)
        if increments(context.rounding, sign: sign, odd: result & 1 != 0, fraction: fraction) {
            let next = incremented(result, greatest: greatestCoefficient(precision: context.precision))
            result = next.coefficient
            if next.carried {
                resultExponent += 1
            }
        }

        var status: Decimal.Status = fraction == nil ? .none : .inexact
        if resultExponent > context.exponent.max {
            let shift = Int(resultExponent) - Int(context.exponent.max)
            if let padded = padded(result, byPowerOf10: shift, precision: context.precision) {
                return (.finite(coefficient: padded, exponent: context.exponent.max), status)
            }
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
        return (.finite(coefficient: result, exponent: resultExponent), status)
    }
}
