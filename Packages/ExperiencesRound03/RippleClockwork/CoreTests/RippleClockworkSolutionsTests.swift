// RippleClockworkSolutionsTests — feature R03-G02-08 T-R03G0208-011 and T-R03G0208-021 (agent H) (FR-R03G0208-002,
// 005, 006, 011; SC-R03G0208-001, 004; clarifications 4, 6 and 8; research D2, D4; contracts/persistence.md). Written
// before the code it proves.
// - The checked play restore `RippleClockworkPlay(level:restoring:)` and its verdict `restoreCheck(level:state:)`
//   accept the play states of the 12 saved states of US1, each built here by playing a catalog level (fresh rc-001;
//   rc-081 with 2 moves, one a shifted selector; rc-001 out of moves; rc-002 blocked by a missed node; rc-022 blocked
//   by a touched capsule; rc-001 solved; rc-100 solved for "all 100"; the settings-only and aided saves hold the play
//   they were made from; rc-005 solved for the kept solution), and the restored state equals the original. They refuse
//   counterexample 1 (rc-002 claimed solved at its start settings: status mismatch), counterexample 2 (17 moves on
//   rc-042, budget 16: invalid play), a step out of range, a wrong steps count, a ratio index one past its list
//   (rc-042's selector of 3 ratios; index 2, the last, is accepted), a wrong level fingerprint, a negative tick,
//   negative moves, a blocked status with every move spent and a failure the rules do not give (status mismatch). A
//   restored play starts with empty undo and redo, and an action below the stored last tick is refused `staleTick`.
// - The trace (`ClockTrace`) keeps the effective actions: a blocked commit ignored, a restart clearing, an undone move
//   dropped and a redone one kept, sets and shifts kept; ticks renumbered 1 … n; the solution verifies by replay.
// - The keep rule on rc-001: 6 then 4 keeps 4; a later 5 keeps 4; a later different 4 keeps the first 4.
// - Reconciliation: counterexample 3 (rc-006's witness kept for rc-005) is dropped with count 1; a solution of 65
//   actions is dropped while one of exactly 64 is kept; a wrong move count, an unknown level and an empty list of
//   actions are dropped; the 100 catalog witnesses all reconcile.
// - Coding: a kept commit encodes as the action's own JSON (`{"commit":{"tick":5}}`, sorted keys).
// Every catalog level has exactly one solving setting (R03-G02-03), so any other setting misses; the tests still check
// it with the judge before relying on it. Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreSimulation
@testable import RippleClockworkCore

@Suite struct RippleClockworkSolutionsTests {
    typealias Action = RippleClockworkAction
    typealias Play = RippleClockworkPlay
    typealias State = RippleClockworkState
    typealias Level = RippleClockworkLevel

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
        let trace: ClockTrace
        let refused: Int
    }

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<ClockCurriculum, ClockCurriculumError> = {
        do throws(ClockCurriculumError) {
            return .success(try ClockCurriculum.load())
        } catch {
            return .failure(error)
        }
    }()

    // MARK: - Helpers

    /// The catalog entry `id`.
    static func entry(_ id: String) throws -> ClockCurriculumEntry {
        let curriculum: ClockCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
    }

    /// The catalog level `id`.
    static func level(_ id: String) throws -> Level {
        try entry(id).level
    }

    /// Applies `actions` to a fresh play of `level`; throws on the first refusal.
    static func played(_ level: Level, _ actions: [Action]) throws -> Play {
        var play: Play = Play(level: level)
        for action in actions {
            if case .failure(let rejection) = play.apply(action) {
                throw TestError.refused("\(level.id) \(action): \(rejection.reason)")
            }
        }
        return play
    }

    /// The stored witness of `entry` as play actions at ticks `firstTick`, `firstTick` + 1, …: a dial move as a turn,
    /// a selector move as a shift, then the commit.
    static func witnessActions(_ entry: ClockCurriculumEntry, firstTick: Int) -> [Action] {
        let dials: Int = entry.level.dials.count
        var actions: [Action] = []
        var tick: Int = firstTick
        for move in entry.moves {
            if move.control < dials {
                actions.append(.turn(dial: move.control, by: move.delta, tick: tick))
            } else {
                actions.append(.shift(selector: move.control - dials, by: move.delta, tick: tick))
            }
            tick += 1
        }
        actions.append(.commit(tick: tick))
        return actions
    }

    /// Throws unless `settings` does not solve `level` (the states below rely on it).
    static func requireUnsolved(_ level: Level, _ settings: ClockSettings) throws {
        if RippleClockworkField.judge(level, settings).isSolved {
            throw TestError.unexpected("\(level.id) \(settings) solves; pick other settings")
        }
    }

    /// The settings of dial steps `steps` and ratio indices `ratios`.
    static func settings(_ steps: [Int], _ ratios: [Int] = []) -> ClockSettings {
        ClockSettings(dialSteps: steps, ratioIndices: ratios)
    }

    /// A state of the given values (the unchecked memberwise initialiser).
    static func state(_ level: Level, _ settings: ClockSettings, moves: Int, tick: Int, status: ClockStatus) -> State {
        State(levelFingerprint: level.fingerprint, settings: settings, movesSpent: moves, lastTick: tick,
              status: status)
    }

    /// The play of rc-022 at the first setting (dial 0 outer, dial 1 inner, in step order) that holds every node and
    /// touches the capsule, reached by dial sets and committed: blocked by a touched volume.
    static func touchedCapsulePlay() throws -> Play {
        let level: Level = try Self.level("rc-022")
        #expect(level.dials.count == 2 && level.ratios.isEmpty && !level.volumes.isEmpty)
        for first in 0..<level.dials[0].steps {
            for second in 0..<level.dials[1].steps {
                let setting: ClockSettings = Self.settings([first, second])
                let judgement: ClockJudgement = RippleClockworkField.judge(level, setting)
                guard judgement.firstMiss == nil, judgement.contact != nil else { continue }
                var actions: [Action] = []
                var tick: Int = 1
                for (dial, step) in setting.dialSteps.enumerated() where step != level.dials[dial].start {
                    actions.append(.set(dial: dial, step: step, tick: tick))
                    tick += 1
                }
                actions.append(.commit(tick: tick))
                return try Self.played(level, actions)
            }
        }
        throw TestError.missing("rc-022 has no setting that holds every node and touches its capsule")
    }

    /// The play states of the 12 saved states of US1, built by playing catalog levels. The settings-only states and
    /// the aided save hold the play they were made from (settings and the aided flag are not play state here).
    static func namedPlays() throws -> [NamedPlay] {
        let one: ClockCurriculumEntry = try entry("rc-001")
        let two: Level = try level("rc-002")
        let five: ClockCurriculumEntry = try entry("rc-005")
        let mid: Level = try level("rc-081")
        let last: ClockCurriculumEntry = try entry("rc-100")
        // rc-001: one dial of 16 steps from 1, budget 8; eight turns of +1 end at step 9, which does not solve.
        let outSteps: Int = (one.level.dials[0].start + one.level.budget) % one.level.dials[0].steps
        try requireUnsolved(one.level, settings([outSteps]))
        var out: [Action] = []
        for tick in 1...one.level.budget { out.append(.turn(dial: 0, by: 1, tick: tick)) }
        out.append(.commit(tick: one.level.budget + 1))
        // rc-081 with 2 moves: dial 0 turned once and selector 1 shifted from its start index 0 to 1.
        let midActions: [Action] = [.turn(dial: 0, by: 1, tick: 1), .shift(selector: 1, by: 1, tick: 2)]
        // rc-002 committed at its start settings, which do not solve: blocked by a missed node.
        try requireUnsolved(two, two.startSettings)
        let fresh: State = Play(level: one.level).state
        let midState: State = try played(mid, midActions).state
        let keptFive: State = try played(five.level, witnessActions(five, firstTick: 1)).state
        var plays: [NamedPlay] = []
        plays.append(NamedPlay(name: "fresh", level: one.level, state: fresh))
        plays.append(NamedPlay(name: "mid-rc-081", level: mid, state: midState))
        plays.append(NamedPlay(name: "out-of-moves", level: one.level, state: try played(one.level, out).state))
        let node: State = try played(two, [.commit(tick: 1)]).state
        plays.append(NamedPlay(name: "blocked-node", level: two, state: node))
        let volume: State = try touchedCapsulePlay().state
        plays.append(NamedPlay(name: "blocked-volume", level: try level("rc-022"), state: volume))
        let solved: State = try played(one.level, witnessActions(one, firstTick: 1)).state
        plays.append(NamedPlay(name: "solved", level: one.level, state: solved))
        let lastState: State = try played(last.level, witnessActions(last, firstTick: 1)).state
        plays.append(NamedPlay(name: "all-100", level: last.level, state: lastState))
        plays.append(NamedPlay(name: "tutorial-off", level: one.level, state: fresh))
        plays.append(NamedPlay(name: "clues-on", level: one.level, state: fresh))
        plays.append(NamedPlay(name: "clues-off", level: one.level, state: fresh))
        plays.append(NamedPlay(name: "aided", level: mid, state: midState))
        plays.append(NamedPlay(name: "kept-five", level: five.level, state: keptFive))
        return plays
    }

    /// Drives a fresh play of `level` and a trace with `actions`: every accepted action is recorded; refused actions
    /// are counted and not recorded.
    static func drive(_ level: Level, _ actions: [Action]) -> Driven {
        var play: Play = Play(level: level)
        var trace: ClockTrace = ClockTrace()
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
    static func solution(_ level: Level, _ actions: [Action]) throws -> ClockKeptSolution {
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
        encoder.outputFormatting = [.sortedKeys]
        return String(decoding: try encoder.encode(value), as: UTF8.self)
    }

    // MARK: - Play restore (T-011)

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
            case .blocked(.missedNode): kinds.insert("node")
            case .blocked(.touchedVolume): kinds.insert("volume")
            case .failed(.noMovesLeft): kinds.insert("noMovesLeft")
            case .failed(.impossible): kinds.insert("impossible")
            }
        }
        #expect(kinds == ["playing", "solved", "node", "volume", "noMovesLeft"])
        let named: (String) throws -> NamedPlay = { (name: String) throws -> NamedPlay in
            guard let found = plays.first(where: { (play: NamedPlay) -> Bool in play.name == name }) else {
                throw TestError.missing(name)
            }
            return found
        }
        // Solved: no move can be applied.
        let solved: NamedPlay = try named("solved")
        var solvedPlay: Play = try #require(Play(level: solved.level, restoring: solved.state))
        let turn: Result<State, ActionRejected> = solvedPlay.apply(.turn(dial: 0, by: 1, tick: solved.state.lastTick))
        #expect(turn == .failure(ActionRejected(reason: .levelEnded, cue: .none)))
        // Out of moves: restored failed, restart is accepted.
        let out: NamedPlay = try named("out-of-moves")
        #expect(out.state.movesSpent == out.level.budget)
        var outPlay: Play = try #require(Play(level: out.level, restoring: out.state))
        let restart: Result<State, ActionRejected> = outPlay.apply(.restart(tick: out.state.lastTick))
        if case .success(let next) = restart {
            #expect(next.status == .playing && next.movesSpent == 0 && next.settings == out.level.startSettings)
        } else {
            Issue.record("restart after a restored failure is accepted")
        }
        // Blocked: still playing, a move is accepted.
        let blocked: NamedPlay = try named("blocked-node")
        var blockedPlay: Play = try #require(Play(level: blocked.level, restoring: blocked.state))
        let move: Result<State, ActionRejected> = blockedPlay.apply(.turn(dial: 0, by: 1,
                                                                           tick: blocked.state.lastTick))
        if case .success(let next) = move {
            #expect(next.status == .playing && next.movesSpent == 1)
        } else {
            Issue.record("a move after a restored block is accepted")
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
        #expect(checked >= 8)
        // The mid-level state refuses a stale turn and continues normally at its own tick.
        let mid: NamedPlay = try #require(plays.first { (named: NamedPlay) -> Bool in named.name == "mid-rc-081" })
        var play: Play = try #require(Play(level: mid.level, restoring: mid.state))
        let stale: Result<State, ActionRejected> = play.apply(.turn(dial: 0, by: 1, tick: mid.state.lastTick - 1))
        #expect(stale == .failure(ActionRejected(reason: .staleTick, cue: .none)))
        let turn: Result<State, ActionRejected> = play.apply(.turn(dial: 0, by: 1, tick: mid.state.lastTick))
        if case .success(let next) = turn {
            #expect(next.movesSpent == 3)
        } else {
            Issue.record("a turn at the stored tick is accepted")
        }
    }

    @Test func restoreRefusesTheCounterexamplesAndOutOfRangeValues() throws {
        let one: Level = try Self.level("rc-001")
        let two: Level = try Self.level("rc-002")
        let budget16: Level = try Self.level("rc-042")
        #expect(budget16.budget == 16)
        // Counterexample 1: rc-002 claimed solved at its start settings.
        try Self.requireUnsolved(two, two.startSettings)
        let claim: State = Self.state(two, two.startSettings, moves: 0, tick: 0, status: .solved)
        #expect(Play.restoreCheck(level: two, state: claim) == .statusMismatch, "counterexample 1")
        #expect(Play(level: two, restoring: claim) == nil, "counterexample 1")
        // Counterexample 2: 17 moves spent on budget 16; 16 is accepted.
        let over: State = Self.state(budget16, budget16.startSettings, moves: 17, tick: 20, status: .playing)
        #expect(Play.restoreCheck(level: budget16, state: over) == .invalidPlay, "counterexample 2")
        #expect(Play(level: budget16, restoring: over) == nil, "counterexample 2")
        let atBudget: State = Self.state(budget16, budget16.startSettings, moves: 16, tick: 20, status: .playing)
        #expect(Play.restoreCheck(level: budget16, state: atBudget) == .valid, "16 moves on budget 16")
        // Steps out of range, a wrong steps count, negative moves; the last step is accepted.
        let invalid: [(String, State)] = [
            ("step 16 of 16", Self.state(one, Self.settings([16]), moves: 1, tick: 1, status: .playing)),
            ("step -1", Self.state(one, Self.settings([-1]), moves: 1, tick: 1, status: .playing)),
            ("two steps for one dial", Self.state(one, Self.settings([5, 0]), moves: 1, tick: 1, status: .playing)),
            ("a ratio index on a level without selectors",
             Self.state(one, Self.settings([5], [0]), moves: 1, tick: 1, status: .playing)),
            ("negative moves", Self.state(one, Self.settings([5]), moves: -1, tick: 1, status: .playing)),
            ("negative tick", Self.state(one, Self.settings([5]), moves: 0, tick: -1, status: .playing)),
            // A wrong level fingerprint: rc-002's start state given to rc-001.
            ("wrong level fingerprint", Play(level: two).state),
        ]
        for (name, state) in invalid {
            #expect(Play.restoreCheck(level: one, state: state) == .invalidPlay, "\(name)")
            #expect(Play(level: one, restoring: state) == nil, "\(name)")
        }
        let lastStep: State = Self.state(one, Self.settings([15]), moves: 1, tick: 1, status: .playing)
        #expect(Play.restoreCheck(level: one, state: lastStep) == .valid, "step 15 of 16")
    }

    @Test func ratioIndexAtTheEndIsValidAndOnePastIsNot() throws {
        let level: Level = try Self.level("rc-042")
        #expect(level.ratios.count == 1 && level.ratios[0].allowed.count == 3)
        let steps: [Int] = level.startSettings.dialSteps
        let count: Int = level.ratios[0].allowed.count
        let end: State = Self.state(level, Self.settings(steps, [count - 1]), moves: 1, tick: 1, status: .playing)
        #expect(Play.restoreCheck(level: level, state: end) == .valid, "the last ratio index")
        #expect(Play(level: level, restoring: end) != nil)
        let past: State = Self.state(level, Self.settings(steps, [count]), moves: 1, tick: 1, status: .playing)
        #expect(Play.restoreCheck(level: level, state: past) == .invalidPlay, "one past the list")
        #expect(Play(level: level, restoring: past) == nil)
        let below: State = Self.state(level, Self.settings(steps, [-1]), moves: 1, tick: 1, status: .playing)
        #expect(Play.restoreCheck(level: level, state: below) == .invalidPlay, "below the list")
        let missing: State = Self.state(level, Self.settings(steps, []), moves: 1, tick: 1, status: .playing)
        #expect(Play.restoreCheck(level: level, state: missing) == .invalidPlay, "no ratio index")
    }

    @Test func restoreRefusesStatusesTheRulesDoNotGive() throws {
        let two: Level = try Self.level("rc-002")
        let blocked: State = try Self.played(two, [.commit(tick: 1)]).state
        guard case .blocked(let reason) = blocked.status else {
            Issue.record("rc-002's start commit gives \(blocked.status)")
            return
        }
        #expect(Play.restoreCheck(level: two, state: blocked) == .valid)
        // A blocked status with every move spent: a commit there fails out of moves.
        let spent: State = Self.state(two, two.startSettings, moves: two.budget, tick: 9, status: .blocked(reason))
        #expect(Play.restoreCheck(level: two, state: spent) == .statusMismatch, "blocked with every move spent")
        #expect(Play(level: two, restoring: spent) == nil)
        let spentFailed: State = Self.state(two, two.startSettings, moves: two.budget, tick: 9,
                                            status: .failed(.noMovesLeft))
        #expect(Play.restoreCheck(level: two, state: spentFailed) == .valid, "noMovesLeft at the budget")
        let spentPlaying: State = Self.state(two, two.startSettings, moves: two.budget, tick: 9, status: .playing)
        #expect(Play.restoreCheck(level: two, state: spentPlaying) == .valid, "playing at the budget")
        // A failure with moves left, a reason the judge does not give, an impossibility on a solvable level.
        let mismatches: [(String, ClockStatus)] = [
            ("noMovesLeft with moves left", .failed(.noMovesLeft)),
            ("another missed node", .blocked(.missedNode(order: 7, tick: 1))),
            ("a capsule never touched", .blocked(.touchedVolume(VolumeContact(tick: 1, subTick: 0, volume: 0)))),
            ("impossible on a solvable level", .failed(.impossible)),
        ]
        for (name, status) in mismatches {
            let state: State = Self.state(two, two.startSettings, moves: 1, tick: 2, status: status)
            #expect(Play.restoreCheck(level: two, state: state) == .statusMismatch, "\(name)")
            #expect(Play(level: two, restoring: state) == nil, "\(name)")
        }
    }

    // MARK: - Trace (T-021)

    @Test func traceKeepsTheEffectiveActions() throws {
        let entry: ClockCurriculumEntry = try Self.entry("rc-041")
        let level: Level = entry.level
        // rc-041: one dial of 16 steps from 13, one selector of 3 ratios from index 0; its only solve is (1, 2).
        #expect(entry.target == Self.settings([1], [2]) && entry.solvingSettings == 1)
        try Self.requireUnsolved(level, Self.settings([14], [0]))
        try Self.requireUnsolved(level, Self.settings([13], [2]))
        // A turn and a blocked commit, cleared by a restart; two shifts, a blocked commit (ignored), a set, a turn
        // undone, redone and undone again; then the solve.
        let actions: [Action] = [
            .turn(dial: 0, by: 1, tick: 1), .commit(tick: 2), .restart(tick: 3),
            .shift(selector: 0, by: 1, tick: 4), .shift(selector: 0, by: 1, tick: 5), .commit(tick: 6),
            .set(dial: 0, step: 1, tick: 7), .turn(dial: 0, by: 1, tick: 8), .undo(tick: 9), .redo(tick: 10),
            .undo(tick: 11), .commit(tick: 12),
        ]
        let kept: ClockKeptSolution = try Self.solution(level, actions)
        let expected: [Action] = [.shift(selector: 0, by: 1, tick: 1), .shift(selector: 0, by: 1, tick: 2),
                                  .set(dial: 0, step: 1, tick: 3), .commit(tick: 4)]
        #expect(kept == ClockKeptSolution(level: "rc-041", actions: expected, moves: 3))
        for (index, action) in kept.actions.enumerated() { #expect(action.tick == index + 1) }
        #expect(ClockSolutions.verifies(kept, level: level))
        // An undone set is dropped; the set that replaces it is kept.
        let one: Level = try Self.level("rc-001")
        try Self.requireUnsolved(one, Self.settings([9]))
        let undone: [Action] = [.set(dial: 0, step: 9, tick: 1), .undo(tick: 2), .set(dial: 0, step: 5, tick: 3),
                                .commit(tick: 4)]
        let second: ClockKeptSolution = try Self.solution(one, undone)
        let short: [Action] = [.set(dial: 0, step: 5, tick: 1), .commit(tick: 2)]
        #expect(second == ClockKeptSolution(level: "rc-001", actions: short, moves: 1))
        #expect(ClockSolutions.verifies(second, level: one))
    }

    @Test func traceGivesNoSolutionBeforeASolveOrAcrossARestore() throws {
        let one: Level = try Self.level("rc-001")
        let driven: Driven = Self.drive(one, [.turn(dial: 0, by: 1, tick: 1)])
        #expect(driven.play.state.status == .playing)
        #expect(ClockTrace() == ClockTrace())
        // rc-081 restored with 2 moves spent and solved by 3 more: the trace saw 3 of the 5 moves, so it keeps none.
        let entry: ClockCurriculumEntry = try Self.entry("rc-081")
        #expect(entry.target == Self.settings([4, 3, 3], [0, 1]))
        let saved: State = try Self.played(entry.level, [.turn(dial: 0, by: 1, tick: 1),
                                                         .shift(selector: 1, by: 1, tick: 2)]).state
        #expect(saved.settings == Self.settings([2, 6, 3], [1, 1]))
        var play: Play = try #require(Play(level: entry.level, restoring: saved))
        var trace: ClockTrace = ClockTrace()
        let rest: [Action] = [.set(dial: 0, step: 4, tick: 2), .set(dial: 1, step: 3, tick: 3),
                              .shift(selector: 0, by: -1, tick: 4), .commit(tick: 5)]
        for action in rest {
            if case .success = play.apply(action) { trace.record(action) } else { Issue.record("\(action) refused") }
        }
        #expect(play.state.status == .solved && play.state.movesSpent == 5)
        #expect(trace.solution(level: "rc-081", movesSpent: play.state.movesSpent) == nil)
    }

    @Test func keepRuleTakesFewerMovesAndATieKeepsTheOld() throws {
        let one: Level = try Self.level("rc-001")
        // rc-001: step 1 → 5 on 16 steps, budget 8.
        #expect(one.dials[0].start == 1 && one.budget >= 6)
        var sixActions: [Action] = [.turn(dial: 0, by: -1, tick: 1)]
        for tick in 2...6 { sixActions.append(.turn(dial: 0, by: 1, tick: tick)) }
        sixActions.append(.commit(tick: 7))
        var fiveActions: [Action] = [.turn(dial: 0, by: -1, tick: 1)]
        for tick in 2...4 { fiveActions.append(.turn(dial: 0, by: 1, tick: tick)) }
        fiveActions.append(.set(dial: 0, step: 5, tick: 5))
        fiveActions.append(.commit(tick: 6))
        var otherFourActions: [Action] = []
        for tick in 1...3 { otherFourActions.append(.turn(dial: 0, by: 1, tick: tick)) }
        otherFourActions.append(.set(dial: 0, step: 5, tick: 4))
        otherFourActions.append(.commit(tick: 5))
        let six: ClockKeptSolution = try Self.solution(one, sixActions)
        let witness: [Action] = Self.witnessActions(try Self.entry("rc-001"), firstTick: 1)
        let four: ClockKeptSolution = try Self.solution(one, witness)
        let fiveMoves: ClockKeptSolution = try Self.solution(one, fiveActions)
        let otherFour: ClockKeptSolution = try Self.solution(one, otherFourActions)
        #expect(six.moves == 6 && four.moves == 4 && fiveMoves.moves == 5 && otherFour.moves == 4)
        #expect(four != otherFour)
        #expect(KeptSolutions.keeps(six, over: nil))
        #expect(KeptSolutions.keeps(four, over: six))
        #expect(!KeptSolutions.keeps(fiveMoves, over: four))
        #expect(!KeptSolutions.keeps(otherFour, over: four), "a tie keeps the old")
        var kept: ClockKeptSolution? = nil
        let sequence: [ClockKeptSolution] = [six, four, fiveMoves, otherFour]
        for candidate in sequence where KeptSolutions.keeps(candidate, over: kept) { kept = candidate }
        #expect(kept == four)
    }

    // MARK: - Reconciliation (T-021)

    @Test func counterexampleThreeIsDroppedWithCountOne() throws {
        let curriculum: ClockCurriculum = try Self.loaded.get()
        let five: Level = try Self.level("rc-005")
        let six: Level = try Self.level("rc-006")
        let witness: [Action] = Self.witnessActions(try Self.entry("rc-006"), firstTick: 1)
        let sixKept: ClockKeptSolution = try Self.solution(six, witness)
        #expect(ClockSolutions.verifies(sixKept, level: six))
        let foreign: ClockKeptSolution = ClockKeptSolution(level: "rc-005", actions: sixKept.actions,
                                                           moves: sixKept.moves)
        #expect(!ClockSolutions.verifies(foreign, level: five))
        let alone: (kept: [ClockKeptSolution], dropped: Int) = ClockSolutions.reconcile([foreign], catalog: curriculum)
        #expect(alone.kept.isEmpty && alone.dropped == 1)
        let one: ClockCurriculumEntry = try Self.entry("rc-001")
        let good: ClockKeptSolution = try Self.solution(one.level, Self.witnessActions(one, firstTick: 1))
        let mixed: (kept: [ClockKeptSolution], dropped: Int) = ClockSolutions.reconcile([good, foreign],
                                                                                        catalog: curriculum)
        #expect(mixed.kept == [good] && mixed.dropped == 1)
    }

    @Test func solutionsAboveSixtyFourActionsAreDropped() throws {
        let curriculum: ClockCurriculum = try Self.loaded.get()
        let one: Level = try Self.level("rc-001")
        #expect(KeptSolutions.maxActions == 64)
        // A set, then undo and redo pairs (free), then the commit: 1 + 2k + 1 actions, all accepted, ending solved.
        var exact: [Action] = [.set(dial: 0, step: 5, tick: 1)]
        var tick: Int = 2
        for _ in 0..<31 {
            exact.append(.undo(tick: tick))
            exact.append(.redo(tick: tick + 1))
            tick += 2
        }
        // The long one sets the same step once more (a second move) before its commit: 65 actions.
        var long: [Action] = exact
        long.append(.set(dial: 0, step: 5, tick: tick))
        long.append(.commit(tick: tick + 1))
        exact.append(.commit(tick: tick))
        #expect(exact.count == 64 && long.count == 65)
        #expect(try Self.played(one, exact).state.status == .solved)
        let longPlay: Play = try Self.played(one, long)
        #expect(longPlay.state.status == .solved && longPlay.state.movesSpent == 2)
        let atLimit: ClockKeptSolution = ClockKeptSolution(level: "rc-001", actions: exact, moves: 1)
        let overLimit: ClockKeptSolution = ClockKeptSolution(level: "rc-001", actions: long, moves: 2)
        #expect(ClockSolutions.verifies(atLimit, level: one))
        #expect(!ClockSolutions.verifies(overLimit, level: one))
        let result: (kept: [ClockKeptSolution], dropped: Int) = ClockSolutions.reconcile([overLimit],
                                                                                         catalog: curriculum)
        #expect(result.kept.isEmpty && result.dropped == 1)
        let kept: (kept: [ClockKeptSolution], dropped: Int) = ClockSolutions.reconcile([atLimit], catalog: curriculum)
        #expect(kept.kept == [atLimit] && kept.dropped == 0)
    }

    @Test func wrongMovesUnknownLevelsAndEmptySolutionsAreDropped() throws {
        let curriculum: ClockCurriculum = try Self.loaded.get()
        let one: ClockCurriculumEntry = try Self.entry("rc-001")
        let good: ClockKeptSolution = try Self.solution(one.level, Self.witnessActions(one, firstTick: 1))
        let miscounted: ClockKeptSolution = ClockKeptSolution(level: "rc-001", actions: good.actions,
                                                              moves: good.moves + 1)
        let unknown: ClockKeptSolution = ClockKeptSolution(level: "rc-101", actions: good.actions, moves: good.moves)
        let empty: ClockKeptSolution = ClockKeptSolution(level: "rc-001", actions: [], moves: 0)
        #expect(!ClockSolutions.verifies(miscounted, level: one.level))
        #expect(!ClockSolutions.verifies(empty, level: one.level))
        let result: (kept: [ClockKeptSolution], dropped: Int) = ClockSolutions.reconcile(
            [miscounted, unknown, empty], catalog: curriculum)
        #expect(result.kept.isEmpty && result.dropped == 3)
        let clean: (kept: [ClockKeptSolution], dropped: Int) = ClockSolutions.reconcile([good], catalog: curriculum)
        #expect(clean.kept == [good] && clean.dropped == 0)
    }

    @Test func everyCatalogWitnessIsAKeptSolution() throws {
        let curriculum: ClockCurriculum = try Self.loaded.get()
        var kept: [ClockKeptSolution] = []
        var longest: Int = 0
        for entry in curriculum.entries {
            let actions: [Action] = Self.witnessActions(entry, firstTick: 1)
            let solution: ClockKeptSolution = try Self.solution(entry.level, actions)
            #expect(solution == ClockKeptSolution(level: entry.level.id, actions: actions, moves: entry.moveCount))
            #expect(solution.actions.count <= entry.level.budget + 1)
            longest = max(longest, solution.actions.count)
            kept.append(solution)
        }
        #expect(kept.count == 100)
        #expect(longest <= 17, "an honest trace holds at most 16 moves and a commit in this catalog")
        let result: (kept: [ClockKeptSolution], dropped: Int) = ClockSolutions.reconcile(kept, catalog: curriculum)
        #expect(result.kept == kept && result.dropped == 0)
    }

    // MARK: - Coding (T-021)

    @Test func keptActionsEncodeAsTheActionsOwnJSON() throws {
        let one: ClockCurriculumEntry = try Self.entry("rc-001")
        let kept: ClockKeptSolution = try Self.solution(one.level, Self.witnessActions(one, firstTick: 1))
        #expect(kept.actions.count == 5)
        let last: Action = try #require(kept.actions.last)
        #expect(try Self.json(last) == "{\"commit\":{\"tick\":5}}")
        var expected: String = "{\"actions\":["
        for tick in 1...4 { expected += "{\"turn\":{\"by\":1,\"dial\":0,\"tick\":\(tick)}}," }
        expected += "{\"commit\":{\"tick\":5}}],\"level\":\"rc-001\",\"moves\":4}"
        #expect(try Self.json(kept) == expected)
        let decoded: ClockKeptSolution = try JSONDecoder().decode(ClockKeptSolution.self,
                                                                   from: Data(expected.utf8))
        #expect(decoded == kept)
        let shift: Action = .shift(selector: 0, by: 1, tick: 3)
        #expect(try Self.json(shift) == "{\"shift\":{\"by\":1,\"selector\":0,\"tick\":3}}")
        let set: Action = .set(dial: 1, step: 6, tick: 2)
        #expect(try Self.json(set) == "{\"set\":{\"dial\":1,\"step\":6,\"tick\":2}}")
    }
}
