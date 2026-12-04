// HarmonicArchipelagoPuzzleTests — feature R03-G04-01 T-R03G0401-013 (agent C) (FR-R03G0401-010; clarification 7;
// User Story 5; contracts/harmonic-archipelago-core.md). Harmonic Archipelago as a puzzle contract: the rules id; the
// moves in their fixed order (adjustable islands in level order; for each, mode −1, mode +1, phase −1, phase +1, but
// only the controls the island has), always listed; `apply` wraps both ways and refuses a state of the wrong size or
// out of range, an unknown island, a fixed control and an amount other than ±1; every move equals the play's tune by
// ±1; `isSolved` equals the field's judgement and an explicit recomputation on every one of the 8 states of the
// small level; and `PuzzleValidator.certify` gives `valid` with shortest 3 on that level with the 3-move solution
// mode +1, phase +1, phase +1 (also under the `.goal` promise; `.solution` is not unique, because both mode moves of a
// two-mode list reach the same state), refuses a stated solution that does not solve, and names an illegal move.
//
// The small level (`ArchipelagoPuzzleFixture.small`) is the stone level of `HarmonicArchipelagoPlayTests` reduced to
// islands 0 and 1 (see that file's header for the geometry), with island 0 at modes [1, 2] (start index 1) and 4 phase
// steps (start 2). The stone above the midpoint is passed only when the midpoint rises by the full 8,192:
// sin(π n / 2) · cos(θ) = +1, i.e. n = 1 (index 0) at step 0. For n = 2 the midpoint stays on the base line and the
// nearest samples k = 3, 5 rise by at most 0.707 · 8,192 = 5,793, ≥ 2,399 below the stone; for n = 1 at steps 1, 2, 3
// the midpoint is at 0, −8,192 and 0. So the single solved state is (0, 0): from the start (1, 2) it takes one mode
// move and two phase moves, so the shortest solution is 3.
// The controls level (`ArchipelagoPuzzleFixture.controls`) has no stone, volume or clearance (solved everywhere) and
// four islands: 0 mode only, 1 fixed, 2 phase only, 3 both; it proves the move order.
// Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import HarmonicArchipelagoCore

/// The fixture levels of the puzzle tests (see the file header of `HarmonicArchipelagoPuzzleTests`).
enum ArchipelagoPuzzleFixture {
    typealias Base = ArchipelagoPlayFixture

    /// The small level with the given id and budget.
    static func small(id: String, budget: Int) throws -> HarmonicArchipelagoLevel {
        let islands: [ArchipelagoIsland] = [
            Base.island(x: -40_000, y: 0, amplitude: 8_192, modes: [1, 2], startMode: 1, steps: 4, startStep: 2),
            Base.fixedIsland(x: 40_000, y: 0),
        ]
        return try Base.make(id: id, islands: islands, bridges: [Base.bridge(0, 1)], stones: [Base.stone],
                             volumes: [], clearance: 0, budget: budget, impossible: false)
    }

    /// The controls level: island 0 mode only, 1 fixed, 2 phase only, 3 both, joined in a chain.
    static func controls(id: String) throws -> HarmonicArchipelagoLevel {
        let islands: [ArchipelagoIsland] = [
            Base.island(x: -40_000, y: 0, amplitude: 2, modes: [1, 2], startMode: 0, steps: 1, startStep: 0),
            Base.fixedIsland(x: 40_000, y: 0),
            Base.island(x: 40_000, y: 80_000, amplitude: 2, modes: [3], startMode: 0, steps: 4, startStep: 1),
            Base.island(x: -40_000, y: 80_000, amplitude: 2, modes: [1, 4, 6], startMode: 2, steps: 8,
                        startStep: 7),
        ]
        return try Base.make(id: id, islands: islands, bridges: [Base.bridge(0, 1), Base.bridge(1, 2),
                                                                 Base.bridge(2, 3)],
                             stones: [], volumes: [], clearance: 0, budget: 10, impossible: false)
    }

    /// The small level's settings: island 0 at mode index `mode` and step `step` (the fixed island 1 at 0).
    static func settings(_ mode: Int, _ step: Int) -> ArchipelagoSettings {
        ArchipelagoSettings(modes: [mode, 0], steps: [step, 0])
    }
}

@Suite struct HarmonicArchipelagoPuzzleTests {
    typealias Puzzle = HarmonicArchipelagoPuzzle
    typealias Move = HarmonicArchipelagoPuzzle.Move
    typealias Level = HarmonicArchipelagoLevel
    typealias Fixture = ArchipelagoPuzzleFixture

    /// The rules of the small level.
    static func puzzle(id: String = "puzzle-small") throws -> Puzzle {
        Puzzle(level: try Fixture.small(id: id, budget: 10))
    }

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = try Self.puzzle()
        #expect(puzzle.rulesID == "r03-g04-harmonic-archipelago")
        #expect(puzzle.start == Fixture.settings(1, 2))
        #expect(puzzle.start == HarmonicArchipelagoPlay.start(of: puzzle.level))
    }

    @Test func movesComeInFixedOrder() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let expected: [Move] = [
            Move(island: 0, phase: false, by: -1), Move(island: 0, phase: false, by: 1),
            Move(island: 0, phase: true, by: -1), Move(island: 0, phase: true, by: 1),
        ]
        let states: [ArchipelagoSettings] = [
            Fixture.settings(1, 2), Fixture.settings(0, 0), Fixture.settings(1, 3), Fixture.settings(0, 1),
        ]
        for state in states {
            #expect(puzzle.moves(in: state) == expected, "state \(state)")
        }
        let short: [Move] = puzzle.moves(in: ArchipelagoSettings(modes: [0], steps: [0]))
        #expect(short.isEmpty)
        let uneven: [Move] = puzzle.moves(in: ArchipelagoSettings(modes: [0, 0], steps: [0, 0, 0]))
        #expect(uneven.isEmpty)

        let controls: Puzzle = Puzzle(level: try Fixture.controls(id: "puzzle-controls"))
        let ordered: [Move] = [
            Move(island: 0, phase: false, by: -1), Move(island: 0, phase: false, by: 1),
            Move(island: 2, phase: true, by: -1), Move(island: 2, phase: true, by: 1),
            Move(island: 3, phase: false, by: -1), Move(island: 3, phase: false, by: 1),
            Move(island: 3, phase: true, by: -1), Move(island: 3, phase: true, by: 1),
        ]
        #expect(controls.moves(in: controls.start) == ordered)
        #expect(controls.start == ArchipelagoSettings(modes: [0, 0, 0, 2], steps: [0, 0, 1, 7]))
        #expect(controls.isSolved(controls.start))
    }

    @Test func applyWrapsBothWays() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let moves: [Move] = [
            Move(island: 0, phase: false, by: -1), Move(island: 0, phase: false, by: 1),
            Move(island: 0, phase: false, by: 1), Move(island: 0, phase: true, by: -1),
            Move(island: 0, phase: true, by: 1), Move(island: 0, phase: true, by: 1),
        ]
        let from: [ArchipelagoSettings] = [
            Fixture.settings(0, 2), Fixture.settings(1, 2), Fixture.settings(0, 2), Fixture.settings(1, 0),
            Fixture.settings(1, 3), Fixture.settings(1, 1),
        ]
        let to: [ArchipelagoSettings] = [
            Fixture.settings(1, 2), Fixture.settings(0, 2), Fixture.settings(1, 2), Fixture.settings(1, 3),
            Fixture.settings(1, 0), Fixture.settings(1, 2),
        ]
        #expect(moves.count == from.count && moves.count == to.count)
        for index in 0..<moves.count {
            #expect(puzzle.apply(moves[index], to: from[index]) == to[index], "case \(index)")
        }
        let controls: Puzzle = Puzzle(level: try Fixture.controls(id: "puzzle-controls-wrap"))
        let wrapped: ArchipelagoSettings? = controls.apply(Move(island: 3, phase: true, by: 1), to: controls.start)
        #expect(wrapped == ArchipelagoSettings(modes: [0, 0, 0, 2], steps: [0, 0, 1, 0]))
        let modeWrapped: ArchipelagoSettings? = controls.apply(Move(island: 3, phase: false, by: 1),
                                                               to: controls.start)
        #expect(modeWrapped == ArchipelagoSettings(modes: [0, 0, 0, 0], steps: [0, 0, 1, 7]))
    }

    @Test func applyRefusesOffListMovesAndInvalidStates() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let up: Move = Move(island: 0, phase: false, by: 1)
        let moves: [Move] = [
            up, up, up, up, up, up, up,
            Move(island: 2, phase: false, by: 1), Move(island: -1, phase: true, by: 1),
            Move(island: 1, phase: false, by: 1), Move(island: 1, phase: true, by: -1),
            Move(island: 0, phase: false, by: 0), Move(island: 0, phase: true, by: 2),
            Move(island: 0, phase: true, by: -2),
        ]
        let states: [ArchipelagoSettings] = [
            ArchipelagoSettings(modes: [], steps: []), ArchipelagoSettings(modes: [0], steps: [0]),
            ArchipelagoSettings(modes: [0, 0], steps: [0]), Fixture.settings(2, 0), Fixture.settings(-1, 0),
            Fixture.settings(0, 4), ArchipelagoSettings(modes: [0, 1], steps: [0, 0]),
            Fixture.settings(0, 0), Fixture.settings(0, 0), Fixture.settings(0, 0), Fixture.settings(0, 0),
            Fixture.settings(0, 0), Fixture.settings(0, 0), Fixture.settings(0, 0),
        ]
        #expect(moves.count == states.count)
        for index in 0..<moves.count {
            #expect(puzzle.apply(moves[index], to: states[index]) == nil, "case \(index)")
        }
    }

    @Test func movesMatchPlayTunes() throws {
        let level: Level = try Fixture.small(id: "puzzle-play", budget: 10)
        let puzzle: Puzzle = Puzzle(level: level)
        for mode in 0..<2 {
            for step in 0..<4 {
                let start: ArchipelagoSettings = Fixture.settings(mode, step)
                for move in puzzle.moves(in: start) {
                    var play: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: level)
                    _ = play.apply(.setMode(island: 0, index: mode, tick: 0))
                    _ = play.apply(.setPhase(island: 0, step: step, tick: 0))
                    #expect(play.settings == start, "start \(start)")
                    let action: HarmonicArchipelagoAction = move.phase
                        ? .tunePhase(island: move.island, by: move.by, tick: 0)
                        : .tuneMode(island: move.island, by: move.by, tick: 0)
                    let result: Result<ArchipelagoStatus, ActionRejected> = play.apply(action)
                    let accepted: ArchipelagoStatus? = try? result.get()
                    #expect(accepted == .playing, "start \(start) move \(move)")
                    #expect(play.settings == puzzle.apply(move, to: start), "start \(start) move \(move)")
                }
            }
        }
    }

    @Test func isSolvedEqualsJudgementAndRecomputation() throws {
        let puzzle: Puzzle = try Self.puzzle()
        var solved: [ArchipelagoSettings] = []
        for mode in 0..<2 {
            for step in 0..<4 {
                let state: ArchipelagoSettings = Fixture.settings(mode, step)
                let explicit: Bool = mode == 0 && step == 0
                let judged: Bool = HarmonicArchipelagoField.judge(puzzle.level, settings: state).isSolved
                let ruled: Bool = puzzle.isSolved(state)
                #expect(ruled == judged, "state \(state)")
                #expect(ruled == explicit, "state \(state)")
                if ruled { solved.append(state) }
            }
        }
        #expect(solved == [Fixture.settings(0, 0)])
        let wrongSize: Bool = puzzle.isSolved(ArchipelagoSettings(modes: [0], steps: [0]))
        #expect(!wrongSize)
        let outOfRange: Bool = puzzle.isSolved(ArchipelagoSettings(modes: [0, 0], steps: [0, 1]))
        #expect(!outOfRange)
    }

    @Test func certifyValidWithShortestThree() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let solution: [Move] = [
            Move(island: 0, phase: false, by: 1), Move(island: 0, phase: true, by: 1),
            Move(island: 0, phase: true, by: 1),
        ]
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 4)
        let promises: [PuzzleUniqueness] = [.none, .goal]
        for promise in promises {
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: solution, uniqueness: promise,
                                                                      budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
            #expect(certificate.verdict == .valid, "promise \(promise)")
            #expect(certificate.shortest == 3, "promise \(promise)")
            #expect(certificate.solvedStates == 1, "promise \(promise)")
            #expect(certificate.maxBranching == 4, "promise \(promise)")
            #expect(certificate.explored == 8, "promise \(promise)")
            #expect(certificate.isValid, "promise \(promise)")
        }
        // Both mode moves of the two-mode list reach the same state, so the shortest path is not unique.
        let strict: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                   solution: solution, uniqueness: .solution,
                                                                   budget: budget)
        let strictCertificate: PuzzleCertificate = PuzzleValidator.certify(strict, rules: puzzle)
        #expect(strictCertificate.verdict == .notUnique)
        #expect(strictCertificate.shortest == 3)
    }

    @Test func certifyRefusesNonSolvingSolution() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 4)
        // Mode +1 and phase +1 reach (0, 3): n = 1 at a quarter turn leaves the midpoint on the base line.
        let solution: [Move] = [Move(island: 0, phase: false, by: 1), Move(island: 0, phase: true, by: 1)]
        let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: solution, budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
        #expect(certificate.verdict == .notSolved)
        #expect(!certificate.isValid)
    }

    @Test func certifyNamesAnIllegalMove() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 4)
        let mode: Move = Move(island: 0, phase: false, by: 1)
        let phase: Move = Move(island: 0, phase: true, by: 1)
        let fixed: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: [Move(island: 1, phase: true, by: 1),
                                                                             mode, phase, phase],
                                                                  budget: budget)
        #expect(PuzzleValidator.certify(fixed, rules: puzzle).verdict == .illegalMove(0))
        let double: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                   solution: [mode, Move(island: 0, phase: true,
                                                                                         by: 2)],
                                                                   budget: budget)
        #expect(PuzzleValidator.certify(double, rules: puzzle).verdict == .illegalMove(1))
    }
}
