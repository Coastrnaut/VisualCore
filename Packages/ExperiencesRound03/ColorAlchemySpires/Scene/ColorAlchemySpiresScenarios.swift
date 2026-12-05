// ColorAlchemySpiresScenarios — feature R03-G05-10 (T-R03G0510-019, research R3/R3a) (spec Clarifications Q2;
// data-model.md §Spires scenario game; contracts/api.md). The scenario manifest the verification runner plays for
// Color Alchemy Spires, a round-three game, all short (owner rule of 2026-11-13). As Harmonic Archipelago's
// (R03-G04-10), this file holds only the game's moves: the manifest assembly, the nine standard scenarios and the
// acceptance and fault dispatches are the shared `ArchivedScenarioBuilder` over the `ArchivedScenarioGame` conformance
// below (VisualCoreExperience; owner reuse ruling of 2026-12-03), on the shared `ArchivedScenarioPlan` and
// `ScenarioScript`. Every scenario is prepared with seed 0, which opens cas-001 fresh (every seed does, R03-G05-08).
//
// Names (research R3a), all read from the open level at its start stacks (every move below that uses them is sent
// right after the level was opened): c is the level's first open plinth (a plinth, not a rock, not fixed, with room on
// its start stack) and k the first disc kind the tray holds at the start; the nudge is `spire.place [c, k]` and its
// inverse `spire.lift [c]`. A level with no open plinth (cas-003: three full plinths of height 1 and three rocks) has
// no place to nudge with; its nudge is `spire.lift [c]` on the first plinth with a disc and its inverse
// `spire.place [c, top]` of the lifted kind (the pair order of ``ColorAlchemySpiresScenarios/movePairs(_:)``). The
// witness w of a level is `ColorAlchemySpiresReplay.actions(for:)` on its certified witness without the final commit,
// as `spire.place [cell, kind]` and `spire.lift [cell]`; its tick is the engine's step index, which never decreases,
// so no move is stale. 141 scenarios, in this order:
//   - the nine standard ones: launch-first-frame (initial digest), input-response (cas-001's first witness move, its
//     second or else the first's inverse, and an undo, 10 steps apart), completion (cas-001's witness and
//     `play.commit`, `level-solved`), rejection (only refused actions: values outside the declared ranges,
//     fractional values `r03-g05.not-whole`, wrong value counts, the play's refusals — a place or lift on a rock
//     `rock`, on a fixed spire `fixedSpire`, a place of a kind the tray has run out of `trayEmpty`, on a full stack
//     `stackFull`, of a kind past the tray `unknownKind`, a lift of an empty plinth `stackEmpty`, a cell past the
//     board `unknownControl`, nothing to undo or redo — a locked `level.open`, watching without a kept solution;
//     never an undeclared control; a refusal whose cell or kind cas-001 lacks is left out: cas-001 has no rock, no
//     fixed spire and no exhausted tray kind, so `rock`, `fixedSpire` and `trayEmpty` are not in its manifest, as the
//     rejection scenario must end at the initial digest and cannot reach another level), save-restore and reset
//     (input-response's entries; final digest, reset digest), suspend-resume, teardown-reentry (5 cycles) and
//     cancel-prepare (no entries);
//   - `full-playthrough`: cas-001, cas-002 and cas-003 won by their certified witnesses and `play.commit`, with
//     `level.open` between them (each win opens the next level), outcome `level-solved`;
//   - `hero`: cas-001 won; outcome `level-solved` and the frame probes of ``ColorAlchemySpiresFrameProbes``;
//   - `acceptance-01` … `acceptance-80`: one per archived row R03-G05-S001 … S080 (docs/archive/planning/rounds/
//     round3.md §R03-G05, lines 6287 … 6366), named and titled by ``ColorAlchemySpiresScenarios/plan``. Row r keeps
//     its archived condition and its archived level, seed and config group as text, but runs on level
//     (r − 1) mod 5 + 1 (research R3: every seed opens cas-001, levels open only after the one before is solved and
//     the checked restore refuses a locked level, so only the levels reachable in at most four certified wins are
//     scripted). It first wins the levels before its level by their witnesses and `play.commit`, opens its level with
//     `level.open`, then plays the analog of its condition (research R3a):
//       Load/reset        the nudge, `play.restart`: the digest right after `level.open` again;
//       Win               w, `play.commit`: `level-solved`;
//       Failure           a move and its inverse alternated on one plinth until the budget is spent, `play.commit`:
//                         `level-failed` (the first pair of ``ColorAlchemySpiresScenarios/movePairs(_:)`` whose moved
//                         board is judged unsolved: on cas-001 the nudge `spire.place [1, 0]` is the witness itself
//                         and the budget 5 is odd, so the pair is `spire.place [1, 1]` / `spire.lift [1]`);
//       Undo/redo         the nudge, `play.undo`, `play.redo`, the divergent inverse, then `play.redo` refused
//                         (`r03-g05.nothingToRedo`);
//       Replay            w, `play.commit`, `watch.start [L]`, `watch.step` × the kept solution's action count (its
//                         commit included), one more `watch.step` refused (`r03-g05.watch-end`), `watch.stop`;
//       Gesture           w's moves 0 steps apart, `play.commit`: `level-solved`;
//       Accessibility     `settings.clues [1]`, `hint.next`, then w and `play.commit` (settings and the ladder level
//                         are not digested; one hint does not make the play aided);
//       Graphics          w, `play.commit`; the probes of ``ColorAlchemySpiresFrameProbes``;
//       Performance       the nudge and its inverse alternated while the budget allows (at most 50 moves), then
//                         ``ColorAlchemySpiresScenarios/idleSteps`` idle steps;
//       Privacy           `settings.tutorial` 0 and 1, `settings.clues` 0, 1 and 2: the play part unchanged;
//       Backgrounding     the nudge, then idle steps: the digest unchanged (lifecycle: `suspend-resume`);
//       iOS compatibility the certified target built in cell order (per plinth in ascending cell order the lifts down
//                         to the part it shares with the target, then the target's discs bottom first), when every
//                         move of that order is legal from the start and they fit the moves left; else w's own order;
//                         then `play.commit`: `level-solved` (on cas-001 … cas-005 each witness changes one plinth, so
//                         both orders agree);
//   - `fault-01` … `fault-50`: one per archived case F001 … F050 (round3.md lines 6371 … 6420), titled by the plan,
//     on level (f − 1) mod 5 + 1 reached the same way, the case's tick count (9 · f) spent as the steps before its
//     injection entry, then the logic part of its mutation (research R3a): "nudge, idle ticks" for the GL-side and
//     lifecycle kinds, whose rendering part is `ColorAlchemySpiresFaultTests` on the simulator, and for a drag's
//     double tap and a two-finger release; `spire.place [c, 6]` refused (invalid zero tick: a kind beyond the
//     declared range); `spire.place [c, 0.5]` refused (NaN input payload: JSON carries no NaN; the core refuses it
//     `r03-g05.not-whole`); `spire.lift [−1]` refused (negative parameter, outside the declared range);
//     `spire.place [36, 0]` (outside the declared range) and `spire.lift [n]` with n the level's cell count
//     (`r03-g05.unknownControl`, or outside the range for 36 cells) refused (excess object count); w and
//     `play.commit` (end-of-level save); `level.open [101]` and the locked next level refused (level catalog
//     mismatch); `settings.tutorial [0]` with the play unchanged (unavailable optional feature); `play.undo` past the
//     start refused (multiple undo stacks); the full sweep (long procedural scene). A refused injection leaves the
//     digest unchanged.
//
// Every expected result code, digest and outcome is derived by the builder playing these moves on a
// `ColorAlchemySpiresExperienceCore` exactly as the engine plays them (`ScenarioScript`: each entry's steps through
// `update(step:)`, then the action stamped with the step index, checked by `ExperienceInput.validate` against the
// core's 13 controls first, a refused action changing nothing; digests with the experience id as domain), never
// written by hand. The moves' own invariants (an accepted witness move, a solved or failed commit, a refused
// injection, a level at its start when a move pair is read, an unsolved board on both sides of the failure's pair)
// are checked while building (`require`): if one does not hold, `manifest(for:)` returns nil and the scenario tests
// fail instead of recording a wrong expectation.
//
// Size: the prefix that reaches cas-00L has one entry per witness move of the levels before it, their commits and
// opens (well under 100 entries); the 141 scenarios stay far under `ScenarioManifest.maxBytes` (4 MiB). The JSON file
// is written by the scenario tests with UPDATE_SCENARIO_MANIFEST=1. Every loop is bounded (levels ≤ 5, witness ≤ 50
// moves, budget ≤ 50, cells ≤ 36, kinds ≤ 6, heights ≤ 3, steps ≤ 450 per entry); deterministic; no clock, no random
// source.
//
// The frame probes are a `BackdropFrameProbes` pair (R03-G04-10 L3), and `scenarios()`, `manifest(for:)`, `open`,
// `reach`, `watch`, `levelID(number:)` and the script's `refuse` are the `ArchivedScenarioGame` defaults (L2) over
// `keptActionCount(_:level:)`. The members marked `// P5:` are the ones the P5 defaults on
// `ArchivedScenarioGame where Core: PuzzleExperienceCore` (research R2) replace once they land.
import ColorAlchemySpiresCore
import Foundation
import VisualCoreExperience
import VisualCoreSimulation

/// The frame probes of Color Alchemy Spires: two points of the backdrop, outside the fitted scene, whose colour class
/// is `dark` (the lit drawing clears to the dark backdrop). The presenter's `probes(_:)` must return exactly
/// ``frameProbes`` once the real scene has drawn a frame (none for the fallback), and the manifest's `hero` and
/// Graphics acceptance scenarios expect exactly ``probes``: the runner compares a manifest probe with the colour class
/// it reads at the presenter's probe of the same name, so a probe value is always a `FrameColorClass` raw value.
public enum ColorAlchemySpiresFrameProbes {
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
/// The shared scenario script played on Color Alchemy Spires' experience core.
typealias SpiresScript = ScenarioScript<ColorAlchemySpiresExperienceCore>

/// The scenario manifest of Color Alchemy Spires (see the file header): 141 scenarios built by the shared
/// `ArchivedScenarioBuilder` from the moves below, every expectation derived by play.
///
/// Cost: one build plays a few thousand actions on value copies of the core (milliseconds plus the digests).
/// Deterministic; reads no clock and no random source.
public enum ColorAlchemySpiresScenarios: ArchivedScenarioGame {
    /// The experience core the scenarios are played on.
    public typealias Core = ColorAlchemySpiresExperienceCore

    /// A move of the open level and the move that undoes it on the board (a place and the lift of the same plinth,
    /// or a lift and the place of the lifted kind).
    typealias MovePair = (move: SpireMove, back: SpireMove)

    // P5: the builder constants (seed 0, round 3, playthrough [1, 2, 3], 30 idle steps, 10 input steps, 5 cycles and
    // the solved code) are P5 defaults; the game then keeps only its id, plan and probes.
    /// The seed of every scenario: 0, which opens cas-001 fresh. Cost: O(1).
    public static let manifestSeed: UInt64 = 0
    /// The round of the game in the manifest: 3. Cost: O(1).
    public static let manifestRound: Int = 3
    /// The levels `full-playthrough` wins in order, with `level.open` between them. Cost: O(1).
    public static let playthroughLevels: [Int] = [1, 2, 3]
    /// The idle steps of an analog that proves the digest does not move without an action. Cost: O(1).
    public static let idleSteps: Int = 30
    /// The steps between the input actions of input-response, save-restore and reset. Cost: O(1).
    public static let inputGap: Int = 10
    /// The teardown and reentry cycles of `teardown-reentry`. Cost: O(1).
    public static let reentryCycles: Int = 5
    /// The outcome code of a solved play, `level-solved` (``PuzzleCoreParts/solvedCode``). Cost: O(1).
    public static let solvedCode: String = PuzzleCoreParts.solvedCode
    /// The experience id the default manifest is written for: "r03-g05.color-alchemy-spires". Cost: O(1).
    public static let experienceID: String = ColorAlchemySpiresExperienceCore.exampleExperienceID
    /// The probes the `hero` and Graphics scenarios expect: ``ColorAlchemySpiresFrameProbes/probes``. Cost: O(1).
    public static let frameProbes: [String: String] = ColorAlchemySpiresFrameProbes.probes

    /// The archived seeds of rows R03-G05-S001 … S080, verbatim and in row order (round3.md §R03-G05, lines
    /// 6287 … 6366, the seed after "with seed" in each row's second column).
    static let archivedSeeds: [String] = [
        "eb7e55f64d06", "c3e30c5aedae", "7b299b653417", "9e8c5501399c", "ed005fe8303c", "f16c3ed617c3",
        "03db9b62bb8a", "e9ce548d684c", "73fadf978b0d", "db16d37d6cf0", "43aa8c119cc7", "1f2038acc2e5",
        "1e74a5597eab", "8e4b354f45f5", "c44860b61534", "b38934238ecd", "60e19e2aadf9", "2ed1192823bc",
        "17ae2fd30b52", "6d43673f83c9", "d2888e023798", "036844c7eba4", "32756f7e97fd", "a5c19495ba47",
        "bbd48dc8e547", "f21d7df26788", "8eb2d265d3b4", "511db5878994", "883d47a2a844", "2f4951ce4392",
        "a3419f02b2da", "a80c0b0347a7", "22c944513044", "a686a18e5599", "ba5ebd2f429f", "a9b51e576f9e",
        "dec581d0abc9", "81695d0f1363", "a6695f2d3953", "92277efd2940", "a23fcf9e2b0a", "7e65d731b5e5",
        "eac1daa123a5", "587e2d3375c1", "639dcf35d112", "9671b9ef29ea", "fa06cc4e6326", "955ea9190d5e",
        "d58012cf54bb", "36cb7c324093", "0d183d1c6999", "a00991831fab", "96ef3ad9e097", "596e5f66dc2c",
        "a4a1de6aebbf", "8427e1d13eea", "3328bdbcee94", "4f6fcad258cf", "621bab939a14", "cb75b292aff0",
        "10bdfed1949a", "f2dc8e3314f9", "e5ffdfdba52d", "50240f7ee0d7", "28e05f0f905e", "628b4249badc",
        "7196231c177f", "9ff7796c15cb", "29b7f7665d11", "1b112541b7a3", "f94787dfd793", "4913db6f6c53",
        "1e0042475740", "7e2b87d31818", "74a9a5b68101", "457a5bdeb975", "955bad50b33b", "0ef018798aa8",
        "fa11671f8076", "1388c56a6260",
    ]

    /// The archived plan of Color Alchemy Spires: game code "R03-G05", level prefix "cas" (the plan adds the dash:
    /// "cas-001") and the 80 archived seeds of rows S001 … S080 (its names, conditions, kinds, tick counts and
    /// titles). Nil only if the seeds were malformed (they are not; the scenario tests check it), and then
    /// ``manifest(for:)`` is nil too. Cost: O(1) after the first read.
    public static let plan: ArchivedScenarioPlan? =
        ArchivedScenarioPlan(gameCode: "R03-G05", levelPrefix: "cas", seeds: archivedSeeds)

    // MARK: Level reads

    /// The move pairs of `level` from its start stacks, in this order: for every open plinth in ascending cell
    /// order (a plinth whose start stack has room), a place of every kind the start tray holds in ascending kind
    /// order with the lift of that plinth; then for every plinth with a disc in ascending cell order, the lift of its
    /// top disc with the place of that kind. The first pair is the nudge (`spire.place [c, k]`, `spire.lift [c]`).
    /// Empty only for a level with no open plinth and no disc on a plinth (never for the catalog).
    ///
    /// Cost: O(cells · kinds + cells · heights) (at most 36 · 6 + 36 pairs). Deterministic.
    static func movePairs(_ level: ColorAlchemySpiresLevel) -> [MovePair] {
        let start: [[Int]] = level.startStacks.cells
        let left: [Int] = ColorAlchemySpiresField.trayLeft(level, stacks: level.startStacks)
        var pairs: [MovePair] = []
        for cell in 0..<min(level.cells.count, start.count)
        where level.isBuildable(cell) && start[cell].count < level.heights {
            for kind in 0..<left.count where left[kind] > 0 {
                pairs.append((move: .place(cell: cell, kind: kind), back: .lift(cell: cell)))
            }
        }
        for cell in 0..<min(level.cells.count, start.count) where level.isBuildable(cell) {
            if let top = start[cell].last {
                pairs.append((move: .lift(cell: cell), back: .place(cell: cell, kind: top)))
            }
        }
        return pairs
    }

    /// The cell a move names. Cost: O(1).
    static func cell(of move: SpireMove) -> Int {
        switch move {
        case .place(let cell, _): cell
        case .lift(let cell): cell
        }
    }

    /// A move as its control and values: `spire.place [cell, kind]` or `spire.lift [cell]`. Cost: O(1).
    static func command(_ move: SpireMove) -> (control: String, values: [Double]) {
        switch move {
        case .place(let cell, let kind): ("spire.place", [Double(cell), Double(kind)])
        case .lift(let cell): ("spire.lift", [Double(cell)])
        }
    }

    /// The nudge cell c of the open level: the cell of its first move pair (its first open plinth, else its first
    /// plinth with a disc), or 0 when it has none. Cost: as ``movePairs(_:)``.
    static func nudgeCell(_ script: ScenarioScript<Core>) -> Int {
        movePairs(script.core.play.level).first.map { (pair: MovePair) -> Int in cell(of: pair.move) } ?? 0
    }

    // MARK: Protocol values

    // P5: the default `keptActionCount` reads the core's kept solution the same way.
    /// The action count of the kept solution of level `id` in `core` (its commit included), nil when none is kept;
    /// the shared `watch` steps through it. Cost: O(kept solutions).
    public static func keptActionCount(_ core: Core, level id: String) -> Int? {
        core.keptSolution(level: id)?.actions.count
    }

    /// A script on the opening (cas-001 fresh); nil when the bundled catalog does not load. Cost: one catalog read
    /// (cached per process).
    public static func opening(id: ExperienceID) -> ScenarioScript<Core>? {
        SpiresScript.spiresOpening(id: id)
    }

    /// The nudge, one accepted move: the open level's first move pair's move (`spire.place [c, k]`; on a level with no
    /// open plinth `spire.lift [c]`). A level without a pair gives `spire.lift [0]`, which its empty or rock cell
    /// refuses, so the accepted expectation breaks the script (fail-closed). Cost: as ``movePairs(_:)``.
    public static func nudge(_ script: ScenarioScript<Core>) -> (control: String, values: [Double]) {
        guard let pair = movePairs(script.core.play.level).first else { return ("spire.lift", [0]) }
        return command(pair.move)
    }

    /// The nudge's inverse, the divergent move after an undo and a redo: `spire.lift [c]` (on a level with no open
    /// plinth `spire.place [c, top]`). Cost: as ``movePairs(_:)``.
    public static func nudgeBack(_ script: ScenarioScript<Core>) -> (control: String, values: [Double]) {
        guard let pair = movePairs(script.core.play.level).first else { return ("spire.lift", [0]) }
        return command(pair.back)
    }

    // P5: the default prelude is the same `[settings.clues 1, hint.next]`.
    /// The entries before the Accessibility win: `settings.clues [1]` and `hint.next` (neither is digested; one
    /// hint does not make the play aided). Cost: O(1).
    public static func accessibilityPrelude(_ script: ScenarioScript<Core>) -> [(control: String, values: [Double])] {
        [("settings.clues", [1]), ("hint.next", [])]
    }

    /// The invalid zero tick injection: `spire.place [c, 6]` (a kind beyond the declared range 0 … 5).
    /// Cost: as ``nudgeCell(_:)``.
    public static func zeroTickInjections(_ script: ScenarioScript<Core>) -> [(control: String, values: [Double])] {
        [("spire.place", [Double(nudgeCell(script)), 6])]
    }

    /// The NaN payload injection: `spire.place [c, 0.5]` (JSON carries no NaN; `r03-g05.not-whole`).
    /// Cost: as ``nudgeCell(_:)``.
    public static func nanInjections(_ script: ScenarioScript<Core>) -> [(control: String, values: [Double])] {
        [("spire.place", [Double(nudgeCell(script)), 0.5])]
    }

    /// The negative parameter injection: `spire.lift [−1]` (outside the declared range). Cost: O(1).
    public static func negativeInjections(_ script: ScenarioScript<Core>) -> [(control: String, values: [Double])] {
        [("spire.lift", [-1])]
    }

    /// The excess object count injections: `spire.place [36, 0]` (outside the declared range) and `spire.lift [n]`
    /// with n the open level's cell count (`r03-g05.unknownControl`, or outside the range for 36 cells). Cost: O(1).
    public static func excessInjections(_ script: ScenarioScript<Core>) -> [(control: String, values: [Double])] {
        [("spire.place", [36, 0]), ("spire.lift", [Double(script.core.play.level.cells.count)])]
    }

    // MARK: Protocol moves

    // P5: the six forwarders below (win, playInput, playRejections, fail, sweep, setToTarget) are P5 defaults over
    // the game's script extension.
    /// Wins the open level `number` by its certified witness and `play.commit` (see the script's
    /// `win(_:firstSteps:gap:)`).
    public static func win(_ script: inout ScenarioScript<Core>, _ number: Int, firstSteps: Int, gap: Int) {
        script.win(number, firstSteps: firstSteps, gap: gap)
    }

    /// The input entries of cas-001 (see the script's `playInput()`).
    public static func playInput(_ script: inout ScenarioScript<Core>) {
        script.playInput()
    }

    /// The rejection entries on the opening (see the script's `playRejections()`).
    public static func playRejections(_ script: inout ScenarioScript<Core>) {
        script.playRejections()
    }

    /// Spends the open level's budget without solving and commits (see the script's `fail()`).
    public static func fail(_ script: inout ScenarioScript<Core>) {
        script.fail()
    }

    /// The longest legal sweep of the open level (see the script's `sweep(firstSteps:)`).
    public static func sweep(_ script: inout ScenarioScript<Core>, firstSteps: Int) {
        script.sweep(firstSteps: firstSteps)
    }

    /// Builds the open level `number`'s target and commits (see the script's `setToTarget(_:)`).
    public static func setToTarget(_ script: inout ScenarioScript<Core>, _ number: Int) {
        script.setToTarget(number)
    }
}

/// Color Alchemy Spires' moves on a shared scenario script: the opening, catalog lookups, witness play, the rejection
/// set and the analogs that depend on the level (see the file header of `ColorAlchemySpiresScenarios.swift`).
///
/// Cost: O(cells · heights + kinds) per action plus a digest when recorded. Deterministic.
extension ScenarioScript where Core == ColorAlchemySpiresExperienceCore {
    /// The scenario game whose helpers the moves use.
    private typealias Game = ColorAlchemySpiresScenarios

    /// A script on the opening (cas-001 fresh, as `prepare(seed:)` gives for every seed); nil when the bundled catalog
    /// does not load or has no cas-001. Cost: one catalog read (cached per process). Deterministic.
    static func spiresOpening(id: ExperienceID) -> SpiresScript? {
        guard let catalog = try? ColorAlchemySpiresGame.loadCatalog(),
              let session = PuzzleSession<ColorAlchemySpiresGame>.opening(catalog: catalog) else { return nil }
        return SpiresScript(id: id, core: ColorAlchemySpiresExperienceCore(session: session))
    }

    /// The certified witness of `entry` (its target, moves, changed plinths, solving stackings and contrast; no
    /// certificate). Cost: O(moves).
    static func witness(_ entry: SpireCurriculumEntry) -> SpireWitness {
        SpireWitness(target: entry.target, moves: entry.moves, changedPlinths: entry.changedPlinths,
                     solvingStackings: entry.solvingStackings, work: 1, contrast: entry.contrast, certificate: nil)
    }

    /// The certified witness moves of `entry` as `spire.place [cell, kind]` and `spire.lift [cell]` commands: the
    /// moves of `ColorAlchemySpiresReplay.actions(for:)` on the entry's witness, without their final commit.
    /// Cost: O(moves).
    static func witnessMoves(_ entry: SpireCurriculumEntry) -> [(control: String, values: [Double])] {
        var result: [(control: String, values: [Double])] = []
        for action in ColorAlchemySpiresReplay.actions(for: witness(entry)) {
            switch action {
            case .place(let cell, let kind, _): result.append(("spire.place", [Double(cell), Double(kind)]))
            case .lift(let cell, _): result.append(("spire.lift", [Double(cell)]))
            default: break
            }
        }
        return result
    }

    /// The moves that build `entry`'s target in cell order: per plinth in ascending cell order, a lift of every disc
    /// above the part its start stack shares with the target stack (from the bottom), then a place of every target
    /// disc above that part, bottom first. Empty when the target has another cell count. Cost: O(cells · heights).
    static func cellOrderMoves(_ entry: SpireCurriculumEntry) -> [SpireMove] {
        let start: [[Int]] = entry.level.startStacks.cells
        let target: [[Int]] = entry.target.cells
        guard start.count == target.count, start.count == entry.level.cells.count else { return [] }
        var moves: [SpireMove] = []
        for cell in 0..<start.count where entry.level.isBuildable(cell) {
            let from: [Int] = start[cell]
            let to: [Int] = target[cell]
            var common: Int = 0
            while common < from.count && common < to.count && from[common] == to[common] { common += 1 }
            for _ in common..<from.count { moves.append(.lift(cell: cell)) }
            for index in common..<to.count { moves.append(.place(cell: cell, kind: to[index])) }
        }
        return moves
    }

    /// The iOS-compatibility build of `entry` with `movesLeft` moves left: ``cellOrderMoves(_:)`` when every move
    /// applies from the start stacks (`ColorAlchemySpiresField.apply`: a buildable plinth, a kind the tray still
    /// holds, room or a disc), they reach the target and fit `movesLeft`; else the witness's own moves.
    /// Cost: O(moves · cells · heights).
    static func targetBuild(_ entry: SpireCurriculumEntry, movesLeft: Int) -> [SpireMove] {
        let ordered: [SpireMove] = cellOrderMoves(entry)
        var stacks: SpireStacks = entry.level.startStacks
        var legal: Bool = !ordered.isEmpty && ordered.count <= movesLeft
        for move in ordered where legal {
            if let next = ColorAlchemySpiresField.apply(move, to: stacks, in: entry.level) {
                stacks = next
            } else {
                legal = false
            }
        }
        return legal && stacks == entry.target ? ordered : entry.moves
    }

    /// The catalog entry of level `number` (id "cas-" and three digits), or nil. Cost: O(levels).
    func catalogEntry(_ number: Int) -> SpireCurriculumEntry? {
        let id: String = SpireProgress.id(of: number)
        for entry in core.session.catalog.entries where entry.level.id == id { return entry }
        return nil
    }

    /// Wins the open level `number` by its certified witness (the first move after `firstSteps` steps, the others
    /// `gap` steps apart) and `play.commit`, which must solve it.
    mutating func win(_ number: Int, firstSteps: Int = 1, gap: Int = 1) {
        guard let entry = catalogEntry(number), core.levelID == entry.level.id else {
            require(false)
            return
        }
        let moves: [(control: String, values: [Double])] = Self.witnessMoves(entry)
        require(moves.count == entry.moveCount)
        for (index, command) in moves.enumerated() {
            send(command.control, command.values, steps: index == 0 ? firstSteps : gap, expect: .accepted)
        }
        send("play.commit", steps: moves.isEmpty ? firstSteps : 1, expect: .accepted)
        require(core.outcome?.code == PuzzleCoreParts.solvedCode)
    }

    /// The input entries of cas-001: its witness's first move, its second (or, for a one-move witness such as
    /// cas-001's `spire.place [1, 0]`, the first move's inverse `spire.lift [1]`) and an undo,
    /// ``ColorAlchemySpiresScenarios/inputGap`` steps apart; the play stays playing (no commit).
    mutating func playInput() {
        guard let entry = catalogEntry(1), let firstMove = entry.moves.first else {
            require(false)
            return
        }
        let second: SpireMove
        if entry.moves.count > 1 {
            second = entry.moves[1]
        } else {
            switch firstMove {
            case .place(let cell, _): second = .lift(cell: cell)
            case .lift(let cell): second = .place(cell: cell, kind: entry.level.startStacks.cells[cell].last ?? 0)
            }
        }
        let gap: Int = ColorAlchemySpiresScenarios.inputGap
        for move in [firstMove, second] {
            let command: (control: String, values: [Double]) = Game.command(move)
            send(command.control, command.values, steps: gap, expect: .accepted)
        }
        send("play.undo", steps: gap, expect: .accepted)
        require(core.outcome == nil)
    }

    /// The rejection entries on the opening (see the file header): each must be refused, so the digest stays the
    /// initial one. Values that depend on the level (the nudge cell c, a rock, a fixed spire, an exhausted kind, a
    /// full or empty plinth, a kind past the tray, a cell past the board) are taken from cas-001; the ones its level
    /// lacks are left out (on cas-001: `rock`, `fixedSpire` and `trayEmpty`).
    mutating func playRejections() {
        let level: ColorAlchemySpiresLevel = core.play.level
        let cells: Int = level.cells.count
        guard !Game.movePairs(level).isEmpty else {
            require(false)
            return
        }
        let c: Double = Double(Game.nudgeCell(self))
        // Values outside the declared ranges (the engine refuses them `action.out-of-range`).
        refuse("spire.place", [36, 0])
        refuse("spire.place", [-1, 0])
        refuse("spire.place", [c, 6])
        refuse("spire.place", [c, -1])
        refuse("spire.lift", [36])
        refuse("spire.lift", [-1])
        refuse("level.open", [0])
        refuse("level.open", [101])
        refuse("watch.start", [0])
        refuse("watch.start", [101])
        refuse("settings.tutorial", [2])
        refuse("settings.tutorial", [-1])
        refuse("settings.clues", [3])
        refuse("settings.clues", [-1])
        // Fractional values inside the ranges (the core refuses them `r03-g05.not-whole`).
        refuse("spire.place", [0.5, 0])
        refuse("spire.place", [c, 0.5])
        refuse("spire.lift", [0.5])
        refuse("level.open", [1.5])
        refuse("watch.start", [1.5])
        refuse("settings.tutorial", [0.5])
        refuse("settings.clues", [1.5])
        // The play's own refusals (`r03-g05.<reason>`): a rock, a fixed spire, an exhausted kind, a full stack, a kind
        // past the tray, an empty plinth, a cell past the board, nothing to undo or redo.
        refuseCells(level)
        refuseStacks(level)
        if cells <= ColorAlchemySpiresExperienceCore.cellRange.upperBound {
            refuse("spire.place", [Double(cells), 0])
            refuse("spire.lift", [Double(cells)])
        }
        refuse("play.undo")
        refuse("play.redo")
        // The adapter's refusals: a locked level (`r03-g05.locked`), watching without a kept solution
        // (`r03-g05.no-solution`).
        refuse("level.open", [2])
        refuse("level.open", [100])
        refuse("watch.start", [1])
        refuse("watch.step")
        refuse("watch.stop")
        // Wrong value counts (the engine refuses them `action.wrong-value-count`).
        refuse("spire.place")
        refuse("spire.place", [c])
        refuse("spire.place", [c, 0, 0])
        refuse("spire.lift")
        refuse("spire.lift", [c, 0])
        // P5: the rows from here to the end are `refuseShared(levelCount:)`'s shared rows once it lands (check that
        // its rows and their positions match before adopting it, research R2 guard).
        refuse("play.undo", [1])
        refuse("play.redo", [1])
        refuse("play.restart", [1])
        refuse("play.commit", [1])
        refuse("level.open")
        refuse("level.open", [1, 1])
        refuse("hint.next", [1])
        refuse("watch.start")
        refuse("watch.step", [1])
        refuse("watch.stop", [1])
        refuse("settings.tutorial")
        refuse("settings.clues")
        refuse("settings.clues", [1, 1])
    }

    /// The `rock` and `fixedSpire` refusals of `level`: a place of kind 0 and a lift on its first rock, and on its
    /// first fixed spire (the cell check comes before the kind and stack checks); each left out when the level has
    /// no such cell (cas-001 has neither).
    private mutating func refuseCells(_ level: ColorAlchemySpiresLevel) {
        for kind in [SpireCellKind.rock, SpireCellKind.fixed] {
            if let cell = level.cells.firstIndex(where: { (spire: SpireCell) -> Bool in spire.kind == kind }) {
                refuse("spire.place", [Double(cell), 0])
                refuse("spire.lift", [Double(cell)])
            }
        }
    }

    /// The stack and tray refusals of `level` at its start: `trayEmpty` (a place of the first kind with no disc left
    /// on the first plinth; left out when every kind has one, as on cas-001), `stackFull` (a place of the first kind
    /// with a disc left on the first plinth whose stack is full), `unknownKind` (a place of the kind one past the
    /// tray on the first plinth, when that kind is inside the declared range) and `stackEmpty` (a lift of the first
    /// empty plinth); each left out when the level has no such plinth or kind.
    private mutating func refuseStacks(_ level: ColorAlchemySpiresLevel) {
        let start: [[Int]] = level.startStacks.cells
        let left: [Int] = ColorAlchemySpiresField.trayLeft(level, stacks: level.startStacks)
        let plinths: [Int] = (0..<min(level.cells.count, start.count)).filter { (cell: Int) -> Bool in
            level.isBuildable(cell)
        }
        let held: Int? = left.firstIndex(where: { (count: Int) -> Bool in count > 0 })
        if let empty = left.firstIndex(of: 0), let plinth = plinths.first {
            refuse("spire.place", [Double(plinth), Double(empty)])
        }
        if let kind = held, let full = plinths.first(where: { (cell: Int) -> Bool in
            start[cell].count >= level.heights
        }) {
            refuse("spire.place", [Double(full), Double(kind)])
        }
        if level.tray.count <= ColorAlchemySpiresExperienceCore.kindRange.upperBound, let plinth = plinths.first {
            refuse("spire.place", [Double(plinth), Double(level.tray.count)])
        }
        if let bare = plinths.first(where: { (cell: Int) -> Bool in start[cell].isEmpty }) {
            refuse("spire.lift", [Double(bare)])
        }
    }

    /// Spends the open level's whole budget alternating a move pair on one plinth, then commits, which must fail the
    /// level (`failed noMovesLeft`).
    ///
    /// The pair is the first of ``ColorAlchemySpiresScenarios/movePairs(_:)`` whose moved board
    /// (`ColorAlchemySpiresField.apply`) is judged unsolved (`ColorAlchemySpiresField.judge`); the start board is
    /// required unsolved too, so the board the budget ends on (the start for an even budget, the moved board for an
    /// odd one) never solves. The level must be at its start (it was just opened). The failed outcome is checked.
    mutating func fail() {
        let level: ColorAlchemySpiresLevel = core.play.level
        let base: SpireStacks = core.playState.stacks
        require(base == level.startStacks)
        require(!ColorAlchemySpiresField.judge(level, stacks: base).isSolved)
        let unsolved: ColorAlchemySpiresScenarios.MovePair? = Game.movePairs(level).first(where: {
            (pair: ColorAlchemySpiresScenarios.MovePair) -> Bool in
            guard let moved = ColorAlchemySpiresField.apply(pair.move, to: base, in: level) else { return false }
            return !ColorAlchemySpiresField.judge(level, stacks: moved).isSolved
        })
        guard let pair = unsolved else {
            require(false)
            return
        }
        let forward: (control: String, values: [Double]) = Game.command(pair.move)
        let back: (control: String, values: [Double]) = Game.command(pair.back)
        let remaining: Int = level.budget - core.playState.movesSpent
        for index in 0..<max(remaining, 0) {
            let command: (control: String, values: [Double]) = index % 2 == 0 ? forward : back
            send(command.control, command.values, expect: .accepted)
        }
        send("play.commit", expect: .accepted)
        require(core.outcome?.code == PuzzleCoreParts.failedCode)
    }

    /// The longest legal sweep of the open level: the nudge and its inverse alternated while the budget allows (the
    /// first move after `firstSteps` steps, the others 1 step apart); no commit, so nothing is judged. The level must
    /// be at its start.
    mutating func sweep(firstSteps: Int = 1) {
        let level: ColorAlchemySpiresLevel = core.play.level
        require(core.playState.stacks == level.startStacks)
        guard let pair = Game.movePairs(level).first else {
            require(false)
            return
        }
        let forward: (control: String, values: [Double]) = Game.command(pair.move)
        let back: (control: String, values: [Double]) = Game.command(pair.back)
        let remaining: Int = level.budget - core.playState.movesSpent
        require(remaining > 0)
        for index in 0..<max(remaining, 0) {
            let command: (control: String, values: [Double]) = index % 2 == 0 ? forward : back
            send(command.control, command.values, steps: index == 0 ? firstSteps : 1, expect: .accepted)
        }
    }

    /// Builds the open level `number`'s certified target with ``targetBuild(_:movesLeft:)`` (cell order, bottom disc
    /// first, else the witness's order), then commits, which must solve the level. The level must be at its start
    /// (it was just opened).
    mutating func setToTarget(_ number: Int) {
        guard let entry = catalogEntry(number), core.levelID == entry.level.id else {
            require(false)
            return
        }
        require(core.playState.stacks == entry.level.startStacks)
        let movesLeft: Int = entry.level.budget - core.playState.movesSpent
        for move in Self.targetBuild(entry, movesLeft: movesLeft) {
            let command: (control: String, values: [Double]) = Game.command(move)
            send(command.control, command.values, expect: .accepted)
        }
        send("play.commit", expect: .accepted)
        require(core.outcome?.code == PuzzleCoreParts.solvedCode)
    }
}
#endif
