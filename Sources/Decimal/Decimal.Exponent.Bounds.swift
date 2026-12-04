extension Decimal.Exponent {

    /// The least and greatest exponent a format or a context admits.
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
