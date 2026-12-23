// GridPointDistanceTests — feature R03-G15-01 T-R03G1501-004 (contract
// specs/r03-g15-01-domain-rules-normalized-action-cont/contracts/interference-orchard-core.md, section
// "VisualCoreMath"; research S2). The shared Manhattan distance against |Δx| + |Δy| + |Δz| computed here: the
// fixture's 12 emitter-spot pairs, 300 pairs in −10⁶ … 10⁶ from a fixed linear congruential sequence (seed 1) with
// symmetry, zero exactly for equal points and the triangle inequality, and the overflow cases that give nil.
// Explicit types and plain loops (CI type-check rule); short and fast.
import Testing
import VisualCoreMath

@Suite struct GridPointDistanceTests {
    /// The next value of the test's linear congruential sequence and a draw in 0 ..< bound from its high bits.
    private static func draw(_ state: inout UInt64, below bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 33) % UInt64(bound))
    }

    /// Reference distance: plain |Δx| + |Δy| + |Δz| (inputs small).
    private static func reference(_ a: GridPoint, _ b: GridPoint) -> Int {
        abs(a.x - b.x) + abs(a.y - b.y) + abs(a.z - b.z)
    }

    /// A point with each coordinate drawn in −10⁶ … 10⁶.
    private static func point(_ state: inout UInt64) -> GridPoint {
        let x: Int = Self.draw(&state, below: 2_000_001) - 1_000_000
        let y: Int = Self.draw(&state, below: 2_000_001) - 1_000_000
        let z: Int = Self.draw(&state, below: 2_000_001) - 1_000_000
        return GridPoint(x: x, y: y, z: z)
    }

    @Test func fixtureEmitterSpotPairsMatch() {
        let emitters: [GridPoint] = [GridPoint(x: 5, y: 0, z: 0), GridPoint(x: 4, y: 3, z: 0),
                                     GridPoint(x: 1, y: 2, z: 0)]
        let spots: [GridPoint] = [GridPoint(x: 0, y: 0, z: 0), GridPoint(x: 2, y: 0, z: 0),
                                  GridPoint(x: 4, y: 5, z: 0), GridPoint(x: 3, y: 0, z: 0)]
        let expected: [Int] = [5, 7, 3, 3, 5, 3, 6, 2, 6, 2, 4, 4]
        var index: Int = 0
        for spot in spots {
            for emitter in emitters {
                #expect(spot.manhattanDistance(to: emitter) == expected[index], "pair \(index)")
                #expect(Self.reference(spot, emitter) == expected[index], "reference \(index)")
                index += 1
            }
        }
    }

    @Test func randomPairsMatchTheReferenceAndAreAMetric() {
        var state: UInt64 = 1
        var previous: GridPoint = GridPoint(x: 0, y: 0, z: 0)
        for round in 0..<300 {
            let a: GridPoint = Self.point(&state)
            let b: GridPoint = Self.point(&state)
            let ab: Int? = a.manhattanDistance(to: b)
            #expect(ab == Self.reference(a, b), "round \(round)")
            #expect(ab == b.manhattanDistance(to: a), "symmetric \(round)")
            #expect((ab == 0) == (a == b), "zero \(round)")
            #expect(a.manhattanDistance(to: a) == 0, "self \(round)")
            let viaPrevious: Int = Self.reference(a, previous) + Self.reference(previous, b)
            #expect((ab ?? Int.max) <= viaPrevious, "triangle \(round)")
            previous = a
        }
        let p: GridPoint = GridPoint(x: 3, y: -4, z: 5)
        #expect(p.manhattanDistance(to: GridPoint(x: 3, y: -4, z: 5)) == 0)
        #expect(p.manhattanDistance(to: GridPoint(x: 3, y: -4, z: 6)) == 1)
    }

    @Test func overflowGivesNil() {
        let low: GridPoint = GridPoint(x: Int.min, y: 0, z: 0)
        let high: GridPoint = GridPoint(x: Int.max, y: 0, z: 0)
        #expect(low.manhattanDistance(to: high) == nil)
        #expect(high.manhattanDistance(to: low) == nil)
        #expect(GridPoint(x: 0, y: Int.min, z: 0).manhattanDistance(to: GridPoint(x: 0, y: 0, z: 0)) == nil)
        #expect(GridPoint(x: 0, y: 0, z: -1).manhattanDistance(to: GridPoint(x: 0, y: 0, z: Int.max)) == nil)
        let half: Int = Int.max / 2 + 1
        #expect(GridPoint(x: half, y: half, z: 0).manhattanDistance(to: GridPoint(x: 0, y: 0, z: 0)) == nil)
        #expect(GridPoint(x: Int.max, y: 0, z: 0).manhattanDistance(to: GridPoint(x: 0, y: 0, z: 0)) == Int.max)
        #expect(GridPoint(x: Int.min, y: 0, z: 0).manhattanDistance(to: GridPoint(x: -1, y: 0, z: 0)) == Int.max)
    }
}
