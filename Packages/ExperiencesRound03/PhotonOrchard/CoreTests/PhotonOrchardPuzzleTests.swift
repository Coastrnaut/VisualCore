// PhotonOrchardPuzzleTests — feature R03-G17-01 T-R03G1701-014 (agent C) (FR-R03G1701-010; User Story 5;
// SC-R03G1701-006; research S5; contracts/photon-orchard-core.md). Photon Orchard as a puzzle contract: the rules id
// and start; the moves in their fixed order (`PhotonOrchardField.turns`: each turnable prism in prism order, +1 before
// −1) on every reachable state, equal to an independent list written here; `apply` returns nil exactly where the play
// refuses the turn of that prism (a pinned prism; a control past the last prism and a negative control have no id and
// are refused too) and otherwise the play's setting; `isSolved` equals the judgement on all 216 reachable settings of
// `r03-g17-fx-small` (the same set as the fixtures' `allSettings`), exactly one of which solves (prisms 0, 1, 2 =
// +y, +z, −z: 1, 2, 5), equals it on the 6 of counterexample 2 (one solves: prism 0 −y, 4) and counterexample 3 (one
// solves: prism 0 +x, 0) and is never true on the 6 of counterexample 1; the test's own breadth-first search finds
// the solution 5 steps away by exactly 30 shortest sequences, the farthest setting 9 steps away and all 216 settings
// within 10 steps; `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength:
// 10)` and the witness control 0 −1 twice, control 1 +1 twice, control 2 −1 once gives `valid` with shortest 5, one
// solved setting, branching 6 and a saturated path count of 2 (SC-R03G1701-006); `.solution` is `notUnique` (30
// shortest sequences); counterexample 3 certifies under `.solution` with one shortest path (2 steps), counterexample
// 2 only under `.goal` (2 shortest sequences of 3 steps); an illegal move is named and a witness that does not solve
// is refused.
//
// NOTE for the lead (explored count, research S5): `explored` is the number of settings the validator discovers within
// `maxLength` steps (a solved setting is not expanded, but every neighbour of the solution is reached another way).
// Agent C's Python port of `PuzzleValidator.certify` over the lead's model.py (2026-12-23) gives 216 at maxLength 10
// (and at 9; 156 at maxLength 5), equal to the model's breadth-first count within 10 steps (depth counts 1, 6, 18, 35,
// 48, 48, 35, 18, 6, 1 for 0 … 9). The value is read from the first host run through `checkPin("explored", …,
// "RECORD")` and compared with 216 there; a difference is traced, not pinned blindly.
//
// ASSUMPTIONS (agent B's fixtures, binding names of the brief): `OrchardFixtures.fxSmall()`, `.cxTwin()`, `.cxStop()`,
// `.cxLoop()` throw `PhotonOrchardError`, read only in `OrchardPuzzleFixture`; `OrchardFixtures.allSettings(_:)` lists
// every setting of a level; `OrchardFixtures.checkPin(_:_:_:)` takes (label, actual, pinned). Settings with
// `PhotonSetting(directions:)`, moves with `DialTurn(control:direction:)`. Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhotonOrchardCore

/// The fixture levels of the puzzle tests; the only place that names agent B's fixture API.
private enum OrchardPuzzleFixture {
    /// `r03-g17-fx-small`.
    static func small() throws -> PhotonOrchardLevel { try OrchardFixtures.fxSmall() }
    /// Counterexample 1, certified impossible.
    static func twin() throws -> PhotonOrchardLevel { try OrchardFixtures.cxTwin() }
    /// Counterexample 2, one setting solves.
    static func stop() throws -> PhotonOrchardLevel { try OrchardFixtures.cxStop() }
    /// Counterexample 3, one setting solves.
    static func loop() throws -> PhotonOrchardLevel { try OrchardFixtures.cxLoop() }
    /// Every setting of `level` (agent B's shared enumeration).
    static func allSettings(_ level: PhotonOrchardLevel) -> [PhotonSetting] {
        OrchardFixtures.allSettings(level)
    }
    /// Checks `actual` against `pinned` by the "RECORD" rule (agent B's shared `checkPin`).
    static func checkPin(_ label: String, _ actual: String, _ pinned: String) {
        OrchardFixtures.checkPin(label, actual, pinned)
    }
}

@Suite struct PhotonOrchardPuzzleTests {
    typealias Puzzle = PhotonOrchardPuzzle
    typealias Level = PhotonOrchardLevel
    typealias Field = PhotonOrchardField
    private typealias Fixture = OrchardPuzzleFixture

    /// The validator's explored count on fx-small at maxLength 10: "RECORD" until the first host run is compared with
    /// the model's 216 (file header); then the lead pins it.
    static let pinnedExplored: String = "216"

    /// The prism step of `control` by `direction` (+1 or −1); traps on any other direction.
    static func d(_ control: Int, _ direction: Int) -> DialTurn {
        guard let turn = DialTurn(control: control, direction: direction) else {
            preconditionFailure("direction \(direction) is not +1 or -1")
        }
        return turn
    }

    /// The fx-small setting with prisms 0, 1 and 2 at `p0`, `p1` and `p2` (the pinned prism 3 at −x, 3).
    static func fx(_ p0: Int, _ p1: Int, _ p2: Int) -> PhotonSetting {
        PhotonSetting(directions: [p0, p1, p2, 3])
    }

    /// The only solution of fx-small: +y, +z, −z.
    static let smallSolution: PhotonSetting = fx(1, 2, 5)

    /// The fx-small witness written out: control 0 −1 twice, control 1 +1 twice, control 2 −1 once.
    static let witness: [DialTurn] = [d(0, -1), d(0, -1), d(1, 1), d(1, 1), d(2, -1)]

    /// Every state reachable from the start by breadth-first search in move order, in discovery order.
    static func reachable(_ puzzle: Puzzle) -> [PhotonSetting] {
        var seen: Set<PhotonSetting> = [puzzle.start]
        var queue: [PhotonSetting] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: PhotonSetting = queue[head]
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

    /// The prism steps of `level`, written independently: every prism 0 … n − 1 that is not pinned, in order; +1
    /// then −1 (no prism dial stops, so the list does not depend on the state).
    static func expectedTurns(_ level: Level) -> [DialTurn] {
        var result: [DialTurn] = []
        for prism in 0..<level.prismCells.count where !level.pinned.contains(prism) {
            result.append(d(prism, 1))
            result.append(d(prism, -1))
        }
        return result
    }

    /// The breadth-first distance of every reachable state and the number of shortest move sequences to it, counted
    /// independently of the validator (no saturation, solved states expanded too).
    static func distancesAndCounts(_ puzzle: Puzzle) -> ([PhotonSetting: Int], [PhotonSetting: Int]) {
        var distance: [PhotonSetting: Int] = [puzzle.start: 0]
        var count: [PhotonSetting: Int] = [puzzle.start: 1]
        var queue: [PhotonSetting] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: PhotonSetting = queue[head]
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
        #expect(puzzle.rulesID == "r03-g17-photon-orchard")
        #expect(puzzle.start == Self.fx(3, 0, 0))
        #expect(puzzle.start == puzzle.level.startSetting)
        #expect(!puzzle.isSolved(puzzle.start))
        let other: Puzzle = Puzzle(level: try Fixture.loop())
        #expect(other.rulesID == puzzle.rulesID)
        #expect(other.start == PhotonSetting(directions: [4, 4]))
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = Puzzle(level: try Fixture.small())
        let startMoves: [DialTurn] = [
            Self.d(0, 1), Self.d(0, -1), Self.d(1, 1), Self.d(1, -1), Self.d(2, 1), Self.d(2, -1),
        ]
        #expect(small.moves(in: small.start) == startMoves)
        #expect(Self.expectedTurns(small.level) == startMoves)
        #expect(Field.turns(small.level, small.start) == startMoves)
        let states: [PhotonSetting] = Self.reachable(small)
        #expect(states.count == 216)
        #expect(states.count == small.level.settingCount)
        #expect(Set(states) == Set(Fixture.allSettings(small.level)))
        for state in states {
            #expect(small.moves(in: state) == startMoves, "state \(state.line)")
            // The pinned prism 3 keeps −x (3) in every reachable state.
            #expect(state.directions.count == 4, "state \(state.line)")
            #expect(state.directions[3] == 3, "state \(state.line)")
        }
        // Counterexample 3: one turnable prism (prism 1 pinned), 6 states.
        let loop: Puzzle = Puzzle(level: try Fixture.loop())
        #expect(loop.moves(in: loop.start) == [Self.d(0, 1), Self.d(0, -1)])
        let loopStates: [PhotonSetting] = Self.reachable(loop)
        #expect(loopStates.count == 6)
        for state in loopStates {
            #expect(loop.moves(in: state) == Self.expectedTurns(loop.level), "state \(state.line)")
        }
    }

    @Test func applyRefusesExactlyWherePlayRefuses() throws {
        let small: Puzzle = Puzzle(level: try Fixture.small())
        let start: PhotonSetting = small.start
        // Explicit refusals: the pinned prism 3, controls of no prism.
        let refused: [DialTurn] = [
            Self.d(3, 1), Self.d(3, -1), Self.d(4, 1), Self.d(4, -1), Self.d(-1, 1), Self.d(5, 1), Self.d(100, -1),
        ]
        for turn in refused {
            #expect(small.apply(turn, to: start) == nil, "\(turn)")
        }
        #expect(small.apply(Self.d(0, -1), to: start) == Self.fx(2, 0, 0))
        #expect(small.apply(Self.d(1, 1), to: start) == Self.fx(3, 1, 0))
        // +x (0) turned −1 wraps to −z (5); −z turned +1 wraps back to +x.
        #expect(small.apply(Self.d(2, -1), to: start) == Self.fx(3, 0, 5))
        #expect(small.apply(Self.d(2, 1), to: Self.fx(3, 0, 5)) == start)

        // After several prefixes, every prism in both directions is accepted by the play exactly when `apply` gives a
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
        #expect(refusedCount == 6)

        // Counterexample 3: the pinned prism 1 is refused by both.
        let loop: Puzzle = Puzzle(level: try Fixture.loop())
        let loopCounts: (Int, Int) = Self.compareWithPlay(loop, prefix: [])
        #expect(loopCounts.0 == 2)
        #expect(loopCounts.1 == 2)
        #expect(loop.apply(Self.d(2, 1), to: loop.start) == nil)
        #expect(loop.apply(Self.d(1, -1), to: loop.start) == nil)
    }

    /// Plays `prefix` on `puzzle`'s level, then compares every prism 0 … n − 1 of the level in both directions with
    /// the play: the play accepts the turn exactly when `apply` gives a setting, and then reaches it with one more
    /// move. The control past the last prism and control −1 have no id and are refused by both. Returns (accepted,
    /// refused) over the prisms 0 … n − 1.
    static func compareWithPlay(_ puzzle: Puzzle, prefix: [DialTurn]) -> (Int, Int) {
        let level: Level = puzzle.level
        var base: PhotonOrchardPlay = PhotonOrchardPlay(level: level)
        var tick: Int = 0
        for turn in prefix {
            let id: String = Field.prismID(level, control: turn.control) ?? "?"
            let result: Result<PhotonOrchardPlay.Outcome, ActionRejected> =
                base.apply(.turn(prism: id, direction: turn.direction, tick: tick))
            #expect(result == .success(.open), "\(turn)")
            tick += 1
        }
        #expect(base.moves == prefix.count)
        let state: PhotonSetting = base.setting
        let count: Int = level.prismCells.count
        let directions: [Int] = [1, -1]
        // The control past the last prism and a negative control.
        for control in [count, -1] {
            #expect(Field.prismID(level, control: control) == nil, "control \(control)")
            var play: PhotonOrchardPlay = base
            let result: Result<PhotonOrchardPlay.Outcome, ActionRejected> =
                play.apply(.turn(prism: "p\(control)", direction: 1, tick: tick))
            #expect(result == .failure(ActionRejected(reason: .unknownPrism)), "control \(control)")
            for direction in directions {
                #expect(puzzle.apply(Self.d(control, direction), to: state) == nil, "\(control) \(direction)")
            }
        }
        var accepted: Int = 0
        var refused: Int = 0
        for control in 0..<count {
            for direction in directions {
                let turn: DialTurn = Self.d(control, direction)
                let applied: PhotonSetting? = puzzle.apply(turn, to: state)
                guard let id = Field.prismID(level, control: control) else {
                    Issue.record("control \(control) has no id")
                    continue
                }
                var play: PhotonOrchardPlay = base
                let result: Result<PhotonOrchardPlay.Outcome, ActionRejected> =
                    play.apply(.turn(prism: id, direction: direction, tick: tick))
                switch result {
                case .success:
                    #expect(play.setting == applied, "\(control) \(direction)")
                    #expect(play.moves == prefix.count + 1, "\(control) \(direction)")
                    accepted += 1
                case .failure(let rejection):
                    #expect(applied == nil, "\(control) \(direction)")
                    #expect(rejection.reason == .pinnedPrism, "\(control) \(direction)")
                    refused += 1
                }
            }
        }
        return (accepted, refused)
    }

    @Test func isSolvedEqualsJudgementOnEveryReachableState() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let states: [PhotonSetting] = Self.reachable(puzzle)
        #expect(states.count == 216)
        var solved: [PhotonSetting] = []
        for state in states {
            let judged: Bool = Field.judge(puzzle.level, state) == .solved
            #expect(puzzle.isSolved(state) == judged, "state \(state.line)")
            let physical: Bool = Field.physicalJudge(puzzle.level, state) == .solved
            #expect(puzzle.isSolved(state) == physical, "state \(state.line)")
            if puzzle.isSolved(state) { solved.append(state) }
        }
        #expect(solved == [Self.smallSolution])

        // Counterexample 2: exactly one of its 6 settings solves (prism 0 −y, 4).
        let stop: Puzzle = Puzzle(level: try Fixture.stop())
        var stopSolved: [PhotonSetting] = []
        let stopStates: [PhotonSetting] = Self.reachable(stop)
        #expect(stopStates.count == 6)
        for state in stopStates {
            #expect(stop.isSolved(state) == (Field.judge(stop.level, state) == .solved), "\(state.line)")
            if stop.isSolved(state) { stopSolved.append(state) }
        }
        #expect(stopSolved == [PhotonSetting(directions: [4])])

        // Counterexample 3: exactly one of its 6 settings solves (prism 0 +x, 0; prism 1 pinned −y).
        let loop: Puzzle = Puzzle(level: try Fixture.loop())
        var loopSolved: [PhotonSetting] = []
        let loopStates: [PhotonSetting] = Self.reachable(loop)
        #expect(loopStates.count == 6)
        for state in loopStates {
            #expect(loop.isSolved(state) == (Field.judge(loop.level, state) == .solved), "\(state.line)")
            if loop.isSolved(state) { loopSolved.append(state) }
        }
        #expect(loopSolved == [PhotonSetting(directions: [0, 4])])

        // Counterexample 1 is never solved, whatever the beams do.
        let twin: Puzzle = Puzzle(level: try Fixture.twin())
        let twinStates: [PhotonSetting] = Self.reachable(twin)
        #expect(twinStates.count == 6)
        for state in twinStates {
            #expect(!twin.isSolved(state), "state \(state.line)")
            #expect(Field.judge(twin.level, state) == .impossible, "state \(state.line)")
            #expect(Field.physicalJudge(twin.level, state) != .solved, "state \(state.line)")
        }
    }

    @Test func ownSearchCountsThirtyShortestSequences() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let result: ([PhotonSetting: Int], [PhotonSetting: Int]) = Self.distancesAndCounts(puzzle)
        #expect(result.0.count == 216)
        #expect(result.0[Self.smallSolution] == 5)
        #expect(result.1[Self.smallSolution] == 30)
        var farthest: Int = 0
        for value in result.0.values where value > farthest { farthest = value }
        #expect(farthest == 9)
        var withinTen: Int = 0
        for value in result.0.values where value <= 10 { withinTen += 1 }
        #expect(withinTen == 216)
        // Settings per distance 0 … 9 (the torus Z6³ seen from the start).
        var perDistance: [Int] = Array(repeating: 0, count: 10)
        for value in result.0.values where value < 10 { perDistance[value] += 1 }
        #expect(perDistance == [1, 6, 18, 35, 48, 48, 35, 18, 6, 1])
        // 30 = 5! / (2! · 2! · 1!): the orders of the witness steps.
        var orders: Int = 1
        for factor in 1...5 { orders *= factor }
        orders /= 4
        #expect(orders == 30)
        // The witness replays to the solution.
        var state: PhotonSetting = puzzle.start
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
        // The model gives 216 (file header); read from the first host run and compared there.
        print("PhotonOrchardPuzzleTests explored at maxLength 10: \(explored[0]) (model 216)")
        Fixture.checkPin("explored", String(explored[0]), Self.pinnedExplored)
        // 30 sequences share the shortest length, so the solution promise does not hold.
        let solution: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                     solution: Self.witness, uniqueness: .solution,
                                                                     budget: budget)
        let notUnique: PuzzleCertificate = PuzzleValidator.certify(solution, rules: puzzle)
        #expect(notUnique.verdict == .notUnique)
        #expect(notUnique.shortest == 5)
    }

    @Test func certifyCounterexamplesTwoAndThree() throws {
        let budget: FairnessBudget = try FairnessBudget(maxLength: 10)
        // Counterexample 3: prism 0 two steps up (−y 4 → −z 5 → +x 0), the only shortest path.
        let loop: Puzzle = Puzzle(level: try Fixture.loop())
        let loopWitness: [DialTurn] = [Self.d(0, 1), Self.d(0, 1)]
        let loopLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: loop.rulesID, start: loop.start,
                                                                      solution: loopWitness, uniqueness: .solution,
                                                                      budget: budget)
        let loopCertificate: PuzzleCertificate = PuzzleValidator.certify(loopLevel, rules: loop)
        #expect(loopCertificate.verdict == .valid)
        #expect(loopCertificate.shortest == 2)
        #expect(loopCertificate.solvedStates == 1)
        #expect(loopCertificate.shortestPaths == 1)
        #expect(loopCertificate.maxBranching == 2)
        #expect(loopCertificate.explored == 6)
        // Counterexample 2: prism 0 three steps from +y (1) to −y (4), either way round: valid under `.goal` with 2
        // shortest paths, not unique under `.solution`.
        let stop: Puzzle = Puzzle(level: try Fixture.stop())
        let stopWitness: [DialTurn] = [Self.d(0, 1), Self.d(0, 1), Self.d(0, 1)]
        let stopGoal: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: stop.rulesID, start: stop.start,
                                                                     solution: stopWitness, uniqueness: .goal,
                                                                     budget: budget)
        let stopCertificate: PuzzleCertificate = PuzzleValidator.certify(stopGoal, rules: stop)
        #expect(stopCertificate.verdict == .valid)
        #expect(stopCertificate.shortest == 3)
        #expect(stopCertificate.solvedStates == 1)
        #expect(stopCertificate.shortestPaths == 2)
        #expect(stopCertificate.maxBranching == 2)
        #expect(stopCertificate.explored == 6)
        let stopSolution: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: stop.rulesID, start: stop.start,
                                                                         solution: stopWitness,
                                                                         uniqueness: .solution, budget: budget)
        #expect(PuzzleValidator.certify(stopSolution, rules: stop).verdict == .notUnique)
    }

    @Test func certifyNamesAnIllegalMoveAndRefusesANonSolvingWitness() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let budget: FairnessBudget = try FairnessBudget(maxLength: 10)
        // The pinned prism and controls of no prism are not moves of the start.
        let illegal: [DialTurn] = [Self.d(3, 1), Self.d(3, -1), Self.d(4, 1), Self.d(-1, 1)]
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
        // A certified-impossible level certifies no witness, not even the start's own setting that a judgement in
        // which any one arriving beam of the target hue ripens a fruit would call solved.
        let twin: Puzzle = Puzzle(level: try Fixture.twin())
        #expect(twin.moves(in: twin.start) == [Self.d(0, 1), Self.d(0, -1)])
        let refuted: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: twin.rulesID, start: twin.start,
                                                                    solution: [Self.d(0, 1), Self.d(0, -1)],
                                                                    budget: budget)
        #expect(PuzzleValidator.certify(refuted, rules: twin).verdict == .notSolved)
    }
}
