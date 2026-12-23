// BodyContactTests — feature R03-G19-01 T-R03G1901-003 (FR-R03G1901-005; research S1).
// The shared contact test between bodies on integer positions: no contact for distinct positions, a shared position
// (swapped false), a swap (swapped true) only with a previous list of the same count, pairs in order (0, 1) before
// (0, 2) before (1, 2), at one pair the shared test before the swap, and 1,000 position pairs from a linear
// congruential sequence (seed 1) against a plain scan written here. Explicit types, plain loops.
import Foundation
import Testing
@testable import VisualCoreMath

@Suite struct BodyContactTests {
    /// A 64-bit linear congruential sequence (Knuth's MMIX constants), seeded with 1 in these tests.
    private struct LCG {
        var state: UInt64
        mutating func next(below bound: Int) -> Int {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Int((state >> 33) % UInt64(bound))
        }
    }

    /// The plain scan: every pair (i, j) with i < j listed first, then the first that shares a position or swapped.
    private static func plainFirst(previous: [Int]?, current: [Int]) -> BodyContact? {
        var pairs: [(Int, Int)] = []
        for i in 0..<current.count {
            for j in 0..<current.count where j > i { pairs.append((i, j)) }
        }
        var sameCount: Bool = false
        if let previous { sameCount = previous.count == current.count }
        for pair in pairs {
            let i: Int = pair.0
            let j: Int = pair.1
            if current[i] == current[j] { return BodyContact(first: i, second: j, swapped: false) }
            if sameCount, let previous {
                let crossedForward: Bool = previous[i] == current[j]
                let crossedBack: Bool = previous[j] == current[i]
                if crossedForward && crossedBack { return BodyContact(first: i, second: j, swapped: true) }
            }
        }
        return nil
    }

    @Test func distinctPositionsHaveNoContact() {
        #expect(BodyContact.first(previous: nil, current: [0, 1, 2, 3]) == nil)
        #expect(BodyContact.first(previous: [0, 1, 2, 3], current: [1, 2, 3, 4]) == nil)
        #expect(BodyContact.first(previous: [5, 9], current: [6, 8]) == nil)
    }

    @Test func emptyAndSingleBodyListsHaveNoContact() {
        #expect(BodyContact.first(previous: nil, current: []) == nil)
        #expect(BodyContact.first(previous: [], current: []) == nil)
        #expect(BodyContact.first(previous: nil, current: [4]) == nil)
        #expect(BodyContact.first(previous: [3], current: [4]) == nil)
    }

    @Test func sharedPositionIsNotSwapped() {
        let contact: BodyContact? = BodyContact.first(previous: nil, current: [3, 7, 3])
        #expect(contact == BodyContact(first: 0, second: 2, swapped: false))
    }

    @Test func swapNeedsPreviousOfTheSameCount() {
        let swapped: BodyContact? = BodyContact.first(previous: [4, 5], current: [5, 4])
        #expect(swapped == BodyContact(first: 0, second: 1, swapped: true))
        #expect(BodyContact.first(previous: nil, current: [5, 4]) == nil)
        #expect(BodyContact.first(previous: [4, 5, 9], current: [5, 4]) == nil)
        #expect(BodyContact.first(previous: [4], current: [5, 4]) == nil)
    }

    @Test func pairsAreScannedInOrder() {
        // (0, 1) before (0, 2): both share.
        let first: BodyContact? = BodyContact.first(previous: nil, current: [2, 2, 2])
        #expect(first == BodyContact(first: 0, second: 1, swapped: false))
        // (0, 2) before (1, 2): body 0 shares with 2 and body 1 swapped with 2.
        let second: BodyContact? = BodyContact.first(previous: [6, 6, 2], current: [6, 2, 6])
        #expect(second == BodyContact(first: 0, second: 2, swapped: false))
        // (0, 1) swap before (0, 2) shared.
        let third: BodyContact? = BodyContact.first(previous: [1, 0, 8], current: [0, 1, 0])
        #expect(third == BodyContact(first: 0, second: 1, swapped: true))
        // Only (1, 2) touches.
        let last: BodyContact? = BodyContact.first(previous: nil, current: [0, 5, 5])
        #expect(last == BodyContact(first: 1, second: 2, swapped: false))
    }

    @Test func sharedTestComesBeforeSwapAtOnePair() {
        // Positions [3, 3] after [3, 3]: the pair both shares and (trivially) exchanged; shared wins.
        let contact: BodyContact? = BodyContact.first(previous: [3, 3], current: [3, 3])
        #expect(contact == BodyContact(first: 0, second: 1, swapped: false))
    }

    @Test func codingRoundTrips() throws {
        let contact: BodyContact = BodyContact(first: 1, second: 3, swapped: true)
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data: Data = try encoder.encode(contact)
        let text: String = String(decoding: data, as: UTF8.self)
        #expect(text == #"{"first":1,"second":3,"swapped":true}"#)
        let decoded: BodyContact = try JSONDecoder().decode(BodyContact.self, from: data)
        #expect(decoded == contact)
    }

    @Test func randomPositionsAgreeWithThePlainScan() {
        var lcg: LCG = LCG(state: 1)
        var none: Int = 0
        var shared: Int = 0
        var swaps: Int = 0
        for round in 0..<1_000 {
            let count: Int = lcg.next(below: 5)
            var current: [Int] = []
            for _ in 0..<count { current.append(lcg.next(below: 8)) }
            let shape: Int = lcg.next(below: 4)
            var previous: [Int]? = nil
            if shape >= 1 {
                let previousCount: Int = shape == 1 ? lcg.next(below: 5) : count
                var list: [Int] = []
                for _ in 0..<previousCount { list.append(lcg.next(below: 8)) }
                // Shape 3: make a swap likely by exchanging two current positions into the previous list.
                if shape == 3 && count >= 2 {
                    let i: Int = lcg.next(below: count)
                    let j: Int = lcg.next(below: count)
                    list[i] = current[j]
                    list[j] = current[i]
                }
                previous = list
            }
            let actual: BodyContact? = BodyContact.first(previous: previous, current: current)
            let expected: BodyContact? = Self.plainFirst(previous: previous, current: current)
            #expect(actual == expected, "round \(round): previous \(String(describing: previous)) current \(current)")
            if let actual {
                if actual.swapped { swaps += 1 } else { shared += 1 }
            } else {
                none += 1
            }
        }
        #expect(none > 0)
        #expect(shared > 0)
        #expect(swaps > 0)
        let total: Int = none + shared + swaps
        #expect(total == 1_000)
    }
}
