// ColorVaultsPlayRestoreTests — feature R03-G16-08 T-R03G1608-012 (agent D) (FR-R03G1608-002, 004; SC-R03G1608-003;
// US1; data-model.md §The 14 states; contracts/persistence.md §`restoreCheck` in detail). Written from the contract,
// before the code it proves (`VaultPlayState`, `ColorVaultsPlay.state`, `restoreCheck(level:state:)`,
// `init?(level:restoring:)`, `ColorVaultsPlay.Outcome(canonicalText:)`, `VaultJudgement.unmatched(canonicalText:)`).
// - restoreAcceptsThePlayStates: the play parts of the 14 states, each built by playing its recipe on a plain play
//   (never a hand-written setting) at the ticks of the data model, compared with the model's shifts, moves and
//   outcome, then restored. The facts outside the play (progress, kept list, settings) belong to the Scene tests.
// - restoredPlaysGoOn: what a restored play accepts and refuses.
// - everyCheckRefusesInOrder: one case per refusal, and states with two faults, which give the earlier verdict. The
//   first five checks share the verdict `invalidPlay`, so only their order before the outcome check shows.
// - movesRuleEqualsTheWalk: on cv-003, cv-041 and cv-081 every (setting, moves) pair is valid exactly when a
//   breadth-first walk of ±1 turns reaches it. Prints `PROBE restore-walk <level> pairs=<n> reachable=<n>`.
// - acceptedNeighboursRestore, counterexamplesAreRefused: the named states beside the refused ones.
// - outcomeTextInvertsOnEveryBoard: 40,800 boards. Prints `PROBE outcome-texts boards=<n> unread=<n>`.
// - unknownOutcomeTextsAreRefused, stateFingerprintEqualsThePlays.
// Catalog facts are read from the bundled curriculum and checked where a test relies on them. Explicit types, plain
// loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorVaultsCore

/// Catalog plays shared by the restore tests and the solutions tests: turns, actions and plays built by playing.
enum VaultCatalogPlays {
    typealias Action = ColorVaultsAction
    typealias Play = ColorVaultsPlay

    enum Failure: Error, Sendable {
        case refused(String)
        case unexpected(String)
    }

    /// `count` turns of gate `gate` by `direction`, as play actions at tick 0 (numbered by ``numbered(_:from:)``).
    static func turns(_ gate: Int, _ direction: Int, _ count: Int = 1) -> [Action] {
        Array(repeating: Action.turn(gate: "g\(gate)", direction: direction, tick: 0), count: count)
    }

    /// The first `count` stored turns of `entry` (all when nil) as play actions at tick 0.
    static func witness(_ entry: VaultCurriculumEntry, _ count: Int? = nil) -> [Action] {
        var actions: [Action] = []
        for turn in entry.turns.prefix(count ?? entry.turns.count) { actions += turns(turn.control, turn.direction) }
        return actions
    }

    /// `action` at `tick`, written out here so that these tests do not lean on the game's own renumbering.
    static func at(_ tick: Int, _ action: Action) -> Action {
        switch action {
        case .turn(let gate, let direction, _): .turn(gate: gate, direction: direction, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }

    /// `actions` at the ticks `first`, `first` + 1, ….
    static func numbered(_ actions: [Action], from first: Int = 1) -> [Action] {
        var result: [Action] = []
        for (index, action) in actions.enumerated() { result.append(at(first + index, action)) }
        return result
    }

    /// A fresh play of `level` after `actions`; throws on the first refusal.
    static func played(_ level: ColorVaultsLevel, _ actions: [Action]) throws -> Play {
        var play: Play = Play(level: level)
        for action in actions {
            if case .failure(let rejection) = play.apply(action) {
                throw Failure.refused("\(level.id) \(action): \(rejection.reason)")
            }
        }
        return play
    }
}

@Suite struct ColorVaultsPlayRestoreTests {
    typealias Action = ColorVaultsAction
    typealias Play = ColorVaultsPlay
    typealias State = VaultPlayState
    typealias Level = ColorVaultsLevel
    typealias Outcome = ColorVaultsPlay.Outcome
    typealias Plays = VaultCatalogPlays
    typealias Applied = Result<Outcome, ActionRejected>

    /// The play part of one of the 14 states: how it is played and what the data model says it holds.
    struct Recipe: Sendable {
        let name: String
        let level: Level
        let actions: [Action]
        let shifts: [Int]
        let moves: Int
        let tick: Int?
        let outcome: String
    }

    /// One stored state and the verdict it must get.
    struct Case: Sendable {
        let name: String
        let level: Level
        let state: State
        let expected: PlayRestoreCheck
    }

    static func entry(_ id: String) throws -> VaultCurriculumEntry {
        try ColorVaultsFeedbackTests.entry(id)
    }

    /// A state of `level` written as given (the refused cases are never played).
    static func state(_ level: Level, _ shifts: [Int], _ moves: Int, _ tick: Int?, _ outcome: Outcome) -> State {
        State(levelFingerprint: level.fingerprint, setting: VaultSetting(shifts: shifts), moves: moves, lastTick: tick,
              outcome: outcome)
    }

    static func unmatched(_ astray: [Int], _ leaks: [Int] = [], _ clashes: [[Int]] = []) -> Outcome {
        .failedCommit(.unmatched(astray: astray, leaks: leaks, clashes: clashes))
    }

    static func refusal(_ reason: ActionRejected.Reason) -> Applied {
        .failure(ActionRejected(reason: reason))
    }

    /// The 14 states of data-model.md, in its order.
    static func recipes() throws -> [Recipe] {
        let one: VaultCurriculumEntry = try entry("cv-001")
        let two: VaultCurriculumEntry = try entry("cv-002")
        let twentyOne: VaultCurriculumEntry = try entry("cv-021")
        let leak: VaultCurriculumEntry = try entry("cv-042")
        let clash: VaultCurriculumEntry = try entry("cv-061")
        let hueAndLeak: VaultCurriculumEntry = try entry("cv-062")
        let mid: VaultCurriculumEntry = try entry("cv-081")
        let largest: VaultCurriculumEntry = try entry("cv-096")
        let last: VaultCurriculumEntry = try entry("cv-100")
        let commit: [Action] = [.commit(tick: 0)]
        let up: [Action] = Plays.turns(1, 1)
        var list: [Recipe] = []
        func add(_ name: String, _ entry: VaultCurriculumEntry, _ actions: [Action], _ shifts: [Int], _ moves: Int,
                 _ tick: Int?, _ outcome: String) {
            list.append(Recipe(name: name, level: entry.level, actions: actions, shifts: shifts, moves: moves,
                               tick: tick, outcome: outcome))
        }
        add("fresh", one, [], [0, 0], 0, nil, "open")
        add("back-at-start", one, up + [.restart(tick: 0)], [0, 0], 0, 2, "open")
        add("wrapped-shift", two, up, [0, 0], 1, 7, "open")
        add("mid-cv-081", mid, Plays.witness(mid, 3), [0, 1, 9, 9, 11, 11, 3, 5, 8], 3, 663, "open")
        add("largest-cv-096", largest, Plays.witness(largest, 9), [0, 10, 6, 9, 7, 2, 6, 6, 3, 4, 10, 11], 9, 876,
            "open")
        add("out-of-moves", one, Plays.turns(1, -1, 7), [0, 5], 7, 7, "open")
        add("failed-hue", one, Plays.witness(one) + up + commit, [0, 4], 4, 5, "failedCommit:unmatched:1::")
        add("failed-leak", leak, Plays.turns(1, 1, 2) + commit, [0, 4, 8, 1], 2, 246, "failedCommit:unmatched::3:")
        add("failed-hue-and-leak", hueAndLeak, Plays.witness(hueAndLeak) + up + commit, [0, 6, 1, 6, 11, 10], 9, 448,
            "failedCommit:unmatched:4:5:")
        add("failed-hue-and-clash", clash, Plays.witness(clash) + up + commit, [0, 11, 11, 9, 3], 12, 438,
            "failedCommit:unmatched:1,4::1-2")
        add("solved", twentyOne, Plays.witness(twentyOne) + commit, [0, 4, 6, 7, 2], 5, 113, "solved")
        add("all-100", last, Plays.witness(last) + commit, [0, 5, 7, 4, 1, 11, 9, 6], 16, 951, "solved")
        add("aided", one, [], [0, 0], 0, nil, "open")
        add("guide-facts", twentyOne, [], [0, 9, 6, 7, 2], 0, nil, "open")
        return list
    }

    /// The play of `recipe`, its last action at the recipe's tick.
    static func played(_ recipe: Recipe) throws -> Play {
        let first: Int = (recipe.tick ?? 0) - recipe.actions.count + 1
        return try Plays.played(recipe.level, Plays.numbered(recipe.actions, from: first))
    }

    /// Checks every case: its verdict, and that the restoring initializer accepts exactly the valid states unchanged.
    static func check(_ cases: [Case]) {
        for item in cases {
            let verdict: PlayRestoreCheck = Play.restoreCheck(level: item.level, state: item.state)
            #expect(verdict == item.expected, "\(item.name): \(verdict)")
            let restored: Play? = Play(level: item.level, restoring: item.state)
            #expect((restored != nil) == (item.expected == .valid), "\(item.name): restoring")
            if let restored { #expect(restored.state == item.state, "\(item.name): kept exactly") }
        }
    }

    // MARK: - The 14 states

    @Test func restoreAcceptsThePlayStates() throws {
        let recipes: [Recipe] = try Self.recipes()
        #expect(recipes.count == 14)
        for recipe in recipes {
            let name: String = recipe.name
            let play: Play = try Self.played(recipe)
            let state: State = play.state
            #expect(state.setting.shifts == recipe.shifts, "\(name): \(state.setting.shifts)")
            #expect(state.moves == recipe.moves, "\(name): \(state.moves) moves")
            #expect(state.lastTick == recipe.tick, "\(name): tick \(String(describing: state.lastTick))")
            #expect(state.outcome.canonicalText == recipe.outcome, "\(name): \(state.outcome.canonicalText)")
            #expect(state.levelFingerprint == recipe.level.fingerprint, "\(name): level fingerprint")
            #expect(state == Self.state(recipe.level, recipe.shifts, recipe.moves, recipe.tick, play.outcome),
                    "\(name): the state holds the play's own values")
            #expect(Play.restoreCheck(level: recipe.level, state: state) == .valid, "\(name)")
            let restored: Play = try #require(Play(level: recipe.level, restoring: state), "\(name) restores")
            #expect(restored.state == state, "\(name): the same state")
            #expect(restored.level == recipe.level, "\(name): the same level")
            #expect(restored.fingerprint == play.fingerprint, "\(name): the same fingerprint")
            #expect(!restored.canUndo && !restored.canRedo, "\(name): an empty undo list")
            #expect(Play(level: recipe.level, restoring: state) == restored, "\(name): restoring twice is equal")
        }
    }

    /// Applies `action` and expects `wanted`.
    static func expect(_ action: Action, on play: inout Play, _ wanted: Applied, _ label: String) {
        let applied: Applied = play.apply(action)
        #expect(applied == wanted, "\(label) \(action)")
    }

    @Test func restoredPlaysGoOn() throws {
        var turned: Int = 0
        for recipe in try Self.recipes() {
            let name: String = recipe.name
            let state: State = try Self.played(recipe).state
            var play: Play = try #require(Play(level: recipe.level, restoring: state), "\(name) restores")
            let next: Int = (state.lastTick ?? -1) + 1
            let gate: Int = try #require(recipe.level.turnableGates.first)
            let turn: Action = .turn(gate: "g\(gate)", direction: 1, tick: next)
            if state.outcome.hasEnded {
                let all: [Action] = [turn, .undo(tick: next), .redo(tick: next), .restart(tick: next),
                                     .commit(tick: next)]
                for action in all { Self.expect(action, on: &play, Self.refusal(.levelEnded), name) }
                #expect(play.state == state, "\(name): refusals change nothing")
                continue
            }
            // The stored tick counts as used.
            if let tick = state.lastTick {
                Self.expect(.restart(tick: tick), on: &play, Self.refusal(.staleTick), name)
            }
            Self.expect(.undo(tick: next), on: &play, Self.refusal(.nothingToUndo), name)
            Self.expect(.redo(tick: next), on: &play, Self.refusal(.nothingToRedo), name)
            #expect(play.state == state, "\(name): refusals change nothing")
            // The next turn: accepted at the next tick (tick 0 after a state without a tick), unless no move is left.
            var tick: Int = next
            if state.moves == recipe.level.budget {
                Self.expect(turn, on: &play, Self.refusal(.budgetExhausted), name)
            } else {
                Self.expect(turn, on: &play, .success(.open), name)
                #expect(play.moves == state.moves + 1 && play.tick == next, "\(name): the turn counts")
                Self.expect(.undo(tick: next + 1), on: &play, .success(.open), name)
                #expect(play.setting == state.setting && play.moves == state.moves, "\(name): back where it was")
                tick = next + 2
                turned += 1
            }
            Self.expect(.restart(tick: tick), on: &play, .success(.open), name)
            #expect(play.setting == recipe.level.startSetting && play.moves == 0, "\(name): at the start")
        }
        #expect(turned == 11, "11 states can turn: 14 less two solved and one out of moves")
    }

    // MARK: - The checks

    @Test func everyCheckRefusesInOrder() throws {
        let one: Level = try Self.entry("cv-001").level
        let twentyOne: Level = try Self.entry("cv-021").level
        #expect(one.budget == 7 && one.startSetting.shifts == [0, 0] && one.chamberCount == 2)
        #expect(twentyOne.startSetting.shifts == [0, 9, 6, 7, 2] && twentyOne.pinned.contains(2))
        let failed: Outcome = Self.unmatched([1])
        var cases: [Case] = []
        func add(_ name: String, _ level: Level, _ state: State, _ expected: PlayRestoreCheck = .invalidPlay) {
            cases.append(Case(name: name, level: level, state: state, expected: expected))
        }
        // 1. The level fingerprint.
        var foreign: State = Self.state(one, [0, 0], 0, nil, .open)
        foreign.levelFingerprint = twentyOne.fingerprint
        add("another level's fingerprint", one, foreign)
        foreign.levelFingerprint = ""
        add("an empty fingerprint", one, foreign)
        // 2. The setting, before any subscript.
        add("no shift", one, Self.state(one, [], 0, nil, .open))
        add("a missing shift", one, Self.state(one, [0], 0, nil, .open))
        add("a shift too many", one, Self.state(one, [0, 0, 0], 0, nil, .open))
        add("shift 12", one, Self.state(one, [0, 12], 2, 1, .open))
        add("shift -1", one, Self.state(one, [0, -1], 1, 0, .open))
        add("the outer vault at 1", one, Self.state(one, [1, 0], 1, 0, .open))
        add("a pinned gate moved", twentyOne, Self.state(twentyOne, [0, 9, 7, 7, 2], 1, 0, .open))
        // 3. The counters, 4. the moves rule: shift 3 is 3 turns from the start.
        add("8 of 7 moves", one, Self.state(one, [0, 4], 8, 7, .open))
        add("-1 moves", one, Self.state(one, [0, 0], -1, 0, .open))
        add("shift 3 with 2 moves", one, Self.state(one, [0, 3], 2, 1, .open))
        add("shift 3 with 4 moves", one, Self.state(one, [0, 3], 4, 3, .open))
        add("shift 3 with 3 moves", one, Self.state(one, [0, 3], 3, 2, .open), .valid)
        // 5. The last tick.
        add("no tick with 1 move", one, Self.state(one, [0, 1], 1, nil, .open))
        add("no tick after a failed check", one, Self.state(one, [0, 4], 4, nil, failed))
        add("tick -1", one, Self.state(one, [0, 0], 0, -1, .open))
        add("tick 5 for 7 open moves", one, Self.state(one, [0, 5], 7, 5, .open))
        add("tick 6 for 7 open moves", one, Self.state(one, [0, 5], 7, 6, .open), .valid)
        add("tick 3 for a check after 4 moves", one, Self.state(one, [0, 4], 4, 3, failed))
        add("tick 4 for a check after 4 moves", one, Self.state(one, [0, 4], 4, 4, failed), .valid)
        // 6. The outcome: only open or what a commit gives.
        add("solved at shift 4", one, Self.state(one, [0, 4], 4, 4, .solved), .statusMismatch)
        add("a failed check at the answer", one, Self.state(one, [0, 3], 3, 3, failed), .statusMismatch)
        add("the wrong list", one, Self.state(one, [0, 4], 4, 4, Self.unmatched([], [1])), .statusMismatch)
        add("a room the level lacks", one, Self.state(one, [0, 4], 4, 4, Self.unmatched([5])), .statusMismatch)
        add("a failed check that names solved", one, Self.state(one, [0, 3], 3, 3, .failedCommit(.solved)),
            .statusMismatch)
        // Two faults: every earlier check comes before the outcome.
        var both: State = Self.state(one, [0, 4], 4, 4, .solved)
        both.levelFingerprint = twentyOne.fingerprint
        add("fingerprint and outcome", one, both)
        add("setting and outcome", one, Self.state(one, [0], 4, 4, .solved))
        add("budget and outcome", one, Self.state(one, [0, 4], 8, 8, .solved))
        add("moves rule and outcome", one, Self.state(one, [0, 4], 5, 5, .solved))
        add("tick and outcome", one, Self.state(one, [0, 4], 4, 3, .solved))
        Self.check(cases)
    }

    /// The boards reached by a walk of exactly m ±1 turns from the start, for m = 0 … budget.
    static func walk(_ level: Level) -> [Set<VaultSetting>] {
        var layers: [Set<VaultSetting>] = [[level.startSetting]]
        for _ in 0..<level.budget {
            var next: Set<VaultSetting> = []
            for setting in layers[layers.count - 1] {
                for turn in ColorVaultsField.turns(level, setting) {
                    guard let turned = ColorVaultsField.turned(level, setting, turn) else {
                        Issue.record("\(level.id): \(turn) refused")
                        continue
                    }
                    next.insert(turned)
                }
            }
            layers.append(next)
        }
        return layers
    }

    /// Calls `body` with every board of `level`: each turnable gate over its 12 shifts, pinned gates at their start.
    static func forEachBoard(_ level: Level, _ body: (VaultSetting) -> Void) {
        let gates: [Int] = level.turnableGates
        var count: Int = 1
        for _ in gates { count *= ColorVaultsField.domainSize }
        for index in 0..<count {
            var setting: VaultSetting = level.startSetting
            var rest: Int = index
            for gate in gates {
                setting.shifts[gate] = rest % ColorVaultsField.domainSize
                rest /= ColorVaultsField.domainSize
            }
            body(setting)
        }
    }

    @Test func movesRuleEqualsTheWalk() throws {
        let expected: [(id: String, pairs: Int, reachable: Int)] = [
            ("cv-003", 84, 27), ("cv-041", 1_872, 540), ("cv-081", 25_920, 5_623),
        ]
        for item in expected {
            let level: Level = try Self.entry(item.id).level
            let layers: [Set<VaultSetting>] = Self.walk(level)
            let fingerprint: String = level.fingerprint
            var pairs: Int = 0
            var reachable: Int = 0
            var wrong: [String] = []
            Self.forEachBoard(level) { setting in
                for moves in 0...level.budget {
                    let tick: Int? = moves == 0 ? nil : moves - 1
                    let state: State = State(levelFingerprint: fingerprint, setting: setting, moves: moves,
                                             lastTick: tick, outcome: .open)
                    let reached: Bool = layers[moves].contains(setting)
                    let wanted: PlayRestoreCheck = reached ? .valid : .invalidPlay
                    pairs += 1
                    if reached { reachable += 1 }
                    if Play.restoreCheck(level: level, state: state) != wanted {
                        wrong.append("\(setting.shifts) with \(moves)")
                    }
                }
            }
            print("PROBE restore-walk \(item.id) pairs=\(pairs) reachable=\(reachable)")
            #expect(pairs == item.pairs && reachable == item.reachable, "\(item.id)")
            #expect(wrong.isEmpty, "\(item.id): \(wrong.count) differ, first \(wrong.prefix(5))")
        }
    }

    @Test func acceptedNeighboursRestore() throws {
        let one: Level = try Self.entry("cv-001").level
        let two: VaultCurriculumEntry = try Self.entry("cv-002")
        let deep: VaultCurriculumEntry = try Self.entry("cv-081")
        #expect(two.level.budget == 8 && two.target.shifts == [0, 3])
        #expect(deep.level.budget == 14 && deep.turns.count == 12)
        let goal: [Int] = deep.target.shifts
        var cases: [Case] = []
        func add(_ name: String, _ level: Level, _ state: State, _ expected: PlayRestoreCheck = .valid) {
            cases.append(Case(name: name, level: level, state: state, expected: expected))
        }
        add("shift 11 with 1 move", one, Self.state(one, [0, 11], 1, 0, .open))
        add("cv-081's goal with 12 moves", deep.level, Self.state(deep.level, goal, 12, 11, .open))
        add("cv-081's goal with 14 moves", deep.level, Self.state(deep.level, goal, 14, 14, .open))
        add("cv-081's goal with 10 moves", deep.level, Self.state(deep.level, goal, 10, 10, .open), .invalidPlay)
        add("cv-081's goal with 13 moves", deep.level, Self.state(deep.level, goal, 13, 13, .open), .invalidPlay)
        add("cv-002 solved the long way", two.level, Self.state(two.level, [0, 3], 8, 8, .solved))
        add("cv-001's start with 4 moves", one, Self.state(one, [0, 0], 4, 3, .open))
        add("a first turn at tick 0", one, Self.state(one, [0, 1], 1, 0, .open))
        Self.check(cases)
        // The long way and the first turn at tick 0 are also what playing gives.
        let long: [Action] = Plays.numbered(Plays.turns(1, -1, 8) + [.commit(tick: 0)], from: 0)
        #expect(try Plays.played(two.level, long).state == Self.state(two.level, [0, 3], 8, 8, .solved))
        let first: [Action] = Plays.numbered(Plays.turns(1, 1), from: 0)
        #expect(try Plays.played(one, first).state == Self.state(one, [0, 1], 1, 0, .open))
    }

    @Test func counterexamplesAreRefused() throws {
        // cv-042 after gate 1 up twice: both hues hold and the star of room 3 is lit; a save that says solved lies.
        let leak: Level = try Self.entry("cv-042").level
        var lying: State = try Plays.played(leak, Plays.numbered(Plays.turns(1, 1, 2) + [.commit(tick: 0)])).state
        #expect(lying.outcome == Self.unmatched([], [3]))
        #expect(Play.restoreCheck(level: leak, state: lying) == .valid)
        lying.outcome = .solved
        #expect(Play.restoreCheck(level: leak, state: lying) == .statusMismatch)
        #expect(Play(level: leak, restoring: lying) == nil)
        // cv-001 at shift 3 with 4 moves: the parity is wrong on a ring of 12.
        let one: Level = try Self.entry("cv-001").level
        for outcome in [Outcome.open, .solved] {
            let odd: State = Self.state(one, [0, 3], 4, 4, outcome)
            #expect(Play.restoreCheck(level: one, state: odd) == .invalidPlay)
            #expect(Play(level: one, restoring: odd) == nil)
        }
        // No catalog level is certified impossible.
        let curriculum: ColorVaultsCurriculum = try ColorVaultsFeedbackTests.loaded.get()
        #expect(curriculum.entries.count == 100)
        for entry in curriculum.entries {
            let claimed: State = Self.state(entry.level, entry.level.startSetting.shifts, 0, 0, .impossible)
            #expect(Play.restoreCheck(level: entry.level, state: claimed) == .statusMismatch, "\(entry.level.id)")
            #expect(Play(level: entry.level, restoring: claimed) == nil, "\(entry.level.id)")
        }
    }

    // MARK: - Texts

    @Test func outcomeTextInvertsOnEveryBoard() throws {
        for outcome in [Outcome.open, .solved, .impossible] {
            #expect(Outcome(canonicalText: outcome.canonicalText) == outcome)
        }
        let curriculum: ColorVaultsCurriculum = try ColorVaultsFeedbackTests.loaded.get()
        var boards: Int = 0
        var unread: Int = 0
        var solved: Int = 0
        for entry in curriculum.entries {
            Self.forEachBoard(entry.level) { setting in
                let outcome: Outcome = Play.committedOutcome(level: entry.level, setting: setting)
                boards += 1
                if outcome == .solved { solved += 1 }
                if Outcome(canonicalText: outcome.canonicalText) != outcome { unread += 1 }
            }
        }
        print("PROBE outcome-texts boards=\(boards) unread=\(unread)")
        #expect(boards == 40_800 && unread == 0)
        #expect(solved == 100, "one solving board per level")
    }

    @Test func unknownOutcomeTextsAreRefused() {
        let refused: [String] = [
            // The six of data-model.md §Malformed saves.
            "won", "failedCommit:unmatched:01::", "failedCommit:unmatched:::2-1", "failedCommit:unmatched:4,1::",
            "failedCommit:unmatched:1:", "failedCommit:unmatched:::",
            // Near misses of the three words and of the head.
            "", "Open", "open ", " solved", "solved:", "impossible\n", "failedCommit", "failedCommit:",
            "failedCommit:solved", "failedCommit:impossible", "failedCommit:unmatched", "unmatched:1::",
            "failedcommit:unmatched:1::", "failedCommit unmatched:1::", "failedCommit:unmatched:1:::",
            // Near misses of the lists.
            "failedCommit:unmatched:1,1::", "failedCommit:unmatched:1,::", "failedCommit:unmatched:,1::",
            "failedCommit:unmatched:+1::", "failedCommit:unmatched:-1::", "failedCommit:unmatched: 1::",
            "failedCommit:unmatched:a::", "failedCommit:unmatched::5,3:", "failedCommit:unmatched::03:",
            "failedCommit:unmatched:::1", "failedCommit:unmatched:::1-1", "failedCommit:unmatched:::1-2-3",
            "failedCommit:unmatched:::1-", "failedCommit:unmatched:::-2", "failedCommit:unmatched:::1-02",
            "failedCommit:unmatched:::1-3,1-2", "failedCommit:unmatched:::1-2,1-2", "failedCommit:unmatched:::2-3,1-4",
        ]
        for text in refused { #expect(Outcome(canonicalText: text) == nil, "\(text.debugDescription)") }
        // Well-formed texts are read, whatever the level: the parser knows no level.
        #expect(Outcome(canonicalText: "failedCommit:unmatched:1::") == Self.unmatched([1]))
        #expect(Outcome(canonicalText: "failedCommit:unmatched:0,10,11::") == Self.unmatched([0, 10, 11]))
        #expect(Outcome(canonicalText: "failedCommit:unmatched:4:5:2-10,2-11,3-4")
                    == Self.unmatched([4], [5], [[2, 10], [2, 11], [3, 4]]))
        // The judgement's own reader takes the text without its head, and only the unmatched one.
        let judgement: VaultJudgement = .unmatched(astray: [], leaks: [3], clashes: [[0, 1]])
        #expect(judgement.canonicalText == "unmatched::3:0-1")
        #expect(VaultJudgement.unmatched(canonicalText: "unmatched::3:0-1") == judgement)
        for text in ["solved", "impossible", "unmatched:::", "failedCommit:unmatched:1::", ""] {
            #expect(VaultJudgement.unmatched(canonicalText: text) == nil, "\(text.debugDescription)")
        }
    }

    @Test func stateFingerprintEqualsThePlays() throws {
        var seen: Set<String> = []
        for recipe in try Self.recipes() {
            let play: Play = try Self.played(recipe)
            let state: State = play.state
            #expect(state.fingerprint == play.fingerprint, "\(recipe.name)")
            // The covered bytes written out: sorted keys, no whitespace, the tick left out.
            var shifts: [String] = []
            for shift in recipe.shifts { shifts.append(String(shift)) }
            let text: String = "{\"levelFingerprint\":\"\(recipe.level.fingerprint)\",\"moves\":\(recipe.moves),"
                + "\"outcome\":\"\(recipe.outcome)\",\"shifts\":[\(shifts.joined(separator: ","))]}"
            #expect(state.fingerprint == StableHash.sha256Hex([UInt8](text.utf8)), "\(recipe.name): \(text)")
            for tick in [nil, 0, 5_000] as [Int?] {
                var later: State = state
                later.lastTick = tick
                #expect(later.fingerprint == state.fingerprint, "\(recipe.name): tick \(String(describing: tick))")
            }
            var other: State = state
            other.moves += 1
            #expect(other.fingerprint != state.fingerprint, "\(recipe.name): the moves are covered")
            seen.insert(state.fingerprint)
        }
        // cv-001 at its start appears three times (fresh, back-at-start, aided).
        #expect(seen.count == 12)
    }
}
