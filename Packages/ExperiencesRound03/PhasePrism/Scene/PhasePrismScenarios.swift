// PhasePrismScenarios — feature R03-G08-10 (T-R03G0810-030, research R3/R3a) (FR-R03G0810-005; spec Clarifications
// Q2 and Q3; data-model.md §Prism scenario game; contracts/api.md; analysis A12). The scenario manifest the
// verification runner plays for Phase Prism, a round-three game, all short (owner rule of 2026-11-13). As Bessel
// Fountain's, this file holds only the game's moves: the manifest assembly, the nine standard scenarios and the
// acceptance and fault dispatches are the shared `ArchivedScenarioBuilder` over the `ArchivedScenarioMoving`
// conformance below (VisualCoreExperience; owner reuse ruling of 2026-12-03), on the shared `ArchivedScenarioPlan` and
// `ScenarioScript`. Every scenario is prepared with seed 0, which opens pp-001 fresh (every seed does, R03-G08-08).
//
// Names (research R3a), all read from the open level at its start setting (every move below that uses them is sent
// right after the level was opened): the witness w of a level is its curriculum entry's certified `moves:
// [PrismMove]`, a chamber move `.chamber(c)` as `prism.phase [c, d]` and a harmonic move `.harmonic(packet: p)` as
// `prism.harmonic [p, d]` (d the direction, ±1), then `play.commit`; its tick is the engine's step index, which never
// decreases, so no move is stale. f is w's first move (legal from the start, since the witness starts there) and f⁻¹
// the same dial with the opposite direction; the nudge is f and the nudge back f⁻¹. pp-001's witness is the one move
// `prism.phase [0, 1]`. 141 scenarios, in this order:
//   - the nine standard ones: launch-first-frame (initial digest), input-response (pp-001's first witness move, its
//     second or else the first's inverse, and an undo, 10 steps apart), completion (pp-001's witness and
//     `play.commit`, `level-solved`), rejection (only refused actions: values outside the declared ranges, fractional
//     values `r03-g08.not-whole`, wrong value counts, the play's refusals — a locked harmonic `harmonicLocked`,
//     direction 0 `badDirection`, a chamber or packet past the level `unknownControl`, nothing to undo or redo — a
//     locked `level.open` `r03-g08.locked`, watching without a kept solution `r03-g08.no-solution`; never an
//     undeclared control), save-restore and reset (input-response's entries; final digest, reset digest),
//     suspend-resume, teardown-reentry (5 cycles) and cancel-prepare (no entries). The rejection scenario plays on the
//     opening and must end at the initial digest with refused actions only, so it cannot reach another level or
//     accept a move first. Its level-dependent refusals are read from the open level (`refuseDialKinds`) and each is
//     sent only when pp-001 offers it. Left out, with the reason (never invented; the scenario tests carry the same
//     reasons as the shared C2 `rejectionCarries` `leftOut`):
//       `fixedChamber`    pp-001 (like pp-002 … pp-005, the whole reachable set) has no fixed chamber; the first is on
//                         pp-022, so no phase step of a fixed chamber exists on a reachable level;
//       `budgetExhausted` needs the budget spent by accepted moves first; pinned by the Failure analog instead;
//       `levelEnded`      needs a solved level first, so not in a refused-only scenario;
//       `staleTick`       cannot be sent (the engine stamps the step index);
//   - `full-playthrough`: pp-001, pp-002 and pp-003 won by their certified witnesses and `play.commit`, with
//     `level.open` between them, outcome `level-solved`;
//   - `hero`: pp-001 won; outcome `level-solved` and the frame probes of ``PhasePrismFrameProbes``;
//   - `acceptance-01` … `acceptance-80`: one per archived row R03-G08-S001 … S080 (docs/archive/planning/rounds/
//     round3.md §R03-G08, lines 9482 … 9561), named and titled by ``PhasePrismScenarios/plan``. Row r keeps its
//     archived condition and its archived level, seed and config group as text, but runs on level (r − 1) mod 5 + 1
//     (research R3: every seed opens pp-001, levels open only after the one before is solved and the checked restore
//     refuses a locked level, so only the levels reachable in at most four certified wins are scripted). It first wins
//     the levels before its level by their witnesses and `play.commit`, opens its level with `level.open`, then plays
//     the analog of its condition (research R3a):
//       Load/reset        f, `play.restart`: the digest right after `level.open` again;
//       Win               w, `play.commit`: `level-solved`;
//       Failure           open-ended (Clarifications Q2; Phase Prism's play never fails a level: a commit that does
//                         not solve is `failedCommit` and play stays open): the pairs (f, f⁻¹) and (f⁻¹, f), the first
//                         whose move applies from the start and leaves the crystal unsolved (the shared C5
//                         `ScenarioScript.firstUnsolvedPair`), alternated over the whole remaining budget (the shared
//                         S2 `sendAlternating`), then `play.commit` accepted with no outcome (`failedCommit`, open),
//                         then the pair's move once more, refused `r03-g08.budgetExhausted`. Never `level-failed`, so
//                         neither B2 `failOnFirstUnsolvedPair` nor S2 `spendAndFail` is used. On pp-001 f
//                         `prism.phase [0, 1]` solves (it is the whole witness), so the pair is (f⁻¹, f): five
//                         alternations from `prism.phase [0, −1]` end on phase 3, unsolved; on pp-002 f's own pair
//                         qualifies (one turn of two);
//       Undo/redo         f, `play.undo`, `play.redo`, f⁻¹, then `play.redo` refused (`r03-g08.nothingToRedo`);
//       Replay            w, `play.commit`, `watch.start [L]`, `watch.step` × the kept solution's action count (its
//                         commit included), one more `watch.step` refused (`r03-g08.watch-end`), `watch.stop`;
//       Gesture           w's moves 1 step apart (one action per tick), `play.commit`: `level-solved`;
//       Accessibility     `settings.clues [1]`, `hint.next`, then w and `play.commit` (settings and the ladder level
//                         are not digested; one hint does not make the play aided);
//       Graphics          w, `play.commit`; the probes of ``PhasePrismFrameProbes``;
//       Performance       f and f⁻¹ alternated while the budget allows (the shared B2 `sweepFirstPair`), then
//                         ``PhasePrismScenarios/idleSteps`` idle steps;
//       Privacy           `settings.tutorial` 0 and 1, `settings.clues` 0, 1 and 2: the play part unchanged;
//       Backgrounding     f, then idle steps: the digest unchanged (lifecycle: `suspend-resume`);
//       iOS compatibility w's moves stably sorted by (kind, index), harmonic moves (kind 0) before phase moves (kind
//                         1), each kind by packet or chamber index, moves of one dial in witness order (the shared C4
//                         `ScenarioScript.stablySorted`), then `play.commit`: `level-solved`, through the shared B3
//                         `orderedIfLegal`. Every dial turns on its own ring, so where every sorted move applies the
//                         list ends on the same setting with the witness's own move count; it is played only when
//                         every move applies from the start (`PhasePrismPuzzle.apply`: an adjustable chamber or an
//                         adjustable packet, ±1), the list ends on the certified target, the crystal is solved there
//                         and the count fits the moves left; else w's own order (decided here while building,
//                         recorded in the entries, never at replay). pp-001 … pp-005 turn chamber dials only, so both
//                         orders agree on the reachable levels;
//   - `fault-01` … `fault-50`: one per archived case F001 … F050 (round3.md lines 9566 … 9615), titled by the plan,
//     on level (f − 1) mod 5 + 1 reached the same way, the case's tick count (9 · f) spent as the steps before its
//     injection entry, then the logic part of its mutation (research R3a): "f, idle ticks" for the GL-side and
//     lifecycle kinds, whose rendering part is `PhasePrismFaultTests` on the simulator; `prism.phase [c, 2]` refused
//     (invalid zero tick: a direction beyond the declared range −1 … 1); `prism.phase [c, 0.5]` refused (NaN input
//     payload: JSON carries no NaN; the core refuses it `r03-g08.not-whole`); `prism.phase [−1, 1]` refused
//     (negative parameter, outside the declared range); `prism.phase [24, 1]` (a chamber beyond the declared range
//     0 … 23), `prism.phase [n, 1]` and `prism.harmonic [m, 1]` with n the level's chamber count and m its packet
//     count (`r03-g08.unknownControl`, or outside the range for 24 chambers or 3 packets) refused (excess object
//     count); c is f's chamber (0 when f turns a harmonic, never on a reachable level); w and `play.commit`
//     (end-of-level save); `level.open [101]` and the locked next level refused (level catalog mismatch);
//     `settings.tutorial [0]` with the play unchanged (unavailable optional feature); `play.undo` past the start
//     refused (multiple undo stacks); the full sweep (long procedural scene). A refused injection leaves the digest
//     unchanged.
//
// Every expected result code, digest and outcome is derived by the builder playing these moves on a
// `PhasePrismExperienceCore` exactly as the engine plays them (`ScenarioScript`: each entry's steps through
// `update(step:)`, then the action stamped with the step index, checked by `ExperienceInput.validate` against the
// core's 13 controls first, a refused action changing nothing; digests with the experience id as domain), never
// written by hand. The moves' own invariants (an accepted witness move, a solved commit, an open failed commit, a
// refused injection, a level at its start and unsolved there when a move pair is read, the budget refusal after the
// failed commit) are checked while building (`require`): if one does not hold, `manifest(for:)` returns nil and the
// scenario tests fail instead of recording a wrong expectation.
//
// Size: the prefix that reaches pp-00L has one entry per witness move of the levels before it, their commits and
// opens (well under 100 entries); the 141 scenarios stay far under `ScenarioManifest.maxBytes` (4 MiB). The JSON file
// is written by the scenario tests with UPDATE_SCENARIO_MANIFEST=1. Every loop is bounded (levels ≤ 5, witness ≤ 60
// moves, budget ≤ 60, chambers ≤ 24, packets ≤ 3, steps ≤ 450 per entry); deterministic; no clock, no random source.
//
// Shared pieces: the frame probes are a `BackdropFrameProbes` pair (R03-G04-10 L3); `scenarios()`, `manifest(for:)`,
// `open`, `reach`, `watch`, `levelID(number:)` and the script's `refuse` are the `ArchivedScenarioGame` defaults (L2);
// the builder constants (`inputGap` 10, `idleSteps` 30), `solvedCode`, `keptActionCount` and the Accessibility
// prelude are the puzzle-core defaults (R03-G05-10 P5); the six moves are forwarded through `moves`
// (`ArchivedScenarioMoving`); the tail's rejection rows are `refuseShared` blocks. The witness win is the S1 lift
// (`ScenarioScript.playWitness`); the failure's pair is this feature's C5 lift (`firstUnsolvedPair`) over S2's
// `sendAlternating`, the sweep the B2 lift (`sweepFirstPair`); the iOS-compatibility order is the C4 lift
// (`stablySorted`) under the B3 lift (`orderedIfLegal`). The open-ended failure itself is the D1 lift
// (`failOpenOnFirstUnsolvedPair`, R03-G09-10), with the pairs, judge, open test and budget code kept here.
import Foundation
import PhasePrismCore
import VisualCoreExperience
import VisualCoreSimulation

/// The frame probes of Phase Prism (FR-R03G0810-005; spec Clarifications Q3): two points of the backdrop, outside
/// the fitted crystal, whose colour class is `dark`. The lit drawing clears to black and draws the palette's radial
/// backdrop around the crystal's projected centre (`PrismShading.backdrop(q:look:palette:)`: the shared radial
/// gradient, sRGB-encoded, every linear channel ≤ 0.05 in every palette at every tier, the look's check
/// "backdrop.<palette>.…"); the left corners are the farthest from the centre, outside the frame, the cages, the
/// chambers, the sources and the rings and beyond the glow's reach, so they show the outer colour, sRGB luma well below
/// 40 of 255. The presenter's `probes(_:)` must return exactly ``frameProbes`` once the real scene has drawn a frame
/// (none for the fallback; analysis A12), and the manifest's `hero` and Graphics acceptance scenarios expect exactly
/// ``probes``: the runner compares a manifest probe with the colour class it reads at the presenter's probe of the
/// same name, so a probe value is always a `FrameColorClass` raw value.
public enum PhasePrismFrameProbes {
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
/// The shared scenario script played on Phase Prism's experience core.
typealias PrismScript = ScenarioScript<PhasePrismExperienceCore>

/// The scenario manifest of Phase Prism (see the file header): 141 scenarios built by the shared
/// `ArchivedScenarioBuilder` from the moves below, every expectation derived by play.
///
/// Cost: one build plays a few thousand actions on value copies of the core (milliseconds plus the digests).
/// Deterministic; reads no clock and no random source.
public enum PhasePrismScenarios: ArchivedScenarioMoving {
    /// The experience core the scenarios are played on.
    public typealias Core = PhasePrismExperienceCore

    /// A move of the open level and the move that undoes it (the same dial, the opposite direction).
    typealias MovePair = (move: PrismMove, back: PrismMove)

    /// The experience id the default manifest is written for: "r03-g08.phase-prism". Cost: O(1).
    public static let experienceID: String = PhasePrismExperienceCore.exampleExperienceID
    /// The probes the `hero` and Graphics scenarios expect: ``PhasePrismFrameProbes/probes`` (the protocol's
    /// `[String: String]`; the `BackdropFrameProbes` pair is ``PhasePrismFrameProbes/pair``). Cost: O(1).
    public static let frameProbes: [String: String] = PhasePrismFrameProbes.probes

    /// The archived seeds of rows R03-G08-S001 … S080, verbatim and in row order (round3.md §R03-G08, lines
    /// 9482 … 9561, the seed after "with seed" in each row's second column).
    static let archivedSeeds: [String] = [
        "cdcea0fe072b", "403ebb826b47", "b487b4541dc8", "44e44f1b1ccc", "720492be2c81", "177bcebf2bb8",
        "1df30f070a4a", "dc464ae0486b", "6c06494dfa74", "b5948c607cda", "7baad2c580bf", "8db089fdef54",
        "01dbb223bd4a", "6374a90beb3e", "5f705d6264d1", "484dfd6158d5", "3a7132fa5fc5", "b2b46c338ef0",
        "33ac43124abb", "e770581677a9", "49f1aa447ecd", "857aefa7cd0a", "e343dfec9683", "9d9127d2636d",
        "858b57a2ca8d", "4397853258c9", "c85700e7e274", "63033cd66418", "6dd94cfa2f67", "0a4677418860",
        "a217671aa4a2", "e15a91577c62", "b773b011e399", "5998223fde1e", "a593b163550a", "e28e1227d82a",
        "dd2e2b994435", "4f246cdaf61e", "70ed609fa867", "b74076357e82", "575ab8a50b4e", "3f2076b92f07",
        "3036d07b0519", "d707999e71c6", "b3d183c2dcd7", "72e29fb7fb1a", "40b7e0f2bf7b", "1a2c61926fa7",
        "2a67de7761f6", "b0fbcc04cf8d", "4b2759a7d496", "0cdca8e13ad1", "09d6d8c14bd4", "e3eb5c2dd929",
        "c42485fb07c8", "b2b0a04fc670", "5d107dfdcabf", "e4629dd59e6b", "0377de82b29e", "6c9f5d922f66",
        "89ab2fdfdf55", "7370880b357a", "29b667e4e64d", "d0c11f3d3df2", "9a2cade69e89", "a714bb7567d3",
        "a983607dfb70", "733471762214", "92d18a696e09", "31a8d3123870", "26dc463e9cc3", "983371b8b877",
        "10116ba69621", "9b89bf0d8d38", "b85ddbc0a507", "b67d4a4f6b2f", "d15a4bbd8ab1", "3acd5bff7a5a",
        "04e0510e4de8", "808cf14e669e",
    ]

    /// The archived plan of Phase Prism: game code "R03-G08", level prefix "pp" (the plan adds the dash: "pp-001")
    /// and the 80 archived seeds of rows S001 … S080 (its names, conditions, kinds, tick counts and titles). Nil only
    /// if the seeds were malformed (they are not; the scenario tests check it), and then ``manifest(for:)`` is nil
    /// too. Cost: O(1) after the first read.
    public static let plan: ArchivedScenarioPlan? =
        ArchivedScenarioPlan(gameCode: "R03-G08", levelPrefix: "pp", seeds: archivedSeeds)

    /// The code of the budget refusal that ends the open-ended Failure analog: "r03-g08.budgetExhausted" (the play's
    /// `PrismRejectReason.budgetExhausted` under ``PrismCodes``). Cost: O(1).
    static let budgetExhaustedCode: String =
        ActionRejection.rule(code: PrismCodes.codePrefix + "." + PrismRejectReason.budgetExhausted.rawValue).code

    // MARK: Level reads

    /// The curriculum entry of the open level of `script` (its certified witness moves, target and level), or nil
    /// when the catalog has none of that id (never for a prepared core). Cost: O(levels).
    static func openEntry(_ script: ScenarioScript<Core>) -> PrismCurriculumEntry? {
        let id: String = script.core.levelID
        for entry in script.core.session.catalog.entries where entry.level.id == id { return entry }
        return nil
    }

    /// f of the open level: its witness's first move, or nil when the level is not in the catalog or its witness is
    /// empty (never for the catalog: no level is solved at its start). Cost: O(levels).
    static func firstMove(_ script: ScenarioScript<Core>) -> PrismMove? {
        openEntry(script)?.moves.first
    }

    /// The nudge chamber c of the open level: f's chamber, or 0 when f turns a harmonic or the level has no witness
    /// (the injections that use c are refused for their direction or value either way). Cost: O(levels).
    static func nudgeChamber(_ script: ScenarioScript<Core>) -> Int {
        guard let first = firstMove(script), case .chamber(let chamber) = first.variable else { return 0 }
        return chamber
    }

    /// The move pairs of the open level for the failure and the sweep (research R3a): (f, f⁻¹), then (f⁻¹, f); empty
    /// when the level has no witness (then the moves that read them mark the script broken). Cost: O(levels).
    static func movePairs(_ script: ScenarioScript<Core>) -> [MovePair] {
        guard let first = firstMove(script) else { return [] }
        let back: PrismMove = inverse(first)
        return [(move: first, back: back), (move: back, back: first)]
    }

    /// A move as its control and values: `prism.phase [c, d]` for `.chamber(c)`, `prism.harmonic [p, d]` for
    /// `.harmonic(packet: p)` (d the direction). Cost: O(1). Deterministic.
    public static func command(_ move: PrismMove) -> Command {
        switch move.variable {
        case .chamber(let chamber): ("prism.phase", [Double(chamber), Double(move.direction)])
        case .harmonic(let packet): ("prism.harmonic", [Double(packet), Double(move.direction)])
        }
    }

    /// The move that undoes `move`: the same dial, the opposite direction. Cost: O(1). Deterministic.
    public static func inverse(_ move: PrismMove) -> PrismMove {
        PrismMove(variable: move.variable, direction: -move.direction)
    }

    // MARK: Protocol values

    /// A script on the opening (pp-001 fresh); nil when the bundled catalog does not load. Cost: one catalog read
    /// (cached per process).
    public static func opening(id: ExperienceID) -> ScenarioScript<Core>? {
        PrismScript.prismOpening(id: id)
    }

    /// The nudge, one accepted move: f, the open level's first witness move (`prism.phase [0, 1]` on pp-001);
    /// `prism.phase [0, 0]` (refused `badDirection`, fail-closed) when the level has no witness. Cost: O(levels).
    public static func nudge(_ script: ScenarioScript<Core>) -> Command {
        guard let first = firstMove(script) else { return ("prism.phase", [0, 0]) }
        return command(first)
    }

    /// The nudge back, the divergent move after an undo and a redo: f⁻¹ (`prism.phase [0, −1]` on pp-001); refused
    /// like ``nudge(_:)`` when the level has no witness. Cost: O(levels).
    public static func nudgeBack(_ script: ScenarioScript<Core>) -> Command {
        guard let first = firstMove(script) else { return ("prism.phase", [0, 0]) }
        return command(inverse(first))
    }

    /// The invalid zero tick injection: `prism.phase [c, 2]` (a direction beyond the declared range −1 … 1).
    /// Cost: O(levels).
    public static func zeroTickInjections(_ script: ScenarioScript<Core>) -> [Command] {
        [("prism.phase", [Double(nudgeChamber(script)), 2])]
    }

    /// The NaN payload injection: `prism.phase [c, 0.5]` (JSON carries no NaN; `r03-g08.not-whole`).
    /// Cost: O(levels).
    public static func nanInjections(_ script: ScenarioScript<Core>) -> [Command] {
        [("prism.phase", [Double(nudgeChamber(script)), 0.5])]
    }

    /// The negative parameter injection: `prism.phase [−1, 1]` (outside the declared range). Cost: O(1).
    public static func negativeInjections(_ script: ScenarioScript<Core>) -> [Command] {
        [("prism.phase", [-1, 1])]
    }

    /// The excess object count injections: `prism.phase [24, 1]` (a chamber beyond the declared range 0 … 23),
    /// `prism.phase [n, 1]` and `prism.harmonic [m, 1]` with n the open level's chamber count and m its packet count
    /// (`r03-g08.unknownControl`, or outside the range for 24 chambers or 3 packets). Cost: O(1).
    public static func excessInjections(_ script: ScenarioScript<Core>) -> [Command] {
        let level: PhasePrismLevel = script.core.play.level
        return [("prism.phase", [24, 1]), ("prism.phase", [Double(level.chambers.count), 1]),
                ("prism.harmonic", [Double(level.packets.count), 1])]
    }

    // MARK: Protocol moves

    /// The six moves, each the script's own (see the script's `win(_:firstSteps:gap:)`, `playInput()`,
    /// `playRejections()`, `fail()`, `sweep(firstSteps:)` and `setToTarget(_:)`); the protocol members `win`,
    /// `playInput`, `playRejections`, `fail`, `sweep` and `setToTarget` forward to them (`ArchivedScenarioMoving`).
    /// Cost: O(1).
    public static let moves: ArchivedScenarioMoves<Core> = ArchivedScenarioMoves(
        win: { (script: inout PrismScript, number: Int, firstSteps: Int, gap: Int) in
            script.win(number, firstSteps: firstSteps, gap: gap)
        },
        playInput: { (script: inout PrismScript) in script.playInput() },
        playRejections: { (script: inout PrismScript) in script.playRejections() },
        fail: { (script: inout PrismScript) in script.fail() },
        sweep: { (script: inout PrismScript, firstSteps: Int) in script.sweep(firstSteps: firstSteps) },
        setToTarget: { (script: inout PrismScript, number: Int) in script.setToTarget(number) })
}

/// Phase Prism's moves on a shared scenario script: the opening, catalog lookups, witness play, the rejection set and
/// the analogs that depend on the level (see the file header of `PhasePrismScenarios.swift`).
///
/// Cost: O(chambers + packets) per action (one judgement per commit) plus a digest when recorded. Deterministic.
extension ScenarioScript where Core == PhasePrismExperienceCore {
    /// The scenario game whose helpers the moves use.
    private typealias Game = PhasePrismScenarios

    /// A script on the opening (pp-001 fresh, as `prepare(seed:)` gives for every seed); nil when the bundled catalog
    /// does not load or has no pp-001. Cost: one catalog read (cached per process). Deterministic.
    static func prismOpening(id: ExperienceID) -> PrismScript? {
        guard let catalog = try? PhasePrismGame.loadCatalog(),
              let session = PuzzleSession<PhasePrismGame>.opening(catalog: catalog) else { return nil }
        return PrismScript(id: id, core: PhasePrismExperienceCore(session: session))
    }

    /// The certified witness moves of `entry` as `prism.phase` and `prism.harmonic` commands, in witness order (the
    /// commit is sent by the shared `playWitness`). Cost: O(moves).
    static func witnessMoves(_ entry: PrismCurriculumEntry) -> [PhasePrismScenarios.Command] {
        entry.moves.map { (move: PrismMove) -> PhasePrismScenarios.Command in Game.command(move) }
    }

    /// The sort key of `move` for the iOS-compatibility order: [kind, index], kind 0 for a harmonic move (index its
    /// packet) and 1 for a phase move (index its chamber). Cost: O(1).
    private static func kindIndexKey(_ move: PrismMove) -> [Int] {
        switch move.variable {
        case .harmonic(let packet): [0, packet]
        case .chamber(let chamber): [1, chamber]
        }
    }

    /// The iOS-compatibility moves of `entry` with `movesLeft` moves left: the witness moves stably sorted by (kind,
    /// index) (the shared C4 `stablySorted`) when, through the shared B3 `orderedIfLegal`, the sorted list keeps the
    /// witness's count, fits `movesLeft`, every move applies in order from the start setting
    /// (`PhasePrismPuzzle.apply`) and they end on the certified target, where the crystal is solved; else the
    /// witness's own moves. Cost: O(moves · log moves + moves · (chambers + packets)) plus one judgement.
    static func compatibilityMoves(_ entry: PrismCurriculumEntry, movesLeft: Int) -> [PrismMove] {
        let ordered: [PrismMove] = Self.stablySorted(entry.moves, by: Self.kindIndexKey)
        let puzzle: PhasePrismPuzzle = PhasePrismPuzzle(level: entry.level)
        return Self.orderedIfLegal(
            ordered, fallback: entry.moves, start: entry.level.startSetting, movesLeft: movesLeft,
            precheck: ordered.count == entry.moves.count,
            apply: { (move: PrismMove, setting: PrismSetting) -> PrismSetting? in puzzle.apply(move, to: setting) },
            reached: { (setting: PrismSetting) -> Bool in setting == entry.target && puzzle.isSolved(setting) })
    }

    /// The catalog entry of level `number` (id "pp-" and three digits), or nil. Cost: O(levels).
    func catalogEntry(_ number: Int) -> PrismCurriculumEntry? {
        let id: String = PrismProgress.id(of: number)
        for entry in core.session.catalog.entries where entry.level.id == id { return entry }
        return nil
    }

    /// Whether the open level is at its start: the start setting and no move spent (it was just opened).
    /// Cost: O(chambers + packets).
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
        let moves: [PhasePrismScenarios.Command] = Self.witnessMoves(entry)
        require(moves.count == entry.moveCount)
        // Phase Prism's play takes one action per tick (`staleTick` for a tick not after the last, R03-G08-01), so a
        // gap of 0 (the Gesture analog) plays the moves 1 step apart, the closest the rule allows (analysis A19).
        playWitness(moves, firstSteps: firstSteps, gap: max(gap, 1), solvedCode: PuzzleCoreParts.solvedCode)
    }

    /// The input entries of pp-001: its witness's first move, its second (or, for a one-move witness such as
    /// pp-001's `prism.phase [0, 1]`, the first move's inverse `prism.phase [0, −1]`) and an undo,
    /// ``PhasePrismScenarios/inputGap`` steps apart; the play stays open (no commit).
    mutating func playInput() {
        guard let entry = catalogEntry(1), let first = entry.moves.first else {
            require(false)
            return
        }
        let second: PrismMove = entry.moves.count > 1 ? entry.moves[1] : Game.inverse(first)
        let gap: Int = PhasePrismScenarios.inputGap
        for move in [first, second] {
            let command: PhasePrismScenarios.Command = Game.command(move)
            send(command.control, command.values, steps: gap, expect: .accepted)
        }
        send("play.undo", steps: gap, expect: .accepted)
        require(core.outcome == nil)
    }

    /// The rejection entries on the opening (see the file header): each must be refused, so the digest stays the
    /// initial one. Values that depend on the level (the nudge chamber c, a fixed chamber, a locked packet, a chamber
    /// or packet past the level) are read from pp-001; the ones its level lacks are left out (on pp-001:
    /// `fixedChamber` is not in its manifest).
    mutating func playRejections() {
        let level: PhasePrismLevel = core.play.level
        let chambers: Int = level.chambers.count
        let packets: Int = level.packets.count
        guard Game.firstMove(self) != nil else {
            require(false)
            return
        }
        let c: Double = Double(Game.nudgeChamber(self))
        // Values outside the declared ranges (the engine refuses them `action.out-of-range`).
        refuse("prism.phase", [24, 1])
        refuse("prism.phase", [-1, 1])
        refuse("prism.phase", [c, 2])
        refuse("prism.phase", [c, -2])
        refuse("prism.harmonic", [3, 1])
        refuse("prism.harmonic", [-1, 1])
        refuse("prism.harmonic", [0, 2])
        refuse("prism.harmonic", [0, -2])
        refuseShared(.tailRanges(negativeSettings: true))
        // Fractional values inside the ranges (the core refuses them `r03-g08.not-whole`).
        refuse("prism.phase", [0.5, 1])
        refuse("prism.phase", [c, 0.5])
        refuse("prism.harmonic", [0.5, 1])
        refuse("prism.harmonic", [0, 0.5])
        refuseShared(.tailFractions)
        // The play's own refusals (`r03-g08.<reason>`): a fixed chamber (`fixedChamber`) and a one-harmonic packet
        // (`harmonicLocked`), each left out when the level has no such dial (pp-001 has no fixed chamber; its one
        // packet allows one harmonic); direction 0 (`badDirection`); a chamber and a packet past the level
        // (`unknownControl`); nothing to undo or redo. The play takes an action only at a tick after its last (0 at
        // the opening) and a refusal keeps that tick, so one idle step first lets each later refusal reach its rule.
        idleUnchanged(1)
        refuseDialKinds(level)
        refuse("prism.phase", [c, 0])
        if chambers <= PhasePrismExperienceCore.chamberRange.upperBound {
            refuse("prism.phase", [Double(chambers), 1])
        }
        if packets <= PhasePrismExperienceCore.packetRange.upperBound {
            refuse("prism.harmonic", [Double(packets), 1])
        }
        refuseShared(.emptyHistory)
        // The adapter's refusals: a locked level (`r03-g08.locked`), watching without a kept solution
        // (`r03-g08.no-solution`).
        refuseShared(.adapter(lastLevel: true))
        // Wrong value counts (the engine refuses them `action.wrong-value-count`).
        refuse("prism.phase")
        refuse("prism.phase", [c])
        refuse("prism.phase", [c, 1, 1])
        refuse("prism.harmonic")
        refuse("prism.harmonic", [0])
        refuse("prism.harmonic", [0, 1, 1])
        refuseShared(.tailValueCounts(hint: true))
    }

    /// The `fixedChamber` and `harmonicLocked` refusals of `level`: a phase step +1 of its first fixed chamber and a
    /// harmonic step +1 of its first one-harmonic packet; each left out when the level has no such dial within the
    /// declared range (pp-001 … pp-005 have no fixed chamber; the first is on pp-022).
    private mutating func refuseDialKinds(_ level: PhasePrismLevel) {
        if let chamber = level.chambers.firstIndex(where: { (item: PrismChamber) -> Bool in !item.adjustable }),
           chamber <= PhasePrismExperienceCore.chamberRange.upperBound {
            refuse("prism.phase", [Double(chamber), 1])
        }
        if let packet = level.packets.firstIndex(where: { (item: PrismPacket) -> Bool in !item.isAdjustable }),
           packet <= PhasePrismExperienceCore.packetRange.upperBound {
            refuse("prism.harmonic", [Double(packet), 1])
        }
    }

    /// The open-ended Failure analog (Clarifications Q2; see the file header), the shared D1
    /// `failOpenOnFirstUnsolvedPair` (R03-G09-10) over the game's parts: the level at its start and unsolved there;
    /// the first of ``PhasePrismScenarios/movePairs(_:)`` ((f, f⁻¹), then (f⁻¹, f)) whose move applies from the start
    /// and leaves the crystal unsolved (`PhasePrismPuzzle.apply` and `isSolved`; none marks the script broken and
    /// sends nothing), alternated over the whole remaining budget, the first after 1 step and the others 1 step apart,
    /// each accepted; then `play.commit`, which must be accepted and leave the play open with a `failedCommit` and no
    /// outcome (the state the budget ends on, the start for an even count or the moved setting for an odd one, is
    /// unsolved either way); then the pair's move once more, which must be refused `r03-g08.budgetExhausted`. Never
    /// `level-failed`. The same entries as the body it replaced, so the manifest is byte-identical.
    mutating func fail() {
        let level: PhasePrismLevel = core.play.level
        let start: PrismSetting = core.playState.setting
        let puzzle: PhasePrismPuzzle = PhasePrismPuzzle(level: level)
        let solvesAfter: (PrismMove) -> Bool? = { (move: PrismMove) -> Bool? in
            puzzle.apply(move, to: start).map { (moved: PrismSetting) -> Bool in puzzle.isSolved(moved) }
        }
        let leftOpen: (PhasePrismExperienceCore) -> Bool = { (played: PhasePrismExperienceCore) -> Bool in
            if case .failedCommit = played.playState.outcome { return true }
            return false
        }
        failOpenOnFirstUnsolvedPair(Game.movePairs(self), atStart: atStart, startSolved: puzzle.isSolved(start),
                                    solvesAfter: solvesAfter, command: Game.command, remaining: movesLeft,
                                    leftOpen: leftOpen, exhaustedCode: PhasePrismScenarios.budgetExhaustedCode)
    }

    /// The longest legal sweep of the open level: f and f⁻¹ alternated while the budget allows (the first after
    /// `firstSteps` steps, the others 1 step apart; the shared B2 `sweepFirstPair` over
    /// ``PhasePrismScenarios/movePairs(_:)``, whose first pair (f, f⁻¹) is legal from the start since the witness
    /// starts there, f⁻¹ legal from the moved setting since it returns to the start); no commit, so nothing is judged.
    /// The level must be at its start.
    mutating func sweep(firstSteps: Int = 1) {
        sweepFirstPair(Game.movePairs(self), atStart: atStart, command: Game.command, remaining: movesLeft,
                       firstSteps: firstSteps)
    }

    /// Plays the open level `number`'s certified moves in (kind, index) order with
    /// ``compatibilityMoves(_:movesLeft:)`` (else the witness's order), then commits, which must solve the level (each
    /// move and the commit 1 step apart, through the shared `playWitness`, S1). The level must be at its start (it was
    /// just opened).
    mutating func setToTarget(_ number: Int) {
        guard let entry = catalogEntry(number), core.levelID == entry.level.id else {
            require(false)
            return
        }
        require(atStart)
        let moves: [PhasePrismScenarios.Command] = Self.compatibilityMoves(entry, movesLeft: movesLeft).map {
            (move: PrismMove) -> PhasePrismScenarios.Command in Game.command(move)
        }
        playWitness(moves, firstSteps: 1, gap: 1, solvedCode: PuzzleCoreParts.solvedCode)
    }
}
#endif
