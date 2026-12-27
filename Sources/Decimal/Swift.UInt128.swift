extension Swift::UInt128: Decimal.Coefficient.Magnitude {

    var tenth: (quotient: Self, remainder: Self) {
        let (highQuotient, highRemainder) = UInt64(truncatingIfNeeded: self >> 64).tenth
        let (lowQuotient, lowRemainder) = UInt64(truncatingIfNeeded: self).tenth
        let (carry, remainder) = (highRemainder &* 6 &+ lowRemainder).tenth
        let low = highRemainder &* (UInt64.max / 10) &+ lowQuotient &+ carry
        return (Self(highQuotient) << 64 | Self(low), Self(remainder))
    }
}
