// PhasePrismPlayTests — feature R03-G08-01 T-R03G0801-010 (agent C) (FR-R03G0801-008, 009, 011; User Stories 2 and
// 4; SC-R03G0801-005; clarifications 1, 2, 3 and 4; spec §Invalid action, §Replay and edge cases "non-increasing
// tick", "budget spent", "restart at the start" and "repeated commit"; contracts/phase-prism-core.md). The play of a
// Phase Prism level: a fixed script of 61 actions (51 on the script level, then 10 on counterexample 1) gives exactly
// the expected states and rejections — all 9 rejection reasons, each with the cue of spec §Invalid action, every
// rejection leaving the state and its fingerprint unchanged: `unknownControl` for chambers −1 and 24 and packets 3
// and −1, `badDirection` for 0, 2 and 5, `fixedChamber`, `harmonicLocked`, `budgetExhausted`, `levelEnded` for a
// step, undo, redo, restart and commit after `solved` and after `impossible`, `staleTick` for an equal and a lower
// tick, `nothingToUndo`, `nothingToRedo` — and the validation order (ended, stale, control, direction, lock, budget);
// US2 AS1–AS3 and US4 AS1–AS2 exactly as written; the commit outcomes (solved; a failed commit that leaves the
// setting, the moves and the undo and redo lists unchanged and play open; a commit with the budget spent; a repeated
// commit with the same judgement; `impossible` on a `certifiedImpossible` level); a dial step costs 1 move, the
// others none; the harmonic dial wraps over its allowed list [1, 2, 3] both ways; undo, redo and restart restore exact
// fingerprints (15 cases, among them undo of a wrapping phase step and of a wrapping harmonic step, an undone restart,
// a restart at the start, and redo cleared by a step and by a restart); the fingerprint ignores the last tick only.
// The SHA-256 of the script's state fingerprints, each followed by LF, is pinned (FR-R03G0801-011 replay).
//
// Pinning rule (tasks.md, Fixtures): a pinned value "RECORD" prints the computed value and records an issue; the lead
// pins the value after two host runs agree.
//
// Fixture levels (`PrismPlayFixture`), built from API.md §Fixtures only; every judgement below was checked by an
// independent enumeration of the quarter-turn couplers (2026-12-06):
// - `small`: `r03-g08-fx-small` (3 lanes, 3 layers, budget 6; c0 lane 0 layer 1 arm 2 phase 3, c1 lane 1 layer 2
//   arm 1 phase 2, c2 lane 0 layer 3 arm 3 phase 3, all adjustable; A source 0 harmonic 1 [1] bead (3, 2); B source 2
//   harmonic 2 [1, 2, 3] bead (3, 0); trap (2, 0)). Start: beadDim(0, 3, 2, 16/64). The only solution is phases
//   (0, 1, 3) with harmonics (1, 1). Phases (0, 2, 3) give beadDim(0, 3, 2, 32/64) for B at 1, 2 or 3; phases
//   (0, 3, 3) with B at 1 give beadDim(0, 3, 2, 0/64).
// - `script`: fx-small with c2 fixed (phase 3, already its solving value), so 48 settings with the same unique
//   solution; id `r03-g08-play-script`.
// - `counterexample1`: `r03-g08-cx-one-harmonic` (2 lanes, 1 layer; one adjustable chamber lane 0 layer 1 arm 1
//   phase 0; A and B from lane 0 at harmonic 1 [1], beads (1, 0) and (1, 1); no traps; budget 6), every setting
//   refuted, so `certifiedImpossible`. With B over [1, 2, 3, 4] it is solved only at phase 3 with B at 3.
// Explicit types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhasePrismCore

/// The fixture levels of the play tests (file header).
private enum PrismPlayFixture {
    /// A chamber joining lanes `lane` and `lane + 1` in `layer`, with its arm, start phase and adjustability.
    static func chamber(_ lane: Int, _ layer: Int, _ arm: Int, _ phase: Int,
                        adjustable: Bool = true) -> PrismChamber {
        PrismChamber(lane: lane, layer: layer, arm: arm, phase: phase, adjustable: adjustable)
    }

    /// The facet at (`layer`, `lane`).
    static func facet(_ layer: Int, _ lane: Int) -> PrismFacet {
        PrismFacet(layer: layer, lane: lane)
    }

    /// A packet from `source` at `harmonic` over `allowed` with its beads.
    static func packet(_ source: Int, _ harmonic: Int, _ allowed: [Int], _ beads: [PrismFacet]) -> PrismPacket {
        PrismPacket(source: source, harmonic: harmonic, allowed: allowed, beads: beads)
    }

    /// `r03-g08-fx-small` with the given id and budget; c2 fixed when `fixedThird`.
    static func small(id: String = "r03-g08-fx-small", budget: Int = 6,
                      fixedThird: Bool = false) throws -> PhasePrismLevel {
        let chambers: [PrismChamber] = [
            chamber(0, 1, 2, 3), chamber(1, 2, 1, 2), chamber(0, 3, 3, 3, adjustable: !fixedThird),
        ]
        let packets: [PrismPacket] = [packet(0, 1, [1], [facet(3, 2)]), packet(2, 2, [1, 2, 3], [facet(3, 0)])]
        return try PhasePrismLevel(id: id, lanes: 3, layers: 3, chambers: chambers, packets: packets,
                                   traps: [facet(2, 0)], budget: budget)
    }

    /// The script level: fx-small with c2 fixed.
    static func script(id: String = "r03-g08-play-script", budget: Int = 6) throws -> PhasePrismLevel {
        try small(id: id, budget: budget, fixedThird: true)
    }

    /// Counterexample 1 with its impossibility certificate, or with B over [1, 2, 3, 4] (then not certified).
    static func counterexample1(id: String = "r03-g08-cx-one-harmonic",
                                adjustableB: Bool = false) throws -> PhasePrismLevel {
        let allowedB: [Int] = adjustableB ? [1, 2, 3, 4] : [1]
        let packets: [PrismPacket] = [packet(0, 1, [1], [facet(1, 0)]), packet(0, 1, allowedB, [facet(1, 1)])]
        return try PhasePrismLevel(id: id, lanes: 2, layers: 1, chambers: [chamber(0, 1, 1, 0)], packets: packets,
                                   traps: [], budget: 6, certifiedImpossible: !adjustableB)
    }
}

@Suite struct PhasePrismPlayTests {
    /// The SHA-256 of the fixed script's state fingerprints, each followed by LF (T-R03G0801-010, FR-R03G0801-011):
    /// one value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue.
    static let pinnedScriptChain: String =
        "3343ae03b90749763c771f608202c47d715ab133427ee1e5072b8138c1471e57"

    typealias Action = PhasePrismAction
    typealias Play = PhasePrismPlay
    typealias State = PrismPlayState
    typealias Level = PhasePrismLevel
    private typealias Fixture = PrismPlayFixture

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with the phases, harmonics, moves, outcome and last tick.
        case state(phases: [Int], harmonics: [Int], moves: Int, outcome: PrismOutcome, tick: Int)
        /// Refused with this reason and cue.
        case rejected(PrismRejectReason, PrismCue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// A phase step of `chamber` by `direction` on `tick`.
    static func ph(_ chamber: Int, _ direction: Int, _ tick: Int) -> Action {
        .phase(chamber: chamber, direction: direction, tick: tick)
    }

    /// A harmonic step of `packet` by `direction` on `tick`.
    static func hm(_ packet: Int, _ direction: Int, _ tick: Int) -> Action {
        .harmonic(packet: packet, direction: direction, tick: tick)
    }

    /// The bead judgement of `packet` at (`layer`, `lane`) with `numerator` over 4^layer.
    static func dim(_ packet: Int, _ layer: Int, _ lane: Int, _ numerator: Int) -> PrismJudgement {
        var denominator: Int = 1
        for _ in 0..<layer { denominator *= 4 }
        return .beadDim(packet: packet, layer: layer, lane: lane, numerator: numerator, denominator: denominator)
    }

    /// An accepted scripted action.
    static func accept(_ action: Action, _ phases: [Int], _ harmonics: [Int], _ moves: Int, _ outcome: PrismOutcome,
                       _ tick: Int) -> ScriptStep {
        ScriptStep(action: action,
                   expected: .state(phases: phases, harmonics: harmonics, moves: moves, outcome: outcome, tick: tick))
    }

    /// A refused scripted action with the cue of its reason, written out.
    static func reject(_ action: Action, _ reason: PrismRejectReason, _ cue: PrismCue) -> ScriptStep {
        ScriptStep(action: action, expected: .rejected(reason, cue))
    }

    /// The rejection carried by `result`, or nil when it was accepted.
    static func rejection(_ result: Result<State, PrismRejection>) -> PrismRejection? {
        switch result {
        case .success: nil
        case .failure(let rejection): rejection
        }
    }

    /// The setting of the given phases and harmonics.
    static func setting(_ phases: [Int], _ harmonics: [Int]) -> PrismSetting {
        PrismSetting(phases: phases, harmonics: harmonics)
    }

    /// The fixed script on the script level (budget 6; start phases (3, 2, 3), harmonics (1, 2)). In order: empty
    /// undo and redo; a failed commit and an equal stale tick; unknown controls; bad directions (before the lock); the
    /// fixed chamber and the locked harmonic; control before direction and stale before control; a wrapping phase step
    /// out of a failed commit; counterexample 2's commit; the harmonic ring 2 → 3 → 1 → 3 with undo and redo; the
    /// budget spent (lock and direction before the budget); a failed commit with the budget spent, repeated; redo
    /// cleared by steps; an undone restart, a restart at the start, redo cleared by a restart; the solving commit and
    /// the level-ended refusals of every action kind (ended before stale and control).
    static func script() -> [ScriptStep] {
        let start: [Int] = [3, 2, 3]
        var s: [ScriptStep] = []
        s.append(reject(.undo(tick: 1), .nothingToUndo, .none))
        s.append(reject(.redo(tick: 1), .nothingToRedo, .none))
        s.append(accept(.commit(tick: 1), start, [1, 2], 0, .failedCommit(dim(0, 3, 2, 16)), 1))
        s.append(reject(.commit(tick: 1), .staleTick, .none))
        s.append(reject(ph(-1, 1, 2), .unknownControl, .shakeDial))
        s.append(reject(ph(24, 1, 2), .unknownControl, .shakeDial))
        s.append(reject(hm(3, 1, 2), .unknownControl, .shakeDial))
        s.append(reject(hm(-1, -1, 2), .unknownControl, .shakeDial))
        s.append(reject(ph(0, 0, 2), .badDirection, .shakeDial))
        s.append(reject(ph(0, 2, 2), .badDirection, .shakeDial))
        s.append(reject(hm(1, 0, 2), .badDirection, .shakeDial))
        s.append(reject(hm(0, 2, 2), .badDirection, .shakeDial))
        s.append(reject(ph(2, 1, 2), .fixedChamber, .lockDial))
        s.append(reject(ph(2, 5, 2), .badDirection, .shakeDial))
        s.append(reject(hm(0, 1, 2), .harmonicLocked, .lockDial))
        s.append(reject(hm(0, -1, 2), .harmonicLocked, .lockDial))
        s.append(reject(ph(24, 0, 2), .unknownControl, .shakeDial))
        s.append(reject(ph(-1, 0, 1), .staleTick, .none))
        s.append(accept(ph(0, 1, 2), [0, 2, 3], [1, 2], 1, .open, 2))
        s.append(accept(.commit(tick: 3), [0, 2, 3], [1, 2], 1, .failedCommit(dim(0, 3, 2, 32)), 3))
        s.append(accept(hm(1, 1, 4), [0, 2, 3], [1, 3], 2, .open, 4))
        s.append(accept(hm(1, 1, 5), [0, 2, 3], [1, 1], 3, .open, 5))
        s.append(accept(hm(1, -1, 6), [0, 2, 3], [1, 3], 4, .open, 6))
        s.append(accept(.undo(tick: 7), [0, 2, 3], [1, 1], 3, .open, 7))
        s.append(accept(.undo(tick: 8), [0, 2, 3], [1, 3], 2, .open, 8))
        s.append(accept(.redo(tick: 9), [0, 2, 3], [1, 1], 3, .open, 9))
        s.append(accept(ph(1, -1, 10), [0, 1, 3], [1, 1], 4, .open, 10))
        s.append(accept(ph(1, 1, 11), [0, 2, 3], [1, 1], 5, .open, 11))
        s.append(accept(ph(1, 1, 12), [0, 3, 3], [1, 1], 6, .open, 12))
        s.append(reject(ph(0, 1, 13), .budgetExhausted, .flashBudget))
        s.append(reject(hm(1, -1, 13), .budgetExhausted, .flashBudget))
        s.append(reject(ph(2, 1, 13), .fixedChamber, .lockDial))
        s.append(reject(ph(0, 2, 13), .badDirection, .shakeDial))
        s.append(accept(.commit(tick: 13), [0, 3, 3], [1, 1], 6, .failedCommit(dim(0, 3, 2, 0)), 13))
        s.append(accept(.commit(tick: 14), [0, 3, 3], [1, 1], 6, .failedCommit(dim(0, 3, 2, 0)), 14))
        s.append(reject(.redo(tick: 15), .nothingToRedo, .none))
        s.append(accept(.undo(tick: 15), [0, 2, 3], [1, 1], 5, .open, 15))
        s.append(accept(.undo(tick: 16), [0, 1, 3], [1, 1], 4, .open, 16))
        s.append(accept(.restart(tick: 17), start, [1, 2], 0, .open, 17))
        s.append(accept(.undo(tick: 18), [0, 1, 3], [1, 1], 4, .open, 18))
        s.append(accept(.redo(tick: 19), start, [1, 2], 0, .open, 19))
        s.append(accept(.restart(tick: 20), start, [1, 2], 0, .open, 20))
        s.append(reject(.redo(tick: 21), .nothingToRedo, .none))
        s.append(accept(.undo(tick: 21), start, [1, 2], 0, .open, 21))
        s.append(accept(.undo(tick: 22), [0, 1, 3], [1, 1], 4, .open, 22))
        s.append(accept(.commit(tick: 23), [0, 1, 3], [1, 1], 4, .solved, 23))
        s.append(reject(ph(0, 1, 24), .levelEnded, .none))
        s.append(reject(.undo(tick: 24), .levelEnded, .none))
        s.append(reject(.commit(tick: 24), .levelEnded, .none))
        s.append(reject(.restart(tick: 24), .levelEnded, .none))
        s.append(reject(ph(-1, 0, 0), .levelEnded, .none))
        return s
    }

    /// The second part of the fixed script, on counterexample 1 (certified impossible; start phase 0, harmonics
    /// (1, 1)): both harmonics locked, chamber 1 unknown, a step, the impossible commit and the level-ended refusals.
    static func impossibleScript() -> [ScriptStep] {
        var s: [ScriptStep] = []
        s.append(reject(hm(0, 1, 1), .harmonicLocked, .lockDial))
        s.append(reject(hm(1, -1, 1), .harmonicLocked, .lockDial))
        s.append(reject(ph(1, 1, 1), .unknownControl, .shakeDial))
        s.append(accept(ph(0, 1, 1), [1], [1, 1], 1, .open, 1))
        s.append(accept(.commit(tick: 2), [1], [1, 1], 1, .impossible, 2))
        s.append(reject(ph(0, 1, 3), .levelEnded, .none))
        s.append(reject(.undo(tick: 3), .levelEnded, .none))
        s.append(reject(.commit(tick: 3), .levelEnded, .none))
        s.append(reject(.redo(tick: 3), .levelEnded, .none))
        s.append(reject(.restart(tick: 3), .levelEnded, .none))
        return s
    }

    /// Runs `script` on a fresh play of `level`, checking every expectation; returns the state fingerprint after each
    /// action and adds every refusal's reason to `reasons`.
    static func run(_ script: [ScriptStep], on level: Level, label: String,
                    reasons: inout Set<PrismRejectReason>) -> [String] {
        var play: Play = Play(level: level)
        var prints: [String] = []
        for index in 0..<script.count {
            let step: ScriptStep = script[index]
            let before: State = play.state
            let beforePrint: String = play.state.fingerprint
            let result: Result<State, PrismRejection> = play.apply(step.action)
            switch step.expected {
            case .state(let phases, let harmonics, let moves, let outcome, let tick):
                let accepted: State? = try? result.get()
                #expect(accepted == play.state, "\(label) action \(index)")
                #expect(play.state.setting == Self.setting(phases, harmonics), "\(label) action \(index)")
                #expect(play.state.moves == moves, "\(label) action \(index)")
                #expect(play.state.outcome == outcome, "\(label) action \(index)")
                #expect(play.state.lastTick == tick, "\(label) action \(index)")
                #expect(play.state.levelFingerprint == level.fingerprint, "\(label) action \(index)")
            case .rejected(let reason, let cue):
                let refused: PrismRejection? = Self.rejection(result)
                #expect(refused?.reason == reason, "\(label) action \(index)")
                #expect(refused?.cue == cue, "\(label) action \(index)")
                #expect(result == .failure(PrismRejection(reason: reason)), "\(label) action \(index)")
                #expect(PrismCue(reason: reason) == cue, "\(label) action \(index)")
                #expect(play.state == before, "\(label) action \(index)")
                #expect(play.state.fingerprint == beforePrint, "\(label) action \(index)")
                reasons.insert(reason)
            }
            prints.append(play.state.fingerprint)
        }
        #expect(play.level == level)
        return prints
    }

    @Test func fixtureJudgementsAreAsTheTestsAssume() throws {
        let small: Level = try Fixture.small()
        #expect(PhasePrismCrystal.judge(small, small.startSetting) == Self.dim(0, 3, 2, 16))
        #expect(small.startSetting == Self.setting([3, 2, 3], [1, 2]))
        #expect(PhasePrismCrystal.judge(small, Self.setting([0, 1, 3], [1, 1])) == .solved)
        let script: Level = try Fixture.script()
        #expect(script.settingCount == 48)
        #expect(!script.chambers[2].adjustable)
        let cases: [(PrismSetting, PrismJudgement)] = [
            (Self.setting([3, 2, 3], [1, 2]), Self.dim(0, 3, 2, 16)),
            (Self.setting([0, 2, 3], [1, 2]), Self.dim(0, 3, 2, 32)),
            (Self.setting([0, 2, 3], [1, 1]), Self.dim(0, 3, 2, 32)),
            (Self.setting([0, 2, 3], [1, 3]), Self.dim(0, 3, 2, 32)),
            (Self.setting([0, 3, 3], [1, 1]), Self.dim(0, 3, 2, 0)),
            (Self.setting([0, 1, 3], [1, 1]), .solved),
        ]
        for item in cases {
            #expect(PhasePrismCrystal.judge(script, item.0) == item.1, "\(item.0.canonicalLine)")
            #expect(PhasePrismCrystal.judge(small, item.0) == item.1, "\(item.0.canonicalLine)")
        }
        var solved: Int = 0
        for a in 0..<4 {
            for b in 0..<4 {
                for h in 1...3 where PhasePrismCrystal.judge(script, Self.setting([a, b, 3], [1, h])) == .solved {
                    solved += 1
                }
            }
        }
        #expect(solved == 1)
        let cx1: Level = try Fixture.counterexample1()
        #expect(cx1.certifiedImpossible)
        for phase in 0..<4 {
            let board: PrismSetting = Self.setting([phase], [1, 1])
            #expect(PhasePrismCrystal.judge(cx1, board) == .impossible, "phase \(phase)")
            #expect(PhasePrismCrystal.physicalJudge(cx1, board) != .solved, "phase \(phase)")
        }
    }

    @Test func startState() throws {
        let level: Level = try Fixture.script(id: "r03-g08-play-start")
        let play: Play = Play(level: level)
        #expect(play.level == level)
        #expect(play.state.levelFingerprint == level.fingerprint)
        #expect(play.state.setting == level.startSetting)
        #expect(play.state.setting == Self.setting([3, 2, 3], [1, 2]))
        #expect(play.state.moves == 0)
        #expect(play.state.lastTick == 0)
        #expect(play.state.outcome == .open)
        #expect(!play.state.outcome.hasEnded)
        #expect(play.state.fingerprint.count == 64)
        // The start's last tick is 0, so an action on tick 0 is stale.
        var copy: Play = play
        let stale: Result<State, PrismRejection> = copy.apply(.commit(tick: 0))
        #expect(stale == .failure(PrismRejection(reason: .staleTick)))
        #expect(copy == play)
    }

    @Test func fixedScriptGivesExactStatesAndRejections() throws {
        let main: [ScriptStep] = Self.script()
        let tail: [ScriptStep] = Self.impossibleScript()
        #expect(main.count == 51)
        #expect(tail.count == 10)
        #expect(main.count + tail.count >= 40)
        var reasons: Set<PrismRejectReason> = []
        let mainPrints: [String] = Self.run(main, on: try Fixture.script(), label: "script", reasons: &reasons)
        let tailPrints: [String] = Self.run(tail, on: try Fixture.counterexample1(), label: "cx1", reasons: &reasons)
        #expect(mainPrints.count == main.count)
        #expect(tailPrints.count == tail.count)
        var rejections: Int = 0
        for step in main + tail {
            if case .rejected = step.expected { rejections += 1 }
        }
        #expect(rejections == 36)
        #expect(reasons == Set(PrismRejectReason.allCases))
    }

    @Test func fixedScriptReplaysToTheSameFingerprints() throws {
        let scriptLevel: Level = try Fixture.script()
        let impossibleLevel: Level = try Fixture.counterexample1()
        let parts: [([ScriptStep], Level)] = [(Self.script(), scriptLevel), (Self.impossibleScript(), impossibleLevel)]
        var prints: [String] = []
        var total: Int = 0
        for part in parts {
            var first: Play = Play(level: part.1)
            var second: Play = Play(level: part.1)
            for step in part.0 {
                let a: Result<State, PrismRejection> = first.apply(step.action)
                let b: Result<State, PrismRejection> = second.apply(step.action)
                #expect(a == b)
                let fa: String = first.state.fingerprint
                #expect(fa == second.state.fingerprint)
                prints.append(fa)
            }
            #expect(first == second)
            total += part.0.count
        }
        #expect(prints.count == total)
        #expect(total == 61)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        if Self.pinnedScriptChain == "RECORD" {
            print("PhasePrismPlayTests script chain: \(digest)")
            Issue.record("script chain not pinned yet: \(digest)")
        } else {
            #expect(digest == Self.pinnedScriptChain, "the replay's fingerprints are those of every platform")
        }
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1PhaseThreeStepsToZeroForOneMove() throws {
        let level: Level = try Fixture.small()
        var play: Play = Play(level: level)
        #expect(play.state.setting.phases[0] == 3)
        #expect(level.chambers[0].adjustable)
        let result: Result<State, PrismRejection> = play.apply(Self.ph(0, 1, 1))
        let accepted: State? = try? result.get()
        #expect(accepted == play.state)
        #expect(play.state.setting.phases[0] == 0)
        #expect(play.state.setting == Self.setting([0, 2, 3], [1, 2]))
        #expect(play.state.moves == 1)
        #expect(play.state.outcome == .open)
    }

    @Test func us2AS2FixedChamberAndLockedHarmonicAreRefusedWithALockCue() throws {
        var fixed: Play = Play(level: try Fixture.script())
        var locked: Play = Play(level: try Fixture.small())
        let fixedBefore: State = fixed.state
        let lockedBefore: State = locked.state
        let directions: [Int] = [1, -1]
        var tick: Int = 1
        for direction in directions {
            let a: Result<State, PrismRejection> = fixed.apply(Self.ph(2, direction, tick))
            #expect(a == .failure(PrismRejection(reason: .fixedChamber)))
            #expect(Self.rejection(a)?.cue == .lockDial)
            #expect(fixed.state == fixedBefore)
            #expect(fixed.state.fingerprint == fixedBefore.fingerprint)
            let b: Result<State, PrismRejection> = locked.apply(Self.hm(0, direction, tick))
            #expect(b == .failure(PrismRejection(reason: .harmonicLocked)))
            #expect(Self.rejection(b)?.cue == .lockDial)
            #expect(locked.state == lockedBefore)
            #expect(locked.state.fingerprint == lockedBefore.fingerprint)
            tick += 1
        }
    }

    @Test func us2AS3BudgetSpentRefusesEveryDialAndUndoStillWorks() throws {
        let level: Level = try Fixture.small()
        #expect(level.budget == 6)
        var play: Play = Play(level: level)
        var prints: [String] = [play.state.fingerprint]
        for tick in 1...6 {
            _ = play.apply(Self.ph(0, 1, tick))
            prints.append(play.state.fingerprint)
        }
        #expect(play.state.moves == 6)
        #expect(play.state.setting == Self.setting([1, 2, 3], [1, 2]))
        let before: State = play.state
        let dials: [Action] = [
            Self.ph(0, 1, 7), Self.ph(0, -1, 7), Self.ph(1, 1, 7), Self.ph(1, -1, 7), Self.ph(2, 1, 7),
            Self.ph(2, -1, 7), Self.hm(1, 1, 7), Self.hm(1, -1, 7),
        ]
        for action in dials {
            let over: Result<State, PrismRejection> = play.apply(action)
            #expect(over == .failure(PrismRejection(reason: .budgetExhausted)), "\(action)")
            #expect(Self.rejection(over)?.cue == .flashBudget, "\(action)")
            #expect(play.state == before, "\(action)")
        }
        // The lock comes before the budget.
        let locked: Result<State, PrismRejection> = play.apply(Self.hm(0, 1, 7))
        #expect(locked == .failure(PrismRejection(reason: .harmonicLocked)))
        let undone: Result<State, PrismRejection> = play.apply(.undo(tick: 7))
        #expect((try? undone.get())?.moves == 5)
        #expect(play.state.fingerprint == prints[5])
        let redone: Result<State, PrismRejection> = play.apply(.redo(tick: 8))
        #expect((try? redone.get())?.moves == 6)
        #expect(play.state.fingerprint == prints[6])
    }

    @Test func us4AS1ThreeUndosReachTheStartAndRedoReplays() throws {
        var play: Play = Play(level: try Fixture.small())
        let start: String = play.state.fingerprint
        let steps: [Action] = [Self.ph(0, 1, 1), Self.ph(1, -1, 2), Self.hm(1, -1, 3)]
        var prints: [String] = []
        for action in steps {
            let result: Result<State, PrismRejection> = play.apply(action)
            #expect(Self.rejection(result) == nil, "\(action)")
            prints.append(play.state.fingerprint)
        }
        #expect(play.state.setting == Self.setting([0, 1, 3], [1, 1]))
        #expect(play.state.moves == 3)
        for tick in 4...6 { _ = play.apply(.undo(tick: tick)) }
        #expect(play.state.fingerprint == start)
        #expect(play.state.moves == 0)
        for index in 0..<3 {
            let redone: Result<State, PrismRejection> = play.apply(.redo(tick: 7 + index))
            #expect(Self.rejection(redone) == nil)
            #expect(play.state.fingerprint == prints[index], "redo \(index)")
        }
        #expect(play.state.moves == 3)
    }

    @Test func us4AS2StepAfterASolvedCommitIsLevelEnded() throws {
        var play: Play = Play(level: try Fixture.small())
        let witness: [Action] = [Self.ph(0, 1, 1), Self.ph(1, -1, 2), Self.hm(1, -1, 3)]
        for action in witness { _ = play.apply(action) }
        let committed: Result<State, PrismRejection> = play.apply(.commit(tick: 4))
        #expect((try? committed.get())?.outcome == .solved)
        #expect(play.state.outcome.hasEnded)
        let solved: State = play.state
        let later: [Action] = [
            Self.ph(0, 1, 5), Self.hm(1, 1, 5), .undo(tick: 5), .redo(tick: 5), .restart(tick: 5), .commit(tick: 5),
        ]
        for action in later {
            let ended: Result<State, PrismRejection> = play.apply(action)
            #expect(ended == .failure(PrismRejection(reason: .levelEnded)), "\(action)")
            #expect(Self.rejection(ended)?.cue == PrismCue.none, "\(action)")
            #expect(play.state == solved, "\(action)")
        }
    }

    // MARK: Commit outcomes and costs

    @Test func failedCommitLeavesSettingMovesAndHistoryAndPlayOpen() throws {
        var play: Play = Play(level: try Fixture.small())
        let start: String = play.state.fingerprint
        _ = play.apply(Self.ph(0, 1, 1))
        let first: String = play.state.fingerprint
        _ = play.apply(Self.ph(1, -1, 2))
        let second: String = play.state.fingerprint
        _ = play.apply(.undo(tick: 3))
        let committed: Result<State, PrismRejection> = play.apply(.commit(tick: 4))
        #expect((try? committed.get())?.outcome == .failedCommit(Self.dim(0, 3, 2, 32)))
        #expect(play.state.setting == Self.setting([0, 2, 3], [1, 2]))
        #expect(play.state.moves == 1)
        #expect(!play.state.outcome.hasEnded)
        #expect(play.state.lastTick == 4)
        #expect(play.state.fingerprint != first)
        // The redo list survived the commit.
        let redone: Result<State, PrismRejection> = play.apply(.redo(tick: 5))
        #expect((try? redone.get())?.outcome == .open)
        #expect(play.state.fingerprint == second)
        // The undo list holds exactly the two steps: the commit recorded nothing.
        _ = play.apply(.undo(tick: 6))
        #expect(play.state.fingerprint == first)
        _ = play.apply(.undo(tick: 7))
        #expect(play.state.fingerprint == start)
        let empty: Result<State, PrismRejection> = play.apply(.undo(tick: 8))
        #expect(empty == .failure(PrismRejection(reason: .nothingToUndo)))
        // A dial step after a failed commit is accepted and returns the outcome to open.
        _ = play.apply(.commit(tick: 9))
        #expect(play.state.outcome == .failedCommit(Self.dim(0, 3, 2, 16)))
        let stepped: Result<State, PrismRejection> = play.apply(Self.hm(1, 1, 10))
        #expect((try? stepped.get())?.outcome == .open)
        #expect(play.state.moves == 1)
    }

    @Test func commitOutcomesAndMoveCosts() throws {
        let level: Level = try Fixture.small(id: "r03-g08-play-commit", budget: 3)
        var play: Play = Play(level: level)
        // Commit, undo, redo and restart are free.
        let free: [Action] = [.commit(tick: 1), .undo(tick: 2), .redo(tick: 3), .restart(tick: 4)]
        for action in free {
            _ = play.apply(action)
            #expect(play.state.moves == 0, "\(action) is free")
        }
        // A repeated commit without a change returns the same judgement and fingerprint.
        let once: Result<State, PrismRejection> = play.apply(.commit(tick: 5))
        let printOnce: String = play.state.fingerprint
        let twice: Result<State, PrismRejection> = play.apply(.commit(tick: 6))
        #expect((try? once.get())?.outcome == .failedCommit(Self.dim(0, 3, 2, 16)))
        #expect((try? twice.get())?.outcome == (try? once.get())?.outcome)
        #expect(play.state.fingerprint == printOnce)
        #expect(play.state.lastTick == 6)
        // Every dial step costs exactly 1 move; the witness spends the whole budget and still solves.
        let witness: [Action] = [Self.hm(1, -1, 7), Self.ph(1, -1, 8), Self.ph(0, 1, 9)]
        var spent: Int = 0
        for action in witness {
            _ = play.apply(action)
            spent += 1
            #expect(play.state.moves == spent, "\(action)")
        }
        #expect(play.state.moves == level.budget)
        let solved: Result<State, PrismRejection> = play.apply(.commit(tick: 10))
        #expect((try? solved.get())?.outcome == .solved)
        #expect(play.state.outcome.hasEnded)
        #expect(play.state.moves == 3)

        // A failed commit with the budget spent keeps play open (clarification 2).
        var tight: Play = Play(level: try Fixture.small(id: "r03-g08-play-tight", budget: 1))
        _ = tight.apply(Self.ph(0, 1, 1))
        let failed: Result<State, PrismRejection> = tight.apply(.commit(tick: 2))
        #expect((try? failed.get())?.outcome == .failedCommit(Self.dim(0, 3, 2, 32)))
        let over: Result<State, PrismRejection> = tight.apply(Self.ph(1, -1, 3))
        #expect(over == .failure(PrismRejection(reason: .budgetExhausted)))
        let back: Result<State, PrismRejection> = tight.apply(.undo(tick: 3))
        #expect((try? back.get())?.moves == 0)
    }

    @Test func certifiedImpossibleLevelReportsImpossible() throws {
        let level: Level = try Fixture.counterexample1()
        #expect(level.certifiedImpossible)
        for phase in 0..<4 {
            var play: Play = Play(level: level)
            var tick: Int = 1
            for _ in 0..<phase {
                _ = play.apply(Self.ph(0, 1, tick))
                tick += 1
            }
            #expect(play.state.setting.phases == [phase])
            let committed: Result<State, PrismRejection> = play.apply(.commit(tick: tick))
            #expect((try? committed.get())?.outcome == .impossible, "phase \(phase)")
            #expect(play.state.outcome.hasEnded)
            let ended: Result<State, PrismRejection> = play.apply(.undo(tick: tick + 1))
            #expect(ended == .failure(PrismRejection(reason: .levelEnded)), "phase \(phase)")
        }
        // With B over 1 … 4 the level is solved at phase 3 with B at 3, 3 moves away.
        let open: Level = try Fixture.counterexample1(id: "r03-g08-cx-one-harmonic-b", adjustableB: true)
        #expect(!open.certifiedImpossible)
        var play: Play = Play(level: open)
        let route: [Action] = [Self.ph(0, -1, 1), Self.hm(1, 1, 2), Self.hm(1, 1, 3)]
        for action in route { _ = play.apply(action) }
        #expect(play.state.setting == Self.setting([3], [1, 3]))
        #expect(play.state.moves == 3)
        let committed: Result<State, PrismRejection> = play.apply(.commit(tick: 4))
        #expect((try? committed.get())?.outcome == .solved)
    }

    @Test func harmonicDialWrapsOverItsAllowedList() throws {
        var play: Play = Play(level: try Fixture.small(id: "r03-g08-play-wrap", budget: 12))
        let ups: [Int] = [3, 1, 2]
        var tick: Int = 1
        for value in ups {
            _ = play.apply(Self.hm(1, 1, tick))
            tick += 1
            #expect(play.state.setting.harmonics == [1, value])
            #expect(play.state.setting.phases == [3, 2, 3])
        }
        let downs: [Int] = [1, 3, 2]
        for value in downs {
            _ = play.apply(Self.hm(1, -1, tick))
            tick += 1
            #expect(play.state.setting.harmonics == [1, value])
        }
        #expect(play.state.moves == 6)
        // A phase dial wraps on the ring of 4 both ways.
        _ = play.apply(Self.ph(1, 1, tick))
        #expect(play.state.setting.phases == [3, 3, 3])
        _ = play.apply(Self.ph(1, 1, tick + 1))
        #expect(play.state.setting.phases == [3, 0, 3])
        _ = play.apply(Self.ph(1, -1, tick + 2))
        _ = play.apply(Self.ph(1, -1, tick + 3))
        _ = play.apply(Self.ph(1, -1, tick + 4))
        #expect(play.state.setting.phases == [3, 1, 3])
    }

    // MARK: Undo, redo and restart

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        let level: Level = try Fixture.small(id: "r03-g08-play-undo", budget: 20)
        var play: Play = Play(level: level)
        let start: String = play.state.fingerprint
        var cases: Int = 0

        _ = play.apply(Self.ph(0, 1, 1))
        let wrapped: String = play.state.fingerprint
        #expect(play.state.setting == Self.setting([0, 2, 3], [1, 2]))
        _ = play.apply(.undo(tick: 2))
        #expect(play.state.fingerprint == start)  // 1: undo of a phase step that wrapped (3 → 0)
        #expect(play.state.moves == 0)
        cases += 1
        _ = play.apply(.redo(tick: 3))
        #expect(play.state.fingerprint == wrapped)  // 2: redo of the wrapping step
        cases += 1
        _ = play.apply(Self.hm(1, 1, 4))
        let three: String = play.state.fingerprint
        _ = play.apply(Self.hm(1, 1, 5))
        let one: String = play.state.fingerprint
        #expect(play.state.setting.harmonics == [1, 1])
        _ = play.apply(.undo(tick: 6))
        #expect(play.state.fingerprint == three)  // 3: undo of a harmonic step that wrapped (3 → 1)
        #expect(play.state.moves == 2)
        cases += 1
        _ = play.apply(.redo(tick: 7))
        #expect(play.state.fingerprint == one)  // 4: redo of the wrapping harmonic step
        cases += 1
        _ = play.apply(.commit(tick: 8))
        #expect(play.state.outcome == .failedCommit(Self.dim(0, 3, 2, 32)))
        #expect(play.state.fingerprint != one)
        _ = play.apply(.undo(tick: 9))
        #expect(play.state.fingerprint == three)  // 5: undo after a failed commit undoes the last step
        #expect(play.state.outcome == .open)
        cases += 1
        _ = play.apply(.redo(tick: 10))
        #expect(play.state.fingerprint == one)  // 6: redo returns the step with the outcome open
        cases += 1
        _ = play.apply(.restart(tick: 11))
        #expect(play.state.fingerprint == start)  // 7: restart restores the start
        cases += 1
        _ = play.apply(.undo(tick: 12))
        #expect(play.state.fingerprint == one)  // 8: an undone restart returns
        #expect(play.state.moves == 3)
        cases += 1
        _ = play.apply(.redo(tick: 13))
        #expect(play.state.fingerprint == start)  // 9: redo of a restart
        cases += 1
        let atStart: Result<State, PrismRejection> = play.apply(.restart(tick: 14))
        #expect(Self.rejection(atStart) == nil)
        #expect(play.state.fingerprint == start)  // 10: a restart at the start is accepted
        cases += 1
        _ = play.apply(.undo(tick: 15))
        #expect(play.state.fingerprint == start)  // 11: undo of the restart at the start
        cases += 1
        _ = play.apply(.redo(tick: 16))
        _ = play.apply(.undo(tick: 17))
        _ = play.apply(.undo(tick: 18))
        #expect(play.state.fingerprint == one)
        _ = play.apply(Self.ph(1, -1, 19))
        let byStep: Result<State, PrismRejection> = play.apply(.redo(tick: 20))
        #expect(byStep == .failure(PrismRejection(reason: .nothingToRedo)))  // 12: redo cleared by a step
        cases += 1
        _ = play.apply(.undo(tick: 21))
        #expect(play.state.fingerprint == one)  // 13: undo of the step that cleared redo
        cases += 1
        _ = play.apply(.undo(tick: 22))
        #expect(play.state.fingerprint == three)
        _ = play.apply(.restart(tick: 23))
        let byRestart: Result<State, PrismRejection> = play.apply(.redo(tick: 24))
        #expect(byRestart == .failure(PrismRejection(reason: .nothingToRedo)))  // 14: redo cleared by a restart
        #expect(play.state.fingerprint == start)
        cases += 1
        _ = play.apply(.undo(tick: 25))
        #expect(play.state.fingerprint == three)
        _ = play.apply(.undo(tick: 26))
        #expect(play.state.fingerprint == wrapped)
        _ = play.apply(.undo(tick: 27))
        #expect(play.state.fingerprint == start)  // 15: undo all the way to the start
        let empty: Result<State, PrismRejection> = play.apply(.undo(tick: 28))
        #expect(empty == .failure(PrismRejection(reason: .nothingToUndo)))
        #expect(play.state.fingerprint == start)
        cases += 1
        #expect(cases >= 10)
        #expect(cases == 15)
        #expect(play.level == level)
    }

    @Test func fingerprintIgnoresTheLastTickOnly() throws {
        let level: Level = try Fixture.small(id: "r03-g08-play-tick")
        var early: Play = Play(level: level)
        var late: Play = Play(level: level)
        _ = early.apply(Self.ph(0, 1, 1))
        _ = late.apply(Self.ph(0, 1, 900))
        #expect(early.state.lastTick != late.state.lastTick)
        #expect(early.state.fingerprint == late.state.fingerprint)
        let base: State = early.state
        let levelPrint: String = base.levelFingerprint
        let other: [State] = [
            State(levelFingerprint: levelPrint, setting: base.setting, moves: base.moves + 1, lastTick: base.lastTick,
                  outcome: base.outcome),
            State(levelFingerprint: levelPrint, setting: base.setting, moves: base.moves, lastTick: base.lastTick,
                  outcome: .solved),
            State(levelFingerprint: levelPrint, setting: base.setting, moves: base.moves, lastTick: base.lastTick,
                  outcome: .impossible),
            State(levelFingerprint: levelPrint, setting: base.setting, moves: base.moves, lastTick: base.lastTick,
                  outcome: .failedCommit(Self.dim(0, 3, 2, 32))),
            State(levelFingerprint: levelPrint, setting: Self.setting([0, 2, 3], [1, 3]), moves: base.moves,
                  lastTick: base.lastTick, outcome: base.outcome),
            State(levelFingerprint: levelPrint, setting: Self.setting([1, 2, 3], [1, 2]), moves: base.moves,
                  lastTick: base.lastTick, outcome: base.outcome),
            State(levelFingerprint: String(repeating: "0", count: 64), setting: base.setting, moves: base.moves,
                  lastTick: base.lastTick, outcome: base.outcome),
        ]
        var seen: Set<String> = [base.fingerprint]
        for state in other { seen.insert(state.fingerprint) }
        #expect(seen.count == 8)
        let ticked: State = State(levelFingerprint: levelPrint, setting: base.setting, moves: base.moves,
                                  lastTick: 12_345, outcome: base.outcome)
        #expect(ticked.fingerprint == base.fingerprint)
        #expect(ticked != base)
    }

    @Test func outcomeTextsAndEndings() {
        let outcomes: [PrismOutcome] = [
            .open, .solved, .impossible, .failedCommit(Self.dim(0, 3, 2, 16)),
            .failedCommit(.trapLit(trap: 0, packet: 0, numerator: 2, denominator: 4)),
        ]
        let texts: [String] = [
            "open", "solved", "impossible", "failedCommit beadDim:0,3,2,16/64", "failedCommit trapLit:0,0,2/4",
        ]
        let ended: [Bool] = [false, true, true, false, false]
        for index in 0..<outcomes.count {
            #expect(outcomes[index].canonicalText == texts[index])
            #expect(outcomes[index].hasEnded == ended[index])
        }
    }

    @Test func controlIDsTicksAndCues() {
        let actions: [Action] = [
            Self.ph(4, 1, 3), Self.hm(0, -1, 4), .undo(tick: 5), .redo(tick: 6), .restart(tick: 7),
            .commit(tick: 8), Self.ph(-1, -1, 9), Self.hm(-2, 0, 10),
        ]
        let controls: [String] = [
            "chamber.4", "harmonic.0", "undo", "redo", "restart", "commit", "chamber.-1", "harmonic.-2",
        ]
        let ticks: [Int] = [3, 4, 5, 6, 7, 8, 9, 10]
        for index in 0..<actions.count {
            #expect(actions[index].control == controls[index])
            #expect(actions[index].tick == ticks[index])
        }
        let reasons: [PrismRejectReason] = [
            .levelEnded, .staleTick, .unknownControl, .badDirection, .fixedChamber, .harmonicLocked,
            .budgetExhausted, .nothingToUndo, .nothingToRedo,
        ]
        #expect(PrismRejectReason.allCases == reasons)
        let cues: [PrismCue] = [.none, .none, .shakeDial, .shakeDial, .lockDial, .lockDial, .flashBudget, .none, .none]
        for index in 0..<reasons.count {
            #expect(PrismCue(reason: reasons[index]) == cues[index], "\(reasons[index])")
            #expect(PrismRejection(reason: reasons[index]).cue == cues[index], "\(reasons[index])")
            #expect(PrismRejection(reason: reasons[index]).reason == reasons[index])
        }
    }
}
