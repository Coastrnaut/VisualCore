// GradientLocksmithScenarios — feature R03-G06-10 (T-R03G0610-019, research R3/R3a) (spec Clarifications Q2, Q3 and
// the clarify answer on the budget; data-model.md §Locksmith scenario game; contracts/api.md; analysis A4). The
// scenario manifest the verification runner plays for Gradient Locksmith, a round-three game, all short (owner rule
// of 2026-11-13). As Prism Symphony's and Color Alchemy Spires', this file holds only the game's moves: the manifest
// assembly, the nine standard scenarios and the acceptance and fault dispatches are the shared
// `ArchivedScenarioBuilder` over the `ArchivedScenarioMoving` conformance below (VisualCoreExperience; owner reuse
// ruling of 2026-12-03), on the shared `ArchivedScenarioPlan` and `ScenarioScript`. Every scenario is prepared with
// seed 0, which opens gl-001 fresh (every seed does, R03-G06-08).
//
// Names (research R3a), all read from the open level at its start offsets (every move below that uses them is sent
// right after the level was opened): w0 is the level's first free wheel (not fixed, not geared; wheel 0, the core, is
// always fixed, so w0 ≥ 1); the nudge is `lock.turn [w0, 1]` and its inverse `lock.turn [w0, −1]`. The witness w of a
// level is `GradientLocksmithReplay.actions(for:)` on its certified witness without the final commit, each turn as
// `lock.turn [wheel, direction]` (analysis A4); its tick is the engine's step index, which never decreases, so no turn
// is stale. 141 scenarios, in this order:
//   - the nine standard ones: launch-first-frame (initial digest), input-response (gl-001's first witness turn, its
//     second or else the first's inverse, and an undo, 10 steps apart), completion (gl-001's witness and
//     `play.commit`, `level-solved`), rejection (only refused actions: values outside the declared ranges, fractional
//     values `r03-g06.not-whole`, wrong value counts, the play's refusals — a turn of a fixed wheel `fixedWheel`,
//     direction 0 `badDirection`, a wheel past the lock `unknownControl`, nothing to undo or redo — a locked
//     `level.open`, watching without a kept solution `r03-g06.no-solution`; never an undeclared control), save-restore
//     and reset (input-response's entries; final digest, reset digest), suspend-resume, teardown-reentry (5 cycles)
//     and cancel-prepare (no entries). Left out, with the reason: `gearedWheel` (a turn of a geared wheel). The
//     rejection scenario plays on the opening and must end at the initial digest, so it cannot reach another level;
//     gl-001 (like gl-002 … gl-005, the whole reachable set) has two wheels, the fixed core and one free wheel, and no
//     geared wheel, so the refusal does not occur on a reachable level and is not invented. `budgetExhausted` and
//     `levelEnded` need accepted moves first and are likewise not in a refused-only scenario; `staleTick` cannot be
//     sent (the engine stamps the step index);
//   - `full-playthrough`: gl-001, gl-002 and gl-003 won by their certified witnesses and `play.commit`, with
//     `level.open` between them, outcome `level-solved`;
//   - `hero`: gl-001 won; outcome `level-solved` and the frame probes of ``GradientLocksmithFrameProbes``;
//   - `acceptance-01` … `acceptance-80`: one per archived row R03-G06-S001 … S080 (docs/archive/planning/rounds/
//     round3.md §R03-G06, lines 7352 … 7431), named and titled by ``GradientLocksmithScenarios/plan``. Row r keeps its
//     archived condition and its archived level, seed and config group as text, but runs on level (r − 1) mod 5 + 1
//     (research R3: every seed opens gl-001, levels open only after the one before is solved and the checked restore
//     refuses a locked level, so only the levels reachable in at most four certified wins are scripted). It first wins
//     the levels before its level by their witnesses and `play.commit`, opens its level with `level.open`, then plays
//     the analog of its condition (research R3a):
//       Load/reset        the nudge, `play.restart`: the digest right after `level.open` again;
//       Win               w, `play.commit`: `level-solved`;
//       Failure           a turn and its inverse alternated on one free wheel until the budget is spent,
//                         `play.commit`: `level-failed`. The pair is the first of
//                         ``GradientLocksmithScenarios/turnPairs(_:)`` whose turned setting the lock does not open
//                         (the start never opens, R03-G06-01's `startSolved` refusal): on gl-001 the nudge
//                         `lock.turn [1, 1]` is the witness itself and the budget 5 is odd, so the pair is
//                         `lock.turn [1, −1]` / `lock.turn [1, 1]` (the Spires precedent, R03-G05-10);
//       Undo/redo         the nudge, `play.undo`, `play.redo`, the inverse, then `play.redo` refused
//                         (`r03-g06.nothingToRedo`);
//       Replay            w, `play.commit`, `watch.start [L]`, `watch.step` × the kept solution's action count (its
//                         commit included), one more `watch.step` refused (`r03-g06.watch-end`), `watch.stop`;
//       Gesture           w's turns 0 steps apart, `play.commit`: `level-solved`;
//       Accessibility     `settings.clues [1]`, `hint.next`, then w and `play.commit` (settings and the ladder level
//                         are not digested; one hint does not make the play aided);
//       Graphics          w, `play.commit`; the probes of ``GradientLocksmithFrameProbes``;
//       Performance       the nudge and its inverse alternated while the budget allows, then
//                         ``GradientLocksmithScenarios/idleSteps`` idle steps;
//       Privacy           `settings.tutorial` 0 and 1, `settings.clues` 0, 1 and 2: the play part unchanged;
//       Backgrounding     the nudge, then idle steps: the digest unchanged (lifecycle: `suspend-resume`);
//       iOS compatibility w's turns stably sorted by wheel, then `play.commit`: `level-solved`. The turns of the lock
//                         commute (a turn adds ±1 to its wheel and the drive tree's fixed multiple to each follower),
//                         so the sorted list reaches the same target with the witness's own turn count; it is played
//                         only when every turn applies from the start (`GradientLocksmithPuzzle.apply`), the list ends
//                         on the target, the lock opens there and the count fits the moves left; else w's own order
//                         (decided here while building, recorded in the entries, never at replay). The certified
//                         witness already lists its turns free wheel by free wheel in wheel order, and gl-001 …
//                         gl-005 have one free wheel each, so both orders agree on the reachable levels;
//   - `fault-01` … `fault-50`: one per archived case F001 … F050 (round3.md lines 7436 … 7485), titled by the plan,
//     on level (f − 1) mod 5 + 1 reached the same way, the case's tick count (9 · f) spent as the steps before its
//     injection entry, then the logic part of its mutation (research R3a): "nudge, idle ticks" for the GL-side and
//     lifecycle kinds, whose rendering part is `GradientLocksmithFaultTests` on the simulator; `lock.turn [w0, 2]`
//     refused (invalid zero tick: a direction beyond the declared range −1 … 1, as Spires' kind beyond its range);
//     `lock.turn [w0, 0.5]` refused (NaN input payload: JSON carries no NaN; the core refuses it `r03-g06.not-whole`);
//     `lock.turn [−1, 1]` refused (negative parameter, outside the declared range); `lock.turn [6, 1]` (a wheel beyond
//     the declared range 0 … 5) and `lock.turn [n, 1]` with n the level's wheel count (`r03-g06.unknownControl`, or
//     outside the range for 6 wheels) refused (excess object count); w and `play.commit` (end-of-level save);
//     `level.open [101]` and the locked next level refused (level catalog mismatch); `settings.tutorial [0]` with the
//     play unchanged (unavailable optional feature); `play.undo` past the start refused (multiple undo stacks); the
//     full sweep (long procedural scene). A refused injection leaves the digest unchanged.
//
// Every expected result code, digest and outcome is derived by the builder playing these moves on a
// `GradientLocksmithExperienceCore` exactly as the engine plays them (`ScenarioScript`: each entry's steps through
// `update(step:)`, then the action stamped with the step index, checked by `ExperienceInput.validate` against the
// core's 12 controls first, a refused action changing nothing; digests with the experience id as domain), never
// written by hand. The moves' own invariants (an accepted witness turn, a solved or failed commit, a refused
// injection, a level at its start when a turn pair is read, a setting the lock does not open on both sides of the
// failure's pair) are checked while building (`require`): if one does not hold, `manifest(for:)` returns nil and the
// scenario tests fail instead of recording a wrong expectation.
//
// Size: the prefix that reaches gl-00L has one entry per witness turn of the levels before it, their commits and
// opens (well under 100 entries); the 141 scenarios stay far under `ScenarioManifest.maxBytes` (4 MiB). The JSON file
// is written by the scenario tests with UPDATE_SCENARIO_MANIFEST=1. Every loop is bounded (levels ≤ 5, witness ≤ 30
// turns, budget ≤ 60, wheels ≤ 6, steps ≤ 450 per entry); deterministic; no clock, no random source.
//
// Shared pieces: the frame probes are a `BackdropFrameProbes` pair (R03-G04-10 L3); `scenarios()`, `manifest(for:)`,
// `open`, `reach`, `watch`, `levelID(number:)` and the script's `refuse` are the `ArchivedScenarioGame` defaults (L2);
// the builder constants, `solvedCode`, `keptActionCount` and the Accessibility prelude are the puzzle-core defaults
// (R03-G05-10 P5); the six moves are forwarded through `moves` (`ArchivedScenarioMoving`); the tail's rejection rows
// are `refuseShared` blocks. The witness win uses R03-G06-10's S1 lift (`ScenarioScript.playWitness`); the sweep,
// the failure and the compatibility order use R03-G07-10's B2/B3 lifts (`sweepFirstPair`, `failOnFirstUnsolvedPair`
// and `orderedIfLegal`, which sit on S2's `sendAlternating` and `spendAndFail`).
import Foundation
import GradientLocksmithCore
import VisualCoreExperience
import VisualCoreSimulation

/// The frame probes of Gradient Locksmith (FR-R03G0610-004; spec Clarifications Q3): two points of the backdrop,
/// outside the fitted lock, whose colour class is `dark`. The lit drawing clears to black and draws the radial
/// backdrop around the lock's projected centre (`LockShading.backdrop`: inner (0.020, 0.025, 0.050), outer (0.003,
/// 0.004, 0.010) linear, radius 1, falloff 1.5, the same at every tier, every channel ≤ 0.05); the left corners are
/// the farthest from the centre, outside every wheel, pin and belt and beyond the glow's reach (radius ≤ 8 px), so
/// they show the outer colour, sRGB luma well below 40 of 255, at every tier (the R03-G06-05 lit stills' dark far
/// backdrop). The presenter's `probes(_:)` must return exactly ``frameProbes`` once the real scene has drawn a frame
/// (none for the fallback), and the manifest's `hero` and Graphics acceptance scenarios expect exactly ``probes``: the
/// runner compares a manifest probe with the colour class it reads at the presenter's probe of the same name, so a
/// probe value is always a `FrameColorClass` raw value.
public enum GradientLocksmithFrameProbes {
    /// The two backdrop corners (the shared pair, R03-G04-10 L3): top left and bottom left, both `dark`.
    /// Cost: O(1).
    public static let pair: BackdropFrameProbes = BackdropFrameProbes(.topLeft, .bottomLeft)
    /// The name of the top-left backdrop probe, "backdrop-top-left". Cost: O(1).
    public static let topLeft: String = pair.first.name
    /// The name of the bottom-left backdrop probe, "backdrop-bottom-left". Cost: O(1).
    public static let bottomLeft: String = pair.second.name
    /// The colour class both probes show: `dark`. Cost: O(1).
    public static let backdropClass: String = pair.expected

    /// The probes a scenario expects: probe name → colour class (contracts/api.md). Cost: O(1).
    public static let probes: [String: String] = pair.probes

    /// The probes the presenter declares: (0.02, 0.02) and (0.02, 0.98), both `dark`. Cost: O(1).
    public static var frameProbes: [FrameProbe] { pair.frameProbes }
}

#if DEBUG || VISUALCORE_AUTOMATION
/// The shared scenario script played on Gradient Locksmith's experience core.
typealias LockScript = ScenarioScript<GradientLocksmithExperienceCore>

/// The scenario manifest of Gradient Locksmith (see the file header): 141 scenarios built by the shared
/// `ArchivedScenarioBuilder` from the moves below, every expectation derived by play.
///
/// Cost: one build plays a few thousand actions on value copies of the core (milliseconds plus the digests).
/// Deterministic; reads no clock and no random source.
public enum GradientLocksmithScenarios: ArchivedScenarioMoving {
    /// The experience core the scenarios are played on.
    public typealias Core = GradientLocksmithExperienceCore

    /// A turn of the open level and the turn that undoes it (the same wheel, the opposite direction).
    typealias TurnPair = (move: LockMove, back: LockMove)

    /// The experience id the default manifest is written for: "r03-g06.gradient-locksmith". Cost: O(1).
    public static let experienceID: String = GradientLocksmithExperienceCore.exampleExperienceID
    /// The probes the `hero` and Graphics scenarios expect: ``GradientLocksmithFrameProbes/probes`` (the protocol's
    /// `[String: String]`; the `BackdropFrameProbes` pair is ``GradientLocksmithFrameProbes/pair``). Cost: O(1).
    public static let frameProbes: [String: String] = GradientLocksmithFrameProbes.probes

    /// The archived seeds of rows R03-G06-S001 … S080, verbatim and in row order (round3.md §R03-G06, lines
    /// 7352 … 7431, the seed after "with seed" in each row's second column).
    static let archivedSeeds: [String] = [
        "bf4e66fd5dbc", "e7c1eebd7754", "e0f088ec3221", "849dfc10977e", "9f576c4b85d1", "96a0fda84855",
        "98a9a4502fc4", "52e026fd72bd", "a1a87ce76d89", "a78d83553f3d", "59fcfa083900", "c776258521aa",
        "0634ff81778d", "88564d82eb66", "7b687f6bffc6", "47a6113c1a9a", "2f73b9c4a9d2", "394b061a831e",
        "e6e15126e4f8", "bebd2d8c28ed", "1a15a7c4ee73", "a9b26d2d46f9", "1b5c7d54a106", "713a66c8df28",
        "a527a1fb39fc", "c19e38ed8bfb", "41200dce2e5e", "43f297010a93", "9e4f24008645", "b05b1e45b9a6",
        "fa969ef6a461", "f268a633f562", "90647c8a7add", "209072c0a053", "402d49cf272c", "5aaaa224bdd4",
        "71846310a11e", "4104062baa0a", "68992a24abc6", "0406e25dea02", "95c77406e528", "e0aa93b002aa",
        "07f592d69735", "4c2145c1978a", "390c521a3f9c", "194e519913d2", "e1980afd4787", "43b90f7ad344",
        "2de2fa76b0b6", "81ee1737eb5f", "6fa5ebfcc1d3", "2e58540641ab", "f864e3fcf7ce", "6b9c21ba0ea6",
        "e111090b9288", "6f83adcc2ff4", "e6f3bf16d681", "7a8017758910", "ec3c6a86ea6a", "c1de889e4172",
        "c88d17c52691", "60e8d1fdb14d", "fbca984df002", "ced11b67f05f", "1bdba7fd43f1", "8e11ac446f3d",
        "671ef666cec1", "adffe0a15206", "158d1032b9dc", "96bdc7ac55c3", "7d10e091f5fe", "edec56f4db73",
        "a11d2631e9bc", "51354da5fde5", "df60c0551d3e", "34d5e07685f4", "aa0e5d2ba07d", "ce697c22d64a",
        "5f0dfdb2b4e6", "f5a7171ddcf0",
    ]

    /// The archived plan of Gradient Locksmith: game code "R03-G06", level prefix "gl" (the plan adds the dash:
    /// "gl-001") and the 80 archived seeds of rows S001 … S080 (its names, conditions, kinds, tick counts and titles).
    /// Nil only if the seeds were malformed (they are not; the scenario tests check it), and then ``manifest(for:)``
    /// is nil too. Cost: O(1) after the first read.
    public static let plan: ArchivedScenarioPlan? =
        ArchivedScenarioPlan(gameCode: "R03-G06", levelPrefix: "gl", seeds: archivedSeeds)

    // MARK: Level reads

    /// The first free wheel w0 of `level` (not fixed, not geared), or nil when it has none (never for the catalog: a
    /// level has at least one free wheel). Cost: O(wheels).
    static func firstFree(_ level: GradientLocksmithLevel) -> Int? {
        level.freeWheels.first
    }

    /// The nudge wheel w0 of the open level, or 0 when it has no free wheel: wheel 0 is the fixed core, so every turn
    /// of it is refused (`fixedWheel`) and the accepted expectation breaks the script (fail-closed). Cost: O(wheels).
    static func nudgeWheel(_ script: ScenarioScript<Core>) -> Int {
        firstFree(script.core.play.level) ?? 0
    }

    /// The turn pairs of `level`, in this order: for every free wheel in ascending wheel order, (+1, −1) and then
    /// (−1, +1). The first pair is the nudge (`lock.turn [w0, 1]`, `lock.turn [w0, −1]`). Empty only for a level with
    /// no free wheel (never for the catalog).
    ///
    /// Cost: O(wheels) (at most 10 pairs). Deterministic.
    static func turnPairs(_ level: GradientLocksmithLevel) -> [TurnPair] {
        var pairs: [TurnPair] = []
        for wheel in level.freeWheels {
            pairs.append((move: LockMove(wheel: wheel, direction: 1), back: LockMove(wheel: wheel, direction: -1)))
            pairs.append((move: LockMove(wheel: wheel, direction: -1), back: LockMove(wheel: wheel, direction: 1)))
        }
        return pairs
    }

    /// A turn as its control and values: `lock.turn [wheel, direction]`. Cost: O(1).
    static func command(_ move: LockMove) -> Command {
        ("lock.turn", [Double(move.wheel), Double(move.direction)])
    }

    // MARK: Protocol values

    /// A script on the opening (gl-001 fresh); nil when the bundled catalog does not load. Cost: one catalog read
    /// (cached per process).
    public static func opening(id: ExperienceID) -> ScenarioScript<Core>? {
        LockScript.lockOpening(id: id)
    }

    /// The nudge, one accepted turn: `lock.turn [w0, 1]` on the open level's first free wheel w0. Cost: O(wheels).
    public static func nudge(_ script: ScenarioScript<Core>) -> Command {
        ("lock.turn", [Double(nudgeWheel(script)), 1])
    }

    /// The nudge's inverse, the divergent turn after an undo and a redo: `lock.turn [w0, −1]`. Cost: O(wheels).
    public static func nudgeBack(_ script: ScenarioScript<Core>) -> Command {
        ("lock.turn", [Double(nudgeWheel(script)), -1])
    }

    /// The invalid zero tick injection: `lock.turn [w0, 2]` (a direction beyond the declared range −1 … 1).
    /// Cost: O(wheels).
    public static func zeroTickInjections(_ script: ScenarioScript<Core>) -> [Command] {
        [("lock.turn", [Double(nudgeWheel(script)), 2])]
    }

    /// The NaN payload injection: `lock.turn [w0, 0.5]` (JSON carries no NaN; `r03-g06.not-whole`).
    /// Cost: O(wheels).
    public static func nanInjections(_ script: ScenarioScript<Core>) -> [Command] {
        [("lock.turn", [Double(nudgeWheel(script)), 0.5])]
    }

    /// The negative parameter injection: `lock.turn [−1, 1]` (outside the declared range). Cost: O(1).
    public static func negativeInjections(_ script: ScenarioScript<Core>) -> [Command] {
        [("lock.turn", [-1, 1])]
    }

    /// The excess object count injections: `lock.turn [6, 1]` (a wheel beyond the declared range 0 … 5) and
    /// `lock.turn [n, 1]` with n the open level's wheel count (`r03-g06.unknownControl`, or outside the range for 6
    /// wheels). Cost: O(1).
    public static func excessInjections(_ script: ScenarioScript<Core>) -> [Command] {
        [("lock.turn", [6, 1]), ("lock.turn", [Double(script.core.play.level.wheels.count), 1])]
    }

    // MARK: Protocol moves

    /// The six moves, each the script's own (see the script's `win(_:firstSteps:gap:)`, `playInput()`,
    /// `playRejections()`, `fail()`, `sweep(firstSteps:)` and `setToTarget(_:)`); the protocol members `win`,
    /// `playInput`, `playRejections`, `fail`, `sweep` and `setToTarget` forward to them (`ArchivedScenarioMoving`).
    /// Cost: O(1).
    public static let moves: ArchivedScenarioMoves<Core> = ArchivedScenarioMoves(
        win: { (script: inout LockScript, number: Int, firstSteps: Int, gap: Int) in
            script.win(number, firstSteps: firstSteps, gap: gap)
        },
        playInput: { (script: inout LockScript) in script.playInput() },
        playRejections: { (script: inout LockScript) in script.playRejections() },
        fail: { (script: inout LockScript) in script.fail() },
        sweep: { (script: inout LockScript, firstSteps: Int) in script.sweep(firstSteps: firstSteps) },
        setToTarget: { (script: inout LockScript, number: Int) in script.setToTarget(number) })
}

/// Gradient Locksmith's moves on a shared scenario script: the opening, catalog lookups, witness play, the rejection
/// set and the analogs that depend on the level (see the file header of `GradientLocksmithScenarios.swift`).
///
/// Cost: O(wheels · depth) per action plus a digest when recorded. Deterministic.
extension ScenarioScript where Core == GradientLocksmithExperienceCore {
    /// The scenario game whose helpers the moves use.
    private typealias Game = GradientLocksmithScenarios

    /// A script on the opening (gl-001 fresh, as `prepare(seed:)` gives for every seed); nil when the bundled catalog
    /// does not load or has no gl-001. Cost: one catalog read (cached per process). Deterministic.
    static func lockOpening(id: ExperienceID) -> LockScript? {
        guard let catalog = try? GradientLocksmithGame.loadCatalog(),
              let session = PuzzleSession<GradientLocksmithGame>.opening(catalog: catalog) else { return nil }
        return LockScript(id: id, core: GradientLocksmithExperienceCore(session: session))
    }

    /// The certified witness of `entry` (its target, turns, changed wheels, opening settings and contrast; no
    /// certificate). Cost: O(turns).
    static func witness(_ entry: LockCurriculumEntry) -> LockWitness {
        LockWitness(target: entry.target, turns: entry.turns, changedWheels: entry.changedWheels,
                    openingSettings: entry.openingSettings, work: 1, contrast: entry.contrast, certificate: nil)
    }

    /// The certified witness turns of `entry` as `lock.turn [wheel, direction]` commands: the turns of
    /// `GradientLocksmithReplay.actions(for:)` on the entry's witness, without their final commit (analysis A4).
    /// Cost: O(turns).
    static func witnessTurns(_ entry: LockCurriculumEntry) -> [GradientLocksmithScenarios.Command] {
        var result: [GradientLocksmithScenarios.Command] = []
        for action in GradientLocksmithReplay.actions(for: witness(entry)) {
            if case .turn(let wheel, let direction, _, _) = action {
                result.append(("lock.turn", [Double(wheel), Double(direction)]))
            }
        }
        return result
    }

    /// The witness turns of `entry` stably sorted by wheel (turns of one wheel keep their witness order).
    /// Cost: O(turns · log turns).
    static func wheelOrderTurns(_ entry: LockCurriculumEntry) -> [LockMove] {
        let indexed: [(index: Int, move: LockMove)] = entry.turns.enumerated().map {
            (pair: (offset: Int, element: LockMove)) -> (index: Int, move: LockMove) in
            (index: pair.offset, move: pair.element)
        }
        let sorted: [(index: Int, move: LockMove)] = indexed.sorted {
            (lhs: (index: Int, move: LockMove), rhs: (index: Int, move: LockMove)) -> Bool in
            lhs.move.wheel != rhs.move.wheel ? lhs.move.wheel < rhs.move.wheel : lhs.index < rhs.index
        }
        return sorted.map { (item: (index: Int, move: LockMove)) -> LockMove in item.move }
    }

    /// The iOS-compatibility turns of `entry` with `movesLeft` moves left: ``wheelOrderTurns(_:)`` when every turn
    /// applies from the start offsets (`GradientLocksmithPuzzle.apply`: a free wheel, a direction of ±1), they end on
    /// the certified target, the lock opens there and they fit `movesLeft`; else the witness's own turns (the shared
    /// `orderedIfLegal`, B3 of feature R03-G07-10).
    /// Cost: O(turns · wheels · depth) plus one judgement.
    static func compatibilityTurns(_ entry: LockCurriculumEntry, movesLeft: Int) -> [LockMove] {
        let ordered: [LockMove] = wheelOrderTurns(entry)
        let puzzle: GradientLocksmithPuzzle = GradientLocksmithPuzzle(level: entry.level)
        return orderedIfLegal(ordered, fallback: entry.turns, start: entry.level.startOffsets, movesLeft: movesLeft,
                              precheck: ordered.count == entry.turns.count,
                              apply: { (move: LockMove, offsets: LockOffsets) -> LockOffsets? in
                                  puzzle.apply(move, to: offsets)
                              },
                              reached: { (offsets: LockOffsets) -> Bool in
                                  offsets == entry.target && puzzle.isSolved(offsets)
                              })
    }

    /// The catalog entry of level `number` (id "gl-" and three digits), or nil. Cost: O(levels).
    func catalogEntry(_ number: Int) -> LockCurriculumEntry? {
        let id: String = LockProgress.id(of: number)
        for entry in core.session.catalog.entries where entry.level.id == id { return entry }
        return nil
    }

    /// Wins the open level `number` by its certified witness (the first turn after `firstSteps` steps, the others
    /// `gap` steps apart) and `play.commit`, which must solve it (the shared `playWitness`, S1).
    mutating func win(_ number: Int, firstSteps: Int = 1, gap: Int = 1) {
        guard let entry = catalogEntry(number), core.levelID == entry.level.id else {
            require(false)
            return
        }
        let turns: [GradientLocksmithScenarios.Command] = Self.witnessTurns(entry)
        require(turns.count == entry.turnCount)
        playWitness(turns, firstSteps: firstSteps, gap: gap, solvedCode: PuzzleCoreParts.solvedCode)
    }

    /// The input entries of gl-001: its witness's first turn, its second (or, for a one-turn witness such as gl-001's
    /// `lock.turn [1, 1]`, the first turn's inverse `lock.turn [1, −1]`) and an undo,
    /// ``GradientLocksmithScenarios/inputGap`` steps apart; the play stays playing (no commit).
    mutating func playInput() {
        guard let entry = catalogEntry(1), let first = entry.turns.first else {
            require(false)
            return
        }
        let second: LockMove = entry.turns.count > 1
            ? entry.turns[1]
            : LockMove(wheel: first.wheel, direction: -first.direction)
        let gap: Int = GradientLocksmithScenarios.inputGap
        for move in [first, second] {
            let command: GradientLocksmithScenarios.Command = Game.command(move)
            send(command.control, command.values, steps: gap, expect: .accepted)
        }
        send("play.undo", steps: gap, expect: .accepted)
        require(core.outcome == nil)
    }

    /// The rejection entries on the opening (see the file header): each must be refused, so the digest stays the
    /// initial one. Values that depend on the level (the nudge wheel w0, a fixed wheel, a geared wheel, a wheel past
    /// the lock) are taken from gl-001; the ones its level lacks are left out (on gl-001: a geared wheel, so
    /// `gearedWheel` is not in its manifest).
    mutating func playRejections() {
        let level: GradientLocksmithLevel = core.play.level
        let wheels: Int = level.wheels.count
        guard let free = Game.firstFree(level) else {
            require(false)
            return
        }
        let w0: Double = Double(free)
        // Values outside the declared ranges (the engine refuses them `action.out-of-range`).
        refuse("lock.turn", [6, 1])
        refuse("lock.turn", [-1, 1])
        refuse("lock.turn", [w0, 2])
        refuse("lock.turn", [w0, -2])
        refuseShared(.tailRanges(negativeSettings: true))
        // Fractional values inside the ranges (the core refuses them `r03-g06.not-whole`).
        refuse("lock.turn", [0.5, 1])
        refuse("lock.turn", [w0, 0.5])
        refuseShared(.tailFractions)
        // The play's own refusals (`r03-g06.<reason>`): a fixed wheel (`fixedWheel`), a geared wheel (`gearedWheel`,
        // left out when the level has none, as gl-001), direction 0 (`badDirection`), a wheel past the lock
        // (`unknownControl`), nothing to undo or redo.
        refuseWheelKinds(level)
        refuse("lock.turn", [w0, 0])
        if wheels <= GradientLocksmithExperienceCore.wheelRange.upperBound {
            refuse("lock.turn", [Double(wheels), 1])
        }
        refuseShared(.emptyHistory)
        // The adapter's refusals: a locked level (`r03-g06.locked`), watching without a kept solution
        // (`r03-g06.no-solution`).
        refuseShared(.adapter(lastLevel: true))
        // Wrong value counts (the engine refuses them `action.wrong-value-count`).
        refuse("lock.turn")
        refuse("lock.turn", [w0])
        refuse("lock.turn", [w0, 1, 1])
        refuseShared(.tailValueCounts(hint: true))
    }

    /// The `fixedWheel` and `gearedWheel` refusals of `level`: a turn +1 of its first fixed wheel (wheel 0, the core,
    /// on every catalog level) and of its first geared wheel; each left out when the level has no such wheel (gl-001 …
    /// gl-005 have no geared wheel).
    private mutating func refuseWheelKinds(_ level: GradientLocksmithLevel) {
        for kind in [WheelKind.fixed, WheelKind.geared] {
            if let wheel = level.wheels.firstIndex(where: { (lockWheel: LockWheel) -> Bool in lockWheel.kind == kind }),
               wheel <= GradientLocksmithExperienceCore.wheelRange.upperBound {
                refuse("lock.turn", [Double(wheel), 1])
            }
        }
    }

    /// Spends the open level's whole budget alternating a turn pair on one free wheel, then commits, which must fail
    /// the level (`failed noMovesLeft`; the shared `failOnFirstUnsolvedPair`, B2 of feature R03-G07-10).
    ///
    /// The pair is the first of ``GradientLocksmithScenarios/turnPairs(_:)`` whose turned setting
    /// (`GradientLocksmithLock.turned`) the lock does not open (`GradientLocksmithLock.judge`); the start is required
    /// not to open too, so the setting the budget ends on (the start for an even budget, the turned setting for an odd
    /// one) never opens. The level must be at its start (it was just opened). The failed outcome is checked.
    mutating func fail() {
        let level: GradientLocksmithLevel = core.play.level
        let base: LockOffsets = core.playState.offsets
        let remaining: Int = level.budget - core.playState.movesSpent
        failOnFirstUnsolvedPair(Game.turnPairs(level), atStart: base == level.startOffsets,
                                startSolved: GradientLocksmithLock.judge(level, offsets: base).isOpen,
                                solvesAfter: { (move: LockMove) -> Bool? in
                                    let turned: LockOffsets = GradientLocksmithLock.turned(
                                        level, offsets: base, wheel: move.wheel, by: move.direction)
                                    return GradientLocksmithLock.judge(level, offsets: turned).isOpen
                                },
                                command: Game.command, remaining: remaining, failedCode: PuzzleCoreParts.failedCode)
    }

    /// The longest legal sweep of the open level: the nudge `lock.turn [w0, 1]` and its inverse alternated while the
    /// budget allows (the first turn after `firstSteps` steps, the others 1 step apart; the shared `sweepFirstPair`,
    /// B2 of feature R03-G07-10); no commit, so nothing is judged. The level must be at its start.
    mutating func sweep(firstSteps: Int = 1) {
        let level: GradientLocksmithLevel = core.play.level
        let remaining: Int = level.budget - core.playState.movesSpent
        sweepFirstPair(Game.turnPairs(level), atStart: core.playState.offsets == level.startOffsets,
                       command: Game.command, remaining: remaining, firstSteps: firstSteps)
    }

    /// Plays the open level `number`'s certified turns in wheel order with ``compatibilityTurns(_:movesLeft:)`` (else
    /// the witness's order), then commits, which must solve the level (each turn and the commit 1 step apart, through
    /// the shared `playWitness`, S1). The level must be at its start (it was just opened).
    mutating func setToTarget(_ number: Int) {
        guard let entry = catalogEntry(number), core.levelID == entry.level.id else {
            require(false)
            return
        }
        require(core.playState.offsets == entry.level.startOffsets)
        let movesLeft: Int = entry.level.budget - core.playState.movesSpent
        let turns: [GradientLocksmithScenarios.Command] = Self.compatibilityTurns(entry, movesLeft: movesLeft).map {
            (move: LockMove) -> GradientLocksmithScenarios.Command in Game.command(move)
        }
        playWitness(turns, firstSteps: 1, gap: 1, solvedCode: PuzzleCoreParts.solvedCode)
    }
}
#endif
