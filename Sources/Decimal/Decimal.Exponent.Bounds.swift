extension Decimal.Exponent {

    public struct Bounds: Sendable, Hashable {

        public var min: Decimal.Exponent

        public var max: Decimal.Exponent

        @inlinable
        public init(min: Decimal.Exponent, max: Decimal.Exponent) {
            self.min = min
            self.max = max
        }
    }
}
