// ColorVaultsSolutionsTests — feature R03-G16-08 T-R03G1608-025 (agent D) (FR-R03G1608-005; SC-R03G1608-004; US3;
// contracts/persistence.md §`CV/Core/ColorVaultsSolutions.swift`). Written from the contract, before the code it
// proves (`ColorVaultsAction: TraceableAction`, `VaultKeptSolution`, `VaultTrace`, `VaultSolutions`).
// - A check records nothing in the play's undo list, so `commitEntersHistory` is false: an undo right after a failed
//   check takes back the turn before it, in the play and in the trace alike. With true, the kept list would stay empty.
// - The trace keeps the effective turns since the last restart; a play restored from a save keeps no solution, because
//   its trace never saw the earlier turns.
// - The keep rule through the shared `KeptSolutions`: fewer moves replace, a tie keeps the old. cv-002 has one gate, so
//   its two 4-turn solves are the same list; cv-041 shows the tie with two different lists.
// - Reconciling: a witness of another level is dropped when it does not solve (cv-002's under cv-001) and kept when it
//   does (cv-001's under cv-023); overlong and broken solutions are dropped.
// - All 100 catalog witnesses, played and traced, give kept solutions that verify. Prints `PROBE kept-witnesses`.
// Uses `VaultCatalogPlays` (ColorVaultsPlayRestoreTests.swift). Catalog facts are checked where a test relies on them.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreSimulation
@testable import ColorVaultsCore

@Suite struct ColorVaultsSolutionsTests {
    typealias Action = ColorVaultsAction
    typealias Play = ColorVaultsPlay
    typealias Level = ColorVaultsLevel
    typealias Plays = VaultCatalogPlays
    typealias Reconciled = (kept: [VaultKeptSolution], dropped: Int)

    /// A check, an undo, a redo and a restart at tick 0 (numbered by `VaultCatalogPlays.numbered`).
    static let commit: [Action] = [.commit(tick: 0)]
    static let undo: [Action] = [.undo(tick: 0)]
    static let redo: [Action] = [.redo(tick: 0)]
    static let restart: [Action] = [.restart(tick: 0)]

    static func entry(_ id: String) throws -> VaultCurriculumEntry {
        try ColorVaultsFeedbackTests.entry(id)
    }

    /// Applies `actions` to `play` and records each in `trace`, as the session does; throws on the first refusal.
    static func drive(_ actions: [Action], play: inout Play, trace: inout VaultTrace) throws {
        for action in actions {
            if case .failure(let rejection) = play.apply(action) {
                throw Plays.Failure.refused("\(play.level.id) \(action): \(rejection.reason)")
            }
            trace.record(action)
        }
    }

    /// The solution kept after `actions` (numbered 1 … n) on a fresh play of `level`, or nil when none is; throws
    /// unless the play ends solved.
    static func traced(_ level: Level, _ actions: [Action]) throws -> VaultKeptSolution? {
        var play: Play = Play(level: level)
        var trace: VaultTrace = VaultTrace()
        try drive(Plays.numbered(actions), play: &play, trace: &trace)
        guard play.outcome == .solved else {
            throw Plays.Failure.unexpected("\(level.id): \(play.outcome.canonicalText)")
        }
        return trace.solution(level: level.id, movesSpent: play.moves)
    }

    /// The kept solution `turns` + a check on `level`, written directly.
    static func kept(_ level: String, _ turns: [Action], moves: Int? = nil) -> VaultKeptSolution {
        VaultKeptSolution(level: level, actions: Plays.numbered(turns + commit), moves: moves ?? turns.count)
    }

    /// cv-041: gate 1 down 5 and gate 3 down 4 is its only answer, within 12 moves.
    static func twoGates() throws -> Level {
        let entry: VaultCurriculumEntry = try entry("cv-041")
        #expect(Plays.witness(entry) == Plays.turns(1, -1, 5) + Plays.turns(3, -1, 4), "cv-041's witness")
        #expect(entry.level.budget == 12 && entry.solutionCount == 1)
        return entry.level
    }

    /// The canonical JSON of `value`: sorted keys, no whitespace.
    static func json<T: Encodable>(_ value: T) throws -> String {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return String(decoding: try encoder.encode(value), as: UTF8.self)
    }

    // MARK: - Trace

    /// The commit of the `TraceableAction` requirement, reached through the protocol.
    static func protocolCommit<A: TraceableAction>(_ type: A.Type, tick: Int) -> A {
        A.commit(tick: tick)
    }

    /// Whether `type`'s commits enter the undo list, read through the protocol (not its default).
    static func entersHistory<A: TraceableAction>(_ type: A.Type) -> Bool {
        A.commitEntersHistory
    }

    @Test func traceKindsAndRenumbering() {
        let actions: [Action] = [
            .turn(gate: "g1", direction: 1, tick: 7), .turn(gate: "g11", direction: -1, tick: 8), .undo(tick: 9),
            .redo(tick: 10), .restart(tick: 11), .commit(tick: 12),
        ]
        let kinds: [TraceKind] = [.move, .move, .undo, .redo, .restart, .commit]
        for (action, kind) in zip(actions, kinds) {
            #expect(action.traceKind == kind, "\(action)")
            #expect(action.renumbered(tick: 3) == Plays.at(3, action), "\(action): only the tick changes")
            #expect(action.renumbered(tick: action.tick) == action, "\(action)")
        }
        #expect(Self.protocolCommit(Action.self, tick: 5) == Action.commit(tick: 5))
        #expect(!Self.entersHistory(Action.self), "a check records nothing in the undo list")
    }

    @Test func traceKeepsTheEffectiveTurns() throws {
        let level: Level = try Self.twoGates()
        let down1: [Action] = Plays.turns(1, -1)
        let down3: [Action] = Plays.turns(3, -1)
        let rest: [Action] = Plays.turns(3, -1, 4) + Plays.turns(1, -1, 4)
        let expected: VaultKeptSolution = Self.kept("cv-041", down1 + rest)
        #expect(expected.moves == 9 && expected.actions.count == 10 && expected.actions.last == .commit(tick: 10))
        // A wrong start, a failed check and a restart fall away; so does a turn undone, redone and undone again.
        let first: [Action] = down3 + Self.commit + Self.restart
        let second: [Action] = down1 + down3 + Self.undo + Self.redo + Self.undo + Self.commit
        #expect(try Self.traced(level, first + second + rest + Self.commit) == expected)
        // An undone restart brings the turn before it back.
        #expect(try Self.traced(level, down1 + Self.restart + Self.undo + rest + Self.commit) == expected)
        // A turn and its reverse both cost a move and stay.
        let detour: [Action] = Plays.turns(1, 1) + down1 + Plays.turns(1, -1, 5) + Plays.turns(3, -1, 4)
        let long: VaultKeptSolution? = try Self.traced(level, detour + Self.commit)
        #expect(long == Self.kept("cv-041", detour) && long?.moves == 11)
        for solution in [expected, Self.kept("cv-041", detour)] {
            #expect(VaultSolutions.verifies(solution, level: level), "\(solution.moves) moves")
        }
    }

    @Test func failedCheckThenUndoKeepsTheTurnsThatCounted() throws {
        let level: Level = try Self.entry("cv-001").level
        let up: [Action] = Plays.turns(1, 1)
        let expected: VaultKeptSolution = Self.kept("cv-001", Plays.turns(1, 1, 3))
        // One turn too many, a failed check, an undo: the play is back at 3 turns, and so is the trace.
        let over: [Action] = Plays.turns(1, 1, 4) + Self.commit
        let failed: Play = try Plays.played(level, Plays.numbered(over))
        #expect(failed.outcome.canonicalText == "failedCommit:unmatched:1::" && failed.moves == 4)
        let undone: Play = try Plays.played(level, Plays.numbered(over + Self.undo))
        #expect(undone.setting.shifts == [0, 3] && undone.moves == 3, "the undo takes back the turn, not the check")
        #expect(try Self.traced(level, over + Self.undo + Self.commit) == expected)
        // The same with a redo: a turn undone, a failed check, the turn redone.
        let short: [Action] = Plays.turns(1, 1, 3) + Self.undo + Self.commit + Self.redo
        #expect(try Self.traced(level, short + Self.commit) == expected)
        // A failed check with nothing undone, then the missing turn.
        #expect(try Self.traced(level, up + up + Self.commit + up + Self.commit) == expected)
        #expect(VaultSolutions.verifies(expected, level: level))
    }

    @Test func noSolutionAcrossARestore() throws {
        let level: Level = try Self.entry("cv-001").level
        let actions: [Action] = Plays.numbered(Plays.turns(1, 1, 3) + Self.commit)
        // Saved after 2 of 3 turns: the trace starts empty and sees one turn of three.
        let saved: VaultPlayState = try Plays.played(level, Array(actions.prefix(2))).state
        var play: Play = try #require(Play(level: level, restoring: saved))
        var trace: VaultTrace = VaultTrace()
        try Self.drive(Array(actions.suffix(2)), play: &play, trace: &trace)
        #expect(play.outcome == .solved && play.moves == 3)
        #expect(trace.solution(level: "cv-001", movesSpent: play.moves) == nil)
        // A restart after the restore makes the next solve whole again.
        play = try #require(Play(level: level, restoring: saved))
        trace = VaultTrace()
        let again: [Action] = Plays.numbered(Self.restart + Plays.turns(1, 1, 3) + Self.commit, from: 3)
        try Self.drive(again, play: &play, trace: &trace)
        #expect(play.outcome == .solved)
        #expect(trace.solution(level: "cv-001", movesSpent: play.moves) == Self.kept("cv-001", Plays.turns(1, 1, 3)))
    }

    // MARK: - Keep rule

    @Test func fewerMovesReplaceAndATieKeepsTheOld() throws {
        let two: Level = try Self.entry("cv-002").level
        #expect(two.budget == 8 && two.startSetting.shifts == [0, 11])
        let solves: [(turns: [Action], moves: Int, replaces: Bool)] = [
            (Plays.turns(1, -1, 8), 8, true), (Plays.turns(1, 1, 4), 4, true),
            (Plays.turns(1, 1, 5) + Plays.turns(1, -1), 6, false), (Plays.turns(1, 1, 4), 4, false),
        ]
        var list: [VaultKeptSolution] = []
        for (index, solve) in solves.enumerated() {
            let new: VaultKeptSolution = try #require(try Self.traced(two, solve.turns + Self.commit))
            #expect(new == Self.kept("cv-002", solve.turns) && new.moves == solve.moves, "solve \(index)")
            #expect(VaultSolutions.verifies(new, level: two), "solve \(index)")
            let replaced: Bool = KeptSolutions.merge(new, into: &list)
            #expect(replaced == solve.replaces, "solve \(index)")
            #expect(list.count == 1 && list.first?.moves == min(solve.moves, index == 0 ? 8 : 4), "solve \(index)")
        }
        #expect(list == [Self.kept("cv-002", Plays.turns(1, 1, 4))])
        // Two different lists of 9 turns on cv-041: the older stays.
        let level: Level = try Self.twoGates()
        let old: VaultKeptSolution = try #require(
            try Self.traced(level, Plays.turns(1, -1, 5) + Plays.turns(3, -1, 4) + Self.commit))
        let tie: VaultKeptSolution = try #require(
            try Self.traced(level, Plays.turns(3, -1, 4) + Plays.turns(1, -1, 5) + Self.commit))
        #expect(old != tie && old.moves == tie.moves)
        var pair: [VaultKeptSolution] = [old]
        let replaced: Bool = KeptSolutions.merge(tie, into: &pair)
        #expect(!replaced && pair == [old])
    }

    // MARK: - Reconciliation

    @Test func aForeignWitnessIsDroppedWithCountOne() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsFeedbackTests.loaded.get()
        let one: Level = try Self.entry("cv-001").level
        let two: VaultCurriculumEntry = try Self.entry("cv-002")
        let foreign: VaultKeptSolution = Self.kept("cv-001", Plays.witness(two))
        // Every action is accepted on cv-001; the check at shift 4 fails.
        let replayed: Play = try Plays.played(one, foreign.actions)
        #expect(replayed.outcome.canonicalText == "failedCommit:unmatched:1::" && replayed.moves == 4)
        #expect(!VaultSolutions.verifies(foreign, level: one))
        let own: VaultKeptSolution = Self.kept("cv-002", Plays.witness(two))
        #expect(own.actions == foreign.actions && VaultSolutions.verifies(own, level: two.level))
        let result: Reconciled = VaultSolutions.reconcile([foreign, own], catalog: curriculum)
        #expect(result.kept == [own] && result.dropped == 1)
    }

    @Test func aForeignWitnessThatSolvesIsKept() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsFeedbackTests.loaded.get()
        let one: VaultCurriculumEntry = try Self.entry("cv-001")
        let other: Level = try Self.entry("cv-023").level
        #expect(other.fingerprint != one.level.fingerprint)
        // Gate 1 up three times opens both vaults: what counts is the replay, not where the list came from.
        let foreign: VaultKeptSolution = Self.kept("cv-023", Plays.witness(one))
        #expect(VaultSolutions.verifies(foreign, level: other))
        let result: Reconciled = VaultSolutions.reconcile([foreign], catalog: curriculum)
        #expect(result.kept == [foreign] && result.dropped == 0)
    }

    @Test func brokenAndOverlongSolutionsAreDropped() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsFeedbackTests.loaded.get()
        let level: Level = try Self.entry("cv-001").level
        let up: [Action] = Plays.turns(1, 1)
        let honest: VaultKeptSolution = Self.kept("cv-001", up + up + up)
        #expect(VaultSolutions.verifies(honest, level: level))
        // Exactly 64 actions verify: a turn, 30 undo and redo pairs, two turns, the check. One restart more is 65.
        var long: [Action] = up
        for _ in 0..<30 { long += Self.undo + Self.redo }
        long += up + up
        let fits: VaultKeptSolution = Self.kept("cv-001", long, moves: 3)
        let overlong: VaultKeptSolution = Self.kept("cv-001", Self.restart + long, moves: 3)
        #expect(fits.actions.count == 64 && overlong.actions.count == 65 && KeptSolutions.maxActions == 64)
        #expect(VaultSolutions.verifies(fits, level: level))
        #expect(try Plays.played(level, overlong.actions).outcome == .solved, "65 actions fail for their number only")
        let turns: [Action] = Plays.numbered(up + up + up)
        let stale: [Action] = up + up + up + Self.commit
        let broken: [(name: String, solution: VaultKeptSolution)] = [
            ("no action", VaultKeptSolution(level: "cv-001", actions: [], moves: 0)),
            ("65 actions", overlong),
            ("4 moves for 3 turns", Self.kept("cv-001", up + up + up, moves: 4)),
            ("2 moves for 3 turns", Self.kept("cv-001", up + up + up, moves: 2)),
            ("negative moves", Self.kept("cv-001", up + up + up, moves: -3)),
            ("no check", VaultKeptSolution(level: "cv-001", actions: turns, moves: 3)),
            ("an action after the solve", Self.kept("cv-001", up + up + up + Self.commit, moves: 3)),
            ("one tick for all", VaultKeptSolution(level: "cv-001", actions: stale, moves: 3)),
            ("a gate the level lacks", Self.kept("cv-001", Plays.turns(2, 1) + up + up + up, moves: 3)),
        ]
        for item in broken {
            #expect(!VaultSolutions.verifies(item.solution, level: level), "\(item.name)")
            let result: Reconciled = VaultSolutions.reconcile([item.solution, honest], catalog: curriculum)
            #expect(result.kept == [honest] && result.dropped == 1, "\(item.name)")
        }
        // An unknown level and a second solution of one level are dropped too; the rest is sorted by level.
        let unknown: VaultKeptSolution = Self.kept("cv-101", up + up + up)
        let two: VaultKeptSolution = Self.kept("cv-002", Plays.turns(1, 1, 4))
        let mixed: Reconciled = VaultSolutions.reconcile([two, unknown, honest, fits], catalog: curriculum)
        #expect(mixed.kept == [honest, two] && mixed.dropped == 2)
        let none: Reconciled = VaultSolutions.reconcile([], catalog: curriculum)
        #expect(none.kept.isEmpty && none.dropped == 0)
    }

    // MARK: - Encoding and the whole catalog

    @Test func keptActionsEncodeAsTheActionsOwnJSON() throws {
        let turn: Action = .turn(gate: "g1", direction: 1, tick: 1)
        #expect(try Self.json(turn) == #"{"turn":{"direction":1,"gate":"g1","tick":1}}"#)
        #expect(try Self.json(Action.turn(gate: "g11", direction: -1, tick: 14))
                    == #"{"turn":{"direction":-1,"gate":"g11","tick":14}}"#)
        #expect(try Self.json(Action.commit(tick: 4)) == #"{"commit":{"tick":4}}"#)
        let solution: VaultKeptSolution = Self.kept("cv-001", Plays.turns(1, 1, 3))
        var parts: [String] = []
        for action in solution.actions { parts.append(try Self.json(action)) }
        #expect(parts.count == 4 && parts.last == #"{"commit":{"tick":4}}"#)
        let expected: String = "{\"actions\":[" + parts.joined(separator: ",") + "],\"level\":\"cv-001\",\"moves\":3}"
        let text: String = try Self.json(solution)
        #expect(text == expected)
        let decoded: VaultKeptSolution = try JSONDecoder().decode(VaultKeptSolution.self, from: Data(text.utf8))
        #expect(decoded == solution)
    }

    @Test func everyCatalogWitnessVerifies() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsFeedbackTests.loaded.get()
        var list: [VaultKeptSolution] = []
        var verified: Int = 0
        for entry in curriculum.entries {
            let turns: [Action] = Plays.witness(entry)
            let solution: VaultKeptSolution = try #require(try Self.traced(entry.level, turns + Self.commit))
            #expect(solution == Self.kept(entry.level.id, turns), "\(entry.level.id)")
            #expect(solution.moves == entry.moveCount, "\(entry.level.id)")
            if VaultSolutions.verifies(solution, level: entry.level) { verified += 1 }
            KeptSolutions.merge(solution, into: &list)
        }
        print("PROBE kept-witnesses \(verified)/\(curriculum.entries.count)")
        #expect(verified == 100 && curriculum.entries.count == 100)
        let result: Reconciled = VaultSolutions.reconcile(list, catalog: curriculum)
        #expect(result.kept == list && list.count == 100 && result.dropped == 0)
    }
}
