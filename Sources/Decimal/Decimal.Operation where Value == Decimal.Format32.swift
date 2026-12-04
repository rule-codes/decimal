import Rounding

extension Decimal.Operation where Value == Decimal.Format32 {
    public func add(
        _ other: Value,
        context: Decimal.Context = .format32
    ) -> Decimal.Outcome<Value> {
        let a = base
        let b = other

        if a.test.signaling || b.test.signaling {
            let payload =
                a.test.signaling
                ? Decimal.Payload(UInt64(a.extractCoefficient()))
                : Decimal.Payload(UInt64(b.extractCoefficient()))
            return Decimal.Outcome(value: .nan(kind: .quiet, payload: payload), status: .invalid)
        }

        if a.test.nan {
            return Decimal.Outcome(value: a, status: .none)
        }
        if b.test.nan {
            return Decimal.Outcome(value: b, status: .none)
        }

        if a.test.infinite {
            if b.test.infinite {
                if a.sign != b.sign {
                    return Decimal.Outcome(value: .nan(), status: .invalid)
                }
            }
            return Decimal.Outcome(value: a, status: .none)
        }
        if b.test.infinite {
            return Decimal.Outcome(value: b, status: .none)
        }

        if a.test.zero && b.test.zero {
            let resultSign: FloatingPointSign =
                (a.sign == .minus && b.sign == .minus)
                ? .minus : (context.rounding == .down ? .minus : .plus)
            return Decimal.Outcome(value: .zero(sign: resultSign), status: .none)
        }
        if a.test.zero {
            return Decimal.Outcome(value: b, status: .none)
        }
        if b.test.zero {
            return Decimal.Outcome(value: a, status: .none)
        }

        let signA = a.sign
        let signB = b.sign
        var coeffA = UInt64(a.extractCoefficient())
        var coeffB = UInt64(b.extractCoefficient())
        var expA = a.extractExponent()
        var expB = b.extractExponent()

        if expA < expB {
            let diff = expB - expA
            var scaled = coeffB
            var shifted = 0
            while shifted < diff.rawValue {
                let (next, overflow) = scaled.multipliedReportingOverflow(by: 10)
                if overflow { break }
                scaled = next
                shifted += 1
            }
            if shifted < diff.rawValue {
                return Decimal.Outcome(value: b, status: .inexact)
            }
            coeffB = scaled
            expB = expA
        } else if expB < expA {
            let diff = expA - expB
            var scaled = coeffA
            var shifted = 0
            while shifted < diff.rawValue {
                let (next, overflow) = scaled.multipliedReportingOverflow(by: 10)
                if overflow { break }
                scaled = next
                shifted += 1
            }
            if shifted < diff.rawValue {
                return Decimal.Outcome(value: a, status: .inexact)
            }
            coeffA = scaled
            expA = expB
        }

        let resultSign: FloatingPointSign
        let resultCoeff: UInt64

        if signA == signB {
            resultSign = signA
            resultCoeff = coeffA + coeffB
        } else {
            if coeffA >= coeffB {
                resultSign = signA
                resultCoeff = coeffA - coeffB
            } else {
                resultSign = signB
                resultCoeff = coeffB - coeffA
            }
        }

        if resultCoeff == 0 {
            let zeroSign: FloatingPointSign = context.rounding == .down ? .minus : .plus
            return Decimal.Outcome(value: .zero(sign: zeroSign), status: .none)
        }

        return Value.fitted(
            sign: resultSign,
            coefficient: Decimal.Coefficient.Wide(UInt128(resultCoeff)),
            exponent: expA,
            context: context
        )
    }

    public func add(
        _ other: Value,
        trapping context: Decimal.Context
    ) throws(Decimal.Trap<Value>) -> Value {
        try add(other, context: context).trapped(by: context.traps)
    }
}

extension Decimal.Operation where Value == Decimal.Format32 {

    public func compare(_ other: Value) -> Decimal.Compare {

        if base.test.nan || other.test.nan {
            return .unordered
        }

        let baseInf = base.test.infinite
        let otherInf = other.test.infinite

        if baseInf && otherInf {
            let baseNeg = base.test.negative
            let otherNeg = other.test.negative
            if baseNeg == otherNeg {
                return .equal
            }
            return baseNeg ? .less : .greater
        }

        if baseInf {
            return base.test.negative ? .less : .greater
        }

        if otherInf {
            return other.test.negative ? .greater : .less
        }

        let baseZero = base.test.zero
        let otherZero = other.test.zero

        if baseZero && otherZero {
            return .equal
        }
        if baseZero {
            return other.test.negative ? .greater : .less
        }
        if otherZero {
            return base.test.negative ? .less : .greater
        }

        let baseNeg = base.test.negative
        let otherNeg = other.test.negative

        if baseNeg != otherNeg {
            return baseNeg ? .less : .greater
        }

        let magnitudeOrder = compareMagnitude(other)

        if baseNeg {
            switch magnitudeOrder {
            case .less: return .greater
            case .greater: return .less
            case .equal: return .equal
            case .unordered: return .unordered
            }
        }
        return magnitudeOrder
    }

    @usableFromInline
    internal func compareMagnitude(_ other: Value) -> Decimal.Compare {
        let aCoef = base.extractCoefficient()
        let bCoef = other.extractCoefficient()
        let aExp = base.extractExponent()
        let bExp = other.extractExponent()

        if aExp == bExp {
            if aCoef < bCoef { return .less }
            if aCoef > bCoef { return .greater }
            return .equal
        }

        let diff = aExp.rawValue - bExp.rawValue

        if diff > 7 { return .greater }
        if diff < -7 { return .less }

        guard diff > 0 else {

            var scaled = UInt64(bCoef)
            for _ in 0..<(-diff) {
                scaled *= 10
            }
            if UInt64(aCoef) > scaled { return .greater }
            if UInt64(aCoef) < scaled { return .less }
            return .equal
        }

        var scaled = UInt64(aCoef)
        for _ in 0..<diff {
            scaled *= 10
        }
        if scaled > UInt64(bCoef) { return .greater }
        if scaled < UInt64(bCoef) { return .less }
        return .equal
    }
}

extension Decimal.Operation where Value == Decimal.Format32 {
    public func divide(
        _ other: Value,
        context: Decimal.Context = .format32
    ) -> Decimal.Outcome<Value> {
        let a = base
        let b = other

        let resultSign: FloatingPointSign = (a.sign == b.sign) ? .plus : .minus

        if a.test.signaling || b.test.signaling {
            let payload =
                a.test.signaling
                ? Decimal.Payload(UInt64(a.extractCoefficient()))
                : Decimal.Payload(UInt64(b.extractCoefficient()))
            return Decimal.Outcome(value: .nan(kind: .quiet, payload: payload), status: .invalid)
        }

        if a.test.nan {
            return Decimal.Outcome(value: a, status: .none)
        }
        if b.test.nan {
            return Decimal.Outcome(value: b, status: .none)
        }

        if a.test.infinite {
            if b.test.infinite {
                return Decimal.Outcome(value: .nan(), status: .invalid)
            }
            return Decimal.Outcome(value: .infinity(sign: resultSign), status: .none)
        }

        if b.test.zero {
            if a.test.zero {
                return Decimal.Outcome(value: .nan(), status: .invalid)
            }
            return Decimal.Outcome(value: .infinity(sign: resultSign), status: .divide)
        }

        if a.test.zero {
            return Decimal.Outcome(value: .zero(sign: resultSign), status: .none)
        }

        if b.test.infinite {
            return Decimal.Outcome(value: .zero(sign: resultSign), status: .none)
        }

        var coeffA = UInt64(a.extractCoefficient())
        let coeffB = UInt64(b.extractCoefficient())
        var expA = a.extractExponent()
        let expB = b.extractExponent()

        let targetDigits = context.precision.rawValue + 2

        var digitsA = 0
        var temp = coeffA
        while temp > 0 {
            digitsA += 1
            temp /= 10
        }

        let scaleUp = targetDigits + 7 - digitsA
        if scaleUp > 0 {
            for _ in 0..<scaleUp {
                coeffA *= 10
            }

            expA -= scaleUp
        }

        let quotient = coeffA / coeffB
        let remainder = coeffA % coeffB

        let resultExp = expA - expB

        return Value.fitted(
            sign: resultSign,
            coefficient: Decimal.Coefficient.Wide(UInt128(quotient)),
            exponent: resultExp,
            sticky: remainder != 0,
            context: context
        )
    }

    public func divide(
        _ other: Value,
        trapping context: Decimal.Context
    ) throws(Decimal.Trap<Value>) -> Value {
        try divide(other, context: context).trapped(by: context.traps)
    }
}

extension Decimal.Operation where Value == Decimal.Format32 {

    public func fuse(
        _ a: Value,
        _ b: Value,
        context: Decimal.Context = .format32
    ) -> Decimal.Outcome<Value> {
        let x = base
        let y = a
        let z = b

        if x.test.signaling || y.test.signaling || z.test.signaling {
            let payload: Decimal.Payload
            payload =
                if x.test.signaling {
                    Decimal.Payload(UInt64(x.extractCoefficient()))
                } else if y.test.signaling {
                    Decimal.Payload(UInt64(y.extractCoefficient()))
                } else {
                    Decimal.Payload(UInt64(z.extractCoefficient()))
                }
            return Decimal.Outcome(value: .nan(kind: .quiet, payload: payload), status: .invalid)
        }

        if x.test.nan { return Decimal.Outcome(value: x, status: .none) }
        if y.test.nan { return Decimal.Outcome(value: y, status: .none) }
        if z.test.nan { return Decimal.Outcome(value: z, status: .none) }

        if (x.test.infinite && y.test.zero) || (x.test.zero && y.test.infinite) {
            return Decimal.Outcome(value: .nan(), status: .invalid)
        }

        let productSign: FloatingPointSign = (x.sign == y.sign) ? .plus : .minus

        if x.test.infinite || y.test.infinite {
            if z.test.infinite {
                if productSign != z.sign {
                    return Decimal.Outcome(value: .nan(), status: .invalid)
                }
            }
            return Decimal.Outcome(value: .infinity(sign: productSign), status: .none)
        }

        if z.test.infinite {
            return Decimal.Outcome(value: z, status: .none)
        }

        if x.test.zero || y.test.zero {
            if z.test.zero {
                let resultSign: FloatingPointSign =
                    (productSign == .minus && z.sign == .minus)
                    ? .minus : (context.rounding == .down ? .minus : .plus)
                return Decimal.Outcome(value: .zero(sign: resultSign), status: .none)
            }
            return Decimal.Outcome(value: z, status: .none)
        }

        let coeffX = x.extractCoefficient()
        let coeffY = y.extractCoefficient()
        let product = Decimal.Coefficient.Wide(UInt128(coeffX) * UInt128(coeffY))
        let productExp = x.extractExponent() + y.extractExponent()

        if z.test.zero {
            return Value.fitted(
                sign: productSign,
                coefficient: product,
                exponent: productExp,
                context: context
            )
        }

        let sum = Decimal.Coefficient.Wide.sum(
            (productSign, product, productExp),
            (z.sign, Decimal.Coefficient.Wide(UInt128(z.extractCoefficient())), z.extractExponent())
        )

        if sum.coefficient.isZero {
            let zeroSign: FloatingPointSign = context.rounding == .down ? .minus : .plus
            return Decimal.Outcome(value: .zero(sign: zeroSign), status: .none)
        }

        return Value.fitted(
            sign: sum.sign,
            coefficient: sum.coefficient,
            exponent: sum.exponent,
            sticky: sum.sticky,
            context: context
        )
    }

    public func fuse(
        _ a: Value,
        _ b: Value,
        trapping context: Decimal.Context
    ) throws(Decimal.Trap<Value>) -> Value {
        try fuse(a, b, context: context).trapped(by: context.traps)
    }
}

extension Decimal.Operation where Value == Decimal.Format32 {
    public func multiply(
        _ other: Value,
        context: Decimal.Context = .format32
    ) -> Decimal.Outcome<Value> {
        let a = base
        let b = other

        let resultSign: FloatingPointSign = (a.sign == b.sign) ? .plus : .minus

        if a.test.signaling || b.test.signaling {
            let payload =
                a.test.signaling
                ? Decimal.Payload(UInt64(a.extractCoefficient()))
                : Decimal.Payload(UInt64(b.extractCoefficient()))
            return Decimal.Outcome(value: .nan(kind: .quiet, payload: payload), status: .invalid)
        }

        if a.test.nan {
            return Decimal.Outcome(value: a, status: .none)
        }
        if b.test.nan {
            return Decimal.Outcome(value: b, status: .none)
        }

        if a.test.infinite {
            if b.test.zero {
                return Decimal.Outcome(value: .nan(), status: .invalid)
            }
            return Decimal.Outcome(value: .infinity(sign: resultSign), status: .none)
        }
        if b.test.infinite {
            if a.test.zero {
                return Decimal.Outcome(value: .nan(), status: .invalid)
            }
            return Decimal.Outcome(value: .infinity(sign: resultSign), status: .none)
        }

        if a.test.zero || b.test.zero {
            return Decimal.Outcome(value: .zero(sign: resultSign), status: .none)
        }

        let coeffA = UInt64(a.extractCoefficient())
        let coeffB = UInt64(b.extractCoefficient())
        let expA = a.extractExponent()
        let expB = b.extractExponent()

        return Value.fitted(
            sign: resultSign,
            coefficient: Decimal.Coefficient.Wide(UInt128(coeffA) * UInt128(coeffB)),
            exponent: expA + expB,
            context: context
        )
    }

    public func multiply(
        _ other: Value,
        trapping context: Decimal.Context
    ) throws(Decimal.Trap<Value>) -> Value {
        try multiply(other, context: context).trapped(by: context.traps)
    }
}

extension Decimal.Operation where Value == Decimal.Format32 {

    public func order(_ other: Value) -> Decimal.Order {

        let baseClass = base.classification
        let otherClass = other.classification
        let baseNeg = base.test.negative
        let otherNeg = other.test.negative

        func rank(_ c: Decimal.Class, negative: Bool) -> Int {
            switch c {
            case .quiet: return negative ? 0 : 7
            case .signaling: return negative ? 1 : 6
            case .infinite: return negative ? 2 : 5
            case .normal, .subnormal: return negative ? 3 : 4
            case .zero: return negative ? 3 : 4
            }
        }

        let baseRank = rank(baseClass, negative: baseNeg)
        let otherRank = rank(otherClass, negative: otherNeg)

        if baseRank != otherRank {
            return baseRank < otherRank ? .less : .greater
        }

        if baseClass == .zero && otherClass == .zero {
            if baseNeg && !otherNeg { return .less }
            if !baseNeg && otherNeg { return .greater }
            return cohortOrder(other)
        }

        if baseClass == .quiet || baseClass == .signaling {
            let basePayload = base.bits & 0x000F_FFFF
            let otherPayload = other.bits & 0x000F_FFFF
            if basePayload == otherPayload { return .equal }
            let payloadOrder: Decimal.Order = basePayload < otherPayload ? .less : .greater
            return baseNeg ? (payloadOrder == .less ? .greater : .less) : payloadOrder
        }

        let cmp = compare(other)
        switch cmp {
        case .less: return .less
        case .equal: return cohortOrder(other)
        case .greater: return .greater
        case .unordered: return .equal
        }
    }

    public func precedes(_ other: Value) -> Bool {
        order(other) == .less
    }
}

extension Decimal.Operation where Value == Decimal.Format32 {

    /// IEEE 754 §5.10 totalOrder for two encodings of the same value: a positive value with the smaller exponent
    /// comes first, a negative value with the larger exponent comes first.
    private func cohortOrder(_ other: Value) -> Decimal.Order {
        let baseExponent = base.extractExponent()
        let otherExponent = other.extractExponent()
        guard baseExponent != otherExponent else { return .equal }
        return (baseExponent < otherExponent) != base.test.negative ? .less : .greater
    }
}
