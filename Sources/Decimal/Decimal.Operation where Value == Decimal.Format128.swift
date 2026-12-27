public import Rounding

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
                ? Decimal.Payload(UInt64(truncatingIfNeeded: a.coefficient))
                : Decimal.Payload(UInt64(truncatingIfNeeded: b.coefficient))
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

        let exponent = Swift.min(a.quantum, b.quantum)
        guard
            let left = Decimal.Coefficient.multiplied(exactly: a.coefficient, byPowerOf10: Int(a.quantum) - Int(exponent)),
            let right = Decimal.Coefficient.multiplied(exactly: b.coefficient, byPowerOf10: Int(b.quantum) - Int(exponent))
        else {
            return addFar(other, context: context)
        }

        guard a.sign == b.sign || left != right else {
            return Decimal.Outcome(value: .zero(sign: context.rounding == .down ? .minus : .plus), status: .none)
        }

        let (wideLeft, wideRight) = (Decimal.Coefficient.Wide(left), Decimal.Coefficient.Wide(right))
        return Value.fitted(
            sign: left > right ? a.sign : b.sign,
            coefficient: a.sign == b.sign ? wideLeft.adding(wideRight) : wideLeft.distance(to: wideRight),
            exponent: exponent,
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

        return baseNeg ? other.operation.compareMagnitude(base) : compareMagnitude(other)
    }

    @usableFromInline
    internal func compareMagnitude(_ other: Value) -> Decimal.Compare {
        let gap = Int(base.quantum) - Int(other.quantum)
        guard let left = Decimal.Coefficient.multiplied(exactly: base.coefficient, byPowerOf10: gap) else {
            return .greater
        }
        guard let right = Decimal.Coefficient.multiplied(exactly: other.coefficient, byPowerOf10: 0 - gap) else {
            return .less
        }
        if left == right {
            return .equal
        }
        return left < right ? .less : .greater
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
                ? Decimal.Payload(UInt64(truncatingIfNeeded: a.coefficient))
                : Decimal.Payload(UInt64(truncatingIfNeeded: b.coefficient))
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

        if a.test.zero {
            return b.test.zero ? Decimal.Outcome(value: .nan(), status: .invalid) : Decimal.Outcome(value: .zero(sign: resultSign), status: .none)
        }

        if b.test.infinite {
            return Decimal.Outcome(value: .zero(sign: resultSign), status: .none)
        }

        let scale = Int(context.precision) &+ 36 &- Decimal.Coefficient.digitCount(a.coefficient)
        let dividend = Decimal.Coefficient.Wide.multiplied(Decimal.Coefficient.Wide(a.coefficient), byPowerOf10: scale)
        guard let (quotient, remainder) = dividend.divided(by: b.canonicalCoefficient) else {
            return Decimal.Outcome(value: .infinity(sign: resultSign), status: .divide)
        }

        return Value.fitted(
            sign: resultSign,
            coefficient: quotient,
            exponent: a.quantum - Decimal.Exponent(clamping: scale) - b.quantum,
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
                    Decimal.Payload(UInt64(truncatingIfNeeded: x.coefficient))
                } else if y.test.signaling {
                    Decimal.Payload(UInt64(truncatingIfNeeded: y.coefficient))
                } else {
                    Decimal.Payload(UInt64(truncatingIfNeeded: z.coefficient))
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

        let coeffX = x.coefficient
        let coeffY = y.coefficient
        let product = Decimal.Coefficient.Wide(coeffX.multipliedFullWidth(by: coeffY))
        let productExp = x.quantum + y.quantum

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
            (z.sign, Decimal.Coefficient.Wide(z.coefficient), z.quantum)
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
                ? Decimal.Payload(UInt64(truncatingIfNeeded: a.coefficient))
                : Decimal.Payload(UInt64(truncatingIfNeeded: b.coefficient))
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

        let coeffA = a.coefficient
        let coeffB = b.coefficient
        let expA = a.quantum
        let expB = b.quantum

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

    public func order(_ other: Value) -> Order.Comparison {

        let baseClass = base.classification
        let otherClass = other.classification
        let baseNeg = base.test.negative
        let otherNeg = other.test.negative

        func rank(_ c: Decimal.Class, negative: Bool) -> Int {
            switch c {
            case .quiet: return negative ? 0 : 7
            case .signaling: return negative ? 1 : 6
            case .infinite: return negative ? 2 : 5
            case .normal, .subnormal, .zero: return negative ? 3 : 4
            }
        }

        let baseRank = rank(baseClass, negative: baseNeg)
        let otherRank = rank(otherClass, negative: otherNeg)

        if baseRank != otherRank {
            return baseRank < otherRank ? .less : .greater
        }

        if baseClass == .quiet || baseClass == .signaling {
            let basePayload = base.low
            let otherPayload = other.low
            if basePayload == otherPayload { return .equal }
            return (basePayload < otherPayload) != baseNeg ? .less : .greater
        }

        switch compare(other) {
        case .less: return .less
        case .greater: return .greater
        case .equal, .unordered: return cohortOrder(other)
        }
    }
}

extension Decimal.Operation where Value == Decimal.Format128 {

    private func cohortOrder(_ other: Value) -> Order.Comparison {
        let baseExponent = base.quantum
        let otherExponent = other.quantum
        guard baseExponent != otherExponent else { return .equal }
        return (baseExponent < otherExponent) != base.test.negative ? .less : .greater
    }
}

extension Decimal.Operation where Value == Decimal.Format128 {

    private func addFar(_ other: Value, context: Decimal.Context) -> Decimal.Outcome<Value> {
        let sum = Decimal.Coefficient.Wide.sum(
            (base.sign, Decimal.Coefficient.Wide(base.coefficient), base.quantum),
            (other.sign, Decimal.Coefficient.Wide(other.coefficient), other.quantum)
        )
        return Value.fitted(
            sign: sum.sign,
            coefficient: sum.coefficient,
            exponent: sum.exponent,
            sticky: sum.sticky,
            context: context
        )
    }
}
