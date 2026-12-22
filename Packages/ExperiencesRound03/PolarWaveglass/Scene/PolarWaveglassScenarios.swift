// PolarWaveglassScenarios — feature R03-G09-10 T-R03G0910-021 (agent D) (FR-R03G0910-005; spec Clarifications Q2 and
// Q3; research R3, R3a; data-model.md; contracts/api.md). The scenario manifest the verification runner plays for
// Polar Waveglass, a round-three game, all short (owner rule of 2026-11-13). As Phase Prism's, this file holds only
// the game's moves: the manifest assembly, the nine standard scenarios and the acceptance and fault dispatches are the
// shared `ArchivedScenarioBuilder` over the `ArchivedScenarioMoving` conformance below (VisualCoreExperience; owner
// reuse ruling of 2026-12-03), on the shared `ArchivedScenarioPlan` and `ScenarioScript`. Every scenario is prepared
// with seed 0, which opens pw-001 fresh (every seed does, R03-G09-08).
//
// Names (research R3a), all read from the open level at its start setting (every move below that uses them is sent
// right after the level was opened): the witness w of a level is its curriculum entry's certified `moves:
// [PolarWaveglassPuzzle.Move]`, a move of lens i's dial `<dial>` (petals, amplitude or twist) in direction d (±1) as
// `polar.<dial> [i, d]`, then `play.commit`; its tick is the engine's step index, which never decreases. f is w's
// first move (legal from the start, since the witness starts there) and f⁻¹ the same dial with the opposite
// direction; the nudge is f and the nudge back f⁻¹. pw-001's witness is `polar.twist [0, −1]` twice. 141 scenarios,
// in this order:
//   - the nine standard ones: launch-first-frame (initial digest), input-response (pw-001's first witness move, its
//     second or else the first's inverse, and an undo, 10 steps apart), completion (pw-001's witness and
//     `play.commit`, `level-solved`), rejection (only refused actions: values outside the declared ranges, fractional
//     values `r03-g09.not-whole`, wrong value counts, the play's refusals — a dial that cannot turn `fixedDial`,
//     direction 0 `badDirection`, a lens past the level `unknownControl`, nothing to undo or redo — a locked
//     `level.open` `r03-g09.locked`, watching without a kept solution `r03-g09.no-solution`; never an undeclared
//     control), save-restore and reset (input-response's entries; final digest, reset digest), suspend-resume,
//     teardown-reentry (5 cycles) and cancel-prepare (no entries). The rejection scenario plays on the opening and
//     must end at the initial digest with refused actions only. Its level-dependent refusals are read from the open
//     level (`refuseDialKinds`): on pw-001 the fixed petals and the fixed amplitude of lens 0 (`polar.petals [0, 1]`,
//     `polar.amplitude [0, 1]`, allowed lists of one entry), its twist turning. Polar's opening tick is `nil`
//     (`PolarWaveglassPlay.tick`, R03-G09-08 "tick null") and a refusal keeps it, so the play's refusals reach their
//     rule at step 0 and no idle step comes before them (unlike Phase Prism's, whose opening tick is 0). Left out,
//     with the reason (never invented; the scenario tests carry the same reasons as the shared C2 `rejectionCarries`
//     `leftOut`):
//       `budgetExhausted` needs the budget spent by accepted moves first; pinned by the Failure analog instead;
//       `levelEnded`      needs a solved level first, so not in a refused-only scenario;
//       `staleTick`       cannot be sent (the engine stamps the step index);
//   - `full-playthrough`: pw-001, pw-002 and pw-003 won by their certified witnesses and `play.commit`, with
//     `level.open` between them, outcome `level-solved`;
//   - `hero`: pw-001 won; outcome `level-solved` and the frame probes of ``PolarWaveglassFrameProbes``;
//   - `acceptance-01` … `acceptance-80`: one per archived row R03-G09-S001 … S080 (docs/archive/planning/rounds/
//     round3.md §5.9.9 of R03-G09, lines 10547 … 10626), named and titled by ``PolarWaveglassScenarios/plan``. Row r
//     keeps its archived condition and its archived level, seed and config group as text, but runs on level
//     (r − 1) mod 5 + 1 (research R3: every seed opens pw-001, levels open only after the one before is solved and
//     the checked restore refuses a locked level, so only the levels reachable in at most four certified wins are
//     scripted). It first wins the levels before its level by their witnesses and `play.commit`, opens its level with
//     `level.open`, then plays the analog of its condition (research R3a):
//       Load/reset        f, `play.restart`: the digest right after `level.open` again;
//       Win               w, `play.commit`: `level-solved`;
//       Failure           open-ended (Clarifications Q2; Polar's play never fails a level: a commit that does not
//                         solve is `failedCommit(PolarJudgement)` and play stays open): the shared D1
//                         `failOpenOnFirstUnsolvedPair` over the pairs (f, f⁻¹) and (f⁻¹, f) — the first whose move
//                         applies from the start and leaves the rim unsolved (C5), alternated over the whole remaining
//                         budget (S2), `play.commit` accepted with no outcome and the play's `failedCommit`, then the
//                         pair's move once more, refused `r03-g09.budgetExhausted`. Never `level-failed`, so neither
//                         B2 `failOnFirstUnsolvedPair` nor S2 `spendAndFail` is used. pw-001 f (twist 2 → 1) and
//                         pw-002 f (amplitude 1 → 2) leave the rim unsolved, so their pair is (f, f⁻¹) (on pw-001 six
//                         alternations end on twist 2, then `polar.twist [0, −1]` is refused); on pw-003 … pw-005 f
//                         solves, so the pair is (f⁻¹, f);
//       Undo/redo         f, `play.undo`, `play.redo`, f⁻¹, then `play.redo` refused (`r03-g09.nothingToRedo`);
//       Replay            w, `play.commit`, `watch.start [L]`, `watch.step` × the kept solution's action count (its
//                         commit included), one more `watch.step` refused (`r03-g09.watch-end`), `watch.stop`;
//       Gesture           w's moves 1 step apart (one action per tick: the play refuses a tick at or below its last,
//                         `staleTick`), `play.commit`: `level-solved`;
//       Accessibility     `settings.clues [1]`, `hint.next`, then w and `play.commit` (settings and the ladder level
//                         are not digested; one hint does not make the play aided);
//       Graphics          w, `play.commit`; the probes of ``PolarWaveglassFrameProbes``;
//       Performance       f and f⁻¹ alternated while the budget allows (the shared B2 `sweepFirstPair`), then
//                         ``PolarWaveglassScenarios/idleSteps`` idle steps;
//       Privacy           `settings.tutorial` 0 and 1, `settings.clues` 0, 1 and 2: the play part unchanged;
//       Backgrounding     f, then idle steps: the digest unchanged (lifecycle: `suspend-resume`);
//       iOS compatibility w's moves stably sorted by (lens, dial) — petals 0, amplitude 1, twist 2 — moves of one dial
//                         in witness order (the shared C4 `ScenarioScript.stablySorted`), then `play.commit`:
//                         `level-solved`, through the shared B3 `orderedIfLegal`: played only when every sorted move
//                         applies in order from the start (`PolarWaveglassPuzzle.apply`), the list keeps the witness's
//                         count, fits the moves left and ends on the certified target, where the rim is solved; else
//                         w's own order (decided here while building, recorded in the entries, never at replay);
//   - `fault-01` … `fault-50`: one per archived case F001 … F050 (round3.md lines 10631 … 10680), titled by the plan,
//     on level (f − 1) mod 5 + 1 reached the same way, the case's tick count (9 · f) spent as the steps before its
//     injection entry, then the logic part of its mutation (research R3a): "f, idle ticks" for the GL-side and
//     lifecycle kinds, whose rendering part is `PolarWaveglassFaultTests` on the simulator; on f's dial with l f's
//     lens (lens 0 on every reachable level): `polar.<dial> [l, 2]` refused (invalid zero tick: a direction beyond
//     the declared range −1 … 1, `action.out-of-range`); `polar.<dial> [l, 0.5]` refused (NaN input payload: JSON
//     carries no NaN; the core refuses it `r03-g09.not-whole`); `polar.<dial> [−1, 1]` refused (negative parameter,
//     `action.out-of-range`); `polar.<dial> [4, 1]` (a lens beyond the declared range 0 … 3, `action.out-of-range`)
//     and `polar.<dial> [n, 1]` with n the level's lens count (`r03-g09.unknownControl`; n is 1 on every reachable
//     level) refused (excess object count); w and `play.commit` (end-of-level save); `level.open [101]` and the locked
//     next level refused (level catalog mismatch); `settings.tutorial [0]` with the play unchanged (unavailable
//     optional feature); `play.undo` past the start refused (multiple undo stacks); the full sweep (long procedural
//     scene). A refused injection leaves the digest unchanged.
//
// Every expected result code, digest and outcome is derived by the builder playing these moves on a
// `PolarWaveglassExperienceCore` exactly as the engine plays them (`ScenarioScript`: each entry's steps through
// `update(step:)`, then the action stamped with the step index, checked by `ExperienceInput.validate` against the
// core's 14 controls first, a refused action changing nothing; digests with the experience id as domain), never
// written by hand. The moves' own invariants (an accepted witness move, a solved commit, an open failed commit, a
// refused injection, a level at its start and unsolved there when a move pair is read, the budget refusal after the
// failed commit) are checked while building (`require`): if one does not hold, `manifest(for:)` returns nil and the
// scenario tests fail instead of recording a wrong expectation.
//
// Size: the prefix that reaches pw-00L has one entry per witness move of the levels before it, their commits and
// opens (well under 100 entries); the 141 scenarios stay far under `ScenarioManifest.maxBytes` (4 MiB). The JSON file
// is written by the scenario tests with UPDATE_SCENARIO_MANIFEST=1. Every loop is bounded (levels ≤ 5, witness ≤ 12
// moves, budget ≤ 14, lenses ≤ 4, steps ≤ 450 per entry); deterministic; no clock, no random source.
//
// Shared pieces: the frame probes are a `BackdropFrameProbes` pair (R03-G04-10 L3); `scenarios()`, `manifest(for:)`,
// `open`, `reach`, `watch`, `levelID(number:)` and the script's `refuse` are the `ArchivedScenarioGame` defaults (L2);
// the builder constants (`inputGap` 10, `idleSteps` 30), `solvedCode`, `keptActionCount` and the Accessibility
// prelude are the puzzle-core defaults (R03-G05-10 P5); the six moves are forwarded through `moves`
// (`ArchivedScenarioMoving`); the tail's rejection rows are `refuseShared` blocks. The witness win is the S1 lift
// (`ScenarioScript.playWitness`); the open-ended failure is this feature's D1 lift (`failOpenOnFirstUnsolvedPair`,
// over C5 `firstUnsolvedPair` and S2 `sendAlternating`), the sweep the B2 lift (`sweepFirstPair`); the
// iOS-compatibility order is the C4 lift (`stablySorted`) under the B3 lift (`orderedIfLegal`).
import Foundation
import PolarWaveglassCore
import VisualCoreExperience
import VisualCoreSimulation

/// The frame probes of Polar Waveglass (FR-R03G0910-005; spec Clarifications Q3): two points of the backdrop, outside
/// the fitted disk, whose colour class is `dark`. The lit drawing clears to black and draws the palette's radial
/// backdrop around the disk's projected centre (the shared radial gradient, sRGB-encoded, dark in every palette at
/// every tier); the left corners are the farthest from the centre, outside the frame, the disk, the lenses, the gates
/// and the rim and beyond the glow's reach, so they show the outer colour. The presenter's `probes(_:)` must return
/// exactly ``frameProbes`` once the real scene has drawn a frame (none for the fallback), and the manifest's `hero` and
/// Graphics acceptance scenarios expect exactly ``probes``: the runner compares a manifest probe with the colour class
/// it reads at the presenter's probe of the same name, so a probe value is always a `FrameColorClass` raw value.
public enum PolarWaveglassFrameProbes {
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
/// The shared scenario script played on Polar Waveglass's experience core.
typealias PolarScript = ScenarioScript<PolarWaveglassExperienceCore>

/// The scenario manifest of Polar Waveglass (see the file header): 141 scenarios built by the shared
/// `ArchivedScenarioBuilder` from the moves below, every expectation derived by play.
///
/// Cost: one build plays a few thousand actions on value copies of the core (milliseconds plus the digests).
/// Deterministic; reads no clock and no random source.
public enum PolarWaveglassScenarios: ArchivedScenarioMoving {
    /// The experience core the scenarios are played on.
    public typealias Core = PolarWaveglassExperienceCore

    /// A dial step of the puzzle: one lens's petals, amplitude or twist by ±1.
    public typealias Move = PolarWaveglassPuzzle.Move

    /// A move of the open level and the move that undoes it (the same dial, the opposite direction).
    typealias MovePair = (move: Move, back: Move)

    /// The experience id the default manifest is written for: "r03-g09.polar-waveglass". Cost: O(1).
    public static let experienceID: String = PolarWaveglassExperienceCore.exampleExperienceID
    /// The probes the `hero` and Graphics scenarios expect: ``PolarWaveglassFrameProbes/probes`` (the protocol's
    /// `[String: String]`; the `BackdropFrameProbes` pair is ``PolarWaveglassFrameProbes/pair``). Cost: O(1).
    public static let frameProbes: [String: String] = PolarWaveglassFrameProbes.probes

    /// The archived seeds of rows R03-G09-S001 … S080, verbatim and in row order (round3.md §5.9.9 of R03-G09, lines
    /// 10547 … 10626, the seed after "with seed" in each row's second column).
    static let archivedSeeds: [String] = [
        "a87e25771ac4", "8a5598c0606b", "0ece380fd49e", "1f60779f6854", "4598d81ec07e", "0d48a3a9deb5",
        "f6790dc33ba6", "91e72bae009c", "06809260101d", "d1dd8adbfda8", "cf141079ae07", "e3b55f0601cc",
        "2a5350d1cb38", "600e2a84eb56", "b67af646bedd", "540aa8f85e2d", "839b4d26c7ba", "169d704e9126",
        "ef77a3958e7d", "4f4cf2918236", "d6278e2a3433", "c78a27f25a33", "b23f0a62d510", "54eede174c90",
        "5549e38dfb8d", "ea3258e80952", "a09108cf87c5", "ed6107bcd40c", "ad7c7e191829", "4609b7fae071",
        "5670895bccae", "0978986b1b4a", "b2d04aa24998", "2a2ba50ee3e2", "18bd1412bcd6", "b48fc0633903",
        "5d44739db870", "1c006acc1e36", "eaaae8164e9f", "6805d18543e9", "f8acced067bd", "2a6d1c51b2e0",
        "8b4f039a5f38", "154a198b63f1", "072a8ab49cce", "addf9e20b8c0", "e5d6f1453c26", "6929bff3e862",
        "0e14f074f860", "19de231ac9d0", "608861b36310", "7b68f9e963d3", "b14b5e919eda", "34e7ec385aaa",
        "0a81b25187a5", "bfbdfa90e05f", "db941a64ae48", "46f86b7ea08f", "3f288989fe33", "de66c540ced8",
        "6a505a28c45b", "18c237d0b0d2", "9b1502418cd6", "63caefd5d9f6", "133a68666e52", "7977835be1c8",
        "b285d48d851a", "bd73c68b4fbd", "e55fddc26808", "cd3ecc4b62b9", "b6ae206c9f67", "f9c105481822",
        "5f070a665c92", "42f7ea7062a0", "e3eb0c61d92d", "54107fdfa5a6", "5d86b558ce12", "3e26cbad84c4",
        "dc17a1fa31c2", "1236156aebf3",
    ]

    /// The archived plan of Polar Waveglass: game code "R03-G09", level prefix "pw" (the plan adds the dash:
    /// "pw-001") and the 80 archived seeds of rows S001 … S080 (its names, conditions, kinds, tick counts and titles).
    /// Nil only if the seeds were malformed (they are not; the scenario tests check it), and then ``manifest(for:)``
    /// is nil too. Cost: O(1) after the first read.
    public static let plan: ArchivedScenarioPlan? =
        ArchivedScenarioPlan(gameCode: "R03-G09", levelPrefix: "pw", seeds: archivedSeeds)

    /// The code of the budget refusal that ends the open-ended Failure analog: the rule code
    /// "r03-g09.budgetExhausted" as the engine reports it, "action.rule.r03-g09.budgetExhausted" (the play's
    /// `ActionRejected.Reason.budgetExhausted` under ``PolarCodes``; Phase Prism's form). Cost: O(1).
    static let budgetExhaustedCode: String =
        ActionRejection.rule(code: PolarCodes.codePrefix + "." + ActionRejected.Reason.budgetExhausted.rawValue).code

    // MARK: Level reads

    /// The curriculum entry of the open level of `script` (its certified witness moves, target and level), or nil
    /// when the catalog has none of that id (never for a prepared core). Cost: O(levels).
    static func openEntry(_ script: ScenarioScript<Core>) -> PolarCurriculumEntry? {
        let id: String = script.core.levelID
        for entry in script.core.session.catalog.entries where entry.level.id == id { return entry }
        return nil
    }

    /// f of the open level: its witness's first move, or nil when the level is not in the catalog or its witness is
    /// empty (never for the catalog: no level is solved at its start). Cost: O(levels).
    static func firstMove(_ script: ScenarioScript<Core>) -> Move? {
        openEntry(script)?.moves.first
    }

    /// The nudge dial of the open level: f's lens and dial, or lens 0's twist when the level has no witness (the
    /// injections that use it are refused for their direction or value either way). Cost: O(levels).
    static func nudgeVariable(_ script: ScenarioScript<Core>) -> PolarVariable {
        firstMove(script)?.variable ?? PolarVariable(lens: 0, dial: .twist)
    }

    /// The move pairs of the open level for the failure and the sweep (research R3a): (f, f⁻¹), then (f⁻¹, f); empty
    /// when the level has no witness (then the moves that read them mark the script broken). Cost: O(levels).
    static func movePairs(_ script: ScenarioScript<Core>) -> [MovePair] {
        guard let first = firstMove(script) else { return [] }
        let back: Move = inverse(first)
        return [(move: first, back: back), (move: back, back: first)]
    }

    /// The control id of `dial`: "polar.petals", "polar.amplitude" or "polar.twist". Cost: O(1). Deterministic.
    static func control(_ dial: PolarDial) -> String {
        "polar." + dial.rawValue
    }

    /// A move as its control and values: `polar.<dial> [lens, direction]`. Cost: O(1). Deterministic.
    public static func command(_ move: Move) -> Command {
        (control(move.variable.dial), [Double(move.variable.lens), Double(move.direction)])
    }

    /// The move that undoes `move`: the same dial, the opposite direction. Cost: O(1). Deterministic.
    public static func inverse(_ move: Move) -> Move {
        Move(variable: move.variable, direction: -move.direction)
    }

    // MARK: Protocol values

    /// A script on the opening (pw-001 fresh); nil when the bundled catalog does not load. Cost: one catalog read
    /// (cached per process).
    public static func opening(id: ExperienceID) -> ScenarioScript<Core>? {
        PolarScript.polarOpening(id: id)
    }

    /// The nudge, one accepted move: f, the open level's first witness move (`polar.twist [0, −1]` on pw-001);
    /// `polar.twist [0, 0]` (refused `badDirection`, fail-closed) when the level has no witness. Cost: O(levels).
    public static func nudge(_ script: ScenarioScript<Core>) -> Command {
        guard let first = firstMove(script) else { return ("polar.twist", [0, 0]) }
        return command(first)
    }

    /// The nudge back, the divergent move after an undo and a redo: f⁻¹ (`polar.twist [0, 1]` on pw-001); refused
    /// like ``nudge(_:)`` when the level has no witness. Cost: O(levels).
    public static func nudgeBack(_ script: ScenarioScript<Core>) -> Command {
        guard let first = firstMove(script) else { return ("polar.twist", [0, 0]) }
        return command(inverse(first))
    }

    /// The invalid zero tick injection: `polar.<f's dial> [l, 2]` (a direction beyond the declared range −1 … 1,
    /// `action.out-of-range`; l is 0 on every reachable level). Cost: O(levels).
    public static func zeroTickInjections(_ script: ScenarioScript<Core>) -> [Command] {
        let variable: PolarVariable = nudgeVariable(script)
        return [(control(variable.dial), [Double(variable.lens), 2])]
    }

    /// The NaN payload injection: `polar.<f's dial> [l, 0.5]` (JSON carries no NaN; `r03-g09.not-whole`).
    /// Cost: O(levels).
    public static func nanInjections(_ script: ScenarioScript<Core>) -> [Command] {
        let variable: PolarVariable = nudgeVariable(script)
        return [(control(variable.dial), [Double(variable.lens), 0.5])]
    }

    /// The negative parameter injection: `polar.<f's dial> [−1, 1]` (outside the declared range,
    /// `action.out-of-range`). Cost: O(levels).
    public static func negativeInjections(_ script: ScenarioScript<Core>) -> [Command] {
        [(control(nudgeVariable(script).dial), [-1, 1])]
    }

    /// The excess object count injections on f's dial: `[4, 1]` (a lens beyond the declared range 0 … 3,
    /// `action.out-of-range`) and `[n, 1]` with n the open level's lens count (`r03-g09.unknownControl`, or outside
    /// the range for 4 lenses). Cost: O(levels).
    public static func excessInjections(_ script: ScenarioScript<Core>) -> [Command] {
        let name: String = control(nudgeVariable(script).dial)
        let lenses: Int = script.core.play.level.lenses.count
        return [(name, [4, 1]), (name, [Double(lenses), 1])]
    }

    // MARK: Protocol moves

    /// The six moves, each the script's own (see the script's `win(_:firstSteps:gap:)`, `playInput()`,
    /// `playRejections()`, `fail()`, `sweep(firstSteps:)` and `setToTarget(_:)`); the protocol members `win`,
    /// `playInput`, `playRejections`, `fail`, `sweep` and `setToTarget` forward to them (`ArchivedScenarioMoving`).
    /// Cost: O(1).
    public static let moves: ArchivedScenarioMoves<Core> = ArchivedScenarioMoves(
        win: { (script: inout PolarScript, number: Int, firstSteps: Int, gap: Int) in
            script.win(number, firstSteps: firstSteps, gap: gap)
        },
        playInput: { (script: inout PolarScript) in script.playInput() },
        playRejections: { (script: inout PolarScript) in script.playRejections() },
        fail: { (script: inout PolarScript) in script.fail() },
        sweep: { (script: inout PolarScript, firstSteps: Int) in script.sweep(firstSteps: firstSteps) },
        setToTarget: { (script: inout PolarScript, number: Int) in script.setToTarget(number) })
}

/// Polar Waveglass's moves on a shared scenario script: the opening, catalog lookups, witness play, the rejection set
/// and the analogs that depend on the level (see the file header of `PolarWaveglassScenarios.swift`).
///
/// Cost: O(lenses) per action (one judgement per commit) plus a digest when recorded. Deterministic.
extension ScenarioScript where Core == PolarWaveglassExperienceCore {
    /// The scenario game whose helpers the moves use.
    private typealias Game = PolarWaveglassScenarios

    /// A script on the opening (pw-001 fresh, as `prepare(seed:)` gives for every seed); nil when the bundled catalog
    /// does not load or has no pw-001. Cost: one catalog read (cached per process). Deterministic.
    static func polarOpening(id: ExperienceID) -> PolarScript? {
        guard let catalog = try? PolarWaveglassGame.loadCatalog(),
              let session = PuzzleSession<PolarWaveglassGame>.opening(catalog: catalog) else { return nil }
        return PolarScript(id: id, core: PolarWaveglassExperienceCore(session: session))
    }

    /// The certified witness moves of `entry` as `polar.<dial>` commands, in witness order (the commit is sent by the
    /// shared `playWitness`). Cost: O(moves).
    static func witnessMoves(_ entry: PolarCurriculumEntry) -> [PolarWaveglassScenarios.Command] {
        entry.moves.map { (move: PolarWaveglassPuzzle.Move) -> PolarWaveglassScenarios.Command in Game.command(move) }
    }

    /// The sort key of `move` for the iOS-compatibility order: [lens, dial index], the dial index 0 for petals, 1 for
    /// amplitude and 2 for twist. Cost: O(1).
    private static func lensDialKey(_ move: PolarWaveglassPuzzle.Move) -> [Int] {
        let dial: Int
        switch move.variable.dial {
        case .petals: dial = 0
        case .amplitude: dial = 1
        case .twist: dial = 2
        }
        return [move.variable.lens, dial]
    }

    /// The iOS-compatibility moves of `entry` with `movesLeft` moves left: the witness moves stably sorted by (lens,
    /// dial) (the shared C4 `stablySorted`) when, through the shared B3 `orderedIfLegal`, the sorted list keeps the
    /// witness's count, fits `movesLeft`, every move applies in order from the start setting
    /// (`PolarWaveglassPuzzle.apply`) and they end on the certified target, where the rim is solved; else the
    /// witness's own moves. Cost: O(moves · log moves + moves · lenses) plus one judgement.
    static func compatibilityMoves(_ entry: PolarCurriculumEntry, movesLeft: Int) -> [PolarWaveglassPuzzle.Move] {
        let ordered: [PolarWaveglassPuzzle.Move] = Self.stablySorted(entry.moves, by: Self.lensDialKey)
        let puzzle: PolarWaveglassPuzzle = PolarWaveglassPuzzle(level: entry.level)
        return Self.orderedIfLegal(
            ordered, fallback: entry.moves, start: entry.level.startSetting, movesLeft: movesLeft,
            precheck: ordered.count == entry.moves.count,
            apply: { (move: PolarWaveglassPuzzle.Move, setting: PolarSetting) -> PolarSetting? in
                puzzle.apply(move, to: setting)
            },
            reached: { (setting: PolarSetting) -> Bool in setting == entry.target && puzzle.isSolved(setting) })
    }

    /// The catalog entry of level `number` (id "pw-" and three digits), or nil. Cost: O(levels).
    func catalogEntry(_ number: Int) -> PolarCurriculumEntry? {
        let id: String = PolarProgress.id(of: number)
        for entry in core.session.catalog.entries where entry.level.id == id { return entry }
        return nil
    }

    /// Whether the open level is at its start: the start setting and no move spent (it was just opened).
    /// Cost: O(lenses).
    private var atStart: Bool {
        core.playState.setting == core.play.level.startSetting && core.playState.moves == 0
    }

    /// The moves left on the open level: its budget less the moves spent. Cost: O(1).
    private var movesLeft: Int {
        core.play.level.budget - core.playState.moves
    }

    /// Wins the open level `number` by its certified witness (the first move after `firstSteps` steps, the others
    /// `gap` steps apart) and `play.commit`, which must solve it (the shared `playWitness`, S1).
    mutating func win(_ number: Int, firstSteps: Int = 1, gap: Int = 1) {
        guard let entry = catalogEntry(number), core.levelID == entry.level.id else {
            require(false)
            return
        }
        let moves: [PolarWaveglassScenarios.Command] = Self.witnessMoves(entry)
        require(moves.count == entry.moveCount)
        // Polar Waveglass's play takes one action per tick (`staleTick` for a tick not after the last, R03-G09-01),
        // so a gap of 0 (the Gesture analog) plays the moves 1 step apart, the closest the rule allows.
        playWitness(moves, firstSteps: firstSteps, gap: max(gap, 1), solvedCode: PuzzleCoreParts.solvedCode)
    }

    /// The input entries of pw-001: its witness's first move, its second (pw-001's witness is `polar.twist [0, −1]`
    /// twice; for a one-move witness, the first move's inverse) and an undo, ``PolarWaveglassScenarios/inputGap``
    /// steps apart; the play stays open (no commit).
    mutating func playInput() {
        guard let entry = catalogEntry(1), let first = entry.moves.first else {
            require(false)
            return
        }
        let second: PolarWaveglassPuzzle.Move = entry.moves.count > 1 ? entry.moves[1] : Game.inverse(first)
        let gap: Int = PolarWaveglassScenarios.inputGap
        for move in [first, second] {
            let command: PolarWaveglassScenarios.Command = Game.command(move)
            send(command.control, command.values, steps: gap, expect: .accepted)
        }
        send("play.undo", steps: gap, expect: .accepted)
        require(core.outcome == nil)
    }

    /// The rejection entries on the opening (see the file header): each must be refused, so the digest stays the
    /// initial one. Values that depend on the level (f's lens l and dial, the fixed dials, a lens past the level) are
    /// read from pw-001; the ones its level lacks are left out. No idle step precedes the play's refusals: the
    /// opening tick is `nil` and a refusal keeps it, so step 0 reaches each rule.
    mutating func playRejections() {
        let level: PolarWaveglassLevel = core.play.level
        let lenses: Int = level.lenses.count
        guard let first = Game.firstMove(self) else {
            require(false)
            return
        }
        let l: Double = Double(first.variable.lens)
        let nudge: String = Game.control(first.variable.dial)
        let dials: [String] = ["polar.petals", "polar.amplitude", "polar.twist"]
        // Values outside the declared ranges (the engine refuses them `action.out-of-range`).
        for dial in dials {
            refuse(dial, [4, 1])
            refuse(dial, [-1, 1])
            refuse(dial, [l, 2])
            refuse(dial, [l, -2])
        }
        refuseShared(.tailRanges(negativeSettings: true))
        // Fractional values inside the ranges (the core refuses them `r03-g09.not-whole`).
        for dial in dials {
            refuse(dial, [0.5, 1])
            refuse(dial, [l, 0.5])
        }
        refuseShared(.tailFractions)
        // The play's own refusals (`r03-g09.<reason>`): a dial that cannot turn (`fixedDial`; on pw-001 the petals and
        // the amplitude of lens 0, each with one allowed value), direction 0 on f's dial (`badDirection`), a lens past
        // the level (`unknownControl`), nothing to undo or redo.
        refuseDialKinds(level)
        refuse(nudge, [l, 0])
        if lenses <= PolarWaveglassExperienceCore.lensRange.upperBound {
            refuse("polar.twist", [Double(lenses), 1])
        }
        refuseShared(.emptyHistory)
        // The adapter's refusals: a locked level (`r03-g09.locked`), watching without a kept solution
        // (`r03-g09.no-solution`).
        refuseShared(.adapter(lastLevel: true))
        // Wrong value counts (the engine refuses them `action.wrong-value-count`).
        for dial in dials {
            refuse(dial)
            refuse(dial, [l])
            refuse(dial, [l, 1, 1])
        }
        refuseShared(.tailValueCounts(hint: true))
    }

    /// The `fixedDial` refusals of `level`: a step +1 of the first lens whose petals cannot turn, then of the first
    /// whose amplitude cannot turn, then of the first whose twist cannot turn; each left out when the level has no
    /// such dial within the declared range (pw-001: `polar.petals [0, 1]` and `polar.amplitude [0, 1]`; its twist
    /// turns).
    private mutating func refuseDialKinds(_ level: PolarWaveglassLevel) {
        let upper: Int = PolarWaveglassExperienceCore.lensRange.upperBound
        let petals: Int? = level.lenses.firstIndex { (lens: PolarWaveglassLevel.Lens) -> Bool in
            !lens.petalsAdjustable
        }
        let amplitude: Int? = level.lenses.firstIndex { (lens: PolarWaveglassLevel.Lens) -> Bool in
            !lens.amplitudeAdjustable
        }
        let twist: Int? = level.lenses.firstIndex { (lens: PolarWaveglassLevel.Lens) -> Bool in
            !lens.twistAdjustable
        }
        for (control, fixed) in [("polar.petals", petals), ("polar.amplitude", amplitude), ("polar.twist", twist)] {
            if let lens = fixed, lens <= upper {
                refuse(control, [Double(lens), 1])
            }
        }
    }

    /// The open-ended Failure analog (Clarifications Q2; see the file header), the shared D1
    /// `failOpenOnFirstUnsolvedPair` over ``PolarWaveglassScenarios/movePairs(_:)`` ((f, f⁻¹), then (f⁻¹, f)):
    /// requires the level at its start and unsolved there, picks the first pair whose move applies from the start and
    /// leaves the rim unsolved, alternates it over the whole remaining budget, commits (accepted, no outcome, the
    /// play's `failedCommit`: open) and sends the pair's move once more, which must be refused
    /// `r03-g09.budgetExhausted`. Never `level-failed`.
    mutating func fail() {
        let level: PolarWaveglassLevel = core.play.level
        let start: PolarSetting = core.playState.setting
        let puzzle: PolarWaveglassPuzzle = PolarWaveglassPuzzle(level: level)
        let solvesAfter: (PolarWaveglassPuzzle.Move) -> Bool? = { (move: PolarWaveglassPuzzle.Move) -> Bool? in
            puzzle.apply(move, to: start).map { (moved: PolarSetting) -> Bool in puzzle.isSolved(moved) }
        }
        let leftOpen: (PolarWaveglassExperienceCore) -> Bool = { (core: PolarWaveglassExperienceCore) -> Bool in
            if case .failedCommit = core.playState.outcome { return true }
            return false
        }
        failOpenOnFirstUnsolvedPair(Game.movePairs(self), atStart: atStart, startSolved: puzzle.isSolved(start),
                                    solvesAfter: solvesAfter, command: Game.command, remaining: movesLeft,
                                    leftOpen: leftOpen, exhaustedCode: PolarWaveglassScenarios.budgetExhaustedCode)
    }

    /// The longest legal sweep of the open level: f and f⁻¹ alternated while the budget allows (the first after
    /// `firstSteps` steps, the others 1 step apart; the shared B2 `sweepFirstPair` over
    /// ``PolarWaveglassScenarios/movePairs(_:)``, whose first pair (f, f⁻¹) is legal from the start since the witness
    /// starts there, f⁻¹ legal from the moved setting since it returns to the start); no commit, so nothing is judged.
    /// The level must be at its start.
    mutating func sweep(firstSteps: Int = 1) {
        sweepFirstPair(Game.movePairs(self), atStart: atStart, command: Game.command, remaining: movesLeft,
                       firstSteps: firstSteps)
    }

    /// Plays the open level `number`'s certified moves in (lens, dial) order with
    /// ``compatibilityMoves(_:movesLeft:)`` (else the witness's order), then commits, which must solve the level (each
    /// move and the commit 1 step apart, through the shared `playWitness`, S1). The level must be at its start (it was
    /// just opened).
    mutating func setToTarget(_ number: Int) {
        guard let entry = catalogEntry(number), core.levelID == entry.level.id else {
            require(false)
            return
        }
        require(atStart)
        let moves: [PolarWaveglassScenarios.Command] = Self.compatibilityMoves(entry, movesLeft: movesLeft).map {
            (move: PolarWaveglassPuzzle.Move) -> PolarWaveglassScenarios.Command in Game.command(move)
        }
        playWitness(moves, firstSteps: 1, gap: 1, solvedCode: PuzzleCoreParts.solvedCode)
    }
}
#endif
