// SpectrumGardenPuzzleTests — feature R03-G13-01 T-R03G1301-014 (agent C) (FR-R03G1301-010; User Story 5;
// SC-R03G1301-006; analyze amendments I2 and U1; contracts/spectrum-garden-core.md). Spectrum Garden as a puzzle
// contract: the rules id and start; the moves in their fixed order (`SpectrumGardenLight.turns`: turnable lamps
// row-major, +1 before −1) on every reachable state, equal to an independent list written here; `apply` returns nil
// exactly where the play refuses the turn of that bed (a flower, a soil bed, a pinned lamp; a control outside the
// garden has no id and is refused too) and otherwise the play's setting; `isSolved` equals the judgement and the
// independent `GardenFixtures.plainJudge` on all 1,728 reachable settings of `r03-g13-fx-small`, exactly one of which
// solves (1 0 1 7 5), and is never true on the 144 reachable settings of counterexamples 1 and 2 (certified
// impossible); `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal` and the witness r0c0 +1 three
// times, then r0c2 −1 twice (`GardenFixtures.fxWitness`, analyze amendment U1) gives `valid` with shortest 5, one
// solved setting, 1,728 explored and branching 6 (SC-R03G1301-006); `.solution` is `notUnique` because 10 sequences
// share the shortest length (the validator saturates its path count at 2); counterexample 3 has 12 solved settings
// among its 144 (counted here by search; the certificate saturates `solvedStates` at 2, so `.goal` is `notUnique`
// and `.none` is `valid` with shortest 1); an illegal move is named and a witness that does not solve is refused; a
// move round-trips through its Codable form and a bad direction does not decode.
//
// Fixture levels: agent B's shared `GardenFixtures` (fx-small and the three counterexamples). Settings with
// `GardenSetting(hues:)`, moves with `DialTurn(control:direction:)`. Explicit types, plain loops. Values checked by
// agent C's independent Python model of the validator (2026-12-22).
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SpectrumGardenCore

@Suite struct SpectrumGardenPuzzleTests {
    typealias Puzzle = SpectrumGardenPuzzle
    typealias Level = SpectrumGardenLevel

    /// The dial step of bed `control` by `direction` (+1 or −1); traps on any other direction.
    static func d(_ control: Int, _ direction: Int) -> DialTurn {
        guard let turn = DialTurn(control: control, direction: direction) else {
            preconditionFailure("direction \(direction) is not +1 or -1")
        }
        return turn
    }

    /// The only solution of fx-small.
    static let smallSolution: [Int] = [1, 0, 1, 7, 5]

    /// The fx-small witness written out: r0c0 +1 three times, then r0c2 −1 twice.
    static let witness: [DialTurn] = [d(0, 1), d(0, 1), d(0, 1), d(2, -1), d(2, -1)]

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

    /// The dial steps of `level`, written independently: every lamp that is not pinned, in row-major order (lamps
    /// are stored sorted), +1 before −1.
    static func expectedTurns(_ level: Level) -> [DialTurn] {
        var result: [DialTurn] = []
        for lamp in level.lamps where !level.pinned.contains(lamp) {
            result.append(d(lamp, 1))
            result.append(d(lamp, -1))
        }
        return result
    }

    /// A fairness budget of 1 … 18 moves (18 is fx-small's farthest setting), default branching and nodes.
    static func budget() throws -> FairnessBudget {
        try FairnessBudget(minLength: 1, maxLength: 18)
    }

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = Puzzle(level: try GardenFixtures.fxSmall())
        #expect(puzzle.rulesID == "r03-g13-spectrum-garden")
        #expect(puzzle.start == GardenSetting(hues: [10, 2, 1, 7, 5]))
        #expect(puzzle.start == puzzle.level.startSetting)
        #expect(!puzzle.isSolved(puzzle.start))
        let other: Puzzle = Puzzle(level: try GardenFixtures.cxWrap())
        #expect(other.rulesID == puzzle.rulesID)
        #expect(other.start == GardenSetting(hues: [7, 8]))
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = Puzzle(level: try GardenFixtures.fxSmall())
        let startMoves: [DialTurn] = [
            Self.d(0, 1), Self.d(0, -1), Self.d(2, 1), Self.d(2, -1), Self.d(6, 1), Self.d(6, -1),
        ]
        #expect(small.moves(in: small.start) == startMoves)
        #expect(Self.expectedTurns(small.level) == startMoves)
        #expect(SpectrumGardenLight.turns(small.level) == startMoves)
        let states: [GardenSetting] = Self.reachable(small)
        #expect(states.count == 1_728)
        #expect(states.count == small.level.settingCount)
        for state in states {
            #expect(small.moves(in: state) == startMoves, "state \(state.line)")
        }
        // Counterexample 3: both lamps turn, no pin.
        let wrap: Puzzle = Puzzle(level: try GardenFixtures.cxWrap())
        let wrapMoves: [DialTurn] = [Self.d(0, 1), Self.d(0, -1), Self.d(3, 1), Self.d(3, -1)]
        #expect(wrap.moves(in: wrap.start) == wrapMoves)
        #expect(Self.expectedTurns(wrap.level) == wrapMoves)
        let wrapStates: [GardenSetting] = Self.reachable(wrap)
        #expect(wrapStates.count == 144)
        for state in wrapStates {
            #expect(wrap.moves(in: state) == wrapMoves, "state \(state.line)")
        }
    }

    @Test func applyRefusesExactlyWherePlayRefuses() throws {
        let small: Puzzle = Puzzle(level: try GardenFixtures.fxSmall())
        let start: GardenSetting = small.start
        // Explicit refusals: flowers, pinned lamps, controls outside the garden.
        let refused: [DialTurn] = [
            Self.d(1, 1), Self.d(3, -1), Self.d(5, 1), Self.d(7, -1), Self.d(4, 1), Self.d(4, -1), Self.d(8, 1),
            Self.d(8, -1), Self.d(-1, 1), Self.d(9, 1), Self.d(100, -1),
        ]
        for turn in refused {
            #expect(small.apply(turn, to: start) == nil, "\(turn)")
        }
        #expect(small.apply(Self.d(0, 1), to: start) == GardenSetting(hues: [11, 2, 1, 7, 5]))
        #expect(small.apply(Self.d(2, -1), to: start) == GardenSetting(hues: [10, 1, 1, 7, 5]))
        #expect(small.apply(Self.d(6, -1), to: start) == GardenSetting(hues: [10, 2, 1, 6, 5]))

        // After several prefixes, every bed in both directions is accepted by the play exactly when `apply` gives a
        // setting, and then with that setting and one more move.
        let prefixes: [[DialTurn]] = [[], [Self.witness[0], Self.witness[1]], Self.witness]
        var accepted: Int = 0
        var refusedCount: Int = 0
        for prefix in prefixes {
            let counts: (Int, Int) = Self.compareWithPlay(small, prefix: prefix)
            accepted += counts.0
            refusedCount += counts.1
        }
        #expect(accepted == 18)
        #expect(refusedCount == 36)

        // Counterexample 3: the flower and the soil bed are refused by both.
        let wrap: Puzzle = Puzzle(level: try GardenFixtures.cxWrap())
        var wrapAccepted: Int = 0
        var wrapRefused: Int = 0
        let wrapPrefixes: [[DialTurn]] = [[], [Self.d(3, 1)]]
        for prefix in wrapPrefixes {
            let counts: (Int, Int) = Self.compareWithPlay(wrap, prefix: prefix)
            wrapAccepted += counts.0
            wrapRefused += counts.1
        }
        #expect(wrapAccepted == 8)
        #expect(wrapRefused == 8)
        #expect(wrap.apply(Self.d(1, 1), to: wrap.start) == nil)
        #expect(wrap.apply(Self.d(2, -1), to: wrap.start) == nil)
    }

    /// Plays `prefix` on `puzzle`'s level, then compares every bed of the garden in both directions with the play:
    /// the play accepts the turn exactly when `apply` gives a setting, and then reaches it with one more move.
    /// Returns (accepted, refused).
    static func compareWithPlay(_ puzzle: Puzzle, prefix: [DialTurn]) -> (Int, Int) {
        let level: Level = puzzle.level
        var base: SpectrumGardenPlay = SpectrumGardenPlay(level: level)
        var tick: Int = 0
        for turn in prefix {
            let id: String = SpectrumGardenLight.bedID(level, bed: turn.control) ?? "?"
            let result: Result<SpectrumGardenPlay.Outcome, ActionRejected> =
                base.apply(.turn(lamp: id, direction: turn.direction, tick: tick))
            #expect(result == .success(.open), "\(turn)")
            tick += 1
        }
        #expect(base.moves == prefix.count)
        let state: GardenSetting = base.setting
        var accepted: Int = 0
        var refused: Int = 0
        let directions: [Int] = [1, -1]
        for bed in 0..<(level.rows * level.columns) {
            for direction in directions {
                let turn: DialTurn = Self.d(bed, direction)
                let applied: GardenSetting? = puzzle.apply(turn, to: state)
                guard let id = SpectrumGardenLight.bedID(level, bed: bed) else {
                    Issue.record("bed \(bed) has no id")
                    continue
                }
                var play: SpectrumGardenPlay = base
                let result: Result<SpectrumGardenPlay.Outcome, ActionRejected> =
                    play.apply(.turn(lamp: id, direction: direction, tick: tick))
                switch result {
                case .success:
                    #expect(play.setting == applied, "\(bed) \(direction)")
                    #expect(play.moves == prefix.count + 1, "\(bed) \(direction)")
                    accepted += 1
                case .failure(let rejection):
                    #expect(applied == nil, "\(bed) \(direction)")
                    let reasons: Set<ActionRejected.Reason> = [.unknownLamp, .pinnedLamp]
                    #expect(reasons.contains(rejection.reason), "\(bed) \(direction)")
                    refused += 1
                }
            }
        }
        return (accepted, refused)
    }

    @Test func isSolvedEqualsJudgementOnEveryReachableState() throws {
        let puzzle: Puzzle = Puzzle(level: try GardenFixtures.fxSmall())
        let states: [GardenSetting] = Self.reachable(puzzle)
        #expect(states.count == 1_728)
        var solved: [GardenSetting] = []
        for state in states {
            let judged: Bool = SpectrumGardenLight.judge(puzzle.level, state) == .solved
            #expect(puzzle.isSolved(state) == judged, "state \(state.line)")
            let plain: Bool = GardenFixtures.plainJudge(puzzle.level, state.hues) == "solved"
            #expect(puzzle.isSolved(state) == plain, "state \(state.line)")
            if puzzle.isSolved(state) { solved.append(state) }
        }
        #expect(solved == [GardenSetting(hues: Self.smallSolution)])

        // Certified-impossible levels are never solved (counterexamples 1 and 2).
        let impossibles: [Level] = [try GardenFixtures.cxTwins(), try GardenFixtures.cxShadow()]
        for level in impossibles {
            let impossible: Puzzle = Puzzle(level: level)
            let impossibleStates: [GardenSetting] = Self.reachable(impossible)
            #expect(impossibleStates.count == 144, "\(level.id)")
            for state in impossibleStates {
                #expect(!impossible.isSolved(state), "\(level.id) state \(state.line)")
                #expect(GardenFixtures.plainJudge(level, state.hues) != "solved", "\(level.id) state \(state.line)")
            }
        }
        // Counterexample 3: 12 of its 144 settings solve (the two hues sum to 4 on the ring).
        let wrap: Puzzle = Puzzle(level: try GardenFixtures.cxWrap())
        var wrapSolved: Int = 0
        for state in Self.reachable(wrap) {
            let plain: Bool = GardenFixtures.plainJudge(wrap.level, state.hues) == "solved"
            #expect(wrap.isSolved(state) == plain, "state \(state.line)")
            #expect(wrap.isSolved(state) == ((state.hues[0] + state.hues[1]) % 12 == 4), "state \(state.line)")
            if wrap.isSolved(state) { wrapSolved += 1 }
        }
        #expect(wrapSolved == 12)
    }

    @Test func certifyValidWithShortestFive() throws {
        let puzzle: Puzzle = Puzzle(level: try GardenFixtures.fxSmall())
        #expect(GardenFixtures.fxWitness == Self.witness)
        let budget: FairnessBudget = try Self.budget()
        let promises: [PuzzleUniqueness] = [.goal, .none]
        for promise in promises {
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: GardenFixtures.fxWitness,
                                                                      uniqueness: promise, budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
            #expect(certificate.verdict == .valid, "promise \(promise)")
            #expect(certificate.isValid, "promise \(promise)")
            #expect(certificate.shortest == 5, "promise \(promise)")
            #expect(certificate.solvedStates == 1, "promise \(promise)")
            #expect(certificate.shortestPaths == 2, "promise \(promise)")
            #expect(certificate.maxBranching == 6, "promise \(promise)")
            #expect(certificate.explored == 1_728, "promise \(promise)")
        }
        // Ten sequences share the shortest length, so the solution promise does not hold.
        let solution: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                     solution: GardenFixtures.fxWitness,
                                                                     uniqueness: .solution, budget: budget)
        let notUnique: PuzzleCertificate = PuzzleValidator.certify(solution, rules: puzzle)
        #expect(notUnique.verdict == .notUnique)
        #expect(notUnique.shortest == 5)
        // The witness replays to the solution.
        var state: GardenSetting = puzzle.start
        for turn in GardenFixtures.fxWitness {
            guard let next = puzzle.apply(turn, to: state) else {
                Issue.record("witness turn \(turn) refused")
                return
            }
            state = next
        }
        #expect(state == GardenSetting(hues: Self.smallSolution))
    }

    @Test func certifyCounterexampleThreeFindsSeveralSolvedSettings() throws {
        let wrap: Puzzle = Puzzle(level: try GardenFixtures.cxWrap())
        let budget: FairnessBudget = try Self.budget()
        let witness: [DialTurn] = [Self.d(3, 1)]
        let open: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: wrap.rulesID, start: wrap.start,
                                                                 solution: witness, uniqueness: .none, budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(open, rules: wrap)
        #expect(certificate.verdict == .valid)
        #expect(certificate.shortest == 1)
        #expect(certificate.explored == 144)
        #expect(certificate.maxBranching == 4)
        // The validator saturates its counts at 2: r0c0 +1 and r1c1 +1 both solve in one step.
        #expect(certificate.solvedStates == 2)
        #expect(certificate.shortestPaths == 2)
        #expect(wrap.isSolved(GardenSetting(hues: [8, 8])))
        #expect(wrap.isSolved(GardenSetting(hues: [7, 9])))
        let goal: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: wrap.rulesID, start: wrap.start,
                                                                 solution: witness, uniqueness: .goal, budget: budget)
        #expect(PuzzleValidator.certify(goal, rules: wrap).verdict == .notUnique)
    }

    @Test func certifyNamesAnIllegalMoveAndRefusesANonSolvingWitness() throws {
        let puzzle: Puzzle = Puzzle(level: try GardenFixtures.fxSmall())
        let budget: FairnessBudget = try Self.budget()
        // A pinned lamp, a flower and a control outside the garden are not moves of the level.
        let illegal: [DialTurn] = [Self.d(4, 1), Self.d(1, -1), Self.d(9, 1)]
        for turn in illegal {
            var solution: [DialTurn] = [turn]
            for move in Self.witness { solution.append(move) }
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: solution, budget: budget)
            #expect(PuzzleValidator.certify(level, rules: puzzle).verdict == .illegalMove(0), "\(turn)")
        }
        // Four of the five witness steps do not solve; neither does the empty witness.
        let partial: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                    solution: Array(Self.witness.prefix(4)),
                                                                    uniqueness: .goal, budget: budget)
        #expect(PuzzleValidator.certify(partial, rules: puzzle).verdict == .notSolved)
        let empty: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: [], budget: budget)
        #expect(PuzzleValidator.certify(empty, rules: puzzle).verdict == .notSolved)
        // A certified-impossible level certifies no witness.
        let twins: Puzzle = Puzzle(level: try GardenFixtures.cxTwins())
        let first: [DialTurn] = twins.moves(in: twins.start)
        #expect(first.count == 4)
        let refuted: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: twins.rulesID, start: twins.start,
                                                                    solution: [first[0]], budget: budget)
        #expect(PuzzleValidator.certify(refuted, rules: twins).verdict == .notSolved)
    }

    @Test func movesRoundTripThroughCodable() throws {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        var texts: Set<String> = []
        for move in [Self.d(0, 1), Self.d(2, -1), Self.d(6, 1)] {
            let data: Data = try encoder.encode(move)
            texts.insert(String(decoding: data, as: UTF8.self))
            #expect(try JSONDecoder().decode(DialTurn.self, from: data) == move)
            #expect(try encoder.encode(move) == data)
        }
        #expect(texts.count == 3)
        #expect(texts.contains("{\"control\":0,\"direction\":1}"))
        #expect(texts.contains("{\"control\":2,\"direction\":-1}"))
        let bad: Data = Data("{\"control\":0,\"direction\":2}".utf8)
        #expect(throws: DecodingError.self) { try JSONDecoder().decode(DialTurn.self, from: bad) }
    }
}
