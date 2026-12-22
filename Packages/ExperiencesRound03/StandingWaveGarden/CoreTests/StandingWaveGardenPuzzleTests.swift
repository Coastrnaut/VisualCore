// StandingWaveGardenPuzzleTests — feature R03-G10-01 T-R03G1001-012 (agent C) (FR-R03G1001-010; User Story 5;
// SC-R03G1001-006; clarifications 2 and 3; spec decisions 5 and 9; contracts/standing-wave-garden-core.md). Standing
// Wave Garden as a puzzle contract: the rules id and start; the moves in their fixed order (the adjustable dials in
// garden order `bed0.mode`, `wall0.position`, `bed1.mode`, …, each +1 before −1, the order of
// `StandingWaveGardenField.variables`), the same list on every state, no move for a fixed dial and none for a setting
// of another shape; `apply` returns nil exactly where the play refuses the dial step for its control, direction, lock
// or wall stop (a fixed dial, a wall at either end of its list, a wall or bed outside the level, a direction other than
// ±1) and otherwise the play's setting; modes wrap over their allowed lists and walls stop; `isSolved` equals the
// judgement on all 675 settings of `r03-g10-fx-small` (every one reachable), exactly one of which solves (walls 9 and
// 17, modes 3, 1, 2); `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal` gives `valid` with shortest
// 4, one solved setting, 675 explored and branching 10 for the witness wall 0 +1, wall 1 +1, bed 0 mode −1, bed 2 mode
// +1 (SC-R03G1001-006), `.solution` is not unique (the 4 moves have 24 orders), an illegal move is named and a witness
// that does not solve is refused; a `certifiedImpossible` level is never solved; counterexample 1 with bed 0's modes
// 1, 2 certifies with shortest 3; a move round-trips through its Codable form.
//
// Fixture levels: `GardenFixtures.fxSmall()`, `cxOneMode()` (certified impossible, 10 settings) and `cxOneModeTuned()`
// (20 settings, the unique solution wall 8, modes 2 and 1) of StandingWaveGardenLevelTests.swift (agent B), and a
// private garden with wall 1 fixed at 16 (`fixedWall`). Values checked by an independent enumeration (2026-12-22).
// Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import StandingWaveGardenCore

@Suite struct StandingWaveGardenPuzzleTests {
    typealias Puzzle = StandingWaveGardenPuzzle
    typealias Move = StandingWaveGardenPuzzle.Move
    typealias Level = StandingWaveGardenLevel

    /// A move of `dial` by `direction`.
    static func m(_ dial: GardenDial, _ direction: Int) -> Move {
        Move(dial: dial, direction: direction)
    }

    /// The setting of the given wall positions and bed modes.
    static func g(_ walls: [Int], _ modes: [Int]) -> GardenSetting {
        GardenSetting(walls: walls, modes: modes)
    }

    /// fx-small with wall 1 fixed at 16 (135 settings).
    static func fixedWall() throws -> Level {
        let walls: [Level.Wall] = [
            Level.Wall(position: 8, allowedPositions: [6, 7, 8, 9, 10]),
            Level.Wall(position: 16, allowedPositions: [16]),
        ]
        let amplitudes: [Int] = [3, 2, 4]
        var beds: [Level.Bed] = []
        for index in 0..<3 { beds.append(Level.Bed(mode: 1, allowedModes: [1, 2, 3], amplitude: amplitudes[index])) }
        let seeds: [Level.Seed] = [
            Level.Seed(position: 1, lo: 40, hi: 44), Level.Seed(position: 11, lo: 20, hi: 24),
            Level.Seed(position: 12, lo: 28, hi: 32), Level.Seed(position: 18, lo: 50, hi: 54),
        ]
        return try Level(id: "r03-g10-puzzle-fixed-wall", width: 24, walls: walls, beds: beds, seeds: seeds,
                         thorns: [], budget: 6, certifiedImpossible: false)
    }

    /// The moves of fx-small in their fixed order: bed 0's mode, wall 0, bed 1's mode, wall 1, bed 2's mode, each +1
    /// then −1.
    static let smallMoves: [Move] = [
        m(.mode(bed: 0), 1), m(.mode(bed: 0), -1), m(.wall(index: 0), 1), m(.wall(index: 0), -1),
        m(.mode(bed: 1), 1), m(.mode(bed: 1), -1), m(.wall(index: 1), 1), m(.wall(index: 1), -1),
        m(.mode(bed: 2), 1), m(.mode(bed: 2), -1),
    ]

    /// The fx-small witness in the spec's order: wall 0 +1, wall 1 +1, bed 0 mode −1, bed 2 mode +1.
    static let witness: [Move] = [
        m(.wall(index: 0), 1), m(.wall(index: 1), 1), m(.mode(bed: 0), -1), m(.mode(bed: 2), 1),
    ]

    /// Every state reachable from the start by breadth-first search in move order, in discovery order.
    static func reachable(_ puzzle: Puzzle) -> [GardenSetting] {
        var seen: Set<GardenSetting> = [puzzle.start]
        var queue: [GardenSetting] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: GardenSetting = queue[head]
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

    /// All 675 settings of fx-small: wall 0 6 … 10 (slowest), wall 1 14 … 18, then the three modes 1 … 3 (fastest).
    static func smallSettings() -> [GardenSetting] {
        var result: [GardenSetting] = []
        for wall0 in 6...10 {
            for wall1 in 14...18 {
                for mode0 in 1...3 {
                    for mode1 in 1...3 {
                        for mode2 in 1...3 { result.append(Self.g([wall0, wall1], [mode0, mode1, mode2])) }
                    }
                }
            }
        }
        return result
    }

    /// The play action of `move` on `tick`: control `GardenDial.controlID` (a negative index keeps its sign).
    static func action(_ move: Move, tick: Int) -> StandingWaveGardenAction {
        .step(control: move.dial.controlID, direction: move.direction, tick: tick)
    }

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = Puzzle(level: try GardenFixtures.fxSmall())
        #expect(puzzle.rulesID == "r03-g10-standing-wave-garden")
        #expect(puzzle.start == Self.g([8, 16], [1, 1, 1]))
        #expect(puzzle.start == puzzle.level.startSetting)
        #expect(!puzzle.isSolved(puzzle.start))
        let other: Puzzle = Puzzle(level: try GardenFixtures.cxOneMode())
        #expect(other.rulesID == puzzle.rulesID)
        #expect(other.start == Self.g([6], [1, 1]))
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = Puzzle(level: try GardenFixtures.fxSmall())
        #expect(Self.smallMoves.count == 10)
        for state in Self.reachable(small) {
            #expect(small.moves(in: state) == Self.smallMoves, "state \(state.line)")
        }
        // The order is that of StandingWaveGardenField.variables (garden order), each +1 then −1.
        let variables: [GardenDial] = StandingWaveGardenField.variables(small.level)
        let garden: [GardenDial] = [.mode(bed: 0), .wall(index: 0), .mode(bed: 1), .wall(index: 1), .mode(bed: 2)]
        #expect(variables == garden)
        for index in 0..<variables.count {
            #expect(Self.smallMoves[2 * index].dial == variables[index])
            #expect(Self.smallMoves[2 * index].direction == 1)
            #expect(Self.smallMoves[2 * index + 1].dial == variables[index])
            #expect(Self.smallMoves[2 * index + 1].direction == -1)
        }
        // A setting of another shape has no moves.
        #expect(small.moves(in: Self.g([8], [1, 1, 1])).isEmpty)
        #expect(small.moves(in: Self.g([8, 16], [1, 1])).isEmpty)
        #expect(small.moves(in: Self.g([8, 16, 20], [1, 1, 1, 1])).isEmpty)

        // A one-entry mode list has no move: counterexample 1 moves wall 0 and bed 1's mode only.
        let single: Puzzle = Puzzle(level: try GardenFixtures.cxOneMode())
        let singleMoves: [Move] = [Self.m(.wall(index: 0), 1), Self.m(.wall(index: 0), -1), Self.m(.mode(bed: 1), 1),
                                   Self.m(.mode(bed: 1), -1)]
        #expect(single.moves(in: single.start) == singleMoves)
        // With bed 0's modes 1, 2 its mode comes first (garden order).
        let tuned: Puzzle = Puzzle(level: try GardenFixtures.cxOneModeTuned())
        var tunedMoves: [Move] = [Self.m(.mode(bed: 0), 1), Self.m(.mode(bed: 0), -1)]
        for candidate in singleMoves { tunedMoves.append(candidate) }
        #expect(tuned.moves(in: tuned.start) == tunedMoves)
        // A one-entry wall list has no move.
        let fixed: Puzzle = Puzzle(level: try Self.fixedWall())
        let fixedMoves: [Move] = [
            Self.m(.mode(bed: 0), 1), Self.m(.mode(bed: 0), -1), Self.m(.wall(index: 0), 1),
            Self.m(.wall(index: 0), -1), Self.m(.mode(bed: 1), 1), Self.m(.mode(bed: 1), -1), Self.m(.mode(bed: 2), 1),
            Self.m(.mode(bed: 2), -1),
        ]
        #expect(fixed.moves(in: fixed.start) == fixedMoves)
    }

    @Test func applyStepsAndRefusesExactlyWherePlayRefuses() throws {
        let small: Puzzle = Puzzle(level: try GardenFixtures.fxSmall())
        let start: GardenSetting = small.start
        // Explicit refusals: wall stops at both ends, dials outside the level, bad directions, other shapes, values
        // off the list.
        let refused: [(Move, GardenSetting)] = [
            (Self.m(.wall(index: 0), 1), Self.g([10, 16], [1, 1, 1])),
            (Self.m(.wall(index: 0), -1), Self.g([6, 16], [1, 1, 1])),
            (Self.m(.wall(index: 1), 1), Self.g([8, 18], [1, 1, 1])),
            (Self.m(.wall(index: 1), -1), Self.g([8, 14], [1, 1, 1])),
            (Self.m(.wall(index: 2), 1), start), (Self.m(.wall(index: -1), 1), start),
            (Self.m(.mode(bed: 3), 1), start), (Self.m(.mode(bed: -1), -1), start),
            (Self.m(.mode(bed: 0), 0), start), (Self.m(.wall(index: 0), 2), start), (Self.m(.mode(bed: 2), -2), start),
            (Self.m(.mode(bed: 0), 1), Self.g([8], [1, 1, 1])), (Self.m(.wall(index: 0), 1), Self.g([8, 16], [1, 1])),
            (Self.m(.mode(bed: 0), 1), Self.g([8, 16], [4, 1, 1])),
            (Self.m(.wall(index: 0), 1), Self.g([11, 16], [1, 1, 1])),
        ]
        for item in refused {
            #expect(small.apply(item.0, to: item.1) == nil, "\(item.0) on \(item.1.line)")
        }
        // A fixed dial: one-entry mode and wall lists.
        let single: Puzzle = Puzzle(level: try GardenFixtures.cxOneMode())
        #expect(single.apply(Self.m(.mode(bed: 0), 1), to: single.start) == nil)
        #expect(single.apply(Self.m(.mode(bed: 0), -1), to: single.start) == nil)
        let fixed: Puzzle = Puzzle(level: try Self.fixedWall())
        #expect(fixed.apply(Self.m(.wall(index: 1), 1), to: fixed.start) == nil)
        #expect(fixed.apply(Self.m(.wall(index: 1), -1), to: fixed.start) == nil)
        // Accepted steps: modes wrap 1 → 3 and 3 → 1, walls move one allowed position, also from either end inward;
        // a two-entry mode list reaches the same mode both ways.
        let accepted: [(Move, GardenSetting, GardenSetting)] = [
            (Self.m(.mode(bed: 0), -1), start, Self.g([8, 16], [3, 1, 1])),
            (Self.m(.mode(bed: 0), 1), Self.g([8, 16], [3, 1, 1]), start),
            (Self.m(.mode(bed: 2), 1), start, Self.g([8, 16], [1, 1, 2])),
            (Self.m(.wall(index: 0), 1), start, Self.g([9, 16], [1, 1, 1])),
            (Self.m(.wall(index: 0), -1), Self.g([10, 16], [1, 1, 1]), Self.g([9, 16], [1, 1, 1])),
            (Self.m(.wall(index: 1), 1), Self.g([8, 14], [1, 1, 1]), Self.g([8, 15], [1, 1, 1])),
            (Self.m(.wall(index: 1), -1), start, Self.g([8, 15], [1, 1, 1])),
        ]
        for item in accepted {
            #expect(small.apply(item.0, to: item.1) == item.2, "\(item.0) on \(item.1.line)")
        }
        #expect(single.apply(Self.m(.mode(bed: 1), 1), to: single.start) == Self.g([6], [1, 2]))
        #expect(single.apply(Self.m(.mode(bed: 1), -1), to: single.start) == Self.g([6], [1, 2]))

        // After several prefixes, every probe (listed or not) is accepted by the play exactly when `apply` gives a
        // setting, and then with that setting and one more move.
        var probes: [Move] = Self.smallMoves
        let extra: [Move] = [
            Self.m(.wall(index: 2), 1), Self.m(.mode(bed: 3), -1), Self.m(.wall(index: -1), 1),
            Self.m(.mode(bed: 0), 0), Self.m(.wall(index: 0), 2),
        ]
        for candidate in extra { probes.append(candidate) }
        let prefixes: [[Move]] = [
            [], [Self.m(.wall(index: 0), 1), Self.m(.wall(index: 0), 1)],
            [Self.m(.wall(index: 0), -1), Self.m(.wall(index: 0), -1), Self.m(.wall(index: 1), 1),
             Self.m(.wall(index: 1), 1)],
            [Self.m(.mode(bed: 0), -1), Self.m(.wall(index: 1), -1), Self.m(.wall(index: 1), -1)],
        ]
        let ends: [GardenSetting] = [
            start, Self.g([10, 16], [1, 1, 1]), Self.g([6, 18], [1, 1, 1]), Self.g([8, 14], [3, 1, 1]),
        ]
        var refusedCount: Int = 0
        var acceptedCount: Int = 0
        for (number, prefix) in prefixes.enumerated() {
            var base: StandingWaveGardenPlay = StandingWaveGardenPlay(level: small.level)
            var tick: Int = 0
            for candidate in prefix {
                _ = base.apply(Self.action(candidate, tick: tick))
                tick += 1
            }
            #expect(base.moves == prefix.count)
            #expect(base.setting == ends[number])
            let state: GardenSetting = base.setting
            for candidate in probes {
                var play: StandingWaveGardenPlay = base
                let result: Result<StandingWaveGardenPlay.Outcome, ActionRejected> =
                    play.apply(Self.action(candidate, tick: tick))
                let applied: GardenSetting? = small.apply(candidate, to: state)
                switch result {
                case .success:
                    #expect(play.setting == applied, "prefix \(number) move \(candidate)")
                    #expect(play.moves == prefix.count + 1, "prefix \(number) move \(candidate)")
                    acceptedCount += 1
                case .failure(let rejection):
                    #expect(applied == nil, "prefix \(number) move \(candidate)")
                    let reasons: Set<ActionRejected.Reason> = [.unknownControl, .badDirection, .fixedDial, .wallStop]
                    #expect(reasons.contains(rejection.reason), "prefix \(number) move \(candidate)")
                    refusedCount += 1
                }
            }
        }
        #expect(acceptedCount == 36)
        #expect(refusedCount == 24)
    }

    @Test func isSolvedEqualsJudgementOnEverySetting() throws {
        let puzzle: Puzzle = Puzzle(level: try GardenFixtures.fxSmall())
        let settings: [GardenSetting] = Self.smallSettings()
        #expect(settings.count == 675)
        #expect(Set(settings).count == 675)
        let states: [GardenSetting] = Self.reachable(puzzle)
        #expect(states.count == 675)
        #expect(Set(states) == Set(settings))
        var solved: [GardenSetting] = []
        for state in settings {
            let judged: Bool = StandingWaveGardenField.judge(puzzle.level, state) == .solved
            #expect(puzzle.isSolved(state) == judged, "state \(state.line)")
            if puzzle.isSolved(state) { solved.append(state) }
        }
        #expect(solved == [Self.g([9, 17], [3, 1, 2])])

        // A certified-impossible level is never solved.
        let impossible: Puzzle = Puzzle(level: try GardenFixtures.cxOneMode())
        let impossibleStates: [GardenSetting] = Self.reachable(impossible)
        #expect(impossibleStates.count == 10)
        for state in impossibleStates {
            #expect(!impossible.isSolved(state), "state \(state.line)")
            #expect(StandingWaveGardenField.judge(impossible.level, state) == .impossible, "state \(state.line)")
        }
        // With bed 0's modes 1, 2 it is solved only at wall 8 with modes 2 and 1.
        let tuned: Puzzle = Puzzle(level: try GardenFixtures.cxOneModeTuned())
        let tunedStates: [GardenSetting] = Self.reachable(tuned)
        #expect(tunedStates.count == 20)
        var tunedSolved: [GardenSetting] = []
        for state in tunedStates {
            let judged: Bool = StandingWaveGardenField.judge(tuned.level, state) == .solved
            #expect(tuned.isSolved(state) == judged, "state \(state.line)")
            if tuned.isSolved(state) { tunedSolved.append(state) }
        }
        #expect(tunedSolved == [Self.g([8], [2, 1])])
    }

    @Test func certifyValidWithShortestFour() throws {
        let puzzle: Puzzle = Puzzle(level: try GardenFixtures.fxSmall())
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
            #expect(certificate.maxBranching == 10, "promise \(promise)")
            #expect(certificate.explored == 675, "promise \(promise)")
        }
        // The four witness moves commute: 24 shortest orders, so no unique solution path.
        let unique: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                   solution: Self.witness, uniqueness: .solution,
                                                                   budget: budget)
        #expect(PuzzleValidator.certify(unique, rules: puzzle).verdict == .notUnique)
        // Another order of the same moves certifies too.
        let reordered: [Move] = [Self.witness[3], Self.witness[2], Self.witness[0], Self.witness[1]]
        let other: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: reordered, uniqueness: .goal,
                                                                  budget: budget)
        #expect(PuzzleValidator.certify(other, rules: puzzle).verdict == .valid)
        // Counterexample 1 with bed 0's modes 1, 2: shortest 3 (wall 0 +1, wall 0 +1, bed 0 mode +1), one solution.
        let tuned: Puzzle = Puzzle(level: try GardenFixtures.cxOneModeTuned())
        let tunedWitness: [Move] = [Self.m(.wall(index: 0), 1), Self.m(.wall(index: 0), 1), Self.m(.mode(bed: 0), 1)]
        let tunedLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: tuned.rulesID, start: tuned.start,
                                                                       solution: tunedWitness, uniqueness: .goal,
                                                                       budget: budget)
        let tunedCertificate: PuzzleCertificate = PuzzleValidator.certify(tunedLevel, rules: tuned)
        #expect(tunedCertificate.verdict == .valid)
        #expect(tunedCertificate.shortest == 3)
        #expect(tunedCertificate.solvedStates == 1)
        #expect(tunedCertificate.explored == 20)
    }

    @Test func certifyNamesAnIllegalMoveAndRefusesANonSolvingWitness() throws {
        let puzzle: Puzzle = Puzzle(level: try GardenFixtures.fxSmall())
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 16)
        // A wall step past the end of its list is not applied.
        let stopped: [Move] = [
            Self.m(.wall(index: 1), 1), Self.m(.wall(index: 1), 1), Self.m(.wall(index: 1), 1),
        ]
        let stoppedLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                         solution: stopped, budget: budget)
        #expect(PuzzleValidator.certify(stoppedLevel, rules: puzzle).verdict == .illegalMove(2))
        // A dial outside the level and a bad direction are not moves of the level.
        var outside: [Move] = [Self.m(.wall(index: 2), 1)]
        for candidate in Self.witness { outside.append(candidate) }
        let outsideLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                         solution: outside, budget: budget)
        #expect(PuzzleValidator.certify(outsideLevel, rules: puzzle).verdict == .illegalMove(0))
        let bad: [Move] = [Self.witness[0], Self.m(.mode(bed: 0), 2)]
        let badLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                     solution: bad, budget: budget)
        #expect(PuzzleValidator.certify(badLevel, rules: puzzle).verdict == .illegalMove(1))
        // A fixed dial is not a move of counterexample 1.
        let single: Puzzle = Puzzle(level: try GardenFixtures.cxOneMode())
        let locked: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: single.rulesID, start: single.start,
                                                                   solution: [Self.m(.mode(bed: 0), 1)],
                                                                   budget: budget)
        #expect(PuzzleValidator.certify(locked, rules: single).verdict == .illegalMove(0))
        // Three of the four witness moves leave seed 3 at 24: not solved.
        let partial: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                    solution: [Self.witness[0], Self.witness[1],
                                                                               Self.witness[2]],
                                                                    uniqueness: .goal, budget: budget)
        #expect(PuzzleValidator.certify(partial, rules: puzzle).verdict == .notSolved)
        let empty: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: [], budget: budget)
        #expect(PuzzleValidator.certify(empty, rules: puzzle).verdict == .notSolved)
        // A certified-impossible level certifies no witness.
        let refuted: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: single.rulesID, start: single.start,
                                                                    solution: [Self.m(.wall(index: 0), 1)],
                                                                    budget: budget)
        #expect(PuzzleValidator.certify(refuted, rules: single).verdict == .notSolved)
    }

    @Test func movesRoundTripThroughCodable() throws {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let moves: [Move] = [
            Self.m(.mode(bed: 0), -1), Self.m(.wall(index: 3), 1), Self.m(.mode(bed: 4), 1),
            Self.m(.wall(index: 0), -1),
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
