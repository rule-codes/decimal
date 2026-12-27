extension Decimal.Text.Reader {

    enum Number<Coefficient> {
        case infinite
        case nan
        case zero
        case finite(coefficient: Coefficient, exponent: Decimal.Exponent)
    }
}
