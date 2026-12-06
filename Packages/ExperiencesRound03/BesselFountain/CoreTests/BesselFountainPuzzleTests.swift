// BesselFountainPuzzleTests — feature R03-G07-01 T-R03G0701-012 (agent C) (FR-R03G0701-006, 010; User Story 5;
// SC-R03G0701-006; clarification 4; spec decision "Puzzle contract", edge case "Mode wrap";
// contracts/bessel-fountain-core.md). Bessel Fountain as a puzzle contract: the rules id and start; the moves in their
// fixed order (adjustable slots ascending; mode +1, mode −1 for full slots only; level +1, level −1), the same list on
// every state, no move for a fixed slot and none for a setting of another length; `apply` returns nil exactly where
// `BesselFountainPlay.stepped` refuses (a fixed slot, a locked mode dial, a slot outside, a direction other than ±1,
// a level beyond ±L, a level step over the pump, a setting of another length) and otherwise its setting; every listed
// move equals the play's step or its rejection; `isSolved` equals the judgement and an independent recomputation on
// every one of the 63 reachable states of `r03-g07-fx-small`; `PuzzleValidator.certify` with uniqueness `.goal` gives
// `valid` with shortest 3 and one solved state on fx-small, refuses a witness that does not raise the fountain
// (`notSolved`) and names an illegal move (a locked mode dial, ±L, the pump).
//
// The fixtures are those of `BesselFountainPlayTests` (`FountainPlayFixture`, `FountainPlayRecompute`): fx-small
// (slot 0 full 1, 2, 3; slot 1 amplitude 2; L 2, pump 3; 63 settings, all reachable; only (3, +1), (2, −1) rises,
// 3 moves from the start: mode(0, −1), level(0, +1), level(1, −1) in any order) and the script level (fx-small's slots
// plus a fixed slot 2). Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import BesselFountainCore

@Suite struct BesselFountainPuzzleTests {
    typealias Puzzle = BesselFountainPuzzle
    typealias Level = BesselFountainLevel
    typealias Fixture = FountainPlayFixture

    /// One slot's mode and level.
    static func t(_ mode: Int, _ level: Int) -> DrumTerm { DrumTerm(mode: mode, level: level) }

    /// A move of `dial` of `slot` by `direction`.
    static func move(_ slot: Int, _ dial: FountainDial, _ direction: Int) -> FountainMove {
        FountainMove(slot: slot, dial: dial, direction: direction)
    }

    /// The rules of fx-small.
    static func small() throws -> Puzzle {
        Puzzle(level: try Fixture.small())
    }

    /// The moves of fx-small in their fixed order.
    static let smallMoves: [FountainMove] = [
        move(0, .mode, 1), move(0, .mode, -1), move(0, .level, 1), move(0, .level, -1),
        move(1, .level, 1), move(1, .level, -1),
    ]

    /// The fx-small witness in the spec's order.
    static let witness: [FountainMove] = [move(0, .mode, -1), move(0, .level, 1), move(1, .level, -1)]

    /// Every state reachable from the start by breadth-first search in move order, in discovery order.
    static func reachable(_ puzzle: Puzzle) -> [FountainSetting] {
        var seen: Set<FountainSetting> = [puzzle.start]
        var queue: [FountainSetting] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: FountainSetting = queue[head]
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

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = try Self.small()
        #expect(puzzle.rulesID == "r03-g07-bessel-fountain")
        #expect(puzzle.start == Fixture.setting([Self.t(1, 0), Self.t(2, 0)]))
        #expect(puzzle.start == puzzle.level.startSetting)
        #expect(!puzzle.isSolved(puzzle.start))
        let script: Puzzle = Puzzle(level: try Fixture.script(id: "bf-puzzle-start"))
        #expect(script.rulesID == puzzle.rulesID)
        #expect(script.start == Fixture.setting([Self.t(1, 0), Self.t(2, 0), Self.t(4, 1)]))
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = try Self.small()
        for state in Self.reachable(small) {
            #expect(small.moves(in: state) == Self.smallMoves, "state \(state)")
        }
        #expect(small.moves(in: Fixture.setting([Self.t(1, 0)])).isEmpty)
        #expect(small.moves(in: Fixture.setting([Self.t(1, 0), Self.t(2, 0), Self.t(4, 1)])).isEmpty)

        // The fixed slot has no moves.
        let script: Puzzle = Puzzle(level: try Fixture.script(id: "bf-puzzle-order"))
        #expect(script.level.adjustableSlots == [0, 1])
        #expect(script.moves(in: script.start) == Self.smallMoves)

        // A single full slot of two modes: both mode moves are listed, though they reach the same mode.
        let pair: Puzzle = Puzzle(level: try Fixture.counterexample1(id: "bf-puzzle-pair"))
        let pairMoves: [FountainMove] = [
            Self.move(0, .mode, 1), Self.move(0, .mode, -1), Self.move(0, .level, 1), Self.move(0, .level, -1),
        ]
        #expect(pair.moves(in: pair.start) == pairMoves)
        let up: FountainSetting? = pair.apply(Self.move(0, .mode, 1), to: pair.start)
        let down: FountainSetting? = pair.apply(Self.move(0, .mode, -1), to: pair.start)
        #expect(up == Fixture.setting([Self.t(2, 0)]))
        #expect(up == down)

        // Two amplitude slots: level moves only.
        let amplitude: Puzzle = Puzzle(level: try Fixture.counterexample2(id: "bf-puzzle-amplitude"))
        let amplitudeMoves: [FountainMove] = [
            Self.move(0, .level, 1), Self.move(0, .level, -1), Self.move(1, .level, 1), Self.move(1, .level, -1),
        ]
        #expect(amplitude.moves(in: amplitude.start) == amplitudeMoves)
    }

    @Test func applyRefusesExactlyWhereSteppedRefuses() throws {
        let small: Puzzle = try Self.small()
        let start: FountainSetting = small.start
        // Explicit refusals: locked mode, slots outside, bad directions, ±L, the pump, another length.
        let refused: [(FountainMove, FountainSetting)] = [
            (Self.move(1, .mode, 1), start), (Self.move(1, .mode, -1), start),
            (Self.move(-1, .level, 1), start), (Self.move(2, .level, 1), start),
            (Self.move(0, .mode, 0), start), (Self.move(0, .level, 2), start), (Self.move(1, .level, -2), start),
            (Self.move(0, .level, 1), Fixture.setting([Self.t(1, 2), Self.t(2, 0)])),
            (Self.move(1, .level, -1), Fixture.setting([Self.t(1, 0), Self.t(2, -2)])),
            (Self.move(1, .level, 1), Fixture.setting([Self.t(1, 2), Self.t(2, 1)])),
            (Self.move(0, .level, -1), Fixture.setting([Self.t(2, -1), Self.t(2, 2)])),
            (Self.move(0, .level, 1), Fixture.setting([Self.t(1, 0)])),
            (Self.move(0, .mode, 1), Fixture.setting([Self.t(1, 0), Self.t(2, 0), Self.t(4, 1)])),
        ]
        for item in refused {
            #expect(small.apply(item.0, to: item.1) == nil, "\(item.0) on \(item.1)")
        }
        let script: Puzzle = Puzzle(level: try Fixture.script(id: "bf-puzzle-fixed"))
        let fixedMoves: [FountainMove] = [
            Self.move(2, .mode, 1), Self.move(2, .mode, -1), Self.move(2, .level, 1), Self.move(2, .level, -1),
        ]
        for candidate in fixedMoves {
            #expect(script.apply(candidate, to: script.start) == nil, "\(candidate)")
        }
        // The pump counts the fixed slot: (1, 2), (2, 1) and the fixed (4, 1) fill the script level's pump of 4.
        let loaded: FountainSetting = Fixture.setting([Self.t(1, 2), Self.t(2, 1), Self.t(4, 1)])
        #expect(script.apply(Self.move(1, .level, 1), to: loaded) == nil)
        let loadedSmall: FountainSetting? = small.apply(Self.move(1, .level, 1),
                                                        to: Fixture.setting([Self.t(1, 2), Self.t(2, 0)]))
        #expect(loadedSmall == Fixture.setting([Self.t(1, 2), Self.t(2, 1)]))

        // On every reachable state, every move (listed or not) gives stepped's setting, or nil where it refuses.
        var probes: [FountainMove] = Self.smallMoves
        let extra: [FountainMove] = [
            Self.move(1, .mode, 1), Self.move(1, .mode, -1), Self.move(-1, .mode, 1), Self.move(2, .level, -1),
            Self.move(0, .mode, 2), Self.move(0, .level, 0), Self.move(1, .level, -3),
        ]
        for candidate in extra { probes.append(candidate) }
        let puzzles: [Puzzle] = [small, script]
        var refusedCount: Int = 0
        var acceptedCount: Int = 0
        for puzzle in puzzles {
            var scriptProbes: [FountainMove] = probes
            if puzzle.level.slots.count == 3 {
                for candidate in fixedMoves { scriptProbes.append(candidate) }
            }
            for state in Self.reachable(puzzle) {
                for candidate in scriptProbes {
                    let stepped: Result<FountainSetting, FountainRejectReason> = BesselFountainPlay.stepped(
                        puzzle.level, setting: state, slot: candidate.slot, dial: candidate.dial,
                        direction: candidate.direction)
                    let applied: FountainSetting? = puzzle.apply(candidate, to: state)
                    switch stepped {
                    case .success(let setting):
                        #expect(applied == setting, "\(candidate) on \(state)")
                        acceptedCount += 1
                    case .failure:
                        #expect(applied == nil, "\(candidate) on \(state)")
                        refusedCount += 1
                    }
                }
            }
        }
        #expect(refusedCount > 0)
        #expect(acceptedCount > 0)
    }

    @Test func movesMatchPlaySteps() throws {
        let level: Level = try Fixture.small(id: "bf-puzzle-play", budget: 60)
        let puzzle: Puzzle = Puzzle(level: level)
        let prefixes: [[BesselFountainAction]] = [
            [],
            [.step(slot: 0, dial: .level, direction: 1, control: "slot.0.level", tick: 0),
             .step(slot: 0, dial: .level, direction: 1, control: "slot.0.level", tick: 0)],
            [.step(slot: 0, dial: .level, direction: 1, control: "slot.0.level", tick: 0),
             .step(slot: 0, dial: .level, direction: 1, control: "slot.0.level", tick: 0),
             .step(slot: 1, dial: .level, direction: -1, control: "slot.1.level", tick: 0)],
            [.step(slot: 0, dial: .mode, direction: -1, control: "slot.0.mode", tick: 0),
             .step(slot: 1, dial: .level, direction: -1, control: "slot.1.level", tick: 0),
             .step(slot: 1, dial: .level, direction: -1, control: "slot.1.level", tick: 0)],
        ]
        for prefix in prefixes {
            var base: BesselFountainPlay = BesselFountainPlay(level: level)
            for action in prefix { _ = base.apply(action) }
            #expect(base.state.movesSpent == prefix.count)
            let state: FountainSetting = base.state.setting
            for candidate in puzzle.moves(in: state) {
                var play: BesselFountainPlay = base
                let control: String = BesselFountainAction.controlID(slot: candidate.slot, dial: candidate.dial)
                let action: BesselFountainAction = .step(slot: candidate.slot, dial: candidate.dial,
                                                         direction: candidate.direction, control: control, tick: 0)
                let result: Result<BesselFountainState, ActionRejected> = play.apply(action)
                let applied: FountainSetting? = puzzle.apply(candidate, to: state)
                switch result {
                case .success(let accepted):
                    #expect(accepted.setting == applied, "prefix \(prefix.count) move \(candidate)")
                case .failure(let rejection):
                    #expect(applied == nil, "prefix \(prefix.count) move \(candidate)")
                    let stepped: Result<FountainSetting, FountainRejectReason> = BesselFountainPlay.stepped(
                        level, setting: state, slot: candidate.slot, dial: candidate.dial,
                        direction: candidate.direction)
                    #expect(stepped == .failure(rejection.reason), "prefix \(prefix.count) move \(candidate)")
                }
            }
        }
    }

    @Test func isSolvedEqualsJudgementOnEveryReachableState() throws {
        let puzzle: Puzzle = try Self.small()
        let states: [FountainSetting] = Self.reachable(puzzle)
        #expect(states.count == 63)
        #expect(Set(states) == Set(Fixture.settings(puzzle.level)))
        var solved: [FountainSetting] = []
        for state in states {
            let judged: Bool = BesselFountainBasin.judge(puzzle.level, setting: state).rises
            let explicit: Bool = FountainPlayRecompute.reason(puzzle.level, state) == nil
            let ruled: Bool = puzzle.isSolved(state)
            #expect(ruled == judged, "state \(state)")
            #expect(ruled == explicit, "state \(state)")
            if ruled { solved.append(state) }
        }
        #expect(solved == [Fixture.smallWitness])
        #expect(!puzzle.isSolved(Fixture.setting([Self.t(3, 1)])))
        #expect(!puzzle.isSolved(Fixture.setting([Self.t(3, 1), Self.t(2, -1), Self.t(1, 0)])))

        let script: Puzzle = Puzzle(level: try Fixture.script(id: "bf-puzzle-reach"))
        let scriptStates: [FountainSetting] = Self.reachable(script)
        #expect(scriptStates.count == 63)
        var scriptSolved: [FountainSetting] = []
        for state in scriptStates {
            #expect(state.slots[2] == Self.t(4, 1), "state \(state)")
            let explicit: Bool = FountainPlayRecompute.reason(script.level, state) == nil
            #expect(script.isSolved(state) == explicit, "state \(state)")
            if script.isSolved(state) { scriptSolved.append(state) }
        }
        #expect(scriptSolved == [Fixture.setting([Self.t(3, 1), Self.t(2, -1), Self.t(4, 1)])])
    }

    @Test func certifyValidWithShortestThree() throws {
        let puzzle: Puzzle = try Self.small()
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 4)
        let promises: [PuzzleUniqueness] = [.none, .goal]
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
            #expect(certificate.explored == 63, "promise \(promise)")
        }
        // The three witness moves commute: several shortest orders, so no unique solution path.
        let unique: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                   solution: Self.witness, uniqueness: .solution,
                                                                   budget: budget)
        #expect(PuzzleValidator.certify(unique, rules: puzzle).verdict == .notUnique)
        // Another order of the same moves certifies too.
        let reordered: [FountainMove] = [Self.witness[2], Self.witness[0], Self.witness[1]]
        let other: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: reordered, uniqueness: .goal,
                                                                  budget: budget)
        #expect(PuzzleValidator.certify(other, rules: puzzle).verdict == .valid)
    }

    @Test func certifyRefusesAWitnessThatDoesNotRaiseTheFountain() throws {
        let puzzle: Puzzle = try Self.small()
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 4)
        // (3, +1), (2, 0): every height of mode 3 alone; the jet stands at 1,024, outside −128 … 128.
        let partial: [FountainMove] = [Self.move(0, .mode, -1), Self.move(0, .level, 1)]
        #expect(FountainPlayRecompute.reason(puzzle.level, Fixture.setting([Self.t(3, 1), Self.t(2, 0)])) != nil)
        let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: partial, uniqueness: .goal,
                                                                  budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
        #expect(certificate.verdict == .notSolved)
        #expect(!certificate.isValid)
        // The right levels on the wrong mode (mode 2 by +1 instead of mode 3 by −1).
        let wrongMode: [FountainMove] = [Self.move(0, .mode, 1), Self.move(0, .level, 1), Self.move(1, .level, -1)]
        let wrong: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: wrongMode, uniqueness: .goal,
                                                                  budget: budget)
        #expect(PuzzleValidator.certify(wrong, rules: puzzle).verdict == .notSolved)
        let empty: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: [], budget: budget)
        #expect(PuzzleValidator.certify(empty, rules: puzzle).verdict == .notSolved)
    }

    @Test func certifyNamesAnIllegalMove() throws {
        let puzzle: Puzzle = try Self.small()
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 6)
        let locked: [FountainMove] = [Self.move(1, .mode, 1), Self.witness[0], Self.witness[1], Self.witness[2]]
        let lockedLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID,
                                                                        start: puzzle.start, solution: locked,
                                                                        budget: budget)
        #expect(PuzzleValidator.certify(lockedLevel, rules: puzzle).verdict == .illegalMove(0))
        let up: FountainMove = Self.move(0, .level, 1)
        let beyond: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                   solution: [up, up, up], budget: budget)
        #expect(PuzzleValidator.certify(beyond, rules: puzzle).verdict == .illegalMove(2))
        let raise: FountainMove = Self.move(1, .level, 1)
        let pumped: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                   solution: [up, up, raise, raise],
                                                                   budget: budget)
        #expect(PuzzleValidator.certify(pumped, rules: puzzle).verdict == .illegalMove(3))
    }
}
