import Decimal
import Decimal_Test_Support
import Testing

private struct Crooked: Decimal.Layout {
    static var precision: Decimal.Precision { .format32 }

    static var exponent: Decimal.Exponent.Bounds { Decimal.Exponent.Bounds(min: -101, max: 91) }

    static var bias: Int { 101 }

    var classification: Decimal.Class { .quiet }

    var sign: FloatingPointSign { .plus }
}

@Suite
struct `Decimal.Laws Tests` {
    @Test
    func `the interchange formats satisfy the laws`() {
        #expect(Decimal.Laws.interchange(Decimal.Format32.self))
        #expect(Decimal.Laws.interchange(Decimal.Format64.self))
        #expect(Decimal.Laws.interchange(Decimal.Format128.self))
        #expect(Decimal.Laws.classification([Decimal.Format32.nan, .infinity, .zero, -1]))
    }

    @Test
    func `a layout whose bounds and classes disagree breaks the laws`() {
        #expect(!Decimal.Laws.interchange(Crooked.self))
        #expect(!Decimal.Laws.classification([Crooked()]))
    }
}
