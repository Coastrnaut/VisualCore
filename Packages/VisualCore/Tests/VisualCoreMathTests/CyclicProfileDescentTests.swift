// CyclicProfileDescentTests — feature R03-G14-01 T-R03G1401-004 (contract
// specs/r03-g14-01-domain-rules-normalized-action-cont/contracts/surface-sonata-core.md, section
// "VisualCoreMath.CyclicProfile.descent and CyclicDescent"). The shared steepest strict descent against a brute-force
// walk written here by drops (value minus neighbour, its own non-negative remainder, not `RingTurns`): fixed profiles
// for each rule (rest, one lower neighbour, the lower of two, equal drops teeter, wrapping past 0 and n − 1, extreme
// values); Surface Sonata's two fixture membranes; 300 profiles of 3 … 48 values in 0 … 5 (so ties occur) from a fixed
// linear congruential sequence (seed 1) at every start; and the nil cases. Explicit types and plain loops (CI
// type-check rule); short and fast.
import Testing
import VisualCoreMath

@Suite struct CyclicProfileDescentTests {
    /// The next value of the test's linear congruential sequence and a draw in 0 ..< bound from its high bits.
    private static func draw(_ state: inout UInt64, below bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 33) % UInt64(bound))
    }

    /// Reference walk by drops: rest when neither drop is positive, teeter on equal positive drops, else move to the
    /// side with the larger drop (left when dl > dr). Plain subtraction (inputs small).
    private static func bruteForce(_ values: [Int], from start: Int) -> (path: [Int], teeters: Bool) {
        let n: Int = values.count
        var x: Int = start
        var path: [Int] = [start]
        while true {
            let left: Int = ((x - 1) % n + n) % n
            let right: Int = (x + 1) % n
            let dl: Int = values[x] - values[left]
            let dr: Int = values[x] - values[right]
            if dl <= 0 && dr <= 0 { return (path: path, teeters: false) }
            if dl > 0 && dr > 0 && dl == dr { return (path: path, teeters: true) }
            x = dl > dr ? left : right
            path.append(x)
        }
    }

    /// Checks one descent against the expected path and teeter flag, and that its rest is the path's last entry.
    private static func check(_ values: [Int], from start: Int, path: [Int], teeters: Bool) {
        let result: CyclicDescent? = CyclicProfile.descent(values, from: start)
        #expect(result?.path == path, "\(values) from \(start)")
        #expect(result?.teeters == teeters, "\(values) from \(start)")
        #expect(result?.rest == path.last, "\(values) from \(start)")
    }

    @Test func flatOrHigherNeighboursRestAtOnce() {
        for start in 0..<4 {
            Self.check([5, 5, 5, 5], from: start, path: [start], teeters: false)
        }
        Self.check([3, 1, 3], from: 1, path: [1], teeters: false)
        Self.check([4, 1, 1, 6], from: 1, path: [1], teeters: false)
    }

    @Test func oneLowerNeighbourIsTaken() {
        Self.check([5, 5, 4, 9, 9], from: 1, path: [1, 2], teeters: false)
        Self.check([9, 3, 4, 6, 6, 9], from: 3, path: [3, 2, 1], teeters: false)
        Self.check([2, 8, 6, 7], from: 1, path: [1, 0], teeters: false)
    }

    @Test func twoLowerNeighboursTakeTheLower() {
        Self.check([9, 2, 7, 5, 9, 9], from: 2, path: [2, 1], teeters: false)
        Self.check([9, 5, 7, 2, 9, 9], from: 2, path: [2, 3], teeters: false)
    }

    @Test func equalDropsTeeter() {
        Self.check([1, 5, 1, 8], from: 1, path: [1], teeters: true)
        Self.check([3, 0, 7, 0], from: 2, path: [2], teeters: true)
        Self.check([3, 0, 7, 0], from: 0, path: [0], teeters: true)
    }

    @Test func descentWrapsPastBothEnds() {
        Self.check([1, 5, 9, 9, 9, 0], from: 1, path: [1, 0, 5], teeters: false)
        Self.check([0, 9, 9, 9, 3, 1], from: 4, path: [4, 5, 0], teeters: false)
    }

    @Test func extremeValuesAreComparedWithoutOverflow() {
        Self.check([Int.min, Int.max, Int.min, 0], from: 1, path: [1], teeters: true)
        Self.check([Int.min, Int.max, Int.min, 0], from: 3, path: [3], teeters: true)
        Self.check([Int.min, Int.max, Int.min + 1], from: 1, path: [1, 0], teeters: false)
        Self.check([Int.max, Int.min, Int.max - 1], from: 0, path: [0, 1], teeters: false)
    }

    @Test func surfaceSonataFixtureMembranes() {
        let rolling: [Int] = [-42, -20, -14, -24, -28, -4, 42, 76, 70, 24, -28, -52, -42, -20, -14, -24, -28, -4, 42,
                              76, 70, 24, -28, -52]
        Self.check(rolling, from: 2, path: [2, 3, 4], teeters: false)
        let ridge: [Int] = [32, 100, 128, 100, 32, -44, -96, -100, -64, -12, 32, 44, 32, 12, 0, 12, 32, 44, 32, -12,
                            -64, -100, -96, -44]
        Self.check(ridge, from: 2, path: [2], teeters: true)
    }

    @Test func randomProfilesMatchTheBruteForceWalk() {
        var state: UInt64 = 1
        for round in 0..<300 {
            let n: Int = 3 + Self.draw(&state, below: 46)
            var values: [Int] = []
            for _ in 0..<n {
                values.append(Self.draw(&state, below: 6))
            }
            for start in 0..<n {
                let expected: (path: [Int], teeters: Bool) = Self.bruteForce(values, from: start)
                let result: CyclicDescent? = CyclicProfile.descent(values, from: start)
                #expect(result?.path == expected.path, "round \(round) start \(start)")
                #expect(result?.teeters == expected.teeters, "round \(round) start \(start)")
                guard let descent: CyclicDescent = result else { continue }
                #expect(descent.path.first == start)
                #expect(descent.path.count <= n)
                #expect(descent.rest == descent.path.last)
                if descent.teeters { #expect(descent.path.count == 1, "a teeter only happens at the start") }
                for step in 1..<descent.path.count {
                    #expect(values[descent.path[step]] < values[descent.path[step - 1]], "round \(round)")
                }
            }
        }
    }

    @Test func shortProfilesAndOutsideStartsGiveNil() {
        #expect(CyclicProfile.descent([], from: 0) == nil)
        #expect(CyclicProfile.descent([4], from: 0) == nil)
        #expect(CyclicProfile.descent([4, 1], from: 0) == nil)
        let values: [Int] = [4, 1, 3]
        #expect(CyclicProfile.descent(values, from: -1) == nil)
        #expect(CyclicProfile.descent(values, from: 3) == nil)
        #expect(CyclicProfile.descent(values, from: Int.min) == nil)
        #expect(CyclicProfile.descent(values, from: Int.max) == nil)
        #expect(CyclicProfile.descent(values, from: 0) != nil)
    }
}
