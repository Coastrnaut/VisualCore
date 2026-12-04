// PrismSymphonySolutionsTests — feature R03-G03-08 T-R03G0308-011 and T-R03G0308-021 (agent H) (FR-R03G0308-002,
// 005, 006, 011; SC-R03G0308-001; clarifications 2 and 4; research §0, D2, D3; data-model "Play status text";
// contracts/persistence.md). Written before the code it proves; matched to agent F's installed API.
// - The checked play restore `PrismSymphonyPlay(level:restoring:)` and its verdict `restoreCheck(level:state:)` accept
//   the play states of the 12 saved states of US1, each built here by playing catalog levels: fresh ps-001; ps-023
//   with 3 moves; a turned prism; a set prism; ps-001 out of moves; a blocked chord and a blocked conflict (both found
//   by searching the catalog for a reachable setting the judge blocks that way); ps-001 solved; ps-100 solved for
//   "all 100"; the aided, tutorial-off and clues-changed saves hold the play they were made from (the aided flag and
//   the settings are not play state); ps-005 solved for the kept solution. A restored play equals the original
//   state, starts with empty undo and redo, and refuses an action below the stored last tick as `staleTick`.
// - It refuses counterexample 1 (ps-002 claimed solved at its start settings: status mismatch), counterexample 2
//   (15 moves on ps-082, budget 14: invalid play; 14 is accepted), an index one past its allowed list (the last
//   index is accepted), a fixed prism at index 1, a wrong index count, a wrong level fingerprint, a negative tick,
//   negative moves, and statuses the commit judgement does not give (status mismatch).
// - `PrismStatus.canonicalText` equals the internal `text` for every status case and `PrismStatus(canonicalText:)`
//   inverts it; any other string (the save's "unknown status text") gives nil.
// - The trace (`PrismTrace`) keeps the effective actions across undo, redo, an undone restart, blocked commits
//   (kept, and undone), turns and sets; ticks renumbered 1 … n; the solution verifies by replay.
// - The keep rule (fewer moves keeps; a tie keeps the old); counterexample 3 (ps-006's witness kept for ps-005) is
//   dropped with count 1 (that the level stays solved in the progress belongs to the Scene suite, where the save
//   holds the progress); a solution above 64 actions is dropped; wrong moves, unknown levels and empty solutions are
//   dropped; all 100 catalog witnesses (`PrismSymphonyReplay.setActions`) are kept solutions.
// - Coding: kept actions encode as the action's own synthesized JSON with sorted keys.
// Every catalog level has exactly one solving setting (R03-G03-02), so any other setting does not solve; the tests
// still check it with the judge before relying on it. No state or fingerprint is hard-coded: every state is played
// from the catalog. Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreSimulation
@testable import PrismSymphonyCore

@Suite struct PrismSymphonySolutionsTests {
    typealias Action = PrismSymphonyAction
    typealias Play = PrismSymphonyPlay
    typealias State = PrismSymphonyState
    typealias Level = PrismSymphonyLevel

    enum TestError: Error, Sendable {
        case missing(String)
        case refused(String)
        case unexpected(String)
    }

    /// One named play state of the 12 saved states of US1 and its level.
    struct NamedPlay: Sendable {
        let name: String
        let level: Level
        let state: State
    }

    /// The result of driving a play and a trace with the same actions.
    struct Driven: Sendable {
        let play: Play
        let trace: PrismTrace
        let refused: Int
    }

    /// The largest setting space the blocked-state search enumerates per level.
    static let searchLimit: Int = 200_000

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PrismCurriculum, PrismCurriculumError> = {
        do throws(PrismCurriculumError) {
            return .success(try PrismCurriculum.load())
        } catch {
            return .failure(error)
        }
    }()

    // MARK: - Helpers

    /// The catalog entry `id`.
    static func entry(_ id: String) throws -> PrismCurriculumEntry {
        let curriculum: PrismCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
    }

    /// The catalog level `id`.
    static func level(_ id: String) throws -> Level {
        try entry(id).level
    }

    /// Applies `actions` to `play`; throws on the first refusal.
    static func apply(_ actions: [Action], to play: inout Play) throws {
        for action in actions {
            if case .failure(let rejection) = play.apply(action) {
                throw TestError.refused("\(play.level.id) \(action): \(rejection.reason)")
            }
        }
    }

    /// Applies `actions` to a fresh play of `level`; throws on the first refusal.
    static func played(_ level: Level, _ actions: [Action]) throws -> Play {
        var play: Play = Play(level: level)
        try apply(actions, to: &play)
        return play
    }

    /// The catalog witness of `entry` as play actions through `PrismSymphonyReplay.setActions` (one set per prism
    /// whose target differs from its start, prism order, then the commit; ticks from 0).
    static func witnessActions(_ entry: PrismCurriculumEntry) -> [Action] {
        let witness: PrismWitness = PrismWitness(target: entry.target, turns: entry.turns,
                                                 fewestSets: entry.fewestSets,
                                                 solvingSettings: entry.solvingSettings, work: 1,
                                                 contrast: entry.contrast, certificate: nil)
        return PrismSymphonyReplay.setActions(entry.level, witness: witness)
    }

    /// `actions` with ticks renumbered 1 … n through `TraceableAction.renumbered(tick:)`.
    static func renumbered(_ actions: [Action]) -> [Action] {
        var result: [Action] = []
        for (index, action) in actions.enumerated() { result.append(action.renumbered(tick: index + 1)) }
        return result
    }

    /// Throws unless `settings` does not solve `level` (the states below rely on it).
    static func requireUnsolved(_ level: Level, _ settings: PrismSettings) throws {
        if PrismSymphonyField.judge(level, settings).isSolved {
            throw TestError.unexpected("\(level.id) \(settings.indices) solves; pick other settings")
        }
    }

    /// The settings of the given indices.
    static func settings(_ indices: [Int]) -> PrismSettings {
        PrismSettings(indices: indices)
    }

    /// A state of the given values (the unchecked memberwise initialiser).
    static func state(_ level: Level, _ settings: PrismSettings, moves: Int, tick: Int, status: PrismStatus) -> State {
        State(levelFingerprint: level.fingerprint, settings: settings, movesSpent: moves, lastTick: tick,
              status: status)
    }

    /// The set actions (prism order, ticks from `firstTick`) that take `level` from its start to `target`.
    static func setsTo(_ level: Level, _ target: [Int], firstTick: Int) -> [Action] {
        let start: [Int] = level.startSettings.indices
        var actions: [Action] = []
        var tick: Int = firstTick
        for prism in 0..<target.count where target[prism] != start[prism] {
            actions.append(.set(prism: prism, index: target[prism], tick: tick))
            tick += 1
        }
        return actions
    }

    /// The first play, in catalog order and then in odometer order of the settings, committed at a setting the judge
    /// blocks with an unsounded junction (`conflict` false) or, with every junction sounding, with a conflicting
    /// neighbour pair (`conflict` true), reached by fewer sets than the budget so a move remains at the commit.
    /// Levels whose setting space exceeds ``searchLimit`` are skipped.
    static func blockedPlay(conflict: Bool) throws -> Play {
        let curriculum: PrismCurriculum = try loaded.get()
        for entry in curriculum.entries {
            let level: Level = entry.level
            if conflict && level.neighbours.isEmpty && level.impliedPairs.isEmpty { continue }
            var space: Int = 1
            for prism in level.prisms { space *= prism.allowed.count }
            if space > searchLimit { continue }
            let start: [Int] = level.startSettings.indices
            var indices: [Int] = Array(repeating: 0, count: level.prisms.count)
            for _ in 0..<space {
                var sets: Int = 0
                for prism in 0..<indices.count where indices[prism] != start[prism] { sets += 1 }
                let judgement: PrismJudgement = PrismSymphonyField.judge(level, settings(indices))
                let matches: Bool = conflict
                    ? judgement.firstUnsounded == nil && !judgement.conflicts.isEmpty
                    : judgement.firstUnsounded != nil
                if matches && sets < level.budget {
                    var actions: [Action] = setsTo(level, indices, firstTick: 1)
                    actions.append(.commit(tick: actions.count + 1))
                    return try played(level, actions)
                }
                // Odometer step: the last prism turns fastest.
                var position: Int = indices.count - 1
                while position >= 0 {
                    indices[position] += 1
                    if indices[position] < level.prisms[position].allowed.count { break }
                    indices[position] = 0
                    position -= 1
                }
            }
        }
        throw TestError.missing("no catalog level reaches a blocked \(conflict ? "conflict" : "chord") commit")
    }

    /// The play states of the 12 saved states of US1, built by playing catalog levels.
    static func namedPlays() throws -> [NamedPlay] {
        let one: PrismCurriculumEntry = try entry("ps-001")
        let five: PrismCurriculumEntry = try entry("ps-005")
        let mid: Level = try level("ps-023")
        let last: PrismCurriculumEntry = try entry("ps-100")
        // ps-001 out of moves: prism 0 turned +1 `budget` times, then the commit at a setting that does not solve.
        let first: Int = one.level.adjustablePrisms[0]
        let count: Int = one.level.prisms[first].allowed.count
        var outIndices: [Int] = one.level.startSettings.indices
        outIndices[first] = (outIndices[first] + one.level.budget) % count
        try requireUnsolved(one.level, settings(outIndices))
        var out: [Action] = []
        for tick in 1...one.level.budget { out.append(.turn(prism: first, by: 1, tick: tick)) }
        out.append(.commit(tick: one.level.budget + 1))
        // ps-023 with 3 moves: prism 0 turned +1, prism 1 set to 0, prism 2 turned −1 (prism 3 is fixed).
        #expect(mid.prisms.count == 4 && mid.adjustablePrisms == [0, 1, 2])
        let midActions: [Action] = [.turn(prism: 0, by: 1, tick: 1), .set(prism: 1, index: 0, tick: 2),
                                    .turn(prism: 2, by: -1, tick: 3)]
        let fresh: State = Play(level: one.level).state
        let midState: State = try played(mid, midActions).state
        let turned: State = try played(one.level, [.turn(prism: first, by: 1, tick: 1)]).state
        let set: State = try played(one.level, [.set(prism: first, index: count - 1, tick: 1)]).state
        let solved: State = try played(one.level, witnessActions(one)).state
        let lastState: State = try played(last.level, witnessActions(last)).state
        let keptFive: State = try played(five.level, witnessActions(five)).state
        let chord: Play = try blockedPlay(conflict: false)
        let conflict: Play = try blockedPlay(conflict: true)
        var plays: [NamedPlay] = []
        plays.append(NamedPlay(name: "fresh", level: one.level, state: fresh))
        plays.append(NamedPlay(name: "mid-ps-023", level: mid, state: midState))
        plays.append(NamedPlay(name: "turned", level: one.level, state: turned))
        plays.append(NamedPlay(name: "set", level: one.level, state: set))
        plays.append(NamedPlay(name: "out-of-moves", level: one.level, state: try played(one.level, out).state))
        plays.append(NamedPlay(name: "blocked-chord", level: chord.level, state: chord.state))
        plays.append(NamedPlay(name: "blocked-conflict", level: conflict.level, state: conflict.state))
        plays.append(NamedPlay(name: "solved", level: one.level, state: solved))
        plays.append(NamedPlay(name: "all-100", level: last.level, state: lastState))
        plays.append(NamedPlay(name: "aided", level: mid, state: midState))
        plays.append(NamedPlay(name: "tutorial-off", level: one.level, state: fresh))
        plays.append(NamedPlay(name: "clues-changed", level: one.level, state: fresh))
        plays.append(NamedPlay(name: "kept-five", level: five.level, state: keptFive))
        return plays
    }

    /// The named play `name` of `plays`.
    static func named(_ name: String, in plays: [NamedPlay]) throws -> NamedPlay {
        for play in plays where play.name == name { return play }
        throw TestError.missing(name)
    }

    /// Drives a fresh play of `level` and a trace with `actions`: every accepted action is recorded; refused actions
    /// are counted and not recorded.
    static func drive(_ level: Level, _ actions: [Action]) -> Driven {
        var play: Play = Play(level: level)
        var trace: PrismTrace = PrismTrace()
        var refused: Int = 0
        for action in actions {
            switch play.apply(action) {
            case .success: trace.record(action)
            case .failure: refused += 1
            }
        }
        return Driven(play: play, trace: trace, refused: refused)
    }

    /// The kept solution of driving `actions` on `level`, which must end solved with every action accepted.
    static func solution(_ level: Level, _ actions: [Action]) throws -> PrismKeptSolution {
        let driven: Driven = drive(level, actions)
        guard driven.refused == 0, driven.play.state.status == .solved else {
            throw TestError.unexpected("\(level.id): refused \(driven.refused), \(driven.play.state.status)")
        }
        let moves: Int = driven.play.state.movesSpent
        guard let kept = driven.trace.solution(level: level.id, movesSpent: moves) else {
            throw TestError.missing("no solution recorded on \(level.id)")
        }
        return kept
    }

    /// The canonical JSON text (sorted keys) of `value`.
    static func json<T: Encodable>(_ value: T) throws -> String {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return String(decoding: try encoder.encode(value), as: UTF8.self)
    }

    // MARK: - Play restore (T-011)

    @Test func restoreAcceptsTheTwelvePlayStates() throws {
        let plays: [NamedPlay] = try Self.namedPlays()
        #expect(plays.count == 13, "12 saved states plus the kept-solution state of ps-005")
        for named in plays {
            #expect(Play.restoreCheck(level: named.level, state: named.state) == .valid, "\(named.name) is valid")
            let restored: Play? = Play(level: named.level, restoring: named.state)
            #expect(restored != nil, "\(named.name) restores")
            guard var play = restored else { continue }
            #expect(play.state == named.state, "\(named.name) restores the same state")
            #expect(play.state.fingerprint == named.state.fingerprint, "\(named.name) fingerprint")
            #expect(play.level == named.level, "\(named.name) level")
            // Undo and redo start empty after a restore.
            let tick: Int = named.state.lastTick
            let undo: Result<State, ActionRejected> = play.apply(.undo(tick: tick))
            #expect(undo == .failure(ActionRejected(reason: .nothingToUndo, cue: .none)), "\(named.name) undo")
            let redo: Result<State, ActionRejected> = play.apply(.redo(tick: tick))
            #expect(redo == .failure(ActionRejected(reason: .nothingToRedo, cue: .none)), "\(named.name) redo")
            #expect(play.state == named.state, "\(named.name) unchanged by refused undo and redo")
        }
    }

    @Test func restoredStatesKeepTheirMeaning() throws {
        let plays: [NamedPlay] = try Self.namedPlays()
        var kinds: Set<String> = []
        for named in plays {
            switch named.state.status {
            case .playing: kinds.insert("playing")
            case .solved: kinds.insert("solved")
            case .blocked(.unsoundedChord): kinds.insert("chord")
            case .blocked(.conflict): kinds.insert("conflict")
            case .failed(.noMovesLeft): kinds.insert("noMovesLeft")
            case .failed(.impossible): kinds.insert("impossible")
            }
        }
        #expect(kinds == ["playing", "solved", "chord", "conflict", "noMovesLeft"])
        let mid: NamedPlay = try Self.named("mid-ps-023", in: plays)
        #expect(mid.state.movesSpent == 3 && mid.state.status == .playing && mid.state.lastTick == 3)
        // Solved: no move can be applied.
        let solved: NamedPlay = try Self.named("solved", in: plays)
        var solvedPlay: Play = try #require(Play(level: solved.level, restoring: solved.state))
        let prism: Int = solved.level.adjustablePrisms[0]
        let turn: Result<State, ActionRejected> = solvedPlay.apply(.turn(prism: prism, by: 1,
                                                                          tick: solved.state.lastTick))
        #expect(turn == .failure(ActionRejected(reason: .levelEnded, cue: .none)))
        // Out of moves: restored failed, restart is accepted.
        let out: NamedPlay = try Self.named("out-of-moves", in: plays)
        #expect(out.state.movesSpent == out.level.budget)
        var outPlay: Play = try #require(Play(level: out.level, restoring: out.state))
        let restart: Result<State, ActionRejected> = outPlay.apply(.restart(tick: out.state.lastTick))
        if case .success(let next) = restart {
            #expect(next.status == .playing && next.movesSpent == 0 && next.settings == out.level.startSettings)
        } else {
            Issue.record("restart after a restored failure is accepted")
        }
        // Blocked (both reasons): still playing, a move is accepted.
        let blockedNames: [String] = ["blocked-chord", "blocked-conflict"]
        for name in blockedNames {
            let blocked: NamedPlay = try Self.named(name, in: plays)
            var play: Play = try #require(Play(level: blocked.level, restoring: blocked.state))
            let adjustable: Int = blocked.level.adjustablePrisms[0]
            let move: Result<State, ActionRejected> = play.apply(.turn(prism: adjustable, by: 1,
                                                                        tick: blocked.state.lastTick))
            if case .success(let next) = move {
                #expect(next.status == .playing && next.movesSpent == blocked.state.movesSpent + 1, "\(name)")
            } else {
                Issue.record("a move after a restored \(name) is accepted")
            }
        }
    }

    @Test func restoredPlayRefusesAStaleTick() throws {
        let plays: [NamedPlay] = try Self.namedPlays()
        var checked: Int = 0
        for named in plays where named.state.lastTick > 0 {
            guard var play = Play(level: named.level, restoring: named.state) else {
                Issue.record("\(named.name) does not restore")
                continue
            }
            // Restart passes the level-ended check, so the tick rule is what refuses it.
            let result: Result<State, ActionRejected> = play.apply(.restart(tick: named.state.lastTick - 1))
            #expect(result == .failure(ActionRejected(reason: .staleTick, cue: .none)), "\(named.name) stale")
            #expect(play.state == named.state)
            checked += 1
        }
        #expect(checked >= 9)
        // The mid-level state refuses a stale turn and continues normally at its own tick.
        let mid: NamedPlay = try Self.named("mid-ps-023", in: plays)
        var play: Play = try #require(Play(level: mid.level, restoring: mid.state))
        let stale: Result<State, ActionRejected> = play.apply(.turn(prism: 0, by: 1, tick: mid.state.lastTick - 1))
        #expect(stale == .failure(ActionRejected(reason: .staleTick, cue: .none)))
        let turn: Result<State, ActionRejected> = play.apply(.turn(prism: 0, by: 1, tick: mid.state.lastTick))
        if case .success(let next) = turn {
            #expect(next.movesSpent == 4)
        } else {
            Issue.record("a turn at the stored tick is accepted")
        }
        // Undo right after that accepted turn works (the restored play keeps its own new history only).
        let undo: Result<State, ActionRejected> = play.apply(.undo(tick: mid.state.lastTick))
        if case .success(let back) = undo {
            #expect(back == mid.state)
        } else {
            Issue.record("undo of a move made after the restore is accepted")
        }
        let again: Result<State, ActionRejected> = play.apply(.undo(tick: mid.state.lastTick))
        #expect(again == .failure(ActionRejected(reason: .nothingToUndo, cue: .none)), "nothing before the restore")
    }

    @Test func restoreRefusesTheCounterexamples() throws {
        let two: Level = try Self.level("ps-002")
        #expect(two.budget == 7)
        // Counterexample 1: ps-002 claimed solved at its start settings, which do not solve it.
        try Self.requireUnsolved(two, two.startSettings)
        let claim: State = Self.state(two, two.startSettings, moves: 0, tick: 0, status: .solved)
        #expect(Play.restoreCheck(level: two, state: claim) == .statusMismatch, "counterexample 1")
        #expect(Play(level: two, restoring: claim) == nil, "counterexample 1")
        let claimLater: State = Self.state(two, two.startSettings, moves: 3, tick: 5, status: .solved)
        #expect(Play.restoreCheck(level: two, state: claimLater) == .statusMismatch, "counterexample 1, moves spent")
        // Counterexample 2: 15 moves spent on ps-082, budget 14; 14 is accepted.
        let budget14: Level = try Self.level("ps-082")
        #expect(budget14.budget == 14)
        let over: State = Self.state(budget14, budget14.startSettings, moves: 15, tick: 20, status: .playing)
        #expect(Play.restoreCheck(level: budget14, state: over) == .invalidPlay, "counterexample 2")
        #expect(Play(level: budget14, restoring: over) == nil, "counterexample 2")
        let atBudget: State = Self.state(budget14, budget14.startSettings, moves: 14, tick: 20, status: .playing)
        #expect(Play.restoreCheck(level: budget14, state: atBudget) == .valid, "14 moves on budget 14")
        #expect(Play(level: budget14, restoring: atBudget)?.state == atBudget)
    }

    @Test func restoreRefusesOutOfRangeValues() throws {
        let one: Level = try Self.level("ps-001")
        let two: Level = try Self.level("ps-002")
        // ps-001: prism 0 of 4 transfers, prism 1 of 4, prism 2 fixed.
        #expect(one.prisms.count == 3 && one.prisms[0].allowed.count == 4 && !one.prisms[2].isAdjustable)
        let start: [Int] = one.startSettings.indices
        let allowed: Int = one.prisms[0].allowed.count
        var past: [Int] = start
        past[0] = allowed
        var below: [Int] = start
        below[0] = -1
        var fixedAtOne: [Int] = start
        fixedAtOne[2] = 1
        var end: [Int] = start
        end[0] = allowed - 1
        let invalid: [(String, State)] = [
            ("an index one past its list", Self.state(one, Self.settings(past), moves: 1, tick: 1, status: .playing)),
            ("an index below its list", Self.state(one, Self.settings(below), moves: 1, tick: 1, status: .playing)),
            ("a fixed prism at index 1",
             Self.state(one, Self.settings(fixedAtOne), moves: 1, tick: 1, status: .playing)),
            ("one index too few",
             Self.state(one, Self.settings(Array(start.dropLast())), moves: 1, tick: 1, status: .playing)),
            ("one index too many",
             Self.state(one, Self.settings(start + [0]), moves: 1, tick: 1, status: .playing)),
            ("negative moves", Self.state(one, one.startSettings, moves: -1, tick: 1, status: .playing)),
            ("moves above the budget",
             Self.state(one, one.startSettings, moves: one.budget + 1, tick: 9, status: .playing)),
            ("a negative tick", Self.state(one, one.startSettings, moves: 0, tick: -1, status: .playing)),
            // A wrong level fingerprint: ps-002's start state given to ps-001.
            ("a wrong level fingerprint", Play(level: two).state),
            ("an empty fingerprint",
             State(levelFingerprint: "", settings: one.startSettings, movesSpent: 0, lastTick: 0,
                   status: .playing)),
        ]
        for (name, state) in invalid {
            #expect(Play.restoreCheck(level: one, state: state) == .invalidPlay, "\(name)")
            #expect(Play(level: one, restoring: state) == nil, "\(name)")
        }
        // The last index of the allowed list is accepted.
        let atEnd: State = Self.state(one, Self.settings(end), moves: 1, tick: 1, status: .playing)
        #expect(Play.restoreCheck(level: one, state: atEnd) == .valid, "the last index of the allowed list")
        #expect(Play(level: one, restoring: atEnd)?.state == atEnd)
        // A fresh state at a large tick is accepted (the tick is checked only for sign).
        let late: State = Self.state(one, one.startSettings, moves: 0, tick: 1_000_000, status: .playing)
        #expect(Play.restoreCheck(level: one, state: late) == .valid)
    }

    @Test func restoreRefusesStatusesTheJudgementDoesNotGive() throws {
        let two: Level = try Self.level("ps-002")
        try Self.requireUnsolved(two, two.startSettings)
        let blocked: State = try Self.played(two, [.commit(tick: 1)]).state
        guard case .blocked(let reason) = blocked.status else {
            Issue.record("ps-002's start commit gives \(blocked.status)")
            return
        }
        #expect(Play.restoreCheck(level: two, state: blocked) == .valid)
        // The internal block rule names the same reason (one owner of the rule).
        #expect(reason == Play.block(of: PrismSymphonyField.judge(two, two.startSettings)))
        // A blocked status with every move spent: a commit there fails out of moves.
        let spent: State = Self.state(two, two.startSettings, moves: two.budget, tick: 9, status: .blocked(reason))
        #expect(Play.restoreCheck(level: two, state: spent) == .statusMismatch, "blocked with every move spent")
        #expect(Play(level: two, restoring: spent) == nil)
        let spentFailed: State = Self.state(two, two.startSettings, moves: two.budget, tick: 9,
                                            status: .failed(.noMovesLeft))
        #expect(Play.restoreCheck(level: two, state: spentFailed) == .valid, "noMovesLeft at the budget")
        let spentPlaying: State = Self.state(two, two.startSettings, moves: two.budget, tick: 9, status: .playing)
        #expect(Play.restoreCheck(level: two, state: spentPlaying) == .valid, "playing at the budget")
        // Solved at the target settings is valid; solved at the budget too.
        let target: PrismSettings = try Self.entry("ps-002").target
        let atTarget: State = Self.state(two, target, moves: 2, tick: 3, status: .solved)
        #expect(Play.restoreCheck(level: two, state: atTarget) == .valid, "solved at the solving setting")
        // A failure with moves left, a reason the judge does not give, an impossibility on a solvable level.
        var wrongReason: PrismBlock = .unsoundedChord(junction: two.junctions.count)
        if case .unsoundedChord(let junction) = reason, junction != 0 { wrongReason = .unsoundedChord(junction: 0) }
        let pair: NeighbourPair = NeighbourPair(a: VoicePosition(voice: 0, k: 0), b: VoicePosition(voice: 1, k: 0))
        var mismatches: [(String, PrismStatus)] = [
            ("noMovesLeft with moves left", .failed(.noMovesLeft)),
            ("another junction", .blocked(wrongReason)),
            ("impossible on a solvable level", .failed(.impossible)),
        ]
        if reason != .conflict(pair) {
            mismatches.append(("a conflict the judge does not name", .blocked(.conflict(pair))))
        }
        for (name, status) in mismatches {
            let state: State = Self.state(two, two.startSettings, moves: 1, tick: 2, status: status)
            #expect(Play.restoreCheck(level: two, state: state) == .statusMismatch, "\(name)")
            #expect(Play(level: two, restoring: state) == nil, "\(name)")
        }
        // A blocked status at the solving setting (the judge solves there).
        let blockedAtTarget: State = Self.state(two, target, moves: 2, tick: 3, status: .blocked(reason))
        #expect(Play.restoreCheck(level: two, state: blockedAtTarget) == .statusMismatch, "blocked where it solves")
    }

    // MARK: - Status text (T-011)

    @Test func statusTextInvertsForEveryCase() {
        let pairs: [NeighbourPair] = [
            NeighbourPair(a: VoicePosition(voice: 0, k: 1), b: VoicePosition(voice: 1, k: 0)),
            NeighbourPair(a: VoicePosition(voice: 1, k: 10), b: VoicePosition(voice: 2, k: 11)),
        ]
        var statuses: [PrismStatus] = [.playing, .solved, .failed(.noMovesLeft), .failed(.impossible)]
        let junctions: [Int] = [0, 1, 5, 12]
        for junction in junctions { statuses.append(.blocked(.unsoundedChord(junction: junction))) }
        for pair in pairs { statuses.append(.blocked(.conflict(pair))) }
        for status in statuses {
            #expect(status.canonicalText == status.text, "\(status)")
            #expect(PrismStatus(canonicalText: status.canonicalText) == status, "\(status.canonicalText)")
            #expect(PrismStatus(text: status.text) == status, "internal \(status.text)")
        }
        #expect(PrismStatus.playing.canonicalText == "playing")
        #expect(PrismStatus.solved.canonicalText == "solved")
        #expect(PrismStatus.blocked(.unsoundedChord(junction: 5)).canonicalText == "blocked chord 5")
        #expect(PrismStatus.blocked(.conflict(pairs[1])).canonicalText == "blocked conflict 1 10 2 11")
        #expect(PrismStatus.failed(.noMovesLeft).canonicalText == "failed noMovesLeft")
        #expect(PrismStatus.failed(.impossible).canonicalText == "failed impossible")
    }

    @Test func unknownStatusTextsAreRefused() {
        let unknown: [String] = [
            "", "Playing", "playing ", " solved", "SOLVED", "blocked", "blocked chord", "blocked chord -1",
            "blocked chord 01", "blocked chord +1", "blocked chord 1.0", "blocked  chord 1", "blocked chord 1 2",
            "blocked conflict 0 1 1", "blocked conflict 0 1 1 0 2", "blocked conflict 0 -1 1 0",
            "blocked conflict 00 1 1 0", "blocked unsoundedChord 0", "failed", "failed other", "failed noMovesLeft ",
            "failed NoMovesLeft", "won", "chord 0", "solved\n",
        ]
        for text in unknown {
            #expect(PrismStatus(canonicalText: text) == nil, "\(text.debugDescription) is not a status")
        }
    }

    // MARK: - Trace (T-021)

    @Test func traceKindsAndRenumbering() {
        let cases: [(Action, TraceKind)] = [
            (.turn(prism: 2, by: -1, tick: 7), .move), (.set(prism: 1, index: 3, tick: 8), .move),
            (.undo(tick: 9), .undo), (.redo(tick: 10), .redo), (.restart(tick: 11), .restart),
            (.commit(tick: 12), .commit),
        ]
        for (action, kind) in cases {
            #expect(action.traceKind == kind, "\(action)")
            #expect(action.renumbered(tick: 3).tick == 3, "\(action)")
        }
        #expect(Action.turn(prism: 2, by: -1, tick: 7).renumbered(tick: 1) == .turn(prism: 2, by: -1, tick: 1))
        #expect(Action.set(prism: 1, index: 3, tick: 8).renumbered(tick: 2) == .set(prism: 1, index: 3, tick: 2))
        #expect(Action.commit(tick: 12).renumbered(tick: 4) == .commit(tick: 4))
        let commit: Action = Action.commit(tick: 5)
        #expect(commit == .commit(tick: 5))
    }

    @Test func traceKeepsTheEffectiveActions() throws {
        let entry: PrismCurriculumEntry = try Self.entry("ps-001")
        let level: Level = entry.level
        // ps-001: prism 0 of 4 transfers from 0, prism 1 of 4 from 2, prism 2 fixed; its only solve is (1, 0, 0).
        #expect(entry.target == Self.settings([1, 0, 0]) && entry.solvingSettings == 1)
        #expect(level.startSettings == Self.settings([0, 2, 0]) && level.budget == 7)
        try Self.requireUnsolved(level, Self.settings([1, 2, 0]))
        try Self.requireUnsolved(level, Self.settings([0, 0, 0]))
        try Self.requireUnsolved(level, Self.settings([3, 0, 0]))
        // A turn and a blocked commit, cleared by a restart; a set and a blocked commit that is undone; a set
        // undone, redone and undone again; then a turn and the solve.
        let actions: [Action] = [
            .turn(prism: 0, by: 1, tick: 1), .commit(tick: 2), .restart(tick: 3),
            .set(prism: 1, index: 0, tick: 4), .commit(tick: 5), .undo(tick: 6),
            .set(prism: 0, index: 3, tick: 7), .undo(tick: 8), .redo(tick: 9), .undo(tick: 10),
            .turn(prism: 0, by: 1, tick: 11), .commit(tick: 12),
        ]
        let driven: Driven = Self.drive(level, actions)
        #expect(driven.refused == 0)
        let kept: PrismKeptSolution = try Self.solution(level, actions)
        let expected: [Action] = [.set(prism: 1, index: 0, tick: 1), .turn(prism: 0, by: 1, tick: 2),
                                  .commit(tick: 3)]
        #expect(kept == PrismKeptSolution(level: "ps-001", actions: expected, moves: 2))
        for (index, action) in kept.actions.enumerated() { #expect(action.tick == index + 1) }
        #expect(PrismSolutions.verifies(kept, level: level))
        // A blocked commit that stays in the history is left out of the solution.
        let kept2: PrismKeptSolution = try Self.solution(level, [
            .set(prism: 1, index: 0, tick: 1), .commit(tick: 2), .turn(prism: 0, by: 1, tick: 3), .commit(tick: 4),
        ])
        #expect(kept2 == PrismKeptSolution(level: "ps-001", actions: expected, moves: 2))
        // An undone restart brings back the move before it.
        let kept3: PrismKeptSolution = try Self.solution(level, [
            .turn(prism: 0, by: 1, tick: 1), .restart(tick: 2), .undo(tick: 3), .set(prism: 1, index: 0, tick: 4),
            .commit(tick: 5),
        ])
        let expected3: [Action] = [.turn(prism: 0, by: 1, tick: 1), .set(prism: 1, index: 0, tick: 2),
                                   .commit(tick: 3)]
        #expect(kept3 == PrismKeptSolution(level: "ps-001", actions: expected3, moves: 2))
        #expect(PrismSolutions.verifies(kept3, level: level))
        // Turns that wrap round the allowed list: prism 1 from 2 by +1 twice reaches 0.
        let kept4: PrismKeptSolution = try Self.solution(level, [
            .turn(prism: 0, by: 1, tick: 1), .turn(prism: 1, by: 1, tick: 2), .turn(prism: 1, by: 1, tick: 3),
            .commit(tick: 4),
        ])
        #expect(kept4.moves == 3 && kept4.actions.count == 4)
        #expect(PrismSolutions.verifies(kept4, level: level))
    }

    @Test func traceGivesNoSolutionBeforeASolveOrAcrossARestore() throws {
        let one: Level = try Self.level("ps-001")
        let driven: Driven = Self.drive(one, [.turn(prism: 0, by: 1, tick: 1)])
        #expect(driven.play.state.status == .playing)
        #expect(PrismTrace() == PrismTrace())
        // ps-001 restored with 1 move spent and solved by 1 more: the trace saw 1 of the 2 moves, so it keeps none.
        let saved: State = try Self.played(one, [.turn(prism: 0, by: 1, tick: 1)]).state
        var play: Play = try #require(Play(level: one, restoring: saved))
        var trace: PrismTrace = PrismTrace()
        let rest: [Action] = [.set(prism: 1, index: 0, tick: 2), .commit(tick: 3)]
        for action in rest {
            if case .success = play.apply(action) { trace.record(action) } else { Issue.record("\(action) refused") }
        }
        #expect(play.state.status == .solved && play.state.movesSpent == 2)
        #expect(trace.solution(level: "ps-001", movesSpent: play.state.movesSpent) == nil)
    }

    @Test func keepRuleTakesFewerMovesAndATieKeepsTheOld() throws {
        let entry: PrismCurriculumEntry = try Self.entry("ps-001")
        let one: Level = entry.level
        // Three moves: the catalog's turn witness (prism 0 +1, prism 1 +1 twice).
        let three: PrismKeptSolution = try Self.solution(one, PrismSymphonyReplay.turnActions(
            for: PrismWitness(target: entry.target, turns: entry.turns, fewestSets: entry.fewestSets,
                              solvingSettings: entry.solvingSettings, work: 1, contrast: entry.contrast,
                              certificate: nil)))
        // Another three: prism 0 set twice to 1, then prism 1 set to 0.
        let otherThree: PrismKeptSolution = try Self.solution(one, [
            .set(prism: 0, index: 1, tick: 1), .set(prism: 0, index: 1, tick: 2), .set(prism: 1, index: 0, tick: 3),
            .commit(tick: 4),
        ])
        // Two: the catalog's set witness; another two: the same sets in the other order.
        let two: PrismKeptSolution = try Self.solution(one, Self.witnessActions(entry))
        let otherTwo: PrismKeptSolution = try Self.solution(one, [
            .set(prism: 1, index: 0, tick: 1), .set(prism: 0, index: 1, tick: 2), .commit(tick: 3),
        ])
        #expect(three.moves == 3 && otherThree.moves == 3 && two.moves == 2 && otherTwo.moves == 2)
        #expect(two != otherTwo && three != otherThree)
        #expect(KeptSolutions.keeps(three, over: nil))
        #expect(KeptSolutions.keeps(two, over: three))
        #expect(!KeptSolutions.keeps(otherThree, over: two))
        #expect(!KeptSolutions.keeps(otherTwo, over: two), "a tie keeps the old")
        var kept: PrismKeptSolution? = nil
        let sequence: [PrismKeptSolution] = [three, two, otherThree, otherTwo]
        for candidate in sequence where KeptSolutions.keeps(candidate, over: kept) { kept = candidate }
        #expect(kept == two)
    }

    // MARK: - Reconciliation (T-021)

    @Test func counterexampleThreeIsDroppedWithCountOne() throws {
        let curriculum: PrismCurriculum = try Self.loaded.get()
        let five: Level = try Self.level("ps-005")
        let six: Level = try Self.level("ps-006")
        #expect(five.budget == 6 && six.budget == 6)
        let sixKept: PrismKeptSolution = try Self.solution(six, Self.witnessActions(try Self.entry("ps-006")))
        #expect(PrismSolutions.verifies(sixKept, level: six))
        let foreign: PrismKeptSolution = PrismKeptSolution(level: "ps-005", actions: sixKept.actions,
                                                           moves: sixKept.moves)
        #expect(!PrismSolutions.verifies(foreign, level: five))
        let alone: (kept: [PrismKeptSolution], dropped: Int) = PrismSolutions.reconcile([foreign], catalog: curriculum)
        #expect(alone.kept.isEmpty && alone.dropped == 1)
        // With ps-005's own solution beside it: the foreign one is dropped, the honest ones stay.
        let fiveKept: PrismKeptSolution = try Self.solution(five, Self.witnessActions(try Self.entry("ps-005")))
        let mixed: (kept: [PrismKeptSolution], dropped: Int) = PrismSolutions.reconcile([sixKept, foreign],
                                                                                        catalog: curriculum)
        #expect(mixed.kept == [sixKept] && mixed.dropped == 1)
        let both: (kept: [PrismKeptSolution], dropped: Int) = PrismSolutions.reconcile([sixKept, fiveKept],
                                                                                       catalog: curriculum)
        #expect(both.kept == [fiveKept, sixKept] && both.dropped == 0, "sorted by level id")
    }

    @Test func solutionsAboveSixtyFourActionsAreDropped() throws {
        let curriculum: PrismCurriculum = try Self.loaded.get()
        let one: Level = try Self.level("ps-001")
        #expect(KeptSolutions.maxActions == 64)
        // A set, 30 undo and redo pairs (free), a blocked commit (free), the second set and the solving commit:
        // 1 + 60 + 1 + 1 + 1 = 64 actions, all accepted, 2 moves.
        try Self.requireUnsolved(one, Self.settings([1, 2, 0]))
        var head: [Action] = [.set(prism: 0, index: 1, tick: 1)]
        var tick: Int = 2
        for _ in 0..<30 {
            head.append(.undo(tick: tick))
            head.append(.redo(tick: tick + 1))
            tick += 2
        }
        head.append(.commit(tick: tick))
        tick += 1
        var exact: [Action] = head
        exact.append(.set(prism: 1, index: 0, tick: tick))
        exact.append(.commit(tick: tick + 1))
        // The long one commits once more while blocked: 65 actions, the same 2 moves.
        var long: [Action] = head
        long.append(.commit(tick: tick))
        long.append(.set(prism: 1, index: 0, tick: tick + 1))
        long.append(.commit(tick: tick + 2))
        #expect(exact.count == 64 && long.count == 65)
        #expect(try Self.played(one, exact).state.status == .solved)
        let longPlay: Play = try Self.played(one, long)
        #expect(longPlay.state.status == .solved && longPlay.state.movesSpent == 2)
        let atLimit: PrismKeptSolution = PrismKeptSolution(level: "ps-001", actions: exact, moves: 2)
        let overLimit: PrismKeptSolution = PrismKeptSolution(level: "ps-001", actions: long, moves: 2)
        #expect(PrismSolutions.verifies(atLimit, level: one))
        #expect(!PrismSolutions.verifies(overLimit, level: one))
        let result: (kept: [PrismKeptSolution], dropped: Int) = PrismSolutions.reconcile([overLimit],
                                                                                         catalog: curriculum)
        #expect(result.kept.isEmpty && result.dropped == 1)
        let kept: (kept: [PrismKeptSolution], dropped: Int) = PrismSolutions.reconcile([atLimit], catalog: curriculum)
        #expect(kept.kept == [atLimit] && kept.dropped == 0)
    }

    @Test func wrongMovesUnknownLevelsRefusalsAndEmptySolutionsAreDropped() throws {
        let curriculum: PrismCurriculum = try Self.loaded.get()
        let one: PrismCurriculumEntry = try Self.entry("ps-001")
        let good: PrismKeptSolution = try Self.solution(one.level, Self.witnessActions(one))
        let miscounted: PrismKeptSolution = PrismKeptSolution(level: "ps-001", actions: good.actions,
                                                              moves: good.moves + 1)
        let unknown: PrismKeptSolution = PrismKeptSolution(level: "ps-101", actions: good.actions, moves: good.moves)
        let empty: PrismKeptSolution = PrismKeptSolution(level: "ps-001", actions: [], moves: 0)
        // An action the play refuses (a fixed prism) before an otherwise solving replay.
        var refusedActions: [Action] = [.set(prism: 2, index: 0, tick: 1)]
        for action in good.actions { refusedActions.append(action.renumbered(tick: action.tick + 1)) }
        let refused: PrismKeptSolution = PrismKeptSolution(level: "ps-001", actions: refusedActions,
                                                           moves: good.moves)
        // A replay that does not end solved (the commit left out).
        let unsolved: PrismKeptSolution = PrismKeptSolution(level: "ps-001", actions: Array(good.actions.dropLast()),
                                                            moves: good.moves)
        let bad: [PrismKeptSolution] = [miscounted, empty, refused, unsolved]
        for solution in bad { #expect(!PrismSolutions.verifies(solution, level: one.level), "\(solution)") }
        let result: (kept: [PrismKeptSolution], dropped: Int) = PrismSolutions.reconcile(
            [miscounted, unknown, empty, refused, unsolved], catalog: curriculum)
        #expect(result.kept.isEmpty && result.dropped == 5)
        let clean: (kept: [PrismKeptSolution], dropped: Int) = PrismSolutions.reconcile([good], catalog: curriculum)
        #expect(clean.kept == [good] && clean.dropped == 0)
        // A second solution of the same level is dropped (the first in list order stays).
        let twice: (kept: [PrismKeptSolution], dropped: Int) = PrismSolutions.reconcile([good, good],
                                                                                        catalog: curriculum)
        #expect(twice.kept == [good] && twice.dropped == 1)
    }

    @Test func everyCatalogWitnessIsAKeptSolution() throws {
        let curriculum: PrismCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        var kept: [PrismKeptSolution] = []
        var longest: Int = 0
        for entry in curriculum.entries {
            let actions: [Action] = Self.witnessActions(entry)
            let solution: PrismKeptSolution = try Self.solution(entry.level, actions)
            let moves: Int = actions.count - 1
            #expect(solution == PrismKeptSolution(level: entry.level.id, actions: Self.renumbered(actions),
                                                  moves: moves), "\(entry.level.id)")
            #expect(solution.actions.count <= entry.level.budget + 1, "\(entry.level.id)")
            #expect(PrismSolutions.verifies(solution, level: entry.level), "\(entry.level.id)")
            longest = max(longest, solution.actions.count)
            kept.append(solution)
        }
        #expect(kept.count == 100)
        #expect(longest <= 15, "an honest trace holds at most 14 moves and a commit in this catalog")
        let result: (kept: [PrismKeptSolution], dropped: Int) = PrismSolutions.reconcile(kept, catalog: curriculum)
        #expect(result.kept == kept && result.dropped == 0)
    }

    // MARK: - Coding (T-021)

    @Test func keptActionsEncodeAsTheActionsOwnJSON() throws {
        let one: Level = try Self.level("ps-001")
        let kept: PrismKeptSolution = try Self.solution(one, [
            .set(prism: 1, index: 0, tick: 4), .turn(prism: 0, by: 1, tick: 9), .commit(tick: 10),
        ])
        #expect(kept.actions.count == 3)
        let last: Action = try #require(kept.actions.last)
        #expect(try Self.json(last) == "{\"commit\":{\"tick\":3}}")
        var expected: String = "{\"actions\":["
        expected += "{\"set\":{\"index\":0,\"prism\":1,\"tick\":1}},"
        expected += "{\"turn\":{\"by\":1,\"prism\":0,\"tick\":2}},"
        expected += "{\"commit\":{\"tick\":3}}],\"level\":\"ps-001\",\"moves\":2}"
        #expect(try Self.json(kept) == expected)
        let decoded: PrismKeptSolution = try JSONDecoder().decode(PrismKeptSolution.self, from: Data(expected.utf8))
        #expect(decoded == kept)
        let others: [(Action, String)] = [
            (.turn(prism: 2, by: -1, tick: 3), "{\"turn\":{\"by\":-1,\"prism\":2,\"tick\":3}}"),
            (.undo(tick: 4), "{\"undo\":{\"tick\":4}}"),
            (.redo(tick: 5), "{\"redo\":{\"tick\":5}}"),
            (.restart(tick: 6), "{\"restart\":{\"tick\":6}}"),
        ]
        for (action, text) in others { #expect(try Self.json(action) == text, "\(action)") }
    }
}
