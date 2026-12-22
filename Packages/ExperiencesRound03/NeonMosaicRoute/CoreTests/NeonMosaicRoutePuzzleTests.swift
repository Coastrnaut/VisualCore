// NeonMosaicRoutePuzzleTests — feature R03-G12-01 T-R03G1201-013 (agent C) (FR-R03G1201-010; User Story 5;
// SC-R03G1201-006; spec decisions 3, 4, 6 and 8; analyze amendment I1; contracts/neon-mosaic-route-core.md). Neon
// Mosaic Route as a puzzle contract: the rules id and start; the moves in their fixed order
// (`NeonMosaicRouteWave.swaps` in `CellGrid.pairs` order: both squares open and unpinned, the hues different) on every
// reachable state, equal to an independent filter of the grid's pairs; `apply` returns nil exactly where the play
// refuses the swap of that pair (pinned, not adjacent, a wall, equal hues) and otherwise the play's arrangement, and
// nil for a pair that is not (smaller, larger), off the board or not adjacent though its indices differ by 1;
// `isSolved` equals the judgement and an independent wave written here on all 720 reachable arrangements of
// `r03-g12-fx-small`, exactly one of which solves (0 5 10 / 1 8 3 / 6 11 4), and is never true on the 5,040 reachable
// arrangements of counterexample 1 (certified impossible); `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness
// `.goal` gives `valid` with shortest 4, one solved arrangement, 720 explored and branching 5 for the witness
// r2c0–r2c1, r2c1–r2c2, r1c2–r2c2, r0c2–r1c2 (SC-R03G1201-006), `.solution` holds too (exactly one shortest sequence),
// an illegal move is named and a witness that does not solve is refused; a move round-trips through its Codable form.
//
// Fixture levels (`MosaicPuzzleFixture`, values checked by the independent Python models of the specify step and of
// agent C, 2026-12-22): `small` is `r03-g12-fx-small` (3 × 3, δ 5, source 0, hues 0 5 3 / 1 8 4 / 10 6 11, pinned
// 0, 1, 4, budget 8), `walled` a 2 × 3 level with the wall r1c1 (δ 6, source r1c0, hues 0 6 6 / 0 · 0, pinned the
// source, budget 3) and `parity` counterexample 1 (`r03-g12-cx-parity`). `small` and `parity` forward to agent B's
// shared `MosaicFixtures`; the walled level is built with `NeonMosaicRouteLevel(version:id:rows:columns:walls:delta:
// source:hues:pinned:budget:certifiedImpossible:)`; arrangements with `MosaicArrangement(hues:)`. Explicit types,
// plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import NeonMosaicRouteCore

/// The fixture levels of the puzzle tests (file header).
private enum MosaicPuzzleFixture {
    typealias Level = NeonMosaicRouteLevel

    /// `r03-g12-fx-small` (agent B's shared fixture).
    static func small() throws -> Level {
        try MosaicFixtures.fxSmall()
    }

    /// A 2 × 3 level with the wall r1c1.
    static func walled() throws -> Level {
        try Level(version: 1, id: "r03-g12-puzzle-walled", rows: 2, columns: 3, walls: [4], delta: 6, source: 3,
                  hues: [0, 6, 6, 0, 0], pinned: [3], budget: 3, certifiedImpossible: false)
    }

    /// Counterexample 1 with its impossibility certificate (agent B's shared fixture).
    static func parity() throws -> Level {
        try MosaicFixtures.cxParity()
    }
}

@Suite struct NeonMosaicRoutePuzzleTests {
    typealias Puzzle = NeonMosaicRoutePuzzle
    typealias Level = NeonMosaicRouteLevel
    private typealias Fixture = MosaicPuzzleFixture

    /// The pair (first, second).
    static func p(_ first: Int, _ second: Int) -> CellPair {
        CellPair(first: first, second: second)
    }

    /// The arrangement of the given hues (one per open square, row-major).
    static func h(_ hues: [Int]) -> MosaicArrangement {
        MosaicArrangement(hues: hues)
    }

    /// The only solution of fx-small.
    static let smallSolution: [Int] = [0, 5, 10, 1, 8, 3, 6, 11, 4]

    /// The fx-small witness: r2c0–r2c1, r2c1–r2c2, r1c2–r2c2, r0c2–r1c2.
    static let witness: [CellPair] = [p(6, 7), p(7, 8), p(5, 8), p(2, 5)]

    /// Every state reachable from the start by breadth-first search in move order, in discovery order.
    static func reachable(_ puzzle: Puzzle) -> [MosaicArrangement] {
        var seen: Set<MosaicArrangement> = [puzzle.start]
        var queue: [MosaicArrangement] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: MosaicArrangement = queue[head]
            head += 1
            for candidate in puzzle.moves(in: state) {
                guard let next = puzzle.apply(candidate, to: state) else { continue }
                if !seen.contains(next) {
                    seen.insert(next)
                    queue.append(next)
                }
            }
        }
        return queue
    }

    /// The hue of every square of `level` at `state` (-1 for a wall), written independently of the kernel.
    static func board(_ level: Level, _ state: MosaicArrangement) -> [Int] {
        var result: [Int] = Array(repeating: -1, count: level.rows * level.columns)
        var index: Int = 0
        for square in 0..<(level.rows * level.columns) where !level.walls.contains(square) {
            result[square] = state.hues[index]
            index += 1
        }
        return result
    }

    /// The open orthogonal neighbours of `square`, east, south, west, north, written independently of `CellGrid`.
    static func neighbours(_ level: Level, _ square: Int) -> [Int] {
        let row: Int = square / level.columns
        let column: Int = square % level.columns
        var result: [Int] = []
        if column + 1 < level.columns { result.append(square + 1) }
        if row + 1 < level.rows { result.append(square + level.columns) }
        if column > 0 { result.append(square - 1) }
        if row > 0 { result.append(square - level.columns) }
        var open: [Int] = []
        for candidate in result where !level.walls.contains(candidate) { open.append(candidate) }
        return open
    }

    /// Whether the wave of `state` lights every open square once without a fork, written independently of the kernel
    /// (the certificate flag ignored).
    static func waveSolves(_ level: Level, _ state: MosaicArrangement) -> Bool {
        let hues: [Int] = board(level, state)
        var lit: Set<Int> = [level.source]
        var current: Int = level.source
        while true {
            let want: Int = (hues[current] + level.delta) % 12
            var candidates: [Int] = []
            for next in neighbours(level, current) where !lit.contains(next) && hues[next] == want {
                candidates.append(next)
            }
            if candidates.count != 1 { break }
            current = candidates[0]
            lit.insert(current)
        }
        return lit.count == level.rows * level.columns - level.walls.count
    }

    /// The swaps allowed at `state`, written independently: adjacent open unpinned squares of different hues, in
    /// row-major order of the smaller square, east before south.
    static func allowedSwaps(_ level: Level, _ state: MosaicArrangement) -> [CellPair] {
        let hues: [Int] = board(level, state)
        var result: [CellPair] = []
        for square in 0..<(level.rows * level.columns) {
            let column: Int = square % level.columns
            var partners: [Int] = []
            if column + 1 < level.columns { partners.append(square + 1) }
            if square + level.columns < level.rows * level.columns { partners.append(square + level.columns) }
            for other in partners {
                if hues[square] < 0 || hues[other] < 0 { continue }
                if level.pinned.contains(square) || level.pinned.contains(other) { continue }
                if hues[square] == hues[other] { continue }
                result.append(p(square, other))
            }
        }
        return result
    }

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        #expect(puzzle.rulesID == "r03-g12-neon-mosaic-route")
        #expect(puzzle.start == Self.h([0, 5, 3, 1, 8, 4, 10, 6, 11]))
        #expect(puzzle.start == puzzle.level.startArrangement)
        #expect(!puzzle.isSolved(puzzle.start))
        let other: Puzzle = Puzzle(level: try Fixture.walled())
        #expect(other.rulesID == puzzle.rulesID)
        #expect(other.start == Self.h([0, 6, 6, 0, 0]))
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = Puzzle(level: try Fixture.small())
        let startMoves: [CellPair] = [Self.p(2, 5), Self.p(3, 6), Self.p(5, 8), Self.p(6, 7), Self.p(7, 8)]
        #expect(small.moves(in: small.start) == startMoves)
        let states: [MosaicArrangement] = Self.reachable(small)
        #expect(states.count == 720)
        for state in states {
            let moves: [CellPair] = small.moves(in: state)
            #expect(moves == Self.allowedSwaps(small.level, state), "state \(state.line)")
            #expect(moves == NeonMosaicRouteWave.swaps(small.level, state), "state \(state.line)")
            // A subsequence of CellGrid.pairs, so in its order.
            var cursor: Int = 0
            let pairs: [CellPair] = small.level.grid.pairs
            for move in moves {
                while cursor < pairs.count && pairs[cursor] != move { cursor += 1 }
                #expect(cursor < pairs.count, "state \(state.line) move \(move)")
            }
            #expect(moves.count == 5, "state \(state.line)")
        }
        // The walled level: no pair touches the wall or the pinned source; equal hues are left out.
        let walled: Puzzle = Puzzle(level: try Fixture.walled())
        #expect(walled.moves(in: walled.start) == [Self.p(0, 1), Self.p(2, 5)])
        let walledStates: [MosaicArrangement] = Self.reachable(walled)
        #expect(walledStates.count == 6)
        for state in walledStates {
            #expect(walled.moves(in: state) == Self.allowedSwaps(walled.level, state), "state \(state.line)")
        }
    }

    @Test func applyRefusesExactlyWherePlayRefuses() throws {
        let small: Puzzle = Puzzle(level: try Fixture.small())
        let start: MosaicArrangement = small.start
        // Explicit refusals: not (smaller, larger), off the board, indices 1 apart across a row end, the same square,
        // pinned squares, a diagonal.
        let refused: [CellPair] = [
            Self.p(7, 6), Self.p(5, 2), Self.p(8, 9), Self.p(-1, 0), Self.p(9, 12), Self.p(2, 3), Self.p(5, 6),
            Self.p(8, 8), Self.p(0, 1), Self.p(1, 4), Self.p(3, 4), Self.p(4, 7), Self.p(3, 7), Self.p(2, 8),
        ]
        for pair in refused {
            #expect(small.apply(pair, to: start) == nil, "\(pair)")
        }
        #expect(small.apply(Self.p(6, 7), to: start) == Self.h([0, 5, 3, 1, 8, 4, 6, 10, 11]))
        #expect(small.apply(Self.p(2, 5), to: start) == Self.h([0, 5, 4, 1, 8, 3, 10, 6, 11]))

        // After several prefixes, every pair (a, b) with a < b is accepted by the play exactly when `apply` gives an
        // arrangement, and then with that arrangement and one more move.
        let prefixes: [[CellPair]] = [[], [Self.witness[0], Self.witness[1]], Self.witness]
        var accepted: Int = 0
        var refusedCount: Int = 0
        for prefix in prefixes {
            let counts: (Int, Int) = Self.compareWithPlay(small, prefix: prefix)
            accepted += counts.0
            refusedCount += counts.1
        }
        #expect(accepted == 15)
        #expect(refusedCount == 93)

        // The walled level: a pair with the wall has no id, so the play cannot name it and `apply` refuses it.
        let walled: Puzzle = Puzzle(level: try Fixture.walled())
        var walledAccepted: Int = 0
        var walledRefused: Int = 0
        let walledPrefixes: [[CellPair]] = [[], [Self.p(0, 1)]]
        for prefix in walledPrefixes {
            let counts: (Int, Int) = Self.compareWithPlay(walled, prefix: prefix)
            walledAccepted += counts.0
            walledRefused += counts.1
        }
        #expect(walledAccepted == 5)
        #expect(walledRefused == 25)
        #expect(walled.apply(Self.p(1, 2), to: walled.start) == nil)
        #expect(walled.apply(Self.p(1, 4), to: walled.start) == nil)
        #expect(walled.apply(Self.p(3, 4), to: walled.start) == nil)
        #expect(walled.apply(Self.p(4, 5), to: walled.start) == nil)
        #expect(walled.apply(Self.p(0, 3), to: walled.start) == nil)
    }

    /// Plays `prefix` on `puzzle`'s level, then compares every pair (a, b), a < b, of the board with the play: the
    /// play accepts the swap exactly when `apply` gives an arrangement, and then reaches it with one more move. A pair
    /// with a wall has no id; `apply` must refuse it. Returns (accepted, refused).
    static func compareWithPlay(_ puzzle: Puzzle, prefix: [CellPair]) -> (Int, Int) {
        let level: Level = puzzle.level
        var base: NeonMosaicRoutePlay = NeonMosaicRoutePlay(level: level)
        var tick: Int = 0
        for pair in prefix {
            let first: String = NeonMosaicRouteWave.squareID(level, square: pair.first) ?? "?"
            let second: String = NeonMosaicRouteWave.squareID(level, square: pair.second) ?? "?"
            #expect(base.apply(.swap(first: first, second: second, tick: tick)) == .success(.open), "\(pair)")
            tick += 1
        }
        #expect(base.moves == prefix.count)
        let state: MosaicArrangement = base.arrangement
        var accepted: Int = 0
        var refused: Int = 0
        let count: Int = level.rows * level.columns
        for a in 0..<count {
            for b in (a + 1)..<count {
                let applied: MosaicArrangement? = puzzle.apply(Self.p(a, b), to: state)
                guard let first = NeonMosaicRouteWave.squareID(level, square: a),
                      let second = NeonMosaicRouteWave.squareID(level, square: b) else {
                    #expect(applied == nil, "\(a) \(b)")
                    refused += 1
                    continue
                }
                var play: NeonMosaicRoutePlay = base
                let result: Result<NeonMosaicRoutePlay.Outcome, ActionRejected> =
                    play.apply(.swap(first: first, second: second, tick: tick))
                switch result {
                case .success:
                    #expect(play.arrangement == applied, "\(a) \(b)")
                    #expect(play.moves == prefix.count + 1, "\(a) \(b)")
                    accepted += 1
                case .failure(let rejection):
                    #expect(applied == nil, "\(a) \(b)")
                    let reasons: Set<ActionRejected.Reason> = [.notAdjacent, .pinnedTile, .sameHue]
                    #expect(reasons.contains(rejection.reason), "\(a) \(b)")
                    refused += 1
                }
            }
        }
        return (accepted, refused)
    }

    @Test func isSolvedEqualsJudgementOnEveryReachableState() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let states: [MosaicArrangement] = Self.reachable(puzzle)
        #expect(states.count == 720)
        #expect(states.count == puzzle.level.arrangementCount)
        var solved: [MosaicArrangement] = []
        for state in states {
            let judged: Bool = NeonMosaicRouteWave.judge(puzzle.level, state) == .solved
            #expect(puzzle.isSolved(state) == judged, "state \(state.line)")
            #expect(puzzle.isSolved(state) == Self.waveSolves(puzzle.level, state), "state \(state.line)")
            if puzzle.isSolved(state) { solved.append(state) }
        }
        #expect(solved == [Self.h(Self.smallSolution)])

        // A certified-impossible level is never solved; its wave alone never solves either (counterexample 1).
        let impossible: Puzzle = Puzzle(level: try Fixture.parity())
        let impossibleStates: [MosaicArrangement] = Self.reachable(impossible)
        #expect(impossibleStates.count == 5_040)
        for state in impossibleStates {
            #expect(!impossible.isSolved(state), "state \(state.line)")
            #expect(!Self.waveSolves(impossible.level, state), "state \(state.line)")
        }
        // The walled level: one of its 6 arrangements solves.
        let walled: Puzzle = Puzzle(level: try Fixture.walled())
        var walledSolved: [MosaicArrangement] = []
        for state in Self.reachable(walled) {
            #expect(walled.isSolved(state) == Self.waveSolves(walled.level, state), "state \(state.line)")
            if walled.isSolved(state) { walledSolved.append(state) }
        }
        #expect(walledSolved == [Self.h([6, 0, 6, 0, 0])])
    }

    @Test func certifyValidWithShortestFour() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 16)
        let promises: [PuzzleUniqueness] = [.goal, .none, .solution]
        for promise in promises {
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: Self.witness, uniqueness: promise,
                                                                      budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
            #expect(certificate.verdict == .valid, "promise \(promise)")
            #expect(certificate.isValid, "promise \(promise)")
            #expect(certificate.shortest == 4, "promise \(promise)")
            #expect(certificate.solvedStates == 1, "promise \(promise)")
            #expect(certificate.shortestPaths == 1, "promise \(promise)")
            #expect(certificate.maxBranching == 5, "promise \(promise)")
            #expect(certificate.explored == 720, "promise \(promise)")
        }
    }

    @Test func certifyNamesAnIllegalMoveAndRefusesANonSolvingWitness() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 16)
        // A pinned pair, a reversed pair and a diagonal are not moves of the level.
        let illegal: [CellPair] = [Self.p(0, 1), Self.p(7, 6), Self.p(3, 7)]
        for pair in illegal {
            var solution: [CellPair] = [pair]
            for move in Self.witness { solution.append(move) }
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: solution, budget: budget)
            #expect(PuzzleValidator.certify(level, rules: puzzle).verdict == .illegalMove(0), "\(pair)")
        }
        // A swap of equal hues is not a move: r2c0–r2c1 twice is legal, but on the walled level r0c1–r0c2 is not.
        let walled: Puzzle = Puzzle(level: try Fixture.walled())
        let same: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: walled.rulesID, start: walled.start,
                                                                 solution: [Self.p(1, 2)], budget: budget)
        #expect(PuzzleValidator.certify(same, rules: walled).verdict == .illegalMove(0))
        // Three of the four witness moves do not solve; neither does the empty witness.
        let partial: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                    solution: [Self.witness[0], Self.witness[1],
                                                                               Self.witness[2]],
                                                                    uniqueness: .goal, budget: budget)
        #expect(PuzzleValidator.certify(partial, rules: puzzle).verdict == .notSolved)
        let empty: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: [], budget: budget)
        #expect(PuzzleValidator.certify(empty, rules: puzzle).verdict == .notSolved)
        // A certified-impossible level certifies no witness.
        let parity: Puzzle = Puzzle(level: try Fixture.parity())
        let first: [CellPair] = parity.moves(in: parity.start)
        #expect(!first.isEmpty)
        let refuted: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: parity.rulesID, start: parity.start,
                                                                    solution: [first[0]], budget: budget)
        #expect(PuzzleValidator.certify(refuted, rules: parity).verdict == .notSolved)
    }

    @Test func movesRoundTripThroughCodable() throws {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        var texts: Set<String> = []
        for move in Self.witness {
            let data: Data = try encoder.encode(move)
            texts.insert(String(decoding: data, as: UTF8.self))
            #expect(try JSONDecoder().decode(CellPair.self, from: data) == move)
            #expect(try encoder.encode(move) == data)
        }
        #expect(texts.count == Self.witness.count)
        #expect(texts.contains("{\"first\":6,\"second\":7}"))
    }
}
