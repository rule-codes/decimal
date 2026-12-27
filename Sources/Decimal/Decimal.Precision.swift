extension Decimal {

    public struct Precision: Sendable, Hashable {

        public let rawValue: Int

        private init(digits: Int) {
            self.rawValue = digits
        }
    }
}

extension Decimal.Precision {

    public init?(rawValue: Int) {
        guard rawValue >= 1, rawValue <= 34 else {
            return nil
        }
        self.init(digits: rawValue)
    }
}

extension Decimal.Precision {

    public static let format32 = Self(digits: 7)

    public static let format64 = Self(digits: 16)

    public static let format128 = Self(digits: 34)
}

extension Decimal.Precision: Swift::Comparable {

    @inlinable
    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
