extension Decimal {

    /// How a decimal is written as text: plain digits, or scientific or engineering notation.
    public enum Notation: Sendable, Hashable {

        case plain

        case scientific

        case engineering
    }
}
