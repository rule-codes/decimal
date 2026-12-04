extension Decimal {

    public protocol Layout: Sendable, Hashable {

        static var precision: Precision { get }

        /// The least and greatest quantum exponent of the format.
        static var exponent: Exponent.Bounds { get }

        static var bias: Int { get }

        var classification: Class { get }

        var sign: FloatingPointSign { get }
    }
}
