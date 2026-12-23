// WavefrontWeaverPuzzleTests — feature R03-G18-01 T-R03G1801-013 (agent C) (FR-R03G1801-010; User Story 5;
// SC-R03G1801-006; research S5; contracts/wavefront-weaver-core.md). Wavefront Weaver as a puzzle contract: the rules
// id and start; the moves in their fixed order (`WavefrontWeaverField.moves`: per source in order its free axis moves
// in `LatticeAxis` order if movable, then turn +1 and −1 if tunable) on every one of the 3,264 reachable states of
// `r03-g18-fx-small`, equal to the fixtures' independent plain list; `apply` returns nil exactly where the play
// refuses the move or turn of that source (a rock, another source, the lattice edge, an anchored source, a locked dial;
// a source index past the last and a negative one have no id and are refused too) and otherwise the play's state;
// `isSolved` equals `physicalJudge == .woven` (and the plain judgement) on all 3,264 reachable states of the fixture,
// exactly one of which weaves (`0,0,1p4;2,2,0p0`), on the 144 of counterexample 2 (one weaves: both phases 11), the 12
// of counterexample 3 (one weaves: phase 11) and is never true on the 36 of counterexample 1; the test's own
// breadth-first search finds the solution 4 steps away by exactly 6 shortest sequences, the farthest state 16 steps
// away and 2,680 states within 10 steps; `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`,
// `FairnessBudget(maxLength: 10)` and the witness (s1 +y, s1 +y, s1 turn +1, s1 turn +1) gives `valid` with shortest
// 4, one solved state, branching 11 and a saturated path count of 2 (SC-R03G1801-006); `.solution` is `notUnique`
// (6 shortest sequences); counterexamples 2 and 3 and `r03-g18-line` certify under `.solution` with one shortest path;
// an illegal move is named and a witness that does not solve is refused.
//
// NOTE for the lead (explored count, research S5): `explored` is the number of states the validator discovers within
// `maxLength` steps (a solved state is not expanded). Agent C's Python port of `PuzzleValidator.certify` over the
// lead's model.py (2026-12-23) gives 2,680 at maxLength 10, equal to the model's breadth-first count within 10 steps
// (the neighbours of the solution are all reached another way), with maxBranching 11; counterexample 2 gives 139 (of
// 144), counterexample 3 and `r03-g18-line` 12. The fx value is read from the first host run through
// `checkPin("explored", …, "RECORD")` and compared with 2,680 there; a difference is traced, not pinned blindly.
//
// ASSUMPTIONS (agent B's fixtures, binding names of the brief): `WeaverFixtures.fxSmall()`, `.cxParity()`,
// `.cxCoherence()`, `.cxWrap()`, `.line()` throw `WavefrontWeaverError`, read only in `WeaverPuzzleFixture`;
// `WeaverFixtures.plainMoves(_:_:)` lists (source, kind "move" or "turn", arg) in contract order,
// `.plainReachable(_:limit:)` every reachable state in breadth-first order, `.plainJudge(_:_:)` the physical
// judgement text, `.checkPin(_:_:_:)` takes (label, actual, pinned). Moves with `WeaveMove.move(source:axis:)` and
// `WeaveMove.turn(DialTurn(control:direction:))`. Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import WavefrontWeaverCore

/// The fixture levels of the puzzle tests; the only place that names agent B's fixture API.
private enum WeaverPuzzleFixture {
    typealias Level = WavefrontWeaverLevel

    /// `r03-g18-fx-small`.
    static func small() throws -> Level { try WeaverFixtures.fxSmall() }
    /// Counterexample 1, certified impossible.
    static func parity() throws -> Level { try WeaverFixtures.cxParity() }
    /// Counterexample 2, one state weaves.
    static func coherence() throws -> Level { try WeaverFixtures.cxCoherence() }
    /// Counterexample 3, one state weaves.
    static func wrap() throws -> Level { try WeaverFixtures.cxWrap() }
    /// `r03-g18-line`, one anchored source, one state weaves.
    static func line() throws -> Level { try WeaverFixtures.line() }
    /// The independent move list of `state` as (source, kind, arg).
    static func plainMoves(_ level: Level, _ state: WeaveState) -> [(source: Int, kind: String, arg: Int)] {
        WeaverFixtures.plainMoves(level, state)
    }
    /// The independent breadth-first list of reachable states (nil above `limit`).
    static func plainReachable(_ level: Level, limit: Int) -> [WeaveState]? {
        WeaverFixtures.plainReachable(level, limit: limit)
    }
    /// The independent physical judgement text.
    static func plainJudge(_ level: Level, _ state: WeaveState) -> String { WeaverFixtures.plainJudge(level, state) }
    /// Checks `actual` against `pinned` by the "RECORD" rule (agent B's shared `checkPin`).
    static func checkPin(_ label: String, _ actual: String, _ pinned: String) {
        WeaverFixtures.checkPin(label, actual, pinned)
    }
}

@Suite struct WavefrontWeaverPuzzleTests {
    typealias Puzzle = WavefrontWeaverPuzzle
    typealias Level = WavefrontWeaverLevel
    typealias Field = WavefrontWeaverField
    private typealias Fixture = WeaverPuzzleFixture

    /// The validator's explored count on fx-small at maxLength 10: "RECORD" until the first host run is compared with
    /// the model's 2,680 (file header); then the lead pins it.
    static let pinnedExplored: String = "2680"

    /// The phase step of source `control` by `direction` (+1 or −1); traps on any other direction.
    static func t(_ control: Int, _ direction: Int) -> WeaveMove {
        guard let turn = DialTurn(control: control, direction: direction) else {
            preconditionFailure("direction \(direction) is not +1 or -1")
        }
        return .turn(turn)
    }

    /// The move of source `source` along `axis`.
    static func m(_ source: Int, _ axis: LatticeAxis) -> WeaveMove {
        .move(source: source, axis: axis)
    }

    /// The only woven state of fx-small.
    static let smallSolution: String = "0,0,1p4;2,2,0p0"

    /// The fx-small witness written out: s1 +y twice, s1 turn +1 twice.
    static let witness: [WeaveMove] = [m(1, .plusY), m(1, .plusY), t(1, 1), t(1, 1)]

    /// `plain`'s (source, kind, arg) list as moves; nil entries for an unknown kind, axis or direction.
    static func converted(_ plain: [(source: Int, kind: String, arg: Int)]) -> [WeaveMove?] {
        var result: [WeaveMove?] = []
        for entry in plain {
            if entry.kind == "move", let axis = LatticeAxis(rawValue: entry.arg) {
                result.append(.move(source: entry.source, axis: axis))
            } else if entry.kind == "turn", let turn = DialTurn(control: entry.source, direction: entry.arg) {
                result.append(.turn(turn))
            } else {
                result.append(nil)
            }
        }
        return result
    }

    /// Every state reachable from the start by breadth-first search in move order, in discovery order.
    static func reachable(_ puzzle: Puzzle) -> [WeaveState] {
        var seen: Set<WeaveState> = [puzzle.start]
        var queue: [WeaveState] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: WeaveState = queue[head]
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

    /// The breadth-first distance of every reachable state and the number of shortest move sequences to it, counted
    /// independently of the validator (no saturation, solved states expanded too).
    static func distancesAndCounts(_ puzzle: Puzzle) -> ([WeaveState: Int], [WeaveState: Int]) {
        var distance: [WeaveState: Int] = [puzzle.start: 0]
        var count: [WeaveState: Int] = [puzzle.start: 1]
        var queue: [WeaveState] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: WeaveState = queue[head]
            head += 1
            let here: Int = distance[state] ?? 0
            let ways: Int = count[state] ?? 0
            for move in puzzle.moves(in: state) {
                guard let next = puzzle.apply(move, to: state) else { continue }
                if let known = distance[next] {
                    if known == here + 1 { count[next] = (count[next] ?? 0) + ways }
                } else {
                    distance[next] = here + 1
                    count[next] = ways
                    queue.append(next)
                }
            }
        }
        return (distance, count)
    }

    /// The play action of `move` on `tick`, with the canonical source id (`s<k>`, also for a source past the last).
    static func action(_ move: WeaveMove, tick: Int) -> WavefrontWeaverAction {
        switch move {
        case .move(let source, let axis): .move(source: "s\(source)", axis: axis.rawValue, tick: tick)
        case .turn(let turn): .turn(source: "s\(turn.control)", direction: turn.direction, tick: tick)
        }
    }

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        #expect(puzzle.rulesID == "r03-g18-wavefront-weaver")
        #expect(puzzle.start.line == "0,0,1p4;2,0,0p10")
        #expect(puzzle.start == puzzle.level.startState)
        #expect(!puzzle.isSolved(puzzle.start))
        let other: Puzzle = Puzzle(level: try Fixture.coherence())
        #expect(other.rulesID == puzzle.rulesID)
        #expect(other.start.line == "0,0,0p11;2,0,0p0")
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = Puzzle(level: try Fixture.small())
        let startMoves: [WeaveMove] = [
            Self.m(0, .plusX), Self.m(0, .minusZ), Self.m(1, .plusY), Self.m(1, .plusZ), Self.m(1, .minusX),
            Self.t(1, 1), Self.t(1, -1),
        ]
        #expect(small.moves(in: small.start) == startMoves)
        #expect(Field.moves(small.level, small.start) == startMoves)
        let plainStart: [WeaveMove?] = Self.converted(Fixture.plainMoves(small.level, small.start))
        #expect(plainStart == startMoves.map { Optional($0) })
        let states: [WeaveState] = Self.reachable(small)
        #expect(states.count == 3_264)
        let plain: [WeaveState]? = Fixture.plainReachable(small.level, limit: 4_096)
        #expect(plain?.count == 3_264)
        #expect(Set(states) == Set(plain ?? []))
        var mismatches: Int = 0
        var widest: Int = 0
        for state in states {
            let moves: [WeaveMove] = small.moves(in: state)
            let expected: [WeaveMove?] = Self.converted(Fixture.plainMoves(small.level, state))
            if moves.map({ Optional($0) }) != expected {
                mismatches += 1
                Issue.record("moves differ at \(state.line)")
            }
            if moves.count > widest { widest = moves.count }
            // The locked dial of s0 keeps phase 4 in every reachable state.
            #expect(state.phases.count == 2 && state.phases[0] == 4, "state \(state.line)")
        }
        #expect(mismatches == 0)
        #expect(widest == 11)
        // Counterexample 2: two anchored, tunable sources, the same four turns in every state.
        let coherence: Puzzle = Puzzle(level: try Fixture.coherence())
        let turns: [WeaveMove] = [Self.t(0, 1), Self.t(0, -1), Self.t(1, 1), Self.t(1, -1)]
        let coherenceStates: [WeaveState] = Self.reachable(coherence)
        #expect(coherenceStates.count == 144)
        for state in coherenceStates {
            #expect(coherence.moves(in: state) == turns, "state \(state.line)")
        }
    }

    @Test func applyRefusesExactlyWherePlayRefuses() throws {
        let small: Puzzle = Puzzle(level: try Fixture.small())
        let start: WeaveState = small.start
        // Explicit refusals at the start: the rock, the lattice edge, the locked dial, sources of no index.
        let refused: [WeaveMove] = [
            Self.m(0, .plusY), Self.m(0, .plusZ), Self.m(0, .minusX), Self.m(0, .minusY), Self.m(1, .plusX),
            Self.m(1, .minusY), Self.m(1, .minusZ), Self.t(0, 1), Self.t(0, -1), Self.m(2, .plusX), Self.m(-1, .plusX),
            Self.t(2, 1), Self.t(-1, -1), Self.m(100, .minusZ),
        ]
        for move in refused {
            #expect(small.apply(move, to: start) == nil, "\(move)")
        }
        #expect(small.apply(Self.m(1, .plusY), to: start)?.line == "0,0,1p4;2,1,0p10")
        #expect(small.apply(Self.m(0, .minusZ), to: start)?.line == "0,0,0p4;2,0,0p10")
        // The dial wraps: 10 + 2 = 0 and 0 − 1 = 11.
        let up: WeaveState? = small.apply(Self.t(1, 1), to: start)
        #expect(up?.line == "0,0,1p4;2,0,0p11")
        if let up {
            #expect(small.apply(Self.t(1, 1), to: up)?.line == "0,0,1p4;2,0,0p0")
        }

        // After several prefixes, every source, every axis and both turns are accepted by the play exactly when
        // `apply` gives a state, and then with that state and one more step.
        let prefixes: [[WeaveMove]] = [[], [Self.witness[0], Self.witness[1]], Self.witness]
        var accepted: Int = 0
        var refusedCount: Int = 0
        for prefix in prefixes {
            let counts: (Int, Int) = Self.compareWithPlay(small, prefix: prefix)
            accepted += counts.0
            refusedCount += counts.1
        }
        #expect(accepted == 21)
        #expect(refusedCount == 27)

        // Counterexample 2 (both sources anchored) and `r03-g18-line` (one anchored source).
        let coherence: Puzzle = Puzzle(level: try Fixture.coherence())
        let coherenceCounts: (Int, Int) = Self.compareWithPlay(coherence, prefix: [])
        #expect(coherenceCounts.0 == 4)
        #expect(coherenceCounts.1 == 12)
        let line: Puzzle = Puzzle(level: try Fixture.line())
        let lineCounts: (Int, Int) = Self.compareWithPlay(line, prefix: [])
        #expect(lineCounts.0 == 2)
        #expect(lineCounts.1 == 6)
        #expect(line.apply(Self.m(0, .plusX), to: line.start) == nil)
    }

    /// Plays `prefix` on `puzzle`'s level, then compares every source 0 … n − 1 of the level along every axis and in
    /// both turn directions with the play: the play accepts exactly when `apply` gives a state, and then reaches it
    /// with one more step; a refusal is a blocked cell, an anchored source or a locked dial. The source past the last
    /// and source −1 have no id and are refused by both. Returns (accepted, refused) over the sources 0 … n − 1.
    static func compareWithPlay(_ puzzle: Puzzle, prefix: [WeaveMove]) -> (Int, Int) {
        let level: Level = puzzle.level
        var base: WavefrontWeaverPlay = WavefrontWeaverPlay(level: level)
        var tick: Int = 0
        for move in prefix {
            let result: Result<WavefrontWeaverPlay.Outcome, ActionRejected> =
                base.apply(Self.action(move, tick: tick))
            #expect(result == .success(.open), "\(move)")
            tick += 1
        }
        #expect(base.moves == prefix.count)
        let state: WeaveState = base.state
        let count: Int = level.sourceCells.count
        var candidates: [WeaveMove] = []
        for source in 0..<count {
            for axis in LatticeAxis.allCases { candidates.append(Self.m(source, axis)) }
            candidates.append(Self.t(source, 1))
            candidates.append(Self.t(source, -1))
        }
        // The source past the last and a negative source.
        for source in [count, -1] {
            #expect(Field.sourceID(level, source: source) == nil, "source \(source)")
            let outside: [WeaveMove] = [Self.m(source, .plusX), Self.t(source, 1), Self.t(source, -1)]
            for move in outside {
                var play: WavefrontWeaverPlay = base
                let result: Result<WavefrontWeaverPlay.Outcome, ActionRejected> =
                    play.apply(Self.action(move, tick: tick))
                #expect(result == .failure(ActionRejected(reason: .unknownSource)), "\(move)")
                #expect(puzzle.apply(move, to: state) == nil, "\(move)")
            }
        }
        let refusals: Set<ActionRejected.Reason> = [.blockedCell, .anchoredSource, .lockedPhase]
        var accepted: Int = 0
        var refused: Int = 0
        for move in candidates {
            let applied: WeaveState? = puzzle.apply(move, to: state)
            #expect((applied != nil) == puzzle.moves(in: state).contains(move), "\(move)")
            var play: WavefrontWeaverPlay = base
            let result: Result<WavefrontWeaverPlay.Outcome, ActionRejected> = play.apply(Self.action(move, tick: tick))
            switch result {
            case .success:
                #expect(play.state == applied, "\(move)")
                #expect(play.moves == prefix.count + 1, "\(move)")
                accepted += 1
            case .failure(let rejection):
                #expect(applied == nil, "\(move)")
                #expect(refusals.contains(rejection.reason), "\(move) \(rejection.reason)")
                refused += 1
            }
        }
        return (accepted, refused)
    }

    @Test func isSolvedEqualsPhysicalJudgementOnEveryReachableState() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let states: [WeaveState] = Self.reachable(puzzle)
        #expect(states.count == 3_264)
        var solved: [String] = []
        for state in states {
            let physical: Bool = Field.physicalJudge(puzzle.level, state) == .woven
            #expect(puzzle.isSolved(state) == physical, "state \(state.line)")
            #expect(puzzle.isSolved(state) == (Field.judge(puzzle.level, state) == .woven), "state \(state.line)")
            #expect(puzzle.isSolved(state) == (Fixture.plainJudge(puzzle.level, state) == "woven"), "\(state.line)")
            if puzzle.isSolved(state) { solved.append(state.line) }
        }
        #expect(solved == [Self.smallSolution])

        // Counterexample 2: exactly one of its 144 states weaves (both phases 11).
        let coherence: Puzzle = Puzzle(level: try Fixture.coherence())
        var coherenceSolved: [String] = []
        for state in Self.reachable(coherence) {
            #expect(coherence.isSolved(state) == (Field.physicalJudge(coherence.level, state) == .woven))
            if coherence.isSolved(state) { coherenceSolved.append(state.line) }
        }
        #expect(coherenceSolved == ["0,0,0p11;2,0,0p11"])

        // Counterexample 3: exactly one of its 12 states weaves (phase 11).
        let wrap: Puzzle = Puzzle(level: try Fixture.wrap())
        let wrapStates: [WeaveState] = Self.reachable(wrap)
        #expect(wrapStates.count == 12)
        var wrapSolved: [String] = []
        for state in wrapStates where wrap.isSolved(state) { wrapSolved.append(state.line) }
        #expect(wrapSolved == ["0,0,0p11"])

        // Counterexample 1 is never woven, physically or by the certificate.
        let parity: Puzzle = Puzzle(level: try Fixture.parity())
        let parityStates: [WeaveState] = Self.reachable(parity)
        #expect(parityStates.count == 36)
        for state in parityStates {
            #expect(!parity.isSolved(state), "state \(state.line)")
            #expect(Field.judge(parity.level, state) == .impossible, "state \(state.line)")
            #expect(Field.physicalJudge(parity.level, state) != .woven, "state \(state.line)")
        }
    }

    @Test func ownSearchCountsSixShortestSequences() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let result: ([WeaveState: Int], [WeaveState: Int]) = Self.distancesAndCounts(puzzle)
        #expect(result.0.count == 3_264)
        var solution: WeaveState?
        for state in result.0.keys where state.line == Self.smallSolution { solution = state }
        guard let solution else {
            Issue.record("the solution is not reachable")
            return
        }
        #expect(result.0[solution] == 4)
        #expect(result.1[solution] == 6)
        var farthest: Int = 0
        for value in result.0.values where value > farthest { farthest = value }
        #expect(farthest == 16)
        var withinTen: Int = 0
        for value in result.0.values where value <= 10 { withinTen += 1 }
        #expect(withinTen == 2_680)
        // States per distance 0 … 16.
        var perDistance: [Int] = Array(repeating: 0, count: 17)
        for value in result.0.values where value < 17 { perDistance[value] += 1 }
        let expected: [Int] = [1, 7, 27, 68, 145, 254, 369, 455, 487, 469, 398, 290, 174, 82, 30, 7, 1]
        #expect(perDistance == expected)
        // 6 = 4! / (2! · 2!): the orders of the witness's two moves and two turns.
        let orders: Int = 24 / 4
        #expect(orders == 6)
        // The witness replays to the solution.
        var state: WeaveState = puzzle.start
        for move in Self.witness {
            guard let next = puzzle.apply(move, to: state) else {
                Issue.record("witness move \(move) refused")
                return
            }
            state = next
        }
        #expect(state == solution)
        #expect(puzzle.isSolved(state))
    }

    @Test func certifyValidWithShortestFour() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let budget: FairnessBudget = try FairnessBudget(maxLength: 10)
        let promises: [PuzzleUniqueness] = [.goal, .none]
        var explored: [Int] = []
        for promise in promises {
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: Self.witness, uniqueness: promise,
                                                                      budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
            #expect(certificate.verdict == .valid, "promise \(promise)")
            #expect(certificate.isValid, "promise \(promise)")
            #expect(certificate.shortest == 4, "promise \(promise)")
            #expect(certificate.solvedStates == 1, "promise \(promise)")
            #expect(certificate.shortestPaths == 2, "promise \(promise)")
            #expect(certificate.maxBranching == 11, "promise \(promise)")
            explored.append(certificate.explored)
        }
        #expect(explored.count == 2)
        #expect(explored[0] == explored[1])
        // The model gives 2,680 (file header); read from the first host run and compared there.
        print("WavefrontWeaverPuzzleTests explored at maxLength 10: \(explored[0]) (model 2680)")
        Fixture.checkPin("explored", String(explored[0]), Self.pinnedExplored)
        // 6 sequences share the shortest length, so the solution promise does not hold.
        let solution: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                     solution: Self.witness, uniqueness: .solution,
                                                                     budget: budget)
        let notUnique: PuzzleCertificate = PuzzleValidator.certify(solution, rules: puzzle)
        #expect(notUnique.verdict == .notUnique)
        #expect(notUnique.shortest == 4)
    }

    @Test func certifyCounterexamplesTwoAndThreeAndTheLine() throws {
        let budget: FairnessBudget = try FairnessBudget(maxLength: 10)
        // Counterexample 2: source 1's dial one step down (0 → 11), the only shortest path.
        let coherence: Puzzle = Puzzle(level: try Fixture.coherence())
        let coherenceLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: coherence.rulesID,
                                                                          start: coherence.start,
                                                                          solution: [Self.t(1, -1)],
                                                                          uniqueness: .solution, budget: budget)
        let coherenceCertificate: PuzzleCertificate = PuzzleValidator.certify(coherenceLevel, rules: coherence)
        #expect(coherenceCertificate.verdict == .valid)
        #expect(coherenceCertificate.shortest == 1)
        #expect(coherenceCertificate.solvedStates == 1)
        #expect(coherenceCertificate.shortestPaths == 1)
        #expect(coherenceCertificate.maxBranching == 4)
        #expect(coherenceCertificate.explored == 139)
        // Counterexample 3: the dial one step down across the wrap (0 → 11).
        let wrap: Puzzle = Puzzle(level: try Fixture.wrap())
        let wrapLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: wrap.rulesID, start: wrap.start,
                                                                      solution: [Self.t(0, -1)],
                                                                      uniqueness: .solution, budget: budget)
        let wrapCertificate: PuzzleCertificate = PuzzleValidator.certify(wrapLevel, rules: wrap)
        #expect(wrapCertificate.verdict == .valid)
        #expect(wrapCertificate.shortest == 1)
        #expect(wrapCertificate.solvedStates == 1)
        #expect(wrapCertificate.shortestPaths == 1)
        #expect(wrapCertificate.maxBranching == 2)
        #expect(wrapCertificate.explored == 12)
        // `r03-g18-line`: the dial four steps up (0 → 4), one sequence.
        let line: Puzzle = Puzzle(level: try Fixture.line())
        let lineWitness: [WeaveMove] = [Self.t(0, 1), Self.t(0, 1), Self.t(0, 1), Self.t(0, 1)]
        let lineLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: line.rulesID, start: line.start,
                                                                      solution: lineWitness, uniqueness: .solution,
                                                                      budget: budget)
        let lineCertificate: PuzzleCertificate = PuzzleValidator.certify(lineLevel, rules: line)
        #expect(lineCertificate.verdict == .valid)
        #expect(lineCertificate.shortest == 4)
        #expect(lineCertificate.solvedStates == 1)
        #expect(lineCertificate.shortestPaths == 1)
        #expect(lineCertificate.maxBranching == 2)
        #expect(lineCertificate.explored == 12)
    }

    @Test func certifyNamesAnIllegalMoveAndRefusesANonSolvingWitness() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let budget: FairnessBudget = try FairnessBudget(maxLength: 10)
        // The rock, the lattice edge, the locked dial and sources of no index are not moves of the start.
        let illegal: [WeaveMove] = [Self.m(0, .plusY), Self.m(1, .minusY), Self.t(0, 1), Self.m(2, .plusX),
                                    Self.t(-1, 1)]
        for move in illegal {
            var solution: [WeaveMove] = [move]
            for step in Self.witness { solution.append(step) }
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: solution, budget: budget)
            #expect(PuzzleValidator.certify(level, rules: puzzle).verdict == .illegalMove(0), "\(move)")
        }
        // Three of the four witness steps do not weave; neither does the empty witness.
        let partial: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                    solution: Array(Self.witness.prefix(3)),
                                                                    uniqueness: .goal, budget: budget)
        #expect(PuzzleValidator.certify(partial, rules: puzzle).verdict == .notSolved)
        let empty: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: [], budget: budget)
        #expect(PuzzleValidator.certify(empty, rules: puzzle).verdict == .notSolved)
        // Counterexample 1 certifies no witness: its start (only (2,0,0) peaks) and s0 +x (only (1,0,0) peaks).
        let parity: Puzzle = Puzzle(level: try Fixture.parity())
        #expect(parity.moves(in: parity.start) == [Self.m(0, .plusX), Self.t(0, 1), Self.t(0, -1)])
        let refuted: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: parity.rulesID, start: parity.start,
                                                                    solution: [Self.m(0, .plusX)], budget: budget)
        #expect(PuzzleValidator.certify(refuted, rules: parity).verdict == .notSolved)
    }
}
