// BesselFountainPlayTests — feature R03-G07-01 T-R03G0701-010 (agent C) (FR-R03G0701-006, 008, 009, 011; User
// Stories 2, 3 and 4; SC-R03G0701-003, 005; clarifications 1, 2, 3 and 4; spec §Invalid action, edge cases "Mode
// wrap", "Level bounds", "Pump", "Stale actions", "After a blocked commit" and "Ended level";
// contracts/bessel-fountain-core.md). The play of a Bessel Fountain level: a fixed script of 55 actions gives exactly
// the expected states and rejections (all 11 rejection reasons, each with the cue of spec §Invalid action, and every
// rejection leaves the state and its fingerprint unchanged; slots −1 and 4 are `unknownControl`, as is a control that
// is not the action's canonical id); the validation order (ended, stale, control, slot, kind, direction, budget, level
// limit, pump); the single step rule `stepped` (mode wrap both ways, a two-mode list, ±L, the pump counting fixed
// slots, a lowering step never refused by the pump); US2 AS1–AS4 and US3 AS1–AS2 exactly as written; a commit gives
// solved, blocked(.crownUnmet), blocked(.lidContact), failed(.noMovesLeft) and, on a certifiedImpossible level,
// failed(.impossible); a step costs 1 move, the others none; a step that raises the fountain leaves the status
// `playing`; a step after a blocked commit returns to `playing`; undo, redo and restart restore exact fingerprints
// (13 cases: undo of a wrapping mode step, undo from failed and from solved, an undone restart, redo cleared by a new
// step and by a restart); the fingerprint ignores the last tick only. The SHA-256 of the script's state fingerprints,
// each followed by LF, is pinned (FR-R03G0701-011 replay).
//
// Pinning rule (tasks.md, Fixtures): a pinned value "RECORD" prints the computed value and records an issue; the lead
// pins the value after two host runs agree.
//
// Fixture levels (`FountainPlayFixture`), built from the contract only; every judgement below was checked by an
// independent enumeration (2026-12-06), and `fixtureJudgementsAreAsTheTestsAssume` repeats it with plain integer
// arithmetic on the pinned table rows (`FountainPlayRecompute`).
// - `small`: the spec's certified fixture `r03-g07-fx-small` (R 8, L 2, pump 3, budget 6; slot 0 full 1, 2, 3 at
//   (1, 0); slot 1 amplitude 2 at 0; crowns (0, −128 … 128), (3, −640 … −384), (6, 512 … 768); lid (1 … 2, 256)).
//   63 settings; only slot 0 (3, +1) with slot 1 (2, −1) rises; the start is crownUnmet(ring: 3).
// - `counterexample1` (R 8, L 2, pump 2; one full slot 1, 2 at (1, 0); crown (0, 896 … 1,152); lid (2 … 3, 640)):
//   level +1 is lidContact(lid: 0, ring: 2); only (2, +1) rises.
// - `counterexample2` (R 8, L 2, pump 2; amplitude slots mode 1 and mode 3 at 0; crowns (0, 1,920 … 2,176),
//   (4, −128 … 128); certifiedImpossible): none of the 13 settings rises.
// - `counterexample3` (R 12, L 3, pump 3; slot 0 full 2, 3, 4 at (2, 0); slot 1 amplitude 1 at 0; crowns
//   (0, 2,944 … 3,200), (6, −128 … 128)): slot 1 at 3 is crownUnmet(ring: 6); only (3, +2), (1, +1) rises.
// - `script` (R 8, L 2, pump 4, budget 8): fx-small's slots plus slot 2 fixed mode 4 at level 1 (it draws 1 of the
//   pump and lifts the jet by 1,024); crowns (0, 896 … 1,152), (3, −986 … −730), (6, 460 … 716); lid (1 … 2, 800).
//   63 settings; only slot 0 (3, +1) with slot 1 (2, −1) rises (heights 1,024, 379, −706, −874, −69, 632, 606, 246,
//   0); the start is crownUnmet(ring: 3); any setting whose adjustable levels do not cancel is crownUnmet(ring: 0).
// Explicit types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import BesselFountainCore

/// The fixture levels of the play and puzzle tests (see the file header of `BesselFountainPlayTests`).
enum FountainPlayFixture {
    /// A slot of the given kind, allowed modes, start mode and start level.
    static func slot(_ kind: SlotKind, _ modes: [Int], _ mode: Int, _ level: Int) -> FountainSlot {
        FountainSlot(kind: kind, modes: modes, mode: mode, level: level)
    }

    /// A crown on `ring` passed by heights `low` … `high`.
    static func crown(_ ring: Int, _ low: Int, _ high: Int) -> FountainCrown {
        FountainCrown(ring: ring, low: low, high: high)
    }

    /// A lid over rings `first` … `last` touched at `ceiling` and above.
    static func lid(_ first: Int, _ last: Int, _ ceiling: Int) -> FountainLid {
        FountainLid(first: first, last: last, ceiling: ceiling)
    }

    /// One slot's mode and level.
    static func term(_ mode: Int, _ level: Int) -> DrumTerm {
        DrumTerm(mode: mode, level: level)
    }

    /// A setting of the given terms in slot order.
    static func setting(_ terms: [DrumTerm]) -> FountainSetting {
        FountainSetting(slots: terms)
    }

    /// The spec's certified fixture `r03-g07-fx-small` with the given id, budget and impossibility flag.
    static func small(id: String = "r03-g07-fx-small", budget: Int = 6,
                      impossible: Bool = false) throws -> BesselFountainLevel {
        let slots: [FountainSlot] = [slot(.full, [1, 2, 3], 1, 0), slot(.amplitude, [2], 2, 0)]
        let crowns: [FountainCrown] = [crown(0, -128, 128), crown(3, -640, -384), crown(6, 512, 768)]
        return try BesselFountainLevel(id: id, rings: 8, limit: 2, pump: 3, slots: slots, crowns: crowns,
                                       lids: [lid(1, 2, 256)], budget: budget, certifiedImpossible: impossible)
    }

    /// Spec counterexample 1 (a passed crown is not a risen fountain).
    static func counterexample1(id: String, budget: Int = 6) throws -> BesselFountainLevel {
        try BesselFountainLevel(id: id, rings: 8, limit: 2, pump: 2, slots: [slot(.full, [1, 2], 1, 0)],
                                crowns: [crown(0, 896, 1_152)], lids: [lid(2, 3, 640)], budget: budget)
    }

    /// Spec counterexample 2 (the pump cannot raise the jet and level the waist), with its impossibility certificate.
    static func counterexample2(id: String) throws -> BesselFountainLevel {
        let slots: [FountainSlot] = [slot(.amplitude, [1], 1, 0), slot(.amplitude, [3], 3, 0)]
        return try BesselFountainLevel(id: id, rings: 8, limit: 2, pump: 2, slots: slots,
                                       crowns: [crown(0, 1_920, 2_176), crown(4, -128, 128)], lids: [], budget: 6,
                                       certifiedImpossible: true)
    }

    /// Spec counterexample 3 (the fundamental is not the tower).
    static func counterexample3(id: String, budget: Int = 10) throws -> BesselFountainLevel {
        let slots: [FountainSlot] = [slot(.full, [2, 3, 4], 2, 0), slot(.amplitude, [1], 1, 0)]
        return try BesselFountainLevel(id: id, rings: 12, limit: 3, pump: 3, slots: slots,
                                       crowns: [crown(0, 2_944, 3_200), crown(6, -128, 128)], lids: [],
                                       budget: budget)
    }

    /// The script level (file header).
    static func script(id: String = "bf-play-script", budget: Int = 8) throws -> BesselFountainLevel {
        let slots: [FountainSlot] = [
            slot(.full, [1, 2, 3], 1, 0), slot(.amplitude, [2], 2, 0), slot(.fixed, [4], 4, 1),
        ]
        let crowns: [FountainCrown] = [crown(0, 896, 1_152), crown(3, -986, -730), crown(6, 460, 716)]
        return try BesselFountainLevel(id: id, rings: 8, limit: 2, pump: 4, slots: slots, crowns: crowns,
                                       lids: [lid(1, 2, 800)], budget: budget)
    }

    /// The rising setting of fx-small (slot 0 mode 3 level +1, slot 1 level −1).
    static let smallWitness: FountainSetting = setting([term(3, 1), term(2, -1)])

    /// The heights of fx-small's rising setting, rings 0 … 8 (spec §Certified fixture).
    static let smallWitnessHeights: [Int] = [0, -160, -458, -528, -193, 343, 658, 499, 0]

    /// Every setting of `level` within its pump: each adjustable slot over its allowed modes (in list order) and
    /// levels −L … L (ascending), slot-major with the last slot fastest; fixed slots at their start. Plain loops.
    static func settings(_ level: BesselFountainLevel) -> [FountainSetting] {
        var result: [FountainSetting] = []
        var domains: [[DrumTerm]] = []
        for slot in level.slots {
            var domain: [DrumTerm] = []
            if slot.kind == .fixed {
                domain.append(term(slot.mode, slot.level))
            } else {
                for mode in slot.modes {
                    for value in -level.limit...level.limit { domain.append(term(mode, value)) }
                }
            }
            domains.append(domain)
        }
        var digits: [Int] = Array(repeating: 0, count: domains.count)
        while true {
            var terms: [DrumTerm] = []
            var pump: Int = 0
            for index in 0..<domains.count {
                let chosen: DrumTerm = domains[index][digits[index]]
                terms.append(chosen)
                pump += abs(chosen.level)
            }
            if pump <= level.pump { result.append(setting(terms)) }
            var position: Int = domains.count - 1
            while position >= 0 {
                digits[position] += 1
                if digits[position] < domains[position].count { break }
                digits[position] = 0
                position -= 1
            }
            if position < 0 { break }
        }
        return result
    }
}

/// An independent evaluation of a basin with plain integer arithmetic on the pinned table rows (no basin code).
enum FountainPlayRecompute {
    /// D₈(n, 0 … 8), modes 1 … 5 (spec §Certified fixture, the pinned table).
    static let rows8: [[Int]] = [
        [1_024, 1_001, 934, 826, 686, 522, 346, 168, 0],
        [1_024, 906, 592, 188, -172, -382, -393, -237, 0],
        [1_024, 746, 134, -340, -365, -39, 265, 262, 0],
        [1_024, 539, -248, -346, 124, 289, -52, -253, 0],
        [1_024, 309, -410, 27, 277, -168, -137, 216, 0],
    ]

    /// D₁₂(n, 0 … 12), modes 1 … 5: round(1,024 · J₀(j₀,ₙ k / 12)), half away from zero (power series, 2026-12-06).
    static let rows12: [[Int]] = [
        [1_024, 1_014, 983, 934, 866, 783, 686, 579, 464, 346, 227, 110, 0],
        [1_024, 971, 819, 592, 324, 57, -172, -333, -408, -393, -303, -162, 0],
        [1_024, 895, 557, 134, -224, -402, -365, -166, 84, 265, 301, 192, 0],
        [1_024, 791, 250, -248, -410, -211, 124, 304, 208, -52, -240, -207, 0],
        [1_024, 664, -44, -410, -190, 212, 277, -16, -250, -137, 140, 209, 0],
    ]

    /// The heights h(k) = Σ level · D_R(mode, k) of `setting` on `rings` (8 or 12), rings 0 … R.
    static func heights(rings: Int, _ setting: FountainSetting) -> [Int] {
        let rows: [[Int]] = rings == 8 ? rows8 : rows12
        var heights: [Int] = Array(repeating: 0, count: rings + 1)
        for term in setting.slots {
            for ring in 0...rings { heights[ring] += term.level * rows[term.mode - 1][ring] }
        }
        return heights
    }

    /// The one reason by brute force: the first crown (ring order) outside its window, else the first lid (lid
    /// order, then ring order) with a height at or above its ceiling; nil when the fountain rises.
    static func reason(_ level: BesselFountainLevel, _ setting: FountainSetting) -> FountainReason? {
        let values: [Int] = heights(rings: level.rings, setting)
        for crown in level.crowns {
            let height: Int = values[crown.ring]
            if height < crown.low || height > crown.high { return .crownUnmet(ring: crown.ring) }
        }
        for index in 0..<level.lids.count {
            let lid: FountainLid = level.lids[index]
            for ring in lid.first...lid.last where values[ring] >= lid.ceiling {
                return .lidContact(lid: index, ring: ring)
            }
        }
        return nil
    }
}

@Suite struct BesselFountainPlayTests {
    /// The SHA-256 of the fixed script's state fingerprints, each followed by LF (T-R03G0701-010, FR-R03G0701-011):
    /// one value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue.
    static let pinnedScriptChain: String =
        "0bffe8bfc151a33caa794056c58ec605283c1a3babeaeaab387912d7f760eff5"

    typealias Action = BesselFountainAction
    typealias Play = BesselFountainPlay
    typealias State = BesselFountainState
    typealias Level = BesselFountainLevel
    typealias Fixture = FountainPlayFixture
    typealias Recompute = FountainPlayRecompute

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with the setting, moves spent, status and last tick.
        case state(terms: [DrumTerm], moves: Int, status: FountainStatus, tick: Int)
        /// Refused with this reason and cue.
        case rejected(FountainRejectReason, FountainCue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// One slot's mode and level.
    static func t(_ mode: Int, _ level: Int) -> DrumTerm { DrumTerm(mode: mode, level: level) }

    /// A mode step of `slot` by `direction` on `tick` with its canonical control, or `control` when given.
    static func modeAt(_ slot: Int, _ direction: Int, _ tick: Int, control: String? = nil) -> Action {
        .step(slot: slot, dial: .mode, direction: direction,
              control: control ?? Action.controlID(slot: slot, dial: .mode), tick: tick)
    }

    /// A level step of `slot` by `direction` on `tick` with its canonical control, or `control` when given.
    static func levelAt(_ slot: Int, _ direction: Int, _ tick: Int, control: String? = nil) -> Action {
        .step(slot: slot, dial: .level, direction: direction,
              control: control ?? Action.controlID(slot: slot, dial: .level), tick: tick)
    }

    /// An undo on `tick` (control `undo` unless given).
    static func undoAt(_ tick: Int, control: String = "undo") -> Action { .undo(control: control, tick: tick) }

    /// A redo on `tick` (control `redo` unless given).
    static func redoAt(_ tick: Int, control: String = "redo") -> Action { .redo(control: control, tick: tick) }

    /// A restart on `tick` (control `restart` unless given).
    static func restartAt(_ tick: Int, control: String = "restart") -> Action {
        .restart(control: control, tick: tick)
    }

    /// A commit on `tick` (control `commit` unless given).
    static func commitAt(_ tick: Int, control: String = "commit") -> Action { .commit(control: control, tick: tick) }

    /// An accepted scripted action.
    static func accept(_ action: Action, _ terms: [DrumTerm], _ moves: Int, _ status: FountainStatus,
                       _ tick: Int) -> ScriptStep {
        ScriptStep(action: action, expected: .state(terms: terms, moves: moves, status: status, tick: tick))
    }

    /// A refused scripted action.
    static func reject(_ action: Action, _ reason: FountainRejectReason, _ cue: FountainCue) -> ScriptStep {
        ScriptStep(action: action, expected: .rejected(reason, cue))
    }

    /// The fixed script on the script level of budget 8 (start (1, 0), (2, 0), (4, 1)). In order: empty undo and
    /// redo; a blocked commit; fixed slot, locked mode, slots −1 and 4, non-canonical controls, bad directions; a
    /// wrapping mode step from blocked back to playing; the rising step stays playing; stale ticks and the order
    /// (kind before direction, stale before control); the solving commit and ended-level refusals; undo from solved;
    /// redo cleared by a step; ±L and the pump (counting the fixed slot); a lowering step; mode steps at a full pump;
    /// budget exhausted after kind and direction and before the level limit; failed(noMovesLeft) and its refusals;
    /// undo from failed, an undone restart, non-canonical restart and commit, and a step after a blocked commit.
    static func script() -> [ScriptStep] {
        var s: [ScriptStep] = []
        s.append(reject(undoAt(0), .nothingToUndo, .none))
        s.append(reject(redoAt(0), .nothingToRedo, .none))
        s.append(accept(commitAt(0), [t(1, 0), t(2, 0), t(4, 1)], 0, .blocked(.crownUnmet(ring: 3)), 0))
        s.append(reject(levelAt(2, 1, 1), .fixedSlot, .lockSlot))
        s.append(reject(modeAt(2, 1, 1), .fixedSlot, .lockSlot))
        s.append(reject(modeAt(1, 1, 1), .modeLocked, .lockSlot))
        s.append(reject(levelAt(-1, 1, 1), .unknownControl, .shakeSlot))
        s.append(reject(modeAt(4, 1, 1), .unknownControl, .shakeSlot))
        s.append(reject(levelAt(0, 1, 1, control: "slot.1.level"), .unknownControl, .shakeSlot))
        s.append(reject(modeAt(0, 1, 1, control: "slot.0.level"), .unknownControl, .shakeSlot))
        s.append(reject(undoAt(1, control: "redo"), .unknownControl, .shakeSlot))
        s.append(reject(levelAt(0, 0, 1), .badDirection, .shakeSlot))
        s.append(reject(modeAt(0, 2, 1), .badDirection, .shakeSlot))
        s.append(accept(modeAt(0, -1, 1), [t(3, 0), t(2, 0), t(4, 1)], 1, .playing, 1))
        s.append(accept(levelAt(0, 1, 2), [t(3, 1), t(2, 0), t(4, 1)], 2, .playing, 2))
        s.append(accept(levelAt(1, -1, 2), [t(3, 1), t(2, -1), t(4, 1)], 3, .playing, 2))
        s.append(reject(levelAt(0, 1, 1), .staleTick, .none))
        s.append(reject(modeAt(1, 0, 3), .modeLocked, .lockSlot))
        s.append(reject(levelAt(2, 5, 3), .fixedSlot, .lockSlot))
        s.append(reject(levelAt(9, 0, 1), .staleTick, .none))
        s.append(accept(commitAt(3), [t(3, 1), t(2, -1), t(4, 1)], 3, .solved, 3))
        s.append(reject(levelAt(0, 1, 4), .levelEnded, .none))
        s.append(reject(commitAt(4), .levelEnded, .none))
        s.append(reject(levelAt(-1, 0, 0), .levelEnded, .none))
        s.append(accept(undoAt(4), [t(3, 1), t(2, -1), t(4, 1)], 3, .playing, 4))
        s.append(accept(levelAt(0, 1, 5), [t(3, 2), t(2, -1), t(4, 1)], 4, .playing, 5))
        s.append(reject(redoAt(5), .nothingToRedo, .none))
        s.append(reject(levelAt(0, 1, 5), .levelLimit, .shakeSlot))
        s.append(reject(levelAt(1, -1, 5), .pumpOverrun, .flashPump))
        s.append(accept(levelAt(1, 1, 5), [t(3, 2), t(2, 0), t(4, 1)], 5, .playing, 5))
        s.append(accept(levelAt(1, 1, 6), [t(3, 2), t(2, 1), t(4, 1)], 6, .playing, 6))
        s.append(reject(levelAt(1, 1, 6), .pumpOverrun, .flashPump))
        s.append(accept(modeAt(0, 1, 6), [t(1, 2), t(2, 1), t(4, 1)], 7, .playing, 6))
        s.append(accept(modeAt(0, 1, 7), [t(2, 2), t(2, 1), t(4, 1)], 8, .playing, 7))
        s.append(reject(modeAt(0, 1, 7), .budgetExhausted, .flashBudget))
        s.append(reject(modeAt(1, 1, 7), .modeLocked, .lockSlot))
        s.append(reject(levelAt(0, 0, 7), .badDirection, .shakeSlot))
        s.append(reject(levelAt(0, 1, 7), .budgetExhausted, .flashBudget))
        s.append(accept(commitAt(8), [t(2, 2), t(2, 1), t(4, 1)], 8, .failed(.noMovesLeft), 8))
        s.append(reject(levelAt(0, -1, 9), .levelEnded, .none))
        s.append(reject(commitAt(9), .levelEnded, .none))
        s.append(accept(undoAt(9), [t(2, 2), t(2, 1), t(4, 1)], 8, .playing, 9))
        s.append(accept(redoAt(9), [t(2, 2), t(2, 1), t(4, 1)], 8, .failed(.noMovesLeft), 9))
        s.append(accept(restartAt(10), [t(1, 0), t(2, 0), t(4, 1)], 0, .playing, 10))
        s.append(accept(undoAt(10), [t(2, 2), t(2, 1), t(4, 1)], 8, .failed(.noMovesLeft), 10))
        s.append(accept(redoAt(11), [t(1, 0), t(2, 0), t(4, 1)], 0, .playing, 11))
        s.append(reject(redoAt(11), .nothingToRedo, .none))
        s.append(accept(modeAt(0, 1, 12), [t(2, 0), t(2, 0), t(4, 1)], 1, .playing, 12))
        s.append(reject(restartAt(12, control: "commit"), .unknownControl, .shakeSlot))
        s.append(accept(restartAt(12), [t(1, 0), t(2, 0), t(4, 1)], 0, .playing, 12))
        s.append(reject(commitAt(12, control: "restart"), .unknownControl, .shakeSlot))
        s.append(accept(commitAt(12), [t(1, 0), t(2, 0), t(4, 1)], 0, .blocked(.crownUnmet(ring: 3)), 12))
        s.append(reject(undoAt(2), .staleTick, .none))
        s.append(accept(levelAt(0, -1, 13), [t(1, -1), t(2, 0), t(4, 1)], 1, .playing, 13))
        s.append(accept(commitAt(13), [t(1, -1), t(2, 0), t(4, 1)], 1, .blocked(.crownUnmet(ring: 0)), 13))
        return s
    }

    @Test func fixtureJudgementsAreAsTheTestsAssume() throws {
        let levels: [Level] = [
            try Fixture.script(), try Fixture.small(), try Fixture.counterexample1(id: "bf-play-cx1"),
            try Fixture.counterexample2(id: "bf-play-cx2"), try Fixture.counterexample3(id: "bf-play-cx3"),
        ]
        let counts: [Int] = [63, 63, 10, 13, 75]
        let rising: [[FountainSetting]] = [
            [Fixture.setting([Fixture.term(3, 1), Fixture.term(2, -1), Fixture.term(4, 1)])],
            [Fixture.smallWitness],
            [Fixture.setting([Fixture.term(2, 1)])],
            [],
            [Fixture.setting([Fixture.term(3, 2), Fixture.term(1, 1)])],
        ]
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let settings: [FountainSetting] = Fixture.settings(level)
            #expect(settings.count == counts[index], "\(level.id)")
            var found: [FountainSetting] = []
            for setting in settings {
                let judgement: FountainJudgement = BesselFountainBasin.judge(level, setting: setting)
                let explicit: FountainReason? = Recompute.reason(level, setting)
                #expect(judgement.reason == explicit, "\(level.id) \(setting)")
                #expect(judgement.rises == (explicit == nil), "\(level.id) \(setting)")
                #expect(judgement.heights == Recompute.heights(rings: level.rings, setting), "\(level.id) \(setting)")
                if explicit == nil { found.append(setting) }
            }
            #expect(found == rising[index], "\(level.id)")
            #expect(Recompute.reason(level, level.startSetting) != nil, "\(level.id) start")
        }
        let small: Level = try Fixture.small()
        #expect(Recompute.heights(rings: 8, Fixture.smallWitness) == Fixture.smallWitnessHeights)
        #expect(Recompute.reason(small, small.startSetting) == .crownUnmet(ring: 3))
        let script: Level = try Fixture.script()
        #expect(script.adjustableSlots == [0, 1])
        #expect(Recompute.reason(script, script.startSetting) == .crownUnmet(ring: 3))
        let scriptRising: FountainSetting = Fixture.setting([Fixture.term(3, 1), Fixture.term(2, -1),
                                                             Fixture.term(4, 1)])
        #expect(Recompute.heights(rings: 8, scriptRising) == [1_024, 379, -706, -874, -69, 632, 606, 246, 0])
        let cx1: Level = try Fixture.counterexample1(id: "bf-play-cx1-lid")
        #expect(Recompute.reason(cx1, Fixture.setting([Fixture.term(1, 1)])) == .lidContact(lid: 0, ring: 2))
        let cx3: Level = try Fixture.counterexample3(id: "bf-play-cx3-greedy")
        let greedy: FountainSetting = Fixture.setting([Fixture.term(2, 0), Fixture.term(1, 3)])
        #expect(Recompute.reason(cx3, greedy) == .crownUnmet(ring: 6))
        #expect(Recompute.heights(rings: 12, greedy)[6] == 2_058)
    }

    @Test func startState() throws {
        let level: Level = try Fixture.script(id: "bf-play-start")
        let play: Play = Play(level: level)
        #expect(play.level == level)
        #expect(play.state.levelFingerprint == level.fingerprint)
        #expect(play.state.setting == level.startSetting)
        #expect(play.state.setting == Fixture.setting([Self.t(1, 0), Self.t(2, 0), Self.t(4, 1)]))
        #expect(play.state.movesSpent == 0)
        #expect(play.state.lastTick == 0)
        #expect(play.state.status == .playing)
        #expect(play.state.fingerprint.count == 64)
        #expect(play.judgement == BesselFountainBasin.judge(level, setting: level.startSetting))
    }

    @Test func fixedScriptGivesExactStatesAndRejections() throws {
        let level: Level = try Fixture.script()
        let script: [ScriptStep] = Self.script()
        #expect(script.count >= 40)
        #expect(script.count == 55)
        var play: Play = Play(level: level)
        var reasons: Set<FountainRejectReason> = []
        var rejections: Int = 0
        for index in 0..<script.count {
            let step: ScriptStep = script[index]
            let before: State = play.state
            let beforePrint: String = play.state.fingerprint
            let result: Result<State, ActionRejected> = play.apply(step.action)
            switch step.expected {
            case .state(let terms, let moves, let status, let tick):
                let accepted: State? = try? result.get()
                #expect(accepted == play.state, "action \(index)")
                #expect(play.state.setting == Fixture.setting(terms), "action \(index)")
                #expect(play.state.movesSpent == moves, "action \(index)")
                #expect(play.state.status == status, "action \(index)")
                #expect(play.state.lastTick == tick, "action \(index)")
                #expect(play.state.levelFingerprint == level.fingerprint, "action \(index)")
            case .rejected(let reason, let cue):
                let expected: Result<State, ActionRejected> = .failure(ActionRejected(reason: reason, cue: cue))
                #expect(result == expected, "action \(index)")
                #expect(play.state == before, "action \(index)")
                #expect(play.state.fingerprint == beforePrint, "action \(index)")
                #expect(FountainCue(reason: reason) == cue, "action \(index)")
                reasons.insert(reason)
                rejections += 1
            }
        }
        #expect(rejections == 33)
        let all: Set<FountainRejectReason> = [
            .levelEnded, .staleTick, .unknownControl, .fixedSlot, .modeLocked, .badDirection, .budgetExhausted,
            .levelLimit, .pumpOverrun, .nothingToUndo, .nothingToRedo,
        ]
        #expect(reasons == all)
        #expect(play.level == level)
    }

    @Test func fixedScriptReplaysToTheSameFingerprints() throws {
        let level: Level = try Fixture.script()
        let script: [ScriptStep] = Self.script()
        var first: Play = Play(level: level)
        var second: Play = Play(level: level)
        var prints: [String] = []
        for step in script {
            let a: Result<State, ActionRejected> = first.apply(step.action)
            let b: Result<State, ActionRejected> = second.apply(step.action)
            #expect(a == b)
            let fa: String = first.state.fingerprint
            let fb: String = second.state.fingerprint
            #expect(fa == fb)
            prints.append(fa)
        }
        #expect(prints.count == script.count)
        #expect(first == second)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        if Self.pinnedScriptChain == "RECORD" {
            print("BesselFountainPlayTests script chain: \(digest)")
            Issue.record("script chain not pinned yet: \(digest)")
        } else {
            #expect(digest == Self.pinnedScriptChain, "the replay's fingerprints are those of every platform")
        }
    }

    // MARK: The one step rule

    @Test func steppedWrapsModesAndBoundsLevelsAndPump() throws {
        let small: Level = try Fixture.small(id: "bf-play-stepped")
        let start: FountainSetting = small.startSetting
        let modeCases: [(FountainSetting, Int, FountainSetting)] = [
            (start, 1, Fixture.setting([Self.t(2, 0), Self.t(2, 0)])),
            (start, -1, Fixture.setting([Self.t(3, 0), Self.t(2, 0)])),
            (Fixture.setting([Self.t(3, 0), Self.t(2, 0)]), 1, start),
            (Fixture.setting([Self.t(2, 1), Self.t(2, -1)]), -1, Fixture.setting([Self.t(1, 1), Self.t(2, -1)])),
            // A mode step keeps the level, so a full pump never refuses it.
            (Fixture.setting([Self.t(1, 2), Self.t(2, 1)]), 1, Fixture.setting([Self.t(2, 2), Self.t(2, 1)])),
        ]
        for item in modeCases {
            let result: Result<FountainSetting, FountainRejectReason> = Play.stepped(
                small, setting: item.0, slot: 0, dial: .mode, direction: item.1)
            #expect(result == .success(item.2), "\(item.0) \(item.1)")
        }
        // A two-mode list reaches the same mode by +1 and by −1.
        let pair: Level = try Fixture.counterexample1(id: "bf-play-stepped-pair")
        let up: Result<FountainSetting, FountainRejectReason> = Play.stepped(
            pair, setting: pair.startSetting, slot: 0, dial: .mode, direction: 1)
        let down: Result<FountainSetting, FountainRejectReason> = Play.stepped(
            pair, setting: pair.startSetting, slot: 0, dial: .mode, direction: -1)
        #expect(up == .success(Fixture.setting([Self.t(2, 0)])))
        #expect(up == down)

        typealias Case = (FountainSetting, Int, FountainDial, Int, Result<FountainSetting, FountainRejectReason>)
        let cases: [Case] = [
            (start, 1, .mode, 1, .failure(.modeLocked)),
            (start, 1, .mode, 0, .failure(.modeLocked)),
            (start, 2, .level, 1, .failure(.unknownControl)),
            (start, -1, .level, 1, .failure(.unknownControl)),
            (start, 0, .mode, 0, .failure(.badDirection)),
            (start, 0, .level, 2, .failure(.badDirection)),
            (start, 1, .level, -2, .failure(.badDirection)),
            (Fixture.setting([Self.t(1, 0)]), 0, .level, 1, .failure(.unknownControl)),
            (Fixture.setting([Self.t(1, 2), Self.t(2, 0)]), 0, .level, 1, .failure(.levelLimit)),
            (Fixture.setting([Self.t(1, -2), Self.t(2, 0)]), 0, .level, -1, .failure(.levelLimit)),
            // The level limit comes before the pump.
            (Fixture.setting([Self.t(1, -2), Self.t(2, 1)]), 0, .level, -1, .failure(.levelLimit)),
            (Fixture.setting([Self.t(1, 2), Self.t(2, 1)]), 1, .level, 1, .failure(.pumpOverrun)),
            (Fixture.setting([Self.t(1, 2), Self.t(2, -1)]), 1, .level, -1, .failure(.pumpOverrun)),
            // A step that lowers |level| is never refused by the pump.
            (Fixture.setting([Self.t(1, 2), Self.t(2, 1)]), 1, .level, -1,
             .success(Fixture.setting([Self.t(1, 2), Self.t(2, 0)]))),
            (Fixture.setting([Self.t(1, 2), Self.t(2, 1)]), 0, .level, -1,
             .success(Fixture.setting([Self.t(1, 1), Self.t(2, 1)]))),
            (start, 1, .level, -1, .success(Fixture.setting([Self.t(1, 0), Self.t(2, -1)]))),
        ]
        for item in cases {
            let result: Result<FountainSetting, FountainRejectReason> = Play.stepped(
                small, setting: item.0, slot: item.1, dial: item.2, direction: item.3)
            #expect(result == item.4, "\(item.0) slot \(item.1) \(item.2) \(item.3)")
        }

        // The fixed slot refuses both dials before the direction; the pump counts the fixed slot's level.
        let script: Level = try Fixture.script(id: "bf-play-stepped-fixed")
        let fixedCases: [(FountainDial, Int)] = [(.mode, 1), (.level, -1), (.level, 0)]
        for item in fixedCases {
            let result: Result<FountainSetting, FountainRejectReason> = Play.stepped(
                script, setting: script.startSetting, slot: 2, dial: item.0, direction: item.1)
            #expect(result == .failure(.fixedSlot), "\(item.0) \(item.1)")
        }
        let full: FountainSetting = Fixture.setting([Self.t(1, 2), Self.t(2, 1), Self.t(4, 1)])
        let over: Result<FountainSetting, FountainRejectReason> = Play.stepped(
            script, setting: full, slot: 1, dial: .level, direction: 1)
        #expect(over == .failure(.pumpOverrun))
        let withinWithoutFixed: Result<FountainSetting, FountainRejectReason> = Play.stepped(
            small, setting: Fixture.setting([Self.t(1, 2), Self.t(2, 0)]), slot: 1, dial: .level, direction: 1)
        #expect(withinWithoutFixed == .success(Fixture.setting([Self.t(1, 2), Self.t(2, 1)])))
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1ModeStepDownWrapsOnTheCertifiedFixture() throws {
        var play: Play = Play(level: try Fixture.small())
        #expect(play.state.setting.slots[0] == Self.t(1, 0))
        let result: Result<State, ActionRejected> = play.apply(Self.modeAt(0, -1, 0))
        let accepted: State? = try? result.get()
        #expect(accepted != nil)
        #expect(play.state.movesSpent == 1)
        #expect(play.state.setting.slots[0].mode == 3)
        #expect(play.state.setting == Fixture.setting([Self.t(3, 0), Self.t(2, 0)]))
        #expect(play.state.status == .playing)
    }

    @Test func us2AS2AmplitudeModeDialIsLocked() throws {
        var play: Play = Play(level: try Fixture.small())
        let before: State = play.state
        let directions: [Int] = [1, -1]
        for direction in directions {
            let result: Result<State, ActionRejected> = play.apply(Self.modeAt(1, direction, 0))
            #expect(result == .failure(ActionRejected(reason: .modeLocked, cue: .lockSlot)))
            #expect(play.state == before)
            #expect(play.state.fingerprint == before.fingerprint)
        }
    }

    @Test func us2AS3PumpOverrunOnCounterexampleThree() throws {
        var play: Play = Play(level: try Fixture.counterexample3(id: "bf-us2-as3"))
        for _ in 0..<3 { _ = play.apply(Self.levelAt(1, 1, 0)) }
        #expect(play.state.setting == Fixture.setting([Self.t(2, 0), Self.t(1, 3)]))
        #expect(play.state.movesSpent == 3)
        let before: State = play.state
        let result: Result<State, ActionRejected> = play.apply(Self.levelAt(0, 1, 0))
        #expect(result == .failure(ActionRejected(reason: .pumpOverrun, cue: .flashPump)))
        #expect(play.state == before)
        let down: Result<State, ActionRejected> = play.apply(Self.levelAt(0, -1, 0))
        #expect(down == .failure(ActionRejected(reason: .pumpOverrun, cue: .flashPump)))
        // Slot 1 is at L = 3: the level limit comes before the pump.
        let limit: Result<State, ActionRejected> = play.apply(Self.levelAt(1, 1, 0))
        #expect(limit == .failure(ActionRejected(reason: .levelLimit, cue: .shakeSlot)))
        #expect(play.state == before)
        let committed: Result<State, ActionRejected> = play.apply(Self.commitAt(0))
        #expect((try? committed.get())?.status == .blocked(.crownUnmet(ring: 6)))
    }

    @Test func us2AS4BudgetExhaustedUntilCommitWhileUndoRedoAndRestartWork() throws {
        let level: Level = try Fixture.small(id: "bf-us2-as4", budget: 14)
        #expect(level.budget == 14)
        var play: Play = Play(level: level)
        let startPrint: String = play.state.fingerprint
        var prints: [String] = [startPrint]
        for _ in 0..<14 {
            _ = play.apply(Self.modeAt(0, 1, 0))
            prints.append(play.state.fingerprint)
        }
        #expect(play.state.movesSpent == 14)
        #expect(play.state.setting == Fixture.setting([Self.t(3, 0), Self.t(2, 0)]))
        let before: State = play.state
        let dials: [Action] = [Self.levelAt(0, 1, 0), Self.modeAt(0, -1, 0), Self.levelAt(1, -1, 0)]
        for action in dials {
            let over: Result<State, ActionRejected> = play.apply(action)
            #expect(over == .failure(ActionRejected(reason: .budgetExhausted, cue: .flashBudget)), "\(action)")
            #expect(play.state == before)
        }
        #expect(play.state.status == .playing)
        let undone: Result<State, ActionRejected> = play.apply(Self.undoAt(0))
        #expect((try? undone.get())?.movesSpent == 13)
        #expect(play.state.fingerprint == prints[13])
        let redone: Result<State, ActionRejected> = play.apply(Self.redoAt(0))
        #expect((try? redone.get())?.movesSpent == 14)
        #expect(play.state.fingerprint == prints[14])
        #expect(play.state.status == .playing)
        let committed: Result<State, ActionRejected> = play.apply(Self.commitAt(0))
        #expect((try? committed.get())?.status == .failed(.noMovesLeft))
        let restarted: Result<State, ActionRejected> = play.apply(Self.restartAt(0))
        #expect((try? restarted.get())?.movesSpent == 0)
        #expect(play.state.fingerprint == startPrint)
    }

    @Test func us3AS1WitnessCommitSolvesWithEveryCrownReported() throws {
        let level: Level = try Fixture.small()
        var play: Play = Play(level: level)
        let witness: [Action] = [Self.modeAt(0, -1, 0), Self.levelAt(0, 1, 0), Self.levelAt(1, -1, 0)]
        for action in witness { _ = play.apply(action) }
        #expect(play.state.setting == Fixture.smallWitness)
        #expect(play.state.status == .playing)
        let committed: Result<State, ActionRejected> = play.apply(Self.commitAt(1))
        #expect((try? committed.get())?.status == .solved)
        let judgement: FountainJudgement = play.judgement
        #expect(judgement.rises)
        #expect(judgement.reason == nil)
        #expect(judgement.lidContacts.isEmpty)
        #expect(judgement.pumpUsed == 2)
        #expect(judgement.heights == Fixture.smallWitnessHeights)
        #expect(judgement.crowns.count == level.crowns.count)
        let heights: [Int] = [0, -528, 658]
        for index in 0..<judgement.crowns.count {
            let state: FountainCrownState = judgement.crowns[index]
            let crown: FountainCrown = level.crowns[index]
            #expect(state.crown == index)
            #expect(state.passed)
            #expect(state.height == heights[index])
            #expect(state.height == Fixture.smallWitnessHeights[crown.ring])
        }
    }

    @Test func us3AS2PassedCrownUnderALidIsBlockedNeverSolved() throws {
        let level: Level = try Fixture.counterexample1(id: "bf-us3-as2")
        var play: Play = Play(level: level)
        _ = play.apply(Self.levelAt(0, 1, 0))
        #expect(play.state.setting == Fixture.setting([Self.t(1, 1)]))
        let judgement: FountainJudgement = play.judgement
        #expect(judgement.crowns.count == 1)
        #expect(judgement.crowns[0].passed)
        #expect(judgement.crowns[0].height == 1_024)
        #expect(judgement.heights[2] == 934)
        #expect(judgement.heights[3] == 826)
        #expect(judgement.lidContacts == [.lidContact(lid: 0, ring: 2), .lidContact(lid: 0, ring: 3)])
        #expect(judgement.reason == .lidContact(lid: 0, ring: 2))
        #expect(Recompute.reason(level, play.state.setting) == .lidContact(lid: 0, ring: 2))
        let committed: Result<State, ActionRejected> = play.apply(Self.commitAt(0))
        #expect((try? committed.get())?.status == .blocked(.lidContact(lid: 0, ring: 2)))
        #expect(play.state.status != .solved)
    }

    // MARK: Commit outcomes and costs

    @Test func commitOutcomesAndMoveCosts() throws {
        let level: Level = try Fixture.small(id: "bf-play-commit")
        var play: Play = Play(level: level)
        let free: [Action] = [Self.commitAt(0), Self.undoAt(0), Self.redoAt(0), Self.restartAt(0)]
        for action in free {
            let spent: Int = play.state.movesSpent
            _ = play.apply(action)
            #expect(play.state.movesSpent == spent, "\(action) is free")
        }
        let start: Result<State, ActionRejected> = play.apply(Self.commitAt(0))
        #expect((try? start.get())?.status == .blocked(.crownUnmet(ring: 3)))
        // A step after a blocked commit returns to playing and costs 1 move.
        _ = play.apply(Self.modeAt(0, -1, 0))
        #expect(play.state.status == .playing)
        #expect(play.state.movesSpent == 1)
        _ = play.apply(Self.levelAt(0, 1, 0))
        #expect(play.state.movesSpent == 2)
        let short: Result<State, ActionRejected> = play.apply(Self.commitAt(0))
        let shortReason: FountainReason? = Recompute.reason(level, Fixture.setting([Self.t(3, 1), Self.t(2, 0)]))
        #expect(shortReason != nil)
        #expect((try? short.get())?.status == .blocked(shortReason ?? .crownUnmet(ring: -1)))
        // A step that raises the fountain leaves the status playing (clarification 1).
        _ = play.apply(Self.levelAt(1, -1, 0))
        #expect(play.judgement.rises)
        #expect(play.state.status == .playing)
        #expect(play.state.movesSpent == 3)

        // A lid contact commit.
        var lid: Play = Play(level: try Fixture.counterexample1(id: "bf-play-lid"))
        _ = lid.apply(Self.levelAt(0, 1, 0))
        let contact: Result<State, ActionRejected> = lid.apply(Self.commitAt(0))
        #expect((try? contact.get())?.status == .blocked(.lidContact(lid: 0, ring: 2)))

        // Every move spent without a rising fountain: the commit fails with noMovesLeft.
        var spent: Play = Play(level: try Fixture.small(id: "bf-play-spent", budget: 1))
        _ = spent.apply(Self.modeAt(0, -1, 0))
        let failed: Result<State, ActionRejected> = spent.apply(Self.commitAt(0))
        #expect((try? failed.get())?.status == .failed(.noMovesLeft))

        // A rising commit with every move spent still solves.
        var tight: Play = Play(level: try Fixture.small(id: "bf-play-tight", budget: 3))
        let witness: [Action] = [Self.levelAt(1, -1, 0), Self.modeAt(0, -1, 0), Self.levelAt(0, 1, 0)]
        for action in witness { _ = tight.apply(action) }
        #expect(tight.state.movesSpent == 3)
        #expect(tight.judgement.rises)
        #expect(tight.state.status == .playing)
        let solved: Result<State, ActionRejected> = tight.apply(Self.commitAt(0))
        #expect((try? solved.get())?.status == .solved)

        // The static rule agrees with the play.
        let cases: [(FountainSetting, Int, FountainStatus)] = [
            (Fixture.smallWitness, 0, .solved), (Fixture.smallWitness, 6, .solved),
            (level.startSetting, 5, .blocked(.crownUnmet(ring: 3))), (level.startSetting, 6, .failed(.noMovesLeft)),
            (Fixture.setting([Self.t(3, 0), Self.t(2, 0)]), 9, .failed(.noMovesLeft)),
        ]
        for item in cases {
            let status: FountainStatus = Play.committedStatus(level: level, setting: item.0, movesSpent: item.1)
            #expect(status == item.2, "\(item.0) \(item.1)")
        }
    }

    @Test func certifiedImpossibleLevelFailsWithImpossible() throws {
        let level: Level = try Fixture.counterexample2(id: "bf-play-impossible")
        #expect(level.certifiedImpossible)
        var play: Play = Play(level: level)
        let startPrint: String = play.state.fingerprint
        let committed: Result<State, ActionRejected> = play.apply(Self.commitAt(0))
        #expect((try? committed.get())?.status == .failed(.impossible))
        let ended: Result<State, ActionRejected> = play.apply(Self.levelAt(0, 1, 0))
        #expect(ended == .failure(ActionRejected(reason: .levelEnded, cue: .none)))
        _ = play.apply(Self.undoAt(0))
        #expect(play.state.fingerprint == startPrint)
        _ = play.apply(Self.levelAt(0, 1, 0))
        _ = play.apply(Self.levelAt(1, 1, 0))
        let again: Result<State, ActionRejected> = play.apply(Self.commitAt(0))
        #expect((try? again.get())?.status == .failed(.impossible))

        // The flag wins over a rising fountain: the fixture's witness fails when the level is so marked.
        var marked: Play = Play(level: try Fixture.small(id: "bf-play-marked", impossible: true))
        let witness: [Action] = [Self.modeAt(0, -1, 0), Self.levelAt(0, 1, 0), Self.levelAt(1, -1, 0)]
        for action in witness { _ = marked.apply(action) }
        #expect(marked.judgement.rises)
        let markedCommit: Result<State, ActionRejected> = marked.apply(Self.commitAt(0))
        #expect((try? markedCommit.get())?.status == .failed(.impossible))
    }

    // MARK: Undo, redo and restart

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        let level: Level = try Fixture.small(id: "bf-play-undo", budget: 10)
        var play: Play = Play(level: level)
        let start: String = play.state.fingerprint
        var cases: Int = 0

        _ = play.apply(Self.modeAt(0, -1, 1))
        let wrapped: String = play.state.fingerprint
        #expect(play.state.setting == Fixture.setting([Self.t(3, 0), Self.t(2, 0)]))
        #expect(wrapped != start)  // a mode step on a silent slot is visible in the fingerprint (clarification 4)
        _ = play.apply(Self.undoAt(2))
        #expect(play.state.fingerprint == start)  // 1: undo of a mode step that wrapped
        #expect(play.state.setting == level.startSetting)
        cases += 1
        _ = play.apply(Self.redoAt(3))
        #expect(play.state.fingerprint == wrapped)  // 2: redo of the wrapping step
        cases += 1
        _ = play.apply(Self.levelAt(0, 1, 4))
        #expect(play.state.movesSpent == 2)
        _ = play.apply(Self.undoAt(5))
        #expect(play.state.fingerprint == wrapped)  // 3: undo of a level step restores the moves spent
        #expect(play.state.movesSpent == 1)
        cases += 1
        _ = play.apply(Self.commitAt(6))
        #expect(play.state.status == .blocked(.crownUnmet(ring: 3)))
        #expect(play.state.fingerprint != wrapped)
        _ = play.apply(Self.undoAt(6))
        #expect(play.state.fingerprint == wrapped)  // 4: undo of a blocked commit
        cases += 1
        _ = play.apply(Self.levelAt(0, 1, 7))
        _ = play.apply(Self.levelAt(1, -1, 7))
        #expect(play.state.setting == Fixture.smallWitness)
        #expect(play.state.status == .playing)
        let witness: String = play.state.fingerprint
        _ = play.apply(Self.commitAt(8))
        #expect(play.state.status == .solved)
        let solved: String = play.state.fingerprint
        _ = play.apply(Self.undoAt(9))
        #expect(play.state.fingerprint == witness)  // 5: undo from solved
        #expect(play.state.status == .playing)
        cases += 1
        _ = play.apply(Self.redoAt(9))
        #expect(play.state.fingerprint == solved)  // 6: redo back to solved
        cases += 1
        _ = play.apply(Self.restartAt(10))
        #expect(play.state.fingerprint == start)  // 7: restart from solved
        cases += 1
        _ = play.apply(Self.undoAt(10))
        #expect(play.state.fingerprint == solved)  // 8: an undone restart returns
        cases += 1
        _ = play.apply(Self.redoAt(11))
        #expect(play.state.fingerprint == start)  // 9: redo of a restart
        cases += 1
        _ = play.apply(Self.undoAt(11))
        _ = play.apply(Self.undoAt(11))
        #expect(play.state.fingerprint == witness)
        _ = play.apply(Self.levelAt(1, 1, 12))
        let afterStep: Result<State, ActionRejected> = play.apply(Self.redoAt(12))
        #expect(afterStep == .failure(ActionRejected(reason: .nothingToRedo, cue: .none)))  // 10: cleared by a step
        cases += 1
        _ = play.apply(Self.undoAt(12))
        #expect(play.state.fingerprint == witness)
        _ = play.apply(Self.restartAt(13))
        let afterRestart: Result<State, ActionRejected> = play.apply(Self.redoAt(13))
        #expect(afterRestart == .failure(ActionRejected(reason: .nothingToRedo, cue: .none)))  // 11: by a restart
        #expect(play.state.fingerprint == start)
        cases += 1

        let short: Level = try Fixture.small(id: "bf-play-undo-failed", budget: 2)
        var failing: Play = Play(level: short)
        let shortStart: String = failing.state.fingerprint
        _ = failing.apply(Self.modeAt(0, -1, 0))
        _ = failing.apply(Self.levelAt(0, 1, 0))
        let spent: String = failing.state.fingerprint
        _ = failing.apply(Self.commitAt(0))
        #expect(failing.state.status == .failed(.noMovesLeft))
        _ = failing.apply(Self.undoAt(0))
        #expect(failing.state.fingerprint == spent)  // 12: undo from failed
        #expect(failing.state.movesSpent == 2)
        #expect(failing.state.setting == Fixture.setting([Self.t(3, 1), Self.t(2, 0)]))
        cases += 1
        _ = failing.apply(Self.undoAt(0))
        _ = failing.apply(Self.undoAt(0))
        #expect(failing.state.fingerprint == shortStart)  // 13: undo all the way to the start
        let empty: Result<State, ActionRejected> = failing.apply(Self.undoAt(0))
        #expect(empty == .failure(ActionRejected(reason: .nothingToUndo, cue: .none)))
        #expect(failing.state.fingerprint == shortStart)
        cases += 1
        #expect(cases >= 10)
        #expect(play.level == level)
        #expect(failing.level == short)
    }

    @Test func fingerprintIgnoresTheLastTickOnly() throws {
        let level: Level = try Fixture.script(id: "bf-play-tick")
        var early: Play = Play(level: level)
        var late: Play = Play(level: level)
        _ = early.apply(Self.levelAt(0, 1, 1))
        _ = late.apply(Self.levelAt(0, 1, 900))
        #expect(early.state.lastTick != late.state.lastTick)
        #expect(early.state.fingerprint == late.state.fingerprint)
        let base: State = early.state
        let otherMode: FountainSetting = Fixture.setting([Self.t(2, 1), Self.t(2, 0), Self.t(4, 1)])
        let otherLevel: FountainSetting = Fixture.setting([Self.t(1, -1), Self.t(2, 0), Self.t(4, 1)])
        let other: [State] = [
            State(levelFingerprint: base.levelFingerprint, setting: base.setting, movesSpent: base.movesSpent + 1,
                  lastTick: base.lastTick, status: base.status),
            State(levelFingerprint: base.levelFingerprint, setting: base.setting, movesSpent: base.movesSpent,
                  lastTick: base.lastTick, status: .solved),
            State(levelFingerprint: base.levelFingerprint, setting: base.setting, movesSpent: base.movesSpent,
                  lastTick: base.lastTick, status: .blocked(.crownUnmet(ring: 0))),
            State(levelFingerprint: base.levelFingerprint, setting: level.startSetting, movesSpent: base.movesSpent,
                  lastTick: base.lastTick, status: base.status),
            State(levelFingerprint: base.levelFingerprint, setting: otherMode, movesSpent: base.movesSpent,
                  lastTick: base.lastTick, status: base.status),
            State(levelFingerprint: base.levelFingerprint, setting: otherLevel, movesSpent: base.movesSpent,
                  lastTick: base.lastTick, status: base.status),
            State(levelFingerprint: String(repeating: "0", count: 64), setting: base.setting,
                  movesSpent: base.movesSpent, lastTick: base.lastTick, status: base.status),
        ]
        var seen: Set<String> = [base.fingerprint]
        for state in other { seen.insert(state.fingerprint) }
        #expect(seen.count == 8)
        let ticked: State = State(levelFingerprint: base.levelFingerprint, setting: base.setting,
                                  movesSpent: base.movesSpent, lastTick: 12_345, status: base.status)
        #expect(ticked.fingerprint == base.fingerprint)
    }

    @Test func statusTextsAreDistinct() {
        let statuses: [FountainStatus] = [
            .playing, .solved, .blocked(.crownUnmet(ring: 3)), .blocked(.crownUnmet(ring: 6)),
            .blocked(.lidContact(lid: 0, ring: 2)), .blocked(.lidContact(lid: 2, ring: 0)), .failed(.noMovesLeft),
            .failed(.impossible),
        ]
        let texts: [String] = [
            "playing", "solved", "blocked crownUnmet 3", "blocked crownUnmet 6", "blocked lidContact 0 2",
            "blocked lidContact 2 0", "failed noMovesLeft", "failed impossible",
        ]
        for index in 0..<statuses.count {
            #expect(statuses[index].canonicalText == texts[index])
        }
    }

    @Test func controlIDsTicksAndCues() {
        let actions: [Action] = [
            Self.modeAt(4, 1, 3), Self.levelAt(0, -1, 4), Self.undoAt(5), Self.redoAt(6), Self.restartAt(7),
            Self.commitAt(8), Self.levelAt(-1, -1, 9),
            .step(slot: 2, dial: .mode, direction: 1, control: "other", tick: 10),
        ]
        let controls: [String] = [
            "slot.4.mode", "slot.0.level", "undo", "redo", "restart", "commit", "slot.-1.level", "other",
        ]
        let ticks: [Int] = [3, 4, 5, 6, 7, 8, 9, 10]
        for index in 0..<actions.count {
            #expect(actions[index].control == controls[index])
            #expect(actions[index].tick == ticks[index])
        }
        #expect(Action.controlID(slot: 0, dial: .mode) == "slot.0.mode")
        #expect(Action.controlID(slot: 3, dial: .level) == "slot.3.level")
        let reasons: [FountainRejectReason] = [
            .levelEnded, .staleTick, .unknownControl, .fixedSlot, .modeLocked, .badDirection, .budgetExhausted,
            .levelLimit, .pumpOverrun, .nothingToUndo, .nothingToRedo,
        ]
        let cues: [FountainCue] = [
            .none, .none, .shakeSlot, .lockSlot, .lockSlot, .shakeSlot, .flashBudget, .shakeSlot, .flashPump, .none,
            .none,
        ]
        for index in 0..<reasons.count {
            #expect(FountainCue(reason: reasons[index]) == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).cue == cues[index], "\(reasons[index])")
        }
    }
}
