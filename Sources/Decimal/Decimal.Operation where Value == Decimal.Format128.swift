import Rounding

extension Decimal.Operation where Value == Decimal.Format128 {
    public func add(
        _ other: Value,
        context: Decimal.Context = .format128
    ) -> Decimal.Outcome<Value> {
        let a = base
        let b = other

        if a.test.signaling || b.test.signaling {
            let payload =
                a.test.signaling
                ? Decimal.Payload(UInt64(truncatingIfNeeded: a.extractCoefficient()))
                : Decimal.Payload(UInt64(truncatingIfNeeded: b.extractCoefficient()))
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
        let coeffA = a.extractCoefficient()
        let coeffB = b.extractCoefficient()
        let expA = a.extractExponent()
        let expB = b.extractExponent()

        if expA < expB {
            let diff = expB - expA
            let digitsFar = Decimal.Coefficient.digitCount(coeffA)
            let digitsNear = Decimal.Coefficient.digitCount(coeffB)
            let threshold = context.precision.rawValue + digitsFar - digitsNear + 1
            if diff.rawValue <= threshold {
                let scaledB = Decimal.Coefficient.Wide.multiplied(
                    Decimal.Coefficient.Wide(coeffB),
                    byPowerOf10: diff.rawValue
                )
                let wideA = Decimal.Coefficient.Wide(coeffA)
                let resultSign: FloatingPointSign
                let wideSum: Decimal.Coefficient.Wide
                if signA == signB {
                    resultSign = signA
                    wideSum = wideA.adding(scaledB)
                } else if wideA >= scaledB {
                    resultSign = signA
                    wideSum = wideA.subtracting(scaledB)
                } else {
                    resultSign = signB
                    wideSum = scaledB.subtracting(wideA)
                }
                if wideSum.isZero {
                    let zeroSign: FloatingPointSign = context.rounding == .down ? .minus : .plus
                    return Decimal.Outcome(value: .zero(sign: zeroSign), status: .none)
                }
                let (reduced, shift, sticky) = wideSum.reducedToFitUInt128()
                return Value.fitted(
                    sign: resultSign,
                    coefficient: Decimal.Coefficient.Wide(reduced),
                    exponent: expA + shift,
                    sticky: sticky,
                    context: context
                )
            }
            return Value.fitted(
                sign: signB,
                coefficient: Decimal.Coefficient.Wide(coeffB),
                exponent: expB,
                sticky: true,
                context: context
            )
        } else if expB < expA {
            let diff = expA - expB
            let digitsFar = Decimal.Coefficient.digitCount(coeffB)
            let digitsNear = Decimal.Coefficient.digitCount(coeffA)
            let threshold = context.precision.rawValue + digitsFar - digitsNear + 1
            if diff.rawValue <= threshold {
                let scaledA = Decimal.Coefficient.Wide.multiplied(
                    Decimal.Coefficient.Wide(coeffA),
                    byPowerOf10: diff.rawValue
                )
                let wideB = Decimal.Coefficient.Wide(coeffB)
                let resultSign: FloatingPointSign
                let wideSum: Decimal.Coefficient.Wide
                if signA == signB {
                    resultSign = signA
                    wideSum = scaledA.adding(wideB)
                } else if scaledA >= wideB {
                    resultSign = signA
                    wideSum = scaledA.subtracting(wideB)
                } else {
                    resultSign = signB
                    wideSum = wideB.subtracting(scaledA)
                }
                if wideSum.isZero {
                    let zeroSign: FloatingPointSign = context.rounding == .down ? .minus : .plus
                    return Decimal.Outcome(value: .zero(sign: zeroSign), status: .none)
                }
                let (reduced, shift, sticky) = wideSum.reducedToFitUInt128()
                return Value.fitted(
                    sign: resultSign,
                    coefficient: Decimal.Coefficient.Wide(reduced),
                    exponent: expB + shift,
                    sticky: sticky,
                    context: context
                )
            }
            return Value.fitted(
                sign: signA,
                coefficient: Decimal.Coefficient.Wide(coeffA),
                exponent: expA,
                sticky: true,
                context: context
            )
        }

        let resultSign: FloatingPointSign
        let resultCoeff: UInt128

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
            coefficient: Decimal.Coefficient.Wide(resultCoeff),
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

extension Decimal.Operation where Value == Decimal.Format128 {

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

        if diff > 34 { return .greater }
        if diff < -34 { return .less }

        guard diff > 0 else {

            var scaled = bCoef
            for _ in 0..<(-diff) {
                let (result, overflow) = scaled.multipliedReportingOverflow(by: 10)
                if overflow {

                    return .less
                }
                scaled = result
            }
            if aCoef > scaled { return .greater }
            if aCoef < scaled { return .less }
            return .equal
        }

        var scaled = aCoef
        for _ in 0..<diff {
            let (result, overflow) = scaled.multipliedReportingOverflow(by: 10)
            if overflow {

                return .greater
            }
            scaled = result
        }
        if scaled > bCoef { return .greater }
        if scaled < bCoef { return .less }
        return .equal
    }
}

extension Decimal.Operation where Value == Decimal.Format128 {
    public func divide(
        _ other: Value,
        context: Decimal.Context = .format128
    ) -> Decimal.Outcome<Value> {
        let a = base
        let b = other

        let resultSign: FloatingPointSign = (a.sign == b.sign) ? .plus : .minus

        if a.test.signaling || b.test.signaling {
            let payload =
                a.test.signaling
                ? Decimal.Payload(UInt64(truncatingIfNeeded: a.extractCoefficient()))
                : Decimal.Payload(UInt64(truncatingIfNeeded: b.extractCoefficient()))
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

        let coeffA = a.extractCoefficient()
        let coeffB = b.extractCoefficient()
        var expA = a.extractExponent()
        let expB = b.extractExponent()

        let targetDigits = context.precision.rawValue + 2

        var digitsA = 0
        var temp = coeffA
        while temp > 0 {
            digitsA += 1
            temp /= 10
        }

        var dividend = Decimal.Coefficient.Wide(coeffA)
        let scaleUp = targetDigits + 34 - digitsA
        if scaleUp > 0 {
            dividend = Decimal.Coefficient.Wide.multiplied(dividend, byPowerOf10: scaleUp)

            expA -= scaleUp
        }

        let (quotient, remainder) = dividend.divided(by: coeffB)

        let resultExp = expA - expB

        return Value.fitted(
            sign: resultSign,
            coefficient: quotient,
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

extension Decimal.Operation where Value == Decimal.Format128 {

    public func fuse(
        _ a: Value,
        _ b: Value,
        context: Decimal.Context = .format128
    ) -> Decimal.Outcome<Value> {
        let x = base
        let y = a
        let z = b

        if x.test.signaling || y.test.signaling || z.test.signaling {
            let payload: Decimal.Payload
            payload =
                if x.test.signaling {
                    Decimal.Payload(UInt64(truncatingIfNeeded: x.extractCoefficient()))
                } else if y.test.signaling {
                    Decimal.Payload(UInt64(truncatingIfNeeded: y.extractCoefficient()))
                } else {
                    Decimal.Payload(UInt64(truncatingIfNeeded: z.extractCoefficient()))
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
        let product = Decimal.Coefficient.Wide(coeffX.multipliedFullWidth(by: coeffY))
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
            (z.sign, Decimal.Coefficient.Wide(z.extractCoefficient()), z.extractExponent())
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

extension Decimal.Operation where Value == Decimal.Format128 {
    public func multiply(
        _ other: Value,
        context: Decimal.Context = .format128
    ) -> Decimal.Outcome<Value> {
        let a = base
        let b = other

        let resultSign: FloatingPointSign = (a.sign == b.sign) ? .plus : .minus

        if a.test.signaling || b.test.signaling {
            let payload =
                a.test.signaling
                ? Decimal.Payload(UInt64(truncatingIfNeeded: a.extractCoefficient()))
                : Decimal.Payload(UInt64(truncatingIfNeeded: b.extractCoefficient()))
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

        let coeffA = a.extractCoefficient()
        let coeffB = b.extractCoefficient()
        let expA = a.extractExponent()
        let expB = b.extractExponent()

        return Value.fitted(
            sign: resultSign,
            coefficient: Decimal.Coefficient.Wide(coeffA.multipliedFullWidth(by: coeffB)),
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

extension Decimal.Operation where Value == Decimal.Format128 {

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

            let basePayload = base.low
            let otherPayload = other.low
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

extension Decimal.Operation where Value == Decimal.Format128 {

    /// IEEE 754 §5.10 totalOrder for two encodings of the same value: a positive value with the smaller exponent
    /// comes first, a negative value with the larger exponent comes first.
    private func cohortOrder(_ other: Value) -> Decimal.Order {
        let baseExponent = base.extractExponent()
        let otherExponent = other.extractExponent()
        guard baseExponent != otherExponent else { return .equal }
        return (baseExponent < otherExponent) != base.test.negative ? .less : .greater
    }
}
