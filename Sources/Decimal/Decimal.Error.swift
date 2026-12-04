extension Decimal {

    /// Why a text could not be read as a decimal.
    public enum Error: Swift::Error, Sendable, Hashable {

        case empty

        case syntax(offset: Int)

        case high

        case low
    }
}
