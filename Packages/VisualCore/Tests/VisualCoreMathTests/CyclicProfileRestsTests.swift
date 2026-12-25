// CyclicProfileRestsTests — feature R03-G14-03 T-R03G1403-004 (contract
// specs/r03-g14-03-procedural-level-compiler-and-autho/contracts/shared-steps.md, section "CyclicProfile+Rests.swift").
// The shared rest map against `CyclicProfile.descent` on every index of 200 rings of 3 … 24 values in −20 … 20 drawn
// from a fixed linear congruential sequence (seed 0x5EED1403; VisualCoreMathTests depends on VisualCoreMath only, so
// `SeededRandom` from VisualCoreSimulation is not importable here); a flat ring; a single symmetric crest that
// teeters; the empty map for 0, 1 and 2 values; and a hand-worked 24-value ring with every entry derived from the
// descent rules. Explicit types and plain loops (CI type-check rule); short and fast.
import Testing
import VisualCoreMath

@Suite struct CyclicProfileRestsTests {
    /// The next value of the test's linear congruential sequence and a draw in 0 ..< bound from its high bits.
    private static func draw(_ state: inout UInt64, below bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 33) % UInt64(bound))
    }

    @Test func randomRingsMatchDescentAtEveryIndex() {
        var state: UInt64 = 0x5EED1403
        for round in 0..<200 {
            let n: Int = 3 + Self.draw(&state, below: 22)
            var values: [Int] = []
            for _ in 0..<n {
                values.append(Self.draw(&state, below: 41) - 20)
            }
            let rests: [Int?] = CyclicProfile.rests(values)
            #expect(rests.count == n, "round \(round)")
            guard rests.count == n else { continue }
            for start in 0..<n {
                let walk: CyclicDescent? = CyclicProfile.descent(values, from: start)
                let expected: Int? = (walk?.teeters ?? true) ? nil : walk?.rest
                #expect(rests[start] == expected, "round \(round) start \(start) values \(values)")
                if let rest: Int = rests[start] {
                    #expect(rest >= 0 && rest < n, "round \(round) start \(start)")
                    #expect(values[rest] <= values[start], "round \(round) start \(start)")
                }
            }
        }
    }

    @Test func flatRingRestsOnItselfEverywhere() {
        for n in 3...24 {
            let values: [Int] = Array(repeating: 7, count: n)
            let rests: [Int?] = CyclicProfile.rests(values)
            #expect(rests.count == n)
            for index in 0..<n {
                #expect(rests[index] == index, "n \(n) index \(index)")
            }
        }
    }

    @Test func singleSymmetricCrestTeeters() {
        // Crest at 2 (value 9) with both neighbours 5: equal drops, so it teeters. Every other index rolls to the
        // single pit at 5 (value 0) or rests there.
        let values: [Int] = [3, 5, 9, 5, 3, 0, 1]
        let expected: [Int?] = [5, 5, nil, 5, 5, 5, 5]
        #expect(CyclicProfile.rests(values) == expected)
        let tiny: [Int] = [0, 4, 0]
        let tinyExpected: [Int?] = [0, nil, 2]
        #expect(CyclicProfile.rests(tiny) == tinyExpected)
    }

    @Test func fewerThanThreeValuesGiveTheEmptyMap() {
        #expect(CyclicProfile.rests([]).isEmpty)
        #expect(CyclicProfile.rests([4]).isEmpty)
        #expect(CyclicProfile.rests([4, 1]).isEmpty)
        #expect(CyclicProfile.rests([Int.min, Int.max, Int.min]).count == 3)
    }

    @Test func handWorkedTwentyFourValueRing() {
        // Index:  0  1  2  3  4  5  6  7  8  9 10 11 12 13 14 15 16 17 18  19 20 21 22  23
        // Value:  0  3  6  9  6  3  0  2  4  2  1  5  8  5  9  7  7  4 10  10  1  2  1  -1
        // Worked by the descent rules (neighbours i ± 1 wrapped; rest when neither is strictly lower; teeter when
        // both are lower by the same amount; else move to the lower, or the only lower, neighbour):
        //   0 → 23 (−1 < 3), and 23 rests (neighbours 1 and 0 are higher): rest 23; 1 → 0 → 23; 2 → 1 → 0 → 23.
        //   3 (9, neighbours 6 and 6): teeters, nil.  4 → 5 → 6, and 6 (0; neighbours 3, 2) rests: 6.  5 → 6; 7 → 6.
        //   8 (4, neighbours 2 and 2): teeters, nil.  9 → 10 (1 < 2), and 10 (1; neighbours 2, 5) rests: 10; 11 → 10.
        //   12 (8, neighbours 5 and 5): teeters, nil.  13 (5; neighbours 8, 9) is a pit: 13; 14 → 13 (5 < 7).
        //   15 (7; neighbours 9, 7) rests on the plateau edge: 15.  16 → 17 (4 < 7), 17 (4; neighbours 7, 10) rests.
        //   18 → 17 (4 < 10): 17.  19 → 20 (1 < 10), 20 (1; neighbours 10, 2) rests: 20.
        //   21 (2, neighbours 1 and 1): teeters, nil.  22 → 23 (−1 < 2): 23.  23 rests: 23.
        let values: [Int] = [0, 3, 6, 9, 6, 3, 0, 2, 4, 2, 1, 5, 8, 5, 9, 7, 7, 4, 10, 10, 1, 2, 1, -1]
        let expected: [Int?] = [23, 23, 23, nil, 6, 6, 6, 6, nil, 10, 10, 10, nil, 13, 13, 15, 17, 17, 17, 20, 20,
                                nil, 23, 23]
        #expect(values.count == 24)
        #expect(CyclicProfile.rests(values) == expected)
    }

    @Test func countEqualsValueCountFromThreeUp() {
        for n in 3...48 {
            var values: [Int] = []
            for index in 0..<n {
                values.append((index * 7) % 5)
            }
            #expect(CyclicProfile.rests(values).count == n, "n \(n)")
        }
    }
}
