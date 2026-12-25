// UniformArrayPaddingTests — R03-G10-05 T-R03G1005-003 (research D0): the padded uniform array has exactly the
// requested size, keeps finite values bit-exact, zero-fills, cuts and turns non-finite values into 0.
import Testing
import VisualCoreShaderSource

@Test func paddingZeroFills() {
    #expect(UniformArrayPadding.padded([1.5, -2], count: 4) == [1.5, -2, 0, 0])
}

@Test func paddingCuts() {
    #expect(UniformArrayPadding.padded([1, 2, 3, 4], count: 2) == [1, 2])
}

@Test func emptyForZeroOrNegativeCount() {
    #expect(UniformArrayPadding.padded([1, 2], count: 0).isEmpty)
    #expect(UniformArrayPadding.padded([1, 2], count: -3).isEmpty)
}

@Test func nonFiniteBecomesZero() {
    #expect(UniformArrayPadding.padded([.nan, .infinity, -.infinity, 7], count: 4) == [0, 0, 0, 7])
}

@Test func finiteValuesAreBitExact() {
    let values: [Float] = [0.1, Float.leastNonzeroMagnitude, -0.0, Float.greatestFiniteMagnitude]
    let padded: [Float] = UniformArrayPadding.padded(values, count: 4)
    for slot in 0..<4 { #expect(padded[slot].bitPattern == values[slot].bitPattern) }
}
