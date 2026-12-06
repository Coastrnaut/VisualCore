// BesselFountainPlayRestoreTests — feature R03-G07-08 T-R03G0708-007 (agent E) (FR-R03G0708-002; US1;
// clarifications "Stored status", "Valid setting", Session 2026-12-06 Q1 and Q3; counterexamples 1 and 2; research
// D3, D10; contracts/persistence.md). Written before the code it proves (agent C's `restoreCheck(level:state:)`,
// `init?(level:restoring:)` and `FountainStatus(canonicalText:)`).
// - The checked restore accepts the 12 play states of US1, each built here by really playing catalog witnesses and
//   the named steps of research D10 (never a hand-written setting): fresh bf-001; bf-081 after 3 witness steps;
//   bf-041 after 2 witness steps (the second a mode step that wraps slot 1 from mode 4 to mode 2); bf-002 after 1
//   witness step (level −1); bf-084 after 4 witness steps; bf-001 level steps of slot 0 by −1, +1, −1, +1, −1, then a
//   commit (`failed noMovesLeft`); bf-001 one level step by −1, then a commit (`blocked crownUnmet 3`); the
//   lid-contact state found by the rule of Session Q3 (the test fails when neither rule finds one); bf-021's witness,
//   then a commit (solved); all 100 solved (bf-100's witness; every one of the 100 is also checked on its own); aided
//   (bf-021 after its witness steps, no commit: the ladder and the aided flag live in the session, the play is the
//   play); changed settings (bf-001 after a step and a restart: the settings live in the save, not in the play). A
//   restored play equals the stored state, refuses an undo right after the restore as `nothingToUndo`, refuses an
//   action below the stored last tick as `staleTick` and goes on from there.
// - It refuses counterexample 1 (bf-002 claimed solved at its start setting: `statusMismatch`) and counterexample 2
//   (bf-084's fixed slot 2 at level 0; its levels at Σ |level| = 7 over pump 6, each within ±2: `invalidPlay`); a
//   wrong term count, an amplitude slot at another mode, a full slot's mode outside its list, a turned fixed slot, a
//   level of ±(L + 1), moves above the budget, negative moves, a negative tick and another level's fingerprint
//   (`invalidPlay`); a blocked status with every move spent and every other status the commit rule does not give
//   (`statusMismatch`). It accepts a level of exactly ±L and Σ |level| = P where a level allows it, and every setting
//   of bf-081 and bf-084 that one accepted step of one adjustable dial reaches from the start (the refused ones,
//   written out, are invalid plays when they break ±L or the pump).
// - `FountainStatus(canonicalText:)` inverts `canonicalText` for every case and refuses "blocked crownUnmet 03",
//   "blocked lidContact -1 2", "Solved", "failed bored" and other strings.
// Catalog facts used (read from Core/Resources/BesselFountainCurriculum.json on 2026-12-06 and re-checked by
// `checkFacts` before they are relied on): bf-001 is one amplitude slot (mode 1, level 0), L 1, P 1, budget 5,
// witness [0 level +1], one raising setting; bf-002 is one amplitude slot (mode 2, level 1), L 2, P 2, budget 6,
// witness [0 level −1] × 2; bf-021 is amplitude (1, 0) and amplitude (3, 0), L 2, P 4, budget 6, witness [0 level +1]
// [1 level +1] [1 level +1], one raising setting; bf-041 is amplitude (1, 1) and full (modes 2, 4; mode 4, level 1),
// L 2, P 4, budget 7, witness [0 level −1] [1 mode +1] [0 level −1] [1 level +1]; bf-081 is amplitude (1, −1), full
// (2, 4; 2, 0), full (3, 5; 3, 1), L 2, P 4, budget 10, an 8-step witness; bf-084 is full (1, 3; 3, 0), amplitude
// (4, 0), fixed (2, 1), amplitude (2, −1), L 2, P 6, budget 7, witness [3 level +1] [0 level +1] [1 level +1]
// [3 level +1] [3 level +1]; bf-100's witness has 12 steps.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import BesselFountainCore

/// Catalog plays shared by the R03-G07-08 restore and solutions tests: the bundled curriculum, witness actions and
/// states built by really playing.
enum FountainCatalogPlays {
    typealias Action = BesselFountainAction
    typealias Play = BesselFountainPlay
    typealias State = BesselFountainState
    typealias Level = BesselFountainLevel

    enum Failure: Error, Sendable {
        case missing(String)
        case refused(String)
        case unexpected(String)
    }

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<FountainCurriculum, FountainCurriculumError> = Result {
        () throws(FountainCurriculumError) in
        try FountainCurriculum.load()
    }

    /// The catalog entry `id`.
    static func entry(_ id: String) throws -> FountainCurriculumEntry {
        let curriculum: FountainCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw Failure.missing("level \(id)")
    }

    /// The catalog level `id`.
    static func level(_ id: String) throws -> Level {
        try entry(id).level
    }

    /// A step of dial `dial` of `slot` by `direction` at `tick` with its canonical control id.
    static func step(_ slot: Int, _ dial: FountainDial, _ direction: Int, tick: Int) -> Action {
        .step(slot: slot, dial: dial, direction: direction, control: Action.controlID(slot: slot, dial: dial),
              tick: tick)
    }

    /// A level step of `slot` by `direction` at `tick`.
    static func levelStep(_ slot: Int, _ direction: Int, tick: Int) -> Action {
        step(slot, .level, direction, tick: tick)
    }

    /// A commit at `tick` with its canonical control id.
    static func commit(tick: Int) -> Action { .commit(control: "commit", tick: tick) }

    /// An undo at `tick` with its canonical control id.
    static func undo(tick: Int) -> Action { .undo(control: "undo", tick: tick) }

    /// A redo at `tick` with its canonical control id.
    static func redo(tick: Int) -> Action { .redo(control: "redo", tick: tick) }

    /// A restart at `tick` with its canonical control id.
    static func restart(tick: Int) -> Action { .restart(control: "restart", tick: tick) }

    /// The play action of a witness step at `tick`.
    static func action(_ move: FountainMove, tick: Int) -> Action {
        step(move.slot, move.dial, move.direction, tick: tick)
    }

    /// The first `count` witness steps of `entry` (all when nil) as play actions, ticks from `firstTick` upwards.
    static func witnessSteps(_ entry: FountainCurriculumEntry, count: Int? = nil, firstTick: Int = 1) -> [Action] {
        let taken: Int = min(count ?? entry.steps.count, entry.steps.count)
        var actions: [Action] = []
        for index in 0..<taken { actions.append(action(entry.steps[index], tick: firstTick + index)) }
        return actions
    }

    /// Every witness step of `entry`, ticks 1 … n, then the commit at tick n + 1.
    static func witnessSolve(_ entry: FountainCurriculumEntry) -> [Action] {
        var actions: [Action] = witnessSteps(entry)
        actions.append(commit(tick: actions.count + 1))
        return actions
    }

    /// Applies `actions` to `play`; throws on the first refusal.
    static func apply(_ actions: [Action], to play: inout Play) throws {
        for action in actions {
            if case .failure(let rejection) = play.apply(action) {
                throw Failure.refused("\(play.level.id) \(action): \(rejection.reason)")
            }
        }
    }

    /// A fresh play of `level` after `actions`; throws on the first refusal.
    static func played(_ level: Level, _ actions: [Action]) throws -> Play {
        var play: Play = Play(level: level)
        try apply(actions, to: &play)
        return play
    }

    /// The setting of the given `[mode, level]` pairs in slot order.
    static func setting(_ pairs: [[Int]]) -> FountainSetting {
        var terms: [DrumTerm] = []
        for pair in pairs { terms.append(DrumTerm(mode: pair[0], level: pair[1])) }
        return FountainSetting(slots: terms)
    }

    /// A state of `level` at `pairs` (written as given, for the refused and range cases).
    static func state(_ level: Level, _ pairs: [[Int]], moves: Int, tick: Int, status: FountainStatus) -> State {
        State(levelFingerprint: level.fingerprint, setting: setting(pairs), movesSpent: moves, lastTick: tick,
              status: status)
    }

    /// A state of `level` at `setting` (written as given).
    static func state(_ level: Level, setting: FountainSetting, moves: Int, tick: Int,
                      status: FountainStatus) -> State {
        State(levelFingerprint: level.fingerprint, setting: setting, movesSpent: moves, lastTick: tick,
              status: status)
    }

    /// Whether `status` is a blocked lid contact.
    static func isLidContact(_ status: FountainStatus) -> Bool {
        if case .blocked(.lidContact) = status { return true }
        return false
    }

    /// The lid-contact state of Session Q3: the first catalog level, in catalog order, whose witness minus its last
    /// step, then a commit, judges `blocked lidContact`; else the first level where, after its whole witness, one more
    /// accepted level step (slots in order, +1 before −1), then a commit, does. Nil when neither rule finds one.
    static func lidContactState() throws -> (entry: FountainCurriculumEntry, actions: [Action], state: State)? {
        let curriculum: FountainCurriculum = try loaded.get()
        for entry in curriculum.entries {
            let count: Int = entry.steps.count - 1
            var actions: [Action] = witnessSteps(entry, count: count)
            actions.append(commit(tick: count + 1))
            let state: State = try played(entry.level, actions).state
            if isLidContact(state.status) { return (entry: entry, actions: actions, state: state) }
        }
        for entry in curriculum.entries {
            let witness: [Action] = witnessSteps(entry)
            for slot in 0..<entry.level.slots.count {
                for direction in [1, -1] {
                    var play: Play = try played(entry.level, witness)
                    let extra: Action = levelStep(slot, direction, tick: witness.count + 1)
                    guard case .success = play.apply(extra) else { continue }
                    let commitAction: Action = commit(tick: witness.count + 2)
                    guard case .success(let state) = play.apply(commitAction) else { continue }
                    if isLidContact(state.status) {
                        var actions: [Action] = witness
                        actions.append(extra)
                        actions.append(commitAction)
                        return (entry: entry, actions: actions, state: state)
                    }
                }
            }
        }
        return nil
    }
}

@Suite struct BesselFountainPlayRestoreTests {
    typealias Action = BesselFountainAction
    typealias Play = BesselFountainPlay
    typealias State = BesselFountainState
    typealias Level = BesselFountainLevel
    typealias Plays = FountainCatalogPlays
    typealias Outcome = Result<BesselFountainState, ActionRejected>

    /// One named play state of the 12 and its level.
    struct NamedPlay: Sendable {
        let name: String
        let level: Level
        let state: State
    }

    /// The refusal of `reason` with its cue (none for stale tick, nothing to undo or redo, level ended).
    static func refusal(_ reason: FountainRejectReason) -> Outcome {
        .failure(ActionRejected(reason: reason))
    }

    /// The slot kinds of `level` in slot order.
    static func kinds(_ level: Level) -> [SlotKind] {
        var kinds: [SlotKind] = []
        for slot in level.slots { kinds.append(slot.kind) }
        return kinds
    }

    /// The witness move of dial `dial` of `slot` by `direction`.
    static func move(_ slot: Int, _ dial: FountainDial, _ direction: Int) -> FountainMove {
        FountainMove(slot: slot, dial: dial, direction: direction)
    }

    /// Checks the catalog facts the tests rely on (file header).
    static func checkFacts() throws {
        let one: FountainCurriculumEntry = try Plays.entry("bf-001")
        #expect(one.level.limit == 1 && one.level.pump == 1 && one.level.budget == 5)
        #expect(one.level.startSetting == Plays.setting([[1, 0]]) && Self.kinds(one.level) == [.amplitude])
        #expect(one.steps == [Self.move(0, .level, 1)], "bf-001's witness is one raising step")
        let two: FountainCurriculumEntry = try Plays.entry("bf-002")
        #expect(two.level.limit == 2 && two.level.budget == 6 && two.level.startSetting == Plays.setting([[2, 1]]))
        #expect(two.steps == [Self.move(0, .level, -1), Self.move(0, .level, -1)], "bf-002's witness")
        let twentyOne: FountainCurriculumEntry = try Plays.entry("bf-021")
        #expect(twentyOne.level.budget == 6 && twentyOne.steps.count == 3)
        #expect(twentyOne.level.startSetting == Plays.setting([[1, 0], [3, 0]]))
        let fortyOne: FountainCurriculumEntry = try Plays.entry("bf-041")
        #expect(Self.kinds(fortyOne.level) == [.amplitude, .full] && fortyOne.level.slots[1].modes == [2, 4])
        #expect(fortyOne.level.startSetting == Plays.setting([[1, 1], [4, 1]]))
        #expect(fortyOne.steps.count >= 2 && fortyOne.steps[1] == Self.move(1, .mode, 1), "bf-041's mode step")
        let eightyOne: FountainCurriculumEntry = try Plays.entry("bf-081")
        #expect(eightyOne.level.limit == 2 && eightyOne.level.pump == 4 && eightyOne.level.budget == 10)
        #expect(Self.kinds(eightyOne.level) == [.amplitude, .full, .full] && eightyOne.steps.count == 8)
        let eightyFour: FountainCurriculumEntry = try Plays.entry("bf-084")
        let level84: Level = eightyFour.level
        #expect(level84.limit == 2 && level84.pump == 6 && level84.budget == 7)
        #expect(Self.kinds(level84) == [.full, .amplitude, .fixed, .amplitude] && level84.slots[0].modes == [1, 3])
        #expect(level84.startSetting == Plays.setting([[3, 0], [4, 0], [2, 1], [2, -1]]))
        #expect(eightyFour.steps.count >= 4)
        #expect(try Plays.entry("bf-100").steps.count == 12)
    }

    /// The 12 play states of US1 (file header), each built by playing.
    static func namedPlays() throws -> [NamedPlay] {
        try checkFacts()
        let one: FountainCurriculumEntry = try Plays.entry("bf-001")
        let two: FountainCurriculumEntry = try Plays.entry("bf-002")
        let twentyOne: FountainCurriculumEntry = try Plays.entry("bf-021")
        let fortyOne: FountainCurriculumEntry = try Plays.entry("bf-041")
        let eightyOne: FountainCurriculumEntry = try Plays.entry("bf-081")
        let eightyFour: FountainCurriculumEntry = try Plays.entry("bf-084")
        let last: FountainCurriculumEntry = try Plays.entry("bf-100")
        // bf-001 out of moves: level steps of slot 0 by −1, +1, −1, +1, −1 (level −1 at 5 of 5 moves), then a commit.
        let directions: [Int] = [-1, 1, -1, 1, -1]
        var outActions: [Action] = []
        for (index, direction) in directions.enumerated() {
            outActions.append(Plays.levelStep(0, direction, tick: index + 1))
        }
        outActions.append(Plays.commit(tick: 6))
        // bf-001 blocked by its unmet crown: one level step by −1, then a commit.
        let crownActions: [Action] = [Plays.levelStep(0, -1, tick: 1), Plays.commit(tick: 2)]
        guard let lid = try Plays.lidContactState() else {
            throw Plays.Failure.missing("no lid-contact state by the rule of Session Q3")
        }
        var plays: [NamedPlay] = []
        plays.append(NamedPlay(name: "fresh", level: one.level, state: Play(level: one.level).state))
        plays.append(NamedPlay(name: "mid-bf-081", level: eightyOne.level,
                               state: try Plays.played(eightyOne.level,
                                                       Plays.witnessSteps(eightyOne, count: 3)).state))
        plays.append(NamedPlay(name: "mode-step", level: fortyOne.level,
                               state: try Plays.played(fortyOne.level,
                                                       Plays.witnessSteps(fortyOne, count: 2)).state))
        plays.append(NamedPlay(name: "backward-step", level: two.level,
                               state: try Plays.played(two.level, Plays.witnessSteps(two, count: 1)).state))
        plays.append(NamedPlay(name: "largest-bf-084", level: eightyFour.level,
                               state: try Plays.played(eightyFour.level,
                                                       Plays.witnessSteps(eightyFour, count: 4)).state))
        plays.append(NamedPlay(name: "out-of-moves", level: one.level,
                               state: try Plays.played(one.level, outActions).state))
        plays.append(NamedPlay(name: "blocked-crown", level: one.level,
                               state: try Plays.played(one.level, crownActions).state))
        plays.append(NamedPlay(name: "blocked-lid", level: lid.entry.level, state: lid.state))
        plays.append(NamedPlay(name: "solved", level: twentyOne.level,
                               state: try Plays.played(twentyOne.level, Plays.witnessSolve(twentyOne)).state))
        plays.append(NamedPlay(name: "all-100", level: last.level,
                               state: try Plays.played(last.level, Plays.witnessSolve(last)).state))
        plays.append(NamedPlay(name: "aided", level: twentyOne.level,
                               state: try Plays.played(twentyOne.level, Plays.witnessSteps(twentyOne)).state))
        let restarted: [Action] = [Plays.action(one.steps[0], tick: 1), Plays.restart(tick: 2)]
        plays.append(NamedPlay(name: "settings-changed", level: one.level,
                               state: try Plays.played(one.level, restarted).state))
        return plays
    }

    /// The named play `name`.
    static func named(_ name: String, in plays: [NamedPlay]) throws -> NamedPlay {
        for play in plays where play.name == name { return play }
        throw Plays.Failure.missing(name)
    }

    // MARK: - The 12 states

    @Test func restoreAcceptsTheTwelvePlayStates() throws {
        let plays: [NamedPlay] = try Self.namedPlays()
        #expect(plays.count == 12)
        for named in plays {
            #expect(Play.restoreCheck(level: named.level, state: named.state) == .valid, "\(named.name) is valid")
            let restored: Play? = Play(level: named.level, restoring: named.state)
            #expect(restored != nil, "\(named.name) restores")
            guard var play = restored else { continue }
            #expect(play.state == named.state, "\(named.name) restores the same state")
            #expect(play.state.fingerprint == named.state.fingerprint, "\(named.name) fingerprint")
            #expect(play.state.lastTick == named.state.lastTick, "\(named.name) last tick")
            #expect(play.level == named.level, "\(named.name) level")
            // The undo and redo lists start empty after a restore.
            let tick: Int = named.state.lastTick
            let undo: Outcome = play.apply(Plays.undo(tick: tick))
            #expect(undo == Self.refusal(.nothingToUndo), "\(named.name) undo right after a restore")
            let redo: Outcome = play.apply(Plays.redo(tick: tick))
            #expect(redo == Self.refusal(.nothingToRedo), "\(named.name) redo right after a restore")
            #expect(play.state == named.state, "\(named.name) unchanged by the refused undo and redo")
            // The status text round-trips through the parser the save uses.
            let text: String = named.state.status.canonicalText
            #expect(FountainStatus(canonicalText: text) == named.state.status, "\(named.name) \(text)")
        }
    }

    @Test func theTwelveStatesHoldWhatTheirNamesSay() throws {
        let plays: [NamedPlay] = try Self.namedPlays()
        var texts: Set<String> = []
        for named in plays { texts.insert(named.state.status.canonicalText) }
        let lid: NamedPlay = try Self.named("blocked-lid", in: plays)
        let lidText: String = lid.state.status.canonicalText
        print("PROBE lid-contact-state \(lid.level.id) moves=\(lid.state.movesSpent) \(lidText)")
        #expect(Plays.isLidContact(lid.state.status), "the lid-contact state is blocked by a lid")
        #expect(!lid.level.lids.isEmpty)
        #expect(texts == ["playing", "solved", "failed noMovesLeft", "blocked crownUnmet 3", lidText])
        // Every committed status is exactly what the play's commit rule gives at that setting and those moves.
        for named in plays where named.state.status != .playing {
            let committed: FountainStatus = Play.committedStatus(level: named.level, setting: named.state.setting,
                                                                 movesSpent: named.state.movesSpent)
            #expect(committed == named.state.status, "\(named.name)")
        }
        let mid: NamedPlay = try Self.named("mid-bf-081", in: plays)
        #expect(mid.state.movesSpent == 3 && mid.state.lastTick == 3 && mid.state.status == .playing)
        // bf-041: slot 0 from level 1 to 0, slot 1's mode dial wraps from 4 (the last of 2, 4) to 2.
        let modeStep: NamedPlay = try Self.named("mode-step", in: plays)
        #expect(modeStep.state.setting == Plays.setting([[1, 0], [2, 1]]) && modeStep.state.movesSpent == 2)
        let backward: NamedPlay = try Self.named("backward-step", in: plays)
        #expect(backward.state.setting == Plays.setting([[2, 0]]) && backward.state.movesSpent == 1)
        let largest: NamedPlay = try Self.named("largest-bf-084", in: plays)
        #expect(largest.state.setting == Plays.setting([[3, 1], [4, 1], [2, 1], [2, 1]]))
        #expect(largest.level.slots.count == 4 && largest.state.movesSpent == 4)
        let out: NamedPlay = try Self.named("out-of-moves", in: plays)
        #expect(out.state.setting == Plays.setting([[1, -1]]) && out.state.movesSpent == out.level.budget)
        #expect(out.state.status == .failed(.noMovesLeft))
        let crown: NamedPlay = try Self.named("blocked-crown", in: plays)
        #expect(crown.state.setting == Plays.setting([[1, -1]]) && crown.state.movesSpent == 1)
        #expect(crown.state.status == .blocked(.crownUnmet(ring: 3)))
        let solved: NamedPlay = try Self.named("solved", in: plays)
        #expect(solved.state.setting == Plays.setting([[1, 1], [3, 2]]) && solved.state.movesSpent == 3)
        #expect(solved.state.status == .solved)
        let all: NamedPlay = try Self.named("all-100", in: plays)
        #expect(all.level.id == "bf-100" && all.state.status == .solved && all.state.movesSpent == 12)
        let aided: NamedPlay = try Self.named("aided", in: plays)
        #expect(aided.state.status == .playing && aided.state.movesSpent == 3)
        #expect(BesselFountainBasin.judge(aided.level, setting: aided.state.setting).rises, "risen, not committed")
        let settings: NamedPlay = try Self.named("settings-changed", in: plays)
        #expect(settings.state.movesSpent == 0 && settings.state.lastTick == 2)
        #expect(settings.state.setting == settings.level.startSetting && settings.state.status == .playing)
        // Solved and out-of-moves plays refuse a step and a commit after the restore; restart is accepted.
        var solvedPlay: Play = try #require(Play(level: solved.level, restoring: solved.state))
        let tick: Int = solved.state.lastTick
        let solvedStep: Outcome = solvedPlay.apply(Plays.levelStep(0, -1, tick: tick))
        #expect(solvedStep == Self.refusal(.levelEnded))
        let solvedCommit: Outcome = solvedPlay.apply(Plays.commit(tick: tick))
        #expect(solvedCommit == Self.refusal(.levelEnded))
        var outPlay: Play = try #require(Play(level: out.level, restoring: out.state))
        let outStep: Outcome = outPlay.apply(Plays.levelStep(0, 1, tick: out.state.lastTick))
        #expect(outStep == Self.refusal(.levelEnded))
        let restart: Outcome = outPlay.apply(Plays.restart(tick: out.state.lastTick))
        #expect((try? restart.get())?.movesSpent == 0)
        #expect(outPlay.state.setting == out.level.startSetting && outPlay.state.status == .playing)
        // A blocked play goes on after the restore: a step returns to playing, the witness step then solves.
        var crownPlay: Play = try #require(Play(level: crown.level, restoring: crown.state))
        let back: Outcome = crownPlay.apply(Plays.levelStep(0, 1, tick: 3))
        #expect((try? back.get())?.status == .playing)
        let up: Outcome = crownPlay.apply(Plays.levelStep(0, 1, tick: 4))
        #expect((try? up.get())?.movesSpent == 3)
        let win: Outcome = crownPlay.apply(Plays.commit(tick: 5))
        #expect((try? win.get())?.status == .solved)
    }

    @Test func everySolvedCatalogLevelRestores() throws {
        let curriculum: FountainCurriculum = try Plays.loaded.get()
        #expect(curriculum.entries.count == 100)
        var restored: Int = 0
        for entry in curriculum.entries {
            let state: State = try Plays.played(entry.level, Plays.witnessSolve(entry)).state
            #expect(state.status == .solved, "\(entry.level.id)")
            #expect(Play.restoreCheck(level: entry.level, state: state) == .valid, "\(entry.level.id)")
            if Play(level: entry.level, restoring: state)?.state == state { restored += 1 }
        }
        #expect(restored == 100)
    }

    // MARK: - Ticks and history after a restore

    @Test func restoredPlayRefusesAStaleTickAndContinues() throws {
        let plays: [NamedPlay] = try Self.namedPlays()
        var checked: Int = 0
        for named in plays where named.state.lastTick > 0 {
            guard var play = Play(level: named.level, restoring: named.state) else {
                Issue.record("\(named.name) does not restore")
                continue
            }
            // Restart passes the level-ended check, so the tick rule is what refuses it.
            let stale: Outcome = play.apply(Plays.restart(tick: named.state.lastTick - 1))
            #expect(stale == Self.refusal(.staleTick), "\(named.name) stale")
            #expect(play.state == named.state)
            checked += 1
        }
        #expect(checked == 11, "every state but the fresh one has a tick")
        // Mid-level bf-081: a step below the stored tick is stale; undo is refused; the rest of the witness solves.
        let entry: FountainCurriculumEntry = try Plays.entry("bf-081")
        let mid: NamedPlay = try Self.named("mid-bf-081", in: plays)
        var play: Play = try #require(Play(level: mid.level, restoring: mid.state))
        let tick: Int = mid.state.lastTick
        let stale: Outcome = play.apply(Plays.action(entry.steps[3], tick: tick - 1))
        #expect(stale == Self.refusal(.staleTick))
        let firstUndo: Outcome = play.apply(Plays.undo(tick: tick))
        #expect(firstUndo == Self.refusal(.nothingToUndo), "undo right after a restore")
        let moved: Outcome = play.apply(Plays.action(entry.steps[3], tick: tick))
        #expect((try? moved.get())?.movesSpent == 4)
        // Undo of that step returns exactly to the restored state; nothing before the restore is undone.
        let undone: Outcome = play.apply(Plays.undo(tick: tick))
        #expect(undone == .success(mid.state))
        #expect(play.state.fingerprint == mid.state.fingerprint)
        let secondUndo: Outcome = play.apply(Plays.undo(tick: tick))
        #expect(secondUndo == Self.refusal(.nothingToUndo), "nothing before the restore")
        // Redo, then the rest of the witness and the commit: solved with the witness's step count.
        let redone: Outcome = play.apply(Plays.redo(tick: tick))
        #expect((try? redone.get())?.movesSpent == 4)
        var rest: [Action] = []
        for index in 4..<entry.steps.count { rest.append(Plays.action(entry.steps[index], tick: tick + index)) }
        rest.append(Plays.commit(tick: tick + entry.steps.count))
        try Plays.apply(rest, to: &play)
        #expect(play.state.status == .solved && play.state.movesSpent == entry.steps.count)
    }

    // MARK: - Counterexamples and ranges

    @Test func restoreRefusesTheCounterexamples() throws {
        try Self.checkFacts()
        let two: Level = try Plays.level("bf-002")
        // Counterexample 1: bf-002 claimed solved at its start setting (its crown is not passed there).
        #expect(!BesselFountainBasin.judge(two, setting: two.startSetting).rises)
        let claim: State = Plays.state(two, setting: two.startSetting, moves: 0, tick: 0, status: .solved)
        #expect(Play.restoreCheck(level: two, state: claim) == .statusMismatch, "counterexample 1")
        #expect(Play(level: two, restoring: claim) == nil, "counterexample 1")
        let stepped: State = try Plays.played(two, [Plays.levelStep(0, -1, tick: 1)]).state
        #expect(!BesselFountainBasin.judge(two, setting: stepped.setting).rises)
        let steppedClaim: State = Plays.state(two, setting: stepped.setting, moves: 1, tick: 1, status: .solved)
        #expect(Play.restoreCheck(level: two, state: steppedClaim) == .statusMismatch, "counterexample 1, one step")
        // Counterexample 2: bf-084 (start (3, 0), (4, 0), fixed (2, 1), (2, −1); L 2; P 6).
        let level: Level = try Plays.level("bf-084")
        let start: State = Play(level: level).state
        #expect(Play.restoreCheck(level: level, state: start) == .valid)
        let invalid: [(String, [[Int]])] = [
            ("fixed slot 2 at level 0", [[3, 0], [4, 0], [2, 0], [2, -1]]),
            ("fixed slot 2 at level 2", [[3, 0], [4, 0], [2, 2], [2, -1]]),
            ("fixed slot 2 at another mode", [[3, 0], [4, 0], [1, 1], [2, -1]]),
            ("Σ |level| = 7 over pump 6, each within ±2", [[3, 2], [4, 2], [2, 1], [2, -2]]),
            ("Σ |level| = 7 over pump 6, other signs", [[1, -2], [4, 2], [2, 1], [2, 2]]),
            ("Σ |level| = 7 over pump 6, mixed signs", [[3, 2], [4, -2], [2, 1], [2, 2]]),
        ]
        for (name, pairs) in invalid {
            let state: State = Plays.state(level, pairs, moves: 6, tick: 6, status: .playing)
            #expect(Play.restoreCheck(level: level, state: state) == .invalidPlay, "counterexample 2, \(name)")
            #expect(Play(level: level, restoring: state) == nil, "counterexample 2, \(name)")
        }
        // The setting check comes before the status check: a turned fixed slot claimed solved is an invalid play.
        let fixedSolved: State = Plays.state(level, [[3, 0], [4, 0], [2, 0], [2, -1]], moves: 1, tick: 1,
                                             status: .solved)
        #expect(Play.restoreCheck(level: level, state: fixedSolved) == .invalidPlay, "invalid before mismatch")
        // Σ |level| = P exactly (6, fixed slot included) and every level at ±L are accepted.
        let valid: [(String, [[Int]])] = [
            ("Σ |level| = P", [[3, 2], [4, 2], [2, 1], [2, -1]]),
            ("Σ |level| = P, other signs", [[1, -2], [4, -1], [2, 1], [2, 2]]),
            ("slot 0 at +L", [[3, 2], [4, 0], [2, 1], [2, -1]]),
            ("slot 0 at −L in its other mode", [[1, -2], [4, 0], [2, 1], [2, -1]]),
            ("slot 1 at −L", [[3, 0], [4, -2], [2, 1], [2, -1]]),
            ("slot 3 at −L", [[3, 0], [4, 0], [2, 1], [2, -2]]),
            ("every adjustable level 0", [[3, 0], [4, 0], [2, 1], [2, 0]]),
        ]
        for (name, pairs) in valid {
            let state: State = Plays.state(level, pairs, moves: 6, tick: 6, status: .playing)
            #expect(Play.restoreCheck(level: level, state: state) == .valid, "\(name)")
            #expect(Play(level: level, restoring: state)?.state == state, "\(name)")
        }
    }

    @Test func restoreRefusesOutOfRangeValues() throws {
        try Self.checkFacts()
        let level: Level = try Plays.level("bf-084")
        let other: Level = try Plays.level("bf-083")
        let limit: Int = level.limit
        #expect(other.fingerprint != level.fingerprint)
        var invalid: [(String, State)] = []
        invalid.append(("one term too few",
                        Plays.state(level, [[3, 0], [4, 0], [2, 1]], moves: 0, tick: 0, status: .playing)))
        invalid.append(("one term too many",
                        Plays.state(level, [[3, 0], [4, 0], [2, 1], [2, -1], [2, 0]], moves: 0, tick: 0,
                                    status: .playing)))
        invalid.append(("no terms", Plays.state(level, [], moves: 0, tick: 0, status: .playing)))
        invalid.append(("amplitude slot 1 at another mode",
                        Plays.state(level, [[3, 0], [2, 0], [2, 1], [2, -1]], moves: 0, tick: 0, status: .playing)))
        invalid.append(("amplitude slot 3 at another mode",
                        Plays.state(level, [[3, 0], [4, 0], [2, 1], [4, -1]], moves: 0, tick: 0, status: .playing)))
        invalid.append(("full slot 0 at a mode outside its list",
                        Plays.state(level, [[2, 0], [4, 0], [2, 1], [2, -1]], moves: 1, tick: 1, status: .playing)))
        invalid.append(("full slot 0 at mode 0",
                        Plays.state(level, [[0, 0], [4, 0], [2, 1], [2, -1]], moves: 1, tick: 1, status: .playing)))
        invalid.append(("slot 0 at L + 1",
                        Plays.state(level, [[3, limit + 1], [4, 0], [2, 1], [2, -1]], moves: 3, tick: 3,
                                    status: .playing)))
        invalid.append(("slot 3 at −(L + 1)",
                        Plays.state(level, [[3, 0], [4, 0], [2, 1], [2, -(limit + 1)]], moves: 2, tick: 2,
                                    status: .playing)))
        invalid.append(("moves above the budget",
                        Plays.state(level, setting: level.startSetting, moves: level.budget + 1, tick: 9,
                                    status: .playing)))
        invalid.append(("negative moves",
                        Plays.state(level, setting: level.startSetting, moves: -1, tick: 1, status: .playing)))
        invalid.append(("a negative tick",
                        Plays.state(level, setting: level.startSetting, moves: 0, tick: -1, status: .playing)))
        // bf-083's start state given to bf-084, and bf-084's start setting under bf-083's fingerprint.
        invalid.append(("another level's state", Play(level: other).state))
        invalid.append(("another level's fingerprint",
                        State(levelFingerprint: other.fingerprint, setting: level.startSetting, movesSpent: 0,
                              lastTick: 0, status: .playing)))
        invalid.append(("an empty fingerprint",
                        State(levelFingerprint: "", setting: level.startSetting, movesSpent: 0, lastTick: 0,
                              status: .playing)))
        for (name, state) in invalid {
            #expect(Play.restoreCheck(level: level, state: state) == .invalidPlay, "\(name)")
            #expect(Play(level: level, restoring: state) == nil, "\(name)")
        }
        // bf-001 (L 1, P 1): level ±L is also Σ |level| = P; both are reached by one step and accepted.
        let one: Level = try Plays.level("bf-001")
        for direction in [1, -1] {
            let reached: State = try Plays.played(one, [Plays.levelStep(0, direction, tick: 1)]).state
            #expect(reached.setting == Plays.setting([[1, direction]]))
            #expect(Play.restoreCheck(level: one, state: reached) == .valid, "bf-001 at \(direction)")
            #expect(Play(level: one, restoring: reached)?.state == reached)
            let beyond: State = Plays.state(one, [[1, 2 * direction]], moves: 2, tick: 2, status: .playing)
            #expect(Play.restoreCheck(level: one, state: beyond) == .invalidPlay, "bf-001 at \(2 * direction)")
        }
        // Every move of the budget spent, still playing, is accepted; so is a large tick.
        let atBudget: State = Plays.state(one, [[1, -1]], moves: one.budget, tick: 20, status: .playing)
        #expect(Play.restoreCheck(level: one, state: atBudget) == .valid, "playing at the budget")
        let late: State = Plays.state(one, [[1, 0]], moves: 0, tick: 1_000_000, status: .playing)
        #expect(Play.restoreCheck(level: one, state: late) == .valid, "a large tick")
    }

    @Test func restoreAcceptsEveryOneDialStepFromTheStart() throws {
        try Self.checkFacts()
        let dials: [FountainDial] = [.mode, .level]
        for id in ["bf-081", "bf-084"] {
            let level: Level = try Plays.level(id)
            let start: FountainSetting = level.startSetting
            var accepted: Int = 0
            var refusedWritten: Int = 0
            for slot in 0..<level.slots.count {
                for dial in dials {
                    for direction in [1, -1] {
                        let result: Result<FountainSetting, FountainRejectReason> = Play.stepped(
                            level, setting: start, slot: slot, dial: dial, direction: direction)
                        let name: String = "\(id) slot \(slot) \(dial.rawValue) \(direction)"
                        switch result {
                        case .success(let setting):
                            // The play reaches the same state by that step.
                            let played: State = try Plays.played(level, [Plays.step(slot, dial, direction, tick: 1)])
                                .state
                            #expect(played.setting == setting, "\(name)")
                            #expect(Play.restoreCheck(level: level, state: played) == .valid, "\(name)")
                            #expect(Play(level: level, restoring: played)?.state == played, "\(name)")
                            accepted += 1
                        case .failure(let reason):
                            // A level step past ±L or over the pump, written out by hand, is an invalid play.
                            guard dial == .level && (reason == .levelLimit || reason == .pumpOverrun) else { continue }
                            var terms: [DrumTerm] = start.slots
                            terms[slot] = DrumTerm(mode: terms[slot].mode, level: terms[slot].level + direction)
                            let written: State = Plays.state(level, setting: FountainSetting(slots: terms), moves: 1,
                                                             tick: 1, status: .playing)
                            #expect(Play.restoreCheck(level: level, state: written) == .invalidPlay, "\(name)")
                            refusedWritten += 1
                        }
                    }
                }
            }
            print("PROBE one-step-settings \(id) accepted=\(accepted) refused-written=\(refusedWritten)")
            #expect(accepted >= 4, "\(id) has several one-step neighbours")
        }
    }

    @Test func restoreRefusesStatusesTheCommitRuleDoesNotGive() throws {
        try Self.checkFacts()
        let entry: FountainCurriculumEntry = try Plays.entry("bf-001")
        let level: Level = entry.level
        let low: [[Int]] = [[1, -1]]
        let crown3: FountainStatus = .blocked(.crownUnmet(ring: 3))
        #expect(BesselFountainBasin.judge(level, setting: Plays.setting(low)).reason == .crownUnmet(ring: 3))
        // A blocked status with every move spent: a commit there fails out of moves.
        let spent: State = Plays.state(level, low, moves: level.budget, tick: 6, status: crown3)
        #expect(Play.restoreCheck(level: level, state: spent) == .statusMismatch, "blocked with every move spent")
        #expect(Play(level: level, restoring: spent) == nil)
        let spentFailed: State = Plays.state(level, low, moves: level.budget, tick: 6, status: .failed(.noMovesLeft))
        #expect(Play.restoreCheck(level: level, state: spentFailed) == .valid, "noMovesLeft at the budget")
        let blocked: State = Plays.state(level, low, moves: 1, tick: 2, status: crown3)
        #expect(Play.restoreCheck(level: level, state: blocked) == .valid, "blocked crownUnmet 3 with moves left")
        // Statuses the commit rule does not give at level −1 with 1 move spent.
        let mismatches: [(String, FountainStatus)] = [
            ("noMovesLeft with moves left", .failed(.noMovesLeft)),
            ("impossible on a solvable level", .failed(.impossible)),
            ("a crown ring the level does not have", .blocked(.crownUnmet(ring: 0))),
            ("a ring beyond the basin", .blocked(.crownUnmet(ring: 9))),
            ("a lid the level does not have", .blocked(.lidContact(lid: 0, ring: 3))),
            ("solved where the crown is unmet", .solved),
        ]
        for (name, status) in mismatches {
            let state: State = Plays.state(level, low, moves: 1, tick: 2, status: status)
            #expect(Play.restoreCheck(level: level, state: state) == .statusMismatch, "\(name) \(status.canonicalText)")
            #expect(Play(level: level, restoring: state) == nil, "\(name)")
        }
        // At the witness's setting the commit solves: solved is valid with moves left and at the budget; a blocked or
        // failed status there is a mismatch.
        let high: FountainSetting = try Plays.played(level, Plays.witnessSteps(entry)).state.setting
        #expect(high == Plays.setting([[1, 1]]))
        #expect(BesselFountainBasin.judge(level, setting: high).rises)
        let valid: [State] = [
            Plays.state(level, setting: high, moves: 1, tick: 2, status: .solved),
            Plays.state(level, setting: high, moves: level.budget, tick: 6, status: .solved),
            Plays.state(level, setting: high, moves: 1, tick: 1, status: .playing),
        ]
        for state in valid {
            #expect(Play.restoreCheck(level: level, state: state) == .valid, "\(state.status.canonicalText)")
        }
        let wrong: [State] = [
            Plays.state(level, setting: high, moves: 1, tick: 2, status: crown3),
            Plays.state(level, setting: high, moves: level.budget, tick: 6, status: .failed(.noMovesLeft)),
        ]
        for state in wrong {
            #expect(Play.restoreCheck(level: level, state: state) == .statusMismatch, "\(state.status.canonicalText)")
        }
        // The commit rule the check uses is the play's own: equal to what a commit gives.
        let committed: State = try Plays.played(level, [Plays.commit(tick: 1)]).state
        #expect(committed.status == Play.committedStatus(level: level, setting: level.startSetting, movesSpent: 0))
        #expect(Play.committedStatus(level: level, setting: Plays.setting(low), movesSpent: level.budget)
                    == .failed(.noMovesLeft))
        #expect(Play.committedStatus(level: level, setting: high, movesSpent: level.budget) == .solved)
    }

    // MARK: - Status text

    @Test func statusTextInvertsForEveryCase() {
        var statuses: [FountainStatus] = [.playing, .solved, .failed(.noMovesLeft), .failed(.impossible)]
        let numbers: [Int] = [0, 1, 3, 10, 16]
        for number in numbers {
            statuses.append(.blocked(.crownUnmet(ring: number)))
            statuses.append(.blocked(.lidContact(lid: number % 4, ring: number)))
        }
        #expect(statuses.count == 14)
        for status in statuses {
            #expect(FountainStatus(canonicalText: status.canonicalText) == status, "\(status.canonicalText)")
        }
        #expect(FountainStatus.blocked(.crownUnmet(ring: 3)).canonicalText == "blocked crownUnmet 3")
        #expect(FountainStatus.blocked(.lidContact(lid: 1, ring: 12)).canonicalText == "blocked lidContact 1 12")
        #expect(FountainStatus(canonicalText: "blocked lidContact 0 2") == .blocked(.lidContact(lid: 0, ring: 2)))
        #expect(FountainStatus(canonicalText: "failed impossible") == .failed(.impossible))
        #expect(FountainStatus(canonicalText: "failed noMovesLeft") == .failed(.noMovesLeft))
        #expect(FountainStatus(canonicalText: "playing") == .playing)
        #expect(FountainStatus(canonicalText: "solved") == .solved)
    }

    @Test func unknownStatusTextsAreRefused() {
        let unknown: [String] = [
            "blocked crownUnmet 03", "blocked lidContact -1 2", "Solved", "failed bored", "", "solved ", " solved",
            "PLAYING", "won", "solved\n", "blocked", "blocked crownUnmet", "blocked crownUnmet 0 0",
            "blocked crownUnmet +1", "blocked crownUnmet 1.0", "blocked crownUnmet x", "blocked  crownUnmet 3",
            "blocked crownUnmet  3", "blocked crownunmet 3", "blocked CrownUnmet 3", "blocked crownUnmet -3",
            "blocked crownUnmet 99999999999999999999", "blocked lidContact", "blocked lidContact 0",
            "blocked lidContact 0 1 0", "blocked lidContact 00 1", "blocked lidContact 0 -1", "blocked lidContact 0 +1",
            "blocked lidContact 0  1", "blocked pinUnmet 0 0", "crownUnmet 3", "lidContact 0 0", "failed",
            "failed other", "failed NoMovesLeft", "failed noMovesLeft ", "failed  impossible", "failed noMovesLeft 1",
            "playing 0",
        ]
        for text in unknown {
            #expect(FountainStatus(canonicalText: text) == nil, "\(text.debugDescription) is not a status")
        }
    }
}
