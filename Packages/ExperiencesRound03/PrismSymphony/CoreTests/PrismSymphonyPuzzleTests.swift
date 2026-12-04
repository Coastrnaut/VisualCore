// PrismSymphonyPuzzleTests — feature R03-G03-01 T-R03G0301-012 (agent C) (FR-R03G0301-010; second-pass clarification
// on the puzzle contract; research D8; contracts/prism-symphony-core.md). Prism Symphony as a puzzle contract: the
// rules id; the moves in their fixed order (adjustable prisms in level order, a fixed prism skipped; −1 then +1 for
// each), always listed; `apply` wraps both ways and refuses a state of the wrong size or out of range, an unknown or
// fixed prism and a delta other than ±1; every move equals the play's turn by ±1; `isSolved` equals the field's
// judgement and an explicit recomputation on every one of the 14 states of the fixture level; and
// `PuzzleValidator.certify` gives `valid` with shortest 3 on that level with the 3-move solution P0 +1, +1, +1 (also
// under the `.solution` uniqueness promise), refuses a stated solution that does not solve, and names an illegal move.
//
// The fixture level (`PrismPuzzleFixture`) is built from the contract only. Prisms: P0 adjustable [1, 2, 3, 4, 5, 6, 7]
// (start 0), P1 fixed [4], P2 adjustable [3, 7] (start 1). Voices: A source 8, path [P0]; B source 0, path [P1];
// C source 0, path [P2]. One junction at the path ends [1, 1, 1]: major, root 0. No neighbour pair is listed and no
// prism is shared. B ends at 4, C at 3 or 7, A at 8 + t0 (mod 12), so the level is solved exactly when C is 7 (P2
// index 1) and A is 0 (t0 = 4, P0 index 3): the single solved state [3, 0, 1]. From the start [0, 0, 1] it is 3 turns
// up or 4 turns down, and any turn of P2 costs two more, so the shortest solution is 3 and it is unique.
// Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PrismSymphonyCore

/// The fixture level of the puzzle tests (see the file header of `PrismSymphonyPuzzleTests`).
enum PrismPuzzleFixture {
    /// The fixture level with the given id and budget.
    static func level(id: String, budget: Int) throws -> PrismSymphonyLevel {
        let prisms: [SpectralPrism] = [
            SpectralPrism(allowed: [1, 2, 3, 4, 5, 6, 7], start: 0),
            SpectralPrism(allowed: [4], start: 0),
            SpectralPrism(allowed: [3, 7], start: 1),
        ]
        let voices: [SpectralVoice] = [
            SpectralVoice(source: 8, path: [0]),
            SpectralVoice(source: 0, path: [1]),
            SpectralVoice(source: 0, path: [2]),
        ]
        let junctions: [ChordJunction] = [ChordJunction(at: [1, 1, 1], kind: .major, root: 0)]
        return try PrismSymphonyLevel(id: id, prisms: prisms, voices: voices, junctions: junctions, neighbours: [],
                                      budget: budget)
    }

    /// The settings of P0 index `first` and P2 index `third` (the fixed P1 at 0).
    static func settings(_ first: Int, _ third: Int) -> PrismSettings {
        PrismSettings(indices: [first, 0, third])
    }
}

@Suite struct PrismSymphonyPuzzleTests {
    typealias Puzzle = PrismSymphonyPuzzle
    typealias Level = PrismSymphonyLevel
    typealias Fixture = PrismPuzzleFixture

    /// The rules of the fixture level.
    static func puzzle(id: String = "puzzle-small") throws -> Puzzle {
        Puzzle(level: try Fixture.level(id: id, budget: 10))
    }

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = try Self.puzzle()
        #expect(puzzle.rulesID == "r03-g03-prism-symphony")
        #expect(puzzle.level.startSettings == Fixture.settings(0, 1))
        #expect(puzzle.level.adjustablePrisms == [0, 2])
    }

    @Test func movesComeInFixedOrder() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let expected: [PrismMove] = [
            PrismMove(prism: 0, delta: -1), PrismMove(prism: 0, delta: 1),
            PrismMove(prism: 2, delta: -1), PrismMove(prism: 2, delta: 1),
        ]
        let states: [PrismSettings] = [
            Fixture.settings(0, 1), Fixture.settings(6, 0), Fixture.settings(3, 1), Fixture.settings(4, 0),
        ]
        for state in states {
            let moves: [PrismMove] = puzzle.moves(in: state)
            #expect(moves == expected, "state \(state)")
        }
        let short: [PrismMove] = puzzle.moves(in: PrismSettings(indices: [0, 0]))
        #expect(short.isEmpty)
        let long: [PrismMove] = puzzle.moves(in: PrismSettings(indices: [0, 0, 0, 0]))
        #expect(long.isEmpty)
    }

    @Test func applyWrapsBothWays() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let firstDown: PrismSettings? = puzzle.apply(PrismMove(prism: 0, delta: -1), to: Fixture.settings(0, 1))
        #expect(firstDown == Fixture.settings(6, 1))
        let firstUp: PrismSettings? = puzzle.apply(PrismMove(prism: 0, delta: 1), to: Fixture.settings(6, 1))
        #expect(firstUp == Fixture.settings(0, 1))
        let plain: PrismSettings? = puzzle.apply(PrismMove(prism: 0, delta: 1), to: Fixture.settings(2, 0))
        #expect(plain == Fixture.settings(3, 0))
        let thirdUp: PrismSettings? = puzzle.apply(PrismMove(prism: 2, delta: 1), to: Fixture.settings(2, 1))
        #expect(thirdUp == Fixture.settings(2, 0))
        let thirdDown: PrismSettings? = puzzle.apply(PrismMove(prism: 2, delta: -1), to: Fixture.settings(2, 0))
        #expect(thirdDown == Fixture.settings(2, 1))
    }

    @Test func applyRefusesOffListMovesAndInvalidStates() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let up: PrismMove = PrismMove(prism: 0, delta: 1)
        let moves: [PrismMove] = [
            up, up, up, up, up, up,
            PrismMove(prism: 3, delta: 1), PrismMove(prism: -1, delta: 1), PrismMove(prism: 1, delta: 1),
            PrismMove(prism: 1, delta: -1), PrismMove(prism: 0, delta: 0), PrismMove(prism: 0, delta: 2),
            PrismMove(prism: 2, delta: -2),
        ]
        let states: [PrismSettings] = [
            PrismSettings(indices: []), PrismSettings(indices: [0, 0]), PrismSettings(indices: [0, 0, 0, 0]),
            Fixture.settings(7, 0), Fixture.settings(-1, 0), PrismSettings(indices: [0, 1, 0]),
            Fixture.settings(0, 0), Fixture.settings(0, 0), Fixture.settings(0, 0),
            Fixture.settings(0, 0), Fixture.settings(0, 0), Fixture.settings(0, 0),
            Fixture.settings(0, 0),
        ]
        #expect(moves.count == states.count)
        for index in 0..<moves.count {
            let result: PrismSettings? = puzzle.apply(moves[index], to: states[index])
            #expect(result == nil, "case \(index)")
        }
    }

    @Test func movesMatchPlayTurns() throws {
        let level: Level = try Fixture.level(id: "puzzle-play", budget: 10)
        let puzzle: Puzzle = Puzzle(level: level)
        let starts: [PrismSettings] = [Fixture.settings(0, 1), Fixture.settings(6, 0), Fixture.settings(3, 1)]
        for start in starts {
            for move in puzzle.moves(in: start) {
                var play: PrismSymphonyPlay = PrismSymphonyPlay(level: level)
                _ = play.apply(.set(prism: 0, index: start.indices[0], tick: 0))
                _ = play.apply(.set(prism: 2, index: start.indices[2], tick: 0))
                #expect(play.state.settings == start, "start \(start)")
                let result: Result<PrismSymphonyState, ActionRejected> =
                    play.apply(.turn(prism: move.prism, by: move.delta, tick: 0))
                let applied: PrismSettings? = puzzle.apply(move, to: start)
                let accepted: PrismSymphonyState? = try? result.get()
                #expect(accepted != nil, "start \(start) move \(move)")
                #expect(accepted?.settings == applied, "start \(start) move \(move)")
            }
        }
    }

    @Test func isSolvedEqualsJudgementAndRecomputation() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let firsts: [Int] = [1, 2, 3, 4, 5, 6, 7]
        let thirds: [Int] = [3, 7]
        var solved: [PrismSettings] = []
        for first in 0..<7 {
            for third in 0..<2 {
                let state: PrismSettings = Fixture.settings(first, third)
                let a: Int = (8 + firsts[first]) % 12
                let c: Int = thirds[third] % 12
                let explicit: Bool = [a, 4, c].sorted() == [0, 4, 7]
                let judged: Bool = PrismSymphonyField.judge(puzzle.level, state).isSolved
                let ruled: Bool = puzzle.isSolved(state)
                #expect(ruled == judged, "state \(state)")
                #expect(ruled == explicit, "state \(state)")
                if ruled { solved.append(state) }
            }
        }
        #expect(solved == [Fixture.settings(3, 1)])
        let wrongSize: Bool = puzzle.isSolved(PrismSettings(indices: [3, 0]))
        #expect(!wrongSize)
        let outOfRange: Bool = puzzle.isSolved(PrismSettings(indices: [3, 1, 1]))
        #expect(!outOfRange)
    }

    @Test func certifyValidWithShortestThree() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let up: PrismMove = PrismMove(prism: 0, delta: 1)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 4)
        let promises: [PuzzleUniqueness] = [.none, .solution]
        for promise in promises {
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID,
                                                                      start: Fixture.settings(0, 1),
                                                                      solution: [up, up, up], uniqueness: promise,
                                                                      budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
            #expect(certificate.verdict == .valid, "promise \(promise)")
            #expect(certificate.shortest == 3, "promise \(promise)")
            #expect(certificate.shortestPaths == 1, "promise \(promise)")
            #expect(certificate.maxBranching == 4, "promise \(promise)")
            #expect(certificate.isValid, "promise \(promise)")
        }
    }

    @Test func certifyRefusesNonSolvingSolution() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let up: PrismMove = PrismMove(prism: 0, delta: 1)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 4)
        // P0 +1 twice reaches [2, 0, 1]: A is 8 + 3 = 11, so {11, 4, 7} is not C major.
        let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID,
                                                                  start: Fixture.settings(0, 1),
                                                                  solution: [up, up], budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
        #expect(certificate.verdict == .notSolved)
        #expect(!certificate.isValid)
    }

    @Test func certifyNamesAnIllegalMove() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let up: PrismMove = PrismMove(prism: 0, delta: 1)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 4)
        let fixed: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID,
                                                                  start: Fixture.settings(0, 1),
                                                                  solution: [PrismMove(prism: 1, delta: 1), up, up, up],
                                                                  budget: budget)
        let fixedCertificate: PuzzleCertificate = PuzzleValidator.certify(fixed, rules: puzzle)
        #expect(fixedCertificate.verdict == .illegalMove(0))
        let double: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID,
                                                                   start: Fixture.settings(0, 1),
                                                                   solution: [up, PrismMove(prism: 0, delta: 2)],
                                                                   budget: budget)
        let doubleCertificate: PuzzleCertificate = PuzzleValidator.certify(double, rules: puzzle)
        #expect(doubleCertificate.verdict == .illegalMove(1))
    }
}
