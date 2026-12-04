extension Decimal {

    /// Whether a NaN is quiet or signals an invalid operation when used.
    public enum Signal: Sendable, Hashable {

        case quiet

        case signaling
    }
}
