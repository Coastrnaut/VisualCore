// RippleClockworkPuzzleTests — feature R03-G02-01 T-R03G0201-009 (agent B) (FR-R03G0201-010; second-pass
// clarification on the puzzle contract; research D7; contracts/ripple-clockwork-core.md). Ripple Clockwork as a puzzle
// contract: the rules id; the moves in their fixed order (dials, then selectors; −1 then +1 for each), always listed;
// `apply` wraps a dial both ways, returns nil past either ratio end and refuses a state of the wrong size or out of
// range, an unknown control, a zero dial delta and a ratio delta other than ±1; every move equals the play's turn or
// shift (nil exactly where the play refuses the shift as ratioOutOfRange); `isSolved` equals the field's judgement on
// every one of the 96 states of the fixture level; and `PuzzleValidator.certify` gives `valid` with shortest 3 on that
// level with the 3-move solution dial +1, dial +1, ratio +1, refuses a stated solution that does not solve, and names
// an illegal first move. The fixture level is `ClockPlayFixture` (see `RippleClockworkPlayTests`): exactly the settings
// (step 2, ratio index 1) and (step 2, ratio index 2) solve, and the nearer of them is 3 moves from the start (0, 0).
// Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import RippleClockworkCore

@Suite struct RippleClockworkPuzzleTests {
    typealias Puzzle = RippleClockworkPuzzle
    typealias Level = RippleClockworkLevel
    typealias Fixture = ClockPlayFixture

    /// The rules of the fixture level.
    static func puzzle(id: String = "puzzle-small") throws -> Puzzle {
        Puzzle(level: try Fixture.level(id: id, budget: 10))
    }

    @Test func rulesID() throws {
        let puzzle: Puzzle = try Self.puzzle()
        #expect(puzzle.rulesID == "r03-g02-ripple-clockwork")
    }

    @Test func movesComeInFixedOrder() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let expected: [ClockMove] = [
            ClockMove(control: 0, delta: -1), ClockMove(control: 0, delta: 1),
            ClockMove(control: 1, delta: -1), ClockMove(control: 1, delta: 1),
        ]
        let states: [ClockSettings] = [
            Fixture.settings(0, 0), Fixture.settings(31, 2), Fixture.settings(2, 1), Fixture.settings(17, 0),
        ]
        for state in states {
            let moves: [ClockMove] = puzzle.moves(in: state)
            #expect(moves == expected, "state \(state)")
        }
        let noRatio: [ClockMove] = puzzle.moves(in: ClockSettings(dialSteps: [0], ratioIndices: []))
        #expect(noRatio.isEmpty)
        let twoDials: [ClockMove] = puzzle.moves(in: ClockSettings(dialSteps: [0, 0], ratioIndices: [0]))
        #expect(twoDials.isEmpty)
    }

    @Test func applyWrapsAndStopsAtRatioEnds() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let dialDown: ClockSettings? = puzzle.apply(ClockMove(control: 0, delta: -1), to: Fixture.settings(0, 1))
        #expect(dialDown == Fixture.settings(31, 1))
        let dialUp: ClockSettings? = puzzle.apply(ClockMove(control: 0, delta: 1), to: Fixture.settings(31, 1))
        #expect(dialUp == Fixture.settings(0, 1))
        let plain: ClockSettings? = puzzle.apply(ClockMove(control: 0, delta: 1), to: Fixture.settings(5, 2))
        #expect(plain == Fixture.settings(6, 2))
        let ratioUp: ClockSettings? = puzzle.apply(ClockMove(control: 1, delta: 1), to: Fixture.settings(5, 0))
        #expect(ratioUp == Fixture.settings(5, 1))
        let ratioDown: ClockSettings? = puzzle.apply(ClockMove(control: 1, delta: -1), to: Fixture.settings(5, 2))
        #expect(ratioDown == Fixture.settings(5, 1))

        let belowFirst: ClockSettings? = puzzle.apply(ClockMove(control: 1, delta: -1), to: Fixture.settings(5, 0))
        #expect(belowFirst == nil)
        let aboveLast: ClockSettings? = puzzle.apply(ClockMove(control: 1, delta: 1), to: Fixture.settings(5, 2))
        #expect(aboveLast == nil)
    }

    @Test func applyRefusesBadInput() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let up: ClockMove = ClockMove(control: 0, delta: 1)
        let refusals: [(ClockMove, ClockSettings)] = [
            (up, ClockSettings(dialSteps: [], ratioIndices: [0])),
            (up, ClockSettings(dialSteps: [0, 0], ratioIndices: [0])),
            (up, ClockSettings(dialSteps: [0], ratioIndices: [])),
            (up, Fixture.settings(32, 0)),
            (up, Fixture.settings(-1, 0)),
            (up, Fixture.settings(0, 3)),
            (ClockMove(control: 2, delta: 1), Fixture.settings(0, 0)),
            (ClockMove(control: -1, delta: 1), Fixture.settings(0, 0)),
            (ClockMove(control: 0, delta: 0), Fixture.settings(0, 0)),
            (ClockMove(control: 0, delta: 33), Fixture.settings(0, 0)),
            (ClockMove(control: 1, delta: 0), Fixture.settings(0, 1)),
            (ClockMove(control: 1, delta: 2), Fixture.settings(0, 0)),
        ]
        for index in 0..<refusals.count {
            let (move, state): (ClockMove, ClockSettings) = refusals[index]
            let result: ClockSettings? = puzzle.apply(move, to: state)
            #expect(result == nil, "case \(index)")
        }
    }

    @Test func movesMatchPlayActions() throws {
        let level: Level = try Fixture.level(id: "puzzle-play", budget: 10)
        let puzzle: Puzzle = Puzzle(level: level)
        let starts: [ClockSettings] = [Fixture.settings(0, 0), Fixture.settings(31, 2)]
        for start in starts {
            for move in puzzle.moves(in: start) {
                var play: RippleClockworkPlay = RippleClockworkPlay(level: level)
                _ = play.apply(.set(dial: 0, step: start.dialSteps[0], tick: 0))
                let shiftsUp: Int = start.ratioIndices[0]
                for _ in 0..<shiftsUp { _ = play.apply(.shift(selector: 0, by: 1, tick: 0)) }
                #expect(play.state.settings == start, "start \(start)")
                let action: RippleClockworkAction = move.control == 0
                    ? .turn(dial: 0, by: move.delta, tick: 0)
                    : .shift(selector: move.control - 1, by: move.delta, tick: 0)
                let result: Result<RippleClockworkState, ActionRejected> = play.apply(action)
                let applied: ClockSettings? = puzzle.apply(move, to: start)
                switch result {
                case .success(let state):
                    #expect(state.settings == applied, "start \(start) move \(move)")
                case .failure(let rejection):
                    #expect(applied == nil, "start \(start) move \(move)")
                    #expect(rejection == ActionRejected(reason: .ratioOutOfRange, cue: .lockGear))
                }
            }
        }
    }

    @Test func isSolvedEqualsJudgement() throws {
        let puzzle: Puzzle = try Self.puzzle()
        var solved: [ClockSettings] = []
        for step in 0..<32 {
            for ratio in 0..<3 {
                let state: ClockSettings = Fixture.settings(step, ratio)
                let judged: Bool = RippleClockworkField.judge(puzzle.level, state).isSolved
                let ruled: Bool = puzzle.isSolved(state)
                #expect(ruled == judged, "state \(state)")
                if ruled { solved.append(state) }
            }
        }
        #expect(solved == [Fixture.settings(2, 1), Fixture.settings(2, 2)])
        let wrongSize: Bool = puzzle.isSolved(ClockSettings(dialSteps: [2], ratioIndices: []))
        #expect(!wrongSize)
        let outOfRange: Bool = puzzle.isSolved(Fixture.settings(2, 3))
        #expect(!outOfRange)
    }

    @Test func certifyValidWithShortestThree() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let dialUp: ClockMove = ClockMove(control: 0, delta: 1)
        let ratioUp: ClockMove = ClockMove(control: 1, delta: 1)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 4)
        let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID,
                                                                  start: Fixture.settings(0, 0),
                                                                  solution: [dialUp, dialUp, ratioUp], budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
        #expect(certificate.verdict == .valid)
        #expect(certificate.shortest == 3)
        #expect(certificate.isValid)
    }

    @Test func certifyRefusesNonSolvingSolution() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let dialUp: ClockMove = ClockMove(control: 0, delta: 1)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 4)
        // Dial +1 twice reaches (2, 0): the node is held but the capsule is touched, so the level is not solved.
        let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID,
                                                                  start: Fixture.settings(0, 0),
                                                                  solution: [dialUp, dialUp], budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
        #expect(certificate.verdict == .notSolved)
        #expect(!certificate.isValid)
    }

    @Test func certifyNamesAnIllegalShift() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let ratioDown: ClockMove = ClockMove(control: 1, delta: -1)
        let dialUp: ClockMove = ClockMove(control: 0, delta: 1)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 4)
        let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID,
                                                                  start: Fixture.settings(0, 0),
                                                                  solution: [ratioDown, dialUp, dialUp],
                                                                  budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
        #expect(certificate.verdict == .illegalMove(0))
    }
}
