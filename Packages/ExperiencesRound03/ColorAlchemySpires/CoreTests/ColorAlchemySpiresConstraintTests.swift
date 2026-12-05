// ColorAlchemySpiresConstraintTests — feature R03-G05-02 T-R03G0502-005 (agent D) (FR-R03G0502-002, 007;
// SC-R03G0502-002; clarification 2; contracts/color-alchemy-spires-solver.md). The field's constraint evaluators
// `trayHolds`, `beamHolds` and `pairHolds` against the puzzle contract: on every stacking (every plinth any rank of
// `BoundedStacks` over the tray's kinds and the level's heights, overdrawn stackings included; rocks empty and fixed
// spires as stored) of every R03-G05-01 fixture with at most 4,096 stackings (cas-01-pair, cas-03-rock), of the field
// tests' cas-mix and cas-diagonal, and of the eight small levels of `SpireConstraintFixtures`,
// `ColorAlchemySpiresPuzzle.isSolved` holds exactly when every tray, beam and pair constraint holds. Each evaluator
// also equals its part of the field: `trayHolds` is `trayLeft ≥ 0` (and together they are `isBoard` here),
// `beamHolds` is the judge's match, `pairHolds` is "no judged conflict on that pair". A failing judgement's reason
// names a constraint that does not hold. Out-of-range indices: `trayHolds` and `pairHolds` are true, `beamHolds`
// is false.
//
// Small levels (each one checked by hand to be valid: tray ascending, stock within counts, no fixed conflict, start
// not solved): csc-01 one disc of a kind needed by two plinths (counterexample 1, unsolvable through the tray only);
// csc-02 a fixed spire beside two plinths; csc-03 a rock in both beams' lines; csc-04 three heights over a beam at
// height 0 (a disc above every beam height); csc-05 a beam whose line holds no plinth; csc-06 starting stacks and a
// fixed spire; csc-07 a two-disc fixed spire; csc-08 four kinds. At most 2,401 stackings each (cas-mix), about 4,800
// stackings in all, each one judgement plus a few evaluator calls. Explicit types, plain loops, fixed values; no
// random source.
import Foundation
import Testing
import VisualCoreMath
@testable import ColorAlchemySpiresCore

/// The small levels of the constraint tests, built from the R03-G05-01 fixture builders.
enum SpireConstraintFixtures {
    typealias Level = ColorAlchemySpiresLevel
    typealias E = ColorAlchemySpiresError
    typealias F = ColorAlchemySpiresLevelTests

    /// The ids of the small levels, in test order.
    static let ids: [String] = [
        "csc-01-one-disc-two-plinths", "csc-02-fixed-beside", "csc-03-rock-in-line", "csc-04-above-beams",
        "csc-05-line-without-plinth", "csc-06-start-stacks", "csc-07-fixed-tall", "csc-08-four-kinds",
    ]

    /// Every small level, in ``ids`` order.
    static func smallLevels() throws(E) -> [Level] {
        var levels: [Level] = []
        for id in ids { levels.append(try small(id)) }
        return levels
    }

    /// The small level `id` (see the file header).
    static func small(_ id: String) throws(E) -> Level {
        switch id {
        case "csc-01-one-disc-two-plinths":
            // 2 × 2: plinths 0 and 3, rocks 1 and 2; one disc δ 3; both rows need a turn of 3. Each beam alone can be
            // served, but only by the same single disc: unsolvable through the tray alone (4 stackings).
            return try Level(id: id, rows: 2, columns: 2, heights: 1,
                             cells: F.board(4, [(1, F.rock()), (2, F.rock())]), tray: [F.kind(3, 1)],
                             beams: [F.row(0, height: 0, 0, 3), F.row(1, height: 0, 0, 3)], budget: 10)
        case "csc-02-fixed-beside":
            // 2 × 2: fixed [0] (δ 2) on cell 0 beside plinths 1 and 2, rock 3. Row 0 needs 2 + 5 = 7 (cell 1 holds
            // kind 1); column 0 needs 2 (cell 2 empty). Unique solution (9 stackings).
            return try Level(id: id, rows: 2, columns: 2, heights: 1,
                             cells: F.board(4, [(0, F.fixed([0])), (3, F.rock())]),
                             tray: [F.kind(2, 2), F.kind(5, 2)],
                             beams: [F.row(0, height: 0, 0, 7), F.column(0, height: 0, 0, 2)], budget: 10)
        case "csc-03-rock-in-line":
            // 2 × 3: rocks 1 and 5; row 0 crosses rock 1 and needs 4 + 4; column 1 crosses rock 1 and needs 4 on
            // cell 4 (16 stackings).
            return try Level(id: id, rows: 2, columns: 3, heights: 1,
                             cells: F.board(6, [(1, F.rock()), (5, F.rock())]), tray: [F.kind(4, 2)],
                             beams: [F.row(0, height: 0, 0, 8), F.column(1, height: 0, 0, 4)], budget: 10)
        case "csc-04-above-beams":
            // 2 × 2, 3 heights: plinths 0 and 1, rocks 2 and 3; the only beam runs at height 0, so heights 1 and 2
            // lie above every beam (15² = 225 stackings).
            return try Level(id: id, rows: 2, columns: 2, heights: 3,
                             cells: F.board(4, [(2, F.rock()), (3, F.rock())]), tray: [F.kind(3, 2), F.kind(6, 1)],
                             beams: [F.row(0, height: 0, 0, 3)], budget: 10)
        case "csc-05-line-without-plinth":
            // 2 × 3: row 0 is fixed [0], rock, fixed [1] (1 + 2 = 3, its target: always holds); row 1 is three
            // plinths needing 1 + 2 (27 stackings).
            return try Level(id: id, rows: 2, columns: 3, heights: 1,
                             cells: F.board(6, [(0, F.fixed([0])), (1, F.rock()), (2, F.fixed([1]))]),
                             tray: [F.kind(1, 1), F.kind(2, 1)],
                             beams: [F.row(0, height: 0, 0, 3), F.row(1, height: 0, 0, 3)], budget: 10)
        case "csc-06-start-stacks":
            // 2 × 2, 2 heights: plinth 0 starts [0, 1], plinth 2 starts [0], fixed [1] on cell 3 (stock: kind 0 uses
            // 2 of 2, kind 1 uses 1 of 1). Row 0 at height 1 arrives 5 ≠ 10 at the start (7³ = 343 stackings).
            return try Level(id: id, rows: 2, columns: 2, heights: 2,
                             cells: F.board(4, [(0, F.plinth([0, 1])), (2, F.plinth([0])), (3, F.fixed([1]))]),
                             tray: [F.kind(2, 2), F.kind(5, 1)],
                             beams: [F.row(0, height: 1, 0, 10), F.column(1, height: 0, 0, 7)], budget: 10)
        case "csc-07-fixed-tall":
            // 2 × 3, 2 heights: fixed [1, 0] on cell 1 (δ 9 below δ 2), plinths 0, 2 and 4, rocks 3 and 5. Row 0 at
            // height 1 arrives 2 ≠ 11 at the start; column 1 at height 0 arrives 9, its target (343 stackings).
            return try Level(id: id, rows: 2, columns: 3, heights: 2,
                             cells: F.board(6, [(1, F.fixed([1, 0])), (3, F.rock()), (5, F.rock())]),
                             tray: [F.kind(2, 1), F.kind(9, 2)],
                             beams: [F.row(0, height: 1, 0, 11), F.column(1, height: 0, 0, 9)], budget: 10)
        case "csc-08-four-kinds":
            // 2 × 3: four kinds δ 1 … 4 of one disc each, plinths 0, 1, 2 and 4, rocks 3 and 5 (5⁴ = 625 stackings).
            return try Level(id: id, rows: 2, columns: 3, heights: 1,
                             cells: F.board(6, [(3, F.rock()), (5, F.rock())]),
                             tray: [F.kind(1, 1), F.kind(2, 1), F.kind(3, 1), F.kind(4, 1)],
                             beams: [F.row(0, height: 0, 0, 6), F.column(1, height: 0, 0, 6)], budget: 10)
        default:
            preconditionFailure("unknown small level \(id)")
        }
    }
}

@Suite struct ColorAlchemySpiresConstraintTests {
    typealias Level = ColorAlchemySpiresLevel
    typealias Field = ColorAlchemySpiresField
    typealias Puzzle = ColorAlchemySpiresPuzzle
    typealias F = ColorAlchemySpiresLevelTests
    typealias Small = SpireConstraintFixtures

    /// The most stackings a level of these tests may have: 4,096.
    static let stackingLimit: Int = 4_096

    // MARK: Stackings

    /// The plinth cells of `level` in ascending cell order (the solver's variables).
    static func plinths(_ level: Level) -> [Int] {
        var result: [Int] = []
        for cell in 0..<level.cells.count where level.isBuildable(cell) { result.append(cell) }
        return result
    }

    /// The number of stacks one plinth can hold: `BoundedStacks.count(tray, heights)`.
    static func domain(_ level: Level) -> Int {
        BoundedStacks.count(alphabet: level.tray.count, maxHeight: level.heights) ?? 0
    }

    /// The number of stackings (domain^plinths), or nil above ``stackingLimit``.
    static func stackingCount(_ level: Level) -> Int? {
        let size: Int = domain(level)
        var total: Int = 1
        for _ in plinths(level) {
            total *= size
            if total > stackingLimit { return nil }
        }
        return total
    }

    /// The stacking number `index` (odometer order, the last plinth fastest): every plinth its ranked stack, rocks
    /// empty, fixed spires as stored.
    static func stacking(_ level: Level, index: Int) -> SpireStacks {
        let cells: [Int] = plinths(level)
        let size: Int = domain(level)
        var stacks: SpireStacks = level.startStacks
        var rest: Int = index
        var position: Int = cells.count - 1
        while position >= 0 {
            let rank: Int = rest % size
            rest /= size
            guard let stack = BoundedStacks.stack(at: rank, alphabet: level.tray.count, maxHeight: level.heights) else {
                preconditionFailure("rank \(rank) inside the domain has a stack")
            }
            stacks.cells[cells[position]] = stack
            position -= 1
        }
        return stacks
    }

    /// The levels whose every stacking is checked: the fixtures with at most 4,096 stackings, cas-mix, cas-diagonal
    /// and the small levels.
    static func checkedLevels() throws -> [Level] {
        var result: [Level] = []
        for level in try F.fixtures() where stackingCount(level) != nil { result.append(level) }
        result.append(try F.mixLevel())
        result.append(try F.diagonalLevel())
        result += try Small.smallLevels()
        return result
    }

    /// What one level's sweep found.
    struct Sweep {
        /// The stackings checked.
        var stackings: Int = 0
        /// The stackings `isSolved` accepts.
        var solved: Int = 0
        /// The stackings whose beams and pairs all hold but a tray kind is overdrawn.
        var trayOnlyFails: Int = 0
        /// The solved stackings holding a disc above every beam height.
        var solvedAboveBeams: Int = 0
        /// The number of mismatches, with the first one described.
        var mismatches: Int = 0
        var firstMismatch: String = ""

        mutating func mismatch(_ text: String) {
            if mismatches == 0 { firstMismatch = text }
            mismatches += 1
        }
    }

    /// Checks every stacking of `level`: the decomposition, each evaluator against its part of the field, and the
    /// judge's reason against the evaluators.
    static func sweep(_ level: Level) -> Sweep {
        var result: Sweep = Sweep()
        guard let total = stackingCount(level) else {
            result.mismatch("\(level.id): more than \(stackingLimit) stackings")
            return result
        }
        let puzzle: Puzzle = Puzzle(level: level)
        let pairs: [CellPair] = level.grid.pairs
        var topBeam: Int = 0
        for beam in level.beams { topBeam = max(topBeam, beam.height) }
        for index in 0..<total {
            let stacks: SpireStacks = stacking(level, index: index)
            result.stackings += 1
            let left: [Int] = Field.trayLeft(level, stacks: stacks)
            var trays: Bool = true
            for kind in 0..<level.tray.count {
                let holds: Bool = Field.trayHolds(level, kind: kind, stacks: stacks)
                if holds != (left[kind] >= 0) { result.mismatch("\(level.id) #\(index): trayHolds(\(kind))") }
                if !holds { trays = false }
            }
            let judgement: SpireJudgement = Field.judge(level, stacks: stacks)
            var beams: Bool = true
            for beam in 0..<level.beams.count {
                let holds: Bool = Field.beamHolds(level, beam: beam, stacks: stacks)
                if holds != judgement.matches[beam] { result.mismatch("\(level.id) #\(index): beamHolds(\(beam))") }
                if !holds { beams = false }
            }
            var pairsHold: Bool = true
            for pair in 0..<pairs.count {
                let holds: Bool = Field.pairHolds(level, pair: pair, stacks: stacks)
                var conflicted: Bool = false
                for conflict in judgement.conflicts where conflict.pair == pairs[pair] { conflicted = true }
                if holds == conflicted { result.mismatch("\(level.id) #\(index): pairHolds(\(pair))") }
                if !holds { pairsHold = false }
            }
            let solved: Bool = puzzle.isSolved(stacks)
            if solved != (trays && beams && pairsHold) { result.mismatch("\(level.id) #\(index): decomposition") }
            if puzzle.isBoard(stacks) != trays { result.mismatch("\(level.id) #\(index): isBoard ≠ every tray") }
            switch judgement.reason {
            case .none:
                if !(beams && pairsHold) { result.mismatch("\(level.id) #\(index): judge solves, a constraint fails") }
            case let .wrongHue(beam)?:
                if Field.beamHolds(level, beam: beam, stacks: stacks) {
                    result.mismatch("\(level.id) #\(index): wrongHue(\(beam)) but the beam holds")
                }
            case let .conflict(conflict)?:
                var named: Int? = nil
                for pair in 0..<pairs.count where pairs[pair] == conflict.pair { named = pair }
                if let pair = named {
                    if Field.pairHolds(level, pair: pair, stacks: stacks) {
                        result.mismatch("\(level.id) #\(index): conflict on pair \(pair) but the pair holds")
                    }
                } else {
                    result.mismatch("\(level.id) #\(index): conflict on a pair outside the grid")
                }
            }
            if solved { result.solved += 1 }
            if beams && pairsHold && !trays { result.trayOnlyFails += 1 }
            if solved {
                var above: Bool = false
                for cell in plinths(level) where stacks.cells[cell].count > topBeam + 1 { above = true }
                if above { result.solvedAboveBeams += 1 }
            }
        }
        return result
    }

    /// The index of `pair` in the level's grid pairs (−1 when absent).
    static func pairIndex(_ level: Level, _ first: Int, _ second: Int) -> Int {
        let pairs: [CellPair] = level.grid.pairs
        for index in 0..<pairs.count where pairs[index] == CellPair(first: first, second: second) { return index }
        return -1
    }

    // MARK: The decomposition on every stacking

    @Test func checkedLevelsAreTheExpectedOnes() throws {
        var fixtureIDs: [String] = []
        for level in try F.fixtures() where Self.stackingCount(level) != nil { fixtureIDs.append(level.id) }
        let expected: [String] = ["cas-01-pair", "cas-03-rock"]
        #expect(fixtureIDs == expected)
        let levels: [Level] = try Self.checkedLevels()
        #expect(levels.count == 12)
        var seen: Set<String> = []
        for level in levels {
            #expect(Self.stackingCount(level) != nil, "\(level.id)")
            #expect(!seen.contains(level.id), "\(level.id)")
            seen.insert(level.id)
        }
        // Small-level stacking counts: 2², 3², 2⁴, 15², 3³, 7³, 7³, 5⁴.
        let counts: [Int] = [4, 9, 16, 225, 27, 343, 343, 625]
        let small: [Level] = try Small.smallLevels()
        for index in 0..<small.count {
            #expect(Self.stackingCount(small[index]) == counts[index], "\(small[index].id)")
        }
    }

    @Test func solvedExactlyWhenEveryConstraintHolds() throws {
        for level in try Self.checkedLevels() {
            let sweep: Sweep = Self.sweep(level)
            #expect(sweep.mismatches == 0, "\(level.id): \(sweep.mismatches) mismatches, first \(sweep.firstMismatch)")
            #expect(sweep.stackings == Self.stackingCount(level), "\(level.id)")
        }
    }

    // MARK: Coverage of the small levels

    @Test func oneDiscNeededByTwoPlinthsFailsOnlyThroughTheTray() throws {
        let level: Level = try Small.small("csc-01-one-disc-two-plinths")
        let sweep: Sweep = Self.sweep(level)
        #expect(sweep.solved == 0)
        #expect(sweep.trayOnlyFails == 1)
        // Both plinths hold the single disc: each beam and each pair holds, kind 0 is overdrawn by one.
        let both: SpireStacks = F.stacks(4, [(0, [0]), (3, [0])])
        #expect(Field.beamHolds(level, beam: 0, stacks: both))
        #expect(Field.beamHolds(level, beam: 1, stacks: both))
        for pair in 0..<level.grid.pairs.count { #expect(Field.pairHolds(level, pair: pair, stacks: both)) }
        #expect(!Field.trayHolds(level, kind: 0, stacks: both))
        #expect(Field.trayLeft(level, stacks: both) == [-1])
        #expect(Field.judge(level, stacks: both).isSolved)
        #expect(!Puzzle(level: level).isSolved(both))
    }

    @Test func fixedSpireBesideAPlinth() throws {
        let level: Level = try Small.small("csc-02-fixed-beside")
        #expect(level.cells[0].kind == .fixed)
        #expect(level.isBuildable(1) && level.isBuildable(2))
        let pair: Int = Self.pairIndex(level, 0, 1)
        #expect(pair == 0)
        // Kind 0 on plinth 1 meets the fixed kind 0 at height 0: the pair fails; kind 1 there solves.
        let clash: SpireStacks = F.stacks(4, [(0, [0]), (1, [0])])
        #expect(!Field.pairHolds(level, pair: pair, stacks: clash))
        let target: SpireStacks = F.stacks(4, [(0, [0]), (1, [1])])
        #expect(Field.pairHolds(level, pair: pair, stacks: target))
        #expect(Puzzle(level: level).isSolved(target))
        #expect(Self.sweep(level).solved == 1)
    }

    @Test func rockInABeamsLine() throws {
        let level: Level = try Small.small("csc-03-rock-in-line")
        #expect(level.grid.rowCells(0).contains(1))
        #expect(level.cells[1].kind == .rock)
        // The rock passes the beam unchanged: 0 + 4 (cell 0) + 4 (cell 2) = 8.
        let row: SpireStacks = F.stacks(6, [(0, [0]), (2, [0])])
        #expect(Field.beamHolds(level, beam: 0, stacks: row))
        #expect(!Field.beamHolds(level, beam: 1, stacks: row))
        // Pair (1, 4) holds whatever plinth 4 holds: a rock never conflicts.
        let column: SpireStacks = F.stacks(6, [(4, [0])])
        #expect(Field.pairHolds(level, pair: Self.pairIndex(level, 1, 4), stacks: column))
        #expect(Field.beamHolds(level, beam: 1, stacks: column))
    }

    @Test func discsAboveEveryBeamHeight() throws {
        let level: Level = try Small.small("csc-04-above-beams")
        var topBeam: Int = 0
        for beam in level.beams { topBeam = max(topBeam, beam.height) }
        #expect(level.heights > topBeam + 1)
        let sweep: Sweep = Self.sweep(level)
        #expect(sweep.solvedAboveBeams > 0)
        // Above the beam a disc still counts for the tray and for the exclusion.
        let sameAbove: SpireStacks = F.stacks(4, [(0, [0, 1]), (1, [1, 1])])
        #expect(!Field.trayHolds(level, kind: 1, stacks: sameAbove))
        #expect(!Field.pairHolds(level, pair: Self.pairIndex(level, 0, 1), stacks: sameAbove))
    }

    @Test func beamWhoseLineHoldsNoPlinth() throws {
        let level: Level = try Small.small("csc-05-line-without-plinth")
        for cell in level.grid.rowCells(0) { #expect(!level.isBuildable(cell)) }
        let total: Int = Self.stackingCount(level) ?? 0
        #expect(total == 27)
        for index in 0..<total {
            #expect(Field.beamHolds(level, beam: 0, stacks: Self.stacking(level, index: index)))
        }
        #expect(Self.sweep(level).solved == 3)
    }

    // MARK: Out-of-range indices

    @Test func outOfRangeIndices() throws {
        for level in try Self.checkedLevels() {
            let stacks: SpireStacks = level.startStacks
            let kinds: Int = level.tray.count
            let beams: Int = level.beams.count
            let pairs: Int = level.grid.pairs.count
            #expect(Field.trayHolds(level, kind: -1, stacks: stacks), "\(level.id)")
            #expect(Field.trayHolds(level, kind: kinds, stacks: stacks), "\(level.id)")
            #expect(Field.trayHolds(level, kind: Int.max, stacks: stacks), "\(level.id)")
            #expect(!Field.beamHolds(level, beam: -1, stacks: stacks), "\(level.id)")
            #expect(!Field.beamHolds(level, beam: beams, stacks: stacks), "\(level.id)")
            #expect(!Field.beamHolds(level, beam: Int.max, stacks: stacks), "\(level.id)")
            #expect(Field.pairHolds(level, pair: -1, stacks: stacks), "\(level.id)")
            #expect(Field.pairHolds(level, pair: pairs, stacks: stacks), "\(level.id)")
            #expect(Field.pairHolds(level, pair: Int.max, stacks: stacks), "\(level.id)")
        }
    }

    @Test func startsAreNotSolvedAndNameAFailingConstraint() throws {
        // Every level start is a board whose judge reports a reason (R03-G05-01 refuses a solved start).
        for level in try Self.checkedLevels() {
            let start: SpireStacks = level.startStacks
            #expect(Puzzle(level: level).isBoard(start), "\(level.id)")
            switch Field.judge(level, stacks: start).reason {
            case .none:
                Issue.record("\(level.id): the start solves")
            case let .wrongHue(beam)?:
                #expect(!Field.beamHolds(level, beam: beam, stacks: start), "\(level.id)")
            case let .conflict(conflict)?:
                let pair: Int = Self.pairIndex(level, conflict.pair.first, conflict.pair.second)
                #expect(!Field.pairHolds(level, pair: pair, stacks: start), "\(level.id)")
            }
        }
    }
}
