// StandingWaveGardenPlayTests — feature R03-G10-01 T-R03G1001-010 (agent C) (FR-R03G1001-008, 009, 011; User
// Stories 2 and 4; SC-R03G1001-003, 005; spec decisions 5 and 9, §Invalid action, §Replay and edge cases
// "non-increasing tick", "budget spent", "restart at the start" and "repeated commit";
// contracts/standing-wave-garden-core.md). The play of a Standing Wave Garden level: a fixed script of 73 actions (49
// on `r03-g10-fx-small`, 16 on counterexample 1, 8 on a garden with a fixed wall) gives exactly the expected states and
// rejections — all 9 rejection reasons, each with the cue of spec §Invalid action, every rejection leaving the play and
// its fingerprint unchanged: `unknownControl` for `wall2.position` on a two-wall level, `bed0.colour`,
// `wall-1.position`, `wall01.position`, `bed3.mode`, `wall0.mode` and the empty id, `badDirection` for 0 and 2,
// `fixedDial` for a one-entry mode list and a one-entry wall list, `wallStop` at both ends of a wall's list,
// `budgetExhausted`, `levelEnded` for a step, undo, redo, restart and commit after `solved` and after `impossible`,
// `staleTick` for an equal tick, a lower tick and a negative first tick, `nothingToUndo`, `nothingToRedo` — and the
// validation order (ended, stale, control, direction, lock, stop, budget); US2 AS1–AS4 and US4 AS1–AS2 exactly as
// written; the commit outcomes (solved; a failed commit that leaves the setting, the moves and the undo and redo lists
// unchanged and play open; a commit with the budget spent; a repeated commit with the same judgement; `impossible` on a
// `certifiedImpossible` level); a step that puts a wall on a seed or makes a rise brush a thorn is accepted
// (FR-R03G1001-008); a dial step costs 1 move, the others none; modes wrap over their allowed lists and walls stop;
// undo, redo and restart restore exact fingerprints (16 cases); the same accepted actions on different ticks give the
// same fingerprints. The SHA-256 of the script's fingerprints, each followed by LF, is pinned (FR-R03G1001-011 replay).
//
// Pinning rule (tasks.md, Fixtures): a pinned value "RECORD" prints the computed value and records an issue; the lead
// pins the value after two host runs agree.
//
// Fixture levels (`GardenPlayFixture`), from spec §Certified fixture and §Counterexamples; every judgement below was
// checked by an independent evaluation of the garden (2026-12-22):
// - `small`: `r03-g10-fx-small` (width 24, budget 6; wall 0 allowed 6 … 10 start 8, wall 1 allowed 14 … 18 start 16;
//   beds 0, 1, 2 modes [1, 2, 3] start 1, amplitudes 3, 2, 4; seeds (1: 40 … 44), (11: 20 … 24), (12: 28 … 32),
//   (18: 50 … 54)), equal to `GardenFixtures.fxSmall()`. Start: seedOutsideSocket(0, 18). The only solution is walls 9
//   and 17, modes 3, 1, 2. Judgements used: walls 9, 16 and 9, 17 at modes 1, 1, 1: seedOutsideSocket(0, 18); walls
//   10, 18 and 10, 17 and 10, 16 at modes 3, 1, 2 (or 3, 1, 1 for 10, 16): seedOutsideSocket(0, 39); walls 9, 18 at
//   3, 1, 2: seedOutsideSocket(3, 0) (counterexample 2); walls 9, 16 at 3, 1, 2: seedOutsideSocket(1, 26).
// - `small(thorn: true)`: counterexample 3, fx-small with a thorn on seed 1, band 8 … 12; at the solution it reports
//   thornSnagged(0, 0, 22).
// - `fixedWall`: fx-small with wall 1's allowed list [16] (135 settings).
// - `counterexample1`: width 12, budget 6; one wall allowed 4 … 8 start 6; bed 0 modes [1] amplitude 4, bed 1 modes
//   [1, 2] start 1 amplitude 4; seeds (2: 62 … 64), (10: 62 … 64); every setting refuted, so `certifiedImpossible`.
//
// Levels are built with agent B's initializers `StandingWaveGardenLevel(id:width:walls:beds:seeds:thorns:budget:
// certifiedImpossible:)` (version defaulted to 1), `Wall(position:allowedPositions:)`,
// `Bed(mode:allowedModes:amplitude:)`, `Seed(position:lo:hi:)`, `Thorn(seed:lo:hi:)` and
// `GardenSetting(walls:modes:)`; only `GardenPlayFixture` builds levels. Explicit types, plain loops, data-driven
// script.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import StandingWaveGardenCore

/// The fixture levels of the play tests (file header).
private enum GardenPlayFixture {
    typealias Level = StandingWaveGardenLevel

    /// `r03-g10-fx-small` with the given id, budget, start walls and modes and wall 1's allowed list; with
    /// counterexample 3's thorn when `thorn`.
    static func small(id: String = "r03-g10-fx-small", budget: Int = 6, walls: [Int] = [8, 16],
                      modes: [Int] = [1, 1, 1], wall1: [Int] = [14, 15, 16, 17, 18],
                      thorn: Bool = false) throws -> Level {
        let wallList: [Level.Wall] = [
            Level.Wall(position: walls[0], allowedPositions: [6, 7, 8, 9, 10]),
            Level.Wall(position: walls[1], allowedPositions: wall1),
        ]
        let amplitudes: [Int] = [3, 2, 4]
        var beds: [Level.Bed] = []
        for index in 0..<3 {
            beds.append(Level.Bed(mode: modes[index], allowedModes: [1, 2, 3], amplitude: amplitudes[index]))
        }
        let seeds: [Level.Seed] = [
            Level.Seed(position: 1, lo: 40, hi: 44), Level.Seed(position: 11, lo: 20, hi: 24),
            Level.Seed(position: 12, lo: 28, hi: 32), Level.Seed(position: 18, lo: 50, hi: 54),
        ]
        let thorns: [Level.Thorn] = thorn ? [Level.Thorn(seed: 1, lo: 8, hi: 12)] : []
        return try Level(id: id, width: 24, walls: wallList, beds: beds, seeds: seeds, thorns: thorns, budget: budget,
                         certifiedImpossible: false)
    }

    /// fx-small with wall 1 fixed at 16.
    static func fixedWall() throws -> Level {
        try small(id: "r03-g10-play-fixed-wall", wall1: [16])
    }

    /// Counterexample 3: fx-small with the thorn on seed 1 (band 8 … 12).
    static func thorn() throws -> Level {
        try small(id: "r03-g10-play-cx-thorn", thorn: true)
    }

    /// Counterexample 1 with its impossibility certificate.
    static func counterexample1(id: String = "r03-g10-play-cx-one-mode") throws -> Level {
        let beds: [Level.Bed] = [
            Level.Bed(mode: 1, allowedModes: [1], amplitude: 4), Level.Bed(mode: 1, allowedModes: [1, 2], amplitude: 4),
        ]
        let seeds: [Level.Seed] = [Level.Seed(position: 2, lo: 62, hi: 64), Level.Seed(position: 10, lo: 62, hi: 64)]
        return try Level(id: id, width: 12, walls: [Level.Wall(position: 6, allowedPositions: [4, 5, 6, 7, 8])],
                         beds: beds, seeds: seeds, thorns: [], budget: 6, certifiedImpossible: true)
    }
}

@Suite struct StandingWaveGardenPlayTests {
    /// The SHA-256 of the fixed script's fingerprints, each followed by LF (T-R03G1001-010, FR-R03G1001-011): one
    /// value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue.
    static let pinnedScriptChain: String =
        "e26b1db35dd60f5cdde4e108b5d705cfaeb12778ed0a1ed7500e788eb5c98bd0"

    typealias Action = StandingWaveGardenAction
    typealias Play = StandingWaveGardenPlay
    typealias Outcome = StandingWaveGardenPlay.Outcome
    typealias Level = StandingWaveGardenLevel
    typealias Reason = ActionRejected.Reason
    typealias Cue = ActionRejected.Cue
    private typealias Fixture = GardenPlayFixture

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with the setting, moves, outcome and last tick.
        case state(setting: GardenSetting, moves: Int, outcome: Outcome, tick: Int)
        /// Refused with this reason and cue.
        case rejected(Reason, Cue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// A step of `control` by `direction` on `tick`.
    static func st(_ control: String, _ direction: Int, _ tick: Int) -> Action {
        .step(control: control, direction: direction, tick: tick)
    }

    /// The setting of the given wall positions and bed modes.
    static func g(_ walls: [Int], _ modes: [Int]) -> GardenSetting {
        GardenSetting(walls: walls, modes: modes)
    }

    /// The failed-commit outcome of a seed outside its socket.
    static func outside(_ seed: Int, _ height: Int) -> Outcome {
        .failedCommit(.seedOutsideSocket(seed: seed, height: height))
    }

    /// An accepted scripted action.
    static func accept(_ action: Action, _ setting: GardenSetting, _ moves: Int, _ outcome: Outcome,
                       _ tick: Int) -> ScriptStep {
        ScriptStep(action: action, expected: .state(setting: setting, moves: moves, outcome: outcome, tick: tick))
    }

    /// A refused scripted action with the cue of its reason, written out.
    static func reject(_ action: Action, _ reason: Reason, _ cue: Cue) -> ScriptStep {
        ScriptStep(action: action, expected: .rejected(reason, cue))
    }

    /// The rejection carried by `result`, or nil when it was accepted.
    static func rejection(_ result: Result<Outcome, ActionRejected>) -> ActionRejected? {
        switch result {
        case .success: nil
        case .failure(let rejection): rejection
        }
    }

    /// The fixed script on fx-small (budget 6; start walls 8, 16, modes 1, 1, 1). In order: empty undo and redo before
    /// the first tick; a failed commit on tick 0 and an equal stale tick; unknown controls; bad directions; control
    /// before direction and stale before control; walls 9, 17 and a failed commit; the mode ring 1 → 3 and the
    /// solution with undo and redo; wall 0 to its last position and the stop; wall 1 to 18 with the last move; the
    /// stop before the budget, the budget, the direction before the budget; a failed commit with the budget spent,
    /// repeated; nothing to redo; undo back to the solution; an undone restart, a restart at the start, redo cleared by
    /// a restart; a lower stale tick; the solving commit and the level-ended refusals of every action kind (ended
    /// before stale and control).
    static func script() -> [ScriptStep] {
        let start: GardenSetting = g([8, 16], [1, 1, 1])
        let solution: GardenSetting = g([9, 17], [3, 1, 2])
        var s: [ScriptStep] = []
        s.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        s.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        s.append(accept(.commit(tick: 0), start, 0, outside(0, 18), 0))
        s.append(reject(.commit(tick: 0), .staleTick, .none))
        s.append(reject(st("wall2.position", 1, 1), .unknownControl, .shakeDial))
        s.append(reject(st("bed0.colour", 1, 1), .unknownControl, .shakeDial))
        s.append(reject(st("wall-1.position", 1, 1), .unknownControl, .shakeDial))
        s.append(reject(st("wall01.position", 1, 1), .unknownControl, .shakeDial))
        s.append(reject(st("bed3.mode", -1, 1), .unknownControl, .shakeDial))
        s.append(reject(st("", 1, 1), .unknownControl, .shakeDial))
        s.append(reject(st("wall0.mode", 1, 1), .unknownControl, .shakeDial))
        s.append(reject(st("bed0.mode", 0, 1), .badDirection, .shakeDial))
        s.append(reject(st("wall0.position", 2, 1), .badDirection, .shakeDial))
        s.append(reject(st("wall9.position", 0, 1), .unknownControl, .shakeDial))
        s.append(reject(st("wall9.position", 0, 0), .staleTick, .none))
        s.append(accept(st("wall0.position", 1, 1), g([9, 16], [1, 1, 1]), 1, .open, 1))
        s.append(accept(st("wall1.position", 1, 2), g([9, 17], [1, 1, 1]), 2, .open, 2))
        s.append(accept(.commit(tick: 3), g([9, 17], [1, 1, 1]), 2, outside(0, 18), 3))
        s.append(accept(st("bed0.mode", -1, 4), g([9, 17], [3, 1, 1]), 3, .open, 4))
        s.append(accept(st("bed2.mode", 1, 5), solution, 4, .open, 5))
        s.append(accept(.undo(tick: 6), g([9, 17], [3, 1, 1]), 3, .open, 6))
        s.append(accept(.redo(tick: 7), solution, 4, .open, 7))
        s.append(accept(st("wall0.position", 1, 8), g([10, 17], [3, 1, 2]), 5, .open, 8))
        s.append(reject(st("wall0.position", 1, 9), .wallStop, .stopWall))
        s.append(accept(st("wall1.position", 1, 9), g([10, 18], [3, 1, 2]), 6, .open, 9))
        s.append(reject(st("wall1.position", 1, 10), .wallStop, .stopWall))
        s.append(reject(st("wall1.position", -1, 10), .budgetExhausted, .flashBudget))
        s.append(reject(st("bed1.mode", 1, 10), .budgetExhausted, .flashBudget))
        s.append(reject(st("bed0.mode", 2, 10), .badDirection, .shakeDial))
        s.append(accept(.commit(tick: 10), g([10, 18], [3, 1, 2]), 6, outside(0, 39), 10))
        s.append(accept(.commit(tick: 11), g([10, 18], [3, 1, 2]), 6, outside(0, 39), 11))
        s.append(reject(.redo(tick: 12), .nothingToRedo, .none))
        s.append(accept(.undo(tick: 12), g([10, 17], [3, 1, 2]), 5, .open, 12))
        s.append(accept(.undo(tick: 13), solution, 4, .open, 13))
        s.append(accept(.restart(tick: 14), start, 0, .open, 14))
        s.append(accept(.undo(tick: 15), solution, 4, .open, 15))
        s.append(accept(.redo(tick: 16), start, 0, .open, 16))
        s.append(accept(.restart(tick: 17), start, 0, .open, 17))
        s.append(reject(.redo(tick: 18), .nothingToRedo, .none))
        s.append(accept(.undo(tick: 18), start, 0, .open, 18))
        s.append(accept(.undo(tick: 19), solution, 4, .open, 19))
        s.append(reject(.commit(tick: 19), .staleTick, .none))
        s.append(accept(.commit(tick: 20), solution, 4, .solved, 20))
        s.append(reject(st("wall0.position", 1, 21), .levelEnded, .none))
        s.append(reject(.undo(tick: 21), .levelEnded, .none))
        s.append(reject(.redo(tick: 21), .levelEnded, .none))
        s.append(reject(.restart(tick: 21), .levelEnded, .none))
        s.append(reject(.commit(tick: 21), .levelEnded, .none))
        s.append(reject(st("wall9.position", 0, 0), .levelEnded, .none))
        return s
    }

    /// The second part of the fixed script, on counterexample 1 (certified impossible; start wall 6, modes 1, 1): a
    /// negative first tick, the one-entry mode list both ways, wall 1 and bed 2 unknown, wall 0 down to its first
    /// position on tick 0 and the stop there, bed 1's mode ring 1 → 2 → 1, the impossible commit and the level-ended
    /// refusals.
    static func impossibleScript() -> [ScriptStep] {
        var s: [ScriptStep] = []
        s.append(reject(.commit(tick: -1), .staleTick, .none))
        s.append(reject(st("bed0.mode", 1, 0), .fixedDial, .lockDial))
        s.append(reject(st("bed0.mode", -1, 0), .fixedDial, .lockDial))
        s.append(reject(st("wall1.position", 1, 0), .unknownControl, .shakeDial))
        s.append(reject(st("bed2.mode", 1, 0), .unknownControl, .shakeDial))
        s.append(accept(st("wall0.position", -1, 0), g([5], [1, 1]), 1, .open, 0))
        s.append(accept(st("wall0.position", -1, 1), g([4], [1, 1]), 2, .open, 1))
        s.append(reject(st("wall0.position", -1, 2), .wallStop, .stopWall))
        s.append(accept(st("bed1.mode", 1, 2), g([4], [1, 2]), 3, .open, 2))
        s.append(accept(st("bed1.mode", 1, 3), g([4], [1, 1]), 4, .open, 3))
        s.append(accept(.commit(tick: 4), g([4], [1, 1]), 4, .impossible, 4))
        s.append(reject(st("wall0.position", 1, 5), .levelEnded, .none))
        s.append(reject(.undo(tick: 5), .levelEnded, .none))
        s.append(reject(.redo(tick: 5), .levelEnded, .none))
        s.append(reject(.restart(tick: 5), .levelEnded, .none))
        s.append(reject(.commit(tick: 5), .levelEnded, .none))
        return s
    }

    /// The third part of the fixed script, on the garden with wall 1 fixed at 16: the one-entry wall list both ways
    /// (also after an accepted step), direction before lock, wall 2 unknown, an undo and a failed commit.
    static func fixedWallScript() -> [ScriptStep] {
        let start: GardenSetting = g([8, 16], [1, 1, 1])
        var s: [ScriptStep] = []
        s.append(reject(st("wall1.position", 1, 0), .fixedDial, .lockDial))
        s.append(reject(st("wall1.position", -1, 0), .fixedDial, .lockDial))
        s.append(reject(st("wall1.position", 2, 0), .badDirection, .shakeDial))
        s.append(reject(st("wall2.position", 1, 0), .unknownControl, .shakeDial))
        s.append(accept(st("wall0.position", 1, 0), g([9, 16], [1, 1, 1]), 1, .open, 0))
        s.append(reject(st("wall1.position", -1, 1), .fixedDial, .lockDial))
        s.append(accept(.undo(tick: 1), start, 0, .open, 1))
        s.append(accept(.commit(tick: 2), start, 0, outside(0, 18), 2))
        return s
    }

    /// The three parts of the fixed script with their levels, in order.
    static func parts() throws -> [([ScriptStep], Level)] {
        [(script(), try Fixture.small()), (impossibleScript(), try Fixture.counterexample1()),
         (fixedWallScript(), try Fixture.fixedWall())]
    }

    /// Runs `script` on a fresh play of `level`, checking every expectation; returns the fingerprint after each
    /// action and adds every refusal's reason to `reasons`.
    static func run(_ script: [ScriptStep], on level: Level, label: String, reasons: inout Set<Reason>) -> [String] {
        var play: Play = Play(level: level)
        var prints: [String] = []
        for index in 0..<script.count {
            let step: ScriptStep = script[index]
            let before: Play = play
            let beforePrint: String = play.fingerprint
            let result: Result<Outcome, ActionRejected> = play.apply(step.action)
            switch step.expected {
            case .state(let setting, let moves, let outcome, let tick):
                let accepted: Outcome? = try? result.get()
                #expect(accepted == play.outcome, "\(label) action \(index)")
                #expect(play.setting == setting, "\(label) action \(index)")
                #expect(play.moves == moves, "\(label) action \(index)")
                #expect(play.outcome == outcome, "\(label) action \(index)")
                #expect(play.tick == tick, "\(label) action \(index)")
            case .rejected(let reason, let cue):
                let refused: ActionRejected? = Self.rejection(result)
                #expect(refused?.reason == reason, "\(label) action \(index)")
                #expect(refused?.cue == cue, "\(label) action \(index)")
                #expect(result == .failure(ActionRejected(reason: reason)), "\(label) action \(index)")
                #expect(Cue(reason: reason) == cue, "\(label) action \(index)")
                #expect(play == before, "\(label) action \(index)")
                #expect(play.fingerprint == beforePrint, "\(label) action \(index)")
                reasons.insert(reason)
            }
            prints.append(play.fingerprint)
        }
        #expect(play.level == level)
        return prints
    }

    @Test func fixtureJudgementsAreAsTheTestsAssume() throws {
        let small: Level = try Fixture.small()
        let shared: Level = try GardenFixtures.fxSmall()
        #expect(small == shared)
        #expect(small.fingerprint == shared.fingerprint)
        #expect(small.startSetting == Self.g([8, 16], [1, 1, 1]))
        #expect(small.settingCount == 675)
        let cases: [(GardenSetting, GardenJudgement)] = [
            (Self.g([8, 16], [1, 1, 1]), .seedOutsideSocket(seed: 0, height: 18)),
            (Self.g([9, 16], [1, 1, 1]), .seedOutsideSocket(seed: 0, height: 18)),
            (Self.g([9, 17], [1, 1, 1]), .seedOutsideSocket(seed: 0, height: 18)),
            (Self.g([10, 18], [3, 1, 2]), .seedOutsideSocket(seed: 0, height: 39)),
            (Self.g([10, 17], [3, 1, 2]), .seedOutsideSocket(seed: 0, height: 39)),
            (Self.g([10, 16], [3, 1, 1]), .seedOutsideSocket(seed: 0, height: 39)),
            (Self.g([9, 18], [3, 1, 2]), .seedOutsideSocket(seed: 3, height: 0)),
            (Self.g([9, 16], [3, 1, 2]), .seedOutsideSocket(seed: 1, height: 26)),
            (Self.g([9, 17], [3, 1, 2]), .solved),
        ]
        for item in cases {
            #expect(StandingWaveGardenField.judge(small, item.0) == item.1, "\(item.0.line)")
        }
        let thorn: Level = try Fixture.thorn()
        #expect(StandingWaveGardenField.judge(thorn, Self.g([9, 17], [3, 1, 2]))
                == .thornSnagged(thorn: 0, low: 0, high: 22))
        let fixedWall: Level = try Fixture.fixedWall()
        #expect(fixedWall.settingCount == 135)
        let cx1: Level = try Fixture.counterexample1()
        #expect(cx1.certifiedImpossible)
        #expect(cx1.settingCount == 10)
        for wall in [4, 5, 6, 7, 8] {
            for mode in [1, 2] {
                let board: GardenSetting = Self.g([wall], [1, mode])
                #expect(StandingWaveGardenField.judge(cx1, board) == .impossible, "\(board.line)")
            }
        }
    }

    @Test func startState() throws {
        let level: Level = try Fixture.small(id: "r03-g10-play-start")
        let play: Play = Play(level: level)
        #expect(play.level == level)
        #expect(play.setting == level.startSetting)
        #expect(play.setting == Self.g([8, 16], [1, 1, 1]))
        #expect(play.moves == 0)
        #expect(play.tick == nil)
        #expect(play.outcome == .open)
        #expect(!play.outcome.hasEnded)
        #expect(!play.canUndo)
        #expect(!play.canRedo)
        #expect(play.fingerprint.count == 64)
        // A negative first tick is stale; tick 0 is accepted as the first tick and then stale.
        var copy: Play = play
        #expect(copy.apply(.commit(tick: -1)) == .failure(ActionRejected(reason: .staleTick)))
        #expect(copy == play)
        #expect(copy.apply(.restart(tick: 0)) == .success(.open))
        #expect(copy.tick == 0)
        #expect(copy.canUndo)
        #expect(copy.fingerprint == play.fingerprint)
        #expect(copy.apply(.restart(tick: 0)) == .failure(ActionRejected(reason: .staleTick)))
    }

    @Test func fixedScriptGivesExactStatesAndRejections() throws {
        let parts: [([ScriptStep], Level)] = try Self.parts()
        #expect(parts[0].0.count == 49)
        #expect(parts[1].0.count == 16)
        #expect(parts[2].0.count == 8)
        var reasons: Set<Reason> = []
        var total: Int = 0
        var rejections: Int = 0
        for index in 0..<parts.count {
            let prints: [String] = Self.run(parts[index].0, on: parts[index].1, label: "part \(index)",
                                            reasons: &reasons)
            #expect(prints.count == parts[index].0.count)
            total += parts[index].0.count
            for step in parts[index].0 {
                if case .rejected = step.expected { rejections += 1 }
            }
        }
        #expect(total == 73)
        #expect(total >= 40)
        #expect(rejections == 44)
        #expect(reasons == Set(Reason.allCases))
    }

    @Test func fixedScriptReplaysToTheSameFingerprints() throws {
        var prints: [String] = []
        var total: Int = 0
        for part in try Self.parts() {
            var first: Play = Play(level: part.1)
            var second: Play = Play(level: part.1)
            for step in part.0 {
                let a: Result<Outcome, ActionRejected> = first.apply(step.action)
                let b: Result<Outcome, ActionRejected> = second.apply(step.action)
                #expect(a == b)
                let fa: String = first.fingerprint
                #expect(fa == second.fingerprint)
                prints.append(fa)
            }
            #expect(first == second)
            total += part.0.count
        }
        #expect(prints.count == total)
        #expect(total == 73)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        if Self.pinnedScriptChain == "RECORD" {
            print("StandingWaveGardenPlayTests script chain: \(digest)")
            Issue.record("script chain not pinned yet: \(digest)")
        } else {
            #expect(digest == Self.pinnedScriptChain, "the replay's fingerprints are those of every platform")
        }
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1ModeAtTheLastValueStepsToTheFirstForOneMove() throws {
        let level: Level = try Fixture.small(id: "r03-g10-play-mode-last", modes: [3, 1, 3])
        var play: Play = Play(level: level)
        #expect(play.setting.modes == [3, 1, 3])
        #expect(level.beds[0].allowedModes.last == 3)
        let result: Result<Outcome, ActionRejected> = play.apply(Self.st("bed0.mode", 1, 1))
        #expect(result == .success(.open))
        #expect(play.setting.modes[0] == 1)
        #expect(play.setting == Self.g([8, 16], [1, 1, 3]))
        #expect(play.moves == 1)
        #expect(play.outcome == .open)
        // The same on the last bed.
        #expect(play.apply(Self.st("bed2.mode", 1, 2)) == .success(.open))
        #expect(play.setting == Self.g([8, 16], [1, 1, 1]))
        #expect(play.moves == 2)
    }

    @Test func us2AS2WallAtTheLastPositionIsRefusedWithAStopCue() throws {
        let cases: [([Int], String)] = [([10, 16], "wall0.position"), ([8, 18], "wall1.position")]
        for item in cases {
            var play: Play = Play(level: try Fixture.small(id: "r03-g10-play-wall-last", walls: item.0))
            let before: Play = play
            let beforePrint: String = play.fingerprint
            let result: Result<Outcome, ActionRejected> = play.apply(Self.st(item.1, 1, 1))
            #expect(result == .failure(ActionRejected(reason: .wallStop)), "\(item.1)")
            #expect(Self.rejection(result)?.cue == .stopWall, "\(item.1)")
            #expect(play == before, "\(item.1)")
            #expect(play.fingerprint == beforePrint, "\(item.1)")
            // The other way is accepted.
            #expect(play.apply(Self.st(item.1, -1, 1)) == .success(.open), "\(item.1)")
            #expect(play.moves == 1, "\(item.1)")
        }
    }

    @Test func us2AS3OneEntryModeListIsRefusedWithALockCue() throws {
        var single: Play = Play(level: try Fixture.counterexample1())
        var wall: Play = Play(level: try Fixture.fixedWall())
        let singleBefore: Play = single
        let wallBefore: Play = wall
        var tick: Int = 1
        for direction in [1, -1] {
            let a: Result<Outcome, ActionRejected> = single.apply(Self.st("bed0.mode", direction, tick))
            #expect(a == .failure(ActionRejected(reason: .fixedDial)))
            #expect(Self.rejection(a)?.cue == .lockDial)
            #expect(single == singleBefore)
            #expect(single.fingerprint == singleBefore.fingerprint)
            // A one-entry wall list is locked the same way.
            let b: Result<Outcome, ActionRejected> = wall.apply(Self.st("wall1.position", direction, tick))
            #expect(b == .failure(ActionRejected(reason: .fixedDial)))
            #expect(Self.rejection(b)?.cue == .lockDial)
            #expect(wall == wallBefore)
            #expect(wall.fingerprint == wallBefore.fingerprint)
            tick += 1
        }
    }

    @Test func us2AS4BudgetSpentRefusesEveryDialAndUndoStillWorks() throws {
        let level: Level = try Fixture.small()
        #expect(level.budget == 6)
        var play: Play = Play(level: level)
        var prints: [String] = [play.fingerprint]
        for tick in 1...6 {
            #expect(play.apply(Self.st("bed1.mode", 1, tick)) == .success(.open))
            prints.append(play.fingerprint)
        }
        #expect(play.moves == 6)
        #expect(play.setting == Self.g([8, 16], [1, 1, 1]))
        #expect(play.fingerprint != prints[0])
        let before: Play = play
        let controls: [String] = ["bed0.mode", "wall0.position", "bed1.mode", "wall1.position", "bed2.mode"]
        for control in controls {
            for direction in [1, -1] {
                let over: Result<Outcome, ActionRejected> = play.apply(Self.st(control, direction, 7))
                #expect(over == .failure(ActionRejected(reason: .budgetExhausted)), "\(control) \(direction)")
                #expect(Self.rejection(over)?.cue == .flashBudget, "\(control) \(direction)")
                #expect(play == before, "\(control) \(direction)")
            }
        }
        #expect(play.apply(.undo(tick: 7)) == .success(.open))
        #expect(play.moves == 5)
        #expect(play.fingerprint == prints[5])
        #expect(play.apply(.redo(tick: 8)) == .success(.open))
        #expect(play.moves == 6)
        #expect(play.fingerprint == prints[6])
    }

    @Test func us4AS1ThreeUndosReachTheStartAndRedoReplays() throws {
        var play: Play = Play(level: try Fixture.small())
        let start: String = play.fingerprint
        let steps: [Action] = [Self.st("wall0.position", 1, 1), Self.st("wall1.position", 1, 2),
                               Self.st("bed0.mode", -1, 3)]
        var prints: [String] = []
        for action in steps {
            #expect(play.apply(action) == .success(.open), "\(action)")
            prints.append(play.fingerprint)
        }
        #expect(play.setting == Self.g([9, 17], [3, 1, 1]))
        #expect(play.moves == 3)
        for tick in 4...6 {
            #expect(play.apply(.undo(tick: tick)) == .success(.open))
        }
        #expect(play.fingerprint == start)
        #expect(play.moves == 0)
        #expect(!play.canUndo)
        for index in 0..<3 {
            #expect(play.apply(.redo(tick: 7 + index)) == .success(.open))
            #expect(play.fingerprint == prints[index], "redo \(index)")
        }
        #expect(play.moves == 3)
        #expect(!play.canRedo)
    }

    @Test func us4AS2StepAfterASolvedCommitIsLevelEnded() throws {
        var play: Play = Play(level: try Fixture.small())
        for action in Self.witness(from: 1) { _ = play.apply(action) }
        #expect(play.setting == Self.g([9, 17], [3, 1, 2]))
        #expect(play.apply(.commit(tick: 5)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        let solved: Play = play
        let later: [Action] = [
            Self.st("wall0.position", 1, 6), Self.st("bed1.mode", -1, 6), .undo(tick: 6), .redo(tick: 6),
            .restart(tick: 6), .commit(tick: 6),
        ]
        for action in later {
            let ended: Result<Outcome, ActionRejected> = play.apply(action)
            #expect(ended == .failure(ActionRejected(reason: .levelEnded)), "\(action)")
            #expect(Self.rejection(ended)?.cue == Cue.none, "\(action)")
            #expect(play == solved, "\(action)")
        }
    }

    /// The fx-small witness (wall 0 +1, wall 1 +1, bed 0 mode −1, bed 2 mode +1) on ticks `from` … `from + 3`.
    static func witness(from tick: Int) -> [Action] {
        [Self.st("wall0.position", 1, tick), Self.st("wall1.position", 1, tick + 1), Self.st("bed0.mode", -1, tick + 2),
         Self.st("bed2.mode", 1, tick + 3)]
    }

    // MARK: Commit outcomes and costs

    @Test func failedCommitLeavesSettingMovesAndHistoryAndPlayOpen() throws {
        var play: Play = Play(level: try Fixture.small())
        let start: String = play.fingerprint
        _ = play.apply(Self.st("wall0.position", 1, 1))
        let first: String = play.fingerprint
        _ = play.apply(Self.st("wall1.position", 1, 2))
        let second: String = play.fingerprint
        _ = play.apply(.undo(tick: 3))
        let committed: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 4))
        #expect(committed == .success(Self.outside(0, 18)))
        #expect(play.setting == Self.g([9, 16], [1, 1, 1]))
        #expect(play.moves == 1)
        #expect(!play.outcome.hasEnded)
        #expect(play.tick == 4)
        #expect(play.fingerprint != first)
        #expect(play.canUndo)
        #expect(play.canRedo)
        // The redo list survived the commit.
        #expect(play.apply(.redo(tick: 5)) == .success(.open))
        #expect(play.fingerprint == second)
        // The undo list holds exactly the two steps: the commit recorded nothing.
        _ = play.apply(.undo(tick: 6))
        #expect(play.fingerprint == first)
        _ = play.apply(.undo(tick: 7))
        #expect(play.fingerprint == start)
        #expect(play.apply(.undo(tick: 8)) == .failure(ActionRejected(reason: .nothingToUndo)))
        // A dial step after a failed commit is accepted and returns the outcome to open.
        #expect(play.apply(.commit(tick: 9)) == .success(Self.outside(0, 18)))
        #expect(play.apply(Self.st("bed1.mode", 1, 10)) == .success(.open))
        #expect(play.moves == 1)
    }

    @Test func commitOutcomesAndMoveCosts() throws {
        let level: Level = try Fixture.small(id: "r03-g10-play-commit", budget: 4)
        var play: Play = Play(level: level)
        // Commit, undo, redo and restart are free.
        let free: [Action] = [.commit(tick: 1), .undo(tick: 2), .redo(tick: 3), .restart(tick: 4)]
        for action in free {
            _ = play.apply(action)
            #expect(play.moves == 0, "\(action) is free")
        }
        // A repeated commit without a change returns the same judgement and fingerprint.
        let once: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 5))
        let printOnce: String = play.fingerprint
        let twice: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 6))
        #expect(once == .success(Self.outside(0, 18)))
        #expect(twice == once)
        #expect(play.fingerprint == printOnce)
        #expect(play.tick == 6)
        // Every dial step costs exactly 1 move; the witness spends the whole budget and still solves.
        var spent: Int = 0
        for action in Self.witness(from: 7) {
            _ = play.apply(action)
            spent += 1
            #expect(play.moves == spent, "\(action)")
        }
        #expect(play.moves == level.budget)
        #expect(play.apply(.commit(tick: 11)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        #expect(play.moves == 4)

        // A failed commit with the budget spent keeps play open.
        var tight: Play = Play(level: try Fixture.small(id: "r03-g10-play-tight", budget: 1))
        _ = tight.apply(Self.st("wall0.position", 1, 1))
        #expect(tight.apply(.commit(tick: 2)) == .success(Self.outside(0, 18)))
        #expect(!tight.outcome.hasEnded)
        #expect(tight.apply(Self.st("wall1.position", 1, 3)) == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(tight.apply(.undo(tick: 3)) == .success(.open))
        #expect(tight.moves == 0)
    }

    @Test func certifiedImpossibleLevelReportsImpossible() throws {
        let level: Level = try Fixture.counterexample1()
        #expect(level.certifiedImpossible)
        for wall in [4, 5, 6, 7, 8] {
            for mode in [1, 2] {
                var play: Play = Play(level: level)
                var tick: Int = 0
                let direction: Int = wall < 6 ? -1 : 1
                let steps: Int = wall < 6 ? 6 - wall : wall - 6
                for _ in 0..<steps {
                    _ = play.apply(Self.st("wall0.position", direction, tick))
                    tick += 1
                }
                if mode == 2 {
                    _ = play.apply(Self.st("bed1.mode", -1, tick))
                    tick += 1
                }
                #expect(play.setting == Self.g([wall], [1, mode]))
                #expect(play.apply(.commit(tick: tick)) == .success(.impossible), "wall \(wall) mode \(mode)")
                #expect(play.outcome.hasEnded)
                #expect(play.apply(.undo(tick: tick + 1)) == .failure(ActionRejected(reason: .levelEnded)))
            }
        }
    }

    @Test func stepsOntoAWallOnASeedOrThroughAThornAreAcceptedAndJudgedAtCommit() throws {
        // Counterexample 2: wall 1 onto seed 3 (position 18) is not refused.
        var wall: Play = Play(level: try Fixture.small())
        let steps: [Action] = [Self.st("wall0.position", 1, 1), Self.st("wall1.position", 1, 2),
                               Self.st("bed0.mode", -1, 3), Self.st("bed2.mode", 1, 4)]
        for action in steps { #expect(wall.apply(action) == .success(.open), "\(action)") }
        let onSeed: Result<Outcome, ActionRejected> = wall.apply(Self.st("wall1.position", 1, 5))
        #expect(onSeed == .success(.open))
        #expect(wall.setting == Self.g([9, 18], [3, 1, 2]))
        #expect(wall.moves == 5)
        #expect(wall.apply(.commit(tick: 6)) == .success(Self.outside(3, 0)))
        #expect(!wall.outcome.hasEnded)
        #expect(wall.apply(Self.st("wall1.position", -1, 7)) == .success(.open))
        #expect(wall.apply(.commit(tick: 8)) == .success(.solved))

        // Counterexample 3: the step that makes seed 1 rise through the thorn is not refused.
        var thorn: Play = Play(level: try Fixture.thorn())
        for action in Self.witness(from: 1) { #expect(thorn.apply(action) == .success(.open), "\(action)") }
        #expect(thorn.setting == Self.g([9, 17], [3, 1, 2]))
        #expect(thorn.moves == 4)
        let committed: Result<Outcome, ActionRejected> = thorn.apply(.commit(tick: 5))
        #expect(committed == .success(.failedCommit(.thornSnagged(thorn: 0, low: 0, high: 22))))
        #expect(!thorn.outcome.hasEnded)
        #expect(thorn.apply(Self.st("bed1.mode", 1, 6)) == .success(.open))
    }

    @Test func modesWrapOverTheirListsAndWallsStop() throws {
        var play: Play = Play(level: try Fixture.small(id: "r03-g10-play-wrap", budget: 60))
        var tick: Int = 1
        let modesUp: [Int] = [2, 3, 1]
        for value in modesUp {
            #expect(play.apply(Self.st("bed0.mode", 1, tick)) == .success(.open))
            tick += 1
            #expect(play.setting.modes == [value, 1, 1])
        }
        let modesDown: [Int] = [3, 2, 1]
        for value in modesDown {
            #expect(play.apply(Self.st("bed0.mode", -1, tick)) == .success(.open))
            tick += 1
            #expect(play.setting.modes == [value, 1, 1])
        }
        #expect(play.moves == 6)
        // Wall 0 climbs to 10 and stops; then down to 6 and stops; nothing wraps and the stops cost nothing.
        for value in [9, 10] {
            #expect(play.apply(Self.st("wall0.position", 1, tick)) == .success(.open))
            tick += 1
            #expect(play.setting.walls == [value, 16])
        }
        #expect(play.apply(Self.st("wall0.position", 1, tick)) == .failure(ActionRejected(reason: .wallStop)))
        for value in [9, 8, 7, 6] {
            #expect(play.apply(Self.st("wall0.position", -1, tick)) == .success(.open))
            tick += 1
            #expect(play.setting.walls == [value, 16])
        }
        #expect(play.apply(Self.st("wall0.position", -1, tick)) == .failure(ActionRejected(reason: .wallStop)))
        #expect(play.setting == Self.g([6, 16], [1, 1, 1]))
        #expect(play.moves == 12)
    }

    // MARK: Undo, redo and restart

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        let level: Level = try Fixture.small(id: "r03-g10-play-undo", budget: 20)
        var play: Play = Play(level: level)
        let start: String = play.fingerprint
        var cases: Int = 0

        _ = play.apply(Self.st("bed0.mode", -1, 1))
        let wrapped: String = play.fingerprint
        #expect(play.setting == Self.g([8, 16], [3, 1, 1]))
        _ = play.apply(.undo(tick: 2))
        #expect(play.fingerprint == start)  // 1: undo of a mode step that wrapped (1 → 3)
        #expect(play.moves == 0)
        cases += 1
        _ = play.apply(.redo(tick: 3))
        #expect(play.fingerprint == wrapped)  // 2: redo of the wrapping step
        cases += 1
        _ = play.apply(Self.st("wall0.position", 1, 4))
        let a: String = play.fingerprint
        _ = play.apply(Self.st("wall0.position", 1, 5))
        let b: String = play.fingerprint
        #expect(play.setting == Self.g([10, 16], [3, 1, 1]))
        #expect(play.apply(Self.st("wall0.position", 1, 6)) == .failure(ActionRejected(reason: .wallStop)))
        #expect(play.fingerprint == b)  // 3: a wall stop changes nothing
        cases += 1
        _ = play.apply(.undo(tick: 7))
        #expect(play.fingerprint == a)  // 4: undo of a wall step
        #expect(play.moves == 2)
        cases += 1
        _ = play.apply(.redo(tick: 8))
        #expect(play.fingerprint == b)  // 5: redo of the wall step
        cases += 1
        _ = play.apply(.commit(tick: 9))
        #expect(play.outcome == Self.outside(0, 39))
        #expect(play.fingerprint != b)
        _ = play.apply(.undo(tick: 10))
        #expect(play.fingerprint == a)  // 6: undo after a failed commit undoes the last step
        #expect(play.outcome == .open)
        cases += 1
        _ = play.apply(.redo(tick: 11))
        #expect(play.fingerprint == b)  // 7: redo returns the step with the outcome open
        cases += 1
        _ = play.apply(.restart(tick: 12))
        #expect(play.fingerprint == start)  // 8: restart restores the start
        cases += 1
        _ = play.apply(.undo(tick: 13))
        #expect(play.fingerprint == b)  // 9: an undone restart returns
        #expect(play.moves == 3)
        cases += 1
        _ = play.apply(.redo(tick: 14))
        #expect(play.fingerprint == start)  // 10: redo of a restart
        cases += 1
        #expect(play.apply(.restart(tick: 15)) == .success(.open))
        #expect(play.fingerprint == start)  // 11: a restart at the start is accepted
        cases += 1
        _ = play.apply(.undo(tick: 16))
        #expect(play.fingerprint == start)  // 12: undo of the restart at the start
        cases += 1
        _ = play.apply(.redo(tick: 17))
        _ = play.apply(.undo(tick: 18))
        _ = play.apply(.undo(tick: 19))
        #expect(play.fingerprint == b)
        _ = play.apply(Self.st("bed2.mode", 1, 20))
        #expect(play.apply(.redo(tick: 21)) == .failure(ActionRejected(reason: .nothingToRedo)))  // 13: by a step
        cases += 1
        _ = play.apply(.undo(tick: 22))
        #expect(play.fingerprint == b)  // 14: undo of the step that cleared redo
        cases += 1
        _ = play.apply(.undo(tick: 23))
        #expect(play.fingerprint == a)
        _ = play.apply(.restart(tick: 24))
        #expect(play.apply(.redo(tick: 25)) == .failure(ActionRejected(reason: .nothingToRedo)))  // 15: by a restart
        #expect(play.fingerprint == start)
        cases += 1
        _ = play.apply(.undo(tick: 26))
        #expect(play.fingerprint == a)
        _ = play.apply(.undo(tick: 27))
        #expect(play.fingerprint == wrapped)
        _ = play.apply(.undo(tick: 28))
        #expect(play.fingerprint == start)  // 16: undo all the way to the start
        #expect(play.apply(.undo(tick: 29)) == .failure(ActionRejected(reason: .nothingToUndo)))
        #expect(play.fingerprint == start)
        cases += 1
        #expect(cases >= 10)
        #expect(cases == 16)
        #expect(play.level == level)
    }

    @Test func sameActionsOnDifferentTicksGiveTheSameFingerprints() throws {
        let level: Level = try Fixture.small(id: "r03-g10-play-tick")
        let actions: [Action] = [
            Self.st("wall0.position", 1, 0), .commit(tick: 0), Self.st("bed0.mode", -1, 0), .undo(tick: 0),
            .redo(tick: 0), .restart(tick: 0), .undo(tick: 0), Self.st("bed2.mode", 1, 0), .commit(tick: 0),
        ]
        let early: [Int] = [0, 1, 2, 3, 4, 5, 6, 7, 8]
        let late: [Int] = [17, 90, 91, 400, 1_000, 1_001, 5_555, 70_000, 1_000_000]
        var first: Play = Play(level: level)
        var second: Play = Play(level: level)
        for index in 0..<actions.count {
            let a: Result<Outcome, ActionRejected> = first.apply(Self.retimed(actions[index], early[index]))
            let b: Result<Outcome, ActionRejected> = second.apply(Self.retimed(actions[index], late[index]))
            #expect(Self.rejection(a) == nil, "action \(index)")
            #expect(a == b, "action \(index)")
            #expect(first.tick != second.tick, "action \(index)")
            #expect(first.fingerprint == second.fingerprint, "action \(index)")
        }
        #expect(first.setting == second.setting)
        #expect(first.setting == Self.g([9, 16], [3, 1, 2]))
        #expect(first.outcome == Self.outside(1, 26))
        // Setting, moves and outcome each change the fingerprint.
        var play: Play = Play(level: level)
        var seen: Set<String> = [play.fingerprint]
        _ = play.apply(.commit(tick: 0))
        seen.insert(play.fingerprint)
        for action in Self.witness(from: 1) {
            _ = play.apply(action)
            seen.insert(play.fingerprint)
        }
        _ = play.apply(.commit(tick: 5))
        seen.insert(play.fingerprint)
        #expect(play.outcome == .solved)
        #expect(seen.count == 7)
        // Another level at the same setting has another fingerprint.
        let other: Play = Play(level: try Fixture.small(id: "r03-g10-play-other"))
        #expect(other.fingerprint != Play(level: level).fingerprint)
    }

    /// `action` with its tick replaced by `tick`.
    static func retimed(_ action: Action, _ tick: Int) -> Action {
        switch action {
        case .step(let control, let direction, _): .step(control: control, direction: direction, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }

    @Test func outcomeTextsAndEndings() {
        let outcomes: [Outcome] = [
            .open, .solved, .impossible, Self.outside(0, 18), Self.outside(3, 0), Self.outside(2, -12),
            .failedCommit(.thornSnagged(thorn: 0, low: 0, high: 22)),
            .failedCommit(.thornSnagged(thorn: 1, low: -40, high: 0)),
        ]
        let texts: [String] = [
            "open", "solved", "impossible", "failedCommit seedOutsideSocket:0,18", "failedCommit seedOutsideSocket:3,0",
            "failedCommit seedOutsideSocket:2,-12", "failedCommit thornSnagged:0,0,22",
            "failedCommit thornSnagged:1,-40,0",
        ]
        let ended: [Bool] = [false, true, true, false, false, false, false, false]
        for index in 0..<outcomes.count {
            #expect(outcomes[index].canonicalText == texts[index])
            #expect(outcomes[index].hasEnded == ended[index])
        }
    }

    @Test func controlIDsTicksAndCues() throws {
        let actions: [Action] = [
            Self.st("wall0.position", 1, 3), Self.st("bed9.colour", -1, 4), .undo(tick: 5), .redo(tick: 6),
            .restart(tick: 7), .commit(tick: 8),
        ]
        let controls: [String] = ["wall0.position", "bed9.colour", "undo", "redo", "restart", "commit"]
        let ticks: [Int] = [3, 4, 5, 6, 7, 8]
        for index in 0..<actions.count {
            #expect(actions[index].controlID == controls[index])
            #expect(actions[index].tick == ticks[index])
        }
        let reasons: [Reason] = [
            .levelEnded, .staleTick, .unknownControl, .badDirection, .fixedDial, .wallStop, .budgetExhausted,
            .nothingToUndo, .nothingToRedo,
        ]
        #expect(Reason.allCases == reasons)
        let cues: [Cue] = [.none, .none, .shakeDial, .shakeDial, .lockDial, .stopWall, .flashBudget, .none, .none]
        for index in 0..<reasons.count {
            #expect(Cue(reason: reasons[index]) == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).cue == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).reason == reasons[index])
        }
        // The control ids the play accepts are exactly the contract's, matching GardenDial.controlID.
        let level: Level = try Fixture.small(id: "r03-g10-play-ids")
        let accepted: [String] = ["bed0.mode", "wall0.position", "bed1.mode", "wall1.position", "bed2.mode"]
        for control in accepted {
            let dial: GardenDial? = Play.dial(control, level: level)
            #expect(dial?.controlID == control, "\(control)")
        }
        let refused: [String] = [
            "wall2.position", "bed3.mode", "wall0.mode", "bed0.position", "Wall0.position", "wall0.position ",
            " bed0.mode", "wall+0.position", "wall0position", "wall.position", "bed00.mode", "bed-0.mode", "undo", "",
        ]
        for control in refused {
            #expect(Play.dial(control, level: level) == nil, "\(control)")
        }
        // Codable round trip of every action kind.
        for action in actions {
            let data: Data = try JSONEncoder().encode(action)
            #expect(try JSONDecoder().decode(Action.self, from: data) == action)
        }
    }
}
