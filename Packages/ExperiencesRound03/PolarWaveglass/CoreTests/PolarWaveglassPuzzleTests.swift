// PolarWaveglassPuzzleTests — feature R03-G09-01 T-R03G0901-012 (agent C) (FR-R03G0901-010; User Story 5;
// SC-R03G0901-006; clarifications 3 and 5; spec decision 8; contracts/polar-waveglass-core.md). Polar Waveglass as a
// puzzle contract: the rules id and start; the moves in their fixed order (the adjustable dials lens by lens, petals,
// amplitude, twist within a lens, each +1 before −1, the order of `PolarWaveglassRim.variables`), the same list on
// every state, no move for a fixed dial and none for a setting of another shape; `apply` returns nil exactly where the
// play refuses the dial step for its control or direction (a fixed dial, a lens outside the level, a direction other
// than ±1) and otherwise the play's setting; petals and amplitude wrap over their allowed lists and the twist over 24;
// `isSolved` equals the judgement on all 216 settings of `r03-g09-fx-small` (every one reachable), exactly one of
// which solves; `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal` gives `valid` with shortest 3,
// one solved setting, 216 explored and branching 6 for the witness petals −1, amplitude −1, twist −1 on lens 0
// (SC-R03G0901-006), `.solution` is not unique (the 3 moves have 6 orders), an illegal move is named and a witness
// that does not solve is refused; a `certifiedImpossible` level is never solved; a move encodes as its variable (lens
// and dial) and direction.
//
// Fixture levels (`PolarPuzzleFixture`), from spec §Certified fixture and §Counterexamples (values checked by an
// independent enumeration, 2026-12-11): fx-small (base 72, budget 6; lens 0 petals [2, 3, 4] start 4, amplitude
// [1, 2, 3] start 2, twist adjustable start 10; lens 1 fixed at (1, 1, 23); gates (3, 94 … 98), (11, 70 … 74),
// (19, 94 … 98); shard (6, 60 … 64); 216 settings, the only solution lens 0 at (3, 1, 9), 3 moves from the start,
// farthest setting 14 moves); counterexample 1 (`r03-g09-cx-one-lens`: base 64, one lens petals [2], amplitude
// [1, 2] start 1, twist adjustable start 0, gates (1, 90 … 94) and (11, 68 … 72), certified impossible) and the same
// disk with a second lens (petals [1], amplitude [1], twist adjustable from 0), not certified, whose unique solution
// of 1,152 settings is the second lens at twist 3.
//
// Levels are built with agent B's initializers, as in PolarWaveglassPlayTests, plus `PolarVariable(lens:dial:)`; only
// `PolarPuzzleFixture` and `v(_:_:)` build them. Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PolarWaveglassCore

/// The fixture levels of the puzzle tests (file header).
private enum PolarPuzzleFixture {
    /// A lens with its start values and allowed lists.
    static func lens(_ petals: Int, _ allowedPetals: [Int], _ amplitude: Int, _ allowedAmplitudes: [Int],
                     _ twist: Int, adjustable: Bool) -> PolarWaveglassLevel.Lens {
        PolarWaveglassLevel.Lens(petals: petals, allowedPetals: allowedPetals, amplitude: amplitude,
                                 allowedAmplitudes: allowedAmplitudes, twist: twist, twistAdjustable: adjustable)
    }

    /// `r03-g09-fx-small` with the given id.
    static func small(id: String = "r03-g09-fx-small") throws -> PolarWaveglassLevel {
        let lenses: [PolarWaveglassLevel.Lens] = [
            lens(4, [2, 3, 4], 2, [1, 2, 3], 10, adjustable: true), lens(1, [1], 1, [1], 23, adjustable: false),
        ]
        let gates: [PolarWaveglassLevel.Gate] = [
            PolarWaveglassLevel.Gate(spoke: 3, lo: 94, hi: 98), PolarWaveglassLevel.Gate(spoke: 11, lo: 70, hi: 74),
            PolarWaveglassLevel.Gate(spoke: 19, lo: 94, hi: 98),
        ]
        return try PolarWaveglassLevel(id: id, base: 72, lenses: lenses, gates: gates,
                                       shards: [PolarWaveglassLevel.Shard(sector: 6, lo: 60, hi: 64)], budget: 6,
                                       certifiedImpossible: false)
    }

    /// Counterexample 1 with its impossibility certificate, or with the second lens (then not certified).
    static func counterexample1(id: String = "r03-g09-cx-one-lens",
                                secondLens: Bool = false) throws -> PolarWaveglassLevel {
        var lenses: [PolarWaveglassLevel.Lens] = [lens(2, [2], 1, [1, 2], 0, adjustable: true)]
        if secondLens { lenses.append(lens(1, [1], 1, [1], 0, adjustable: true)) }
        let gates: [PolarWaveglassLevel.Gate] = [
            PolarWaveglassLevel.Gate(spoke: 1, lo: 90, hi: 94), PolarWaveglassLevel.Gate(spoke: 11, lo: 68, hi: 72),
        ]
        return try PolarWaveglassLevel(id: id, base: 64, lenses: lenses, gates: gates, shards: [], budget: 6,
                                       certifiedImpossible: !secondLens)
    }
}

@Suite struct PolarWaveglassPuzzleTests {
    typealias Puzzle = PolarWaveglassPuzzle
    typealias Move = PolarWaveglassPuzzle.Move
    typealias Level = PolarWaveglassLevel
    private typealias Fixture = PolarPuzzleFixture

    /// The variable of `dial` on `lens`.
    static func v(_ lens: Int, _ dial: PolarDial) -> PolarVariable {
        PolarVariable(lens: lens, dial: dial)
    }

    /// A move of `dial` on `lens` by `direction`.
    static func m(_ lens: Int, _ dial: PolarDial, _ direction: Int) -> Move {
        Move(variable: v(lens, dial), direction: direction)
    }

    /// The setting of the given petals, amplitudes and twists.
    static func setting(_ petals: [Int], _ amplitudes: [Int], _ twists: [Int]) -> PolarSetting {
        PolarSetting(petals: petals, amplitudes: amplitudes, twists: twists)
    }

    /// A setting of fx-small: lens 0 at (`petals`, `amplitude`, `twist`), lens 1 at its fixed (1, 1, 23).
    static func fx(_ petals: Int, _ amplitude: Int, _ twist: Int) -> PolarSetting {
        setting([petals, 1], [amplitude, 1], [twist, 23])
    }

    /// The moves of fx-small in their fixed order: lens 0's petals, amplitude, twist, each +1 then −1.
    static let smallMoves: [Move] = [
        m(0, .petals, 1), m(0, .petals, -1), m(0, .amplitude, 1), m(0, .amplitude, -1), m(0, .twist, 1),
        m(0, .twist, -1),
    ]

    /// The fx-small witness in the spec's order: petals −1, amplitude −1, twist −1 on lens 0.
    static let witness: [Move] = [m(0, .petals, -1), m(0, .amplitude, -1), m(0, .twist, -1)]

    /// Every state reachable from the start by breadth-first search in move order, in discovery order.
    static func reachable(_ puzzle: Puzzle) -> [PolarSetting] {
        var seen: Set<PolarSetting> = [puzzle.start]
        var queue: [PolarSetting] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: PolarSetting = queue[head]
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

    /// All 216 settings of fx-small: lens 0 petals 2 … 4 (slowest), amplitude 1 … 3, twist 0 … 23 (fastest).
    static func smallSettings() -> [PolarSetting] {
        var result: [PolarSetting] = []
        for petals in [2, 3, 4] {
            for amplitude in [1, 2, 3] {
                for twist in 0..<24 { result.append(Self.fx(petals, amplitude, twist)) }
            }
        }
        return result
    }

    /// The play action of `move` on `tick`: control `lens<i>.<dial>` (a negative lens keeps its sign).
    static func action(_ move: Move, tick: Int) -> PolarWaveglassAction {
        .step(control: "lens\(move.variable.lens).\(move.variable.dial.rawValue)", direction: move.direction,
              tick: tick)
    }

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        #expect(puzzle.rulesID == "r03-g09-polar-waveglass")
        #expect(puzzle.start == Self.fx(4, 2, 10))
        #expect(puzzle.start == puzzle.level.startSetting)
        #expect(!puzzle.isSolved(puzzle.start))
        let other: Puzzle = Puzzle(level: try Fixture.counterexample1())
        #expect(other.rulesID == puzzle.rulesID)
        #expect(other.start == Self.setting([2], [1], [0]))
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = Puzzle(level: try Fixture.small())
        #expect(Self.smallMoves.count == 6)
        for state in Self.reachable(small) {
            #expect(small.moves(in: state) == Self.smallMoves, "state \(state.line)")
        }
        // The order is that of PolarWaveglassRim.variables, each +1 then −1.
        let variables: [PolarVariable] = PolarWaveglassRim.variables(small.level)
        #expect(variables == [Self.v(0, .petals), Self.v(0, .amplitude), Self.v(0, .twist)])
        for index in 0..<variables.count {
            #expect(Self.smallMoves[2 * index].variable == variables[index])
            #expect(Self.smallMoves[2 * index].direction == 1)
            #expect(Self.smallMoves[2 * index + 1].variable == variables[index])
            #expect(Self.smallMoves[2 * index + 1].direction == -1)
        }
        // A setting of another shape has no moves.
        #expect(small.moves(in: Self.setting([4], [2, 1], [10, 23])).isEmpty)
        #expect(small.moves(in: Self.setting([4, 1], [2], [10, 23])).isEmpty)
        #expect(small.moves(in: Self.setting([4, 1], [2, 1], [10, 23, 0])).isEmpty)

        // A one-entry petal list has no move; the amplitude and twist of the same lens do.
        let single: Puzzle = Puzzle(level: try Fixture.counterexample1())
        let singleMoves: [Move] = [Self.m(0, .amplitude, 1), Self.m(0, .amplitude, -1), Self.m(0, .twist, 1),
                                   Self.m(0, .twist, -1)]
        #expect(single.moves(in: single.start) == singleMoves)

        // Lens by lens: lens 0's dials before lens 1's twist.
        let two: Puzzle = Puzzle(level: try Fixture.counterexample1(id: "r03-g09-cx-two-lens", secondLens: true))
        let twoMoves: [Move] = [
            Self.m(0, .amplitude, 1), Self.m(0, .amplitude, -1), Self.m(0, .twist, 1), Self.m(0, .twist, -1),
            Self.m(1, .twist, 1), Self.m(1, .twist, -1),
        ]
        #expect(two.moves(in: two.start) == twoMoves)
    }

    @Test func applyStepsAndRefusesExactlyWherePlayRefuses() throws {
        let small: Puzzle = Puzzle(level: try Fixture.small())
        let start: PolarSetting = small.start
        // Explicit refusals: fixed dials, lenses outside the level, bad directions, other shapes, values off the list.
        let refused: [(Move, PolarSetting)] = [
            (Self.m(1, .petals, 1), start), (Self.m(1, .amplitude, -1), start), (Self.m(1, .twist, 1), start),
            (Self.m(2, .petals, 1), start), (Self.m(-1, .twist, -1), start), (Self.m(0, .petals, 0), start),
            (Self.m(0, .twist, 2), start), (Self.m(0, .amplitude, -2), start),
            (Self.m(0, .petals, 1), Self.setting([4], [2, 1], [10, 23])),
            (Self.m(0, .twist, 1), Self.setting([4, 1], [2, 1], [10])),
            (Self.m(0, .petals, 1), Self.fx(5, 2, 10)), (Self.m(0, .amplitude, 1), Self.fx(4, 4, 10)),
        ]
        for item in refused {
            #expect(small.apply(item.0, to: item.1) == nil, "\(item.0) on \(item.1.line)")
        }
        // Accepted steps wrap: petals 4 → 2 and 2 → 4, amplitude 2 → 3, 3 → 1, 1 → 3, twist 23 → 0 and 0 → 23.
        let accepted: [(Move, PolarSetting, PolarSetting)] = [
            (Self.m(0, .petals, 1), start, Self.fx(2, 2, 10)),
            (Self.m(0, .petals, -1), start, Self.fx(3, 2, 10)),
            (Self.m(0, .petals, -1), Self.fx(2, 2, 10), Self.fx(4, 2, 10)),
            (Self.m(0, .amplitude, 1), start, Self.fx(4, 3, 10)),
            (Self.m(0, .amplitude, 1), Self.fx(4, 3, 10), Self.fx(4, 1, 10)),
            (Self.m(0, .amplitude, -1), Self.fx(4, 1, 10), Self.fx(4, 3, 10)),
            (Self.m(0, .twist, 1), Self.fx(4, 2, 23), Self.fx(4, 2, 0)),
            (Self.m(0, .twist, -1), Self.fx(4, 2, 0), Self.fx(4, 2, 23)),
            (Self.m(0, .twist, -1), start, Self.fx(4, 2, 9)),
        ]
        for item in accepted {
            #expect(small.apply(item.0, to: item.1) == item.2, "\(item.0) on \(item.1.line)")
        }

        // After several prefixes, every probe (listed or not) is accepted by the play exactly when `apply` gives a
        // setting, and then with that setting and one more move.
        var probes: [Move] = Self.smallMoves
        let extra: [Move] = [
            Self.m(1, .petals, 1), Self.m(1, .amplitude, -1), Self.m(1, .twist, 1), Self.m(2, .twist, 1),
            Self.m(-1, .petals, 1), Self.m(0, .twist, 0), Self.m(0, .petals, 2),
        ]
        for candidate in extra { probes.append(candidate) }
        let prefixes: [[Move]] = [
            [], [Self.m(0, .petals, 1)], [Self.m(0, .amplitude, 1), Self.m(0, .amplitude, 1)],
            [Self.m(0, .twist, -1), Self.m(0, .twist, -1), Self.m(0, .petals, -1)],
        ]
        var refusedCount: Int = 0
        var acceptedCount: Int = 0
        for prefix in prefixes {
            var base: PolarWaveglassPlay = PolarWaveglassPlay(level: small.level)
            var tick: Int = 0
            for candidate in prefix {
                _ = base.apply(Self.action(candidate, tick: tick))
                tick += 1
            }
            #expect(base.moves == prefix.count)
            let state: PolarSetting = base.setting
            for candidate in probes {
                var play: PolarWaveglassPlay = base
                let result: Result<PolarWaveglassPlay.Outcome, ActionRejected> =
                    play.apply(Self.action(candidate, tick: tick))
                let applied: PolarSetting? = small.apply(candidate, to: state)
                switch result {
                case .success:
                    #expect(play.setting == applied, "prefix \(prefix.count) move \(candidate)")
                    #expect(play.moves == prefix.count + 1, "prefix \(prefix.count) move \(candidate)")
                    acceptedCount += 1
                case .failure(let rejection):
                    #expect(applied == nil, "prefix \(prefix.count) move \(candidate)")
                    let reasons: Set<ActionRejected.Reason> = [.unknownControl, .badDirection, .fixedDial]
                    #expect(reasons.contains(rejection.reason), "prefix \(prefix.count) move \(candidate)")
                    refusedCount += 1
                }
            }
        }
        #expect(acceptedCount == 4 * Self.smallMoves.count)
        #expect(refusedCount == 4 * extra.count)
    }

    @Test func isSolvedEqualsJudgementOnEverySetting() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let settings: [PolarSetting] = Self.smallSettings()
        #expect(settings.count == 216)
        #expect(Set(settings).count == 216)
        let states: [PolarSetting] = Self.reachable(puzzle)
        #expect(states.count == 216)
        #expect(Set(states) == Set(settings))
        var solved: [PolarSetting] = []
        for state in settings {
            let judged: Bool = PolarWaveglassRim.judge(puzzle.level, state) == .solved
            #expect(puzzle.isSolved(state) == judged, "state \(state.line)")
            if puzzle.isSolved(state) { solved.append(state) }
        }
        #expect(solved == [Self.fx(3, 1, 9)])

        // A certified-impossible level is never solved.
        let impossible: Puzzle = Puzzle(level: try Fixture.counterexample1())
        let impossibleStates: [PolarSetting] = Self.reachable(impossible)
        #expect(impossibleStates.count == 48)
        for state in impossibleStates {
            #expect(!impossible.isSolved(state), "state \(state.line)")
        }
        // With the second lens it is solved only with lens 0 at its start and lens 1 at twist 3.
        let two: Puzzle = Puzzle(level: try Fixture.counterexample1(id: "r03-g09-cx-two-lens", secondLens: true))
        let twoStates: [PolarSetting] = Self.reachable(two)
        #expect(twoStates.count == 1_152)
        var twoSolved: [PolarSetting] = []
        for state in twoStates where two.isSolved(state) { twoSolved.append(state) }
        #expect(twoSolved == [Self.setting([2, 1], [1, 1], [0, 3])])
    }

    @Test func certifyValidWithShortestThree() throws {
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
            #expect(certificate.shortest == 3, "promise \(promise)")
            #expect(certificate.solvedStates == 1, "promise \(promise)")
            #expect(certificate.maxBranching == 6, "promise \(promise)")
            #expect(certificate.explored == 216, "promise \(promise)")
        }
        // The three witness moves commute: six shortest orders, so no unique solution path.
        let unique: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                   solution: Self.witness, uniqueness: .solution,
                                                                   budget: budget)
        #expect(PuzzleValidator.certify(unique, rules: puzzle).verdict == .notUnique)
        // Another order of the same moves certifies too.
        let reordered: [Move] = [Self.witness[2], Self.witness[0], Self.witness[1]]
        let other: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: reordered, uniqueness: .goal,
                                                                  budget: budget)
        #expect(PuzzleValidator.certify(other, rules: puzzle).verdict == .valid)
    }

    @Test func certifyNamesAnIllegalMoveAndRefusesANonSolvingWitness() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 16)
        // A fixed dial is not a move of the level.
        var locked: [Move] = [Self.m(1, .twist, 1)]
        for candidate in Self.witness { locked.append(candidate) }
        let lockedLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                        solution: locked, budget: budget)
        #expect(PuzzleValidator.certify(lockedLevel, rules: puzzle).verdict == .illegalMove(0))
        let bad: [Move] = [Self.witness[0], Self.m(0, .twist, 2)]
        let badLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                     solution: bad, budget: budget)
        #expect(PuzzleValidator.certify(badLevel, rules: puzzle).verdict == .illegalMove(1))
        // Counterexample 2's two steps leave the first crest at 112: not solved.
        let partial: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                    solution: [Self.witness[0], Self.witness[2]],
                                                                    uniqueness: .goal, budget: budget)
        #expect(PuzzleValidator.certify(partial, rules: puzzle).verdict == .notSolved)
        let empty: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: [], budget: budget)
        #expect(PuzzleValidator.certify(empty, rules: puzzle).verdict == .notSolved)
        // A certified-impossible level certifies no witness.
        let impossible: Puzzle = Puzzle(level: try Fixture.counterexample1())
        let refuted: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: impossible.rulesID,
                                                                    start: impossible.start,
                                                                    solution: [Self.m(0, .twist, 1)], budget: budget)
        #expect(PuzzleValidator.certify(refuted, rules: impossible).verdict == .notSolved)
    }

    @Test func movesEncodeAsVariableAndDirection() throws {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let moves: [Move] = [Self.m(0, .petals, -1), Self.m(3, .amplitude, 1), Self.m(1, .twist, -1)]
        let texts: [String] = [
            "{\"direction\":-1,\"variable\":{\"dial\":\"petals\",\"lens\":0}}",
            "{\"direction\":1,\"variable\":{\"dial\":\"amplitude\",\"lens\":3}}",
            "{\"direction\":-1,\"variable\":{\"dial\":\"twist\",\"lens\":1}}",
        ]
        for index in 0..<moves.count {
            let data: Data = try encoder.encode(moves[index])
            #expect(String(decoding: data, as: UTF8.self) == texts[index])
            #expect(try JSONDecoder().decode(Move.self, from: data) == moves[index])
        }
        let broken: Data = Data("{\"direction\":1,\"variable\":{\"dial\":\"colour\",\"lens\":0}}".utf8)
        #expect(throws: DecodingError.self) { _ = try JSONDecoder().decode(Move.self, from: broken) }
    }
}
