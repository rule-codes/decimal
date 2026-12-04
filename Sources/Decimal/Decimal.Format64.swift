import Rounding

extension Decimal {

    public struct Format64: Sendable, Hashable {

        public var bits: UInt64

        public init(bits: UInt64) {
            self.bits = bits
        }
    }
}

extension Decimal.Format64: Decimal.Layout {

    public static var precision: Decimal.Precision { .format64 }

    public static var exponent: Decimal.Exponent.Bounds {
        Decimal.Exponent.Bounds(min: Decimal.Exponent.Format64.min, max: Decimal.Exponent.Format64.max)
    }

    public static var bias: Int { Decimal.Exponent.Format64.bias }
}

extension Decimal.Format64 {
    @usableFromInline
    internal static func canonical(zero sign: FloatingPointSign) -> Self {

        let signBit: UInt64 = sign == .minus ? 0x8000_0000_0000_0000 : 0
        return Self(bits: signBit | 0x31C0_0000_0000_0000)
    }

    @usableFromInline
    internal static func canonical(infinity sign: FloatingPointSign) -> Self {

        let signBit: UInt64 = sign == .minus ? 0x8000_0000_0000_0000 : 0
        return Self(bits: signBit | 0x7800_0000_0000_0000)
    }

    @usableFromInline
    internal static func canonical(nan kind: Decimal.Signal, payload: Decimal.Payload) -> Self {

        let base: UInt64 = kind == .signaling ? 0x7E00_0000_0000_0000 : 0x7C00_0000_0000_0000
        let payloadMask: UInt64 = 0x0000_FFFF_FFFF_FFFF
        return Self(bits: base | (payload.value & payloadMask))
    }

    public static func zero(sign: FloatingPointSign = .plus) -> Self {
        canonical(zero: sign)
    }

    public static func infinity(sign: FloatingPointSign = .plus) -> Self {
        canonical(infinity: sign)
    }

    public static func nan(kind: Decimal.Signal = .quiet, payload: Decimal.Payload = .none) -> Self {
        canonical(nan: kind, payload: payload)
    }
}

extension Decimal.Format64 {

    public var classification: Decimal.Class {

        let combination = (bits >> 58) & 0x1F

        if combination >= 0x18 {

            if combination == 0x1E {
                return .infinite
            }
            if combination >= 0x1F {

                let isSignaling = (bits & 0x0200_0000_0000_0000) != 0
                return isSignaling ? .signaling : .quiet
            }
        }

        let coefficient = self.coefficient
        return Decimal.Class(
            coefficient: coefficient <= Self.coefficientMax() ? coefficient : 0,
            exponent: self.quantum,
            minimum: Decimal.Exponent.Format64.scientific.min
        )
    }

    public var sign: FloatingPointSign {
        (bits & 0x8000_0000_0000_0000) != 0 ? .minus : .plus
    }

    public var negated: Self {
        Self(bits: bits ^ 0x8000_0000_0000_0000)
    }

    /// The quantum exponent `q` of IEEE 754 §3.3: the value is `coefficient × 10^q`.
    @inlinable
    public var quantum: Decimal.Exponent {

        let g0g1 = (bits >> 61) & 0x3
        if g0g1 == 0x3 {

            let g2 = (bits >> 60) & 0x1
            let g3 = (bits >> 59) & 0x1
            if g2 == 1, g3 == 1 {

                return Decimal.Exponent(0)
            }

            let biasedExponent = Int((bits >> 51) & 0x3FF)
            return Decimal.Exponent(rawValue: biasedExponent - Self.bias)
        }

        let biasedExponent = Int((bits >> 53) & 0x3FF)
        return Decimal.Exponent(rawValue: biasedExponent - Self.bias)
    }

    /// The integer coefficient of the value, as encoded.
    @inlinable
    public var coefficient: UInt64 {
        let g0g1 = (bits >> 61) & 0x3
        if g0g1 == 0x3 {

            let g2 = (bits >> 60) & 0x1
            let g3 = (bits >> 59) & 0x1
            if g2 == 1, g3 == 1 {

                return bits & 0x0003_FFFF_FFFF_FFFF
            }

            let lowBits = bits & 0x0007_FFFF_FFFF_FFFF
            return (8 << 50) | lowBits
        }

        return bits & 0x001F_FFFF_FFFF_FFFF
    }

    @inlinable
    internal static func coefficientMax() -> UInt64 {

        9_999_999_999_999_999
    }

    @inlinable
    public static func encode(
        sign: FloatingPointSign,
        exponent: Decimal.Exponent,
        coefficient: UInt64
    ) -> Self {
        precondition(coefficient <= coefficientMax(), "coefficient above the format's maximum")
        precondition(
            exponent >= Self.exponent.min && exponent <= Self.exponent.max,
            "exponent outside the format's quantum exponent range"
        )
        let signBit: UInt64 = sign == .minus ? 0x8000_0000_0000_0000 : 0
        let biasedExponent = UInt64(Int(exponent) + bias)

        guard coefficient < (1 << 53) else {

            let form2Marker: UInt64 = 0x6000_0000_0000_0000
            let lowCoeff = coefficient & 0x0007_FFFF_FFFF_FFFF
            return Self(bits: signBit | form2Marker | (biasedExponent << 51) | lowCoeff)
        }

        return Self(bits: signBit | (biasedExponent << 53) | coefficient)
    }

    @inlinable
    public static func normalize(
        coefficient: UInt64,
        exponent: Decimal.Exponent
    ) -> (coefficient: UInt64, exponent: Decimal.Exponent) {
        guard coefficient != 0 else {
            return (0, exponent)
        }

        var c = coefficient
        var e = exponent

        while c % 10 == 0, e < Self.exponent.max {
            c /= 10
            e += 1
        }

        return (c, e)
    }

}

extension Decimal.Format64 {

    public init?(_ value: Int64) {
        if value == 0 {
            self = .zero()
            return
        }

        let sign: FloatingPointSign = value < 0 ? .minus : .plus

        var coefficient = value.magnitude
        var exponent = 0

        while coefficient > Self.coefficientMax() {
            guard coefficient % 10 == 0 else { return nil }
            coefficient /= 10
            exponent += 1
        }

        self = Self.encode(
            sign: sign,
            exponent: Decimal.Exponent(rawValue: exponent),
            coefficient: coefficient
        )
    }

    public init?(_ value: UInt64) {
        if value == 0 {
            self = .zero()
            return
        }

        var coefficient = value
        var exponent = 0

        while coefficient > Self.coefficientMax() {
            guard coefficient % 10 == 0 else { return nil }
            coefficient /= 10
            exponent += 1
        }

        self = Self.encode(
            sign: .plus,
            exponent: Decimal.Exponent(rawValue: exponent),
            coefficient: coefficient
        )
    }
}

extension Decimal.Format64 {

    public static func == (lhs: Self, rhs: Self) -> Bool {
        guard !lhs.test.nan, !rhs.test.nan else {
            return false
        }
        guard !lhs.test.infinite, !rhs.test.infinite else {
            return lhs.test.infinite && rhs.test.infinite && lhs.sign == rhs.sign
        }
        let left = lhs.reduced
        let right = rhs.reduced
        guard left.coefficient != 0 || right.coefficient != 0 else {
            return true
        }
        return lhs.sign == rhs.sign && left.coefficient == right.coefficient && left.exponent == right.exponent
    }

    public func hash(into hasher: inout Hasher) {
        guard !test.nan else {
            hasher.combine(Decimal.Class.quiet)
            return
        }
        guard !test.infinite else {
            hasher.combine(Decimal.Class.infinite)
            hasher.combine(sign)
            return
        }
        let value = reduced
        guard value.coefficient != 0 else {
            hasher.combine(Decimal.Class.zero)
            return
        }
        hasher.combine(sign)
        hasher.combine(value.coefficient)
        hasher.combine(value.exponent)
    }

    @usableFromInline
    internal var reduced: (coefficient: UInt64, exponent: Int) {
        var coefficient = self.coefficient
        guard coefficient != 0, coefficient <= Self.coefficientMax() else {
            return (0, 0)
        }
        var exponent = Int(self.quantum)
        while coefficient % 10 == 0 {
            coefficient /= 10
            exponent += 1
        }
        return (coefficient, exponent)
    }
}

extension Decimal.Format64: FloatingPoint {
    public typealias Exponent = Int

    public static var radix: Int { 10 }

    public static var nan: Self { .nan() }

    public static var signalingNaN: Self { .nan(kind: .signaling) }

    public static var infinity: Self { .infinity() }

    public static var greatestFiniteMagnitude: Self {
        .encode(sign: .plus, exponent: Self.exponent.max, coefficient: coefficientMax())
    }

    public static var leastNormalMagnitude: Self {
        .encode(sign: .plus, exponent: Decimal.Exponent.Format64.scientific.min, coefficient: 1)
    }

    public static var leastNonzeroMagnitude: Self {
        .encode(sign: .plus, exponent: Self.exponent.min, coefficient: 1)
    }

    public static var ulpOfOne: Self {
        .encode(sign: .plus, exponent: Decimal.Exponent(rawValue: 1 - Int(precision)), coefficient: 1)
    }

    public static var pi: Self {
        .encode(sign: .plus, exponent: Decimal.Exponent(-15), coefficient: 3_141_592_653_589_793)
    }

    public init(_ value: Int) {
        self.init(integerLiteral: Int64(value))
    }

    public init<Source: BinaryInteger>(_ value: Source) {
        let sign: FloatingPointSign = value < 0 ? .minus : .plus
        var magnitude = value.magnitude
        var exponent = 0
        var sticky = false
        if let limit = Source.Magnitude(exactly: UInt64.max) {
            while magnitude > limit {
                sticky = sticky || magnitude % 10 != 0
                magnitude /= 10
                exponent += 1
            }
        }
        let rounded = Decimal.Coefficient.round(
            coefficient: UInt128(truncatingIfNeeded: magnitude),
            exponent: Decimal.Exponent(rawValue: exponent),
            sign: sign,
            rounding: .even,
            precision: Self.precision,
            sticky: sticky
        )
        guard rounded.exponent <= Self.exponent.max else {
            self = .infinity(sign: sign)
            return
        }
        self = .encode(sign: sign, exponent: rounded.exponent, coefficient: rounded.coefficient)
    }

    public init(sign: FloatingPointSign, exponent: Int, significand: Self) {
        let scaled = significand.scaled(byPowerOfTen: exponent)
        self = sign == .minus ? scaled.negated : scaled
    }

    public init(signOf sign: Self, magnitudeOf magnitude: Self) {
        let mask: UInt64 = 0x8000_0000_0000_0000
        self.init(bits: (magnitude.bits & ~mask) | (sign.bits & mask))
    }

    public var exponent: Int {
        guard test.finite else {
            return .max
        }
        let coefficient = canonicalCoefficient
        guard coefficient != 0 else {
            return .min
        }
        return Int(self.quantum) + Decimal.Coefficient.digitCount(coefficient) - 1
    }

    public var significand: Self {
        guard !test.nan else {
            return .nan
        }
        guard !test.infinite else {
            return .infinity
        }
        let coefficient = canonicalCoefficient
        guard coefficient != 0 else {
            return .zero
        }
        return .encode(
            sign: .plus,
            exponent: Decimal.Exponent(rawValue: 1 - Decimal.Coefficient.digitCount(coefficient)),
            coefficient: coefficient
        )
    }

    public var ulp: Self {
        guard test.finite else {
            return .nan
        }
        guard canonicalCoefficient != 0 else {
            return .leastNonzeroMagnitude
        }
        let quantum = max(exponent - (Int(Self.precision) - 1), Int(Self.exponent.min))
        return .encode(sign: .plus, exponent: Decimal.Exponent(rawValue: quantum), coefficient: 1)
    }

    public var nextUp: Self {
        guard !test.nan else {
            return .nan
        }
        guard !test.infinite else {
            return sign == .minus ? -.greatestFiniteMagnitude : self
        }
        guard canonicalCoefficient != 0 else {
            return .leastNonzeroMagnitude
        }
        var (coefficient, exponent) = widened
        let smallest = (Self.coefficientMax() + 1) / 10
        if sign == .plus {
            coefficient += 1
            if coefficient > Self.coefficientMax() {
                coefficient = smallest
                exponent += 1
                guard exponent <= Int(Self.exponent.max) else {
                    return .infinity
                }
            }
        } else {
            coefficient -= 1
            if coefficient < smallest, exponent > Int(Self.exponent.min) {
                coefficient = coefficient * 10 + 9
                exponent -= 1
            }
        }
        return .encode(sign: sign, exponent: Decimal.Exponent(rawValue: exponent), coefficient: coefficient)
    }

    public var isNormal: Bool { test.normal }

    public var isFinite: Bool { test.finite }

    public var isZero: Bool { test.finite && canonicalCoefficient == 0 }

    public var isSubnormal: Bool { test.subnormal }

    public var isInfinite: Bool { test.infinite }

    public var isNaN: Bool { test.nan }

    public var isSignalingNaN: Bool { test.signaling }

    public var isCanonical: Bool { !test.finite || self.coefficient <= Self.coefficientMax() }

    public mutating func round(_ rule: FloatingPointRoundingRule) {
        guard !test.nan else {
            self = .nan
            return
        }
        let exponent = Int(self.quantum)
        guard test.finite, exponent < 0 else {
            return
        }
        let coefficient = Decimal.Coefficient.dropping(
            -exponent,
            from: canonicalCoefficient,
            sign: sign,
            rounding: Rounding::Rounding(rule)
        )
        self = .encode(sign: sign, exponent: Decimal.Exponent(0), coefficient: coefficient)
    }

    public mutating func formRemainder(dividingBy other: Self) {
        self = remainder(dividingBy: other, truncating: false)
    }

    public mutating func formTruncatingRemainder(dividingBy other: Self) {
        self = remainder(dividingBy: other, truncating: true)
    }

    public mutating func formSquareRoot() {
        guard !test.nan else {
            self = .nan
            return
        }
        guard test.infinite || canonicalCoefficient != 0 else {
            return
        }
        guard sign == .plus else {
            self = .nan
            return
        }
        guard !test.infinite else {
            return
        }
        let ideal = Int(self.quantum) >> 1
        var radicand = UInt128(canonicalCoefficient)
        var exponent = Int(self.quantum)
        if exponent & 1 != 0 {
            radicand *= 10
            exponent -= 1
        }
        let floor: UInt128 = 100_000_000_000_000_000_000_000_000_000_000
        while radicand < floor {
            radicand *= 100
            exponent -= 2
        }
        let root = Decimal.Coefficient.Wide(radicand).squareRoot()
        let exact = root * root == radicand
        var rounded = Decimal.Coefficient.round(
            coefficient: root,
            exponent: Decimal.Exponent(rawValue: exponent / 2),
            sign: .plus,
            rounding: .even,
            precision: Self.precision,
            sticky: !exact
        )
        if exact {
            while rounded.coefficient % 10 == 0, Int(rounded.exponent) < ideal {
                rounded.coefficient /= 10
                rounded.exponent += 1
            }
        }
        self = .encode(sign: .plus, exponent: rounded.exponent, coefficient: rounded.coefficient)
    }

    public mutating func addProduct(_ lhs: Self, _ rhs: Self) {
        self = lhs.operation.fuse(rhs, self).value
    }

    public func isEqual(to other: Self) -> Bool {
        self == other
    }

    public func isLess(than other: Self) -> Bool {
        operation.compare(other) == .less
    }

    public func isLessThanOrEqualTo(_ other: Self) -> Bool {
        let comparison = operation.compare(other)
        return comparison == .less || comparison == .equal
    }

    public func isTotallyOrdered(belowOrEqualTo other: Self) -> Bool {
        operation.order(other) != .greater
    }

    public func distance(to other: Self) -> Self {
        other - self
    }

    public func advanced(by amount: Self) -> Self {
        self + amount
    }
}

extension Decimal.Format64 {
    var canonicalCoefficient: UInt64 {
        let coefficient = self.coefficient
        return coefficient <= Self.coefficientMax() ? coefficient : 0
    }

    var widened: (coefficient: UInt64, exponent: Int) {
        var coefficient = canonicalCoefficient
        var exponent = Int(self.quantum)
        while coefficient <= Self.coefficientMax() / 10, exponent > Int(Self.exponent.min) {
            coefficient *= 10
            exponent -= 1
        }
        return (coefficient, exponent)
    }

    func scaled(byPowerOfTen power: Int) -> Self {
        guard test.finite, canonicalCoefficient != 0 else {
            return self
        }
        let coefficient = canonicalCoefficient
        let target = Int(self.quantum) + max(min(power, 1_000), -1_000)
        if target > Int(Self.exponent.max) {
            let shift = target - Int(Self.exponent.max)
            guard Decimal.Coefficient.digitCount(coefficient) + shift <= Int(Self.precision) else {
                return .infinity(sign: sign)
            }
            var padded = coefficient
            for _ in 0..<shift {
                padded *= 10
            }
            return .encode(sign: sign, exponent: Self.exponent.max, coefficient: padded)
        }
        if target < Int(Self.exponent.min) {
            let dropped = Decimal.Coefficient.dropping(
                Int(Self.exponent.min) - target,
                from: coefficient,
                sign: sign,
                rounding: Decimal.Context.format64.rounding
            )
            return .encode(sign: sign, exponent: Self.exponent.min, coefficient: dropped)
        }
        return .encode(sign: sign, exponent: Decimal.Exponent(rawValue: target), coefficient: coefficient)
    }

    func remainder(dividingBy divisor: Self, truncating: Bool) -> Self {
        guard !test.nan, !divisor.test.nan, !test.infinite, divisor.canonicalCoefficient != 0 else {
            return .nan
        }
        guard !divisor.test.infinite, canonicalCoefficient != 0 else {
            return self
        }
        let dividendExponent = Int(self.quantum)
        let divisorExponent = Int(divisor.quantum)
        let unit: Int
        let modulus: UInt128
        let doubled: UInt128
        if divisorExponent <= dividendExponent {
            unit = divisorExponent
            modulus = UInt128(divisor.canonicalCoefficient)
            doubled = modulus * 2
            var residue = UInt128(canonicalCoefficient) % doubled
            for _ in 0..<(dividendExponent - divisorExponent) {
                residue = residue * 10 % doubled
            }
            return Self.remainder(residue, modulus: modulus, unit: unit, sign: sign, truncating: truncating)
        }
        unit = dividendExponent
        let gap = divisorExponent - dividendExponent
        guard gap < 17 else {
            return self
        }
        var scaled = UInt128(divisor.canonicalCoefficient)
        for _ in 0..<gap {
            scaled *= 10
        }
        modulus = scaled
        doubled = modulus * 2
        return Self.remainder(
            UInt128(canonicalCoefficient) % doubled,
            modulus: modulus,
            unit: unit,
            sign: sign,
            truncating: truncating
        )
    }

    static func remainder(
        _ residue: UInt128,
        modulus: UInt128,
        unit: Int,
        sign: FloatingPointSign,
        truncating: Bool
    ) -> Self {
        let quotientIsOdd = residue >= modulus
        var magnitude = quotientIsOdd ? residue - modulus : residue
        var resultSign = sign
        if !truncating, magnitude * 2 > modulus || (magnitude * 2 == modulus && quotientIsOdd) {
            magnitude = modulus - magnitude
            resultSign = sign == .plus ? .minus : .plus
        }
        guard magnitude != 0 else {
            return .encode(sign: sign, exponent: Decimal.Exponent(rawValue: unit), coefficient: 0)
        }
        return .encode(sign: resultSign, exponent: Decimal.Exponent(rawValue: unit), coefficient: UInt64(magnitude))
    }
}

extension Decimal.Format64 {

    /// Rounds the exact value `coefficient × 10^exponent` into `context`; see `Decimal.Coefficient.fit`.
    static func fitted(
        sign: FloatingPointSign,
        coefficient: Decimal.Coefficient.Wide,
        exponent: Decimal.Exponent,
        sticky: Bool = false,
        context: Decimal.Context
    ) -> Decimal.Outcome<Self> {
        let (fit, status) = Decimal.Coefficient.fit(
            coefficient: coefficient,
            exponent: exponent,
            sign: sign,
            sticky: sticky,
            context: context
        )
        switch fit {
        case .infinite:
            return Decimal.Outcome(value: .infinity(sign: sign), status: status)

        case .finite(let coefficient, let exponent):
            return Decimal.Outcome(
                value: .encode(sign: sign, exponent: exponent, coefficient: UInt64(coefficient)),
                status: status
            )
        }
    }
}

extension Decimal.Format64: ExpressibleByIntegerLiteral {
    public init(integerLiteral value: Int64) {
        let sign: FloatingPointSign = value < 0 ? .minus : .plus
        let context = Decimal.Context.format64
        let (coefficient, exponent, _) = Decimal.Coefficient.round(
            coefficient: UInt128(value.magnitude),
            exponent: Decimal.Exponent(0),
            sign: sign,
            rounding: context.rounding,
            precision: context.precision
        )
        self = .encode(sign: sign, exponent: exponent, coefficient: coefficient)
    }
}

extension Decimal.Format64: AdditiveArithmetic {
    public static var zero: Self { .zero() }

    public static func + (lhs: Self, rhs: Self) -> Self {
        lhs.operation.add(rhs).value
    }

    public static func - (lhs: Self, rhs: Self) -> Self {
        lhs.operation.add(rhs.negated).value
    }
}

extension Decimal.Format64: Swift::Numeric {
    public typealias Magnitude = Self

    public var magnitude: Magnitude {
        sign == .minus ? negated : self
    }

    public init?<T: BinaryInteger>(exactly source: T) {
        guard let int64 = Int64(exactly: source) else {
            return nil
        }
        self.init(int64)
    }

    public static func * (lhs: Self, rhs: Self) -> Self {
        lhs.operation.multiply(rhs).value
    }

    public static func *= (lhs: inout Self, rhs: Self) {
        lhs = lhs * rhs
    }
}

extension Decimal.Format64: SignedNumeric {
    public mutating func negate() {
        self = negated
    }

    public static prefix func - (value: Self) -> Self {
        value.negated
    }
}

extension Decimal.Format64 {
    public static func / (lhs: Self, rhs: Self) -> Self {
        lhs.operation.divide(rhs).value
    }

    public static func /= (lhs: inout Self, rhs: Self) {
        lhs = lhs / rhs
    }
}

extension Decimal.Format64: Comparable {
    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.operation.compare(rhs) == .less
    }
}

extension Decimal.Format64 {

    public var text: Decimal.Text<Self> {
        Decimal.Text(self)
    }

    public static var text: Decimal.Text<Self>.Parse {
        Decimal.Text<Self>.Parse()
    }
}

extension Decimal.Format64 {
    public var operation: Decimal.Operation<Self> {
        Decimal.Operation(self)
    }
}
