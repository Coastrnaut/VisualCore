// RingTurnsLinesTests — feature R03-G10-02 T-R03G1002-002 (SC-R03G1002-009; clarification Q1). The `wraps:`
// overloads of RingTurns.costRows and RingTurns.steps: with every wraps true they equal the ring forms on every start
// and target of sizes 1 … 6; with wraps false they equal a hand-written line loop (entry |i − start|, steps all +1 or
// all −1 that never leave 0 ..< size); on lists of 2 and 3 entries over sizes 1 … 4 with every mix of wraps they agree
// entry by entry with the one-entry forms; and they answer nil on unequal lengths, a size below 1 or an index outside
// its range. Explicit types, plain loops, mismatches gathered and checked once per case family.
import Testing
@testable import VisualCoreMath

@Suite struct RingTurnsLinesTests {
    /// The index and delta lists of a step result, for plain array comparison.
    private static func split(_ steps: [(index: Int, delta: Int)]) -> (indices: [Int], deltas: [Int]) {
        var indices: [Int] = []
        var deltas: [Int] = []
        for step in steps {
            indices.append(step.index)
            deltas.append(step.delta)
        }
        return (indices: indices, deltas: deltas)
    }

    /// Every list of `length` sizes, each in 1 … `largest`, in lexicographic order.
    private static func sizeLists(length: Int, largest: Int) -> [[Int]] {
        var lists: [[Int]] = [[]]
        for _ in 0..<length {
            var longer: [[Int]] = []
            for list in lists {
                for size in 1...largest { longer.append(list + [size]) }
            }
            lists = longer
        }
        return lists
    }

    /// Every list of positions with `positions[v]` in 0 ..< sizes[v], in lexicographic order.
    private static func positionLists(_ sizes: [Int]) -> [[Int]] {
        var lists: [[Int]] = [[]]
        for size in sizes {
            var longer: [[Int]] = []
            for list in lists {
                for position in 0..<size { longer.append(list + [position]) }
            }
            lists = longer
        }
        return lists
    }

    /// The wraps list of `length` entries whose entry v is bit v of `mask`.
    private static func wrapsList(mask: Int, length: Int) -> [Bool] {
        var wraps: [Bool] = []
        for entry in 0..<length { wraps.append((mask >> entry) & 1 == 1) }
        return wraps
    }

    @Test func everyWrapsTrueEqualsTheRingForms() {
        var failures: [String] = []
        for size in 1...6 {
            for start in 0..<size {
                let lines: [[Int]]? = RingTurns.costRows(from: [start], sizes: [size], wraps: [true])
                let ring: [[Int]]? = RingTurns.costRows(from: [start], sizes: [size])
                if lines == nil || lines != ring { failures.append("rows size \(size) start \(start)") }
                for target in 0..<size {
                    let mixed: [(index: Int, delta: Int)]? =
                        RingTurns.steps(from: [start], to: [target], sizes: [size], wraps: [true])
                    let ringSteps: [(index: Int, delta: Int)]? =
                        RingTurns.steps(from: [start], to: [target], sizes: [size])
                    guard let mixed, let ringSteps else {
                        failures.append("steps nil size \(size) start \(start) target \(target)")
                        continue
                    }
                    let left: (indices: [Int], deltas: [Int]) = Self.split(mixed)
                    let right: (indices: [Int], deltas: [Int]) = Self.split(ringSteps)
                    if left.indices != right.indices || left.deltas != right.deltas {
                        failures.append("steps size \(size) start \(start) target \(target)")
                    }
                }
            }
        }
        #expect(failures.isEmpty, "\(failures)")
    }

    @Test func wrapsFalseEqualsALineLoop() {
        var failures: [String] = []
        for size in 1...6 {
            for start in 0..<size {
                var expectedRow: [Int] = []
                for position in 0..<size { expectedRow.append(abs(position - start)) }
                let rows: [[Int]]? = RingTurns.costRows(from: [start], sizes: [size], wraps: [false])
                if rows != [expectedRow] { failures.append("rows size \(size) start \(start)") }
                for target in 0..<size {
                    guard let steps = RingTurns.steps(from: [start], to: [target], sizes: [size], wraps: [false]) else {
                        failures.append("steps nil size \(size) start \(start) target \(target)")
                        continue
                    }
                    let expectedDelta: Int = target > start ? 1 : -1
                    if steps.count != abs(target - start) {
                        failures.append("count size \(size) start \(start) target \(target)")
                    }
                    var position: Int = start
                    for step in steps {
                        if step.index != 0 || step.delta != expectedDelta {
                            failures.append("step size \(size) start \(start) target \(target)")
                        }
                        position += step.delta
                        if position < 0 || position >= size {
                            failures.append("left the line size \(size) start \(start) target \(target)")
                        }
                    }
                    if position != target { failures.append("ends size \(size) start \(start) target \(target)") }
                }
            }
        }
        #expect(failures.isEmpty, "\(failures)")
    }

    @Test func listsOfTwoAndThreeAgreeWithTheOneEntryForms() {
        var failures: [String] = []
        for length in 2...3 {
            for sizes in Self.sizeLists(length: length, largest: 4) {
                let positions: [[Int]] = Self.positionLists(sizes)
                for mask in 0..<(1 << length) {
                    let wraps: [Bool] = Self.wrapsList(mask: mask, length: length)
                    for start in positions {
                        var expectedRows: [[Int]] = []
                        for entry in 0..<length {
                            let single: [[Int]] = RingTurns.costRows(
                                from: [start[entry]], sizes: [sizes[entry]], wraps: [wraps[entry]]
                            ) ?? []
                            expectedRows.append(contentsOf: single)
                        }
                        let rows: [[Int]]? = RingTurns.costRows(from: start, sizes: sizes, wraps: wraps)
                        if rows == nil || rows != expectedRows {
                            failures.append("rows sizes \(sizes) wraps \(wraps) start \(start)")
                        }
                        for target in positions {
                            var expectedIndices: [Int] = []
                            var expectedDeltas: [Int] = []
                            for entry in 0..<length {
                                let single: [(index: Int, delta: Int)] = RingTurns.steps(
                                    from: [start[entry]], to: [target[entry]], sizes: [sizes[entry]],
                                    wraps: [wraps[entry]]
                                ) ?? []
                                for step in single {
                                    expectedIndices.append(entry + step.index)
                                    expectedDeltas.append(step.delta)
                                }
                            }
                            guard let steps = RingTurns.steps(from: start, to: target, sizes: sizes, wraps: wraps)
                            else {
                                failures.append("steps nil sizes \(sizes) wraps \(wraps) \(start) → \(target)")
                                continue
                            }
                            let actual: (indices: [Int], deltas: [Int]) = Self.split(steps)
                            if actual.indices != expectedIndices || actual.deltas != expectedDeltas {
                                failures.append("steps sizes \(sizes) wraps \(wraps) \(start) → \(target)")
                            }
                        }
                    }
                }
            }
        }
        #expect(failures.isEmpty, "\(failures.prefix(20))")
    }

    @Test func badInputsGiveNil() {
        // Unequal lengths of each list.
        #expect(RingTurns.costRows(from: [0, 0], sizes: [3], wraps: [true]) == nil)
        #expect(RingTurns.costRows(from: [0], sizes: [3, 3], wraps: [true]) == nil)
        #expect(RingTurns.costRows(from: [0], sizes: [3], wraps: [true, false]) == nil)
        #expect(RingTurns.costRows(from: [0], sizes: [3], wraps: []) == nil)
        #expect(RingTurns.steps(from: [0, 0], to: [1], sizes: [3], wraps: [false]) == nil)
        #expect(RingTurns.steps(from: [0], to: [1, 1], sizes: [3], wraps: [false]) == nil)
        #expect(RingTurns.steps(from: [0], to: [1], sizes: [3, 3], wraps: [false]) == nil)
        #expect(RingTurns.steps(from: [0], to: [1], sizes: [3], wraps: [false, true]) == nil)
        #expect(RingTurns.steps(from: [0], to: [1], sizes: [3], wraps: []) == nil)
        // A size of 0 and of −1.
        for wraps in [true, false] {
            #expect(RingTurns.costRows(from: [0], sizes: [0], wraps: [wraps]) == nil)
            #expect(RingTurns.costRows(from: [0], sizes: [-1], wraps: [wraps]) == nil)
            #expect(RingTurns.steps(from: [0], to: [0], sizes: [0], wraps: [wraps]) == nil)
            #expect(RingTurns.steps(from: [0], to: [0], sizes: [-1], wraps: [wraps]) == nil)
            // An index of −1 and one equal to its size.
            #expect(RingTurns.costRows(from: [-1], sizes: [3], wraps: [wraps]) == nil)
            #expect(RingTurns.costRows(from: [3], sizes: [3], wraps: [wraps]) == nil)
            #expect(RingTurns.steps(from: [-1], to: [0], sizes: [3], wraps: [wraps]) == nil)
            #expect(RingTurns.steps(from: [3], to: [0], sizes: [3], wraps: [wraps]) == nil)
            #expect(RingTurns.steps(from: [0], to: [-1], sizes: [3], wraps: [wraps]) == nil)
            #expect(RingTurns.steps(from: [0], to: [3], sizes: [3], wraps: [wraps]) == nil)
            // The bad entry second in a list of two.
            #expect(RingTurns.costRows(from: [0, 2], sizes: [2, 2], wraps: [true, wraps]) == nil)
            #expect(RingTurns.steps(from: [0, 0], to: [1, 2], sizes: [2, 2], wraps: [true, wraps]) == nil)
        }
        // Empty lists are valid and give empty results.
        #expect(RingTurns.costRows(from: [], sizes: [], wraps: []) == [])
        #expect(RingTurns.steps(from: [], to: [], sizes: [], wraps: [])?.isEmpty == true)
    }
}
