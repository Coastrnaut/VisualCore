// CyclicProfileTravelTests — feature R03-G18-01 T-R03G1801-003 (contract
// specs/r03-g18-01-domain-rules-normalized-action-cont/contracts/wavefront-weaver-core.md, section "VisualCoreMath";
// research S1; FR-004). The shared travel index against the plain product and sum written here: every k in −13 … 13,
// d in −2 … 20 and o in −13 … 13; the overflow cases (nil) and the exact extremes; 1,000 triples in −10⁶ … 10⁶ from a
// fixed linear congruential sequence (seed 1); and the wrapped index read in the 12-step scale-8 cosine table against
// its literal entries. Explicit types and plain loops (CI type-check rule); short and fast.
import Testing
import VisualCoreMath

@Suite struct CyclicProfileTravelTests {
    /// The literal 12-step scale-8 cosine table (round(8 · cos(30° · m))).
    private static let literalTable: [Int] = [8, 7, 4, 0, -4, -7, -8, -7, -4, 0, 4, 7]

    /// The next value of the test's linear congruential sequence and a draw in 0 ..< bound from its high bits.
    private static func draw(_ state: inout UInt64, below bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 33) % UInt64(bound))
    }

    @Test func smallTriplesEqualThePlainProductAndSum() {
        var mismatches: Int = 0
        var checked: Int = 0
        for k in -13...13 {
            for d in -2...20 {
                for o in -13...13 {
                    let expected: Int = k * d + o
                    let actual: Int? = CyclicProfile.travelIndex(waveNumber: k, distance: d, offset: o)
                    if actual != expected { mismatches += 1 }
                    checked += 1
                }
            }
        }
        #expect(checked == 27 * 23 * 27)
        #expect(mismatches == 0)
    }

    @Test func overflowAnswersNilAndExtremesAreExact() {
        #expect(CyclicProfile.travelIndex(waveNumber: Int.max, distance: 2, offset: 0) == nil)
        #expect(CyclicProfile.travelIndex(waveNumber: 2, distance: Int.max, offset: 0) == nil)
        #expect(CyclicProfile.travelIndex(waveNumber: Int.min, distance: 2, offset: 0) == nil)
        #expect(CyclicProfile.travelIndex(waveNumber: 1, distance: Int.max, offset: 1) == nil)
        #expect(CyclicProfile.travelIndex(waveNumber: 1, distance: Int.min, offset: -1) == nil)
        #expect(CyclicProfile.travelIndex(waveNumber: 1, distance: Int.max, offset: 0) == Int.max)
        #expect(CyclicProfile.travelIndex(waveNumber: 1, distance: Int.min, offset: 0) == Int.min)
    }

    @Test func randomTriplesMatchThePlainProductAndSum() {
        var state: UInt64 = 1
        var mismatches: Int = 0
        for _ in 0..<1_000 {
            let k: Int = Self.draw(&state, below: 2_000_001) - 1_000_000
            let d: Int = Self.draw(&state, below: 2_000_001) - 1_000_000
            let o: Int = Self.draw(&state, below: 2_000_001) - 1_000_000
            let expected: Int = k * d + o
            if CyclicProfile.travelIndex(waveNumber: k, distance: d, offset: o) != expected { mismatches += 1 }
        }
        #expect(mismatches == 0)
    }

    @Test func wrappedIndexReadsTheLiteralCosineTable() throws {
        let table: [Int] = try #require(CyclicProfile.cosineTable(steps: 12, scale: 8))
        #expect(table == Self.literalTable)
        var mismatches: Int = 0
        for k in -13...13 {
            for d in -2...20 {
                for o in -13...13 {
                    guard let index = CyclicProfile.travelIndex(waveNumber: k, distance: d, offset: o) else {
                        mismatches += 1
                        continue
                    }
                    let wrapped: Int = RingTurns.wrapped(index, count: 12)
                    let plain: Int = ((k * d + o) % 12 + 12) % 12
                    if wrapped != plain || table[wrapped] != Self.literalTable[plain] { mismatches += 1 }
                }
            }
        }
        #expect(mismatches == 0)
    }
}
