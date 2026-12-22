// RingTurnsHoldsTests — feature R03-G09-08 T-R03G0908-003 (FR-R03G0908-002).
// RingTurns.holds(moves:sizes:distances:) against brute force: for every list of 1 … 3 rings with sizes drawn from
// [2, 3, 4, 5, 24] (with repetition, products above 3,000 left out), a breadth-first enumeration of the exact-length
// walks of single ±1 turns from the all-zero positions for moves 0 … 12 decides reachability, and holds must agree
// for every position and every move count. Exact cases pin the empty list, the rejected inputs and the documented
// parity rule (an odd ring lets the parity flip once the walk can go round it). Explicit types, plain loops.
import Testing
import VisualCoreMath

@Suite struct RingTurnsHoldsTests {
    /// The largest walk length the brute force enumerates.
    private static let maxMoves: Int = 12

    /// The ring sizes the exhaustive check draws from.
    private static let pool: [Int] = [2, 3, 4, 5, 24]

    /// The largest number of joint positions a checked ring list may have.
    private static let maxStates: Int = 3000

    /// Mismatches between holds and breadth-first reachability for one ring list, each as a short description.
    private static func mismatches(sizes: [Int]) -> [String] {
        var strides: [Int] = []
        var total: Int = 1
        for size in sizes {
            strides.append(total)
            total *= size
        }
        // reach[m][s]: joint position s is reached from all zeros by a walk of exactly m turns.
        var reach: [[Bool]] = []
        var layer: [Bool] = Array(repeating: false, count: total)
        layer[0] = true
        for _ in 0...maxMoves {
            reach.append(layer)
            var next: [Bool] = Array(repeating: false, count: total)
            for state in 0..<total where layer[state] {
                for ring in 0..<sizes.count {
                    let size: Int = sizes[ring]
                    let position: Int = (state / strides[ring]) % size
                    let base: Int = state - position * strides[ring]
                    let up: Int = RingTurns.stepped(position, direction: 1, count: size)
                    let down: Int = RingTurns.stepped(position, direction: -1, count: size)
                    next[base + up * strides[ring]] = true
                    next[base + down * strides[ring]] = true
                }
            }
            layer = next
        }
        var found: [String] = []
        for state in 0..<total {
            var distances: [Int] = []
            for ring in 0..<sizes.count {
                let position: Int = (state / strides[ring]) % sizes[ring]
                distances.append(RingTurns.distance(from: 0, to: position, count: sizes[ring]))
            }
            for moves in 0...maxMoves {
                let expected: Bool = reach[moves][state]
                let actual: Bool = RingTurns.holds(moves: moves, sizes: sizes, distances: distances)
                if actual != expected && found.count < 5 {
                    found.append("sizes \(sizes) distances \(distances) moves \(moves): \(actual), want \(expected)")
                }
            }
        }
        return found
    }

    @Test func holdsMatchesBreadthFirstWalksForOneToThreeRings() {
        var lists: [[Int]] = []
        for first in 0..<Self.pool.count {
            lists.append([Self.pool[first]])
            for second in first..<Self.pool.count {
                lists.append([Self.pool[first], Self.pool[second]])
                for third in second..<Self.pool.count {
                    let sizes: [Int] = [Self.pool[first], Self.pool[second], Self.pool[third]]
                    if sizes[0] * sizes[1] * sizes[2] <= Self.maxStates { lists.append(sizes) }
                }
            }
        }
        #expect(lists.count == 54)
        for sizes in lists {
            let found: [String] = Self.mismatches(sizes: sizes)
            #expect(found.isEmpty, "\(found)")
        }
    }

    @Test func noRingHoldsOnlyTheEmptyWalk() {
        #expect(RingTurns.holds(moves: 0, sizes: [], distances: []))
        #expect(!RingTurns.holds(moves: 1, sizes: [], distances: []))
    }

    @Test func badInputIsFalse() {
        #expect(!RingTurns.holds(moves: -1, sizes: [3], distances: [0]))
        #expect(!RingTurns.holds(moves: -1, sizes: [], distances: []))
        #expect(!RingTurns.holds(moves: 2, sizes: [3, 4], distances: [1]))
        #expect(!RingTurns.holds(moves: 2, sizes: [3], distances: [1, 0]))
        #expect(!RingTurns.holds(moves: 0, sizes: [1], distances: [0]))
        #expect(!RingTurns.holds(moves: 2, sizes: [1], distances: [0]))
        #expect(!RingTurns.holds(moves: 1, sizes: [4], distances: [-1]))
        #expect(!RingTurns.holds(moves: 3, sizes: [4], distances: [3]))
        #expect(!RingTurns.holds(moves: 2, sizes: [5], distances: [3]))
    }

    @Test func documentedCases() {
        // Ring of 3 at its start: the empty walk, no single turn, then every length from 2 on.
        #expect(RingTurns.holds(moves: 0, sizes: [3], distances: [0]))
        #expect(!RingTurns.holds(moves: 1, sizes: [3], distances: [0]))
        #expect(RingTurns.holds(moves: 2, sizes: [3], distances: [0]))
        #expect(RingTurns.holds(moves: 3, sizes: [3], distances: [0]))
        #expect(RingTurns.holds(moves: 4, sizes: [3], distances: [0]))
        // Ring of 4 one turn away: only odd lengths.
        #expect(RingTurns.holds(moves: 1, sizes: [4], distances: [1]))
        #expect(RingTurns.holds(moves: 3, sizes: [4], distances: [1]))
        #expect(!RingTurns.holds(moves: 0, sizes: [4], distances: [1]))
        #expect(!RingTurns.holds(moves: 2, sizes: [4], distances: [1]))
        // Ring of 3 one turn away: one turn, or two the other way round.
        #expect(RingTurns.holds(moves: 1, sizes: [3], distances: [1]))
        #expect(RingTurns.holds(moves: 2, sizes: [3], distances: [1]))
    }
}
