// GradientLocksmithPlayRestoreTests — feature R03-G06-08 T-R03G0608-009 (agent G) (FR-R03G0608-002; US1;
// clarifications "Stored status", "Valid offsets", Q1 and Q3; counterexamples 1 and 2; research §0, D3, D10;
// data-model "Play object" and "Play status text"). Written before the code it proves (agent E's
// `restoreCheck(level:state:)`, `init?(level:restoring:)`, public `LockStatus.canonicalText` and
// `LockStatus(canonicalText:)`).
// - The checked restore accepts the 12 play states of US1, each built here by really playing catalog witnesses and
//   the named turns of research D10 (never hand-written offsets): fresh gl-001; gl-081 after 3 witness turns; gl-041
//   after its first witness turn (wheel 1 drags geared wheel 2); gl-002 after its first witness turn (direction −1);
//   gl-082 after 5 witness turns; gl-001 five turns of wheel 1 by −1, then a commit (`failed noMovesLeft`); gl-001 one
//   turn of wheel 1 by −1, then a commit (`blocked pinUnmet 0 0`); the conflict state found by the rule of
//   clarification Q3 (gl-021: its witness minus the last turn, then a commit, `blocked conflict 1 0`); gl-021's
//   witness, then a commit (solved); all 100 solved (gl-100's witness; every one of the 100 is also checked on its
//   own); aided (gl-021 after its witness turns, no commit: the ladder and the aided flag live in the session, the
//   play is the play, here `playing` at an open setting); changed settings (gl-001 after a turn and a restart: the
//   settings live in the save, not in the play). A restored play equals the stored state, refuses an undo right after
//   the restore as `nothingToUndo`, refuses an action below the stored last tick as `staleTick` and goes on from there.
// - It refuses counterexample 1 (gl-002 claimed solved at its start offsets: `statusMismatch`) and counterexample 2
//   (gl-041's fixed wheel 0 turned; its geared wheel 2 one step out of step with wheel 1: `invalidPlay`); a wrong
//   offset count, offsets S and −1, moves above the budget, negative moves, a negative tick and another level's
//   fingerprint (`invalidPlay`); a blocked status with every move spent and every other status the commit rule does
//   not give (`statusMismatch`). It accepts offset S − 1 on a free wheel and every offset the drive tree reaches on
//   gl-081 and gl-082 (each free wheel turned by k, the geared followers dragged; every combination within the budget).
// - `LockStatus(canonicalText:)` inverts `canonicalText` for every case and refuses "blocked pinUnmet 01 0",
//   "blocked conflict -1 2", "Solved", "failed bored" and other strings.
// Catalog facts used (read from Core/Resources/GradientLocksmithCurriculum.json on 2026-12-06 and re-checked by the
// tests before they are relied on): gl-001 is S 4, budget 5, wheel 0 fixed, wheel 1 free at start 0, one pin (0, 0),
// witness [1, +1]; gl-002 is S 5, budget 6, wheel 1 free at start 4, witness [1, −1] [1, −1]; gl-021 is S 5, budget 6,
// wheels fixed, free, free, witness [1, +1] [1, +1] [2, −1]; gl-041 is S 7, budget 7, wheel 0 fixed, wheel 1 free at
// start 6, wheel 2 geared on wheel 1 (sign +1) at start 2, wheel 3 free, witness [1, +1] × 3, [3, −1]; gl-081 is S 9,
// budget 9, free wheels 1, 3, 4, wheel 2 geared on 1 (+1), wheel 5 geared on 4 (−1), a 7-turn witness; gl-082 is S 12,
// budget 14, free wheels 1, 2, 5, fixed wheels 0 and 4, wheel 3 geared on 2 (−1), a 12-turn witness.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GradientLocksmithCore

/// Catalog plays shared by the R03-G06-08 restore and solutions tests: the bundled curriculum, witness actions and
/// states built by really playing.
enum LockCatalogPlays {
    typealias Action = GradientLocksmithAction
    typealias Play = GradientLocksmithPlay
    typealias State = GradientLocksmithState
    typealias Level = GradientLocksmithLevel

    enum Failure: Error, Sendable {
        case missing(String)
        case refused(String)
        case unexpected(String)
    }

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<LockCurriculum, LockCurriculumError> = {
        do throws(LockCurriculumError) {
            return .success(try LockCurriculum.load())
        } catch {
            return .failure(error)
        }
    }()

    /// The catalog entry `id`.
    static func entry(_ id: String) throws -> LockCurriculumEntry {
        let curriculum: LockCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw Failure.missing("level \(id)")
    }

    /// The catalog level `id`.
    static func level(_ id: String) throws -> Level {
        try entry(id).level
    }

    /// A turn of `wheel` by `direction` at `tick` with its canonical control id.
    static func turn(_ wheel: Int, _ direction: Int, tick: Int) -> Action {
        .turn(wheel: wheel, direction: direction, control: Action.controlID(wheel: wheel), tick: tick)
    }

    /// A commit at `tick` with its canonical control id.
    static func commit(tick: Int) -> Action { .commit(control: "commit", tick: tick) }

    /// An undo at `tick` with its canonical control id.
    static func undo(tick: Int) -> Action { .undo(control: "undo", tick: tick) }

    /// A redo at `tick` with its canonical control id.
    static func redo(tick: Int) -> Action { .redo(control: "redo", tick: tick) }

    /// A restart at `tick` with its canonical control id.
    static func restart(tick: Int) -> Action { .restart(control: "restart", tick: tick) }

    /// The play action of a witness turn at `tick`.
    static func action(_ move: LockMove, tick: Int) -> Action {
        turn(move.wheel, move.direction, tick: tick)
    }

    /// The first `count` witness turns of `entry` (all when nil) as play actions, ticks from `firstTick` upwards.
    static func witnessTurns(_ entry: LockCurriculumEntry, count: Int? = nil, firstTick: Int = 1) -> [Action] {
        let taken: Int = min(count ?? entry.turns.count, entry.turns.count)
        var actions: [Action] = []
        for index in 0..<taken { actions.append(action(entry.turns[index], tick: firstTick + index)) }
        return actions
    }

    /// Every witness turn of `entry`, ticks 1 … n, then the commit at tick n + 1.
    static func witnessSolve(_ entry: LockCurriculumEntry) -> [Action] {
        var actions: [Action] = witnessTurns(entry)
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

    /// A state of `level` at `offsets` (written as given, for the refused cases).
    static func state(_ level: Level, _ offsets: [Int], moves: Int, tick: Int, status: LockStatus) -> State {
        State(levelFingerprint: level.fingerprint, offsets: LockOffsets(wheels: offsets), movesSpent: moves,
              lastTick: tick, status: status)
    }

    /// `value` reduced into 0 … modulus − 1.
    static func reduced(_ value: Int, _ modulus: Int) -> Int {
        let remainder: Int = value % modulus
        return remainder < 0 ? remainder + modulus : remainder
    }

    /// The conflict state of clarification Q3: the first catalog level, in catalog order, whose witness minus its last
    /// turn, then a commit, judges `blocked conflict`; else the first level where one extra turn of the witness's last
    /// wheel (in its direction), then a commit, does. Nil when neither rule finds one.
    static func conflictState() throws -> (entry: LockCurriculumEntry, actions: [Action], state: State)? {
        let curriculum: LockCurriculum = try loaded.get()
        for entry in curriculum.entries {
            let count: Int = entry.turns.count - 1
            var actions: [Action] = witnessTurns(entry, count: count)
            actions.append(commit(tick: count + 1))
            let state: State = try played(entry.level, actions).state
            if case .blocked(.conflict) = state.status { return (entry: entry, actions: actions, state: state) }
        }
        for entry in curriculum.entries {
            guard let last = entry.turns.last, entry.turns.count + 1 <= entry.level.budget else { continue }
            var actions: [Action] = witnessTurns(entry)
            actions.append(action(last, tick: actions.count + 1))
            actions.append(commit(tick: actions.count + 1))
            let state: State = try played(entry.level, actions).state
            if case .blocked(.conflict) = state.status { return (entry: entry, actions: actions, state: state) }
        }
        return nil
    }
}

@Suite struct GradientLocksmithPlayRestoreTests {
    typealias Action = GradientLocksmithAction
    typealias Play = GradientLocksmithPlay
    typealias State = GradientLocksmithState
    typealias Level = GradientLocksmithLevel
    typealias Plays = LockCatalogPlays
    typealias Outcome = Result<GradientLocksmithState, ActionRejected>

    /// One named play state of the 12 and its level.
    struct NamedPlay: Sendable {
        let name: String
        let level: Level
        let state: State
    }

    /// The refusal of `reason` with no cue (stale tick, nothing to undo or redo, level ended).
    static func refusal(_ reason: LockRejectReason) -> Outcome {
        .failure(ActionRejected(reason: reason, cue: .none))
    }

    /// Checks the catalog facts the tests rely on (file header).
    static func checkFacts() throws {
        let one: Level = try Plays.level("gl-001")
        #expect(one.sectors == 4 && one.budget == 5 && one.wheels.count == 2 && one.pins.count == 1)
        #expect(one.wheels[0].kind == .fixed && one.wheels[1].kind == .free && one.wheels[1].start == 0)
        #expect(one.pins[0].seam == 0 && one.pins[0].spoke == 0)
        #expect(try Plays.entry("gl-001").turns == [LockMove(wheel: 1, direction: 1)])
        let two: LockCurriculumEntry = try Plays.entry("gl-002")
        #expect(two.level.sectors == 5 && two.level.budget == 6 && two.level.wheels[1].start == 4)
        #expect(two.turns.first == LockMove(wheel: 1, direction: -1), "gl-002's first witness turn is −1")
        let fortyOne: LockCurriculumEntry = try Plays.entry("gl-041")
        let level41: Level = fortyOne.level
        #expect(level41.sectors == 7 && level41.wheels.count == 4)
        #expect(level41.wheels[0].kind == .fixed && level41.wheels[1].kind == .free && level41.wheels[3].kind == .free)
        #expect(level41.wheels[2].kind == .geared && level41.wheels[2].driver == 1 && level41.wheels[2].sign == 1)
        #expect(fortyOne.turns.first == LockMove(wheel: 1, direction: 1))
        let eightyOne: Level = try Plays.level("gl-081")
        #expect(eightyOne.sectors == 9 && eightyOne.budget == 9 && eightyOne.freeWheels == [1, 3, 4])
        #expect(try Plays.entry("gl-081").turns.count >= 4)
        let eightyTwo: LockCurriculumEntry = try Plays.entry("gl-082")
        #expect(eightyTwo.level.sectors == 12 && eightyTwo.level.budget == 14)
        #expect(eightyTwo.level.freeWheels == [1, 2, 5] && eightyTwo.turns.count >= 5)
        let twentyOne: LockCurriculumEntry = try Plays.entry("gl-021")
        #expect(twentyOne.turns.count == 3 && twentyOne.level.budget == 6)
    }

    /// The 12 play states of US1 (file header), each built by playing.
    static func namedPlays() throws -> [NamedPlay] {
        try checkFacts()
        let one: LockCurriculumEntry = try Plays.entry("gl-001")
        let two: LockCurriculumEntry = try Plays.entry("gl-002")
        let twentyOne: LockCurriculumEntry = try Plays.entry("gl-021")
        let fortyOne: LockCurriculumEntry = try Plays.entry("gl-041")
        let eightyOne: LockCurriculumEntry = try Plays.entry("gl-081")
        let eightyTwo: LockCurriculumEntry = try Plays.entry("gl-082")
        let last: LockCurriculumEntry = try Plays.entry("gl-100")
        // gl-001 out of moves: five turns of wheel 1 by −1 (offset 3 at 5 of 5 moves), then the commit.
        var outActions: [Action] = []
        for index in 0..<5 { outActions.append(Plays.turn(1, -1, tick: index + 1)) }
        outActions.append(Plays.commit(tick: 6))
        // gl-001 blocked by its unmet pin: one turn of wheel 1 by −1, then the commit.
        let pinActions: [Action] = [Plays.turn(1, -1, tick: 1), Plays.commit(tick: 2)]
        guard let conflict = try Plays.conflictState() else {
            throw Plays.Failure.missing("no conflict state by the rule of clarification Q3")
        }
        var plays: [NamedPlay] = []
        plays.append(NamedPlay(name: "fresh", level: one.level, state: Play(level: one.level).state))
        plays.append(NamedPlay(name: "mid-gl-081", level: eightyOne.level,
                               state: try Plays.played(eightyOne.level,
                                                       Plays.witnessTurns(eightyOne, count: 3)).state))
        plays.append(NamedPlay(name: "geared-dragged", level: fortyOne.level,
                               state: try Plays.played(fortyOne.level, Plays.witnessTurns(fortyOne, count: 1)).state))
        plays.append(NamedPlay(name: "backward-turn", level: two.level,
                               state: try Plays.played(two.level, Plays.witnessTurns(two, count: 1)).state))
        plays.append(NamedPlay(name: "largest-gl-082", level: eightyTwo.level,
                               state: try Plays.played(eightyTwo.level,
                                                       Plays.witnessTurns(eightyTwo, count: 5)).state))
        plays.append(NamedPlay(name: "out-of-moves", level: one.level,
                               state: try Plays.played(one.level, outActions).state))
        plays.append(NamedPlay(name: "blocked-pin", level: one.level,
                               state: try Plays.played(one.level, pinActions).state))
        plays.append(NamedPlay(name: "blocked-conflict", level: conflict.entry.level, state: conflict.state))
        plays.append(NamedPlay(name: "solved", level: twentyOne.level,
                               state: try Plays.played(twentyOne.level, Plays.witnessSolve(twentyOne)).state))
        plays.append(NamedPlay(name: "all-100", level: last.level,
                               state: try Plays.played(last.level, Plays.witnessSolve(last)).state))
        plays.append(NamedPlay(name: "aided", level: twentyOne.level,
                               state: try Plays.played(twentyOne.level, Plays.witnessTurns(twentyOne)).state))
        let restarted: [Action] = [Plays.action(one.turns[0], tick: 1), Plays.restart(tick: 2)]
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
            // The undo and redo histories start empty after a restore.
            let tick: Int = named.state.lastTick
            let undo: Outcome = play.apply(Plays.undo(tick: tick))
            #expect(undo == Self.refusal(.nothingToUndo), "\(named.name) undo right after a restore")
            let redo: Outcome = play.apply(Plays.redo(tick: tick))
            #expect(redo == Self.refusal(.nothingToRedo), "\(named.name) redo right after a restore")
            #expect(play.state == named.state, "\(named.name) unchanged by the refused undo and redo")
            // The status text round-trips through the parser the save uses.
            let text: String = named.state.status.canonicalText
            #expect(LockStatus(canonicalText: text) == named.state.status, "\(named.name) \(text)")
        }
    }

    @Test func theTwelveStatesHoldWhatTheirNamesSay() throws {
        let plays: [NamedPlay] = try Self.namedPlays()
        var texts: Set<String> = []
        for named in plays { texts.insert(named.state.status.canonicalText) }
        let conflict: NamedPlay = try Self.named("blocked-conflict", in: plays)
        let conflictText: String = conflict.state.status.canonicalText
        #expect(texts == ["playing", "solved", "failed noMovesLeft", "blocked pinUnmet 0 0", conflictText])
        // The conflict rule finds gl-021 (its witness minus the last turn): checked read-only on 2026-12-06.
        print("PROBE conflict-state \(conflict.level.id) \(conflictText)")
        #expect(conflict.level.id == "gl-021" && conflictText == "blocked conflict 1 0")
        #expect(conflict.state.movesSpent == 2)
        // Every committed status is exactly what the play's commit rule gives at those offsets and moves.
        for named in plays where named.state.status != .playing {
            let committed: LockStatus = Play.committedStatus(level: named.level, offsets: named.state.offsets,
                                                             movesSpent: named.state.movesSpent)
            #expect(committed == named.state.status, "\(named.name)")
        }
        let mid: NamedPlay = try Self.named("mid-gl-081", in: plays)
        #expect(mid.state.movesSpent == 3 && mid.state.lastTick == 3 && mid.state.status == .playing)
        let dragged: NamedPlay = try Self.named("geared-dragged", in: plays)
        // gl-041: wheel 1 from 6 to 0 (S 7) drags geared wheel 2 from 2 to 3.
        #expect(dragged.state.offsets.wheels == [0, 0, 3, 0] && dragged.state.movesSpent == 1)
        let backward: NamedPlay = try Self.named("backward-turn", in: plays)
        #expect(backward.state.offsets.wheels == [0, 3] && backward.state.movesSpent == 1)
        let largest: NamedPlay = try Self.named("largest-gl-082", in: plays)
        #expect(largest.level.wheels.count == 6 && largest.state.movesSpent == 5)
        let out: NamedPlay = try Self.named("out-of-moves", in: plays)
        #expect(out.state.offsets.wheels == [0, 3] && out.state.movesSpent == out.level.budget)
        #expect(out.state.status == .failed(.noMovesLeft))
        let pin: NamedPlay = try Self.named("blocked-pin", in: plays)
        #expect(pin.state.offsets.wheels == [0, 3] && pin.state.movesSpent == 1)
        #expect(pin.state.status == .blocked(.pinUnmet(seam: 0, spoke: 0)))
        let aided: NamedPlay = try Self.named("aided", in: plays)
        #expect(aided.state.status == .playing && aided.state.movesSpent == 3)
        #expect(GradientLocksmithLock.judge(aided.level, offsets: aided.state.offsets).isOpen, "open, not committed")
        let settings: NamedPlay = try Self.named("settings-changed", in: plays)
        #expect(settings.state.movesSpent == 0 && settings.state.lastTick == 2)
        #expect(settings.state.offsets == settings.level.startOffsets)
        // Solved and out-of-moves plays refuse a turn and a commit after the restore; restart is accepted.
        let solved: NamedPlay = try Self.named("solved", in: plays)
        var solvedPlay: Play = try #require(Play(level: solved.level, restoring: solved.state))
        let tick: Int = solved.state.lastTick
        let solvedTurn: Outcome = solvedPlay.apply(Plays.turn(1, 1, tick: tick))
        #expect(solvedTurn == Self.refusal(.levelEnded))
        let solvedCommit: Outcome = solvedPlay.apply(Plays.commit(tick: tick))
        #expect(solvedCommit == Self.refusal(.levelEnded))
        var outPlay: Play = try #require(Play(level: out.level, restoring: out.state))
        let outTurn: Outcome = outPlay.apply(Plays.turn(1, 1, tick: out.state.lastTick))
        #expect(outTurn == Self.refusal(.levelEnded))
        let restart: Outcome = outPlay.apply(Plays.restart(tick: out.state.lastTick))
        #expect((try? restart.get())?.movesSpent == 0)
        #expect(outPlay.state.offsets == out.level.startOffsets && outPlay.state.status == .playing)
    }

    @Test func everySolvedCatalogLevelRestores() throws {
        let curriculum: LockCurriculum = try Plays.loaded.get()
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
        // Mid-level gl-081: a turn below the stored tick is stale; undo is refused; the rest of the witness solves.
        let entry: LockCurriculumEntry = try Plays.entry("gl-081")
        let mid: NamedPlay = try Self.named("mid-gl-081", in: plays)
        var play: Play = try #require(Play(level: mid.level, restoring: mid.state))
        let tick: Int = mid.state.lastTick
        let stale: Outcome = play.apply(Plays.action(entry.turns[3], tick: tick - 1))
        #expect(stale == Self.refusal(.staleTick))
        let firstUndo: Outcome = play.apply(Plays.undo(tick: tick))
        #expect(firstUndo == Self.refusal(.nothingToUndo), "undo right after a restore")
        let moved: Outcome = play.apply(Plays.action(entry.turns[3], tick: tick))
        #expect((try? moved.get())?.movesSpent == 4)
        // Undo of that turn returns exactly to the restored state; nothing before the restore is undone.
        let undone: Outcome = play.apply(Plays.undo(tick: tick))
        #expect(undone == .success(mid.state))
        #expect(play.state.fingerprint == mid.state.fingerprint)
        let secondUndo: Outcome = play.apply(Plays.undo(tick: tick))
        #expect(secondUndo == Self.refusal(.nothingToUndo), "nothing before the restore")
        // Redo, then the rest of the witness and the commit: solved with the witness's turn count.
        let redone: Outcome = play.apply(Plays.redo(tick: tick))
        #expect((try? redone.get())?.movesSpent == 4)
        var rest: [Action] = []
        for index in 4..<entry.turns.count { rest.append(Plays.action(entry.turns[index], tick: tick + index)) }
        rest.append(Plays.commit(tick: tick + entry.turns.count))
        try Plays.apply(rest, to: &play)
        #expect(play.state.status == .solved && play.state.movesSpent == entry.turns.count)
    }

    // MARK: - Counterexamples and ranges

    @Test func restoreRefusesTheCounterexamples() throws {
        try Self.checkFacts()
        let two: Level = try Plays.level("gl-002")
        // Counterexample 1: gl-002 claimed solved at its start offsets (a pin is unmet there).
        let startJudgement: LockJudgement = GradientLocksmithLock.judge(two, offsets: two.startOffsets)
        #expect(!startJudgement.isOpen)
        let claim: State = Plays.state(two, two.startOffsets.wheels, moves: 0, tick: 0, status: .solved)
        #expect(Play.restoreCheck(level: two, state: claim) == .statusMismatch, "counterexample 1")
        #expect(Play(level: two, restoring: claim) == nil, "counterexample 1")
        let turned: State = try Plays.played(two, [Plays.turn(1, -1, tick: 1)]).state
        let turnedClaim: State = Plays.state(two, turned.offsets.wheels, moves: 1, tick: 1, status: .solved)
        #expect(Play.restoreCheck(level: two, state: turnedClaim) == .statusMismatch, "counterexample 1, one turn")
        // Counterexample 2: gl-041 after its first witness turn is (0, 0, 3, 0).
        let level: Level = try Plays.level("gl-041")
        let base: State = try Plays.played(level, [Plays.turn(1, 1, tick: 1)]).state
        #expect(base.offsets.wheels == [0, 0, 3, 0])
        #expect(Play.restoreCheck(level: level, state: base) == .valid)
        let invalid: [(String, [Int])] = [
            ("fixed wheel 0 turned", [1, 0, 3, 0]),
            ("fixed wheel 0 at S − 1", [6, 0, 3, 0]),
            ("geared wheel 2 one step ahead of wheel 1", [0, 0, 4, 0]),
            ("geared wheel 2 one step behind wheel 1", [0, 0, 2, 0]),
            ("wheel 1 turned without dragging wheel 2", [0, 1, 3, 0]),
            ("geared wheel 2 at its congruent offset plus S", [0, 0, 10, 0]),
        ]
        for (name, offsets) in invalid {
            let state: State = Plays.state(level, offsets, moves: 1, tick: 1, status: .playing)
            #expect(Play.restoreCheck(level: level, state: state) == .invalidPlay, "counterexample 2, \(name)")
            #expect(Play(level: level, restoring: state) == nil, "counterexample 2, \(name)")
        }
        // Range checks come before the status check: an out-of-step gear claimed solved is an invalid play.
        let gearSolved: State = Plays.state(level, [0, 0, 4, 0], moves: 1, tick: 1, status: .solved)
        #expect(Play.restoreCheck(level: level, state: gearSolved) == .invalidPlay, "invalid before mismatch")
        // The free wheel 3 (no follower) anywhere in 0 … S − 1 is accepted.
        for offset in 0..<level.sectors {
            let state: State = Plays.state(level, [0, 0, 3, offset], moves: 2, tick: 2, status: .playing)
            #expect(Play.restoreCheck(level: level, state: state) == .valid, "wheel 3 at \(offset)")
        }
    }

    @Test func restoreRefusesOutOfRangeValues() throws {
        try Self.checkFacts()
        let level: Level = try Plays.level("gl-001")
        let other: Level = try Plays.level("gl-002")
        let s: Int = level.sectors
        #expect(other.fingerprint != level.fingerprint && other.wheels.count == level.wheels.count)
        var invalid: [(String, State)] = []
        invalid.append(("one offset too few", Plays.state(level, [0], moves: 0, tick: 0, status: .playing)))
        invalid.append(("one offset too many", Plays.state(level, [0, 0, 0], moves: 0, tick: 0, status: .playing)))
        invalid.append(("no offsets", Plays.state(level, [], moves: 0, tick: 0, status: .playing)))
        invalid.append(("free wheel at S", Plays.state(level, [0, s], moves: 1, tick: 1, status: .playing)))
        invalid.append(("free wheel at −1", Plays.state(level, [0, -1], moves: 1, tick: 1, status: .playing)))
        invalid.append(("free wheel at 2 S + 1", Plays.state(level, [0, 2 * s + 1], moves: 1, tick: 1,
                                                             status: .playing)))
        invalid.append(("fixed wheel at S", Plays.state(level, [s, 0], moves: 0, tick: 0, status: .playing)))
        invalid.append(("moves above the budget",
                        Plays.state(level, [0, 0], moves: level.budget + 1, tick: 9, status: .playing)))
        invalid.append(("negative moves", Plays.state(level, [0, 0], moves: -1, tick: 1, status: .playing)))
        invalid.append(("a negative tick", Plays.state(level, [0, 0], moves: 0, tick: -1, status: .playing)))
        // gl-002's start state given to gl-001, and gl-001's offsets under gl-002's fingerprint.
        invalid.append(("another level's state", Play(level: other).state))
        invalid.append(("another level's fingerprint",
                        State(levelFingerprint: other.fingerprint, offsets: level.startOffsets, movesSpent: 0,
                              lastTick: 0, status: .playing)))
        invalid.append(("an empty fingerprint",
                        State(levelFingerprint: "", offsets: level.startOffsets, movesSpent: 0, lastTick: 0,
                              status: .playing)))
        for (name, state) in invalid {
            #expect(Play.restoreCheck(level: level, state: state) == .invalidPlay, "\(name)")
            #expect(Play(level: level, restoring: state) == nil, "\(name)")
        }
        // Offset S − 1 on the free wheel is accepted (a turn of −1 from the start), and every offset 0 … S − 1.
        let below: State = try Plays.played(level, [Plays.turn(1, -1, tick: 1)]).state
        #expect(below.offsets.wheels == [0, s - 1])
        #expect(Play.restoreCheck(level: level, state: below) == .valid, "S − 1 on a free wheel")
        #expect(Play(level: level, restoring: below)?.state == below)
        for offset in 0..<s {
            let state: State = Plays.state(level, [0, offset], moves: 1, tick: 1, status: .playing)
            #expect(Play.restoreCheck(level: level, state: state) == .valid, "wheel 1 at \(offset)")
        }
        // Every move of the budget spent, still playing, is accepted; so is a large tick.
        let atBudget: State = Plays.state(level, [0, 2], moves: level.budget, tick: 20, status: .playing)
        #expect(Play.restoreCheck(level: level, state: atBudget) == .valid, "playing at the budget")
        let late: State = Plays.state(level, [0, 0], moves: 0, tick: 1_000_000, status: .playing)
        #expect(Play.restoreCheck(level: level, state: late) == .valid, "a large tick")
    }

    @Test func restoreAcceptsEveryOffsetTheDriveTreeReaches() throws {
        try Self.checkFacts()
        for id in ["gl-081", "gl-082"] {
            let level: Level = try Plays.level(id)
            let s: Int = level.sectors
            let free: [Int] = level.freeWheels
            var geared: [Int] = []
            for wheel in 0..<level.wheels.count where level.wheels[wheel].kind == .geared { geared.append(wheel) }
            #expect(!geared.isEmpty, "\(id) has a geared wheel")
            // Every combination of free-wheel turns k_w in 0 … S − 1 whose shortest cost Σ min(k, S − k) fits the
            // budget (an odometer over the free wheels).
            var turns: [Int] = Array(repeating: 0, count: free.count)
            var checked: Int = 0
            var accepted: Int = 0
            var refusedOutOfStep: Int = 0
            var done: Bool = false
            while !done {
                var cost: Int = 0
                var offsets: LockOffsets = level.startOffsets
                for (index, wheel) in free.enumerated() {
                    cost += min(turns[index], s - turns[index])
                    offsets = GradientLocksmithLock.turned(level, offsets: offsets, wheel: wheel, by: turns[index])
                }
                if cost <= level.budget {
                    checked += 1
                    let state: State = Plays.state(level, offsets.wheels, moves: cost, tick: cost, status: .playing)
                    if Play.restoreCheck(level: level, state: state) == .valid {
                        accepted += 1
                    } else {
                        Issue.record("\(id) turns \(turns) offsets \(offsets.wheels) refused")
                    }
                    for wheel in geared {
                        // The closed form of research D3 against the chain's root.
                        let root: Int = level.drives.root(of: wheel)
                        let start: Int = level.wheels[wheel].start
                        let moved: Int = offsets.wheels[root] - level.wheels[root].start
                        let expected: Int = Plays.reduced(start + level.drives.sign(of: wheel) * moved, s)
                        #expect(offsets.wheels[wheel] == expected, "\(id) geared \(wheel) at turns \(turns)")
                        // The same setting with the follower one step out of step is refused.
                        var bumped: [Int] = offsets.wheels
                        bumped[wheel] = Plays.reduced(bumped[wheel] + 1, s)
                        let out: State = Plays.state(level, bumped, moves: cost, tick: cost, status: .playing)
                        if Play.restoreCheck(level: level, state: out) == .invalidPlay { refusedOutOfStep += 1 }
                    }
                }
                // Next combination.
                var position: Int = 0
                while position < turns.count {
                    turns[position] += 1
                    if turns[position] < s { break }
                    turns[position] = 0
                    position += 1
                }
                done = position == turns.count
            }
            print("PROBE drive-tree-offsets \(id) checked=\(checked) accepted=\(accepted)")
            #expect(checked > free.count * (s - 1), "\(id) every single-wheel turn and more")
            #expect(accepted == checked, "\(id)")
            #expect(refusedOutOfStep == checked * geared.count, "\(id) every out-of-step follower refused")
        }
    }

    @Test func restoreRefusesStatusesTheCommitRuleDoesNotGive() throws {
        try Self.checkFacts()
        let entry: LockCurriculumEntry = try Plays.entry("gl-001")
        let level: Level = entry.level
        let closed: [Int] = [0, 3]
        let pin00: LockStatus = .blocked(.pinUnmet(seam: 0, spoke: 0))
        #expect(GradientLocksmithLock.judge(level, offsets: LockOffsets(wheels: closed)).reason
                    == .pinUnmet(seam: 0, spoke: 0))
        // A blocked status with every move spent: a commit there fails out of moves.
        let spent: State = Plays.state(level, closed, moves: level.budget, tick: 6, status: pin00)
        #expect(Play.restoreCheck(level: level, state: spent) == .statusMismatch, "blocked with every move spent")
        #expect(Play(level: level, restoring: spent) == nil)
        let spentFailed: State = Plays.state(level, closed, moves: level.budget, tick: 6,
                                             status: .failed(.noMovesLeft))
        #expect(Play.restoreCheck(level: level, state: spentFailed) == .valid, "noMovesLeft at the budget")
        let blocked: State = Plays.state(level, closed, moves: 1, tick: 2, status: pin00)
        #expect(Play.restoreCheck(level: level, state: blocked) == .valid, "blocked pinUnmet 0 0 with moves left")
        // Statuses the commit rule does not give at (0, 3) with 1 move spent.
        let mismatches: [(String, LockStatus)] = [
            ("noMovesLeft with moves left", .failed(.noMovesLeft)),
            ("impossible on a solvable level", .failed(.impossible)),
            ("a pin the level does not have", .blocked(.pinUnmet(seam: 0, spoke: 1))),
            ("a seam the level does not have", .blocked(.pinUnmet(seam: 1, spoke: 0))),
            ("a conflict on the pinned place", .blocked(.conflict(seam: 0, spoke: 0))),
            ("a conflict outside the ring", .blocked(.conflict(seam: 0, spoke: 9))),
            ("solved where the pin is unmet", .solved),
        ]
        for (name, status) in mismatches {
            let state: State = Plays.state(level, closed, moves: 1, tick: 2, status: status)
            #expect(Play.restoreCheck(level: level, state: state) == .statusMismatch, "\(name) \(status.canonicalText)")
            #expect(Play(level: level, restoring: state) == nil, "\(name)")
        }
        // At the witness's offsets the commit solves: solved is valid with moves left and at the budget; a blocked or
        // failed status there is a mismatch.
        let open: [Int] = try Plays.played(level, Plays.witnessTurns(entry)).state.offsets.wheels
        #expect(open == [0, 1])
        #expect(GradientLocksmithLock.judge(level, offsets: LockOffsets(wheels: open)).isOpen)
        let valid: [State] = [
            Plays.state(level, open, moves: 1, tick: 2, status: .solved),
            Plays.state(level, open, moves: level.budget, tick: 6, status: .solved),
            Plays.state(level, open, moves: 1, tick: 1, status: .playing),
        ]
        for state in valid {
            #expect(Play.restoreCheck(level: level, state: state) == .valid, "\(state.status.canonicalText)")
        }
        let wrong: [State] = [
            Plays.state(level, open, moves: 1, tick: 2, status: pin00),
            Plays.state(level, open, moves: level.budget, tick: 6, status: .failed(.noMovesLeft)),
        ]
        for state in wrong {
            #expect(Play.restoreCheck(level: level, state: state) == .statusMismatch, "\(state.status.canonicalText)")
        }
        // The commit rule the check uses is the play's own: equal to what a commit gives.
        let committed: State = try Plays.played(level, [Plays.commit(tick: 1)]).state
        #expect(committed.status == Play.committedStatus(level: level, offsets: level.startOffsets, movesSpent: 0))
        #expect(Play.committedStatus(level: level, offsets: LockOffsets(wheels: closed), movesSpent: level.budget)
                    == .failed(.noMovesLeft))
        #expect(Play.committedStatus(level: level, offsets: LockOffsets(wheels: open), movesSpent: level.budget)
                    == .solved)
    }

    // MARK: - Status text

    @Test func statusTextInvertsForEveryCase() {
        var statuses: [LockStatus] = [.playing, .solved, .failed(.noMovesLeft), .failed(.impossible)]
        let numbers: [Int] = [0, 1, 4, 10, 59]
        for number in numbers {
            statuses.append(.blocked(.pinUnmet(seam: number % 5, spoke: number)))
            statuses.append(.blocked(.conflict(seam: number % 5, spoke: number)))
        }
        #expect(statuses.count == 14)
        for status in statuses {
            #expect(LockStatus(canonicalText: status.canonicalText) == status, "\(status.canonicalText)")
        }
        #expect(LockStatus.blocked(.pinUnmet(seam: 2, spoke: 7)).canonicalText == "blocked pinUnmet 2 7")
        #expect(LockStatus.blocked(.conflict(seam: 1, spoke: 0)).canonicalText == "blocked conflict 1 0")
        #expect(LockStatus(canonicalText: "blocked conflict 1 0") == .blocked(.conflict(seam: 1, spoke: 0)))
        #expect(LockStatus(canonicalText: "failed impossible") == .failed(.impossible))
        #expect(LockStatus(canonicalText: "failed noMovesLeft") == .failed(.noMovesLeft))
        #expect(LockStatus(canonicalText: "playing") == .playing)
        #expect(LockStatus(canonicalText: "solved") == .solved)
    }

    @Test func unknownStatusTextsAreRefused() {
        let unknown: [String] = [
            "blocked pinUnmet 01 0", "blocked conflict -1 2", "Solved", "failed bored", "", "solved ", " solved",
            "PLAYING", "won", "solved\n", "blocked", "blocked pinUnmet", "blocked pinUnmet 0", "blocked pinUnmet 0 0 0",
            "blocked pinUnmet +1 0", "blocked pinUnmet 1.0 0", "blocked pinUnmet x 0", "blocked  pinUnmet 0 0",
            "blocked pinUnmet  0 0", "blocked pinUnmet 0  0", "blocked pinunmet 0 0", "blocked PinUnmet 0 0",
            "blocked pinUnmet 99999999999999999999 0", "blocked conflict", "blocked conflict 0",
            "blocked conflict 0 1 0", "blocked conflict 00 1", "blocked conflict 0 -1", "blocked conflict 0 +1",
            "blocked hue 0", "pinUnmet 0 0", "conflict 0 0", "failed", "failed other", "failed NoMovesLeft",
            "failed noMovesLeft ", "failed  impossible", "failed noMovesLeft 1", "playing 0",
        ]
        for text in unknown {
            #expect(LockStatus(canonicalText: text) == nil, "\(text.debugDescription) is not a status")
        }
    }
}
