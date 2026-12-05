// ColorAlchemySpiresPlayRestoreTests — feature R03-G05-08 T-R03G0508-010 (agent G) (FR-R03G0508-002; US1;
// clarifications 1, 2 and 6; counterexamples 1 and 2; research §0, D3; data-model "Play object" and "Play status
// text"; contracts/persistence.md). Written before the code it proves (agent E's `restoreCheck(level:state:)`,
// `init?(level:restoring:)`, `committedStatus(level:stacks:movesSpent:)` and `SpireStatus(canonicalText:)`).
// - The checked restore accepts the 12 play states of US1, each built here by really playing catalog levels with
//   witness prefixes and named wrong moves (clarification 6), never by hand-written stacks: fresh cas-001; mid-level
//   cas-081 after its first 3 witness moves; after a place (cas-041, 3 witness moves, the last a place); after a lift
//   (cas-041, 1 witness move, a lift); a two-high stack (cas-061, 5 witness moves, the last a place of kind 0 on c6's
//   one disc); out of moves (cas-002: lift c1 and place kind 0 on c1, three times, 6 of 6 moves, then the commit);
//   blocked by a wrong hue (cas-002's start committed: `blocked hue 0`); blocked by a conflict (cas-007, the wrong
//   place of kind 0 on c1, then the commit: `blocked conflict 0 1 0`); solved (cas-001's witness); all 100 solved
//   (cas-100's witness; every one of the 100 is also checked on its own); aided by hint level 3 (cas-041 after the 2
//   witness lifts the hints name: the ladder and the aided flag live in the session, the play is the play); changed
//   settings (cas-001 after a place and a restart: the settings live in the save, not in the play). A restored play
//   equals the stored state, starts with empty undo and redo, refuses an action below the stored last tick as
//   `staleTick` and goes on from there.
// - It refuses counterexample 1 (cas-002 claimed solved where beam 0 arrives with the wrong hue: `statusMismatch`) and
//   counterexample 2 (a disc on rock c8 of cas-041, one disc of kind 1 more than its count of 3: `invalidPlay`); a
//   wrong stack count, a changed fixed spire, a plinth one above the height, an unknown kind, a tray that differs from
//   the derived one, moves above the budget, negative moves, a negative tick and a wrong level fingerprint
//   (`invalidPlay`); a blocked status with every move spent and every other status the commit rule does not give
//   (`statusMismatch`). It accepts a plinth exactly at the height and a kind used exactly at its count.
// - `SpireStatus(canonicalText:)` inverts `canonicalText` for every case and refuses "blocked hue 01",
//   "blocked hue -1", "Solved" and every other string.
// Catalog facts used (read from Core/Resources/ColorAlchemySpiresCurriculum.json on 2026-12-05 and re-checked by the
// tests before they are relied on): cas-002 is 2 × 3, height 1, budget 6, start [0] [0] [0] [1] [] [1], tray kind 0
// × 3 (all on plinths), witness lift c1 then place kind 1 on c1, and its start judges `hue 0`; cas-041 is 3 × 4,
// height 1, budget 7, c1 and c6 fixed [2], c8 and c10 rocks, tray kinds 0 × 1, 1 × 3, 2 × 3 (kind 1's three discs on
// c0, c2, c9 at the start), witness lift c0, lift c2, place kind 2 on c3, place kind 1 on c11; cas-081 is 4 × 4,
// height 2, budget 8, rocks c4, c10, c15, fixed c5 [0, 1], plinth c7 [0, 1] at the start, witness lift c8, place kind
// 0 on c2, place kind 0 on c6, …; cas-007's start with kind 0 placed on c1 brings every beam on target with kind 0 at
// height 0 on neighbours c0 and c1. The state's tray is never stored by hand: `state(_:_:moves:tick:status:)` derives
// it with `ColorAlchemySpiresField.trayLeft`, so each refused state breaks exactly the rule it names.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorAlchemySpiresCore

/// Catalog plays shared by the R03-G05-08 restore and solutions tests: the bundled curriculum, witness actions and
/// states built by really playing.
enum SpireCatalogPlays {
    typealias Action = ColorAlchemySpiresAction
    typealias Play = ColorAlchemySpiresPlay
    typealias State = ColorAlchemySpiresState
    typealias Level = ColorAlchemySpiresLevel

    enum Failure: Error, Sendable {
        case missing(String)
        case refused(String)
        case unexpected(String)
    }

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<SpireCurriculum, SpireCurriculumError> = {
        do throws(SpireCurriculumError) {
            return .success(try SpireCurriculum.load())
        } catch {
            return .failure(error)
        }
    }()

    /// The catalog entry `id`.
    static func entry(_ id: String) throws -> SpireCurriculumEntry {
        let curriculum: SpireCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw Failure.missing("level \(id)")
    }

    /// The catalog level `id`.
    static func level(_ id: String) throws -> Level {
        try entry(id).level
    }

    /// The play action of a witness move at `tick`: a place keeps its cell and kind, a lift its cell.
    static func action(_ move: SpireMove, tick: Int) -> Action {
        switch move {
        case .place(let cell, let kind): return .place(cell: cell, kind: kind, tick: tick)
        case .lift(let cell): return .lift(cell: cell, tick: tick)
        }
    }

    /// The first `count` witness moves of `entry` (all when nil) as play actions, ticks from `firstTick` upwards.
    static func witnessMoves(_ entry: SpireCurriculumEntry, count: Int? = nil, firstTick: Int = 1) -> [Action] {
        let taken: Int = min(count ?? entry.moves.count, entry.moves.count)
        var actions: [Action] = []
        for index in 0..<taken { actions.append(action(entry.moves[index], tick: firstTick + index)) }
        return actions
    }

    /// Every witness move of `entry`, ticks 1 … n, then the commit at tick n + 1.
    static func witnessSolve(_ entry: SpireCurriculumEntry) -> [Action] {
        var actions: [Action] = witnessMoves(entry)
        actions.append(.commit(tick: actions.count + 1))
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

    /// A state of `level` at `stacks` with the tray the stacks leave (`ColorAlchemySpiresField.trayLeft`).
    static func state(_ level: Level, _ stacks: SpireStacks, moves: Int, tick: Int, status: SpireStatus) -> State {
        State(levelFingerprint: level.fingerprint, stacks: stacks,
              trayLeft: ColorAlchemySpiresField.trayLeft(level, stacks: stacks), movesSpent: moves, lastTick: tick,
              status: status)
    }

    /// `level`'s start stacks with cell `cell` holding `stack`.
    static func stacks(_ level: Level, cell: Int, _ stack: [Int]) -> SpireStacks {
        var stacks: SpireStacks = level.startStacks
        stacks.cells[cell] = stack
        return stacks
    }
}

@Suite struct ColorAlchemySpiresPlayRestoreTests {
    typealias Action = ColorAlchemySpiresAction
    typealias Play = ColorAlchemySpiresPlay
    typealias State = ColorAlchemySpiresState
    typealias Level = ColorAlchemySpiresLevel
    typealias Plays = SpireCatalogPlays
    typealias Outcome = Result<ColorAlchemySpiresState, ActionRejected>

    /// One named play state of the 12 and its level.
    struct NamedPlay: Sendable {
        let name: String
        let level: Level
        let state: State
    }

    /// The refusal of `reason` with no cue (stale tick, nothing to undo or redo, level ended).
    static func refusal(_ reason: SpireRejectReason) -> Outcome {
        .failure(ActionRejected(reason: reason, cue: .none))
    }

    /// The conflict status of cells `first` and `second` at `height`.
    static func conflict(_ first: Int, _ second: Int, _ height: Int) -> SpireStatus {
        .blocked(.conflict(SpireConflict(pair: CellPair(first: first, second: second), height: height)))
    }

    /// The 12 play states of US1 (file header), each built by playing.
    static func namedPlays() throws -> [NamedPlay] {
        let one: SpireCurriculumEntry = try Plays.entry("cas-001")
        let two: SpireCurriculumEntry = try Plays.entry("cas-002")
        let seven: Level = try Plays.level("cas-007")
        let fortyOne: SpireCurriculumEntry = try Plays.entry("cas-041")
        let sixtyOne: SpireCurriculumEntry = try Plays.entry("cas-061")
        let eightyOne: SpireCurriculumEntry = try Plays.entry("cas-081")
        let last: SpireCurriculumEntry = try Plays.entry("cas-100")
        // The witness prefixes end as the names say.
        guard fortyOne.moves.count == 4, sixtyOne.moves.count >= 5, eightyOne.moves.count >= 4,
              case .lift = fortyOne.moves[0], case .place = fortyOne.moves[2],
              case .place(let stackedCell, _) = sixtyOne.moves[4] else {
            throw Plays.Failure.unexpected("cas-041 or cas-061 witness moves changed")
        }
        #expect(sixtyOne.level.heights == 2 && eightyOne.level.heights == 2 && eightyOne.moves.count >= 4)
        // cas-002 out of moves: lift c1 and place kind 0 back on it, three times (6 of 6 moves), then the commit.
        #expect(two.level.budget == 6 && two.level.startStacks.cells[1] == [0])
        var outActions: [Action] = []
        for round in 0..<3 {
            outActions.append(.lift(cell: 1, tick: 2 * round + 1))
            outActions.append(.place(cell: 1, kind: 0, tick: 2 * round + 2))
        }
        outActions.append(.commit(tick: 7))
        // cas-007: kind 0 placed on c1, then the commit (a conflict of c0 and c1 at height 0).
        let conflictActions: [Action] = [.place(cell: 1, kind: 0, tick: 1), .commit(tick: 2)]
        let twoHigh: State = try Plays.played(sixtyOne.level, Plays.witnessMoves(sixtyOne, count: 5)).state
        #expect(twoHigh.stacks.cells[stackedCell].count == 2, "cas-061's fifth witness move stacks a second disc")
        var plays: [NamedPlay] = []
        plays.append(NamedPlay(name: "fresh", level: one.level, state: Play(level: one.level).state))
        plays.append(NamedPlay(name: "mid-cas-081", level: eightyOne.level,
                               state: try Plays.played(eightyOne.level, Plays.witnessMoves(eightyOne, count: 3)).state))
        plays.append(NamedPlay(name: "after-place", level: fortyOne.level,
                               state: try Plays.played(fortyOne.level, Plays.witnessMoves(fortyOne, count: 3)).state))
        plays.append(NamedPlay(name: "after-lift", level: fortyOne.level,
                               state: try Plays.played(fortyOne.level, Plays.witnessMoves(fortyOne, count: 1)).state))
        plays.append(NamedPlay(name: "two-high", level: sixtyOne.level, state: twoHigh))
        plays.append(NamedPlay(name: "out-of-moves", level: two.level,
                               state: try Plays.played(two.level, outActions).state))
        plays.append(NamedPlay(name: "blocked-hue", level: two.level,
                               state: try Plays.played(two.level, [.commit(tick: 1)]).state))
        plays.append(NamedPlay(name: "blocked-conflict", level: seven,
                               state: try Plays.played(seven, conflictActions).state))
        plays.append(NamedPlay(name: "solved", level: one.level,
                               state: try Plays.played(one.level, Plays.witnessSolve(one)).state))
        plays.append(NamedPlay(name: "all-100", level: last.level,
                               state: try Plays.played(last.level, Plays.witnessSolve(last)).state))
        plays.append(NamedPlay(name: "aided", level: fortyOne.level,
                               state: try Plays.played(fortyOne.level, Plays.witnessMoves(fortyOne, count: 2)).state))
        let restarted: [Action] = [Plays.action(one.moves[0], tick: 1), .restart(tick: 2)]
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
            let undo: Outcome = play.apply(.undo(tick: tick))
            #expect(undo == Self.refusal(.nothingToUndo), "\(named.name) undo right after a restore")
            let redo: Outcome = play.apply(.redo(tick: tick))
            #expect(redo == Self.refusal(.nothingToRedo), "\(named.name) redo right after a restore")
            #expect(play.state == named.state, "\(named.name) unchanged by the refused undo and redo")
            // The status text round-trips through the parser the save uses.
            let text: String = named.state.status.canonicalText
            #expect(SpireStatus(canonicalText: text) == named.state.status, "\(named.name) \(text)")
        }
    }

    @Test func theTwelveStatesHoldWhatTheirNamesSay() throws {
        let plays: [NamedPlay] = try Self.namedPlays()
        var texts: Set<String> = []
        for named in plays { texts.insert(named.state.status.canonicalText) }
        #expect(texts == ["playing", "solved", "failed noMovesLeft", "blocked hue 0", "blocked conflict 0 1 0"])
        // Every committed status is exactly what the shared commit rule gives at those stacks and moves.
        for named in plays where named.state.status != .playing {
            let committed: SpireStatus = Play.committedStatus(level: named.level, stacks: named.state.stacks,
                                                              movesSpent: named.state.movesSpent)
            #expect(committed == named.state.status, "\(named.name)")
        }
        let mid: NamedPlay = try Self.named("mid-cas-081", in: plays)
        #expect(mid.state.movesSpent == 3 && mid.state.lastTick == 3 && mid.state.status == .playing)
        #expect(mid.state.stacks.cells[6] == [1, 0], "cas-081's third witness move stacks kind 0 on c6's kind 1")
        let out: NamedPlay = try Self.named("out-of-moves", in: plays)
        #expect(out.state.movesSpent == out.level.budget && out.state.stacks == out.level.startStacks)
        let conflict: NamedPlay = try Self.named("blocked-conflict", in: plays)
        #expect(conflict.state.status == Self.conflict(0, 1, 0) && conflict.state.movesSpent == 1)
        let conflictJudgement: SpireJudgement = ColorAlchemySpiresField.judge(conflict.level,
                                                                              stacks: conflict.state.stacks)
        #expect(!conflictJudgement.matches.contains(false), "every beam of cas-007 arrives; only the conflict blocks")
        let hue: NamedPlay = try Self.named("blocked-hue", in: plays)
        #expect(hue.state.status == .blocked(.wrongHue(beam: 0)) && hue.state.movesSpent == 0)
        let lift: NamedPlay = try Self.named("after-lift", in: plays)
        #expect(lift.state.stacks.cells[0].isEmpty && lift.state.movesSpent == 1)
        let place: NamedPlay = try Self.named("after-place", in: plays)
        #expect(place.state.stacks.cells[3] == [2] && place.state.movesSpent == 3)
        let settings: NamedPlay = try Self.named("settings-changed", in: plays)
        #expect(settings.state.movesSpent == 0 && settings.state.lastTick == 2)
        #expect(settings.state.stacks == settings.level.startStacks)
        // Solved and out-of-moves plays refuse a place, a lift and a commit after the restore; restart is accepted.
        let solved: NamedPlay = try Self.named("solved", in: plays)
        var solvedPlay: Play = try #require(Play(level: solved.level, restoring: solved.state))
        let tick: Int = solved.state.lastTick
        let solvedLift: Outcome = solvedPlay.apply(.lift(cell: 1, tick: tick))
        #expect(solvedLift == Self.refusal(.levelEnded))
        let solvedCommit: Outcome = solvedPlay.apply(.commit(tick: tick))
        #expect(solvedCommit == Self.refusal(.levelEnded))
        var outPlay: Play = try #require(Play(level: out.level, restoring: out.state))
        let outPlace: Outcome = outPlay.apply(.place(cell: 4, kind: 1, tick: out.state.lastTick))
        #expect(outPlace == Self.refusal(.levelEnded))
        let restart: Outcome = outPlay.apply(.restart(tick: out.state.lastTick))
        #expect((try? restart.get())?.movesSpent == 0)
        #expect(outPlay.state.stacks == out.level.startStacks && outPlay.state.status == .playing)
    }

    @Test func everySolvedCatalogLevelRestores() throws {
        let curriculum: SpireCurriculum = try Plays.loaded.get()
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
            let stale: Outcome = play.apply(.restart(tick: named.state.lastTick - 1))
            #expect(stale == Self.refusal(.staleTick), "\(named.name) stale")
            #expect(play.state == named.state)
            checked += 1
        }
        #expect(checked == 11, "every state but the fresh one has a tick")
        // Mid-level cas-081: a place below the stored tick is stale; undo is refused; the rest of the witness solves.
        let entry: SpireCurriculumEntry = try Plays.entry("cas-081")
        let mid: NamedPlay = try Self.named("mid-cas-081", in: plays)
        var play: Play = try #require(Play(level: mid.level, restoring: mid.state))
        let tick: Int = mid.state.lastTick
        let next: Action = Plays.action(entry.moves[3], tick: tick)
        let staleNext: Action = Plays.action(entry.moves[3], tick: tick - 1)
        let stale: Outcome = play.apply(staleNext)
        #expect(stale == Self.refusal(.staleTick))
        let firstUndo: Outcome = play.apply(.undo(tick: tick))
        #expect(firstUndo == Self.refusal(.nothingToUndo), "undo right after a restore")
        let moved: Outcome = play.apply(next)
        #expect((try? moved.get())?.movesSpent == 4)
        // Undo of that move returns exactly to the restored state; nothing before the restore is undone.
        let undone: Outcome = play.apply(.undo(tick: tick))
        #expect(undone == .success(mid.state))
        #expect(play.state.fingerprint == mid.state.fingerprint)
        let secondUndo: Outcome = play.apply(.undo(tick: tick))
        #expect(secondUndo == Self.refusal(.nothingToUndo), "nothing before the restore")
        // Redo, then the rest of the witness and the commit: solved with the witness's 6 moves.
        let redone: Outcome = play.apply(.redo(tick: tick))
        #expect((try? redone.get())?.movesSpent == 4)
        var rest: [Action] = []
        for index in 4..<entry.moves.count { rest.append(Plays.action(entry.moves[index], tick: tick + index)) }
        rest.append(.commit(tick: tick + entry.moves.count))
        try Plays.apply(rest, to: &play)
        #expect(play.state.status == .solved && play.state.movesSpent == entry.moves.count)
    }

    // MARK: - Counterexamples and ranges

    @Test func restoreRefusesTheCounterexamples() throws {
        let twoEntry: SpireCurriculumEntry = try Plays.entry("cas-002")
        let two: Level = twoEntry.level
        // Counterexample 1: cas-002 claimed solved where beam 0 arrives with the wrong hue.
        #expect(ColorAlchemySpiresField.judge(two, stacks: two.startStacks).reason == .wrongHue(beam: 0))
        let claim: State = Plays.state(two, two.startStacks, moves: 0, tick: 0, status: .solved)
        #expect(Play.restoreCheck(level: two, state: claim) == .statusMismatch, "counterexample 1")
        #expect(Play(level: two, restoring: claim) == nil, "counterexample 1")
        let lifted: State = try Plays.played(two, Plays.witnessMoves(twoEntry, count: 1)).state
        #expect(ColorAlchemySpiresField.judge(two, stacks: lifted.stacks).reason == .wrongHue(beam: 0))
        let liftedClaim: State = Plays.state(two, lifted.stacks, moves: 1, tick: 1, status: .solved)
        #expect(Play.restoreCheck(level: two, state: liftedClaim) == .statusMismatch, "counterexample 1, one lift")
        // Counterexample 2: cas-041, a disc on rock c8; kind 1 used once more than its count of 3.
        let level: Level = try Plays.level("cas-041")
        #expect(level.cells[8].kind == .rock && level.cells[3].kind == .plinth && level.tray[1].count == 3)
        let start: [Int] = ColorAlchemySpiresField.trayLeft(level, stacks: level.startStacks)
        #expect(start[1] == 0, "kind 1 is used exactly at its count at cas-041's start")
        let onRock: State = Plays.state(level, Plays.stacks(level, cell: 8, [1]), moves: 1, tick: 1,
                                        status: .playing)
        #expect(Play.restoreCheck(level: level, state: onRock) == .invalidPlay, "counterexample 2, rock")
        #expect(Play(level: level, restoring: onRock) == nil, "counterexample 2, rock")
        let overCount: State = Plays.state(level, Plays.stacks(level, cell: 3, [1]), moves: 1, tick: 1,
                                           status: .playing)
        #expect(overCount.trayLeft[1] == -1)
        #expect(Play.restoreCheck(level: level, state: overCount) == .invalidPlay, "counterexample 2, count")
        #expect(Play(level: level, restoring: overCount) == nil, "counterexample 2, count")
        // The same over-count stacks with the tray the shell would show at 0 are refused too.
        let overHidden: State = State(levelFingerprint: level.fingerprint, stacks: overCount.stacks, trayLeft: start,
                                      movesSpent: 1, lastTick: 1, status: .playing)
        #expect(Play.restoreCheck(level: level, state: overHidden) == .invalidPlay, "counterexample 2, hidden")
        // A kind used exactly at its count is accepted (cas-041's start, and kind 1 placed back after a lift).
        let atCount: State = Plays.state(level, level.startStacks, moves: 0, tick: 0, status: .playing)
        #expect(Play.restoreCheck(level: level, state: atCount) == .valid, "kind 1 at its count")
        let backActions: [Action] = [.lift(cell: 0, tick: 1), .place(cell: 3, kind: 1, tick: 2)]
        let placedBack: State = try Plays.played(level, backActions).state
        #expect(placedBack.trayLeft[1] == 0)
        #expect(Play.restoreCheck(level: level, state: placedBack) == .valid, "kind 1 back at its count")
        // Range checks come before the status check: a disc on a rock claimed solved is an invalid play.
        let rockSolved: State = Plays.state(level, onRock.stacks, moves: 1, tick: 1, status: .solved)
        #expect(Play.restoreCheck(level: level, state: rockSolved) == .invalidPlay, "invalid before mismatch")
    }

    @Test func restoreRefusesOutOfRangeValues() throws {
        let level: Level = try Plays.level("cas-041")
        let tall: Level = try Plays.level("cas-081")
        let other: Level = try Plays.level("cas-001")
        #expect(level.cells[1].kind == .fixed && level.cells[1].stack == [2] && level.tray.count == 3)
        #expect(tall.heights == 2 && tall.cells[7].kind == .plinth && tall.cells[2].kind == .plinth)
        let starts: SpireStacks = level.startStacks
        var fewer: SpireStacks = starts
        fewer.cells.removeLast()
        var more: SpireStacks = starts
        more.cells.append([])
        let fixedChanged: [[Int]] = [[1], [], [2, 2]]
        var invalid: [(String, Level, State)] = []
        invalid.append(("one stack too few", level, Plays.state(level, fewer, moves: 0, tick: 0, status: .playing)))
        invalid.append(("one stack too many", level, Plays.state(level, more, moves: 0, tick: 0, status: .playing)))
        for stack in fixedChanged {
            invalid.append(("fixed spire c1 \(stack)", level,
                            Plays.state(level, Plays.stacks(level, cell: 1, stack), moves: 0, tick: 0,
                                        status: .playing)))
        }
        invalid.append(("rock c10 holds a disc", level,
                        Plays.state(level, Plays.stacks(level, cell: 10, [0]), moves: 1, tick: 1, status: .playing)))
        invalid.append(("plinth c7 one above the height", tall,
                        Plays.state(tall, Plays.stacks(tall, cell: 7, [0, 1, 0]), moves: 1, tick: 1,
                                    status: .playing)))
        invalid.append(("unknown kind 3", level,
                        Plays.state(level, Plays.stacks(level, cell: 3, [3]), moves: 1, tick: 1, status: .playing)))
        invalid.append(("negative kind", level,
                        Plays.state(level, Plays.stacks(level, cell: 3, [-1]), moves: 1, tick: 1, status: .playing)))
        var trayOff: [Int] = ColorAlchemySpiresField.trayLeft(level, stacks: starts)
        trayOff[0] += 1
        invalid.append(("a tray that differs from the derived one", level,
                        State(levelFingerprint: level.fingerprint, stacks: starts, trayLeft: trayOff, movesSpent: 0,
                              lastTick: 0, status: .playing)))
        invalid.append(("a tray of the wrong length", level,
                        State(levelFingerprint: level.fingerprint, stacks: starts, trayLeft: Array(trayOff.dropLast()),
                              movesSpent: 0, lastTick: 0, status: .playing)))
        invalid.append(("moves above the budget", level,
                        Plays.state(level, starts, moves: level.budget + 1, tick: 9, status: .playing)))
        invalid.append(("negative moves", level, Plays.state(level, starts, moves: -1, tick: 1, status: .playing)))
        invalid.append(("a negative tick", level, Plays.state(level, starts, moves: 0, tick: -1, status: .playing)))
        // cas-001's start state given to cas-041 (another level's fingerprint and stacks), and cas-041's stacks under
        // cas-001's fingerprint.
        invalid.append(("another level's state", level, Play(level: other).state))
        invalid.append(("another level's fingerprint", level,
                        State(levelFingerprint: other.fingerprint, stacks: starts,
                              trayLeft: ColorAlchemySpiresField.trayLeft(level, stacks: starts), movesSpent: 0,
                              lastTick: 0, status: .playing)))
        invalid.append(("an empty fingerprint", level,
                        State(levelFingerprint: "", stacks: starts,
                              trayLeft: ColorAlchemySpiresField.trayLeft(level, stacks: starts), movesSpent: 0,
                              lastTick: 0, status: .playing)))
        #expect(other.fingerprint != level.fingerprint)
        for (name, owner, state) in invalid {
            #expect(Play.restoreCheck(level: owner, state: state) == .invalidPlay, "\(name)")
            #expect(Play(level: owner, restoring: state) == nil, "\(name)")
        }
        // A plinth exactly at the height is accepted: cas-081's start (c7 holds 2 discs) and c2 built to 2 discs.
        #expect(tall.startStacks.cells[7].count == tall.heights)
        let tallStart: State = Plays.state(tall, tall.startStacks, moves: 0, tick: 0, status: .playing)
        #expect(Play.restoreCheck(level: tall, state: tallStart) == .valid, "c7 at the height")
        let twoPlaces: [Action] = [.place(cell: 2, kind: 0, tick: 1), .place(cell: 2, kind: 0, tick: 2)]
        let built: State = try Plays.played(tall, twoPlaces).state
        #expect(built.stacks.cells[2] == [0, 0])
        #expect(Play.restoreCheck(level: tall, state: built) == .valid, "c2 built to the height")
        #expect(Play(level: tall, restoring: built)?.state == built)
        // Every move of the budget spent, still playing, is accepted; so is a large tick.
        let atBudget: State = Plays.state(level, starts, moves: level.budget, tick: 20, status: .playing)
        #expect(Play.restoreCheck(level: level, state: atBudget) == .valid, "playing at the budget")
        let late: State = Plays.state(level, starts, moves: 0, tick: 1_000_000, status: .playing)
        #expect(Play.restoreCheck(level: level, state: late) == .valid, "a large tick")
    }

    @Test func restoreRefusesStatusesTheCommitRuleDoesNotGive() throws {
        let entry: SpireCurriculumEntry = try Plays.entry("cas-002")
        let two: Level = entry.level
        let start: SpireStacks = two.startStacks
        let judgement: SpireJudgement = ColorAlchemySpiresField.judge(two, stacks: start)
        // cas-002's start: beam 0 is wrong, and c0, c1 conflict at height 0 (reported only in the list).
        #expect(judgement.reason == .wrongHue(beam: 0) && two.beams.count == 2)
        let firstConflict: SpireConflict = try #require(judgement.conflicts.first)
        #expect(firstConflict == SpireConflict(pair: CellPair(first: 0, second: 1), height: 0))
        let hue0: SpireStatus = .blocked(.wrongHue(beam: 0))
        // A blocked status with every move spent: a commit there fails out of moves.
        let spent: State = Plays.state(two, start, moves: two.budget, tick: 9, status: hue0)
        #expect(Play.restoreCheck(level: two, state: spent) == .statusMismatch, "blocked with every move spent")
        #expect(Play(level: two, restoring: spent) == nil)
        let spentFailed: State = Plays.state(two, start, moves: two.budget, tick: 9, status: .failed(.noMovesLeft))
        #expect(Play.restoreCheck(level: two, state: spentFailed) == .valid, "noMovesLeft at the budget")
        let blocked: State = Plays.state(two, start, moves: 1, tick: 2, status: hue0)
        #expect(Play.restoreCheck(level: two, state: blocked) == .valid, "blocked hue 0 with moves left")
        // Statuses the commit rule does not give at the start stacks with 1 move spent.
        let mismatches: [(String, SpireStatus)] = [
            ("noMovesLeft with moves left", .failed(.noMovesLeft)),
            ("impossible on a solvable level", .failed(.impossible)),
            ("the other beam", .blocked(.wrongHue(beam: 1))),
            ("a beam the level does not have", .blocked(.wrongHue(beam: 9))),
            ("a conflict that is there but not the reason", Self.conflict(0, 1, 0)),
            ("a pair that is no neighbour pair", Self.conflict(0, 5, 0)),
            ("a height the level does not have", Self.conflict(0, 1, 1)),
            ("solved where beam 0 is wrong", .solved),
        ]
        for (name, status) in mismatches {
            let state: State = Plays.state(two, start, moves: 1, tick: 2, status: status)
            #expect(Play.restoreCheck(level: two, state: state) == .statusMismatch, "\(name) \(status.canonicalText)")
            #expect(Play(level: two, restoring: state) == nil, "\(name)")
        }
        // At the witness's stacks the commit solves: solved is valid with moves left and at the budget; a blocked or
        // failed status there is a mismatch.
        let solvedStacks: SpireStacks = try Plays.played(two, Plays.witnessMoves(entry)).state.stacks
        #expect(ColorAlchemySpiresField.judge(two, stacks: solvedStacks).isSolved)
        let valid: [State] = [
            Plays.state(two, solvedStacks, moves: 2, tick: 3, status: .solved),
            Plays.state(two, solvedStacks, moves: two.budget, tick: 9, status: .solved),
            Plays.state(two, solvedStacks, moves: 2, tick: 3, status: .playing),
        ]
        for state in valid {
            #expect(Play.restoreCheck(level: two, state: state) == .valid, "\(state.status.canonicalText)")
        }
        let wrong: [State] = [
            Plays.state(two, solvedStacks, moves: 2, tick: 3, status: hue0),
            Plays.state(two, solvedStacks, moves: two.budget, tick: 9, status: .failed(.noMovesLeft)),
        ]
        for state in wrong {
            #expect(Play.restoreCheck(level: two, state: state) == .statusMismatch, "\(state.status.canonicalText)")
        }
        // The commit rule the check uses is the play's own: equal to what a commit gives.
        let committed: State = try Plays.played(two, [.commit(tick: 1)]).state
        #expect(committed.status == Play.committedStatus(level: two, stacks: start, movesSpent: 0))
        #expect(Play.committedStatus(level: two, stacks: start, movesSpent: two.budget) == .failed(.noMovesLeft))
        #expect(Play.committedStatus(level: two, stacks: solvedStacks, movesSpent: two.budget) == .solved)
    }

    // MARK: - Status text

    @Test func statusTextInvertsForEveryCase() {
        var statuses: [SpireStatus] = [.playing, .solved, .failed(.noMovesLeft), .failed(.impossible)]
        let numbers: [Int] = [0, 1, 4, 10, 35]
        for number in numbers {
            statuses.append(.blocked(.wrongHue(beam: number)))
            statuses.append(Self.conflict(number, number + 1, number % 3))
        }
        #expect(statuses.count == 14)
        for status in statuses {
            #expect(SpireStatus(canonicalText: status.canonicalText) == status, "\(status.canonicalText)")
        }
        #expect(SpireStatus.blocked(.wrongHue(beam: 3)).canonicalText == "blocked hue 3")
        #expect(Self.conflict(4, 8, 1).canonicalText == "blocked conflict 4 8 1")
        #expect(SpireStatus(canonicalText: "blocked conflict 4 8 1") == Self.conflict(4, 8, 1))
        #expect(SpireStatus(canonicalText: "failed impossible") == .failed(.impossible))
    }

    @Test func unknownStatusTextsAreRefused() {
        let unknown: [String] = [
            "blocked hue 01", "blocked hue -1", "Solved", "", "solved ", " solved", "PLAYING", "won", "solved\n",
            "blocked", "blocked hue", "blocked hue +1", "blocked hue 1.0", "blocked hue 1 2", "blocked  hue 1",
            "blocked hue  1", "blocked hue x", "blocked hue 99999999999999999999", "blocked Hue 1", "hue 1",
            "blocked wrongHue 1", "blocked conflict", "blocked conflict 0 1", "blocked conflict 0 1 0 0",
            "blocked conflict 00 1 0", "blocked conflict 0 -1 0", "blocked conflict 0 1 +0", "conflict 0 1 0",
            "failed", "failed other", "failed NoMovesLeft", "failed noMovesLeft ", "failed  impossible",
            "failed noMovesLeft 1", "playing 0",
        ]
        for text in unknown {
            #expect(SpireStatus(canonicalText: text) == nil, "\(text.debugDescription) is not a status")
        }
    }
}

