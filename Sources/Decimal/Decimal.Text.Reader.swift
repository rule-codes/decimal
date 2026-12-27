extension Decimal.Text {

    struct Reader: ~Escapable {
        private let bytes: Span<UInt8>
        private var index = 0

        @_lifetime(copy bytes)
        init(_ bytes: Span<UInt8>) {
            self.bytes = bytes
        }
    }
}

extension Decimal.Text.Reader {

    private var next: UInt8? {
        index < bytes.count ? bytes[index] : nil
    }

    private var digit: UInt8? {
        guard let next else {
            return nil
        }
        let digit = next &- UInt8(ascii: "0")
        return digit <= 9 ? digit : nil
    }

    @_lifetime(self: copy self)
    private mutating func skip() {
        if index < bytes.count { index += 1 }
    }

    @_lifetime(self: copy self)
    mutating func sign() -> FloatingPointSign {
        switch next {
        case UInt8(ascii: "-"):
            skip()
            return .minus

        case UInt8(ascii: "+"):
            skip()
            return .plus

        default: return .plus
        }
    }

    @_lifetime(self: copy self)
    private mutating func skip(_ word: String) -> Bool {
        let start = index
        for letter in word.utf8 {
            guard let next, next | 0x20 == letter else {
                index = start
                return false
            }
            skip()
        }
        return true
    }

    @_lifetime(self: copy self)
    mutating func number<Coefficient: Decimal.Coefficient.Magnitude>(
        _: Coefficient.Type,
        sign: FloatingPointSign,
        context: Decimal.Context
    ) throws(Decimal.Error) -> Number<Coefficient> {
        guard !bytes.isEmpty else {
            throw .empty
        }
        if let next, next >= UInt8(ascii: "A"), let special = try special(Coefficient.self) {
            return special
        }

        let ceiling = Coefficient.max.tenth.quotient
        var coefficient: Coefficient = 0
        var exponent = 0
        var hasDigits = false
        var isFraction = false
        var sticky = false
        while true {
            if let digit {
                hasDigits = true
                if coefficient < ceiling {
                    coefficient = coefficient &* 10 &+ Coefficient(truncatingIfNeeded: digit)
                    if isFraction { exponent &-= 1 }
                } else {
                    sticky = sticky || digit != 0
                    if !isFraction { exponent &+= 1 }
                }
            } else if next == UInt8(ascii: "."), !isFraction {
                isFraction = true
            } else {
                break
            }
            skip()
        }
        guard hasDigits, next != UInt8(ascii: ".") else {
            throw .syntax(offset: index)
        }
        if next == UInt8(ascii: "E") || next == UInt8(ascii: "e") {
            skip()
            exponent &+= try power()
        }
        guard next == nil else {
            throw .syntax(offset: index)
        }

        let rounded = Decimal.Coefficient.round(
            coefficient: coefficient,
            exponent: Decimal.Exponent(clamping: exponent),
            sign: sign,
            rounding: context.rounding,
            precision: context.precision,
            sticky: sticky
        )
        if rounded.exponent > context.exponent.max {
            guard
                let padded = Decimal.Coefficient.padded(
                    rounded.coefficient,
                    byPowerOf10: Int(rounded.exponent) - Int(context.exponent.max),
                    precision: context.precision
                )
            else {
                throw .high
            }
            return .finite(coefficient: padded, exponent: context.exponent.max)
        }
        if rounded.exponent < context.exponent.min {
            throw .low
        }
        return rounded.coefficient == 0 ? .zero : .finite(coefficient: rounded.coefficient, exponent: rounded.exponent)
    }

    @_lifetime(self: copy self)
    private mutating func special<Coefficient>(_: Coefficient.Type) throws(Decimal.Error) -> Number<Coefficient>? {
        if skip("nan") {
            guard next == nil else {
                throw .syntax(offset: index)
            }
            return .nan
        }
        let start = index
        guard skip("inf") else {
            return nil
        }
        guard next == nil || (skip("inity") && next == nil) else {
            throw .syntax(offset: start)
        }
        return .infinite
    }

    @_lifetime(self: copy self)
    private mutating func power() throws(Decimal.Error) -> Int {
        let sign = sign()
        var value = 0
        var hasDigits = false
        var isTooLarge = false
        while let digit {
            hasDigits = true
            if value < 1_000_000_000 {
                value = value &* 10 &+ Int(digit)
            } else {
                isTooLarge = true
            }
            skip()
        }
        guard hasDigits else {
            throw .syntax(offset: index)
        }
        if isTooLarge {
            throw sign == .minus ? .low : .high
        }
        return sign == .minus ? 0 &- value : value
    }
}
