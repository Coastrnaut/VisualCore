// BesselFountainScenarios — feature R03-G07-10 (T-R03G0710-017, research R3/R3a) (spec Clarifications Q2, Q3 and
// the clarify answer on legality; data-model.md §Fountain scenario game; contracts/api.md; analysis A5). The scenario
// manifest the verification runner plays for Bessel Fountain, a round-three game, all short (owner rule of
// 2026-11-13). As Gradient Locksmith's, this file holds only the game's moves: the manifest assembly, the nine
// standard scenarios and the acceptance and fault dispatches are the shared `ArchivedScenarioBuilder` over the
// `ArchivedScenarioMoving` conformance below (VisualCoreExperience; owner reuse ruling of 2026-12-03), on the shared
// `ArchivedScenarioPlan` and `ScenarioScript`. Every scenario is prepared with seed 0, which opens bf-001 fresh (every
// seed does, R03-G07-08).
//
// Names (research R3a), all read from the open level at its start setting (every move below that uses them is sent
// right after the level was opened): the witness w of a level is its curriculum entry's certified `steps:
// [FountainMove]` (analysis A5), each step as `fountain.step [slot, dial, direction]` (dial 0 the mode dial, 1 the
// level dial), then `play.commit`; its tick is the engine's step index, which never decreases, so no step is stale.
// f is w's first step (legal from the start, since the witness starts there) and s its slot; the nudge is f and its
// inverse (the same slot and dial, the opposite direction) is the nudge back. bf-001's witness is the one step
// `fountain.step [0, 1, 1]`. 141 scenarios, in this order:
//   - the nine standard ones: launch-first-frame (initial digest), input-response (bf-001's first witness step, its
//     second or else the first's inverse, and an undo, 10 steps apart), completion (bf-001's witness and
//     `play.commit`, `level-solved`), rejection (only refused actions: values outside the declared ranges, fractional
//     values `r03-g07.not-whole`, wrong value counts, the play's refusals — the mode dial of an amplitude slot
//     `modeLocked`, direction 0 `badDirection`, a slot past the basin `unknownControl`, nothing to undo or redo — a
//     locked `level.open`, watching without a kept solution `r03-g07.no-solution`; never an undeclared control),
//     save-restore and reset (input-response's entries; final digest, reset digest), suspend-resume,
//     teardown-reentry (5 cycles) and cancel-prepare (no entries). The rejection scenario plays on the opening and
//     must end at the initial digest with refused actions only, so it cannot reach another level or accept a step
//     first. Its level-dependent refusals are read from the open level (`refuseSlotKinds`, `refuseStepLimits`) and
//     each is sent only when bf-001 offers it. Left out, with the reason (never invented):
//       `fixedSlot`       bf-001 (like bf-002 … bf-005, the whole reachable set) has one amplitude slot and no fixed
//                         slot, so no step of a fixed slot exists on a reachable level;
//       `levelLimit`      bf-001 starts at level 0 with L 1: both level steps stay within ±L (bf-005, at level 2 with
//                         L 2, would offer it, but the rejection scenario cannot reach bf-005);
//       `pumpOverrun`     bf-001 has P 1 = L with one slot, so a level step that keeps |level| ≤ L never takes
//                         Σ |level| above P; the same holds on bf-002 … bf-005 (one slot each, P = L), so no reachable
//                         level offers it at all;
//       `budgetExhausted` and `levelEnded` need accepted steps or a commit first, so not in a refused-only scenario;
//       `staleTick`       cannot be sent (the engine stamps the step index);
//   - `full-playthrough`: bf-001, bf-002 and bf-003 won by their certified witnesses and `play.commit`, with
//     `level.open` between them, outcome `level-solved`;
//   - `hero`: bf-001 won; outcome `level-solved` and the frame probes of ``BesselFountainFrameProbes``;
//   - `acceptance-01` … `acceptance-80`: one per archived row R03-G07-S001 … S080 (docs/archive/planning/rounds/
//     round3.md §R03-G07, lines 8417 … 8496), named and titled by ``BesselFountainScenarios/plan``. Row r keeps its
//     archived condition and its archived level, seed and config group as text, but runs on level (r − 1) mod 5 + 1
//     (research R3: every seed opens bf-001, levels open only after the one before is solved and the checked restore
//     refuses a locked level, so only the levels reachable in at most four certified wins are scripted). It first wins
//     the levels before its level by their witnesses and `play.commit`, opens its level with `level.open`, then plays
//     the analog of its condition (research R3a):
//       Load/reset        f, `play.restart`: the digest right after `level.open` again;
//       Win               w, `play.commit`: `level-solved`;
//       Failure           a step and its inverse alternated until the budget is spent, `play.commit`:
//                         `level-failed`, through the shared B2 `failOnFirstUnsolvedPair` over
//                         ``BesselFountainScenarios/stepPairs(_:first:)`` (f's pair first): the first pair whose step
//                         applies from the start and leaves the fountain down (the start never rises, R03-G07-01's
//                         `startRises` refusal). On bf-001 f `[0, 1, 1]` is the witness itself and the budget 5 is
//                         odd, so the pair is `[0, 1, −1]` / `[0, 1, 1]`. Where no pair from the start qualifies — on
//                         bf-005 (rows 15 and 75) the only legal step from level 2 (L 2) is f `[0, 1, −1]`, which
//                         raises the fountain — the failure walks first: the shortest legal path (breadth-first in
//                         the puzzle's move order) to a setting that, like its pair's moved setting, stays down, then
//                         that pair alternated for the rest of the budget and `play.commit` (the shared
//                         `spendAndFail`, S2); on bf-005 `[0, 1, −1]` twice to level 0, then `[0, 1, −1]` /
//                         `[0, 1, 1]` three times, ending at level −1 with the budget spent;
//       Undo/redo         f, `play.undo`, `play.redo`, the inverse, then `play.redo` refused (`r03-g07.nothingToRedo`);
//       Replay            w, `play.commit`, `watch.start [L]`, `watch.step` × the kept solution's action count (its
//                         commit included), one more `watch.step` refused (`r03-g07.watch-end`), `watch.stop`;
//       Gesture           w's steps 0 steps apart, `play.commit`: `level-solved`;
//       Accessibility     `settings.clues [1]`, `hint.next`, then w and `play.commit` (settings and the ladder level
//                         are not digested; one hint does not make the play aided);
//       Graphics          w, `play.commit`; the probes of ``BesselFountainFrameProbes``;
//       Performance       f and its inverse alternated while the budget allows (the shared B2 `sweepFirstPair`), then
//                         ``BesselFountainScenarios/idleSteps`` idle steps;
//       Privacy           `settings.tutorial` 0 and 1, `settings.clues` 0, 1 and 2: the play part unchanged;
//       Backgrounding     f, then idle steps: the digest unchanged (lifecycle: `suspend-resume`);
//       iOS compatibility w's steps stably sorted by (slot, dial), then `play.commit`: `level-solved`, through the
//                         shared B3 `orderedIfLegal`. A slot's mode and level change independently of the other slots,
//                         so where every sorted step applies the list ends on the same setting with the witness's own
//                         step count; it is played only when every step applies from the start
//                         (`BesselFountainPuzzle.apply`: an adjustable slot, the mode dial only on a full slot, ±1,
//                         within ±L and the pump), the list ends on the certified target, the fountain rises there and
//                         the count fits the moves left; where a sorted step is refused (`levelLimit`, `pumpOverrun`)
//                         w's own order (decided here while building, recorded in the entries, never at replay).
//                         bf-001 … bf-005 have one slot and level steps only, so both orders agree on the reachable
//                         levels;
//   - `fault-01` … `fault-50`: one per archived case F001 … F050 (round3.md lines 8501 … 8550), titled by the plan,
//     on level (f − 1) mod 5 + 1 reached the same way, the case's tick count (9 · f) spent as the steps before its
//     injection entry, then the logic part of its mutation (research R3a): "f, idle ticks" for the GL-side and
//     lifecycle kinds, whose rendering part is `BesselFountainFaultTests` on the simulator; `fountain.step [s, 1, 2]`
//     refused (invalid zero tick: a direction beyond the declared range −1 … 1); `fountain.step [s, 1, 0.5]` refused
//     (NaN input payload: JSON carries no NaN; the core refuses it `r03-g07.not-whole`); `fountain.step [−1, 1, 1]`
//     refused (negative parameter, outside the declared range); `fountain.step [4, 1, 1]` (a slot beyond the declared
//     range 0 … 3) and `fountain.step [n, 1, 1]` with n the level's slot count (`r03-g07.unknownControl`, or outside
//     the range for 4 slots) refused (excess object count); w and `play.commit` (end-of-level save); `level.open
//     [101]` and the locked next level refused (level catalog mismatch); `settings.tutorial [0]` with the play
//     unchanged (unavailable optional feature); `play.undo` past the start refused (multiple undo stacks); the full
//     sweep (long procedural scene). A refused injection leaves the digest unchanged.
//
// Every expected result code, digest and outcome is derived by the builder playing these moves on a
// `BesselFountainExperienceCore` exactly as the engine plays them (`ScenarioScript`: each entry's steps through
// `update(step:)`, then the action stamped with the step index, checked by `ExperienceInput.validate` against the
// core's 12 controls first, a refused action changing nothing; digests with the experience id as domain), never
// written by hand. The moves' own invariants (an accepted witness step, a solved or failed commit, a refused
// injection, a level at its start when a step pair is read, a setting that stays down on both sides of the failure's
// pair) are checked while building (`require`): if one does not hold, `manifest(for:)` returns nil and the scenario
// tests fail instead of recording a wrong expectation.
//
// Size: the prefix that reaches bf-00L has one entry per witness step of the levels before it, their commits and
// opens (well under 100 entries); the 141 scenarios stay far under `ScenarioManifest.maxBytes` (4 MiB). The JSON file
// is written by the scenario tests with UPDATE_SCENARIO_MANIFEST=1. Every loop is bounded (levels ≤ 5, witness ≤ 60
// steps, budget ≤ 60, slots ≤ 4, at most 16 moves per setting, the failure walk's search ≤ `walkLimit` settings,
// steps ≤ 450 per entry); deterministic; no clock, no random source.
//
// Shared pieces: the frame probes are a `BackdropFrameProbes` pair (R03-G04-10 L3); `scenarios()`, `manifest(for:)`,
// `open`, `reach`, `watch`, `levelID(number:)` and the script's `refuse` are the `ArchivedScenarioGame` defaults (L2);
// the builder constants, `solvedCode`, `keptActionCount` and the Accessibility prelude are the puzzle-core defaults
// (R03-G05-10 P5); the six moves are forwarded through `moves` (`ArchivedScenarioMoving`); the tail's rejection rows
// are `refuseShared` blocks. The witness win is the S1 lift (`ScenarioScript.playWitness`); the failure and the sweep
// are this feature's B2 lifts (`failOnFirstUnsolvedPair`, `sweepFirstPair`, over S2's `spendAndFail` and
// `sendAlternating`); the iOS-compatibility order is the B3 lift (`orderedIfLegal`).
import Foundation
import BesselFountainCore
import VisualCoreExperience
import VisualCoreSimulation

/// The frame probes of Bessel Fountain (FR-R03G0710-004; spec Clarifications Q3): two points of the backdrop,
/// outside the fitted basin, whose colour class is `dark`. The lit drawing clears to black and draws the radial
/// backdrop around the basin's projected centre (`FountainShading.backdrop`: the look's shared radial gradient, every
/// channel ≤ 0.05 at every tier, `FountainLook.backdropChannelCap`; tier 0 inner (0.010, 0.030, 0.040), outer (0.002,
/// 0.005, 0.008) linear, radius 1, falloff 1.5); the left corners are the farthest from the centre, outside the rim,
/// the sheet, the crowns and the lids and beyond the glow's reach, so they show the outer colour, sRGB luma well below
/// 40 of 255, at every tier (the R03-G07-05 lit stills' dark far backdrop). The presenter's `probes(_:)` must return
/// exactly ``frameProbes`` once the real scene has drawn a frame (none for the fallback), and the manifest's `hero`
/// and Graphics acceptance scenarios expect exactly ``probes``: the runner compares a manifest probe with the colour
/// class it reads at the presenter's probe of the same name, so a probe value is always a `FrameColorClass` raw value.
public enum BesselFountainFrameProbes {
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
/// The shared scenario script played on Bessel Fountain's experience core.
typealias FountainScript = ScenarioScript<BesselFountainExperienceCore>

/// The scenario manifest of Bessel Fountain (see the file header): 141 scenarios built by the shared
/// `ArchivedScenarioBuilder` from the moves below, every expectation derived by play.
///
/// Cost: one build plays a few thousand actions on value copies of the core (milliseconds plus the digests).
/// Deterministic; reads no clock and no random source.
public enum BesselFountainScenarios: ArchivedScenarioMoving {
    /// The experience core the scenarios are played on.
    public typealias Core = BesselFountainExperienceCore

    /// A step of the open level and the step that undoes it (the same slot and dial, the opposite direction).
    typealias StepPair = (move: FountainMove, back: FountainMove)

    /// The experience id the default manifest is written for: "r03-g07.bessel-fountain". Cost: O(1).
    public static let experienceID: String = BesselFountainExperienceCore.exampleExperienceID
    /// The probes the `hero` and Graphics scenarios expect: ``BesselFountainFrameProbes/probes`` (the protocol's
    /// `[String: String]`; the `BackdropFrameProbes` pair is ``BesselFountainFrameProbes/pair``). Cost: O(1).
    public static let frameProbes: [String: String] = BesselFountainFrameProbes.probes

    /// The most settings the failure walk visits before it gives up: 4,096 (a reachable level has at most 5 board
    /// settings; the walk stops at the first qualifying setting, so the bound only caps a malformed level).
    /// Cost: O(1).
    static let walkLimit: Int = 4_096

    /// The archived seeds of rows R03-G07-S001 … S080, verbatim and in row order (round3.md §R03-G07, lines
    /// 8417 … 8496, the seed after "with seed" in each row's second column).
    static let archivedSeeds: [String] = [
        "d27ea3875727", "f68802a6c179", "2279ad49c4fc", "5cbde782fc75", "da6539505b10", "cda58b78aa12",
        "3065fef3df9e", "d6755b5ef11a", "edb8e8c19a80", "29784aba1b75", "2629b3da5a22", "2e16c4f9dc1a",
        "190f60930626", "41119d85947a", "81d1034319f8", "c681a16c53d6", "2f71a9b8675d", "9b91a26ac800",
        "9712bd2fb622", "4d7239facee9", "1cd912e73cde", "dba51e53f603", "413137d88c05", "ebeed63abbbf",
        "b8d21fce3420", "f607d53b7f81", "a6b0c70c04e1", "a51586abe0ca", "4135b524699d", "3f053aa8dd24",
        "9294994ab7d1", "82efded73085", "e7f2198ab237", "fc67d62aa206", "29881002a54a", "bd3133db1691",
        "eb78c4e365b0", "6c10ce909a07", "f7e1d46ab984", "232f937f5ff2", "94c6b74d9259", "48efb482b933",
        "0b086fb82a43", "939032e72aab", "a7aff03e4076", "4800fd9070eb", "d94203e00ac3", "cc1c9e0aaaa4",
        "be4df6b940dc", "d8bcdb2be95c", "382591390442", "18deb5608713", "42d647e81cd5", "50edd6ba106c",
        "4b9e60669512", "83d45f1ac475", "cb0062122783", "803300dc77e5", "2e07226d4d1d", "431acf9bd621",
        "2c9ba9900ab9", "1505a046edb8", "26bc8b5517e1", "f6cc4b723fb2", "6a694b29a8d3", "d7e03a0bff98",
        "f2360b375f58", "995105ae8dee", "9d14560d94e1", "fa7bcbe0b96b", "40033d855f68", "8b490d82e306",
        "c932bb9375d9", "afbd2bfc2eeb", "c84c2d88c1c8", "326cd9351fe6", "88c688a7186d", "07fd4f82065c",
        "e8f8f3a3600b", "dd3d957f6c4d",
    ]

    /// The archived plan of Bessel Fountain: game code "R03-G07", level prefix "bf" (the plan adds the dash:
    /// "bf-001") and the 80 archived seeds of rows S001 … S080 (its names, conditions, kinds, tick counts and titles).
    /// Nil only if the seeds were malformed (they are not; the scenario tests check it), and then ``manifest(for:)``
    /// is nil too. Cost: O(1) after the first read.
    public static let plan: ArchivedScenarioPlan? =
        ArchivedScenarioPlan(gameCode: "R03-G07", levelPrefix: "bf", seeds: archivedSeeds)

    // MARK: Level reads

    /// The curriculum entry of the open level of `script` (its certified witness steps, target and level), or nil
    /// when the catalog has none of that id (never for a prepared core). Cost: O(levels).
    static func openEntry(_ script: ScenarioScript<Core>) -> FountainCurriculumEntry? {
        let id: String = script.core.levelID
        for entry in script.core.session.catalog.entries where entry.level.id == id { return entry }
        return nil
    }

    /// The nudge f of the open level: its witness's first step, or nil when the level is not in the catalog or its
    /// witness is empty (never for the catalog: no level rises at its start). Cost: O(levels).
    static func firstStep(_ script: ScenarioScript<Core>) -> FountainMove? {
        openEntry(script)?.steps.first
    }

    /// The nudge slot s of the open level (f's slot), or 0 when it has no witness (then the nudge itself is refused
    /// and the accepted expectation breaks the script, fail-closed). Cost: O(levels).
    static func nudgeSlot(_ script: ScenarioScript<Core>) -> Int {
        firstStep(script)?.slot ?? 0
    }

    /// The step that undoes `move`: the same slot and dial, the opposite direction. Cost: O(1).
    static func inverse(_ move: FountainMove) -> FountainMove {
        FountainMove(slot: move.slot, dial: move.dial, direction: -move.direction)
    }

    /// The step pairs of `level`, in this order: `first` and its inverse (the nudge pair, when given), then every move
    /// of `BesselFountainPuzzle.moves(in:)` other than `first` (for each adjustable slot in slot order: mode +1, mode
    /// −1 on a full slot, level +1, level −1) with its inverse. A listed step may still be refused from a given
    /// setting (±L, the pump); the shared B2 skips such a pair. Empty only for a level with no adjustable slot and no
    /// `first` (never for the catalog).
    ///
    /// Cost: O(slots) (at most 17 pairs). Deterministic.
    static func stepPairs(_ level: BesselFountainLevel, first: FountainMove?) -> [StepPair] {
        var pairs: [StepPair] = []
        if let first {
            pairs.append((move: first, back: inverse(first)))
        }
        let puzzle: BesselFountainPuzzle = BesselFountainPuzzle(level: level)
        for move in puzzle.moves(in: level.startSetting) where move != first {
            pairs.append((move: move, back: inverse(move)))
        }
        return pairs
    }

    /// A step as its control and values: `fountain.step [slot, dial, direction]` (dial 0 the mode dial, 1 the level
    /// dial). Cost: O(1).
    static func command(_ move: FountainMove) -> Command {
        ("fountain.step", [Double(move.slot), move.dial == .mode ? 0 : 1, Double(move.direction)])
    }

    /// The failure walk of `level` from `start` with `remaining` moves left, for a level where no step pair from the
    /// start stays down (see the file header, Failure): the shortest legal path (breadth-first over the settings the
    /// puzzle's moves reach, in `BesselFountainPuzzle.moves(in:)` order, at most `remaining` steps and ``walkLimit``
    /// settings) to the first setting that stays down and has a pair of `pairs` whose step applies there and stays
    /// down too, with that pair. Nil when no such setting is found. Intermediate settings may rise: no commit is sent
    /// on the way, so nothing is judged until the budget is spent.
    ///
    /// Cost: O(walkLimit · (moves + pairs) · judgement) at most; on a reachable level a few settings. Deterministic.
    static func failureWalk(_ level: BesselFountainLevel, from start: FountainSetting, remaining: Int,
                            pairs: [StepPair]) -> (path: [FountainMove], pair: StepPair)? {
        let puzzle: BesselFountainPuzzle = BesselFountainPuzzle(level: level)
        var frontier: [(setting: FountainSetting, path: [FountainMove])] = [(setting: start, path: [])]
        var seen: Set<FountainSetting> = [start]
        var index: Int = 0
        while index < frontier.count && index < walkLimit {
            let node: (setting: FountainSetting, path: [FountainMove]) = frontier[index]
            index += 1
            if !puzzle.isSolved(node.setting) {
                for pair in pairs {
                    if let moved = puzzle.apply(pair.move, to: node.setting), !puzzle.isSolved(moved) {
                        return (path: node.path, pair: pair)
                    }
                }
            }
            guard node.path.count < remaining else { continue }
            for move in puzzle.moves(in: node.setting) {
                if let next = puzzle.apply(move, to: node.setting), !seen.contains(next) {
                    seen.insert(next)
                    frontier.append((setting: next, path: node.path + [move]))
                }
            }
        }
        return nil
    }

    // MARK: Protocol values

    /// A script on the opening (bf-001 fresh); nil when the bundled catalog does not load. Cost: one catalog read
    /// (cached per process).
    public static func opening(id: ExperienceID) -> ScenarioScript<Core>? {
        FountainScript.fountainOpening(id: id)
    }

    /// The nudge, one accepted step: f, the open level's first witness step (`fountain.step [0, 1, 1]` on bf-001);
    /// `fountain.step [0, 1, 0]` (refused `badDirection`, fail-closed) when the level has no witness.
    /// Cost: O(levels).
    public static func nudge(_ script: ScenarioScript<Core>) -> Command {
        guard let first = firstStep(script) else { return ("fountain.step", [0, 1, 0]) }
        return command(first)
    }

    /// The nudge's inverse, the divergent step after an undo and a redo: f with the opposite direction
    /// (`fountain.step [0, 1, −1]` on bf-001); refused like ``nudge(_:)`` when the level has no witness.
    /// Cost: O(levels).
    public static func nudgeBack(_ script: ScenarioScript<Core>) -> Command {
        guard let first = firstStep(script) else { return ("fountain.step", [0, 1, 0]) }
        return command(inverse(first))
    }

    /// The invalid zero tick injection: `fountain.step [s, 1, 2]` (a direction beyond the declared range −1 … 1).
    /// Cost: O(levels).
    public static func zeroTickInjections(_ script: ScenarioScript<Core>) -> [Command] {
        [("fountain.step", [Double(nudgeSlot(script)), 1, 2])]
    }

    /// The NaN payload injection: `fountain.step [s, 1, 0.5]` (JSON carries no NaN; `r03-g07.not-whole`).
    /// Cost: O(levels).
    public static func nanInjections(_ script: ScenarioScript<Core>) -> [Command] {
        [("fountain.step", [Double(nudgeSlot(script)), 1, 0.5])]
    }

    /// The negative parameter injection: `fountain.step [−1, 1, 1]` (outside the declared range). Cost: O(1).
    public static func negativeInjections(_ script: ScenarioScript<Core>) -> [Command] {
        [("fountain.step", [-1, 1, 1])]
    }

    /// The excess object count injections: `fountain.step [4, 1, 1]` (a slot beyond the declared range 0 … 3) and
    /// `fountain.step [n, 1, 1]` with n the open level's slot count (`r03-g07.unknownControl`, or outside the range
    /// for 4 slots). Cost: O(1).
    public static func excessInjections(_ script: ScenarioScript<Core>) -> [Command] {
        [("fountain.step", [4, 1, 1]), ("fountain.step", [Double(script.core.play.level.slots.count), 1, 1])]
    }

    // MARK: Protocol moves

    /// The six moves, each the script's own (see the script's `win(_:firstSteps:gap:)`, `playInput()`,
    /// `playRejections()`, `fail()`, `sweep(firstSteps:)` and `setToTarget(_:)`); the protocol members `win`,
    /// `playInput`, `playRejections`, `fail`, `sweep` and `setToTarget` forward to them (`ArchivedScenarioMoving`).
    /// Cost: O(1).
    public static let moves: ArchivedScenarioMoves<Core> = ArchivedScenarioMoves(
        win: { (script: inout FountainScript, number: Int, firstSteps: Int, gap: Int) in
            script.win(number, firstSteps: firstSteps, gap: gap)
        },
        playInput: { (script: inout FountainScript) in script.playInput() },
        playRejections: { (script: inout FountainScript) in script.playRejections() },
        fail: { (script: inout FountainScript) in script.fail() },
        sweep: { (script: inout FountainScript, firstSteps: Int) in script.sweep(firstSteps: firstSteps) },
        setToTarget: { (script: inout FountainScript, number: Int) in script.setToTarget(number) })
}

/// Bessel Fountain's moves on a shared scenario script: the opening, catalog lookups, witness play, the rejection set
/// and the analogs that depend on the level (see the file header of `BesselFountainScenarios.swift`).
///
/// Cost: O(slots) per action (one judgement per commit) plus a digest when recorded. Deterministic.
extension ScenarioScript where Core == BesselFountainExperienceCore {
    /// The scenario game whose helpers the moves use.
    private typealias Game = BesselFountainScenarios

    /// A script on the opening (bf-001 fresh, as `prepare(seed:)` gives for every seed); nil when the bundled catalog
    /// does not load or has no bf-001. Cost: one catalog read (cached per process). Deterministic.
    static func fountainOpening(id: ExperienceID) -> FountainScript? {
        guard let catalog = try? BesselFountainGame.loadCatalog(),
              let session = PuzzleSession<BesselFountainGame>.opening(catalog: catalog) else { return nil }
        return FountainScript(id: id, core: BesselFountainExperienceCore(session: session))
    }

    /// The certified witness steps of `entry` as `fountain.step [slot, dial, direction]` commands, in witness order
    /// (analysis A5; the commit is sent by the shared `playWitness`). Cost: O(steps).
    static func witnessSteps(_ entry: FountainCurriculumEntry) -> [BesselFountainScenarios.Command] {
        entry.steps.map { (move: FountainMove) -> BesselFountainScenarios.Command in Game.command(move) }
    }

    /// The witness steps of `entry` stably sorted by (slot, dial), the mode dial before the level dial (steps of one
    /// slot and dial keep their witness order). Cost: O(steps · log steps).
    static func slotDialOrderSteps(_ entry: FountainCurriculumEntry) -> [FountainMove] {
        let indexed: [(index: Int, move: FountainMove)] = entry.steps.enumerated().map {
            (pair: (offset: Int, element: FountainMove)) -> (index: Int, move: FountainMove) in
            (index: pair.offset, move: pair.element)
        }
        let sorted: [(index: Int, move: FountainMove)] = indexed.sorted {
            (lhs: (index: Int, move: FountainMove), rhs: (index: Int, move: FountainMove)) -> Bool in
            let lhsDial: Int = lhs.move.dial == .mode ? 0 : 1
            let rhsDial: Int = rhs.move.dial == .mode ? 0 : 1
            if lhs.move.slot != rhs.move.slot { return lhs.move.slot < rhs.move.slot }
            if lhsDial != rhsDial { return lhsDial < rhsDial }
            return lhs.index < rhs.index
        }
        return sorted.map { (item: (index: Int, move: FountainMove)) -> FountainMove in item.move }
    }

    /// The iOS-compatibility steps of `entry` with `movesLeft` moves left (the shared B3 `orderedIfLegal`):
    /// ``slotDialOrderSteps(_:)`` when the sorted list keeps the witness's count, fits `movesLeft`, every step applies
    /// from the start setting (`BesselFountainPuzzle.apply`) and they end on the certified target, where the fountain
    /// rises; else the witness's own steps. Cost: O(steps · (slots + modes)) plus one judgement.
    static func compatibilitySteps(_ entry: FountainCurriculumEntry, movesLeft: Int) -> [FountainMove] {
        let ordered: [FountainMove] = slotDialOrderSteps(entry)
        let puzzle: BesselFountainPuzzle = BesselFountainPuzzle(level: entry.level)
        return Self.orderedIfLegal(
            ordered, fallback: entry.steps, start: entry.level.startSetting, movesLeft: movesLeft,
            precheck: ordered.count == entry.steps.count,
            apply: { (move: FountainMove, setting: FountainSetting) -> FountainSetting? in
                puzzle.apply(move, to: setting)
            },
            reached: { (setting: FountainSetting) -> Bool in setting == entry.target && puzzle.isSolved(setting) })
    }

    /// The catalog entry of level `number` (id "bf-" and three digits), or nil. Cost: O(levels).
    func catalogEntry(_ number: Int) -> FountainCurriculumEntry? {
        let id: String = FountainProgress.id(of: number)
        for entry in core.session.catalog.entries where entry.level.id == id { return entry }
        return nil
    }

    /// Whether the open level is at its start: the start setting and no move spent (it was just opened).
    /// Cost: O(slots).
    private var atStart: Bool {
        core.playState.setting == core.play.level.startSetting && core.playState.movesSpent == 0
    }

    /// Wins the open level `number` by its certified witness (the first step after `firstSteps` steps, the others
    /// `gap` steps apart) and `play.commit`, which must solve it (the shared `playWitness`, S1).
    mutating func win(_ number: Int, firstSteps: Int = 1, gap: Int = 1) {
        guard let entry = catalogEntry(number), core.levelID == entry.level.id else {
            require(false)
            return
        }
        let steps: [BesselFountainScenarios.Command] = Self.witnessSteps(entry)
        require(steps.count == entry.stepCount)
        playWitness(steps, firstSteps: firstSteps, gap: gap, solvedCode: PuzzleCoreParts.solvedCode)
    }

    /// The input entries of bf-001: its witness's first step, its second (or, for a one-step witness such as
    /// bf-001's `fountain.step [0, 1, 1]`, the first step's inverse `fountain.step [0, 1, −1]`) and an undo,
    /// ``BesselFountainScenarios/inputGap`` steps apart; the play stays playing (no commit).
    mutating func playInput() {
        guard let entry = catalogEntry(1), let first = entry.steps.first else {
            require(false)
            return
        }
        let second: FountainMove = entry.steps.count > 1 ? entry.steps[1] : Game.inverse(first)
        let gap: Int = BesselFountainScenarios.inputGap
        for move in [first, second] {
            let command: BesselFountainScenarios.Command = Game.command(move)
            send(command.control, command.values, steps: gap, expect: .accepted)
        }
        send("play.undo", steps: gap, expect: .accepted)
        require(core.outcome == nil)
    }

    /// The rejection entries on the opening (see the file header): each must be refused, so the digest stays the
    /// initial one. Values that depend on the level (the nudge slot s, a fixed slot, an amplitude slot, a level step
    /// beyond ±L or over the pump, a slot past the basin) are read from bf-001; the ones its level lacks are left out
    /// (on bf-001: `fixedSlot`, `levelLimit` and `pumpOverrun` are not in its manifest).
    mutating func playRejections() {
        let level: BesselFountainLevel = core.play.level
        let slots: Int = level.slots.count
        guard let first = Game.firstStep(self) else {
            require(false)
            return
        }
        let s: Double = Double(first.slot)
        // Values outside the declared ranges (the engine refuses them `action.out-of-range`).
        refuse("fountain.step", [4, 1, 1])
        refuse("fountain.step", [-1, 1, 1])
        refuse("fountain.step", [s, 2, 1])
        refuse("fountain.step", [s, -1, 1])
        refuse("fountain.step", [s, 1, 2])
        refuse("fountain.step", [s, 1, -2])
        refuseShared(.tailRanges(negativeSettings: true))
        // Fractional values inside the ranges (the core refuses them `r03-g07.not-whole`).
        refuse("fountain.step", [0.5, 1, 1])
        refuse("fountain.step", [s, 0.5, 1])
        refuse("fountain.step", [s, 1, 0.5])
        refuseShared(.tailFractions)
        // The play's own refusals (`r03-g07.<reason>`): a fixed slot (`fixedSlot`), the mode dial of an amplitude slot
        // (`modeLocked`), each left out when the level has no such slot (bf-001 has no fixed slot); direction 0
        // (`badDirection`); a slot past the basin (`unknownControl`); a level step beyond ±L (`levelLimit`) and over
        // the pump (`pumpOverrun`), each left out when no step of the start setting gives it (bf-001: neither);
        // nothing to undo or redo.
        refuseSlotKinds(level)
        refuse("fountain.step", [s, 1, 0])
        if slots <= BesselFountainExperienceCore.slotRange.upperBound {
            refuse("fountain.step", [Double(slots), 1, 1])
        }
        refuseStepLimits(level)
        refuseShared(.emptyHistory)
        // The adapter's refusals: a locked level (`r03-g07.locked`), watching without a kept solution
        // (`r03-g07.no-solution`).
        refuseShared(.adapter(lastLevel: true))
        // Wrong value counts (the engine refuses them `action.wrong-value-count`).
        refuse("fountain.step")
        refuse("fountain.step", [s])
        refuse("fountain.step", [s, 1])
        refuse("fountain.step", [s, 1, 1, 1])
        refuseShared(.tailValueCounts(hint: true))
    }

    /// The `fixedSlot` and `modeLocked` refusals of `level`: a level step +1 of its first fixed slot and a mode step
    /// +1 of its first amplitude slot; each left out when the level has no such slot within the declared slot range
    /// (bf-001 … bf-005 have no fixed slot).
    private mutating func refuseSlotKinds(_ level: BesselFountainLevel) {
        let upper: Int = BesselFountainExperienceCore.slotRange.upperBound
        if let slot = level.slots.firstIndex(where: { (item: FountainSlot) -> Bool in item.kind == .fixed }),
           slot <= upper {
            refuse("fountain.step", [Double(slot), 1, 1])
        }
        if let slot = level.slots.firstIndex(where: { (item: FountainSlot) -> Bool in item.kind == .amplitude }),
           slot <= upper {
            refuse("fountain.step", [Double(slot), 0, 1])
        }
    }

    /// The `levelLimit` and `pumpOverrun` refusals of `level` at the current setting: for each reason, the first level
    /// step (adjustable slots in slot order, direction +1 then −1) that `BesselFountainPlay.stepped` refuses with it;
    /// each left out when no level step gives it (bf-001 at its start: neither). The budget is untouched at the start,
    /// so the play refuses such a step with exactly that reason.
    private mutating func refuseStepLimits(_ level: BesselFountainLevel) {
        let setting: FountainSetting = core.playState.setting
        for reason in [FountainRejectReason.levelLimit, FountainRejectReason.pumpOverrun] {
            var found: (slot: Int, direction: Int)?
            for slot in level.adjustableSlots where found == nil {
                for direction in [1, -1] where found == nil {
                    let result: Result<FountainSetting, FountainRejectReason> = BesselFountainPlay.stepped(
                        level, setting: setting, slot: slot, dial: .level, direction: direction)
                    if case .failure(let refused) = result, refused == reason {
                        found = (slot: slot, direction: direction)
                    }
                }
            }
            if let step = found {
                refuse("fountain.step", [Double(step.slot), 1, Double(step.direction)])
            }
        }
    }

    /// Spends the open level's whole budget alternating a step pair, then commits, which must fail the level (`failed
    /// noMovesLeft`). The pair is the first of ``BesselFountainScenarios/stepPairs(_:first:)`` (the nudge pair first)
    /// whose step applies from the start setting and leaves the fountain down (the shared B2
    /// `failOnFirstUnsolvedPair`, which also requires the level at its start and down there). Where no pair from the
    /// start qualifies (bf-005), the failure walk ``BesselFountainScenarios/failureWalk(_:from:remaining:pairs:)``
    /// first steps to a setting that stays down with such a pair (each step accepted, 1 step apart), then the shared
    /// `spendAndFail` alternates that pair for the rest of the budget and commits; no walk found marks the script
    /// broken. The failed outcome is checked either way.
    mutating func fail() {
        let level: BesselFountainLevel = core.play.level
        let start: FountainSetting = core.playState.setting
        let puzzle: BesselFountainPuzzle = BesselFountainPuzzle(level: level)
        let pairs: [BesselFountainScenarios.StepPair] = Game.stepPairs(level, first: Game.firstStep(self))
        let remaining: Int = level.budget - core.playState.movesSpent
        let solvesAfter: (FountainMove) -> Bool? = { (move: FountainMove) -> Bool? in
            puzzle.apply(move, to: start).map { (moved: FountainSetting) -> Bool in puzzle.isSolved(moved) }
        }
        let fromStart: Bool = pairs.contains { (pair: BesselFountainScenarios.StepPair) -> Bool in
            solvesAfter(pair.move) == false
        }
        if fromStart || !atStart || puzzle.isSolved(start) {
            failOnFirstUnsolvedPair(pairs, atStart: atStart, startSolved: puzzle.isSolved(start),
                                    solvesAfter: solvesAfter, command: Game.command, remaining: remaining,
                                    failedCode: PuzzleCoreParts.failedCode)
            return
        }
        guard let walk = Game.failureWalk(level, from: start, remaining: remaining, pairs: pairs) else {
            require(false)
            return
        }
        for move in walk.path {
            let command: BesselFountainScenarios.Command = Game.command(move)
            send(command.control, command.values, steps: 1, expect: .accepted)
        }
        spendAndFail(Game.command(walk.pair.move), Game.command(walk.pair.back), count: remaining - walk.path.count,
                     failedCode: PuzzleCoreParts.failedCode)
    }

    /// The longest legal sweep of the open level: the nudge f and its inverse alternated while the budget allows (the
    /// first step after `firstSteps` steps, the others 1 step apart; the shared B2 `sweepFirstPair` over
    /// ``BesselFountainScenarios/stepPairs(_:first:)``, whose first pair is the nudge pair, legal from the start since
    /// the witness starts there, and its inverse legal from the moved setting since it returns to the start); no
    /// commit, so nothing is judged. The level must be at its start.
    mutating func sweep(firstSteps: Int = 1) {
        let level: BesselFountainLevel = core.play.level
        let pairs: [BesselFountainScenarios.StepPair] = Game.stepPairs(level, first: Game.firstStep(self))
        let remaining: Int = level.budget - core.playState.movesSpent
        sweepFirstPair(pairs, atStart: atStart, command: Game.command, remaining: remaining, firstSteps: firstSteps)
    }

    /// Plays the open level `number`'s certified steps in (slot, dial) order with
    /// ``compatibilitySteps(_:movesLeft:)`` (else the witness's order), then commits, which must solve the level (each
    /// step and the commit 1 step apart, through the shared `playWitness`, S1). The level must be at its start (it was
    /// just opened).
    mutating func setToTarget(_ number: Int) {
        guard let entry = catalogEntry(number), core.levelID == entry.level.id else {
            require(false)
            return
        }
        require(atStart)
        let movesLeft: Int = entry.level.budget - core.playState.movesSpent
        let steps: [BesselFountainScenarios.Command] = Self.compatibilitySteps(entry, movesLeft: movesLeft).map {
            (move: FountainMove) -> BesselFountainScenarios.Command in Game.command(move)
        }
        playWitness(steps, firstSteps: 1, gap: 1, solvedCode: PuzzleCoreParts.solvedCode)
    }
}
#endif
