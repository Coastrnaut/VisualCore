// HarmonicArchipelagoSolutionsTests — feature R03-G04-08 T-R03G0408-009/018/019 (agent G) (FR-R03G0408-002, 005,
// 006, 011; clarifications 2 and 4; counterexamples 1 … 3; research §0, D2, D3; contracts/persistence.md). Written
// before the code it proves (agent E's restore, status parser, trace conformance and solutions).
// - The checked play restore `HarmonicArchipelagoPlay(level:restoring:)` and its verdict `restoreCheck(level:state:)`
//   accept 12 play states, each built here by really playing catalog levels: fresh ha-001; ha-023 with 2 tunes; a
//   tuned phase; a set mode; ha-001 out of moves; a blocked commit for each of the three reasons (missed stone,
//   touched volume, crossing: each the first catalog level and setting, in catalog then odometer order, whose commit
//   gives it with a move left); ha-001 solved by its witness; ha-100 solved ("all 100"); ha-005 solved (the kept
//   solution's level); ha-001's solve undone (playing at the solving setting). A restored play equals the stored
//   state, starts with empty undo and redo, and refuses an action below the stored last tick as `staleTick`.
// - It refuses counterexample 1 (ha-002 claimed solved at its start settings, which do not solve: status mismatch),
//   counterexample 2 (15 moves on ha-082, budget 14: invalid play; 14 is accepted), a mode index and a phase step
//   one past their ranges (the last index and the last step are accepted), a fixed control at 1 (a one-mode island
//   and a one-step ring), wrong counts of modes and steps, a wrong level fingerprint, negative moves and a negative
//   tick, and every status the commit judgement does not give.
// - `ArchipelagoStatus(canonicalText:)` inverts `canonicalText` for every status case and refuses any other string.
// - The trace (`ArchipelagoTrace`) keeps the effective actions across undo, redo, restart, blocked commits, tunes and
//   sets; ticks renumbered 1 … n; the solution verifies by replay.
// - The keep rule through the shared `KeptSolutions` (fewer moves keeps; a tie keeps the old); counterexample 3
//   (ha-006's witness kept for ha-005) fails `verifies` and is dropped with count 1 (that the level stays solved in
//   the progress belongs to the Scene suite, where the save holds the progress); 65 actions are dropped, 64 kept;
//   wrong moves, unknown levels, refusals and empty solutions are dropped; all 100 catalog witnesses are kept.
// - Coding: kept actions encode as the action's own synthesized JSON with sorted keys.
// Every catalog level has exactly one solving setting (R03-G04-03), so any other setting does not solve; the tests
// still check it with the judge before relying on it. No state or fingerprint is hard-coded. If the catalog search
// for a blocked reason finds nothing within its bounds, the play-test fixture level of that reason is used instead
// and a `PROBE blocked` line names the source. Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreSimulation
@testable import HarmonicArchipelagoCore

@Suite struct HarmonicArchipelagoSolutionsTests {
    typealias Action = HarmonicArchipelagoAction
    typealias Play = HarmonicArchipelagoPlay
    typealias State = HarmonicArchipelagoState
    typealias Level = HarmonicArchipelagoLevel
    typealias Field = HarmonicArchipelagoField
    typealias Outcome = Result<ArchipelagoStatus, ActionRejected>

    enum TestError: Error, Sendable {
        case missing(String)
        case refused(String)
        case unexpected(String)
    }

    /// The three reasons a commit can block with.
    enum ReasonKind: String, Sendable, Equatable, CaseIterable {
        case missedStone
        case touchedVolume
        case crossing

        /// Whether `reason` is of this kind.
        func matches(_ reason: ArchipelagoReason) -> Bool {
            switch reason {
            case .missedStone: return self == .missedStone
            case .touchedVolume: return self == .touchedVolume
            case .crossing: return self == .crossing
            }
        }
    }

    /// A blocked play and where its level came from ("catalog" or "fixture").
    struct BlockedPlay: Sendable {
        let play: Play
        let source: String
    }

    /// One named play state of the 12 and its level.
    struct NamedPlay: Sendable {
        let name: String
        let level: Level
        let state: State
    }

    /// The result of driving a play and a trace with the same actions.
    struct Driven: Sendable {
        let play: Play
        let trace: ArchipelagoTrace
        let refused: Int
    }

    /// The largest setting space the blocked-state search enumerates per level.
    static let searchLimit: Int = 4_096
    /// The most judgements the blocked-state search makes per reason before it falls back to a fixture level.
    static let judgeLimit: Int = 40_000

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<ArchipelagoCurriculum, ArchipelagoCurriculumError> = {
        do throws(ArchipelagoCurriculumError) {
            return .success(try ArchipelagoCurriculum.load())
        } catch {
            return .failure(error)
        }
    }()

    /// The blocked play of each reason, searched once per process.
    static let blocked: [String: BlockedPlay] = findBlockedPlays()

    // MARK: - Helpers

    /// The catalog entry `id`.
    static func entry(_ id: String) throws -> ArchipelagoCurriculumEntry {
        let curriculum: ArchipelagoCurriculum = try loaded.get()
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

    /// The catalog witness of `entry` (certificate left out; the replays below need only the target and tunes).
    static func witness(_ entry: ArchipelagoCurriculumEntry) -> ArchipelagoWitness {
        ArchipelagoWitness(target: entry.target, tunes: entry.tunes, fewestMoves: entry.fewestMoves,
                           solvingSettings: entry.solvingSettings, work: 1, contrast: entry.contrast,
                           certificate: nil)
    }

    /// The catalog witness of `entry` as set actions (`HarmonicArchipelagoReplay.setActions`, ticks from 1).
    static func witnessActions(_ entry: ArchipelagoCurriculumEntry) -> [Action] {
        HarmonicArchipelagoReplay.setActions(entry.level, witness: witness(entry))
    }

    /// `actions` with ticks renumbered 1 … n through `TraceableAction.renumbered(tick:)`.
    static func renumbered(_ actions: [Action]) -> [Action] {
        var result: [Action] = []
        for (index, action) in actions.enumerated() { result.append(action.renumbered(tick: index + 1)) }
        return result
    }

    /// Throws unless `settings` does not solve `level` (the states below rely on it).
    static func requireUnsolved(_ level: Level, _ settings: ArchipelagoSettings) throws {
        if Field.judge(level, settings: settings).isSolved {
            throw TestError.unexpected("\(level.id) \(settings.modes) \(settings.steps) solves; pick other settings")
        }
    }

    /// The settings of the given mode indices and phase steps.
    static func settings(_ modes: [Int], _ steps: [Int]) -> ArchipelagoSettings {
        ArchipelagoSettings(modes: modes, steps: steps)
    }

    /// A state of the given values (the unchecked memberwise initialiser).
    static func state(_ level: Level, _ settings: ArchipelagoSettings, moves: Int, tick: Int,
                      status: ArchipelagoStatus) -> State {
        State(levelFingerprint: level.fingerprint, settings: settings, movesSpent: moves, lastTick: tick,
              status: status)
    }

    /// The set actions (islands in order, per island the mode before the phase; ticks from `firstTick`) that take
    /// `level` from its start to `target`; one per control whose value differs.
    static func setsTo(_ level: Level, _ target: ArchipelagoSettings, firstTick: Int) -> [Action] {
        let start: ArchipelagoSettings = Play.start(of: level)
        var actions: [Action] = []
        var tick: Int = firstTick
        for island in 0..<level.islands.count {
            if target.modes[island] != start.modes[island] {
                actions.append(.setMode(island: island, index: target.modes[island], tick: tick))
                tick += 1
            }
            if target.steps[island] != start.steps[island] {
                actions.append(.setPhase(island: island, step: target.steps[island], tick: tick))
                tick += 1
            }
        }
        return actions
    }

    /// A move the play of `level` accepts on its first adjustable island at `tick`: a mode tune when the island has a
    /// mode control, else a phase tune.
    static func someMove(_ level: Level, tick: Int) throws -> Action {
        guard let island = level.adjustableIslands.first else { throw TestError.missing("\(level.id) is fixed") }
        if level.islands[island].hasModeControl { return .tuneMode(island: island, by: 1, tick: tick) }
        return .tunePhase(island: island, by: 1, tick: tick)
    }

    /// The first play, in catalog order and then in odometer order of the settings (per island the mode index, then
    /// the phase step; the last control turns fastest), committed at a setting the judge blocks with a reason of
    /// `kind`, reached by fewer sets than the budget so a move remains at the commit. Levels whose setting space
    /// exceeds ``searchLimit`` are skipped; nil after ``judgeLimit`` judgements or when no level gives it.
    static func searchCatalog(_ kind: ReasonKind) throws -> Play? {
        let curriculum: ArchipelagoCurriculum = try loaded.get()
        var judged: Int = 0
        for entry in curriculum.entries {
            let level: Level = entry.level
            if level.certifiedImpossible { continue }
            if kind == .touchedVolume && level.volumes.isEmpty { continue }
            if kind == .crossing && (level.clearance == 0 || level.bridges.count < 2) { continue }
            var sizes: [Int] = []
            for island in level.islands {
                sizes.append(island.modes.count)
                sizes.append(island.steps)
            }
            var space: Int = 1
            for size in sizes { space *= size }
            if space > searchLimit { continue }
            let start: ArchipelagoSettings = Play.start(of: level)
            var values: [Int] = Array(repeating: 0, count: sizes.count)
            for _ in 0..<space {
                var modes: [Int] = []
                var steps: [Int] = []
                for island in 0..<level.islands.count {
                    modes.append(values[2 * island])
                    steps.append(values[2 * island + 1])
                }
                let candidate: ArchipelagoSettings = settings(modes, steps)
                var sets: Int = 0
                for island in 0..<level.islands.count {
                    if modes[island] != start.modes[island] { sets += 1 }
                    if steps[island] != start.steps[island] { sets += 1 }
                }
                if sets < level.budget {
                    judged += 1
                    let judgement: ArchipelagoJudgement = Field.judge(level, settings: candidate)
                    if !judgement.isSolved, let reason = judgement.reason, kind.matches(reason) {
                        var actions: [Action] = setsTo(level, candidate, firstTick: 1)
                        actions.append(.commit(tick: actions.count + 1))
                        return try played(level, actions)
                    }
                    if judged >= judgeLimit { return nil }
                }
                // Odometer step: the last control turns fastest.
                var position: Int = values.count - 1
                while position >= 0 {
                    values[position] += 1
                    if values[position] < sizes[position] { break }
                    values[position] = 0
                    position -= 1
                }
            }
        }
        return nil
    }

    /// The play-test fixture level of `kind` committed at its start (`ArchipelagoPlayFixture`, whose every
    /// non-solving setting blocks with that reason).
    static func fixturePlay(_ kind: ReasonKind) throws -> Play {
        let level: Level
        switch kind {
        case .missedStone: level = try ArchipelagoPlayFixture.stoneLevel(id: "solutions-stone", budget: 5)
        case .touchedVolume: level = try ArchipelagoPlayFixture.volumeLevel(id: "solutions-volume", budget: 5)
        case .crossing: level = try ArchipelagoPlayFixture.crossingLevel(id: "solutions-crossing", budget: 5)
        }
        return try played(level, [.commit(tick: 1)])
    }

    /// The blocked play of every reason kind, keyed by the kind's raw value: from the catalog search, else from the
    /// fixture level. Prints one `PROBE blocked` line per kind. A kind neither gives is left out.
    static func findBlockedPlays() -> [String: BlockedPlay] {
        var result: [String: BlockedPlay] = [:]
        for kind in ReasonKind.allCases {
            var found: BlockedPlay? = nil
            if let play = try? searchCatalog(kind) {
                found = BlockedPlay(play: play, source: "catalog")
            } else if let play = try? fixturePlay(kind) {
                found = BlockedPlay(play: play, source: "fixture")
            }
            guard let found else {
                print("PROBE blocked \(kind.rawValue) none")
                continue
            }
            let state: State = found.play.state
            print("PROBE blocked \(kind.rawValue) source=\(found.source) level=\(found.play.level.id) "
                  + "modes=\(state.settings.modes) steps=\(state.settings.steps) moves=\(state.movesSpent) "
                  + "status=\(state.status.canonicalText)")
            result[kind.rawValue] = found
        }
        return result
    }

    /// The blocked play of `kind`.
    static func blockedPlay(_ kind: ReasonKind) throws -> Play {
        guard let found = blocked[kind.rawValue] else { throw TestError.missing("no blocked \(kind.rawValue) play") }
        return found.play
    }

    /// The 12 play states, built by playing catalog levels.
    static func namedPlays() throws -> [NamedPlay] {
        let one: ArchipelagoCurriculumEntry = try entry("ha-001")
        let five: ArchipelagoCurriculumEntry = try entry("ha-005")
        let last: ArchipelagoCurriculumEntry = try entry("ha-100")
        let mid: Level = try level("ha-023")
        let first: Level = one.level
        // ha-001: island 0 has 3 modes and 4 steps, island 1 is fixed (one mode, one step); budget 7.
        #expect(first.islands.count == 2 && first.islands[0].modes.count == 3 && first.islands[0].steps == 4)
        #expect(!first.islands[1].isAdjustable && first.budget == 7)
        // ha-023: islands 0 and 1 have 3 modes and 4 steps, island 2 is fixed; budget 5.
        #expect(mid.islands.count == 3 && mid.adjustableIslands == [0, 1] && mid.budget == 5)
        // ha-001 out of moves: island 0's phase tuned +1 `budget` times, then the commit at a setting that does not
        // solve.
        let start: ArchipelagoSettings = Play.start(of: first)
        var outSteps: [Int] = start.steps
        outSteps[0] = (outSteps[0] + first.budget) % first.islands[0].steps
        try requireUnsolved(first, settings(start.modes, outSteps))
        var out: [Action] = []
        for tick in 1...first.budget { out.append(.tunePhase(island: 0, by: 1, tick: tick)) }
        out.append(.commit(tick: first.budget + 1))
        // ha-023 with 2 moves: island 0's mode tuned +1, island 1's phase tuned −1.
        let midActions: [Action] = [.tuneMode(island: 0, by: 1, tick: 1), .tunePhase(island: 1, by: -1, tick: 2)]
        let lastMode: Int = first.islands[0].modes.count - 1
        let fresh: State = Play(level: first).state
        let midState: State = try played(mid, midActions).state
        let tuned: State = try played(first, [.tunePhase(island: 0, by: 1, tick: 1)]).state
        let set: State = try played(first, [.setMode(island: 0, index: lastMode, tick: 1)]).state
        let solvedActions: [Action] = witnessActions(one)
        let solved: State = try played(first, solvedActions).state
        var undone: [Action] = solvedActions
        undone.append(.undo(tick: solvedActions.count + 1))
        let undoneState: State = try played(first, undone).state
        let lastState: State = try played(last.level, witnessActions(last)).state
        let keptFive: State = try played(five.level, witnessActions(five)).state
        let stone: Play = try blockedPlay(.missedStone)
        let volume: Play = try blockedPlay(.touchedVolume)
        let crossing: Play = try blockedPlay(.crossing)
        var plays: [NamedPlay] = []
        plays.append(NamedPlay(name: "fresh", level: first, state: fresh))
        plays.append(NamedPlay(name: "mid-ha-023", level: mid, state: midState))
        plays.append(NamedPlay(name: "tuned-phase", level: first, state: tuned))
        plays.append(NamedPlay(name: "set-mode", level: first, state: set))
        plays.append(NamedPlay(name: "out-of-moves", level: first, state: try played(first, out).state))
        plays.append(NamedPlay(name: "blocked-missedStone", level: stone.level, state: stone.state))
        plays.append(NamedPlay(name: "blocked-touchedVolume", level: volume.level, state: volume.state))
        plays.append(NamedPlay(name: "blocked-crossing", level: crossing.level, state: crossing.state))
        plays.append(NamedPlay(name: "solved", level: first, state: solved))
        plays.append(NamedPlay(name: "all-100", level: last.level, state: lastState))
        plays.append(NamedPlay(name: "kept-five", level: five.level, state: keptFive))
        plays.append(NamedPlay(name: "undone-solve", level: first, state: undoneState))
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
        var trace: ArchipelagoTrace = ArchipelagoTrace()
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
    static func solution(_ level: Level, _ actions: [Action]) throws -> ArchipelagoKeptSolution {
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

    /// The refusal of `reason` with no cue.
    static func refusal(_ reason: ArchipelagoRejection) -> Outcome {
        .failure(ActionRejected(reason: reason, cue: .none))
    }

    // MARK: - Play restore (T-009)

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
            #expect(play.level == named.level, "\(named.name) level")
            // Undo and redo start empty after a restore.
            let tick: Int = named.state.lastTick
            let outcome1: Outcome = play.apply(.undo(tick: tick))
            #expect(outcome1 == Self.refusal(.nothingToUndo), "\(named.name) undo")
            let outcome2: Outcome = play.apply(.redo(tick: tick))
            #expect(outcome2 == Self.refusal(.nothingToRedo), "\(named.name) redo")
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
            case .blocked(.missedStone): kinds.insert("missedStone")
            case .blocked(.touchedVolume): kinds.insert("touchedVolume")
            case .blocked(.crossing): kinds.insert("crossing")
            case .failed(.noMovesLeft): kinds.insert("noMovesLeft")
            case .failed(.impossible): kinds.insert("impossible")
            }
        }
        #expect(kinds == ["playing", "solved", "missedStone", "touchedVolume", "crossing", "noMovesLeft"])
        let mid: NamedPlay = try Self.named("mid-ha-023", in: plays)
        #expect(mid.state.movesSpent == 2 && mid.state.status == .playing && mid.state.lastTick == 2)
        // The undone solve is playing at the solving setting with the witness's moves.
        let undone: NamedPlay = try Self.named("undone-solve", in: plays)
        let solved: NamedPlay = try Self.named("solved", in: plays)
        #expect(undone.state.status == .playing && undone.state.settings == solved.state.settings)
        #expect(undone.state.movesSpent == solved.state.movesSpent)
        // Solved: no tune, set or commit is accepted.
        var solvedPlay: Play = try #require(Play(level: solved.level, restoring: solved.state))
        let tick: Int = solved.state.lastTick
        let outcome3: Outcome = solvedPlay.apply(.tuneMode(island: 0, by: 1, tick: tick))
        #expect(outcome3 == Self.refusal(.levelEnded))
        let outcome4: Outcome = solvedPlay.apply(.setPhase(island: 0, step: 0, tick: tick))
        #expect(outcome4 == Self.refusal(.levelEnded))
        let outcome5: Outcome = solvedPlay.apply(.commit(tick: tick))
        #expect(outcome5 == Self.refusal(.levelEnded))
        // Out of moves: restored failed, restart is accepted.
        let out: NamedPlay = try Self.named("out-of-moves", in: plays)
        #expect(out.state.movesSpent == out.level.budget && out.state.status == .failed(.noMovesLeft))
        var outPlay: Play = try #require(Play(level: out.level, restoring: out.state))
        let outcome6: Outcome = outPlay.apply(.restart(tick: out.state.lastTick))
        #expect(outcome6 == .success(.playing))
        #expect(outPlay.state.movesSpent == 0 && outPlay.state.settings == Play.start(of: out.level))
        // Blocked (every reason): still playing, a move is accepted.
        let blockedNames: [String] = ["blocked-missedStone", "blocked-touchedVolume", "blocked-crossing"]
        for name in blockedNames {
            let blocked: NamedPlay = try Self.named(name, in: plays)
            #expect(blocked.state.movesSpent < blocked.level.budget, "\(name) has a move left")
            var play: Play = try #require(Play(level: blocked.level, restoring: blocked.state))
            let move: Action = try Self.someMove(blocked.level, tick: blocked.state.lastTick)
            let moved: Outcome = play.apply(move)
            #expect(moved == .success(.playing), "a move after a restored \(name) is accepted")
            #expect(play.state.movesSpent == blocked.state.movesSpent + 1, "\(name)")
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
            let stale: Outcome = play.apply(.restart(tick: named.state.lastTick - 1))
            #expect(stale == Self.refusal(.staleTick), "\(named.name) stale")
            #expect(play.state == named.state)
            checked += 1
        }
        #expect(checked == 11, "every state but the fresh one has a tick")
        // The mid-level state refuses a stale tune, then continues normally at its own tick.
        let mid: NamedPlay = try Self.named("mid-ha-023", in: plays)
        var play: Play = try #require(Play(level: mid.level, restoring: mid.state))
        let tick: Int = mid.state.lastTick
        let outcome7: Outcome = play.apply(.tuneMode(island: 0, by: 1, tick: tick - 1))
        #expect(outcome7 == Self.refusal(.staleTick))
        let outcome8: Outcome = play.apply(.undo(tick: tick))
        #expect(outcome8 == Self.refusal(.nothingToUndo), "undo right after a restore")
        let outcome9: Outcome = play.apply(.tuneMode(island: 0, by: 1, tick: tick))
        #expect(outcome9 == .success(.playing))
        #expect(play.state.movesSpent == 3)
        // Undo of that tune works (the restored play keeps its own new history only).
        let outcome10: Outcome = play.apply(.undo(tick: tick))
        #expect(outcome10 == .success(.playing))
        #expect(play.state == mid.state)
        let outcome11: Outcome = play.apply(.undo(tick: tick))
        #expect(outcome11 == Self.refusal(.nothingToUndo), "nothing before the restore")
    }

    @Test func restoreRefusesTheCounterexamples() throws {
        let two: Level = try Self.level("ha-002")
        // Counterexample 1: ha-002 claimed solved at its start settings, which do not solve it.
        let twoStart: ArchipelagoSettings = Play.start(of: two)
        #expect(!Field.judge(two, settings: twoStart).isSolved, "ha-002's start settings do not solve")
        try Self.requireUnsolved(two, twoStart)
        let claim: State = Self.state(two, twoStart, moves: 0, tick: 0, status: .solved)
        #expect(Play.restoreCheck(level: two, state: claim) == .statusMismatch, "counterexample 1")
        #expect(Play(level: two, restoring: claim) == nil, "counterexample 1")
        let claimLater: State = Self.state(two, twoStart, moves: 3, tick: 5, status: .solved)
        #expect(Play.restoreCheck(level: two, state: claimLater) == .statusMismatch, "counterexample 1, moves spent")
        // Counterexample 2: 15 moves spent on ha-082, budget 14; 14 is accepted.
        let budget14: Level = try Self.level("ha-082")
        #expect(budget14.budget == 14)
        let start14: ArchipelagoSettings = Play.start(of: budget14)
        let over: State = Self.state(budget14, start14, moves: 15, tick: 20, status: .playing)
        #expect(Play.restoreCheck(level: budget14, state: over) == .invalidPlay, "counterexample 2")
        #expect(Play(level: budget14, restoring: over) == nil, "counterexample 2")
        let atBudget: State = Self.state(budget14, start14, moves: 14, tick: 20, status: .playing)
        #expect(Play.restoreCheck(level: budget14, state: atBudget) == .valid, "14 moves on budget 14")
        #expect(Play(level: budget14, restoring: atBudget)?.state == atBudget)
        // Range checks come before the status check: 15 moves claimed solved is an invalid play.
        let overSolved: State = Self.state(budget14, start14, moves: 15, tick: 20, status: .solved)
        #expect(Play.restoreCheck(level: budget14, state: overSolved) == .invalidPlay, "invalid before mismatch")
    }

    @Test func restoreRefusesOutOfRangeValues() throws {
        let one: Level = try Self.level("ha-001")
        let two: Level = try Self.level("ha-002")
        // ha-001: island 0 of 3 modes and 4 steps, island 1 fixed (one mode, a ring of one step).
        #expect(one.islands.count == 2 && one.islands[0].modes.count == 3 && one.islands[0].steps == 4)
        #expect(one.islands[1].modes.count == 1 && one.islands[1].steps == 1)
        let start: ArchipelagoSettings = Play.start(of: one)
        let modeCount: Int = one.islands[0].modes.count
        let stepCount: Int = one.islands[0].steps
        var modePast: [Int] = start.modes
        modePast[0] = modeCount
        var modeBelow: [Int] = start.modes
        modeBelow[0] = -1
        var stepPast: [Int] = start.steps
        stepPast[0] = stepCount
        var stepBelow: [Int] = start.steps
        stepBelow[0] = -1
        var fixedMode: [Int] = start.modes
        fixedMode[1] = 1
        var fixedStep: [Int] = start.steps
        fixedStep[1] = 1
        let invalid: [(String, State)] = [
            ("a mode index one past its list",
             Self.state(one, Self.settings(modePast, start.steps), moves: 1, tick: 1, status: .playing)),
            ("a mode index below its list",
             Self.state(one, Self.settings(modeBelow, start.steps), moves: 1, tick: 1, status: .playing)),
            ("a phase step one past its ring",
             Self.state(one, Self.settings(start.modes, stepPast), moves: 1, tick: 1, status: .playing)),
            ("a phase step below its ring",
             Self.state(one, Self.settings(start.modes, stepBelow), moves: 1, tick: 1, status: .playing)),
            ("a one-mode island at index 1",
             Self.state(one, Self.settings(fixedMode, start.steps), moves: 1, tick: 1, status: .playing)),
            ("a one-step island at step 1",
             Self.state(one, Self.settings(start.modes, fixedStep), moves: 1, tick: 1, status: .playing)),
            ("one mode too few",
             Self.state(one, Self.settings(Array(start.modes.dropLast()), start.steps), moves: 1, tick: 1,
                        status: .playing)),
            ("one mode too many",
             Self.state(one, Self.settings(start.modes + [0], start.steps), moves: 1, tick: 1, status: .playing)),
            ("one step too few",
             Self.state(one, Self.settings(start.modes, Array(start.steps.dropLast())), moves: 1, tick: 1,
                        status: .playing)),
            ("one step too many",
             Self.state(one, Self.settings(start.modes, start.steps + [0]), moves: 1, tick: 1, status: .playing)),
            ("negative moves", Self.state(one, start, moves: -1, tick: 1, status: .playing)),
            ("moves above the budget", Self.state(one, start, moves: one.budget + 1, tick: 9, status: .playing)),
            ("a negative tick", Self.state(one, start, moves: 0, tick: -1, status: .playing)),
            // A wrong level fingerprint: ha-002's start state given to ha-001.
            ("a wrong level fingerprint", Play(level: two).state),
            ("an empty fingerprint",
             State(levelFingerprint: "", settings: start, movesSpent: 0, lastTick: 0, status: .playing)),
        ]
        #expect(two.fingerprint != one.fingerprint)
        for (name, state) in invalid {
            #expect(Play.restoreCheck(level: one, state: state) == .invalidPlay, "\(name)")
            #expect(Play(level: one, restoring: state) == nil, "\(name)")
        }
        // The last mode index and the last phase step are accepted (a stored value never wraps; the end is valid).
        var modeEnd: [Int] = start.modes
        modeEnd[0] = modeCount - 1
        var stepEnd: [Int] = start.steps
        stepEnd[0] = stepCount - 1
        let atEnd: State = Self.state(one, Self.settings(modeEnd, stepEnd), moves: 2, tick: 2, status: .playing)
        #expect(Play.restoreCheck(level: one, state: atEnd) == .valid, "the last mode index and phase step")
        #expect(Play(level: one, restoring: atEnd)?.state == atEnd)
        // A fresh state at a large tick is accepted (the tick is checked only for sign).
        let late: State = Self.state(one, start, moves: 0, tick: 1_000_000, status: .playing)
        #expect(Play.restoreCheck(level: one, state: late) == .valid)
    }

    @Test func restoreRefusesStatusesTheJudgementDoesNotGive() throws {
        let entry: ArchipelagoCurriculumEntry = try Self.entry("ha-002")
        let two: Level = entry.level
        let start: ArchipelagoSettings = Play.start(of: two)
        try Self.requireUnsolved(two, start)
        let committed: State = try Self.played(two, [.commit(tick: 1)]).state
        guard case .blocked(let reason) = committed.status else {
            Issue.record("ha-002's start commit gives \(committed.status.canonicalText)")
            return
        }
        #expect(Play.restoreCheck(level: two, state: committed) == .valid)
        #expect(Field.judge(two, settings: start).reason == reason, "the judge's one reason")
        // A blocked status with every move spent: a commit there fails out of moves.
        let spent: State = Self.state(two, start, moves: two.budget, tick: 9, status: .blocked(reason))
        #expect(Play.restoreCheck(level: two, state: spent) == .statusMismatch, "blocked with every move spent")
        #expect(Play(level: two, restoring: spent) == nil)
        let spentFailed: State = Self.state(two, start, moves: two.budget, tick: 9, status: .failed(.noMovesLeft))
        #expect(Play.restoreCheck(level: two, state: spentFailed) == .valid, "noMovesLeft at the budget")
        let spentPlaying: State = Self.state(two, start, moves: two.budget, tick: 9, status: .playing)
        #expect(Play.restoreCheck(level: two, state: spentPlaying) == .valid, "playing at the budget")
        // Solved at the solving setting is valid, with moves left and at the budget.
        let atTarget: State = Self.state(two, entry.target, moves: 2, tick: 3, status: .solved)
        #expect(Play.restoreCheck(level: two, state: atTarget) == .valid, "solved at the solving setting")
        let atTargetSpent: State = Self.state(two, entry.target, moves: two.budget, tick: 9, status: .solved)
        #expect(Play.restoreCheck(level: two, state: atTargetSpent) == .valid, "solved at the budget")
        // A failure with moves left, a reason the judge does not give, an impossibility on a solvable level.
        let otherReasons: [ArchipelagoReason] = [
            .missedStone(bridge: 0, stone: 5), .touchedVolume(bridge: 0, volume: 0), .crossing(first: 0, second: 1),
        ]
        var mismatches: [(String, ArchipelagoStatus)] = [
            ("noMovesLeft with moves left", .failed(.noMovesLeft)),
            ("impossible on a solvable level", .failed(.impossible)),
        ]
        for other in otherReasons where other != reason {
            mismatches.append(("a reason the judge does not give", .blocked(other)))
        }
        #expect(mismatches.count >= 4)
        for (name, status) in mismatches {
            let state: State = Self.state(two, start, moves: 1, tick: 2, status: status)
            #expect(Play.restoreCheck(level: two, state: state) == .statusMismatch, "\(name) \(status.canonicalText)")
            #expect(Play(level: two, restoring: state) == nil, "\(name)")
        }
        // A blocked status and a failure at the solving setting (the judge solves there).
        let blockedAtTarget: State = Self.state(two, entry.target, moves: 2, tick: 3, status: .blocked(reason))
        #expect(Play.restoreCheck(level: two, state: blockedAtTarget) == .statusMismatch, "blocked where it solves")
        let failedAtTarget: State = Self.state(two, entry.target, moves: two.budget, tick: 9,
                                               status: .failed(.noMovesLeft))
        #expect(Play.restoreCheck(level: two, state: failedAtTarget) == .statusMismatch, "failed where it solves")
    }

    // MARK: - Status text (T-009)

    @Test func statusTextInvertsForEveryCase() {
        var statuses: [ArchipelagoStatus] = [.playing, .solved, .failed(.noMovesLeft), .failed(.impossible)]
        let pairs: [(Int, Int)] = [(0, 0), (0, 1), (2, 5), (10, 23)]
        for (a, b) in pairs {
            statuses.append(.blocked(.missedStone(bridge: a, stone: b)))
            statuses.append(.blocked(.touchedVolume(bridge: a, volume: b)))
            statuses.append(.blocked(.crossing(first: a, second: b)))
        }
        #expect(statuses.count == 16)
        for status in statuses {
            #expect(ArchipelagoStatus(canonicalText: status.canonicalText) == status, "\(status.canonicalText)")
        }
        #expect(ArchipelagoStatus.playing.canonicalText == "playing")
        #expect(ArchipelagoStatus.solved.canonicalText == "solved")
        #expect(ArchipelagoStatus.blocked(.missedStone(bridge: 2, stone: 5)).canonicalText == "blocked missedStone 2 5")
        #expect(ArchipelagoStatus.blocked(.touchedVolume(bridge: 0, volume: 1)).canonicalText
                == "blocked touchedVolume 0 1")
        #expect(ArchipelagoStatus.blocked(.crossing(first: 0, second: 2)).canonicalText == "blocked crossing 0 2")
        #expect(ArchipelagoStatus.failed(.noMovesLeft).canonicalText == "failed noMovesLeft")
        #expect(ArchipelagoStatus.failed(.impossible).canonicalText == "failed impossible")
    }

    @Test func unknownStatusTextsAreRefused() {
        let unknown: [String] = [
            "", "Solved", "playing ", " playing", "PLAYING", "won", "solved\n", "blocked", "blocked crossing",
            "blocked crossing 0", "blocked crossing 01 2", "blocked crossing -1 2", "blocked crossing +1 2",
            "blocked crossing 1.0 2", "blocked crossing 1  2", "blocked  crossing 1 2", "blocked crossing 1 2 3",
            "blocked crossing 0 x", "blocked missedStone 00 1", "blocked touchedVolume 1 -0", "blocked stone 0 1",
            "blocked Crossing 0 1", "failed", "failed other", "failed noMovesLeft ", "failed NoMovesLeft",
            "crossing 0 1", "blocked crossing 99999999999999999999 1",
        ]
        for text in unknown {
            #expect(ArchipelagoStatus(canonicalText: text) == nil, "\(text.debugDescription) is not a status")
        }
    }

    // MARK: - Trace (T-019)

    @Test func traceKindsAndRenumbering() {
        let cases: [(Action, TraceKind)] = [
            (.tuneMode(island: 2, by: -1, tick: 7), .move), (.tunePhase(island: 1, by: 1, tick: 7), .move),
            (.setMode(island: 1, index: 2, tick: 8), .move), (.setPhase(island: 0, step: 3, tick: 8), .move),
            (.undo(tick: 9), .undo), (.redo(tick: 10), .redo), (.restart(tick: 11), .restart),
            (.commit(tick: 12), .commit),
        ]
        for (action, kind) in cases {
            #expect(action.traceKind == kind, "\(action)")
            #expect(action.renumbered(tick: 3).tick == 3, "\(action)")
            #expect(action.renumbered(tick: 3).controlID == action.controlID, "\(action) keeps its control")
        }
        #expect(Action.tuneMode(island: 2, by: -1, tick: 7).renumbered(tick: 1) == .tuneMode(island: 2, by: -1,
                                                                                               tick: 1))
        #expect(Action.tunePhase(island: 1, by: 1, tick: 7).renumbered(tick: 2) == .tunePhase(island: 1, by: 1,
                                                                                                tick: 2))
        #expect(Action.setMode(island: 1, index: 2, tick: 8).renumbered(tick: 3) == .setMode(island: 1, index: 2,
                                                                                               tick: 3))
        #expect(Action.setPhase(island: 0, step: 3, tick: 8).renumbered(tick: 4) == .setPhase(island: 0, step: 3,
                                                                                                tick: 4))
        #expect(Action.commit(tick: 12).renumbered(tick: 4) == .commit(tick: 4))
        let commit: Action = Action.commit(tick: 5)
        #expect(commit == .commit(tick: 5) && commit.traceKind == .commit)
    }

    @Test func traceKeepsTheEffectiveActions() throws {
        let entry: ArchipelagoCurriculumEntry = try Self.entry("ha-001")
        let level: Level = entry.level
        // ha-001: island 0 from mode 0 and step 0; its only solve is mode 1, step 2 (island 1 fixed).
        #expect(Play.start(of: level) == Self.settings([0, 0], [0, 0]))
        #expect(entry.target == Self.settings([1, 0], [2, 0]) && entry.solvingSettings == 1)
        try Self.requireUnsolved(level, Self.settings([1, 0], [0, 0]))
        try Self.requireUnsolved(level, Self.settings([0, 0], [2, 0]))
        try Self.requireUnsolved(level, Self.settings([2, 0], [2, 0]))
        // A tune and a blocked commit, cleared by a restart; a set and a blocked commit that is undone; a set undone,
        // redone and undone again; then a tune and the solve.
        let actions: [Action] = [
            .tuneMode(island: 0, by: 1, tick: 1), .commit(tick: 2), .restart(tick: 3),
            .setPhase(island: 0, step: 2, tick: 4), .commit(tick: 5), .undo(tick: 6),
            .setMode(island: 0, index: 2, tick: 7), .undo(tick: 8), .redo(tick: 9), .undo(tick: 10),
            .tuneMode(island: 0, by: 1, tick: 11), .commit(tick: 12),
        ]
        let driven: Driven = Self.drive(level, actions)
        #expect(driven.refused == 0)
        #expect(driven.play.state.status == .solved && driven.play.state.movesSpent == 2)
        let kept: ArchipelagoKeptSolution = try Self.solution(level, actions)
        let expected: [Action] = [.setPhase(island: 0, step: 2, tick: 1), .tuneMode(island: 0, by: 1, tick: 2),
                                  .commit(tick: 3)]
        #expect(kept == ArchipelagoKeptSolution(level: "ha-001", actions: expected, moves: 2))
        for (index, action) in kept.actions.enumerated() { #expect(action.tick == index + 1) }
        #expect(ArchipelagoSolutions.verifies(kept, level: level))
        // A blocked commit that stays in the history is left out of the solution.
        let kept2: ArchipelagoKeptSolution = try Self.solution(level, [
            .setPhase(island: 0, step: 2, tick: 1), .commit(tick: 2), .tuneMode(island: 0, by: 1, tick: 3),
            .commit(tick: 4),
        ])
        #expect(kept2 == ArchipelagoKeptSolution(level: "ha-001", actions: expected, moves: 2))
        // An undone restart brings back the move before it.
        let kept3: ArchipelagoKeptSolution = try Self.solution(level, [
            .tuneMode(island: 0, by: 1, tick: 1), .restart(tick: 2), .undo(tick: 3),
            .setPhase(island: 0, step: 2, tick: 4), .commit(tick: 5),
        ])
        let expected3: [Action] = [.tuneMode(island: 0, by: 1, tick: 1), .setPhase(island: 0, step: 2, tick: 2),
                                   .commit(tick: 3)]
        #expect(kept3 == ArchipelagoKeptSolution(level: "ha-001", actions: expected3, moves: 2))
        #expect(ArchipelagoSolutions.verifies(kept3, level: level))
        // Phase tunes that wrap round the ring: step 0 by −1 twice reaches 2 (a ring of 4).
        let kept4: ArchipelagoKeptSolution = try Self.solution(level, [
            .tunePhase(island: 0, by: -1, tick: 1), .tunePhase(island: 0, by: -1, tick: 2),
            .setMode(island: 0, index: 1, tick: 3), .commit(tick: 4),
        ])
        #expect(kept4.moves == 3 && kept4.actions.count == 4)
        #expect(ArchipelagoSolutions.verifies(kept4, level: level))
    }

    @Test func traceGivesNoSolutionBeforeASolveOrAcrossARestore() throws {
        let one: Level = try Self.level("ha-001")
        let driven: Driven = Self.drive(one, [.tuneMode(island: 0, by: 1, tick: 1)])
        #expect(driven.play.state.status == .playing)
        #expect(ArchipelagoTrace() == ArchipelagoTrace())
        // ha-001 restored with 1 move spent and solved by 1 more: the trace saw 1 of the 2 moves, so it keeps none.
        let saved: State = try Self.played(one, [.tuneMode(island: 0, by: 1, tick: 1)]).state
        var play: Play = try #require(Play(level: one, restoring: saved))
        var trace: ArchipelagoTrace = ArchipelagoTrace()
        let rest: [Action] = [.setPhase(island: 0, step: 2, tick: 2), .commit(tick: 3)]
        for action in rest {
            if case .success = play.apply(action) { trace.record(action) } else { Issue.record("\(action) refused") }
        }
        #expect(play.state.status == .solved && play.state.movesSpent == 2)
        #expect(trace.solution(level: "ha-001", movesSpent: play.state.movesSpent) == nil)
    }

    @Test func keepRuleTakesFewerMovesAndATieKeepsTheOld() throws {
        let entry: ArchipelagoCurriculumEntry = try Self.entry("ha-001")
        let one: Level = entry.level
        // Three moves: the catalog's tune witness (mode +1, phase +1 twice).
        let tunes: [Action] = HarmonicArchipelagoReplay.tuneActions(for: Self.witness(entry))
        #expect(tunes.count == 4)
        let three: ArchipelagoKeptSolution = try Self.solution(one, tunes)
        // Another three: the mode set twice to 1, then the phase set to 2.
        let otherThree: ArchipelagoKeptSolution = try Self.solution(one, [
            .setMode(island: 0, index: 1, tick: 1), .setMode(island: 0, index: 1, tick: 2),
            .setPhase(island: 0, step: 2, tick: 3), .commit(tick: 4),
        ])
        // Two: the catalog's set witness; another two: the same sets in the other order.
        let two: ArchipelagoKeptSolution = try Self.solution(one, Self.witnessActions(entry))
        let otherTwo: ArchipelagoKeptSolution = try Self.solution(one, [
            .setPhase(island: 0, step: 2, tick: 1), .setMode(island: 0, index: 1, tick: 2), .commit(tick: 3),
        ])
        #expect(three.moves == 3 && otherThree.moves == 3 && two.moves == 2 && otherTwo.moves == 2)
        #expect(two != otherTwo && three != otherThree)
        #expect(KeptSolutions.keeps(three, over: nil))
        #expect(KeptSolutions.keeps(two, over: three), "fewer moves keeps")
        #expect(!KeptSolutions.keeps(three, over: two), "more moves does not")
        #expect(!KeptSolutions.keeps(otherThree, over: two))
        #expect(!KeptSolutions.keeps(otherTwo, over: two), "a tie keeps the old")
        var kept: ArchipelagoKeptSolution? = nil
        let sequence: [ArchipelagoKeptSolution] = [three, two, otherThree, otherTwo]
        for candidate in sequence where KeptSolutions.keeps(candidate, over: kept) { kept = candidate }
        #expect(kept == two)
    }

    // MARK: - Reconciliation (T-019)

    @Test func counterexampleThreeIsDroppedWithCountOne() throws {
        let curriculum: ArchipelagoCurriculum = try Self.loaded.get()
        let five: Level = try Self.level("ha-005")
        let six: Level = try Self.level("ha-006")
        let sixKept: ArchipelagoKeptSolution = try Self.solution(six, Self.witnessActions(try Self.entry("ha-006")))
        #expect(ArchipelagoSolutions.verifies(sixKept, level: six))
        let foreign: ArchipelagoKeptSolution = ArchipelagoKeptSolution(level: "ha-005", actions: sixKept.actions,
                                                                       moves: sixKept.moves)
        // Replayed on ha-005, ha-006's witness is refused or does not end solved.
        let replay: Driven = Self.drive(five, foreign.actions)
        #expect(replay.refused > 0 || replay.play.state.status != .solved, "ha-006's witness does not solve ha-005")
        #expect(!ArchipelagoSolutions.verifies(foreign, level: five))
        let alone: (kept: [ArchipelagoKeptSolution], dropped: Int) = ArchipelagoSolutions.reconcile(
            [foreign], catalog: curriculum)
        #expect(alone.kept.isEmpty && alone.dropped == 1)
        // With ha-006's own solution beside it: the foreign one is dropped, the honest ones stay.
        let fiveKept: ArchipelagoKeptSolution = try Self.solution(five, Self.witnessActions(try Self.entry("ha-005")))
        let mixed: (kept: [ArchipelagoKeptSolution], dropped: Int) = ArchipelagoSolutions.reconcile(
            [sixKept, foreign], catalog: curriculum)
        #expect(mixed.kept == [sixKept] && mixed.dropped == 1)
        let both: (kept: [ArchipelagoKeptSolution], dropped: Int) = ArchipelagoSolutions.reconcile(
            [sixKept, fiveKept], catalog: curriculum)
        #expect(both.kept == [fiveKept, sixKept] && both.dropped == 0, "sorted by level id")
    }

    @Test func solutionsAboveSixtyFourActionsAreDropped() throws {
        let curriculum: ArchipelagoCurriculum = try Self.loaded.get()
        let one: Level = try Self.level("ha-001")
        #expect(KeptSolutions.maxActions == 64)
        // A set, 30 undo and redo pairs (free), a blocked commit (free), the second set and the solving commit:
        // 1 + 60 + 1 + 1 + 1 = 64 actions, all accepted, 2 moves.
        try Self.requireUnsolved(one, Self.settings([1, 0], [0, 0]))
        var head: [Action] = [.setMode(island: 0, index: 1, tick: 1)]
        var tick: Int = 2
        for _ in 0..<30 {
            head.append(.undo(tick: tick))
            head.append(.redo(tick: tick + 1))
            tick += 2
        }
        head.append(.commit(tick: tick))
        tick += 1
        var exact: [Action] = head
        exact.append(.setPhase(island: 0, step: 2, tick: tick))
        exact.append(.commit(tick: tick + 1))
        // The long one commits once more while blocked: 65 actions, the same 2 moves.
        var long: [Action] = head
        long.append(.commit(tick: tick))
        long.append(.setPhase(island: 0, step: 2, tick: tick + 1))
        long.append(.commit(tick: tick + 2))
        #expect(exact.count == 64 && long.count == 65)
        #expect(try Self.played(one, exact).state.status == .solved)
        let longPlay: Play = try Self.played(one, long)
        #expect(longPlay.state.status == .solved && longPlay.state.movesSpent == 2)
        let atLimit: ArchipelagoKeptSolution = ArchipelagoKeptSolution(level: "ha-001", actions: exact, moves: 2)
        let overLimit: ArchipelagoKeptSolution = ArchipelagoKeptSolution(level: "ha-001", actions: long, moves: 2)
        #expect(ArchipelagoSolutions.verifies(atLimit, level: one))
        #expect(!ArchipelagoSolutions.verifies(overLimit, level: one))
        let result: (kept: [ArchipelagoKeptSolution], dropped: Int) = ArchipelagoSolutions.reconcile(
            [overLimit], catalog: curriculum)
        #expect(result.kept.isEmpty && result.dropped == 1)
        let kept: (kept: [ArchipelagoKeptSolution], dropped: Int) = ArchipelagoSolutions.reconcile(
            [atLimit], catalog: curriculum)
        #expect(kept.kept == [atLimit] && kept.dropped == 0)
        // The trace never keeps a solution above the bound: 64 moves are impossible within a budget of 7, so the
        // bound is checked on stored solutions only.
        #expect(one.budget + 1 < KeptSolutions.maxActions)
    }

    @Test func wrongMovesUnknownLevelsRefusalsAndEmptySolutionsAreDropped() throws {
        let curriculum: ArchipelagoCurriculum = try Self.loaded.get()
        let one: ArchipelagoCurriculumEntry = try Self.entry("ha-001")
        let good: ArchipelagoKeptSolution = try Self.solution(one.level, Self.witnessActions(one))
        let miscounted: ArchipelagoKeptSolution = ArchipelagoKeptSolution(level: "ha-001", actions: good.actions,
                                                                          moves: good.moves + 1)
        let unknown: ArchipelagoKeptSolution = ArchipelagoKeptSolution(level: "ha-101", actions: good.actions,
                                                                       moves: good.moves)
        let empty: ArchipelagoKeptSolution = ArchipelagoKeptSolution(level: "ha-001", actions: [], moves: 0)
        // An action the play refuses (a tune of the fixed island 1) before an otherwise solving replay.
        var refusedActions: [Action] = [.tuneMode(island: 1, by: 1, tick: 1)]
        for action in good.actions { refusedActions.append(action.renumbered(tick: action.tick + 1)) }
        let refused: ArchipelagoKeptSolution = ArchipelagoKeptSolution(level: "ha-001", actions: refusedActions,
                                                                       moves: good.moves)
        // A replay that does not end solved (the commit left out).
        let unsolved: ArchipelagoKeptSolution = ArchipelagoKeptSolution(level: "ha-001",
                                                                        actions: Array(good.actions.dropLast()),
                                                                        moves: good.moves)
        let bad: [ArchipelagoKeptSolution] = [miscounted, empty, refused, unsolved]
        for solution in bad { #expect(!ArchipelagoSolutions.verifies(solution, level: one.level), "\(solution)") }
        // A solution of another level checked against ha-001 (a level id mismatch).
        let otherID: ArchipelagoKeptSolution = ArchipelagoKeptSolution(level: "ha-002", actions: good.actions,
                                                                       moves: good.moves)
        #expect(!ArchipelagoSolutions.verifies(otherID, level: one.level))
        let result: (kept: [ArchipelagoKeptSolution], dropped: Int) = ArchipelagoSolutions.reconcile(
            [miscounted, unknown, empty, refused, unsolved], catalog: curriculum)
        #expect(result.kept.isEmpty && result.dropped == 5)
        let clean: (kept: [ArchipelagoKeptSolution], dropped: Int) = ArchipelagoSolutions.reconcile(
            [good], catalog: curriculum)
        #expect(clean.kept == [good] && clean.dropped == 0)
        // A second solution of the same level is dropped (the first in list order stays).
        let twice: (kept: [ArchipelagoKeptSolution], dropped: Int) = ArchipelagoSolutions.reconcile(
            [good, good], catalog: curriculum)
        #expect(twice.kept == [good] && twice.dropped == 1)
    }

    @Test func everyCatalogWitnessIsAKeptSolution() throws {
        let curriculum: ArchipelagoCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        var kept: [ArchipelagoKeptSolution] = []
        var longest: Int = 0
        for entry in curriculum.entries {
            let actions: [Action] = Self.witnessActions(entry)
            let solution: ArchipelagoKeptSolution = try Self.solution(entry.level, actions)
            let moves: Int = actions.count - 1
            #expect(solution == ArchipelagoKeptSolution(level: entry.level.id, actions: Self.renumbered(actions),
                                                        moves: moves), "\(entry.level.id)")
            #expect(solution.actions.count <= entry.level.budget + 1, "\(entry.level.id)")
            #expect(ArchipelagoSolutions.verifies(solution, level: entry.level), "\(entry.level.id)")
            longest = max(longest, solution.actions.count)
            kept.append(solution)
        }
        print("PROBE witness-solutions count=\(kept.count) longest=\(longest)")
        #expect(kept.count == 100)
        #expect(longest <= 15, "an honest trace holds at most 14 moves and a commit in this catalog")
        let result: (kept: [ArchipelagoKeptSolution], dropped: Int) = ArchipelagoSolutions.reconcile(
            kept, catalog: curriculum)
        #expect(result.kept == kept && result.dropped == 0)
    }

    // MARK: - Coding (T-019)

    @Test func keptActionsEncodeAsTheActionsOwnJSON() throws {
        #expect(try Self.json(Action.tunePhase(island: 0, by: 1, tick: 1))
                == "{\"tunePhase\":{\"by\":1,\"island\":0,\"tick\":1}}")
        let one: Level = try Self.level("ha-001")
        let kept: ArchipelagoKeptSolution = try Self.solution(one, [
            .setPhase(island: 0, step: 2, tick: 4), .tuneMode(island: 0, by: 1, tick: 9), .commit(tick: 10),
        ])
        #expect(kept.actions.count == 3)
        let last: Action = try #require(kept.actions.last)
        #expect(try Self.json(last) == "{\"commit\":{\"tick\":3}}")
        var expected: String = "{\"actions\":["
        expected += "{\"setPhase\":{\"island\":0,\"step\":2,\"tick\":1}},"
        expected += "{\"tuneMode\":{\"by\":1,\"island\":0,\"tick\":2}},"
        expected += "{\"commit\":{\"tick\":3}}],\"level\":\"ha-001\",\"moves\":2}"
        #expect(try Self.json(kept) == expected)
        let decoded: ArchipelagoKeptSolution = try JSONDecoder().decode(ArchipelagoKeptSolution.self,
                                                                        from: Data(expected.utf8))
        #expect(decoded == kept)
        let others: [(Action, String)] = [
            (.tuneMode(island: 2, by: -1, tick: 3), "{\"tuneMode\":{\"by\":-1,\"island\":2,\"tick\":3}}"),
            (.setMode(island: 1, index: 2, tick: 4), "{\"setMode\":{\"index\":2,\"island\":1,\"tick\":4}}"),
            (.setPhase(island: 1, step: 3, tick: 2), "{\"setPhase\":{\"island\":1,\"step\":3,\"tick\":2}}"),
            (.undo(tick: 4), "{\"undo\":{\"tick\":4}}"),
            (.redo(tick: 5), "{\"redo\":{\"tick\":5}}"),
            (.restart(tick: 6), "{\"restart\":{\"tick\":6}}"),
        ]
        for (action, text) in others {
            #expect(try Self.json(action) == text, "\(action)")
            let back: Action = try JSONDecoder().decode(Action.self, from: Data(text.utf8))
            #expect(back == action, "\(text) decodes back")
        }
    }
}
