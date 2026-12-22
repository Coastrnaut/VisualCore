// SinewaveSculptorPuzzleTests — feature R03-G11-01 T-R03G1101-013 (agent C) (FR-R03G1101-010; User Story 5;
// SC-R03G1101-006; clarifications 1 and 3; spec decisions 5 and 10; contracts/sinewave-sculptor-core.md). Sinewave
// Sculptor as a puzzle contract: the rules id and start; the moves in their fixed order (the adjustable dials in
// harmonic order, amplitude before phase, each +1 before −1, the order of `SinewaveSculptorLoop.variables`), the same
// list on every state, no move for a fixed dial and none for a setting of another shape; `apply` returns nil exactly
// where the play refuses the dial step for its control, direction, lock or amplitude stop (a fixed dial, an amplitude
// at either end of its list, a harmonic outside the level, a direction other than ±1) and otherwise the play's
// setting; phases wrap over their allowed lists (a silent harmonic's phase too) and amplitudes stop; `isSolved` equals
// the judgement on all 576 settings of `r03-g11-fx-small` (every one reachable), exactly one of which solves
// (amplitudes 6, 1, 1, phases 0, 0, 16); `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal` gives
// `valid` with shortest 4, one solved setting, 576 explored and branching 8 for the witness harmonic 1 amplitude +1,
// harmonic 2 amplitude +1, harmonic 2 phase −1 twice (SC-R03G1101-006), `.solution` is not unique (12 shortest
// orderings), an illegal move is named and a witness that does not solve is refused; a `certifiedImpossible` level
// (counterexample 1) is never solved, and with its windows in the loop's own order 17 of its 24 settings solve; a
// move round-trips through its Codable form.
//
// Fixture levels (`SculptorPuzzleFixture`, values checked by the independent Python model of the specify step,
// 2026-12-22): `small` is `r03-g11-fx-small` of spec §Certified fixture (budget 6; harmonic 0 frequency 1, amplitude 6
// and phase 0 fixed; harmonic 1 frequency −2, amplitudes 0 … 3, phases 0, 3, … 21; harmonic 2 frequency 3, amplitudes
// 0 … 2, phases 0, 4, … 20; three windows and one void), `fixedPhase` is fx-small with harmonic 1's phases [0], and
// `counterexample1(ownOrder:)` is spec §Counterexamples 1 (certified impossible; with `ownOrder` the windows right,
// upper left, lower left and no certificate). Levels are built with agent B's initializers
// `SinewaveSculptorLevel(version:id:harmonics:windows:voids:budget:certifiedImpossible:)`,
// `Harmonic(frequency:amplitude:allowedAmplitudes:phase:allowedPhases:)`, `Box(xLo:xHi:yLo:yHi:)` and
// `LoopSetting(amplitudes:phases:)`. Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SinewaveSculptorCore

/// The fixture levels of the puzzle tests (file header).
private enum SculptorPuzzleFixture {
    typealias Level = SinewaveSculptorLevel

    /// Harmonic 1's eight phases of fx-small and counterexample 1.
    static let phases1: [Int] = [0, 3, 6, 9, 12, 15, 18, 21]
    /// Harmonic 2's six phases of fx-small.
    static let phases2: [Int] = [0, 4, 8, 12, 16, 20]

    /// `r03-g11-fx-small`, with harmonic 1's allowed phases `phases1` and the given id.
    static func small(id: String = "r03-g11-fx-small", phases1: [Int] = SculptorPuzzleFixture.phases1) throws -> Level {
        let harmonics: [Level.Harmonic] = [
            Level.Harmonic(frequency: 1, amplitude: 6, allowedAmplitudes: [6], phase: 0, allowedPhases: [0]),
            Level.Harmonic(frequency: -2, amplitude: 0, allowedAmplitudes: [0, 1, 2, 3], phase: 0,
                           allowedPhases: phases1),
            Level.Harmonic(frequency: 3, amplitude: 0, allowedAmplitudes: [0, 1, 2], phase: 0, allowedPhases: phases2),
        ]
        let windows: [Level.Box] = [
            Level.Box(xLo: 208, xHi: 240, yLo: -16, yHi: 16), Level.Box(xLo: -192, xHi: -160, yLo: -128, yHi: -96),
            Level.Box(xLo: 144, xHi: 176, yLo: -64, yHi: -32),
        ]
        let voids: [Level.Box] = [Level.Box(xLo: -212, xHi: -188, yLo: -68, yHi: -44)]
        return try Level(version: 1, id: id, harmonics: harmonics, windows: windows, voids: voids, budget: 6,
                         certifiedImpossible: false)
    }

    /// fx-small with harmonic 1's phase fixed at 0 (72 settings).
    static func fixedPhase() throws -> Level {
        try small(id: "r03-g11-puzzle-fixed-phase", phases1: [0])
    }

    /// Counterexample 1: certified impossible; with `ownOrder` its windows are listed in the loop's own order and the
    /// level carries no certificate.
    static func counterexample1(ownOrder: Bool = false) throws -> Level {
        let harmonics: [Level.Harmonic] = [
            Level.Harmonic(frequency: 1, amplitude: 6, allowedAmplitudes: [6], phase: 0, allowedPhases: [0]),
            Level.Harmonic(frequency: -2, amplitude: 0, allowedAmplitudes: [0, 1, 2], phase: 0, allowedPhases: phases1),
        ]
        let right: Level.Box = Level.Box(xLo: 160, xHi: 224, yLo: -32, yHi: 32)
        let lowerLeft: Level.Box = Level.Box(xLo: -128, xHi: -64, yLo: -192, yHi: -128)
        let upperLeft: Level.Box = Level.Box(xLo: -128, xHi: -64, yLo: 128, yHi: 192)
        let windows: [Level.Box] = ownOrder ? [right, upperLeft, lowerLeft] : [right, lowerLeft, upperLeft]
        let id: String = ownOrder ? "r03-g11-puzzle-cx-own-order" : "r03-g11-puzzle-cx-order"
        return try Level(version: 1, id: id, harmonics: harmonics, windows: windows, voids: [], budget: 6,
                         certifiedImpossible: !ownOrder)
    }
}

@Suite struct SinewaveSculptorPuzzleTests {
    typealias Puzzle = SinewaveSculptorPuzzle
    typealias Move = SinewaveSculptorPuzzle.Move
    typealias Level = SinewaveSculptorLevel
    private typealias Fixture = SculptorPuzzleFixture

    /// A move of `dial` by `direction`.
    static func m(_ dial: LoopDial, _ direction: Int) -> Move {
        Move(dial: dial, direction: direction)
    }

    /// The setting of the given amplitudes and phases.
    static func s(_ amplitudes: [Int], _ phases: [Int]) -> LoopSetting {
        LoopSetting(amplitudes: amplitudes, phases: phases)
    }

    /// The moves of fx-small in their fixed order: harmonic 1's amplitude and phase, harmonic 2's amplitude and
    /// phase, each +1 then −1.
    static let smallMoves: [Move] = [
        m(.amplitude(harmonic: 1), 1), m(.amplitude(harmonic: 1), -1), m(.phase(harmonic: 1), 1),
        m(.phase(harmonic: 1), -1), m(.amplitude(harmonic: 2), 1), m(.amplitude(harmonic: 2), -1),
        m(.phase(harmonic: 2), 1), m(.phase(harmonic: 2), -1),
    ]

    /// The fx-small witness of the spec: harmonic 1 amplitude +1, harmonic 2 amplitude +1, harmonic 2 phase −1 twice.
    static let witness: [Move] = [
        m(.amplitude(harmonic: 1), 1), m(.amplitude(harmonic: 2), 1), m(.phase(harmonic: 2), -1),
        m(.phase(harmonic: 2), -1),
    ]

    /// Every state reachable from the start by breadth-first search in move order, in discovery order.
    static func reachable(_ puzzle: Puzzle) -> [LoopSetting] {
        var seen: Set<LoopSetting> = [puzzle.start]
        var queue: [LoopSetting] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: LoopSetting = queue[head]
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

    /// All 576 settings of fx-small: harmonic 1's amplitude (slowest), its phase, harmonic 2's amplitude, its phase
    /// (fastest); harmonic 0 fixed at amplitude 6 and phase 0.
    static func smallSettings() -> [LoopSetting] {
        var result: [LoopSetting] = []
        for amplitude1 in 0...3 {
            for phase1 in SculptorPuzzleFixture.phases1 {
                for amplitude2 in 0...2 {
                    for phase2 in SculptorPuzzleFixture.phases2 {
                        result.append(Self.s([6, amplitude1, amplitude2], [0, phase1, phase2]))
                    }
                }
            }
        }
        return result
    }

    /// The play action of `move` on `tick`: control `LoopDial.controlID` (a negative index keeps its sign).
    static func action(_ move: Move, tick: Int) -> SinewaveSculptorAction {
        .step(control: move.dial.controlID, direction: move.direction, tick: tick)
    }

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        #expect(puzzle.rulesID == "r03-g11-sinewave-sculptor")
        #expect(puzzle.start == Self.s([6, 0, 0], [0, 0, 0]))
        #expect(puzzle.start == puzzle.level.startSetting)
        #expect(!puzzle.isSolved(puzzle.start))
        let other: Puzzle = Puzzle(level: try Fixture.counterexample1())
        #expect(other.rulesID == puzzle.rulesID)
        #expect(other.start == Self.s([6, 0], [0, 0]))
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = Puzzle(level: try Fixture.small())
        #expect(Self.smallMoves.count == 8)
        for state in Self.reachable(small) {
            #expect(small.moves(in: state) == Self.smallMoves, "state \(state.line)")
        }
        // The order is that of SinewaveSculptorLoop.variables (harmonic order, amplitude before phase), each +1
        // then −1.
        let variables: [LoopDial] = SinewaveSculptorLoop.variables(small.level)
        let dials: [LoopDial] = [.amplitude(harmonic: 1), .phase(harmonic: 1), .amplitude(harmonic: 2),
                                 .phase(harmonic: 2)]
        #expect(variables == dials)
        for index in 0..<variables.count {
            #expect(Self.smallMoves[2 * index].dial == variables[index])
            #expect(Self.smallMoves[2 * index].direction == 1)
            #expect(Self.smallMoves[2 * index + 1].dial == variables[index])
            #expect(Self.smallMoves[2 * index + 1].direction == -1)
        }
        // A setting of another shape has no moves.
        #expect(small.moves(in: Self.s([6, 0], [0, 0, 0])).isEmpty)
        #expect(small.moves(in: Self.s([6, 0, 0], [0, 0])).isEmpty)
        #expect(small.moves(in: Self.s([6, 0, 0, 0], [0, 0, 0, 0])).isEmpty)

        // The fixed fundamental has no move: counterexample 1 moves harmonic 1's amplitude and phase only.
        let cx1: Puzzle = Puzzle(level: try Fixture.counterexample1())
        let cx1Moves: [Move] = [
            Self.m(.amplitude(harmonic: 1), 1), Self.m(.amplitude(harmonic: 1), -1), Self.m(.phase(harmonic: 1), 1),
            Self.m(.phase(harmonic: 1), -1),
        ]
        #expect(cx1.moves(in: cx1.start) == cx1Moves)
        // A one-entry phase list has no move.
        let fixed: Puzzle = Puzzle(level: try Fixture.fixedPhase())
        let fixedMoves: [Move] = [
            Self.m(.amplitude(harmonic: 1), 1), Self.m(.amplitude(harmonic: 1), -1), Self.m(.amplitude(harmonic: 2), 1),
            Self.m(.amplitude(harmonic: 2), -1), Self.m(.phase(harmonic: 2), 1), Self.m(.phase(harmonic: 2), -1),
        ]
        #expect(fixed.moves(in: fixed.start) == fixedMoves)
    }

    @Test func applyStepsAndRefusesExactlyWherePlayRefuses() throws {
        let small: Puzzle = Puzzle(level: try Fixture.small())
        let start: LoopSetting = small.start
        // Explicit refusals: amplitude stops at both ends, fixed dials, harmonics outside the level, bad directions,
        // other shapes, values off the list.
        let refused: [(Move, LoopSetting)] = [
            (Self.m(.amplitude(harmonic: 1), 1), Self.s([6, 3, 0], [0, 0, 0])),
            (Self.m(.amplitude(harmonic: 1), -1), start),
            (Self.m(.amplitude(harmonic: 2), 1), Self.s([6, 0, 2], [0, 0, 0])),
            (Self.m(.amplitude(harmonic: 2), -1), start),
            (Self.m(.amplitude(harmonic: 0), 1), start), (Self.m(.phase(harmonic: 0), -1), start),
            (Self.m(.amplitude(harmonic: 3), 1), start), (Self.m(.phase(harmonic: -1), 1), start),
            (Self.m(.phase(harmonic: 3), -1), start),
            (Self.m(.phase(harmonic: 1), 0), start), (Self.m(.amplitude(harmonic: 1), 2), start),
            (Self.m(.phase(harmonic: 2), -2), start),
            (Self.m(.phase(harmonic: 1), 1), Self.s([6, 0], [0, 0])),
            (Self.m(.amplitude(harmonic: 1), 1), Self.s([6, 0, 0], [0, 0])),
            (Self.m(.phase(harmonic: 1), 1), Self.s([6, 0, 0], [0, 1, 0])),
            (Self.m(.amplitude(harmonic: 1), -1), Self.s([6, 4, 0], [0, 0, 0])),
        ]
        for item in refused {
            #expect(small.apply(item.0, to: item.1) == nil, "\(item.0) on \(item.1.line)")
        }
        // A one-entry phase list on another harmonic.
        let fixed: Puzzle = Puzzle(level: try Fixture.fixedPhase())
        #expect(fixed.apply(Self.m(.phase(harmonic: 1), 1), to: fixed.start) == nil)
        #expect(fixed.apply(Self.m(.phase(harmonic: 1), -1), to: fixed.start) == nil)
        // Accepted steps: phases wrap 0 → 21 and 21 → 0 (harmonic 1) and 0 → 20 and back (harmonic 2), a silent
        // harmonic's phase turns, amplitudes move one allowed value, also from either end inward.
        let accepted: [(Move, LoopSetting, LoopSetting)] = [
            (Self.m(.phase(harmonic: 1), -1), start, Self.s([6, 0, 0], [0, 21, 0])),
            (Self.m(.phase(harmonic: 1), 1), Self.s([6, 0, 0], [0, 21, 0]), start),
            (Self.m(.phase(harmonic: 2), -1), start, Self.s([6, 0, 0], [0, 0, 20])),
            (Self.m(.phase(harmonic: 2), 1), Self.s([6, 0, 0], [0, 0, 20]), start),
            (Self.m(.phase(harmonic: 2), 1), start, Self.s([6, 0, 0], [0, 0, 4])),
            (Self.m(.amplitude(harmonic: 1), 1), start, Self.s([6, 1, 0], [0, 0, 0])),
            (Self.m(.amplitude(harmonic: 1), -1), Self.s([6, 3, 0], [0, 0, 0]), Self.s([6, 2, 0], [0, 0, 0])),
            (Self.m(.amplitude(harmonic: 2), 1), Self.s([6, 0, 1], [0, 0, 0]), Self.s([6, 0, 2], [0, 0, 0])),
        ]
        for item in accepted {
            #expect(small.apply(item.0, to: item.1) == item.2, "\(item.0) on \(item.1.line)")
        }

        // After several prefixes, every probe (listed or not) is accepted by the play exactly when `apply` gives a
        // setting, and then with that setting and one more move.
        var probes: [Move] = Self.smallMoves
        let extra: [Move] = [
            Self.m(.amplitude(harmonic: 0), 1), Self.m(.phase(harmonic: 0), -1), Self.m(.amplitude(harmonic: 3), 1),
            Self.m(.phase(harmonic: -1), 1), Self.m(.phase(harmonic: 1), 0), Self.m(.amplitude(harmonic: 2), 2),
        ]
        for candidate in extra { probes.append(candidate) }
        let up1: Move = Self.m(.amplitude(harmonic: 1), 1)
        let up2: Move = Self.m(.amplitude(harmonic: 2), 1)
        let prefixes: [[Move]] = [
            [], [up1, up1, up1], [up2, up2, Self.m(.phase(harmonic: 1), -1)], Self.witness,
        ]
        let ends: [LoopSetting] = [
            start, Self.s([6, 3, 0], [0, 0, 0]), Self.s([6, 0, 2], [0, 21, 0]), Self.s([6, 1, 1], [0, 0, 16]),
        ]
        var refusedCount: Int = 0
        var acceptedCount: Int = 0
        for (number, prefix) in prefixes.enumerated() {
            var base: SinewaveSculptorPlay = SinewaveSculptorPlay(level: small.level)
            var tick: Int = 0
            for candidate in prefix {
                _ = base.apply(Self.action(candidate, tick: tick))
                tick += 1
            }
            #expect(base.moves == prefix.count)
            #expect(base.setting == ends[number])
            let state: LoopSetting = base.setting
            for candidate in probes {
                var play: SinewaveSculptorPlay = base
                let result: Result<SinewaveSculptorPlay.Outcome, ActionRejected> =
                    play.apply(Self.action(candidate, tick: tick))
                let applied: LoopSetting? = small.apply(candidate, to: state)
                switch result {
                case .success:
                    #expect(play.setting == applied, "prefix \(number) move \(candidate)")
                    #expect(play.moves == prefix.count + 1, "prefix \(number) move \(candidate)")
                    acceptedCount += 1
                case .failure(let rejection):
                    #expect(applied == nil, "prefix \(number) move \(candidate)")
                    let reasons: Set<ActionRejected.Reason> = [
                        .unknownControl, .badDirection, .fixedDial, .amplitudeStop,
                    ]
                    #expect(reasons.contains(rejection.reason), "prefix \(number) move \(candidate)")
                    refusedCount += 1
                }
            }
        }
        #expect(acceptedCount == 26)
        #expect(refusedCount == 30)
    }

    @Test func isSolvedEqualsJudgementOnEverySetting() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let settings: [LoopSetting] = Self.smallSettings()
        #expect(settings.count == 576)
        #expect(Set(settings).count == 576)
        let states: [LoopSetting] = Self.reachable(puzzle)
        #expect(states.count == 576)
        #expect(Set(states) == Set(settings))
        var solved: [LoopSetting] = []
        for state in settings {
            let judged: Bool = SinewaveSculptorLoop.judge(puzzle.level, state) == .solved
            #expect(puzzle.isSolved(state) == judged, "state \(state.line)")
            if puzzle.isSolved(state) { solved.append(state) }
        }
        #expect(solved == [Self.s([6, 1, 1], [0, 0, 16])])

        // A certified-impossible level is never solved.
        let impossible: Puzzle = Puzzle(level: try Fixture.counterexample1())
        let impossibleStates: [LoopSetting] = Self.reachable(impossible)
        #expect(impossibleStates.count == 24)
        for state in impossibleStates {
            #expect(!impossible.isSolved(state), "state \(state.line)")
            #expect(SinewaveSculptorLoop.judge(impossible.level, state) == .impossible, "state \(state.line)")
        }
        // With the windows in the loop's own order, 17 of the 24 settings solve.
        let own: Puzzle = Puzzle(level: try Fixture.counterexample1(ownOrder: true))
        let ownStates: [LoopSetting] = Self.reachable(own)
        #expect(ownStates.count == 24)
        var ownSolved: Int = 0
        for state in ownStates {
            let judged: Bool = SinewaveSculptorLoop.judge(own.level, state) == .solved
            #expect(own.isSolved(state) == judged, "state \(state.line)")
            if own.isSolved(state) { ownSolved += 1 }
        }
        #expect(ownSolved == 17)
    }

    @Test func certifyValidWithShortestFour() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 16)
        let promises: [PuzzleUniqueness] = [.goal, .none]
        for promise in promises {
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: Self.witness, uniqueness: promise,
                                                                      budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
            #expect(certificate.verdict == .valid, "promise \(promise)")
            #expect(certificate.isValid, "promise \(promise)")
            #expect(certificate.shortest == 4, "promise \(promise)")
            #expect(certificate.solvedStates == 1, "promise \(promise)")
            #expect(certificate.maxBranching == 8, "promise \(promise)")
            #expect(certificate.explored == 576, "promise \(promise)")
        }
        // The witness has 12 shortest orderings, so no unique solution path.
        let unique: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                   solution: Self.witness, uniqueness: .solution,
                                                                   budget: budget)
        #expect(PuzzleValidator.certify(unique, rules: puzzle).verdict == .notUnique)
        // Another order of the same moves certifies too.
        let reordered: [Move] = [Self.witness[2], Self.witness[1], Self.witness[3], Self.witness[0]]
        let other: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: reordered, uniqueness: .goal,
                                                                  budget: budget)
        #expect(PuzzleValidator.certify(other, rules: puzzle).verdict == .valid)
    }

    @Test func certifyNamesAnIllegalMoveAndRefusesANonSolvingWitness() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 16)
        // An amplitude step past the end of its list is not applied.
        let up: Move = Self.m(.amplitude(harmonic: 1), 1)
        let stopped: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                    solution: [up, up, up, up], budget: budget)
        #expect(PuzzleValidator.certify(stopped, rules: puzzle).verdict == .illegalMove(3))
        // A harmonic outside the level and a bad direction are not moves of the level.
        var outside: [Move] = [Self.m(.amplitude(harmonic: 3), 1)]
        for candidate in Self.witness { outside.append(candidate) }
        let outsideLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                         solution: outside, budget: budget)
        #expect(PuzzleValidator.certify(outsideLevel, rules: puzzle).verdict == .illegalMove(0))
        let bad: [Move] = [Self.witness[0], Self.m(.phase(harmonic: 2), 2)]
        let badLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                     solution: bad, budget: budget)
        #expect(PuzzleValidator.certify(badLevel, rules: puzzle).verdict == .illegalMove(1))
        // The fixed fundamental is not a move.
        let locked: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                   solution: [Self.m(.phase(harmonic: 0), 1)],
                                                                   budget: budget)
        #expect(PuzzleValidator.certify(locked, rules: puzzle).verdict == .illegalMove(0))
        // Three of the four witness moves leave harmonic 2 at phase 20: not solved.
        let partial: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                    solution: [Self.witness[0], Self.witness[1],
                                                                               Self.witness[2]],
                                                                    uniqueness: .goal, budget: budget)
        #expect(PuzzleValidator.certify(partial, rules: puzzle).verdict == .notSolved)
        let empty: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: [], budget: budget)
        #expect(PuzzleValidator.certify(empty, rules: puzzle).verdict == .notSolved)
        // A certified-impossible level certifies no witness.
        let cx1: Puzzle = Puzzle(level: try Fixture.counterexample1())
        let refuted: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: cx1.rulesID, start: cx1.start,
                                                                    solution: [Self.m(.amplitude(harmonic: 1), 1)],
                                                                    budget: budget)
        #expect(PuzzleValidator.certify(refuted, rules: cx1).verdict == .notSolved)
    }

    @Test func movesRoundTripThroughCodable() throws {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let moves: [Move] = [
            Self.m(.amplitude(harmonic: 0), -1), Self.m(.phase(harmonic: 3), 1), Self.m(.amplitude(harmonic: 4), 1),
            Self.m(.phase(harmonic: 0), -1),
        ]
        var texts: Set<String> = []
        for candidate in moves {
            let data: Data = try encoder.encode(candidate)
            texts.insert(String(decoding: data, as: UTF8.self))
            #expect(try JSONDecoder().decode(Move.self, from: data) == candidate)
            // The same bytes on a second encoding.
            #expect(try encoder.encode(candidate) == data)
        }
        #expect(texts.count == moves.count)
        let broken: Data = Data("{\"direction\":1}".utf8)
        #expect(throws: DecodingError.self) { _ = try JSONDecoder().decode(Move.self, from: broken) }
    }
}
