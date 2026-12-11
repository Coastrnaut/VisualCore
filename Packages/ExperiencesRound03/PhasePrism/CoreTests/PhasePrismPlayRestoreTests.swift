// PhasePrismPlayRestoreTests — feature R03-G08-08 T-R03G0808-008 (agent E) (FR-R03G0808-002; US1; clarifications
// "Stored outcome", "Valid setting", "Valid moves", Session 2026-12-11 Q1 and Q3; counterexamples 1, 2 and 4; research
// D3; contracts/persistence.md). Written before the code it proves (agent C's `restoreCheck(level:state:)`,
// `init?(level:restoring:)`, `PrismOutcome(canonicalText:)` and `PrismJudgement(canonicalText:)`).
// - The checked restore accepts the 12 play states of US1, each built here by really playing catalog witnesses and
//   the named step lists of Session Q3 (never a hand-written setting): fresh pp-001; pp-081 after its first 3
//   witness turns (a harmonic back, a chamber back, a chamber forward); pp-041 after its first witness turn (harmonic
//   forward); pp-002 after both witness turns (the second −1), not committed; pp-096 after 4 witness turns (8
//   chambers, 6 lanes, 8 layers); pp-001 out of moves (chamber 0 turned −1 five times: 1 → 0 → 3 → 2 → 1 → 0, 5 of 5,
//   open); pp-001's witness, one more chamber 0 +1, then a commit (`failedCommit beadDim:0,2,0,8/16`); pp-021 from its
//   start with chamber 1 turned −1, then a commit (`failedCommit trapLit:0,0,16/16`, the R03-G08-07 feedback pin);
//   pp-021's witness, then a commit (solved); all 100 solved (pp-100's witness and a commit); aided (pp-021 after its
//   witness turns, no commit: the ladder and the aided flag live in the session); settings changed (pp-001 after a
//   turn and a restart: the settings live in the save). Each outcome kind is asserted before the restore. A restored
//   play equals the stored state, refuses its next action at a tick ≤ the stored last tick as `staleTick` (an ended
//   play refuses everything as `levelEnded` first), refuses an undo and a redo right after the restore as
//   `nothingToUndo` and `nothingToRedo`, and goes on from there.
// - It refuses counterexample 1 (pp-002 `solved` at its start [1, 3]: `statusMismatch`), counterexample 2 (pp-041's
//   fixed chamber 0 at 3 instead of 2; its packet at harmonic 2, outside [1, 3]: `invalidPlay`), counterexample 4
//   (pp-061 at its solving target with 1 move; its witness needs 6: `invalidPlay`), pp-001 at phase 2 with 2 moves
//   (the parity rule: `invalidPlay`) while phase 2 with 1 and 3 moves is valid, a phase of 4 and of −1 (not reduced
//   modulo 4), a wrong phase or harmonic count, moves above the budget, negative moves, a negative tick, a last tick
//   below the moves, a failed check whose last tick equals the moves, another level's fingerprint (`invalidPlay`), and
//   every outcome a commit at that setting does not give (`statusMismatch`; `invalidPlay` is decided first). It
//   accepts phase 3.
// - The closed-form rule equals a breadth-first enumeration: on pp-001 … pp-004, pp-081 (its packet has 3 allowed
//   harmonics) and two synthetic levels built through the level decoder (one with an adjustable packet of allowed
//   [1, 2, 3] beside an adjustable and a fixed chamber; one with no adjustable variable at all, which the decoder
//   accepts), every (setting, moves) pair reachable by ±1 dial turns (`PhasePrismCrystal.stepped`) within the budget is
//   found; then for every setting of the full space and every moves 0 … budget, an open state with last tick = moves
//   and a committed state (the commit's own outcome) with last tick = moves + 1 are valid exactly when the pair was
//   reached. Prints `PROBE restore-enumeration <id> settings=<s> pairs=<p> reached=<r>`.
// - `PrismOutcome(canonicalText:)` and `PrismJudgement(canonicalText:)` invert `canonicalText` for every outcome of the
//   catalog's witnesses and contrasts (and `open`, `impossible`), and refuse near misses.
// Catalog facts used (read from Core/Resources/PhasePrismCurriculum.json on 2026-12-11 and re-checked by `checkFacts`
// before they are relied on): pp-001 one adjustable chamber at phase 1, one packet allowed [1], budget 5, witness
// [chamber.0 +1], target [2], contrast chamber.0 +1 `beadDim:0,2,0,8/16`; pp-002 chambers at [1, 3], budget 6,
// witness [chamber.0 +1] [chamber.1 −1], target [2, 2]; pp-003 and pp-004 one adjustable chamber at phase 1, budget 5;
// pp-021 chambers at [0, 1], budget 6, trap (2, 1), witness [chamber.0 +1] × 2 [chamber.1 +1], target [2, 2], one
// solution; pp-041 chambers at [2, 3, 2, 3] adjustable [no, yes, yes, no], one packet at 1 of [1, 3], budget 7, first
// witness turn harmonic.0 +1; pp-061 budget 8, a 6-turn witness to phases [1, 0, 3, 2, 2, 3], harmonics [1, 4];
// pp-081 budget 10, start phases [3, 0, 1, 1, 1, 0], harmonics [4, 3] (packet 0 allowed [1, 2, 4]), first witness
// turns harmonic.0 −1, chamber.0 −1, chamber.2 +1; pp-096 6 lanes, 8 layers, 8 chambers, start phases
// [2, 2, 3, 2, 0, 1, 1, 1], harmonics [1, 4], first witness turns harmonic.0 +1, chamber.0 +1 × 2, chamber.5 −1.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhasePrismCore

/// Catalog plays shared by the R03-G08-08 restore and solutions tests: the bundled curriculum, witness actions and
/// states built by really playing.
enum PrismCatalogPlays {
    typealias Action = PhasePrismAction
    typealias Play = PhasePrismPlay
    typealias State = PrismPlayState
    typealias Level = PhasePrismLevel

    enum Failure: Error, Sendable {
        case missing(String)
        case refused(String)
        case unexpected(String)
    }

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PrismCurriculum, PrismCurriculumError> = Result {
        () throws(PrismCurriculumError) in
        try PrismCurriculum.load()
    }

    /// The catalog entry `id`.
    static func entry(_ id: String) throws -> PrismCurriculumEntry {
        let curriculum: PrismCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw Failure.missing("level \(id)")
    }

    /// A phase turn of `chamber` by `direction` at `tick`.
    static func phase(_ chamber: Int, _ direction: Int, tick: Int) -> Action {
        .phase(chamber: chamber, direction: direction, tick: tick)
    }

    /// A harmonic turn of `packet` by `direction` at `tick`.
    static func harmonic(_ packet: Int, _ direction: Int, tick: Int) -> Action {
        .harmonic(packet: packet, direction: direction, tick: tick)
    }

    /// The play action of the turn `move` at `tick`.
    static func action(_ move: PrismMove, tick: Int) -> Action {
        switch move.variable {
        case .chamber(let chamber): return phase(chamber, move.direction, tick: tick)
        case .harmonic(let packet): return harmonic(packet, move.direction, tick: tick)
        }
    }

    /// The first `count` witness turns of `entry` (all when nil) as play actions, ticks from `firstTick` upwards.
    static func witnessTurns(_ entry: PrismCurriculumEntry, count: Int? = nil, firstTick: Int = 1) -> [Action] {
        let taken: Int = min(count ?? entry.moves.count, entry.moves.count)
        var actions: [Action] = []
        for index in 0..<taken { actions.append(action(entry.moves[index], tick: firstTick + index)) }
        return actions
    }

    /// Every witness turn of `entry`, ticks 1 … n, then the commit at tick n + 1.
    static func witnessSolve(_ entry: PrismCurriculumEntry) -> [Action] {
        var actions: [Action] = witnessTurns(entry)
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

    /// The setting of `phases` and `harmonics` (written as given).
    static func setting(_ phases: [Int], _ harmonics: [Int]) -> PrismSetting {
        PrismSetting(phases: phases, harmonics: harmonics)
    }

    /// A state of `level` at the given values (written as given, for the refused and range cases).
    static func state(_ level: Level, _ phases: [Int], _ harmonics: [Int], moves: Int, tick: Int,
                      outcome: PrismOutcome) -> State {
        State(levelFingerprint: level.fingerprint, setting: setting(phases, harmonics), moves: moves, lastTick: tick,
              outcome: outcome)
    }

    /// A state of `level` at `setting` (written as given).
    static func state(_ level: Level, setting: PrismSetting, moves: Int, tick: Int, outcome: PrismOutcome) -> State {
        State(levelFingerprint: level.fingerprint, setting: setting, moves: moves, lastTick: tick, outcome: outcome)
    }

    /// The outcome a commit at `setting` gives on `level` (the play's commit rule written out).
    static func committed(_ level: Level, _ setting: PrismSetting) -> PrismOutcome {
        let judgement: PrismJudgement = PhasePrismCrystal.judge(level, setting)
        switch judgement {
        case .solved: return .solved
        case .impossible: return .impossible
        case .beadDim, .trapLit: return .failedCommit(judgement)
        }
    }

    /// Whether `outcome` is a failed commit on a dim bead.
    static func isBeadDim(_ outcome: PrismOutcome) -> Bool {
        if case .failedCommit(.beadDim) = outcome { return true }
        return false
    }

    /// Whether `outcome` is a failed commit on a lit trap.
    static func isTrapLit(_ outcome: PrismOutcome) -> Bool {
        if case .failedCommit(.trapLit) = outcome { return true }
        return false
    }
}

@Suite struct PhasePrismPlayRestoreTests {
    typealias Action = PhasePrismAction
    typealias Play = PhasePrismPlay
    typealias State = PrismPlayState
    typealias Level = PhasePrismLevel
    typealias Plays = PrismCatalogPlays
    typealias Outcome = Result<PrismPlayState, PrismRejection>

    /// One named play state of the 12 and its level.
    struct NamedPlay: Sendable {
        let name: String
        let level: Level
        let state: State
    }

    /// One (setting, moves) pair of the enumeration.
    struct Pair: Hashable, Sendable {
        let setting: PrismSetting
        let moves: Int
    }

    /// The refusal of `reason` with its cue.
    static func refusal(_ reason: PrismRejectReason) -> Outcome {
        .failure(PrismRejection(reason: reason))
    }

    /// pp-001's catalog contrast: packet 0's bead under layer 2 on lane 0 at 8 of 16.
    static let beadDim8: PrismJudgement = .beadDim(packet: 0, layer: 2, lane: 0, numerator: 8, denominator: 16)

    /// pp-021's lit trap of the R03-G08-07 feedback pin: trap 0 lit by packet 0 at 16 of 16.
    static let trapLit16: PrismJudgement = .trapLit(trap: 0, packet: 0, numerator: 16, denominator: 16)

    /// The adjustable flags of `level`'s chambers in order.
    static func adjustable(_ level: Level) -> [Bool] {
        var flags: [Bool] = []
        for chamber in level.chambers { flags.append(chamber.adjustable) }
        return flags
    }

    /// The catalog move of `variable` by `direction`.
    static func move(_ variable: PrismVariable, _ direction: Int) -> PrismMove {
        PrismMove(variable: variable, direction: direction)
    }

    /// Checks the catalog facts the tests rely on (file header).
    static func checkFacts() throws {
        let one: PrismCurriculumEntry = try Plays.entry("pp-001")
        #expect(one.level.budget == 5 && one.level.chambers.count == 1 && one.level.packets.count == 1)
        #expect(one.level.startSetting == Plays.setting([1], [1]) && Self.adjustable(one.level) == [true])
        #expect(one.level.packets[0].allowed == [1])
        #expect(one.moves == [Self.move(.chamber(0), 1)], "pp-001's witness is one forward turn")
        #expect(one.target == Plays.setting([2], [1]))
        #expect(one.contrast?.move == Self.move(.chamber(0), 1) && one.contrast?.reason == Self.beadDim8)
        let two: PrismCurriculumEntry = try Plays.entry("pp-002")
        #expect(two.level.budget == 6 && two.level.startSetting == Plays.setting([1, 3], [1]))
        #expect(two.moves == [Self.move(.chamber(0), 1), Self.move(.chamber(1), -1)], "pp-002's witness")
        let twentyOne: PrismCurriculumEntry = try Plays.entry("pp-021")
        #expect(twentyOne.level.budget == 6 && twentyOne.level.startSetting == Plays.setting([0, 1], [1]))
        #expect(twentyOne.level.traps == [PrismFacet(layer: 2, lane: 1)] && twentyOne.solutionCount == 1)
        let witness21: [PrismMove] = [
            Self.move(.chamber(0), 1), Self.move(.chamber(0), 1), Self.move(.chamber(1), 1),
        ]
        #expect(twentyOne.moves == witness21, "pp-021's witness")
        let fortyOne: PrismCurriculumEntry = try Plays.entry("pp-041")
        #expect(fortyOne.level.budget == 7 && Self.adjustable(fortyOne.level) == [false, true, true, false])
        #expect(fortyOne.level.startSetting == Plays.setting([2, 3, 2, 3], [1]))
        #expect(fortyOne.level.packets.count == 1 && fortyOne.level.packets[0].allowed == [1, 3])
        #expect(fortyOne.moves.first == Self.move(.harmonic(packet: 0), 1), "pp-041's first turn")
        let sixtyOne: PrismCurriculumEntry = try Plays.entry("pp-061")
        #expect(sixtyOne.level.budget == 8 && sixtyOne.moves.count == 6)
        #expect(sixtyOne.target == Plays.setting([1, 0, 3, 2, 2, 3], [1, 4]))
        let eightyOne: PrismCurriculumEntry = try Plays.entry("pp-081")
        #expect(eightyOne.level.budget == 10 && eightyOne.level.packets[0].allowed == [1, 2, 4])
        #expect(eightyOne.level.startSetting == Plays.setting([3, 0, 1, 1, 1, 0], [4, 3]))
        let first81: [PrismMove] = [
            Self.move(.harmonic(packet: 0), -1), Self.move(.chamber(0), -1), Self.move(.chamber(2), 1),
        ]
        #expect(Array(eightyOne.moves.prefix(3)) == first81, "pp-081's first three turns")
        let ninetySix: PrismCurriculumEntry = try Plays.entry("pp-096")
        let level96: Level = ninetySix.level
        #expect(level96.lanes == 6 && level96.layers == 8 && level96.chambers.count == 8)
        #expect(level96.startSetting == Plays.setting([2, 2, 3, 2, 0, 1, 1, 1], [1, 4]))
        let first96: [PrismMove] = [
            Self.move(.harmonic(packet: 0), 1), Self.move(.chamber(0), 1), Self.move(.chamber(0), 1),
            Self.move(.chamber(5), -1),
        ]
        #expect(Array(ninetySix.moves.prefix(4)) == first96, "pp-096's first four turns")
        #expect(try Plays.entry("pp-100").moves.count == 7)
    }

    /// The 12 play states of US1 (file header), each built by playing.
    static func namedPlays() throws -> [NamedPlay] {
        try checkFacts()
        let one: PrismCurriculumEntry = try Plays.entry("pp-001")
        let two: PrismCurriculumEntry = try Plays.entry("pp-002")
        let twentyOne: PrismCurriculumEntry = try Plays.entry("pp-021")
        let fortyOne: PrismCurriculumEntry = try Plays.entry("pp-041")
        let eightyOne: PrismCurriculumEntry = try Plays.entry("pp-081")
        let ninetySix: PrismCurriculumEntry = try Plays.entry("pp-096")
        let last: PrismCurriculumEntry = try Plays.entry("pp-100")
        // pp-001 out of moves: chamber 0 turned −1 five times.
        var outActions: [Action] = []
        for tick in 1...5 { outActions.append(Plays.phase(0, -1, tick: tick)) }
        // pp-001 bead dim: the witness, one more chamber 0 +1, then a commit.
        var dimActions: [Action] = Plays.witnessTurns(one)
        dimActions.append(Plays.phase(0, 1, tick: dimActions.count + 1))
        dimActions.append(.commit(tick: dimActions.count + 1))
        // pp-021 trap lit: chamber 1 turned −1 from the start, then a commit.
        let trapActions: [Action] = [Plays.phase(1, -1, tick: 1), .commit(tick: 2)]
        // pp-001 settings changed: the witness turn, then a restart.
        let restarted: [Action] = [Plays.action(one.moves[0], tick: 1), .restart(tick: 2)]
        var plays: [NamedPlay] = []
        plays.append(NamedPlay(name: "fresh", level: one.level, state: Play(level: one.level).state))
        plays.append(NamedPlay(name: "mid-pp-081", level: eightyOne.level,
                               state: try Plays.played(eightyOne.level,
                                                       Plays.witnessTurns(eightyOne, count: 3)).state))
        plays.append(NamedPlay(name: "harmonic-turn", level: fortyOne.level,
                               state: try Plays.played(fortyOne.level,
                                                       Plays.witnessTurns(fortyOne, count: 1)).state))
        plays.append(NamedPlay(name: "backward-turn", level: two.level,
                               state: try Plays.played(two.level, Plays.witnessTurns(two)).state))
        plays.append(NamedPlay(name: "largest-pp-096", level: ninetySix.level,
                               state: try Plays.played(ninetySix.level,
                                                       Plays.witnessTurns(ninetySix, count: 4)).state))
        plays.append(NamedPlay(name: "out-of-moves", level: one.level,
                               state: try Plays.played(one.level, outActions).state))
        plays.append(NamedPlay(name: "bead-dim", level: one.level,
                               state: try Plays.played(one.level, dimActions).state))
        plays.append(NamedPlay(name: "trap-lit", level: twentyOne.level,
                               state: try Plays.played(twentyOne.level, trapActions).state))
        plays.append(NamedPlay(name: "solved", level: twentyOne.level,
                               state: try Plays.played(twentyOne.level, Plays.witnessSolve(twentyOne)).state))
        plays.append(NamedPlay(name: "all-100", level: last.level,
                               state: try Plays.played(last.level, Plays.witnessSolve(last)).state))
        plays.append(NamedPlay(name: "aided", level: twentyOne.level,
                               state: try Plays.played(twentyOne.level, Plays.witnessTurns(twentyOne)).state))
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

    @Test func theTwelveStatesHoldWhatTheirNamesSay() throws {
        let plays: [NamedPlay] = try Self.namedPlays()
        #expect(plays.count == 12)
        // Each outcome kind first.
        let dim: NamedPlay = try Self.named("bead-dim", in: plays)
        #expect(Plays.isBeadDim(dim.state.outcome), "bead-dim is a failed commit on a dim bead")
        #expect(dim.state.outcome == .failedCommit(Self.beadDim8))
        #expect(dim.state.outcome.canonicalText == "failedCommit beadDim:0,2,0,8/16")
        let trap: NamedPlay = try Self.named("trap-lit", in: plays)
        #expect(Plays.isTrapLit(trap.state.outcome), "trap-lit is a failed commit on a lit trap")
        print("PROBE restore-trap-lit \(trap.level.id) \(trap.state.outcome.canonicalText)")
        #expect(trap.state.outcome == .failedCommit(Self.trapLit16))
        for name in ["solved", "all-100"] {
            #expect(try Self.named(name, in: plays).state.outcome == .solved, "\(name) is solved")
        }
        let openNames: [String] = [
            "fresh", "mid-pp-081", "harmonic-turn", "backward-turn", "largest-pp-096", "out-of-moves", "aided",
            "settings-changed",
        ]
        for name in openNames {
            #expect(try Self.named(name, in: plays).state.outcome == .open, "\(name) is open")
        }
        // Then the values.
        let fresh: NamedPlay = try Self.named("fresh", in: plays)
        #expect(fresh.state.moves == 0 && fresh.state.lastTick == 0 && fresh.state.setting == fresh.level.startSetting)
        let mid: NamedPlay = try Self.named("mid-pp-081", in: plays)
        #expect(mid.state.setting == Plays.setting([2, 0, 2, 1, 1, 0], [2, 3]))
        #expect(mid.state.moves == 3 && mid.state.lastTick == 3)
        let turned: NamedPlay = try Self.named("harmonic-turn", in: plays)
        #expect(turned.state.setting == Plays.setting([2, 3, 2, 3], [3]) && turned.state.moves == 1)
        let backward: NamedPlay = try Self.named("backward-turn", in: plays)
        #expect(backward.state.setting == Plays.setting([2, 2], [1]) && backward.state.moves == 2)
        let largest: NamedPlay = try Self.named("largest-pp-096", in: plays)
        #expect(largest.state.setting == Plays.setting([0, 2, 3, 2, 0, 0, 1, 1], [2, 4]))
        #expect(largest.state.moves == 4)
        let out: NamedPlay = try Self.named("out-of-moves", in: plays)
        #expect(out.state.setting == Plays.setting([0], [1]) && out.state.moves == out.level.budget)
        let oneTarget: PrismSetting = try Plays.entry("pp-001").target
        #expect(out.state.setting != oneTarget, "out of moves, not at the target")
        #expect(dim.state.setting == Plays.setting([3], [1]) && dim.state.moves == 2 && dim.state.lastTick == 3)
        #expect(trap.state.setting == Plays.setting([0, 0], [1]) && trap.state.moves == 1)
        #expect(trap.state.lastTick == 2)
        let solved: NamedPlay = try Self.named("solved", in: plays)
        #expect(solved.state.setting == Plays.setting([2, 2], [1]) && solved.state.moves == 3)
        let all: NamedPlay = try Self.named("all-100", in: plays)
        #expect(all.level.id == "pp-100" && all.state.moves == 7)
        let aided: NamedPlay = try Self.named("aided", in: plays)
        #expect(aided.state.setting == solved.state.setting && aided.state.moves == 3)
        #expect(PhasePrismCrystal.judge(aided.level, aided.state.setting) == .solved, "at the answer, not committed")
        let settings: NamedPlay = try Self.named("settings-changed", in: plays)
        #expect(settings.state.moves == 0 && settings.state.lastTick == 2)
        #expect(settings.state.setting == settings.level.startSetting)
        // Every committed outcome is exactly what the commit rule gives at that setting.
        for named in plays where named.state.outcome != .open {
            #expect(Plays.committed(named.level, named.state.setting) == named.state.outcome, "\(named.name)")
        }
    }

    @Test func restoreAcceptsTheTwelvePlayStates() throws {
        let plays: [NamedPlay] = try Self.namedPlays()
        for named in plays {
            #expect(Play.restoreCheck(level: named.level, state: named.state) == .valid, "\(named.name) is valid")
            let restored: Play? = Play(level: named.level, restoring: named.state)
            #expect(restored != nil, "\(named.name) restores")
            guard var play = restored else { continue }
            #expect(play.state == named.state, "\(named.name) restores the same state")
            #expect(play.state.fingerprint == named.state.fingerprint, "\(named.name) fingerprint")
            #expect(play.state.lastTick == named.state.lastTick, "\(named.name) last tick")
            #expect(play.level == named.level, "\(named.name) level")
            // The outcome text round-trips through the parser the save uses.
            let text: String = named.state.outcome.canonicalText
            #expect(PrismOutcome(canonicalText: text) == named.state.outcome, "\(named.name) \(text)")
            let tick: Int = named.state.lastTick
            if named.state.outcome.hasEnded {
                // An ended play refuses everything as levelEnded, before the tick is looked at.
                let endedUndo: Outcome = play.apply(.undo(tick: tick + 1))
                #expect(endedUndo == Self.refusal(.levelEnded), "\(named.name) undo")
                let endedCommit: Outcome = play.apply(.commit(tick: tick + 1))
                #expect(endedCommit == Self.refusal(.levelEnded), "\(named.name) commit")
            } else {
                // The next action at a tick at or below the stored last tick is stale.
                let staleCommit: Outcome = play.apply(.commit(tick: tick))
                #expect(staleCommit == Self.refusal(.staleTick), "\(named.name) stale commit")
                let staleRestart: Outcome = play.apply(.restart(tick: tick))
                #expect(staleRestart == Self.refusal(.staleTick), "\(named.name) stale restart")
                if tick > 0 {
                    let below: Outcome = play.apply(.undo(tick: tick - 1))
                    #expect(below == Self.refusal(.staleTick), "\(named.name) stale undo")
                }
                // The undo and redo lists start empty after a restore.
                let undo: Outcome = play.apply(.undo(tick: tick + 1))
                #expect(undo == Self.refusal(.nothingToUndo), "\(named.name) undo right after a restore")
                let redo: Outcome = play.apply(.redo(tick: tick + 1))
                #expect(redo == Self.refusal(.nothingToRedo), "\(named.name) redo right after a restore")
            }
            #expect(play.state == named.state, "\(named.name) unchanged by the refused actions")
        }
    }

    @Test func restoredPlaysGoOn() throws {
        let plays: [NamedPlay] = try Self.namedPlays()
        // pp-001 after its failed check: a turn back returns to open and the commit then solves.
        let dim: NamedPlay = try Self.named("bead-dim", in: plays)
        var dimPlay: Play = try #require(Play(level: dim.level, restoring: dim.state))
        let back: Outcome = dimPlay.apply(Plays.phase(0, -1, tick: 4))
        #expect((try? back.get())?.outcome == .open && dimPlay.state.moves == 3)
        // The turn is undoable: the history after a restore holds the steps made since.
        let undo: Outcome = dimPlay.apply(.undo(tick: 5))
        #expect((try? undo.get())?.setting == dim.state.setting && dimPlay.state.moves == 2)
        let redo: Outcome = dimPlay.apply(.redo(tick: 6))
        #expect((try? redo.get())?.setting == Plays.setting([2], [1]))
        let win: Outcome = dimPlay.apply(.commit(tick: 7))
        #expect((try? win.get())?.outcome == .solved && dimPlay.state.moves == 3)
        // Out of moves: a turn is refused for the budget, a restart is accepted.
        let out: NamedPlay = try Self.named("out-of-moves", in: plays)
        var outPlay: Play = try #require(Play(level: out.level, restoring: out.state))
        let spent: Outcome = outPlay.apply(Plays.phase(0, 1, tick: 6))
        #expect(spent == Self.refusal(.budgetExhausted))
        let restart: Outcome = outPlay.apply(.restart(tick: 7))
        #expect((try? restart.get())?.moves == 0 && outPlay.state.setting == out.level.startSetting)
        // The trap-lit play goes on: the witness from the restored setting (chamber 1 back up, then the witness).
        let trap: NamedPlay = try Self.named("trap-lit", in: plays)
        var trapPlay: Play = try #require(Play(level: trap.level, restoring: trap.state))
        let goOn: [Action] = [
            Plays.phase(1, 1, tick: 3), Plays.phase(0, 1, tick: 4), Plays.phase(0, 1, tick: 5),
            Plays.phase(1, 1, tick: 6), .commit(tick: 7),
        ]
        try Plays.apply(goOn, to: &trapPlay)
        #expect(trapPlay.state.outcome == .solved && trapPlay.state.moves == 5)
        // A restored play is pure: restoring the same state twice gives equal plays.
        for named in plays {
            #expect(Play(level: named.level, restoring: named.state) == Play(level: named.level,
                                                                             restoring: named.state))
        }
    }

    // MARK: - Refusals

    /// A state of `level` at `phases` and `harmonics` with `moves`, last tick `tick` and `outcome` (written as given).
    static func s(_ level: Level, _ phases: [Int], _ harmonics: [Int], _ moves: Int, _ tick: Int,
                  _ outcome: PrismOutcome) -> State {
        Plays.state(level, phases, harmonics, moves: moves, tick: tick, outcome: outcome)
    }

    @Test func counterexamplesAreRefused() throws {
        try Self.checkFacts()
        // Counterexample 1: pp-002 claimed solved at its start setting.
        let two: Level = try Plays.entry("pp-002").level
        let claimed: State = Plays.state(two, [1, 3], [1], moves: 0, tick: 1, outcome: .solved)
        #expect(Play.restoreCheck(level: two, state: claimed) == .statusMismatch)
        #expect(Play(level: two, restoring: claimed) == nil)
        // Counterexample 2: pp-041's fixed chamber 0 turned to 3; its packet at harmonic 2.
        let fortyOne: Level = try Plays.entry("pp-041").level
        let fixedTurned: State = Plays.state(fortyOne, [3, 3, 2, 3], [1], moves: 1, tick: 1, outcome: .open)
        #expect(Play.restoreCheck(level: fortyOne, state: fixedTurned) == .invalidPlay)
        #expect(Play(level: fortyOne, restoring: fixedTurned) == nil)
        let offList: State = Plays.state(fortyOne, [2, 3, 2, 3], [2], moves: 1, tick: 1, outcome: .open)
        #expect(Play.restoreCheck(level: fortyOne, state: offList) == .invalidPlay)
        #expect(Play(level: fortyOne, restoring: offList) == nil)
        let onList: State = Plays.state(fortyOne, [2, 3, 2, 3], [3], moves: 1, tick: 1, outcome: .open)
        #expect(Play.restoreCheck(level: fortyOne, state: onList) == .valid, "harmonic 3 is on the list")
        // Counterexample 4: pp-061 at its solving target with 1 move (its witness needs 6).
        let sixtyOne: PrismCurriculumEntry = try Plays.entry("pp-061")
        let target: PrismSetting = sixtyOne.target
        let early: State = Plays.state(sixtyOne.level, setting: target, moves: 1, tick: 1, outcome: .open)
        #expect(Play.restoreCheck(level: sixtyOne.level, state: early) == .invalidPlay)
        let earlySolved: State = Plays.state(sixtyOne.level, setting: target, moves: 1, tick: 2, outcome: .solved)
        #expect(Play.restoreCheck(level: sixtyOne.level, state: earlySolved) == .invalidPlay)
        #expect(Play(level: sixtyOne.level, restoring: earlySolved) == nil)
        let honest: State = Plays.state(sixtyOne.level, setting: target, moves: 6, tick: 7, outcome: .solved)
        #expect(Play.restoreCheck(level: sixtyOne.level, state: honest) == .valid, "the witness's own state")
    }

    @Test func pp001RangesParityAndTicks() throws {
        let level: Level = try Plays.entry("pp-001").level
        let other: Level = try Plays.entry("pp-003").level
        typealias Case = (name: String, state: State, expected: PlayRestoreCheck)
        let dim: PrismOutcome = .failedCommit(Self.beadDim8)
        var cases: [Case] = []
        // Parity: phase 2 is 1 turn from the start; 1 and 3 moves reach it, 2 do not.
        cases.append(("phase 2, 1 move", Self.s(level, [2], [1], 1, 1, .open), .valid))
        cases.append(("phase 2, 2 moves", Self.s(level, [2], [1], 2, 2, .open), .invalidPlay))
        cases.append(("phase 2, 3 moves", Self.s(level, [2], [1], 3, 3, .open), .valid))
        cases.append(("phase 2, 0 moves", Self.s(level, [2], [1], 0, 0, .open), .invalidPlay))
        cases.append(("phase 3, 2 moves", Self.s(level, [3], [1], 2, 2, .open), .valid))
        cases.append(("phase 0, 1 move", Self.s(level, [0], [1], 1, 1, .open), .valid))
        cases.append(("phase 0, 5 moves", Self.s(level, [0], [1], 5, 5, .open), .valid))
        cases.append(("start, 4 moves", Self.s(level, [1], [1], 4, 9, .open), .valid))
        // Phases are not reduced modulo 4.
        cases.append(("phase 4", Self.s(level, [4], [1], 1, 1, .open), .invalidPlay))
        cases.append(("phase -1", Self.s(level, [-1], [1], 2, 2, .open), .invalidPlay))
        cases.append(("phase 5", Self.s(level, [5], [1], 0, 0, .open), .invalidPlay))
        // Counts.
        cases.append(("two phases", Self.s(level, [2, 0], [1], 1, 1, .open), .invalidPlay))
        cases.append(("no phase", Self.s(level, [], [1], 1, 1, .open), .invalidPlay))
        cases.append(("two harmonics", Self.s(level, [2], [1, 1], 1, 1, .open), .invalidPlay))
        cases.append(("no harmonic", Self.s(level, [2], [], 1, 1, .open), .invalidPlay))
        cases.append(("harmonic 2", Self.s(level, [2], [2], 1, 1, .open), .invalidPlay))
        // Moves and ticks.
        cases.append(("moves 7 > budget 5", Self.s(level, [2], [1], 7, 7, .open), .invalidPlay))
        cases.append(("moves 6 > budget 5", Self.s(level, [1], [1], 6, 6, .open), .invalidPlay))
        cases.append(("negative moves", Self.s(level, [1], [1], -2, 0, .open), .invalidPlay))
        cases.append(("negative tick", Self.s(level, [1], [1], 0, -1, .open), .invalidPlay))
        cases.append(("tick below moves", Self.s(level, [2], [1], 1, 0, .open), .invalidPlay))
        cases.append(("tick 2 below 3 moves", Self.s(level, [2], [1], 3, 2, .open), .invalidPlay))
        // A committed outcome needs a tick after its moves.
        cases.append(("failed check, tick = moves", Self.s(level, [3], [1], 2, 2, dim), .invalidPlay))
        cases.append(("failed check, tick = moves + 1", Self.s(level, [3], [1], 2, 3, dim), .valid))
        cases.append(("solved, tick = moves", Self.s(level, [2], [1], 1, 1, .solved), .invalidPlay))
        cases.append(("solved, tick = moves + 1", Self.s(level, [2], [1], 1, 2, .solved), .valid))
        cases.append(("solved at 0 moves", Self.s(level, [2], [1], 0, 1, .solved), .invalidPlay))
        // Outcomes the commit rule does not give (the ranges pass).
        cases.append(("dim claimed at the answer", Self.s(level, [2], [1], 1, 2, dim),
                      .statusMismatch))
        cases.append(("solved claimed at phase 3", Self.s(level, [3], [1], 2, 3, .solved),
                      .statusMismatch))
        cases.append(("impossible claimed", Self.s(level, [2], [1], 1, 2, .impossible),
                      .statusMismatch))
        let wrongDim: PrismOutcome = .failedCommit(.beadDim(packet: 0, layer: 2, lane: 0, numerator: 4,
                                                            denominator: 16))
        cases.append(("another dim", Self.s(level, [3], [1], 2, 3, wrongDim), .statusMismatch))
        let trapClaim: PrismOutcome = .failedCommit(.trapLit(trap: 0, packet: 0, numerator: 8, denominator: 16))
        cases.append(("a trap that does not exist", Self.s(level, [3], [1], 2, 3, trapClaim),
                      .statusMismatch))
        cases.append(("failed check claiming solved", Self.s(level, [3], [1], 2, 3, .failedCommit(.solved)),
                      .statusMismatch))
        // invalidPlay is decided before the outcome.
        cases.append(("parity and a wrong outcome", Self.s(level, [2], [1], 2, 3, .impossible),
                      .invalidPlay))
        // Another level's fingerprint (pp-003 has the same shape and start).
        cases.append(("pp-003's fingerprint", Self.s(other, [2], [1], 1, 1, .open), .invalidPlay))
        cases.append(("empty fingerprint",
                      State(levelFingerprint: "", setting: Plays.setting([2], [1]), moves: 1, lastTick: 1,
                            outcome: .open),
                      .invalidPlay))
        for item in cases {
            let check: PlayRestoreCheck = Play.restoreCheck(level: level, state: item.state)
            #expect(check == item.expected, "\(item.name): \(check)")
            let restored: Play? = Play(level: level, restoring: item.state)
            #expect((restored != nil) == (item.expected == .valid), "\(item.name): restoring")
            if let restored {
                #expect(restored.state == item.state, "\(item.name): kept exactly")
            }
        }
        // pp-003's own state is valid on pp-003.
        #expect(Play.restoreCheck(level: other, state: Self.s(other, [0], [1], 1, 1, .open)) == .valid)
    }

    // MARK: - The closed form equals a breadth-first enumeration

    /// Every (setting, moves) pair a play reaches by ±1 turns of adjustable dials within the budget.
    static func reachable(_ level: Level) -> Set<Pair> {
        let variables: [PrismVariable] = PhasePrismCrystal.variables(level)
        let start: Pair = Pair(setting: level.startSetting, moves: 0)
        var seen: Set<Pair> = [start]
        var frontier: [Pair] = [start]
        while !frontier.isEmpty {
            var next: [Pair] = []
            for pair in frontier where pair.moves < level.budget {
                for variable in variables {
                    for direction in [1, -1] {
                        guard let setting = PhasePrismCrystal.stepped(level, pair.setting, variable: variable,
                                                                      direction: direction) else {
                            Issue.record("\(level.id): \(variable) \(direction) refused by stepped")
                            continue
                        }
                        let reached: Pair = Pair(setting: setting, moves: pair.moves + 1)
                        if seen.insert(reached).inserted { next.append(reached) }
                    }
                }
            }
            frontier = next
        }
        return seen
    }

    /// Every setting of `level`: each adjustable chamber over 0 … 3 and each adjustable packet over its allowed list,
    /// fixed dials at their start.
    static func allSettings(_ level: Level) -> [PrismSetting] {
        let variables: [PrismVariable] = PhasePrismCrystal.variables(level)
        var sizes: [Int] = []
        for variable in variables { sizes.append(PhasePrismCrystal.domain(level, variable).count) }
        var values: [Int] = Array(repeating: 0, count: variables.count)
        var result: [PrismSetting] = []
        while true {
            if let setting = PhasePrismCrystal.setting(level, values: values) {
                result.append(setting)
            } else {
                Issue.record("\(level.id): no setting for \(values)")
            }
            var position: Int = 0
            while position < values.count {
                values[position] += 1
                if values[position] < sizes[position] { break }
                values[position] = 0
                position += 1
            }
            if position == values.count { break }
        }
        return result
    }

    /// Compares the closed-form check with the enumeration on `level`; returns (settings, pairs, reached).
    static func compareWithEnumeration(_ level: Level) -> (settings: Int, pairs: Int, reached: Int) {
        let reached: Set<Pair> = reachable(level)
        let settings: [PrismSetting] = allSettings(level)
        #expect(settings.count == level.settingCount, "\(level.id): the full space")
        var mismatches: [String] = []
        var pairs: Int = 0
        var reachedPairs: Int = 0
        for setting in settings {
            let committed: PrismOutcome = PrismCatalogPlays.committed(level, setting)
            for moves in 0...level.budget {
                pairs += 1
                let expected: Bool = reached.contains(Pair(setting: setting, moves: moves))
                if expected { reachedPairs += 1 }
                let open: State = PrismCatalogPlays.state(level, setting: setting, moves: moves, tick: moves,
                                                          outcome: .open)
                let openValid: Bool = Play.restoreCheck(level: level, state: open) == .valid
                if openValid != expected && mismatches.count < 10 {
                    mismatches.append("open \(setting.canonicalLine) moves \(moves): expected \(expected)")
                }
                let done: State = PrismCatalogPlays.state(level, setting: setting, moves: moves, tick: moves + 1,
                                                          outcome: committed)
                let doneValid: Bool = Play.restoreCheck(level: level, state: done) == .valid
                if doneValid != expected && mismatches.count < 10 {
                    mismatches.append("\(committed.canonicalText) \(setting.canonicalLine) moves \(moves): "
                                      + "expected \(expected)")
                }
            }
        }
        #expect(mismatches.isEmpty, "\(level.id): \(mismatches)")
        #expect(reachedPairs == reached.count, "\(level.id): every reached pair lies in the full space")
        return (settings: settings.count, pairs: pairs, reached: reachedPairs)
    }

    /// The synthetic level with an adjustable packet of allowed [1, 2, 3] beside an adjustable chamber and a fixed
    /// one, built and then read back through the level decoder.
    static func tripleLevel() throws -> Level {
        let built: Level = try Level(
            id: "r03-g08-08-triple", lanes: 2, layers: 2,
            chambers: [PrismChamber(lane: 0, layer: 1, arm: 1, phase: 3, adjustable: true),
                       PrismChamber(lane: 0, layer: 2, arm: 2, phase: 1, adjustable: false)],
            packets: [PrismPacket(source: 0, harmonic: 2, allowed: [1, 2, 3], beads: [PrismFacet(layer: 2, lane: 1)])],
            traps: [], budget: 8)
        let decoded: Level = try Level.decode(built.canonicalData())
        #expect(decoded == built)
        return decoded
    }

    /// The synthetic level with no adjustable chamber and no adjustable packet, built and then read back through the
    /// level decoder (the decoder accepts it: only a certified-impossible level must turn).
    static func stillLevel() throws -> Level {
        let built: Level = try Level(
            id: "r03-g08-08-still", lanes: 2, layers: 1,
            chambers: [PrismChamber(lane: 0, layer: 1, arm: 0, phase: 2, adjustable: false)],
            packets: [PrismPacket(source: 1, harmonic: 2, allowed: [2], beads: [PrismFacet(layer: 1, lane: 0)])],
            traps: [], budget: 5)
        let decoded: Level = try Level.decode(built.canonicalData())
        #expect(decoded == built)
        return decoded
    }

    @Test func closedFormEqualsEnumeration() throws {
        var levels: [Level] = []
        for id in ["pp-001", "pp-002", "pp-003", "pp-004", "pp-081"] { levels.append(try Plays.entry(id).level) }
        let triple: Level = try Self.tripleLevel()
        let still: Level = try Self.stillLevel()
        #expect(PhasePrismCrystal.variables(triple).count == 2 && triple.settingCount == 12)
        #expect(PhasePrismCrystal.variables(still).isEmpty && still.settingCount == 1)
        levels.append(triple)
        levels.append(still)
        for level in levels {
            #expect(level.settingCount * (level.budget + 1) <= 20_000, "\(level.id) is small enough")
            let counts: (settings: Int, pairs: Int, reached: Int) = Self.compareWithEnumeration(level)
            print("PROBE restore-enumeration \(level.id) settings=\(counts.settings) pairs=\(counts.pairs) "
                  + "reached=\(counts.reached)")
        }
        // The level with nothing to turn holds only its start at 0 moves.
        let stillReached: Set<Pair> = Self.reachable(still)
        #expect(stillReached == [Pair(setting: still.startSetting, moves: 0)])
        let spent: State = Plays.state(still, setting: still.startSetting, moves: 1, tick: 1, outcome: .open)
        #expect(Play.restoreCheck(level: still, state: spent) == .invalidPlay)
        // The ring of 3 absorbs an odd excess: the start at 3 moves (three turns of the packet) is reachable, the
        // start at 1 move is not; one packet turn away at 2 moves (two turns the other way) is reachable.
        let tripleReached: Set<Pair> = Self.reachable(triple)
        #expect(tripleReached.contains(Pair(setting: triple.startSetting, moves: 3)))
        #expect(!tripleReached.contains(Pair(setting: triple.startSetting, moves: 1)))
        #expect(tripleReached.contains(Pair(setting: Plays.setting([3, 1], [3]), moves: 2)))
        let threeTurns: State = Plays.state(triple, setting: triple.startSetting, moves: 3, tick: 3, outcome: .open)
        #expect(Play.restoreCheck(level: triple, state: threeTurns) == .valid)
        let oneTurn: State = Plays.state(triple, setting: triple.startSetting, moves: 1, tick: 1, outcome: .open)
        #expect(Play.restoreCheck(level: triple, state: oneTurn) == .invalidPlay)
    }

    // MARK: - Outcome and judgement text

    @Test func outcomeAndJudgementTextInvert() throws {
        let curriculum: PrismCurriculum = try Plays.loaded.get()
        var outcomes: [PrismOutcome] = [.open, .solved, .impossible]
        var judgements: [PrismJudgement] = [.solved, .impossible]
        for entry in curriculum.entries {
            let solved: Play = try Plays.played(entry.level, Plays.witnessSolve(entry))
            outcomes.append(solved.state.outcome)
            guard let contrast = entry.contrast else { continue }
            judgements.append(contrast.reason)
            outcomes.append(.failedCommit(contrast.reason))
            // The contrast played: the witness, the contrast turn, then a commit.
            var actions: [Action] = Plays.witnessTurns(entry)
            actions.append(Plays.action(contrast.move, tick: actions.count + 1))
            actions.append(.commit(tick: actions.count + 1))
            let played: Play = try Plays.played(entry.level, actions)
            outcomes.append(played.state.outcome)
            if case .failedCommit(let judgement) = played.state.outcome { judgements.append(judgement) }
        }
        #expect(outcomes.count >= 200)
        for outcome in outcomes {
            #expect(PrismOutcome(canonicalText: outcome.canonicalText) == outcome, "\(outcome.canonicalText)")
        }
        for judgement in judgements {
            #expect(PrismJudgement(canonicalText: judgement.canonicalText) == judgement, "\(judgement.canonicalText)")
        }
        #expect(PrismOutcome(canonicalText: "failedCommit beadDim:0,2,0,8/16") == .failedCommit(Self.beadDim8))
        #expect(PrismOutcome(canonicalText: "failedCommit trapLit:0,0,16/16") == .failedCommit(Self.trapLit16))
        let refusedOutcomes: [String] = [
            "failedCommit beadDim:0,02,0,8/16", "failedCommit trapLit:-1,0,1/2", "Solved", "open ", "failedCommit",
            "", " open", "failedCommit ", "failedCommit  beadDim:0,2,0,8/16", "failedCommit beadDim:0,2,0,8/16 ",
            "failedCommit beadDim:0,2,0,8", "failedCommit beadDim:0,2,8/16", "failedCommit trapLit:0,0,+16/16",
            "Impossible", "solved\n",
        ]
        for text in refusedOutcomes {
            #expect(PrismOutcome(canonicalText: text) == nil, "\(text) is refused")
        }
        let refusedJudgements: [String] = [
            "beadDim:0,02,0,8/16", "trapLit:-1,0,1/2", "Solved", "", "beadDim:0,2,0,8/16 ", "beadDim", "trapLit:",
            "beadDim:0,2,0,8/16,1", "trapLit:0,0,16/16/1", "open", "failedCommit beadDim:0,2,0,8/16",
        ]
        for text in refusedJudgements {
            #expect(PrismJudgement(canonicalText: text) == nil, "\(text) is refused")
        }
    }
}
