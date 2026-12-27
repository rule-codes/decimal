extension Decimal {

    public struct Exponent: Sendable, Hashable {

        public var rawValue: Int32

        @inlinable
        public init(rawValue: Int32) {
            self.rawValue = rawValue
        }
    }
}

extension Decimal.Exponent {

    @inlinable
    internal init(clamping value: Int) {
        self.init(rawValue: Int32(clamping: value))
    }
}

extension Decimal.Exponent {

    @inlinable
    internal static func + (lhs: Self, rhs: Self) -> Self {
        Self(clamping: Int(lhs.rawValue) + Int(rhs.rawValue))
    }

    @inlinable
    internal static func - (lhs: Self, rhs: Self) -> Self {
        Self(clamping: Int(lhs.rawValue) - Int(rhs.rawValue))
    }

    @inlinable
    internal static func += (lhs: inout Self, rhs: Self) {
        lhs = lhs + rhs
    }

    @inlinable
    internal static func -= (lhs: inout Self, rhs: Self) {
        lhs = lhs - rhs
    }
}

extension Decimal.Exponent.Format32 {

    public static let max: Decimal.Exponent = 90

    public static let min: Decimal.Exponent = -101

    public static let bias: Int = 101

    public static let scientific = Decimal.Exponent.Bounds(min: -95, max: 96)
}

extension Decimal.Exponent.Format64 {

    public static let max: Decimal.Exponent = 369

    public static let min: Decimal.Exponent = -398

    public static let bias: Int = 398

    public static let scientific = Decimal.Exponent.Bounds(min: -383, max: 384)
}

extension Decimal.Exponent.Format128 {

    public static let max: Decimal.Exponent = 6111

    public static let min: Decimal.Exponent = -6176

    public static let bias: Int = 6176

    public static let scientific = Decimal.Exponent.Bounds(min: -6143, max: 6144)
}

extension Decimal.Exponent: Swift::Comparable {

    @inlinable
    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

extension Decimal.Exponent: Swift::ExpressibleByIntegerLiteral {

    @inlinable
    public init(integerLiteral value: Int32) {
        self.rawValue = value
    }
}
