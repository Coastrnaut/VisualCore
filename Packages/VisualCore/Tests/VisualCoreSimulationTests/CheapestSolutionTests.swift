// CheapestSolutionTests — feature R03-G07-02 T-R03G0702-002 (research D10; contracts/bessel-fountain-solver.md). The
// shared keeper of the cheapest solution: nothing kept at first, replacement by a cheaper vector and by an equal cost
// with fewer changed positions, the first of an equal pair kept, the fewest changed positions over every record,
// refusal of malformed records, and a full odometer sweep. Every expected value is worked out by hand in a comment.
import Testing
@testable import VisualCoreSimulation

/// Records every vector of `rowLengths` in odometer order (the last position fastest) and returns how many records
/// were accepted.
private func recordOdometer(_ keeper: inout CheapestSolution, rowLengths: [Int]) -> Int {
    var values: [Int] = Array(repeating: 0, count: rowLengths.count)
    var accepted: Int = 0
    while true {
        if keeper.record(values) { accepted += 1 }
        var position: Int = rowLengths.count - 1
        while position >= 0 {
            values[position] += 1
            if values[position] < rowLengths[position] { break }
            values[position] = 0
            position -= 1
        }
        if position < 0 { return accepted }
    }
}

@Suite struct CheapestSolutionTests {
    @Test func nothingKeptBeforeTheFirstRecord() {
        let start: [Int] = [0, 0]
        let costs: [[Int]] = [[0, 1, 1], [0, 1, 2, 1]]
        let keeper: CheapestSolution = CheapestSolution(start: start, costs: costs)
        #expect(keeper.start == start)
        #expect(keeper.costs == costs)
        #expect(keeper.best == nil)
        #expect(keeper.bestCost == Int.max)
        #expect(keeper.bestChanged == Int.max)
        #expect(keeper.fewestChanged == Int.max)
        #expect(keeper.recorded == 0)
    }

    @Test func cheaperVectorReplacesTheKeptOne() {
        var keeper: CheapestSolution = CheapestSolution(start: [0, 0], costs: [[0, 5, 1], [0, 2, 3]])
        // [1, 1]: cost 5 + 2 = 7, changed 2; first record, so kept.
        do { let accepted: Bool = keeper.record([1, 1]); #expect(accepted) }
        #expect(keeper.best == [1, 1])
        #expect(keeper.bestCost == 7)
        #expect(keeper.bestChanged == 2)
        // [2, 0]: cost 1 + 0 = 1 < 7, changed 1; replaces.
        do { let accepted: Bool = keeper.record([2, 0]); #expect(accepted) }
        #expect(keeper.best == [2, 0])
        #expect(keeper.bestCost == 1)
        #expect(keeper.bestChanged == 1)
        // [1, 0]: cost 5 > 1; accepted but not kept.
        do { let accepted: Bool = keeper.record([1, 0]); #expect(accepted) }
        #expect(keeper.best == [2, 0])
        #expect(keeper.bestCost == 1)
        #expect(keeper.recorded == 3)
        #expect(keeper.fewestChanged == 1)
    }

    @Test func equalCostWithFewerChangedPositionsReplaces() {
        var keeper: CheapestSolution = CheapestSolution(start: [0, 0], costs: [[0, 2, 1], [0, 1, 1]])
        // [2, 1]: cost 1 + 1 = 2, changed 2.
        do { let accepted: Bool = keeper.record([2, 1]); #expect(accepted) }
        #expect(keeper.bestCost == 2)
        #expect(keeper.bestChanged == 2)
        // [1, 0]: cost 2 + 0 = 2 (equal), changed 1 < 2; replaces.
        do { let accepted: Bool = keeper.record([1, 0]); #expect(accepted) }
        #expect(keeper.best == [1, 0])
        #expect(keeper.bestCost == 2)
        #expect(keeper.bestChanged == 1)
        // [0, 2]: cost 0 + 1 = 1 < 2, changed 1; replaces on cost alone.
        do { let accepted: Bool = keeper.record([0, 2]); #expect(accepted) }
        #expect(keeper.best == [0, 2])
        #expect(keeper.bestCost == 1)
        #expect(keeper.bestChanged == 1)
        #expect(keeper.recorded == 3)
    }

    @Test func equalPairKeepsTheFirst() {
        var keeper: CheapestSolution = CheapestSolution(start: [0, 0], costs: [[0, 1, 1], [0, 1, 1]])
        // [0, 1], [0, 2] and [1, 0] all cost 1 and change 1 position; the first recorded stays kept.
        let ties: [[Int]] = [[0, 1], [0, 2], [1, 0]]
        for values in ties {
            do { let accepted: Bool = keeper.record(values); #expect(accepted) }
        }
        #expect(keeper.best == [0, 1])
        #expect(keeper.bestCost == 1)
        #expect(keeper.bestChanged == 1)
        #expect(keeper.recorded == 3)
        #expect(keeper.fewestChanged == 1)
    }

    @Test func fewestChangedCoversEveryAcceptedRecord() {
        // Staying at the start costs 9 + 9 = 18 with 0 changed; moving both costs 0 with 2 changed.
        let costs: [[Int]] = [[9, 0], [9, 0]]
        var stayFirst: CheapestSolution = CheapestSolution(start: [0, 0], costs: costs)
        do { let accepted: Bool = stayFirst.record([0, 0]); #expect(accepted) }
        do { let accepted: Bool = stayFirst.record([1, 1]); #expect(accepted) }
        #expect(stayFirst.best == [1, 1])
        #expect(stayFirst.bestCost == 0)
        #expect(stayFirst.bestChanged == 2)
        #expect(stayFirst.fewestChanged == 0)
        // The reverse order keeps the same vector and the same minimum.
        var moveFirst: CheapestSolution = CheapestSolution(start: [0, 0], costs: costs)
        do { let accepted: Bool = moveFirst.record([1, 1]); #expect(accepted) }
        do { let accepted: Bool = moveFirst.record([0, 0]); #expect(accepted) }
        #expect(moveFirst == stayFirst)
    }

    @Test func malformedRecordsAreRefusedAndChangeNothing() {
        var keeper: CheapestSolution = CheapestSolution(start: [0, 0], costs: [[0, 1, 1], [0, 1, 2, 1]])
        // [1, 2]: cost 1 + 2 = 3, changed 2.
        do { let accepted: Bool = keeper.record([1, 2]); #expect(accepted) }
        let before: CheapestSolution = keeper
        // Wrong lengths, a value of -1, and a value equal to its row length (3 at position 0, 4 at position 1).
        let refused: [[Int]] = [[], [0], [0, 0, 0], [-1, 0], [0, -1], [3, 0], [0, 4]]
        for values in refused {
            do { let accepted: Bool = keeper.record(values); #expect(!accepted) }
            #expect(keeper == before)
        }
        #expect(keeper.best == [1, 2])
        #expect(keeper.bestCost == 3)
        #expect(keeper.recorded == 1)
    }

    @Test func costsCountMismatchRefusesEveryRecord() {
        // Two start positions but one cost row: start.count ≠ costs.count.
        var keeper: CheapestSolution = CheapestSolution(start: [0, 0], costs: [[0, 1]])
        let fresh: CheapestSolution = keeper
        let attempts: [[Int]] = [[0, 0], [0], [1, 1]]
        for values in attempts {
            do { let accepted: Bool = keeper.record(values); #expect(!accepted) }
        }
        #expect(keeper == fresh)
        #expect(keeper.best == nil)
        #expect(keeper.recorded == 0)
    }

    @Test func odometerSweepKeepsTheStart() {
        // 3 · 4 = 12 vectors; [0, 0] costs 0 with 0 changed, nothing is strictly smaller, so it stays kept.
        var keeper: CheapestSolution = CheapestSolution(start: [0, 0], costs: [[0, 1, 1], [0, 1, 2, 1]])
        #expect(recordOdometer(&keeper, rowLengths: [3, 4]) == 12)
        #expect(keeper.best == [0, 0])
        #expect(keeper.bestCost == 0)
        #expect(keeper.bestChanged == 0)
        #expect(keeper.fewestChanged == 0)
        #expect(keeper.recorded == 12)
    }

    @Test func odometerSweepKeepsTheLexicographicallyLeastTie() {
        // Cost 0 needs value 1 or 2 at position 0 and 1 or 3 at position 1: [1, 1], [1, 3], [2, 1], [2, 3], each
        // changing 2 positions; odometer order meets [1, 1] first. [0, 0] costs 1 + 1 = 2 with 0 changed.
        var keeper: CheapestSolution = CheapestSolution(start: [0, 0], costs: [[1, 0, 0], [1, 0, 2, 0]])
        #expect(recordOdometer(&keeper, rowLengths: [3, 4]) == 12)
        #expect(keeper.best == [1, 1])
        #expect(keeper.bestCost == 0)
        #expect(keeper.bestChanged == 2)
        #expect(keeper.fewestChanged == 0)
        #expect(keeper.recorded == 12)
    }
}
