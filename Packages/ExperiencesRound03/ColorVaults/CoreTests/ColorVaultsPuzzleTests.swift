// ColorVaultsPuzzleTests — feature R03-G16-01 T-R03G1601-014 (agent C) (FR-R03G1601-010; User Story 5;
// SC-R03G1601-006; research S5; contracts/color-vaults-core.md). Color Vaults as a puzzle contract: the rules id and
// start; the moves in their fixed order (`ColorVaultsField.turns`: each turnable gate in chamber order, +1 before −1)
// on every reachable state, equal to an independent list written here; `apply` returns nil exactly where the play
// refuses the turn of that gate (a pinned gate; the outer vault and a control past the last chamber have no id and are
// refused too) and otherwise the play's setting; `isSolved` equals the judgement on all 1,728 reachable settings of
// `r03-g16-fx-small` (the same set as the fixtures' `allSettings`), exactly one of which solves (gates 2, 3, 4 = 3, 8,
// 8), equals it on the 12 of counterexample 2 (one solves: gate 1 shift 2) and counterexample 3 (one solves: gate 2
// shift 1) and is never true on the 12 of counterexample 1; the test's own breadth-first search finds the solution 5
// steps away by exactly 10 shortest sequences, the farthest setting 18 steps away and 1,174 settings within 10 steps;
// `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 10)` and the
// witness control 2 −1 twice, control 3 −1 three times gives `valid` with shortest 5, one solved setting, branching 6
// and a saturated path count of 2 (SC-R03G1601-006); `.solution` is `notUnique` (10 shortest sequences);
// counterexamples 2 and 3 certify under `.solution` with one shortest path; an illegal move is named and a witness that
// does not solve is refused.
//
// NOTE for the lead (explored count, research S5): `explored` is the number of settings the validator discovers within
// `maxLength` steps (a solved setting is not expanded, but every neighbour of the solution is reached another way).
// Agent C's Python model of `PuzzleValidator.certify` over the lead's model.py (2026-12-23) gives 1,174 at maxLength
// 10, equal to the model's breadth-first count within 10 steps, and 1,728 at maxLength 18. The maxLength 10 value is
// read from the first host run through `checkPin("explored", …, "RECORD")` and compared with 1,174 there; a difference
// is traced, not pinned blindly. The maxLength 18 certification asserts 1,728 (the whole space, spec §Certified
// fixture).
//
// ASSUMPTIONS (agent B's fixtures): `VaultFixtures.fxSmall()`, `.cxClash()`, `.cxShade()`, `.cxNest()` throw
// `ColorVaultsError`, read only in `VaultPuzzleFixture`; `VaultFixtures.allSettings(_:)` lists every setting of a
// level; `VaultFixtures.checkPin(_:_:_:)` takes (label, actual, pinned). Settings with `VaultSetting(shifts:)`, moves
// with `DialTurn(control:direction:)`. Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorVaultsCore

/// The fixture levels of the puzzle tests; the only place that names agent B's fixture API.
private enum VaultPuzzleFixture {
    /// `r03-g16-fx-small`.
    static func small() throws -> ColorVaultsLevel { try VaultFixtures.fxSmall() }
    /// Counterexample 1, certified impossible.
    static func clash() throws -> ColorVaultsLevel { try VaultFixtures.cxClash() }
    /// Counterexample 2, one setting solves.
    static func shade() throws -> ColorVaultsLevel { try VaultFixtures.cxShade() }
    /// Counterexample 3, one setting solves.
    static func nest() throws -> ColorVaultsLevel { try VaultFixtures.cxNest() }
    /// Every setting of `level` (agent B's shared enumeration).
    static func allSettings(_ level: ColorVaultsLevel) -> [VaultSetting] {
        VaultFixtures.allSettings(level)
    }
    /// Checks `actual` against `pinned` by the "RECORD" rule (agent B's shared `checkPin`).
    static func checkPin(_ label: String, _ actual: String, _ pinned: String) {
        VaultFixtures.checkPin(label, actual, pinned)
    }
}

@Suite struct ColorVaultsPuzzleTests {
    typealias Puzzle = ColorVaultsPuzzle
    typealias Level = ColorVaultsLevel
    typealias Field = ColorVaultsField
    private typealias Fixture = VaultPuzzleFixture

    /// The validator's explored count on fx-small at maxLength 10: "RECORD" until the first host run is compared with
    /// the model's 1,174 (file header); then the lead pins it.
    static let pinnedExplored: String = "1174"

    /// The gate step of `control` by `direction` (+1 or −1); traps on any other direction.
    static func d(_ control: Int, _ direction: Int) -> DialTurn {
        guard let turn = DialTurn(control: control, direction: direction) else {
            preconditionFailure("direction \(direction) is not +1 or -1")
        }
        return turn
    }

    /// The fx-small setting with gates 2, 3 and 4 at `g2`, `g3` and `g4` (the pinned gates at 9, 11 and 1).
    static func fx(_ g2: Int, _ g3: Int, _ g4: Int) -> VaultSetting {
        VaultSetting(shifts: [0, 9, g2, g3, g4, 11, 1])
    }

    /// The only solution of fx-small.
    static let smallSolution: VaultSetting = fx(3, 8, 8)

    /// The fx-small witness written out: control 2 (g2) −1 twice, control 3 (g3) −1 three times.
    static let witness: [DialTurn] = [d(2, -1), d(2, -1), d(3, -1), d(3, -1), d(3, -1)]

    /// Every state reachable from the start by breadth-first search in move order, in discovery order.
    static func reachable(_ puzzle: Puzzle) -> [VaultSetting] {
        var seen: Set<VaultSetting> = [puzzle.start]
        var queue: [VaultSetting] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: VaultSetting = queue[head]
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

    /// The gate steps of `level`, written independently: every chamber 1 … n − 1 whose gate is not pinned, in order;
    /// +1 then −1 (no gate stops, so the list does not depend on the state).
    static func expectedTurns(_ level: Level) -> [DialTurn] {
        var result: [DialTurn] = []
        for chamber in 1..<level.chamberCount where !level.pinned.contains(chamber) {
            result.append(d(chamber, 1))
            result.append(d(chamber, -1))
        }
        return result
    }

    /// The breadth-first distance of every reachable state and the number of shortest move sequences to it, counted
    /// independently of the validator (no saturation, solved states expanded too).
    static func distancesAndCounts(_ puzzle: Puzzle) -> ([VaultSetting: Int], [VaultSetting: Int]) {
        var distance: [VaultSetting: Int] = [puzzle.start: 0]
        var count: [VaultSetting: Int] = [puzzle.start: 1]
        var queue: [VaultSetting] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: VaultSetting = queue[head]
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

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        #expect(puzzle.rulesID == "r03-g16-color-vaults")
        #expect(puzzle.start == Self.fx(5, 11, 8))
        #expect(puzzle.start == puzzle.level.startSetting)
        #expect(!puzzle.isSolved(puzzle.start))
        let other: Puzzle = Puzzle(level: try Fixture.nest())
        #expect(other.rulesID == puzzle.rulesID)
        #expect(other.start == VaultSetting(shifts: [0, 7, 6, 1, 4]))
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = Puzzle(level: try Fixture.small())
        let startMoves: [DialTurn] = [
            Self.d(2, 1), Self.d(2, -1), Self.d(3, 1), Self.d(3, -1), Self.d(4, 1), Self.d(4, -1),
        ]
        #expect(small.moves(in: small.start) == startMoves)
        #expect(Self.expectedTurns(small.level) == startMoves)
        #expect(Field.turns(small.level, small.start) == startMoves)
        let states: [VaultSetting] = Self.reachable(small)
        #expect(states.count == 1_728)
        #expect(states.count == small.level.settingCount)
        #expect(Set(states) == Set(Fixture.allSettings(small.level)))
        for state in states {
            #expect(small.moves(in: state) == startMoves, "state \(state.line)")
            // The outer vault and the pinned gates 1, 5 and 6 keep their shifts in every reachable state.
            let fixed: Bool = state.shifts[0] == 0 && state.shifts[1] == 9 && state.shifts[5] == 11
                && state.shifts[6] == 1
            #expect(fixed, "state \(state.line)")
        }
        // Counterexample 3: one turnable gate, 12 states.
        let nest: Puzzle = Puzzle(level: try Fixture.nest())
        #expect(nest.moves(in: nest.start) == [Self.d(2, 1), Self.d(2, -1)])
        let nestStates: [VaultSetting] = Self.reachable(nest)
        #expect(nestStates.count == 12)
        for state in nestStates {
            #expect(nest.moves(in: state) == Self.expectedTurns(nest.level), "state \(state.line)")
        }
    }

    @Test func applyRefusesExactlyWherePlayRefuses() throws {
        let small: Puzzle = Puzzle(level: try Fixture.small())
        let start: VaultSetting = small.start
        // Explicit refusals: the pinned gates, the outer vault, controls of no chamber.
        let refused: [DialTurn] = [
            Self.d(1, 1), Self.d(1, -1), Self.d(5, 1), Self.d(5, -1), Self.d(6, 1), Self.d(6, -1), Self.d(0, 1),
            Self.d(0, -1), Self.d(-1, 1), Self.d(7, 1), Self.d(8, -1), Self.d(100, 1),
        ]
        for turn in refused {
            #expect(small.apply(turn, to: start) == nil, "\(turn)")
        }
        #expect(small.apply(Self.d(2, -1), to: start) == Self.fx(4, 11, 8))
        #expect(small.apply(Self.d(3, 1), to: start) == Self.fx(5, 0, 8))
        #expect(small.apply(Self.d(4, -1), to: start) == Self.fx(5, 11, 7))
        // A shift 0 turned −1 wraps to 11.
        #expect(small.apply(Self.d(2, -1), to: Self.fx(0, 11, 8)) == Self.fx(11, 11, 8))

        // After several prefixes, every gate in both directions is accepted by the play exactly when `apply` gives a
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
        #expect(refusedCount == 18)

        // Counterexample 3: the three pinned gates are refused by both.
        let nest: Puzzle = Puzzle(level: try Fixture.nest())
        let nestCounts: (Int, Int) = Self.compareWithPlay(nest, prefix: [])
        #expect(nestCounts.0 == 2)
        #expect(nestCounts.1 == 6)
        #expect(nest.apply(Self.d(5, 1), to: nest.start) == nil)
        #expect(nest.apply(Self.d(0, 1), to: nest.start) == nil)
    }

    /// Plays `prefix` on `puzzle`'s level, then compares every gate 1 … n − 1 of the level in both directions with
    /// the play: the play accepts the turn exactly when `apply` gives a setting, and then reaches it with one more
    /// move. The outer vault and the control past the last chamber have no id and are refused by both. Returns
    /// (accepted, refused) over the gates 1 … n − 1.
    static func compareWithPlay(_ puzzle: Puzzle, prefix: [DialTurn]) -> (Int, Int) {
        let level: Level = puzzle.level
        var base: ColorVaultsPlay = ColorVaultsPlay(level: level)
        var tick: Int = 0
        for turn in prefix {
            let id: String = Field.gateID(level, control: turn.control) ?? "?"
            let result: Result<ColorVaultsPlay.Outcome, ActionRejected> =
                base.apply(.turn(gate: id, direction: turn.direction, tick: tick))
            #expect(result == .success(.open), "\(turn)")
            tick += 1
        }
        #expect(base.moves == prefix.count)
        let state: VaultSetting = base.setting
        let count: Int = level.chamberCount
        let directions: [Int] = [1, -1]
        // The outer vault and the control past the last chamber.
        for control in [0, count] {
            #expect(Field.gateID(level, control: control) == nil, "control \(control)")
            var play: ColorVaultsPlay = base
            let result: Result<ColorVaultsPlay.Outcome, ActionRejected> =
                play.apply(.turn(gate: "g\(control)", direction: 1, tick: tick))
            #expect(result == .failure(ActionRejected(reason: .unknownGate)), "control \(control)")
            for direction in directions {
                #expect(puzzle.apply(Self.d(control, direction), to: state) == nil, "\(control) \(direction)")
            }
        }
        var accepted: Int = 0
        var refused: Int = 0
        for control in 1..<count {
            for direction in directions {
                let turn: DialTurn = Self.d(control, direction)
                let applied: VaultSetting? = puzzle.apply(turn, to: state)
                guard let id = Field.gateID(level, control: control) else {
                    Issue.record("control \(control) has no id")
                    continue
                }
                var play: ColorVaultsPlay = base
                let result: Result<ColorVaultsPlay.Outcome, ActionRejected> =
                    play.apply(.turn(gate: id, direction: direction, tick: tick))
                switch result {
                case .success:
                    #expect(play.setting == applied, "\(control) \(direction)")
                    #expect(play.moves == prefix.count + 1, "\(control) \(direction)")
                    accepted += 1
                case .failure(let rejection):
                    #expect(applied == nil, "\(control) \(direction)")
                    #expect(rejection.reason == .pinnedGate, "\(control) \(direction)")
                    refused += 1
                }
            }
        }
        return (accepted, refused)
    }

    @Test func isSolvedEqualsJudgementOnEveryReachableState() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let states: [VaultSetting] = Self.reachable(puzzle)
        #expect(states.count == 1_728)
        var solved: [VaultSetting] = []
        for state in states {
            let judged: Bool = Field.judge(puzzle.level, state) == .solved
            #expect(puzzle.isSolved(state) == judged, "state \(state.line)")
            let physical: Bool = Field.physicalJudge(puzzle.level, state) == .solved
            #expect(puzzle.isSolved(state) == physical, "state \(state.line)")
            if puzzle.isSolved(state) { solved.append(state) }
        }
        #expect(solved == [Self.smallSolution])

        // Counterexample 2: exactly one of its 12 settings solves (gate 1 shift 2).
        let shade: Puzzle = Puzzle(level: try Fixture.shade())
        var shadeSolved: [VaultSetting] = []
        let shadeStates: [VaultSetting] = Self.reachable(shade)
        #expect(shadeStates.count == 12)
        for state in shadeStates {
            #expect(shade.isSolved(state) == (Field.judge(shade.level, state) == .solved), "\(state.line)")
            if shade.isSolved(state) { shadeSolved.append(state) }
        }
        #expect(shadeSolved == [VaultSetting(shifts: [0, 2, 4, 9, 10])])

        // Counterexample 3: exactly one of its 12 settings solves (gate 2 shift 1).
        let nest: Puzzle = Puzzle(level: try Fixture.nest())
        var nestSolved: [VaultSetting] = []
        let nestStates: [VaultSetting] = Self.reachable(nest)
        #expect(nestStates.count == 12)
        for state in nestStates {
            #expect(nest.isSolved(state) == (Field.judge(nest.level, state) == .solved), "\(state.line)")
            if nest.isSolved(state) { nestSolved.append(state) }
        }
        #expect(nestSolved == [VaultSetting(shifts: [0, 7, 1, 1, 4])])

        // Counterexample 1 is never solved, whatever the vault shows.
        let clash: Puzzle = Puzzle(level: try Fixture.clash())
        let clashStates: [VaultSetting] = Self.reachable(clash)
        #expect(clashStates.count == 12)
        for state in clashStates {
            #expect(!clash.isSolved(state), "state \(state.line)")
            #expect(Field.physicalJudge(clash.level, state) != .solved, "state \(state.line)")
        }
    }

    @Test func ownSearchCountsTenShortestSequences() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let result: ([VaultSetting: Int], [VaultSetting: Int]) = Self.distancesAndCounts(puzzle)
        #expect(result.0.count == 1_728)
        #expect(result.0[Self.smallSolution] == 5)
        #expect(result.1[Self.smallSolution] == 10)
        var farthest: Int = 0
        for value in result.0.values where value > farthest { farthest = value }
        #expect(farthest == 18)
        var withinTen: Int = 0
        for value in result.0.values where value <= 10 { withinTen += 1 }
        #expect(withinTen == 1_174)
        // The witness replays to the solution.
        var state: VaultSetting = puzzle.start
        for turn in Self.witness {
            guard let next = puzzle.apply(turn, to: state) else {
                Issue.record("witness turn \(turn) refused")
                return
            }
            state = next
        }
        #expect(state == Self.smallSolution)
        #expect(puzzle.isSolved(state))
    }

    @Test func certifyValidWithShortestFive() throws {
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
            #expect(certificate.shortest == 5, "promise \(promise)")
            #expect(certificate.solvedStates == 1, "promise \(promise)")
            #expect(certificate.shortestPaths == 2, "promise \(promise)")
            #expect(certificate.maxBranching == 6, "promise \(promise)")
            explored.append(certificate.explored)
        }
        #expect(explored.count == 2)
        #expect(explored[0] == explored[1])
        // The model gives 1,174 (file header); read from the first host run and compared there.
        print("ColorVaultsPuzzleTests explored at maxLength 10: \(explored[0]) (model 1174)")
        Fixture.checkPin("explored", String(explored[0]), Self.pinnedExplored)
        // The whole setting space: maxLength 18 (the farthest setting) explores all 1,728 settings.
        let whole: FairnessBudget = try FairnessBudget(maxLength: 18)
        let wholeLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                       solution: Self.witness, uniqueness: .goal,
                                                                       budget: whole)
        let wholeCertificate: PuzzleCertificate = PuzzleValidator.certify(wholeLevel, rules: puzzle)
        #expect(wholeCertificate.verdict == .valid)
        #expect(wholeCertificate.explored == 1_728)
        #expect(wholeCertificate.shortest == 5)
        #expect(wholeCertificate.solvedStates == 1)
        #expect(wholeCertificate.shortestPaths == 2)
        #expect(wholeCertificate.maxBranching == 6)
        // Ten sequences share the shortest length, so the solution promise does not hold.
        let solution: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                     solution: Self.witness, uniqueness: .solution,
                                                                     budget: budget)
        let notUnique: PuzzleCertificate = PuzzleValidator.certify(solution, rules: puzzle)
        #expect(notUnique.verdict == .notUnique)
        #expect(notUnique.shortest == 5)
    }

    @Test func certifyCounterexamplesTwoAndThree() throws {
        let budget: FairnessBudget = try FairnessBudget(maxLength: 10)
        // Counterexample 2: gate 1 five steps down (7 → 2), the only shortest path.
        let shade: Puzzle = Puzzle(level: try Fixture.shade())
        var shadeWitness: [DialTurn] = []
        for _ in 0..<5 { shadeWitness.append(Self.d(1, -1)) }
        let shadeLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: shade.rulesID, start: shade.start,
                                                                       solution: shadeWitness, uniqueness: .solution,
                                                                       budget: budget)
        let shadeCertificate: PuzzleCertificate = PuzzleValidator.certify(shadeLevel, rules: shade)
        #expect(shadeCertificate.verdict == .valid)
        #expect(shadeCertificate.shortest == 5)
        #expect(shadeCertificate.solvedStates == 1)
        #expect(shadeCertificate.shortestPaths == 1)
        #expect(shadeCertificate.maxBranching == 2)
        #expect(shadeCertificate.explored == 12)
        // Counterexample 3: gate 2 five steps down (6 → 1), the only shortest path.
        let nest: Puzzle = Puzzle(level: try Fixture.nest())
        var nestWitness: [DialTurn] = []
        for _ in 0..<5 { nestWitness.append(Self.d(2, -1)) }
        let nestLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: nest.rulesID, start: nest.start,
                                                                      solution: nestWitness, uniqueness: .solution,
                                                                      budget: budget)
        let nestCertificate: PuzzleCertificate = PuzzleValidator.certify(nestLevel, rules: nest)
        #expect(nestCertificate.verdict == .valid)
        #expect(nestCertificate.shortest == 5)
        #expect(nestCertificate.solvedStates == 1)
        #expect(nestCertificate.shortestPaths == 1)
        #expect(nestCertificate.maxBranching == 2)
        #expect(nestCertificate.explored == 12)
    }

    @Test func certifyNamesAnIllegalMoveAndRefusesANonSolvingWitness() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let budget: FairnessBudget = try FairnessBudget(maxLength: 10)
        // Pinned gates, the outer vault and a control of no chamber are not moves of the start.
        let illegal: [DialTurn] = [Self.d(1, 1), Self.d(5, -1), Self.d(6, 1), Self.d(0, 1), Self.d(7, 1)]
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
        // A certified-impossible level certifies no witness, not even the one-step shift 0 that a judgement without
        // the exclusion would call solved.
        let clash: Puzzle = Puzzle(level: try Fixture.clash())
        #expect(clash.moves(in: clash.start) == [Self.d(3, 1), Self.d(3, -1)])
        let refuted: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: clash.rulesID, start: clash.start,
                                                                    solution: [Self.d(3, -1)], budget: budget)
        #expect(PuzzleValidator.certify(refuted, rules: clash).verdict == .notSolved)
    }
}
