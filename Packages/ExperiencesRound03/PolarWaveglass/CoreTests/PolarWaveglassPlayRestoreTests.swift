// PolarWaveglassPlayRestoreTests — feature R03-G09-08 T-R03G0908-008 (agent E) (FR-R03G0908-002; US1; clarifications
// "Stored outcome", "Valid setting", "Valid moves", "Valid last tick", Session 2026-12-22 Q1 and Q3; Edge Cases
// (twist, moves, parity, tick); counterexamples 1, 2 and 4; research D3; contracts/persistence.md). Written before the
// code it proves (agent C's `PolarPlayState`, `PolarWaveglassPlay.state`, `restoreCheck(level:state:)`,
// `init?(level:restoring:)` and `PolarWaveglassPlay.Outcome(canonicalText:)`).
// - The checked restore accepts the 14 play states of US1, each built here by really playing catalog witnesses,
//   contrast moves and the named step lists of Session Q3 (never a hand-written setting): fresh pw-001 (no tick);
//   pw-081 after its first 3 witness steps (lens 0 twist +1 three times); pw-021 after its first witness step (lens 0
//   petals −1); pw-002 after its first witness step (lens 0 amplitude +1); pw-090 after its first 4 witness steps (4
//   lenses, 6 gates, 6 shards); pw-001 out of moves (lens 0 twist −1 six times: 2 → 20, 6 of 6, open); pw-001 lens 0
//   twist −1 then a commit (`failedCommit gateMissed:0`); pw-002's witness, lens 0 amplitude +1, a commit
//   (`failedCommit crestOutsideWindow:0,144`); pw-022's witness, lens 0 amplitude +1, a commit (`failedCommit
//   shardCrossed:0,16,22`); the first stray crest of R03-G09-07's fixed scan (`PolarWaveglassFeedbackTests.firstStray`:
//   its level's witness, its one step, a commit: `failedCommit strayCrest…`, printed `PROBE stray-case <level>
//   <judgement> <control> <direction>`); pw-021's witness and a commit (solved); all 100 solved (pw-100's witness and a
//   commit); aided (pw-021's witness steps, no commit: the ladder lives in the session); settings changed (pw-001 after
//   a step and a restart: the settings live in the save). Each outcome kind is asserted before the restore. A restored
//   play equals the stored state, refuses its next action at a tick ≤ the stored last tick as `staleTick` (an ended
//   play refuses everything as `levelEnded` first), refuses an undo and a redo right after the restore as
//   `nothingToUndo` and `nothingToRedo`, accepts a first action at tick 0 when restored without a tick, and goes on.
// - It refuses counterexample 1 (pw-002 `solved` at its start: `statusMismatch`), counterexample 2 (pw-041 lens 1's
//   fixed twist at 5; pw-041 lens 0 petals 2, outside [1]: `invalidPlay`), counterexample 4 (pw-081 at its target
//   with 1 move; its witness needs 9: `invalidPlay`), a twist of 24 and of −1 (not reduced modulo 24), a list length
//   other than the lens count, an off-list petal count or amplitude, moves above the budget, negative moves, the
//   spec's parity cases (pw-001 at twist 0 with 3 moves invalid, with 2 and 4 valid; pw-021 at its start with 1 move
//   invalid, with 3 valid), `lastTick` null with 1 move and null with a `failedCommit`, a negative tick, an open tick
//   below moves − 1, a failed check with tick = moves − 1, another level's fingerprint (`invalidPlay`), and every
//   outcome a commit at that setting does not give (`statusMismatch`; `invalidPlay` is decided first). It accepts
//   twist 23 and `lastTick` null at 0 moves, open.
// - The closed form equals a breadth-first enumeration: on the 10 catalog levels with the fewest settings (ties in
//   curriculum order), on pw-001 and pw-021 (the parity levels) and on two synthetic levels built through the level
//   decoder (one with an adjustable petal list of 3 beside a list of 2 and a turning twist; one with no adjustable
//   dial, which the decoder accepts), every (setting, moves ≤ budget) pair reachable by exact-length ±1 dial steps
//   (`PolarWaveglassRim.stepped`) is found; then for every setting of the full space and every moves 0 … budget, the
//   open state with last tick moves − 1 (nil at 0 moves) is valid exactly when the pair was reached. Prints `PROBE
//   restore-enumeration <id> settings=<s> pairs=<p> reached=<r>`.
// - `PolarWaveglassPlay.Outcome(canonicalText:)` inverts `canonicalText` for every catalog witness and contrast outcome
//   (and `open`, `impossible`) and refuses near misses.
// - The stray step stored in `SceneTests/Fixtures/save-fixtures.json` (top-level "stray": level, control, direction)
//   equals the scan's (read through `#filePath`: this target cannot read the Scene tests' bundle).
// Catalog facts used (Core/Resources/PolarWaveglassCurriculum.json, read 2026-12-22, re-checked by `checkFacts`):
// pw-001 one lens, petals [1], amplitude [2], twist 2 adjustable, budget 6, witness lens0.twist −1 × 2 (target
// twist 0), contrast lens0.twist +1 `gateMissed:0`; pw-002 one lens, amplitude 1 of [1, 2, 3, 4], twist 5 fixed,
// budget 6, witness lens0.amplitude +1 × 2; pw-021 one lens, petals 1 of [1, 2, 3], amplitude [2], twist 22
// adjustable, budget 6, witness lens0.petals −1, lens0.twist +1 × 2 (target petals 3, twist 0), one solution; pw-022
// witness 3 steps, budget 6; pw-041 lens 0 petals [1] twist 15 adjustable, lens 1 petals 3 of [2, 3], amplitude 1 of
// [1, 2], twist 0 fixed; pw-081 budget 11, a 9-step witness beginning lens0.twist +1 × 3 (twist 3 → 6); pw-090 4
// lenses, 6 gates, 6 shards, witness lens2.twist −1 × 6 (22 → 16); pw-100 an 11-step witness, budget 13.
// Explicit types, plain loops (no nested closure literals in test data); no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PolarWaveglassCore

/// Catalog plays shared by the R03-G09-08 restore and solutions tests: the bundled curriculum, witness actions and
/// states built by really playing.
enum PolarCatalogPlays {
    typealias Action = PolarWaveglassAction
    typealias Play = PolarWaveglassPlay
    typealias State = PolarPlayState
    typealias Level = PolarWaveglassLevel
    typealias Outcome = PolarWaveglassPlay.Outcome

    enum Failure: Error, Sendable {
        case missing(String)
        case refused(String)
        case unexpected(String)
    }

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PolarCurriculum, PolarCurriculumError> = Result {
        () throws(PolarCurriculumError) in
        try PolarCurriculum.load()
    }

    /// The catalog entry `id`.
    static func entry(_ id: String) throws -> PolarCurriculumEntry {
        let curriculum: PolarCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw Failure.missing("level \(id)")
    }

    /// A step of `dial` of lens `lens` by `direction` at `tick`.
    static func step(_ lens: Int, _ dial: PolarDial, _ direction: Int, tick: Int) -> Action {
        .step(control: PolarVariable(lens: lens, dial: dial).controlID, direction: direction, tick: tick)
    }

    /// The play action of the puzzle move `move` at `tick`.
    static func action(_ move: PolarWaveglassPuzzle.Move, tick: Int) -> Action {
        .step(control: move.variable.controlID, direction: move.direction, tick: tick)
    }

    /// The first `count` witness steps of `entry` (all when nil) as play actions, ticks from `firstTick` upwards.
    static func witnessSteps(_ entry: PolarCurriculumEntry, count: Int? = nil, firstTick: Int = 1) -> [Action] {
        let taken: Int = min(count ?? entry.moves.count, entry.moves.count)
        var actions: [Action] = []
        for index in 0..<taken { actions.append(action(entry.moves[index], tick: firstTick + index)) }
        return actions
    }

    /// Every witness step of `entry`, ticks 1 … n, then the commit at tick n + 1.
    static func witnessSolve(_ entry: PolarCurriculumEntry) -> [Action] {
        var actions: [Action] = witnessSteps(entry)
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

    /// The setting of `petals`, `amplitudes` and `twists` (written as given).
    static func setting(_ petals: [Int], _ amplitudes: [Int], _ twists: [Int]) -> PolarSetting {
        PolarSetting(petals: petals, amplitudes: amplitudes, twists: twists)
    }

    /// A state of `level` at `setting` (written as given, for the refused and range cases).
    static func state(_ level: Level, setting: PolarSetting, moves: Int, tick: Int?, outcome: Outcome) -> State {
        State(levelFingerprint: level.fingerprint, setting: setting, moves: moves, lastTick: tick, outcome: outcome)
    }

    /// The outcome a commit at `setting` gives on `level` (the play's commit rule written out).
    static func committed(_ level: Level, _ setting: PolarSetting) -> Outcome {
        let judgement: PolarJudgement = PolarWaveglassRim.judge(level, setting)
        switch judgement {
        case .solved: return .solved
        case .impossible: return .impossible
        case .gateMissed, .crestOutsideWindow, .strayCrest, .shardCrossed: return .failedCommit(judgement)
        }
    }

    /// The judgement of a failed commit, or nil for any other outcome.
    static func failedJudgement(_ outcome: Outcome) -> PolarJudgement? {
        if case .failedCommit(let judgement) = outcome { return judgement }
        return nil
    }

    /// The kind of a judgement: the text before its colon ("gateMissed", …, or "solved", "impossible").
    static func kind(_ judgement: PolarJudgement) -> String {
        let text: String = judgement.canonicalText
        guard let colon = text.firstIndex(of: ":") else { return text }
        return String(text[..<colon])
    }
}

@Suite struct PolarWaveglassPlayRestoreTests {
    typealias Action = PolarWaveglassAction
    typealias Play = PolarWaveglassPlay
    typealias State = PolarPlayState
    typealias Level = PolarWaveglassLevel
    typealias Plays = PolarCatalogPlays
    typealias Outcome = PolarWaveglassPlay.Outcome
    typealias Applied = Result<PolarWaveglassPlay.Outcome, ActionRejected>

    /// One named play state of the 14 and its level.
    struct NamedPlay: Sendable {
        let name: String
        let level: Level
        let state: State
    }

    /// One (setting, moves) pair of the enumeration.
    struct Pair: Hashable, Sendable {
        let setting: PolarSetting
        let moves: Int
    }

    /// One case of the range, parity and tick table.
    struct Case: Sendable {
        let name: String
        let state: State
        let expected: PlayRestoreCheck
    }

    /// The refusal of `reason` with its cue.
    static func refusal(_ reason: ActionRejected.Reason) -> Applied {
        .failure(ActionRejected(reason: reason))
    }

    /// pw-001's catalog contrast: gate 0 has no crest.
    static let gateMissed0: PolarJudgement = .gateMissed(gate: 0)
    /// pw-002's catalog contrast: gate 0's crest at radius 144, outside its window.
    static let crestOutside: PolarJudgement = .crestOutsideWindow(gate: 0, radius: 144)
    /// pw-022's catalog contrast: shard 0 swept 16 … 22.
    static let shardCrossed: PolarJudgement = .shardCrossed(shard: 0, low: 16, high: 22)

    /// The variable of `dial` on lens `lens`.
    static func variable(_ lens: Int, _ dial: PolarDial) -> PolarVariable {
        PolarVariable(lens: lens, dial: dial)
    }

    /// The puzzle move of `dial` on lens `lens` by `direction`.
    static func move(_ lens: Int, _ dial: PolarDial, _ direction: Int) -> PolarWaveglassPuzzle.Move {
        PolarWaveglassPuzzle.Move(variable: variable(lens, dial), direction: direction)
    }

    /// `count` copies of `move`.
    static func repeated(_ move: PolarWaveglassPuzzle.Move, _ count: Int) -> [PolarWaveglassPuzzle.Move] {
        var moves: [PolarWaveglassPuzzle.Move] = []
        for _ in 0..<count { moves.append(move) }
        return moves
    }

    /// Checks the catalog facts the tests rely on (file header).
    static func checkFacts() throws {
        let one: PolarCurriculumEntry = try Plays.entry("pw-001")
        #expect(one.level.budget == 6 && one.level.lenses.count == 1)
        #expect(one.level.startSetting == Plays.setting([1], [2], [2]))
        #expect(one.level.lenses[0].allowedPetals == [1] && one.level.lenses[0].allowedAmplitudes == [2])
        #expect(one.level.lenses[0].twistAdjustable)
        #expect(one.moves == Self.repeated(Self.move(0, .twist, -1), 2), "pw-001's witness")
        #expect(one.target == Plays.setting([1], [2], [0]))
        #expect(one.contrast?.move == Self.move(0, .twist, 1) && one.contrast?.reason == Self.gateMissed0)
        let two: PolarCurriculumEntry = try Plays.entry("pw-002")
        #expect(two.level.budget == 6 && two.level.startSetting == Plays.setting([1], [1], [5]))
        #expect(two.level.lenses[0].allowedAmplitudes == [1, 2, 3, 4] && !two.level.lenses[0].twistAdjustable)
        #expect(two.moves == Self.repeated(Self.move(0, .amplitude, 1), 2), "pw-002's witness")
        #expect(two.contrast?.reason == Self.crestOutside)
        let twentyOne: PolarCurriculumEntry = try Plays.entry("pw-021")
        #expect(twentyOne.level.budget == 6 && twentyOne.level.startSetting == Plays.setting([1], [2], [22]))
        #expect(twentyOne.level.lenses[0].allowedPetals == [1, 2, 3] && twentyOne.solutionCount == 1)
        let witness21: [PolarWaveglassPuzzle.Move] = [
            Self.move(0, .petals, -1), Self.move(0, .twist, 1), Self.move(0, .twist, 1),
        ]
        #expect(twentyOne.moves == witness21, "pw-021's witness")
        #expect(twentyOne.target == Plays.setting([3], [2], [0]))
        let twentyTwo: PolarCurriculumEntry = try Plays.entry("pw-022")
        #expect(twentyTwo.level.budget == 6 && twentyTwo.moves.count == 3)
        #expect(twentyTwo.contrast?.move == Self.move(0, .amplitude, 1))
        #expect(twentyTwo.contrast?.reason == Self.shardCrossed)
        let fortyOne: PolarCurriculumEntry = try Plays.entry("pw-041")
        #expect(fortyOne.level.startSetting == Plays.setting([1, 3], [2, 1], [15, 0]))
        #expect(fortyOne.level.lenses[0].allowedPetals == [1] && fortyOne.level.lenses[0].twistAdjustable)
        #expect(fortyOne.level.lenses[1].allowedPetals == [2, 3] && !fortyOne.level.lenses[1].twistAdjustable)
        let eightyOne: PolarCurriculumEntry = try Plays.entry("pw-081")
        #expect(eightyOne.level.budget == 11 && eightyOne.moves.count == 9)
        #expect(Array(eightyOne.moves.prefix(3)) == Self.repeated(Self.move(0, .twist, 1), 3), "pw-081's first 3")
        #expect(eightyOne.level.startSetting.twists[0] == 3)
        let ninety: PolarCurriculumEntry = try Plays.entry("pw-090")
        #expect(ninety.level.lenses.count == 4 && ninety.level.gates.count == 6 && ninety.level.shards.count == 6)
        #expect(Array(ninety.moves.prefix(4)) == Self.repeated(Self.move(2, .twist, -1), 4), "pw-090's first 4")
        #expect(ninety.level.startSetting.twists[2] == 22)
        let last: PolarCurriculumEntry = try Plays.entry("pw-100")
        #expect(last.moves.count == 11 && last.level.budget == 13)
    }

    /// The first stray crest of R03-G09-07's fixed scan, with its play actions: the witness, the one step, a commit.
    static func strayActions() throws -> (stray: PolarWaveglassFeedbackTests.StrayCase, actions: [Action]) {
        let curriculum: PolarCurriculum = try Plays.loaded.get()
        guard let stray = PolarWaveglassFeedbackTests.firstStray(curriculum) else {
            throw Plays.Failure.missing("no stray crest in the scan")
        }
        var actions: [Action] = Plays.witnessSteps(stray.entry)
        actions.append(Plays.action(stray.move, tick: actions.count + 1))
        actions.append(.commit(tick: actions.count + 1))
        return (stray: stray, actions: actions)
    }

    /// The 14 play states of US1 (file header), each built by playing.
    static func namedPlays() throws -> [NamedPlay] {
        try checkFacts()
        let one: PolarCurriculumEntry = try Plays.entry("pw-001")
        let two: PolarCurriculumEntry = try Plays.entry("pw-002")
        let twentyOne: PolarCurriculumEntry = try Plays.entry("pw-021")
        let twentyTwo: PolarCurriculumEntry = try Plays.entry("pw-022")
        let eightyOne: PolarCurriculumEntry = try Plays.entry("pw-081")
        let ninety: PolarCurriculumEntry = try Plays.entry("pw-090")
        let last: PolarCurriculumEntry = try Plays.entry("pw-100")
        // pw-001 out of moves: lens 0 twist −1 six times.
        var outActions: [Action] = []
        for tick in 1...6 { outActions.append(Plays.step(0, .twist, -1, tick: tick)) }
        // pw-001 gate missed: lens 0 twist −1 once, then a commit.
        let missedActions: [Action] = [Plays.step(0, .twist, -1, tick: 1), .commit(tick: 2)]
        // pw-002 crest outside its window: the witness, lens 0 amplitude +1, a commit.
        var outsideActions: [Action] = Plays.witnessSteps(two)
        outsideActions.append(Plays.step(0, .amplitude, 1, tick: outsideActions.count + 1))
        outsideActions.append(.commit(tick: outsideActions.count + 1))
        // pw-022 shard crossed: the witness, lens 0 amplitude +1, a commit.
        var shardActions: [Action] = Plays.witnessSteps(twentyTwo)
        shardActions.append(Plays.step(0, .amplitude, 1, tick: shardActions.count + 1))
        shardActions.append(.commit(tick: shardActions.count + 1))
        // The stray crest of the scan.
        let stray: (stray: PolarWaveglassFeedbackTests.StrayCase, actions: [Action]) = try Self.strayActions()
        // pw-001 settings changed: the first witness step, then a restart.
        let restarted: [Action] = [Plays.action(one.moves[0], tick: 1), .restart(tick: 2)]
        var plays: [NamedPlay] = []
        plays.append(NamedPlay(name: "fresh", level: one.level, state: Play(level: one.level).state))
        plays.append(NamedPlay(name: "mid-pw-081", level: eightyOne.level,
                               state: try Plays.played(eightyOne.level,
                                                       Plays.witnessSteps(eightyOne, count: 3)).state))
        plays.append(NamedPlay(name: "petal-step", level: twentyOne.level,
                               state: try Plays.played(twentyOne.level,
                                                       Plays.witnessSteps(twentyOne, count: 1)).state))
        plays.append(NamedPlay(name: "amplitude-step", level: two.level,
                               state: try Plays.played(two.level, Plays.witnessSteps(two, count: 1)).state))
        plays.append(NamedPlay(name: "largest-pw-090", level: ninety.level,
                               state: try Plays.played(ninety.level, Plays.witnessSteps(ninety, count: 4)).state))
        plays.append(NamedPlay(name: "out-of-moves", level: one.level,
                               state: try Plays.played(one.level, outActions).state))
        plays.append(NamedPlay(name: "gate-missed", level: one.level,
                               state: try Plays.played(one.level, missedActions).state))
        plays.append(NamedPlay(name: "crest-outside", level: two.level,
                               state: try Plays.played(two.level, outsideActions).state))
        plays.append(NamedPlay(name: "shard-crossed", level: twentyTwo.level,
                               state: try Plays.played(twentyTwo.level, shardActions).state))
        plays.append(NamedPlay(name: "stray-crest", level: stray.stray.entry.level,
                               state: try Plays.played(stray.stray.entry.level, stray.actions).state))
        plays.append(NamedPlay(name: "solved", level: twentyOne.level,
                               state: try Plays.played(twentyOne.level, Plays.witnessSolve(twentyOne)).state))
        plays.append(NamedPlay(name: "all-100", level: last.level,
                               state: try Plays.played(last.level, Plays.witnessSolve(last)).state))
        plays.append(NamedPlay(name: "aided", level: twentyOne.level,
                               state: try Plays.played(twentyOne.level, Plays.witnessSteps(twentyOne)).state))
        plays.append(NamedPlay(name: "settings-changed", level: one.level,
                               state: try Plays.played(one.level, restarted).state))
        return plays
    }

    /// The named play `name`.
    static func named(_ name: String, in plays: [NamedPlay]) throws -> NamedPlay {
        for play in plays where play.name == name { return play }
        throw Plays.Failure.missing(name)
    }

    // MARK: - The 14 states

    @Test func theFourteenStatesHoldWhatTheirNamesSay() throws {
        let plays: [NamedPlay] = try Self.namedPlays()
        #expect(plays.count == 14)
        // Each outcome kind first.
        let missed: NamedPlay = try Self.named("gate-missed", in: plays)
        #expect(Plays.failedJudgement(missed.state.outcome).map(Plays.kind) == "gateMissed")
        #expect(missed.state.outcome == .failedCommit(Self.gateMissed0))
        #expect(missed.state.outcome.canonicalText == "failedCommit gateMissed:0")
        let outside: NamedPlay = try Self.named("crest-outside", in: plays)
        #expect(Plays.failedJudgement(outside.state.outcome).map(Plays.kind) == "crestOutsideWindow")
        #expect(outside.state.outcome.canonicalText == "failedCommit crestOutsideWindow:0,144")
        let shard: NamedPlay = try Self.named("shard-crossed", in: plays)
        #expect(Plays.failedJudgement(shard.state.outcome).map(Plays.kind) == "shardCrossed")
        #expect(shard.state.outcome.canonicalText == "failedCommit shardCrossed:0,16,22")
        let strayPlay: NamedPlay = try Self.named("stray-crest", in: plays)
        #expect(Plays.failedJudgement(strayPlay.state.outcome).map(Plays.kind) == "strayCrest")
        let stray: (stray: PolarWaveglassFeedbackTests.StrayCase, actions: [Action]) = try Self.strayActions()
        #expect(strayPlay.state.outcome == .failedCommit(stray.stray.judgement))
        print("PROBE stray-case \(stray.stray.entry.level.id) \(stray.stray.judgement.canonicalText) "
              + "\(stray.stray.move.variable.controlID) \(stray.stray.move.direction)")
        for name in ["solved", "all-100"] {
            #expect(try Self.named(name, in: plays).state.outcome == .solved, "\(name) is solved")
        }
        let openNames: [String] = [
            "fresh", "mid-pw-081", "petal-step", "amplitude-step", "largest-pw-090", "out-of-moves", "aided",
            "settings-changed",
        ]
        for name in openNames {
            #expect(try Self.named(name, in: plays).state.outcome == .open, "\(name) is open")
        }
        // Then the values.
        let fresh: NamedPlay = try Self.named("fresh", in: plays)
        #expect(fresh.state.moves == 0 && fresh.state.lastTick == nil)
        #expect(fresh.state.setting == fresh.level.startSetting)
        #expect(fresh.state.levelFingerprint == fresh.level.fingerprint)
        let mid: NamedPlay = try Self.named("mid-pw-081", in: plays)
        #expect(mid.state.setting.twists[0] == 6 && mid.state.moves == 3 && mid.state.lastTick == 3)
        let petal: NamedPlay = try Self.named("petal-step", in: plays)
        #expect(petal.state.setting == Plays.setting([3], [2], [22]) && petal.state.moves == 1)
        let amplitude: NamedPlay = try Self.named("amplitude-step", in: plays)
        #expect(amplitude.state.setting == Plays.setting([1], [2], [5]) && amplitude.state.moves == 1)
        let largest: NamedPlay = try Self.named("largest-pw-090", in: plays)
        #expect(largest.state.setting.twists[2] == 18 && largest.state.moves == 4)
        let out: NamedPlay = try Self.named("out-of-moves", in: plays)
        #expect(out.state.setting == Plays.setting([1], [2], [20]) && out.state.moves == out.level.budget)
        #expect(out.state.lastTick == 6)
        #expect(PolarWaveglassRim.judge(out.level, out.state.setting) != .solved, "out of moves, not solving")
        #expect(missed.state.setting == Plays.setting([1], [2], [1]) && missed.state.moves == 1)
        #expect(missed.state.lastTick == 2)
        #expect(outside.state.setting == Plays.setting([1], [4], [5]) && outside.state.moves == 3)
        #expect(outside.state.lastTick == 4)
        #expect(shard.state.moves == 4 && shard.state.lastTick == 5)
        #expect(strayPlay.state.moves == stray.stray.entry.moves.count + 1)
        #expect(strayPlay.state.moves <= strayPlay.level.budget, "the stray step fits the budget")
        let solved: NamedPlay = try Self.named("solved", in: plays)
        #expect(solved.state.setting == Plays.setting([3], [2], [0]) && solved.state.moves == 3)
        #expect(solved.state.lastTick == 4)
        let all: NamedPlay = try Self.named("all-100", in: plays)
        #expect(all.level.id == "pw-100" && all.state.moves == 11 && all.state.lastTick == 12)
        let aided: NamedPlay = try Self.named("aided", in: plays)
        #expect(aided.state.setting == solved.state.setting && aided.state.moves == 3)
        #expect(PolarWaveglassRim.judge(aided.level, aided.state.setting) == .solved, "at the answer, not committed")
        let settings: NamedPlay = try Self.named("settings-changed", in: plays)
        #expect(settings.state.moves == 0 && settings.state.lastTick == 2)
        #expect(settings.state.setting == settings.level.startSetting)
        // Every committed outcome is exactly what the commit rule gives at that setting.
        for named in plays where named.state.outcome != .open {
            #expect(Plays.committed(named.level, named.state.setting) == named.state.outcome, "\(named.name)")
        }
    }

    @Test func restoreAcceptsTheFourteenPlayStates() throws {
        let plays: [NamedPlay] = try Self.namedPlays()
        for named in plays {
            #expect(Play.restoreCheck(level: named.level, state: named.state) == .valid, "\(named.name) is valid")
            let restored: Play? = Play(level: named.level, restoring: named.state)
            #expect(restored != nil, "\(named.name) restores")
            guard var play = restored else { continue }
            #expect(play.state == named.state, "\(named.name) restores the same state")
            #expect(play.state.fingerprint == named.state.fingerprint, "\(named.name) fingerprint")
            #expect(play.fingerprint == named.state.fingerprint, "\(named.name) play fingerprint forwards")
            #expect(play.state.lastTick == named.state.lastTick, "\(named.name) last tick")
            #expect(play.level == named.level, "\(named.name) level")
            #expect(!play.canUndo && !play.canRedo, "\(named.name) empty history")
            // The outcome text round-trips through the parser the save uses.
            let text: String = named.state.outcome.canonicalText
            #expect(Outcome(canonicalText: text) == named.state.outcome, "\(named.name) \(text)")
            let next: Int = (named.state.lastTick ?? -1) + 1
            if named.state.outcome.hasEnded {
                // An ended play refuses everything as levelEnded, before the tick is looked at.
                let endedUndo: Applied = play.apply(.undo(tick: next))
                #expect(endedUndo == Self.refusal(.levelEnded), "\(named.name) undo")
                let endedRestart: Applied = play.apply(.restart(tick: next))
                #expect(endedRestart == Self.refusal(.levelEnded), "\(named.name) restart")
                let endedCommit: Applied = play.apply(.commit(tick: next))
                #expect(endedCommit == Self.refusal(.levelEnded), "\(named.name) commit")
            } else {
                if let tick = named.state.lastTick {
                    // The next action at a tick at or below the stored last tick is stale.
                    let staleCommit: Applied = play.apply(.commit(tick: tick))
                    #expect(staleCommit == Self.refusal(.staleTick), "\(named.name) stale commit")
                    let staleRestart: Applied = play.apply(.restart(tick: tick))
                    #expect(staleRestart == Self.refusal(.staleTick), "\(named.name) stale restart")
                    if tick > 0 {
                        let below: Applied = play.apply(.undo(tick: tick - 1))
                        #expect(below == Self.refusal(.staleTick), "\(named.name) stale undo")
                    }
                }
                // The undo and redo lists start empty after a restore.
                let undo: Applied = play.apply(.undo(tick: next))
                #expect(undo == Self.refusal(.nothingToUndo), "\(named.name) undo right after a restore")
                let redo: Applied = play.apply(.redo(tick: next))
                #expect(redo == Self.refusal(.nothingToRedo), "\(named.name) redo right after a restore")
            }
            #expect(play.state == named.state, "\(named.name) unchanged by the refused actions")
        }
    }

    @Test func restoredPlaysGoOn() throws {
        let plays: [NamedPlay] = try Self.namedPlays()
        // A fresh play restored without a tick accepts its first action at tick 0 (US1 scenario 4).
        let fresh: NamedPlay = try Self.named("fresh", in: plays)
        var freshPlay: Play = try #require(Play(level: fresh.level, restoring: fresh.state))
        let first: Applied = freshPlay.apply(Plays.step(0, .twist, -1, tick: 0))
        #expect((try? first.get()) == .open && freshPlay.state.moves == 1 && freshPlay.state.lastTick == 0)
        // pw-001 after its failed check: a step back to the target returns to open; undo, redo, then the solve.
        let missed: NamedPlay = try Self.named("gate-missed", in: plays)
        var missedPlay: Play = try #require(Play(level: missed.level, restoring: missed.state))
        let back: Applied = missedPlay.apply(Plays.step(0, .twist, -1, tick: 3))
        #expect((try? back.get()) == .open && missedPlay.state.moves == 2)
        let undo: Applied = missedPlay.apply(.undo(tick: 4))
        #expect((try? undo.get()) == .open && missedPlay.state.setting == missed.state.setting)
        #expect(missedPlay.state.moves == 1)
        let redo: Applied = missedPlay.apply(.redo(tick: 5))
        #expect((try? redo.get()) == .open && missedPlay.state.setting == Plays.setting([1], [2], [0]))
        let win: Applied = missedPlay.apply(.commit(tick: 6))
        #expect((try? win.get()) == .solved && missedPlay.state.moves == 2)
        // A repeated commit on a restored failed check gives the same judgement.
        let outside: NamedPlay = try Self.named("crest-outside", in: plays)
        var outsidePlay: Play = try #require(Play(level: outside.level, restoring: outside.state))
        let again: Applied = outsidePlay.apply(.commit(tick: 5))
        #expect((try? again.get()) == outside.state.outcome && outsidePlay.state == outside.state.withTick(5))
        // Out of moves: a step is refused for the budget, a commit is judged, a restart is accepted.
        let out: NamedPlay = try Self.named("out-of-moves", in: plays)
        var outPlay: Play = try #require(Play(level: out.level, restoring: out.state))
        let spentStep: Applied = outPlay.apply(Plays.step(0, .twist, 1, tick: 7))
        #expect(spentStep == Self.refusal(.budgetExhausted))
        let judged: Applied = outPlay.apply(.commit(tick: 7))
        #expect((try? judged.get()) == Plays.committed(out.level, out.state.setting))
        #expect(Plays.failedJudgement(outPlay.state.outcome) != nil, "the commit at 20 fails")
        let restart: Applied = outPlay.apply(.restart(tick: 8))
        #expect((try? restart.get()) == .open && outPlay.state.moves == 0)
        #expect(outPlay.state.setting == out.level.startSetting)
        // The aided play at the answer solves with a commit.
        let aided: NamedPlay = try Self.named("aided", in: plays)
        var aidedPlay: Play = try #require(Play(level: aided.level, restoring: aided.state))
        let aidedCommit: Applied = aidedPlay.apply(.commit(tick: 4))
        #expect((try? aidedCommit.get()) == .solved)
        // A restored play is pure: restoring the same state twice gives equal plays.
        for named in plays {
            #expect(Play(level: named.level, restoring: named.state) == Play(level: named.level,
                                                                             restoring: named.state))
        }
    }

    // MARK: - Refusals

    /// A pw-001 state at `twist` (petals [1], amplitude [2]) with `moves`, last tick `tick` and `outcome`.
    static func one(_ level: Level, _ twist: Int, _ moves: Int, _ tick: Int?, _ outcome: Outcome) -> State {
        Plays.state(level, setting: Plays.setting([1], [2], [twist]), moves: moves, tick: tick, outcome: outcome)
    }

    @Test func counterexamplesAreRefused() throws {
        try Self.checkFacts()
        // Counterexample 1: pw-002 claimed solved at its start setting.
        let two: Level = try Plays.entry("pw-002").level
        #expect(PolarWaveglassRim.judge(two, two.startSetting) != .solved, "pw-002's start does not solve")
        let claimed: State = Plays.state(two, setting: two.startSetting, moves: 0, tick: 0, outcome: .solved)
        #expect(Play.restoreCheck(level: two, state: claimed) == .statusMismatch)
        #expect(Play(level: two, restoring: claimed) == nil)
        // Counterexample 2: pw-041 lens 1's fixed twist at 5; lens 0's petal count at 2 (not in [1]).
        let fortyOne: Level = try Plays.entry("pw-041").level
        let turnedFixed: State = Plays.state(fortyOne, setting: Plays.setting([1, 3], [2, 1], [15, 5]), moves: 1,
                                             tick: 0, outcome: .open)
        #expect(Play.restoreCheck(level: fortyOne, state: turnedFixed) == .invalidPlay)
        #expect(Play(level: fortyOne, restoring: turnedFixed) == nil)
        let offList: State = Plays.state(fortyOne, setting: Plays.setting([2, 3], [2, 1], [15, 0]), moves: 1,
                                         tick: 0, outcome: .open)
        #expect(Play.restoreCheck(level: fortyOne, state: offList) == .invalidPlay)
        #expect(Play(level: fortyOne, restoring: offList) == nil)
        let onList: State = Plays.state(fortyOne, setting: Plays.setting([1, 2], [2, 1], [15, 0]), moves: 1,
                                        tick: 0, outcome: .open)
        #expect(Play.restoreCheck(level: fortyOne, state: onList) == .valid, "lens 1 petals 2 is on its list")
        // Counterexample 4: pw-081 at its solving target with 1 move (its witness needs 9).
        let eightyOne: PolarCurriculumEntry = try Plays.entry("pw-081")
        let target: PolarSetting = eightyOne.target
        let early: State = Plays.state(eightyOne.level, setting: target, moves: 1, tick: 0, outcome: .open)
        #expect(Play.restoreCheck(level: eightyOne.level, state: early) == .invalidPlay)
        let earlySolved: State = Plays.state(eightyOne.level, setting: target, moves: 1, tick: 1, outcome: .solved)
        #expect(Play.restoreCheck(level: eightyOne.level, state: earlySolved) == .invalidPlay)
        #expect(Play(level: eightyOne.level, restoring: earlySolved) == nil)
        let eight: State = Plays.state(eightyOne.level, setting: target, moves: 8, tick: 8, outcome: .solved)
        #expect(Play.restoreCheck(level: eightyOne.level, state: eight) == .invalidPlay, "one move fewer")
        let honest: State = Plays.state(eightyOne.level, setting: target, moves: 9, tick: 9, outcome: .solved)
        #expect(Play.restoreCheck(level: eightyOne.level, state: honest) == .valid, "the witness's own state")
    }

    @Test func pw001RangesParityAndTicks() throws {
        try Self.checkFacts()
        let level: Level = try Plays.entry("pw-001").level
        let other: Level = try Plays.entry("pw-021").level
        let missed: Outcome = .failedCommit(Self.gateMissed0)
        let atStart: Outcome = Plays.committed(level, level.startSetting)
        #expect(Plays.failedJudgement(atStart) != nil, "a commit at pw-001's start fails")
        #expect(Plays.committed(level, Plays.setting([1], [2], [1])) == missed, "twist 1 misses gate 0")
        #expect(Plays.committed(level, Plays.setting([1], [2], [0])) == .solved, "twist 0 solves")
        var cases: [Case] = []
        // Parity (spec Edge Cases): twist 0 is 2 steps from the start on the even ring of 24.
        cases.append(Case(name: "twist 0, 2 moves", state: Self.one(level, 0, 2, 1, .open), expected: .valid))
        cases.append(Case(name: "twist 0, 3 moves", state: Self.one(level, 0, 3, 2, .open), expected: .invalidPlay))
        cases.append(Case(name: "twist 0, 4 moves", state: Self.one(level, 0, 4, 3, .open), expected: .valid))
        cases.append(Case(name: "twist 0, 1 move", state: Self.one(level, 0, 1, 0, .open), expected: .invalidPlay))
        cases.append(Case(name: "twist 0, 0 moves", state: Self.one(level, 0, 0, nil, .open), expected: .invalidPlay))
        cases.append(Case(name: "start, 2 moves", state: Self.one(level, 2, 2, 1, .open), expected: .valid))
        cases.append(Case(name: "start, 6 moves", state: Self.one(level, 2, 6, 5, .open), expected: .valid))
        cases.append(Case(name: "start, 1 move", state: Self.one(level, 2, 1, 0, .open), expected: .invalidPlay))
        cases.append(Case(name: "twist 20, 6 moves", state: Self.one(level, 20, 6, 6, .open), expected: .valid))
        // Twists are not reduced modulo 24.
        cases.append(Case(name: "twist 23, 3 moves", state: Self.one(level, 23, 3, 2, .open), expected: .valid))
        cases.append(Case(name: "twist 23, 1 move", state: Self.one(level, 23, 1, 0, .open), expected: .invalidPlay))
        cases.append(Case(name: "twist 24", state: Self.one(level, 24, 2, 1, .open), expected: .invalidPlay))
        cases.append(Case(name: "twist -1", state: Self.one(level, -1, 3, 2, .open), expected: .invalidPlay))
        cases.append(Case(name: "twist 26", state: Self.one(level, 26, 0, nil, .open), expected: .invalidPlay))
        // List lengths and allowed values.
        let shapes: [(String, PolarSetting)] = [
            ("two petals", Plays.setting([1, 1], [2], [1])), ("no petal", Plays.setting([], [2], [1])),
            ("two amplitudes", Plays.setting([1], [2, 2], [1])), ("no amplitude", Plays.setting([1], [], [1])),
            ("two twists", Plays.setting([1], [2], [1, 1])), ("no twist", Plays.setting([1], [2], [])),
            ("petals 2", Plays.setting([2], [2], [1])), ("amplitude 3", Plays.setting([1], [3], [1])),
        ]
        for (name, setting) in shapes {
            let state: State = Plays.state(level, setting: setting, moves: 1, tick: 0, outcome: .open)
            cases.append(Case(name: name, state: state, expected: .invalidPlay))
        }
        // Moves.
        cases.append(Case(name: "moves 7 > budget 6", state: Self.one(level, 1, 7, 6, .open),
                          expected: .invalidPlay))
        cases.append(Case(name: "moves 8 > budget 6", state: Self.one(level, 2, 8, 7, .open),
                          expected: .invalidPlay))
        cases.append(Case(name: "negative moves", state: Self.one(level, 2, -2, 0, .open), expected: .invalidPlay))
        // Ticks: null only with 0 moves and open; open needs ≥ moves − 1; any other outcome ≥ moves.
        cases.append(Case(name: "null tick, 0 moves", state: Self.one(level, 2, 0, nil, .open), expected: .valid))
        cases.append(Case(name: "tick 0, 0 moves", state: Self.one(level, 2, 0, 0, .open), expected: .valid))
        cases.append(Case(name: "null tick, 1 move", state: Self.one(level, 1, 1, nil, .open),
                          expected: .invalidPlay))
        cases.append(Case(name: "null tick, failed check", state: Self.one(level, 2, 0, nil, atStart),
                          expected: .invalidPlay))
        cases.append(Case(name: "tick 0, failed check at 0 moves", state: Self.one(level, 2, 0, 0, atStart),
                          expected: .valid))
        cases.append(Case(name: "null tick, solved", state: Self.one(level, 0, 2, nil, .solved),
                          expected: .invalidPlay))
        cases.append(Case(name: "negative tick", state: Self.one(level, 2, 0, -1, .open), expected: .invalidPlay))
        cases.append(Case(name: "open tick 2 below 4 − 1", state: Self.one(level, 0, 4, 2, .open),
                          expected: .invalidPlay))
        cases.append(Case(name: "open tick 0 below 2 − 1", state: Self.one(level, 0, 2, 0, .open),
                          expected: .invalidPlay))
        cases.append(Case(name: "open tick far above", state: Self.one(level, 0, 2, 40, .open), expected: .valid))
        cases.append(Case(name: "failed check, tick = moves − 1", state: Self.one(level, 1, 1, 0, missed),
                          expected: .invalidPlay))
        cases.append(Case(name: "failed check, tick = moves", state: Self.one(level, 1, 1, 1, missed),
                          expected: .valid))
        cases.append(Case(name: "failed check, 3 moves, tick 2", state: Self.one(level, 1, 3, 2, missed),
                          expected: .invalidPlay))
        cases.append(Case(name: "failed check, 3 moves, tick 3", state: Self.one(level, 1, 3, 3, missed),
                          expected: .valid))
        cases.append(Case(name: "solved, tick = moves − 1", state: Self.one(level, 0, 2, 1, .solved),
                          expected: .invalidPlay))
        cases.append(Case(name: "solved, tick = moves", state: Self.one(level, 0, 2, 2, .solved), expected: .valid))
        cases.append(Case(name: "solved at 0 moves", state: Self.one(level, 0, 0, 0, .solved),
                          expected: .invalidPlay))
        // Outcomes the commit rule does not give (the ranges pass).
        cases.append(Case(name: "gate missed claimed at the answer", state: Self.one(level, 0, 2, 2, missed),
                          expected: .statusMismatch))
        cases.append(Case(name: "solved claimed at twist 1", state: Self.one(level, 1, 1, 1, .solved),
                          expected: .statusMismatch))
        cases.append(Case(name: "impossible claimed", state: Self.one(level, 0, 2, 2, .impossible),
                          expected: .statusMismatch))
        let otherGate: Outcome = .failedCommit(.gateMissed(gate: 1))
        cases.append(Case(name: "another gate", state: Self.one(level, 1, 1, 1, otherGate),
                          expected: .statusMismatch))
        let window: Outcome = .failedCommit(.crestOutsideWindow(gate: 0, radius: 80))
        cases.append(Case(name: "a window claimed", state: Self.one(level, 1, 1, 1, window),
                          expected: .statusMismatch))
        let strayClaim: Outcome = .failedCommit(.strayCrest(spoke: 1, radius: 64))
        cases.append(Case(name: "a stray crest claimed", state: Self.one(level, 1, 1, 1, strayClaim),
                          expected: .statusMismatch))
        cases.append(Case(name: "failed check claiming solved", state: Self.one(level, 1, 1, 1, .failedCommit(.solved)),
                          expected: .statusMismatch))
        // invalidPlay is decided before the outcome.
        cases.append(Case(name: "parity and a wrong outcome", state: Self.one(level, 0, 3, 3, .impossible),
                          expected: .invalidPlay))
        cases.append(Case(name: "a null tick and a wrong outcome", state: Self.one(level, 0, 2, nil, missed),
                          expected: .invalidPlay))
        // Another level's fingerprint; an empty one.
        let foreign: State = State(levelFingerprint: other.fingerprint, setting: Plays.setting([1], [2], [0]),
                                   moves: 2, lastTick: 1, outcome: .open)
        cases.append(Case(name: "pw-021's fingerprint", state: foreign, expected: .invalidPlay))
        let empty: State = State(levelFingerprint: "", setting: Plays.setting([1], [2], [0]), moves: 2, lastTick: 1,
                                 outcome: .open)
        cases.append(Case(name: "empty fingerprint", state: empty, expected: .invalidPlay))
        for item in cases {
            let check: PlayRestoreCheck = Play.restoreCheck(level: level, state: item.state)
            #expect(check == item.expected, "\(item.name): \(check)")
            let restored: Play? = Play(level: level, restoring: item.state)
            #expect((restored != nil) == (item.expected == .valid), "\(item.name): restoring")
            if let restored {
                #expect(restored.state == item.state, "\(item.name): kept exactly")
            }
        }
    }

    @Test func pw021OddRingParity() throws {
        try Self.checkFacts()
        let level: Level = try Plays.entry("pw-021").level
        let start: PolarSetting = level.startSetting
        var cases: [Case] = []
        // The petal list of 3 is an odd ring: the start is reached with 0, 2 or 3 moves, never with 1.
        cases.append(Case(name: "start, 0 moves", state: Plays.state(level, setting: start, moves: 0, tick: nil,
                                                                      outcome: .open), expected: .valid))
        cases.append(Case(name: "start, 1 move", state: Plays.state(level, setting: start, moves: 1, tick: 0,
                                                                     outcome: .open), expected: .invalidPlay))
        cases.append(Case(name: "start, 2 moves", state: Plays.state(level, setting: start, moves: 2, tick: 1,
                                                                      outcome: .open), expected: .valid))
        cases.append(Case(name: "start, 3 moves", state: Plays.state(level, setting: start, moves: 3, tick: 2,
                                                                      outcome: .open), expected: .valid))
        // The target (3 steps) at 4 moves: the petal dial the long way round (1 → 2 → 3) absorbs the odd excess.
        let target: PolarSetting = Plays.setting([3], [2], [0])
        cases.append(Case(name: "target, 4 moves, solved", state: Plays.state(level, setting: target, moves: 4,
                                                                               tick: 4, outcome: .solved),
                          expected: .valid))
        cases.append(Case(name: "target, 2 moves, solved", state: Plays.state(level, setting: target, moves: 2,
                                                                               tick: 2, outcome: .solved),
                          expected: .invalidPlay))
        for item in cases {
            let check: PlayRestoreCheck = Play.restoreCheck(level: level, state: item.state)
            #expect(check == item.expected, "\(item.name): \(check)")
        }
    }

    // MARK: - The closed form equals a breadth-first enumeration

    /// Every (setting, moves) pair a play reaches by exactly `moves` ±1 dial steps within the budget.
    static func reachable(_ level: Level) -> Set<Pair> {
        let variables: [PolarVariable] = PolarWaveglassRim.variables(level)
        let start: Pair = Pair(setting: level.startSetting, moves: 0)
        var seen: Set<Pair> = [start]
        var frontier: [Pair] = [start]
        while !frontier.isEmpty {
            var next: [Pair] = []
            for pair in frontier where pair.moves < level.budget {
                for variable in variables {
                    for direction in [1, -1] {
                        guard let setting = PolarWaveglassRim.stepped(level, pair.setting, variable: variable,
                                                                      direction: direction) else {
                            Issue.record("\(level.id): \(variable.controlID) \(direction) refused by stepped")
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

    /// Every setting of `level`: each adjustable dial over its domain, fixed dials at their start.
    static func allSettings(_ level: Level) -> [PolarSetting] {
        let variables: [PolarVariable] = PolarWaveglassRim.variables(level)
        var sizes: [Int] = []
        for variable in variables { sizes.append(PolarWaveglassRim.domain(level, variable).count) }
        var values: [Int] = Array(repeating: 0, count: variables.count)
        var result: [PolarSetting] = []
        while true {
            if let setting = PolarWaveglassRim.setting(level, values: values) {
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
        let settings: [PolarSetting] = allSettings(level)
        #expect(settings.count == level.settingCount, "\(level.id): the full space")
        var mismatches: [String] = []
        var pairs: Int = 0
        var reachedPairs: Int = 0
        for setting in settings {
            for moves in 0...level.budget {
                pairs += 1
                let expected: Bool = reached.contains(Pair(setting: setting, moves: moves))
                if expected { reachedPairs += 1 }
                let tick: Int? = moves > 0 ? moves - 1 : nil
                let open: State = PolarCatalogPlays.state(level, setting: setting, moves: moves, tick: tick,
                                                          outcome: .open)
                let openValid: Bool = Play.restoreCheck(level: level, state: open) == .valid
                if openValid != expected && mismatches.count < 10 {
                    mismatches.append("open \(setting.line) moves \(moves): expected \(expected)")
                }
            }
        }
        #expect(mismatches.isEmpty, "\(level.id): \(mismatches)")
        #expect(reachedPairs == reached.count, "\(level.id): every reached pair lies in the full space")
        return (settings: settings.count, pairs: pairs, reached: reachedPairs)
    }

    /// A gate every rim passes through the decoder with (spoke 0, window 1 … 511).
    static let wideGate: PolarWaveglassLevel.Gate = PolarWaveglassLevel.Gate(spoke: 0, lo: 1, hi: 511)

    /// The synthetic level with an adjustable petal list of 3 ([1, 2, 3]) beside an amplitude list of 2 on lens 0 and a
    /// turning twist on lens 1, built and then read back through the level decoder.
    static func tripleLevel() throws -> Level {
        let lenses: [PolarWaveglassLevel.Lens] = [
            PolarWaveglassLevel.Lens(petals: 2, allowedPetals: [1, 2, 3], amplitude: 1, allowedAmplitudes: [1, 2],
                                     twist: 5, twistAdjustable: false),
            PolarWaveglassLevel.Lens(petals: 4, allowedPetals: [4], amplitude: 1, allowedAmplitudes: [1], twist: 3,
                                     twistAdjustable: true),
        ]
        let built: Level = try Level(id: "r03-g09-08-triple", base: 64, lenses: lenses, gates: [Self.wideGate],
                                     shards: [], budget: 7)
        let decoded: Level = try Level.decode(built.canonicalData())
        #expect(decoded == built)
        return decoded
    }

    /// The synthetic level with no adjustable dial, built and then read back through the level decoder (the decoder
    /// accepts it: only a certified-impossible level must turn).
    static func stillLevel() throws -> Level {
        let lenses: [PolarWaveglassLevel.Lens] = [
            PolarWaveglassLevel.Lens(petals: 2, allowedPetals: [2], amplitude: 1, allowedAmplitudes: [1], twist: 3,
                                     twistAdjustable: false),
        ]
        let built: Level = try Level(id: "r03-g09-08-still", base: 32, lenses: lenses, gates: [Self.wideGate],
                                     shards: [], budget: 5)
        let decoded: Level = try Level.decode(built.canonicalData())
        #expect(decoded == built)
        return decoded
    }

    /// The 10 catalog levels with the fewest settings, ties in curriculum order.
    static func smallestLevels(_ curriculum: PolarCurriculum) -> [Level] {
        var ordered: [PolarCurriculumEntry] = curriculum.entries
        ordered.sort { left, right in
            if left.level.settingCount != right.level.settingCount {
                return left.level.settingCount < right.level.settingCount
            }
            return left.index < right.index
        }
        var levels: [Level] = []
        for entry in ordered.prefix(10) { levels.append(entry.level) }
        return levels
    }

    @Test func closedFormEqualsEnumeration() throws {
        let curriculum: PolarCurriculum = try Plays.loaded.get()
        var levels: [Level] = Self.smallestLevels(curriculum)
        #expect(levels.count == 10)
        for id in ["pw-001", "pw-021"] { levels.append(try Plays.entry(id).level) }
        let triple: Level = try Self.tripleLevel()
        let still: Level = try Self.stillLevel()
        #expect(PolarWaveglassRim.variables(triple).count == 3 && triple.settingCount == 144)
        #expect(PolarWaveglassRim.variables(still).isEmpty && still.settingCount == 1)
        levels.append(triple)
        levels.append(still)
        for level in levels {
            #expect(level.settingCount * (level.budget + 1) <= 20_000, "\(level.id) is small enough")
            let counts: (settings: Int, pairs: Int, reached: Int) = Self.compareWithEnumeration(level)
            print("PROBE restore-enumeration \(level.id) settings=\(counts.settings) pairs=\(counts.pairs) "
                  + "reached=\(counts.reached)")
        }
        // The level with nothing to turn holds only its start at 0 moves.
        #expect(Self.reachable(still) == [Pair(setting: still.startSetting, moves: 0)])
        let spent: State = Plays.state(still, setting: still.startSetting, moves: 1, tick: 0, outcome: .open)
        #expect(Play.restoreCheck(level: still, state: spent) == .invalidPlay)
        let resting: State = Plays.state(still, setting: still.startSetting, moves: 0, tick: nil, outcome: .open)
        #expect(Play.restoreCheck(level: still, state: resting) == .valid)
        // The ring of 3 absorbs an odd excess: the start at 3 moves is reachable, at 1 move it is not; one petal step
        // away (2 → 3) at 2 moves (two steps the other way, 2 → 1 → 3) is reachable.
        let tripleReached: Set<Pair> = Self.reachable(triple)
        #expect(tripleReached.contains(Pair(setting: triple.startSetting, moves: 3)))
        #expect(!tripleReached.contains(Pair(setting: triple.startSetting, moves: 1)))
        let petal3: PolarSetting = Plays.setting([3, 4], [1, 1], [5, 3])
        #expect(tripleReached.contains(Pair(setting: petal3, moves: 2)))
        let threeSteps: State = Plays.state(triple, setting: triple.startSetting, moves: 3, tick: 2, outcome: .open)
        #expect(Play.restoreCheck(level: triple, state: threeSteps) == .valid)
        let oneStep: State = Plays.state(triple, setting: triple.startSetting, moves: 1, tick: 0, outcome: .open)
        #expect(Play.restoreCheck(level: triple, state: oneStep) == .invalidPlay)
    }

    // MARK: - Outcome text

    @Test func outcomeTextInverts() throws {
        let curriculum: PolarCurriculum = try Plays.loaded.get()
        var outcomes: [Outcome] = [.open, .solved, .impossible]
        for entry in curriculum.entries {
            let solved: Play = try Plays.played(entry.level, Plays.witnessSolve(entry))
            outcomes.append(solved.state.outcome)
            guard let contrast = entry.contrast else { continue }
            outcomes.append(.failedCommit(contrast.reason))
            // The contrast played: the witness, the contrast step, then a commit.
            var actions: [Action] = Plays.witnessSteps(entry)
            actions.append(Plays.action(contrast.move, tick: actions.count + 1))
            actions.append(.commit(tick: actions.count + 1))
            let played: Play = try Plays.played(entry.level, actions)
            #expect(played.state.outcome == .failedCommit(contrast.reason), "\(entry.level.id) contrast")
            outcomes.append(played.state.outcome)
        }
        #expect(outcomes.count >= 200)
        for outcome in outcomes {
            #expect(Outcome(canonicalText: outcome.canonicalText) == outcome, "\(outcome.canonicalText)")
        }
        #expect(Outcome(canonicalText: "failedCommit gateMissed:0") == .failedCommit(Self.gateMissed0))
        #expect(Outcome(canonicalText: "failedCommit crestOutsideWindow:0,144") == .failedCommit(Self.crestOutside))
        #expect(Outcome(canonicalText: "failedCommit shardCrossed:0,16,22") == .failedCommit(Self.shardCrossed))
        #expect(Outcome(canonicalText: "failedCommit strayCrest:1,135")
                    == .failedCommit(.strayCrest(spoke: 1, radius: 135)))
        let refused: [String] = [
            "failedCommit gateMissed:01", "failedCommit strayCrest:-1,2", "Solved", "open ", "failedCommit", "",
            " open", "failedCommit ", "failedCommit  gateMissed:0", "failedCommit gateMissed:0 ",
            "failedCommit gateMissed:0,1", "failedCommit crestOutsideWindow:0", "failedCommit shardCrossed:0,16",
            "failedCommit strayCrest:+1,2", "failedCommit solved", "failedCommit impossible", "failedCommit open",
            "gateMissed:0", "Impossible", "solved\n", "OPEN", "failedcommit gateMissed:0",
        ]
        for text in refused {
            #expect(Outcome(canonicalText: text) == nil, "\(text) is refused")
        }
    }

    // MARK: - The Scene fixture's stray step equals the scan

    /// The Scene tests' save fixtures, read from the source tree (this target cannot read the Scene tests' bundle).
    static func sceneFixtureURL(_ file: String = #filePath) -> URL {
        URL(fileURLWithPath: file).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("SceneTests", isDirectory: true)
            .appendingPathComponent("Fixtures", isDirectory: true)
            .appendingPathComponent("save-fixtures.json", isDirectory: false)
    }

    @Test func sceneFixtureStrayStepEqualsTheScan() throws {
        let stray: (stray: PolarWaveglassFeedbackTests.StrayCase, actions: [Action]) = try Self.strayActions()
        let data: Data = try Data(contentsOf: Self.sceneFixtureURL())
        let root: [String: Any] = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let stored: [String: Any] = try #require(root["stray"] as? [String: Any], "the fixture has a stray object")
        #expect(stored["level"] as? String == stray.stray.entry.level.id)
        #expect(stored["control"] as? String == stray.stray.move.variable.controlID)
        #expect(stored["direction"] as? Int == stray.stray.move.direction)
    }
}

extension PolarPlayState {
    /// The same state with last tick `tick` (a repeated commit moves only the tick).
    func withTick(_ tick: Int?) -> PolarPlayState {
        PolarPlayState(levelFingerprint: levelFingerprint, setting: setting, moves: moves, lastTick: tick,
                       outcome: outcome)
    }
}
