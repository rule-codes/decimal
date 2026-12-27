import Rounding

extension Decimal.Coefficient {

    struct Wide: Sendable, Hashable {

        var high: UInt128

        var low: UInt128
    }
}

extension Decimal.Coefficient.Wide {

    init(_ value: UInt128) {
        self.init(high: 0, low: value)
    }
}

extension Decimal.Coefficient.Wide: Comparable {
    static func < (lhs: Self, rhs: Self) -> Bool {
        if lhs.high != rhs.high { return lhs.high < rhs.high }
        return lhs.low < rhs.low
    }
}

extension Decimal.Coefficient.Wide {
    var isZero: Bool { high == 0 && low == 0 }
}

extension Decimal.Coefficient.Wide {

    func multipliedBy10() -> Self {
        let (carry, newLow) = low.multipliedFullWidth(by: 10)
        return Self(high: high &* 10 &+ carry, low: newLow)
    }

    static func multiplied(_ value: Self, byPowerOf10 count: Int) -> Self {
        var result = value
        var left = count
        while left > 0 {
            result = result.multipliedBy10()
            left -= 1
        }
        return result
    }

    func adding(_ other: Self) -> Self {
        let (lowSum, lowCarry) = low.addingReportingOverflow(other.low)
        return Self(high: high &+ other.high &+ (lowCarry ? 1 : 0), low: lowSum)
    }

    func distance(to other: Self) -> Self {
        let (larger, smaller) = self >= other ? (self, other) : (other, self)
        let (lowDifference, lowBorrow) = larger.low.subtractingReportingOverflow(smaller.low)
        return Self(high: larger.high &- smaller.high &- (lowBorrow ? 1 : 0), low: lowDifference)
    }

    func dividedBy10() -> (quotient: Self, remainder: UInt128) {
        let (highQuotient, highRemainder) = high.tenth
        let (lowQuotient, lowRemainder) = low.tenth
        let (carry, remainder) = (highRemainder &* 6 &+ lowRemainder).tenth
        return (Self(high: highQuotient, low: highRemainder &* (UInt128.max / 10) &+ lowQuotient &+ carry), remainder)
    }

    func divided(by divisor: UInt128) -> (quotient: Self, remainder: UInt128)? {
        guard divisor != 0 else {
            return nil
        }
        let (highQuotient, highRemainder) = high.quotientAndRemainder(dividingBy: divisor)
        guard let (lowQuotient, remainder) = Self(high: highRemainder, low: low).narrowed(by: divisor) else {
            return nil
        }
        return (Self(high: highQuotient, low: lowQuotient), remainder)
    }

    func narrowed(by divisor: UInt128) -> (quotient: UInt128, remainder: UInt128)? {
        guard high < divisor else {
            return nil
        }
        return divisor.dividingFullWidth((high: high, low: low))
    }

    func reducedToFitUInt128() -> (coefficient: UInt128, shift: Int, sticky: Bool) {
        var value = self
        var shift = 0
        var sticky = false
        while value.high != 0 {
            let (quotient, remainder) = value.dividedBy10()
            if remainder != 0 { sticky = true }
            value = quotient
            shift += 1
        }
        return (value.low, shift, sticky)
    }
}

extension Decimal.Coefficient.Wide {

    func squareRoot() -> UInt128 {
        guard !isZero else {
            return 0
        }
        let estimate = (Double(high) * 0x1p128 + Double(low)).squareRoot() * (1 + 0x1p-30)
        var root = UInt128(exactly: estimate.rounded(.up)) ?? .max
        while let quotient = narrowed(by: root)?.quotient, quotient < root {
            root = quotient &+ (root &- quotient) / 2
        }
        return root
    }
}

extension Decimal.Coefficient.Wide {

    init(_ product: (high: UInt128, low: UInt128)) {
        self.init(high: product.high, low: product.low)
    }
}

extension Decimal.Coefficient.Wide {

    var digitCount: Int {
        var digits = 0
        var value = self
        while value.high != 0 {
            value = value.dividedBy10().quotient
            digits += 1
        }
        return digits + Decimal.Coefficient.digitCount(value.low)
    }

    func droppingDigits(
        _ count: Int,
        sticky: Bool
    ) -> (quotient: Self, fraction: Order.Comparison?) {
        var value = self
        var leading: UInt128 = 0
        var rest = sticky
        var left = count
        while left > 0, value.high != 0 {
            rest = rest || leading != 0
            (value, leading) = value.dividedBy10()
            left -= 1
        }
        guard left > 0 else {
            return (value, Decimal.Coefficient.fraction(leading: leading, rest: rest))
        }
        let (quotient, fraction) = Decimal.Coefficient.dropping(left, from: value.low, sticky: rest || leading != 0)
        return (Self(quotient), fraction)
    }
}

extension Decimal.Coefficient.Wide {

    static func sum(
        _ a: (sign: FloatingPointSign, coefficient: Self, exponent: Decimal.Exponent),
        _ b: (sign: FloatingPointSign, coefficient: Self, exponent: Decimal.Exponent)
    ) -> (sign: FloatingPointSign, coefficient: Self, exponent: Decimal.Exponent, sticky: Bool) {
        let (high, low) = a.exponent >= b.exponent ? (a, b) : (b, a)
        let difference = Int(high.exponent) - Int(low.exponent)
        let scale = Swift.min(difference, Swift.max(76 - high.coefficient.digitCount, 0))
        let scaled = multiplied(high.coefficient, byPowerOf10: scale)
        let (lowPart, fraction) = low.coefficient.droppingDigits(difference - scale, sticky: false)
        let sticky = fraction != nil
        let exponent = high.exponent - Decimal.Exponent(clamping: scale)

        if high.sign == low.sign {
            return (high.sign, scaled.adding(lowPart), exponent, sticky)
        }
        if scaled >= lowPart {
            let distance = scaled.distance(to: lowPart)
            return (high.sign, sticky ? distance.distance(to: Self(1)) : distance, exponent, sticky)
        }
        return (low.sign, lowPart.distance(to: scaled), exponent, sticky)
    }
}
