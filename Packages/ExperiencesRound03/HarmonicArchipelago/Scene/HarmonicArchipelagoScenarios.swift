// HarmonicArchipelagoScenarios — feature R03-G04-10 (T-R03G0410-009, T-R03G0410-019, research R3/R3a/R4)
// (spec Clarifications Q2; data-model.md §Archipelago scenario game; contracts/api.md). The scenario manifest the
// verification runner plays for Harmonic Archipelago, a round-three game, all short (owner rule of 2026-11-13). As
// Prism Symphony's (R03-G03-10), this file holds only the game's moves: the manifest assembly, the nine standard
// scenarios and the acceptance and fault dispatches are the shared `ArchivedScenarioBuilder` over the
// `ArchivedScenarioGame` conformance below (VisualCoreExperience; owner reuse ruling of 2026-12-03), on the shared
// `ArchivedScenarioPlan` and `ScenarioScript`. Every scenario is prepared with seed 0, which opens ha-001 fresh
// (every seed does, R03-G04-08). A witness tune is `island.tuneMode [i, ±1]` or `island.tunePhase [i, ±1]` (the tune
// actions of `HarmonicArchipelagoReplay.tuneActions(for:)` without their commit); its tick is the engine's step
// index, which never decreases, so no tune is stale. 141 scenarios, in this order:
//   - the nine standard ones: launch-first-frame (initial digest), input-response (the first two witness tunes of
//     ha-001 and an undo, 10 steps apart), completion (ha-001's witness and `play.commit`, `level-solved`), rejection
//     (only refused actions: values outside the declared ranges, fractional values `r03-g04.not-whole`, wrong value
//     counts, the play's refusals — a tune of 0 `amount`, a tune or set of a fixed island `fixedIsland`, a mode set
//     past the island's modes `indexOutOfRange`, a phase set past the island's ring `stepOutOfRange`, an island past
//     the level's count `unknownControl`, nothing to undo or redo — a locked `level.open`, watching without a kept
//     solution; never an undeclared control), save-restore and reset (input-response's entries; final digest, reset
//     digest), suspend-resume, teardown-reentry (5 cycles) and cancel-prepare (no entries);
//   - `full-playthrough`: ha-001, ha-002 and ha-003 won by their certified witnesses and `play.commit`, with
//     `level.open` between them (each win opens the next level), outcome `level-solved`;
//   - `hero`: ha-001 won; outcome `level-solved` and the frame probes of ``HarmonicArchipelagoFrameProbes``;
//   - `acceptance-01` … `acceptance-80`: one per archived row R03-G04-S001 … S080 (docs/archive/planning/rounds/
//     round3.md §R03-G04, lines 5222 … 5301), named and titled by ``HarmonicArchipelagoScenarios/plan``. Row r keeps
//     its archived condition and its archived level, seed and config group as text, but runs on level
//     (r − 1) mod 5 + 1 (research R3: every seed opens ha-001 and the checked restore refuses a locked level, so only
//     the levels reachable in at most four certified wins are scripted). It first wins the levels before its level by
//     their certified witnesses and `play.commit`, opens its level with `level.open`, then plays the analog of its
//     condition (research R3a; a is the level's first adjustable island and w the level's certified witness):
//       Load/reset        `island.tunePhase [a, 1]`, `play.restart`: the digest right after `level.open` again;
//       Win               w, `play.commit`: `level-solved`;
//       Failure           alternating `island.tunePhase [a, 1]` and `[a, −1]` spending the whole budget,
//                         `play.commit`: `level-failed` (never solving: both settings it passes are judged unsolved
//                         while building);
//       Undo/redo         `island.tunePhase [a, 1]`, `play.undo`, `play.redo`, the divergent
//                         `island.tunePhase [a, −1]`, then `play.redo` refused (`r03-g04.nothingToRedo`);
//       Replay            w, `play.commit`, `watch.start [L]`, `watch.step` × the kept solution's action count (its
//                         commit included), one more `watch.step` refused (`r03-g04.watch-end`), `watch.stop`;
//       Gesture           w's tunes as a drag's stream (0 steps apart), `play.commit`: `level-solved`;
//       Accessibility     `settings.clues [1]`, `hint.next`, then w and `play.commit` (settings and the ladder level
//                         are not digested; one hint does not make the play aided);
//       Graphics          w, `play.commit`; the probes of ``HarmonicArchipelagoFrameProbes``;
//       Performance       the longest legal sweep: `island.tunePhase [a, 1]` while the budget allows (at most 50),
//                         then ``HarmonicArchipelagoScenarios/idleSteps`` idle steps;
//       Privacy           `settings.tutorial` 0 and 1, `settings.clues` 0, 1 and 2: the play part unchanged;
//       Backgrounding     `island.tunePhase [a, 1]`, then idle steps: the digest unchanged (lifecycle:
//                         `suspend-resume`);
//       iOS compatibility `island.setMode` / `island.setPhase` of every adjustable island control whose target
//                         differs from its start (`HarmonicArchipelagoReplay.setActions`), `play.commit`:
//                         `level-solved`;
//   - `fault-01` … `fault-50`: one per archived case F001 … F050, titled by the plan, on level (f − 1) mod 5 + 1
//     reached the same way, the case's tick count (9 · f) spent as the steps before its injection entry, then the
//     logic part of its mutation (research R3a): "tune, idle ticks" (`island.tunePhase [a, 1]`, idle steps, final
//     digest = the digest after the tune) for the GL-side and lifecycle kinds, whose rendering part is
//     `HarmonicArchipelagoFaultTests` on the simulator, and for a drag's double tap and a two-finger release (one
//     tune accepted once); `island.tunePhase [a, 0]` refused (invalid zero tick, `r03-g04.amount`);
//     `island.tunePhase [a, 0.5]` refused (NaN input payload: JSON carries no NaN; the core refuses it
//     `r03-g04.not-whole`); `island.setPhase [a, −1]` refused (negative parameter, outside the declared range);
//     `island.setMode [8, 0]` (outside the declared range) and `island.tunePhase [n, 1]` with n the level's island
//     count (`r03-g04.unknownControl`, or outside the range for 8 islands) refused (excess object count); w and
//     `play.commit` (end-of-level save); `level.open [101]` and the locked next level refused (level catalog
//     mismatch); `settings.tutorial [0]` with the play unchanged (unavailable optional feature); `play.undo` past the
//     start refused (multiple undo stacks); the full sweep (long procedural scene). A refused injection leaves the
//     digest unchanged.
//
// Every expected result code, digest and outcome is derived by the builder playing these moves on a
// `HarmonicArchipelagoExperienceCore` exactly as the engine plays them (`ScenarioScript`: each entry's steps through
// `update(step:)`, then the action stamped with the step index, checked by `ExperienceInput.validate` against the
// core's 15 controls first, a refused action changing nothing; digests with the experience id as domain), never
// written by hand. The moves' own invariants (an accepted witness tune, a solved or failed commit, a refused
// injection, a first adjustable island with a phase ring) are checked while building (`require`): if one does not
// hold, `manifest(for:)` returns nil and the scenario tests fail instead of recording a wrong expectation.
//
// Size: the prefix that reaches ha-00L has one entry per witness tune of the levels before it, their commits and
// opens (well under 100 entries); the 141 scenarios stay far under `ScenarioManifest.maxBytes` (4 MiB). The JSON file
// is written by the scenario tests with UPDATE_SCENARIO_MANIFEST=1. Every loop is bounded (levels ≤ 5, witness ≤ 50
// tunes, budget ≤ 50, islands ≤ 8, steps ≤ 450 per entry); deterministic; no clock, no random source.
import Foundation
import HarmonicArchipelagoCore
import VisualCoreExperience

/// The frame probes of Harmonic Archipelago: two points of the backdrop, outside the fitted scene, whose colour class
/// is `dark` (the lit drawing clears to the night sea). The presenter's `probes(_:)` must return exactly
/// ``frameProbes`` once the real scene has drawn a frame (none for the fallback), and the manifest's `hero` and
/// Graphics acceptance scenarios expect exactly ``probes``: the runner compares a manifest probe with the colour class
/// it reads at the presenter's probe of the same name, so a probe value is always a `FrameColorClass` raw value.
public enum HarmonicArchipelagoFrameProbes {
    /// The name of the top-left backdrop probe.
    public static let topLeft: String = "backdrop-top-left"
    /// The name of the bottom-left backdrop probe.
    public static let bottomLeft: String = "backdrop-bottom-left"
    /// The colour class both probes show: `dark`.
    public static let backdropClass: String = FrameColorClass.dark.rawValue

    /// The probes a scenario expects: probe name → colour class (contracts/api.md). Cost: O(1).
    public static let probes: [String: String] = [topLeft: backdropClass, bottomLeft: backdropClass]

    /// The probes the presenter declares: (0.02, 0.02) and (0.02, 0.98), both `dark`. Cost: O(1).
    public static var frameProbes: [FrameProbe] {
        [FrameProbe(name: topLeft, x: 0.02, y: 0.02, expected: backdropClass),
         FrameProbe(name: bottomLeft, x: 0.02, y: 0.98, expected: backdropClass)].compactMap { $0 }
    }
}

#if DEBUG || VISUALCORE_AUTOMATION
/// The shared scenario script played on Harmonic Archipelago's experience core.
typealias ArchipelagoScript = ScenarioScript<HarmonicArchipelagoExperienceCore>

/// The scenario manifest of Harmonic Archipelago (see the file header): 141 scenarios built by the shared
/// `ArchivedScenarioBuilder` from the moves below, every expectation derived by play.
///
/// Cost: one build plays a few thousand actions on value copies of the core (milliseconds plus the digests).
/// Deterministic; reads no clock and no random source.
public enum HarmonicArchipelagoScenarios: ArchivedScenarioGame {
    /// The experience core the scenarios are played on.
    public typealias Core = HarmonicArchipelagoExperienceCore

    /// The seed of every scenario: 0, which opens ha-001 fresh.
    public static let manifestSeed: UInt64 = 0
    /// The round of the game in the manifest: 3.
    public static let manifestRound: Int = 3
    /// The levels `full-playthrough` wins in order, with `level.open` between them.
    public static let playthroughLevels: [Int] = [1, 2, 3]
    /// The idle steps of an analog that proves the digest does not move without an action.
    public static let idleSteps: Int = 30
    /// The steps between the input actions of input-response, save-restore and reset.
    public static let inputGap: Int = 10
    /// The teardown and reentry cycles of `teardown-reentry`.
    public static let reentryCycles: Int = 5
    /// The experience id the default manifest is written for: "r03-g04.harmonic-archipelago".
    public static let experienceID: String = HarmonicArchipelagoExperienceCore.exampleExperienceID
    /// The outcome code of a solved play, `level-solved`.
    public static let solvedCode: String = HarmonicArchipelagoExperienceCore.solvedCode
    /// The probes the `hero` and Graphics scenarios expect: ``HarmonicArchipelagoFrameProbes/probes``.
    public static let frameProbes: [String: String] = HarmonicArchipelagoFrameProbes.probes

    /// The archived seeds of rows R03-G04-S001 … S080, verbatim and in row order (round3.md §R03-G04, lines
    /// 5222 … 5301, the seed after "with seed" in each row's second column).
    static let archivedSeeds: [String] = [
        "dc78e5ea641b", "c3381fdcb1f3", "5f8b0824992d", "379889c41daa", "455f25f0c2d0", "200627f4dd0d",
        "0a9f59acdea9", "008146755b05", "7d643d7a3de6", "305e6a0521e8", "cdfb01ffa73c", "17cf37ca7d41",
        "e64ba16c31c0", "7c6176a05c84", "0c95d02b1e4b", "de863f954c7b", "c3ea8cd1edd5", "958312e6c7a5",
        "5f1ef05a63e6", "3803a10e32d2", "62d756661ef1", "4113828f71c7", "377671ccae64", "28eb115351c5",
        "a02aa7d5c0ad", "0769045d8e66", "3343478c76f8", "9a6861ad79e3", "598c8677f0b4", "4ef9a8ba7ab1",
        "1a73a5cdb8ec", "3ff14e1bd26d", "1fec088f35f6", "f33430a72bbf", "cc03adcd6fb7", "e878d79e7da8",
        "abf0ef9b3236", "59be3d44b19b", "8562cd7eeb43", "719a2de08913", "8c7c06928c1b", "eb9a5dc05062",
        "73f229b76823", "4abfae955a15", "1a8beb5561b3", "b9cae048262e", "9db8da32878c", "f3e1db78a20e",
        "136ae801bddc", "9f3ffccf1e4f", "5f6b491c5858", "d5e0dbcb1781", "5edeffdb3ba7", "242eaebbc72b",
        "ec0a73a260a9", "bdfaf9868ee2", "c76ee36d2810", "a6dcfaa1addd", "31af0887f9a8", "7d16bdb82971",
        "b07db198a465", "f38892f19324", "a3b37a17903f", "64ea954597e7", "2bab720dca0c", "534485067db2",
        "d6b4250df422", "ef436d9ff51a", "76c17bc90320", "d9130369e7d4", "c2e9789ea2c0", "321b384b5c98",
        "0f81ef91c4e0", "3c40bb5bdca1", "8264d7edecf2", "1eac5310ded9", "c810c91622ab", "58127f7cadbb",
        "ddc3a34a4e05", "3a6383b221eb",
    ]

    /// The archived plan of Harmonic Archipelago: game code "R03-G04", level prefix "ha" and the 80 archived seeds of
    /// rows S001 … S080 (its names, conditions, kinds, tick counts and titles). Nil only if the seeds were malformed
    /// (they are not; the scenario tests check it), and then ``manifest(for:)`` is nil too. Cost: O(1) after the
    /// first read.
    public static let plan: ArchivedScenarioPlan? =
        ArchivedScenarioPlan(gameCode: "R03-G04", levelPrefix: "ha", seeds: archivedSeeds)

    // MARK: Manifest

    /// The scenarios of the default manifest (experience ``experienceID``), in manifest order; empty when the
    /// manifest cannot be built (see ``manifest(for:)``).
    ///
    /// Cost: as ``manifest(for:)``. Deterministic.
    public static func scenarios() -> [ScenarioSpec] {
        ArchivedScenarioBuilder<HarmonicArchipelagoScenarios>.scenarios()
    }

    /// The scenario manifest of the experience `id`: kind `game`, round 3, the 141 scenarios of the file header with
    /// every expectation derived by play (`ArchivedScenarioBuilder`). Nil for another experience's id, when the plan
    /// is nil, when the bundled catalog does not load, when a digest cannot be written or when a move's own invariant
    /// does not hold (a refused witness tune, an unsolved win, an accepted injection, …).
    ///
    /// Cost: a few thousand actions and digests. Deterministic.
    public static func manifest(for id: ExperienceID) -> ScenarioManifest? {
        ArchivedScenarioBuilder<HarmonicArchipelagoScenarios>.manifest(for: id)
    }

    // MARK: Protocol values

    /// The open level's first adjustable island (a), or 0 when the level has none (never for the catalog: every
    /// level has an adjustable island). Cost: O(islands).
    static func firstAdjustable(_ script: ScenarioScript<Core>) -> Int {
        script.core.play.level.adjustableIslands.first ?? 0
    }

    /// A script on the opening (ha-001 fresh); nil when the bundled catalog does not load. Cost: one catalog read.
    public static func opening(id: ExperienceID) -> ScenarioScript<Core>? {
        ArchipelagoScript.archipelagoOpening(id: id)
    }

    /// The nudge, one accepted move: `island.tunePhase [a, 1]` on the open level's first adjustable island a.
    /// Cost: O(islands).
    public static func nudge(_ script: ScenarioScript<Core>) -> (control: String, values: [Double]) {
        ("island.tunePhase", [Double(firstAdjustable(script)), 1])
    }

    /// The nudge's inverse: `island.tunePhase [a, −1]` (a divergent move after an undo). Cost: O(islands).
    public static func nudgeBack(_ script: ScenarioScript<Core>) -> (control: String, values: [Double]) {
        ("island.tunePhase", [Double(firstAdjustable(script)), -1])
    }

    /// The entries before the Accessibility win: `settings.clues [1]` and `hint.next` (neither is digested; one
    /// hint does not make the play aided). Cost: O(1).
    public static func accessibilityPrelude(_ script: ScenarioScript<Core>) -> [(control: String, values: [Double])] {
        [("settings.clues", [1]), ("hint.next", [])]
    }

    /// The invalid zero tick injection: `island.tunePhase [a, 0]` (`r03-g04.amount`). Cost: O(islands).
    public static func zeroTickInjections(_ script: ScenarioScript<Core>) -> [(control: String, values: [Double])] {
        [("island.tunePhase", [Double(firstAdjustable(script)), 0])]
    }

    /// The NaN payload injection: `island.tunePhase [a, 0.5]` (JSON carries no NaN; `r03-g04.not-whole`).
    /// Cost: O(islands).
    public static func nanInjections(_ script: ScenarioScript<Core>) -> [(control: String, values: [Double])] {
        [("island.tunePhase", [Double(firstAdjustable(script)), 0.5])]
    }

    /// The negative parameter injection: `island.setPhase [a, −1]` (outside the declared range). Cost: O(islands).
    public static func negativeInjections(_ script: ScenarioScript<Core>) -> [(control: String, values: [Double])] {
        [("island.setPhase", [Double(firstAdjustable(script)), -1])]
    }

    /// The excess object count injections: `island.setMode [8, 0]` (outside the declared range) and
    /// `island.tunePhase [n, 1]` with n the open level's island count (`r03-g04.unknownControl`, or outside the range
    /// for 8 islands). Cost: O(1).
    public static func excessInjections(_ script: ScenarioScript<Core>) -> [(control: String, values: [Double])] {
        [("island.setMode", [8, 0]), ("island.tunePhase", [Double(script.core.play.level.islands.count), 1])]
    }

    // MARK: Protocol moves

    /// Opens catalog level `number` (`level.open`), which must be accepted.
    public static func open(_ script: inout ScenarioScript<Core>, _ number: Int) {
        script.open(number)
    }

    /// Wins the open level `number` by its certified witness and `play.commit` (see the script's
    /// `win(_:firstSteps:gap:)`).
    public static func win(_ script: inout ScenarioScript<Core>, _ number: Int, firstSteps: Int, gap: Int) {
        script.win(number, firstSteps: firstSteps, gap: gap)
    }

    /// Wins levels 1 … `number` − 1 and opens level `number` (see the script's `reach(_:)`).
    public static func reach(_ script: inout ScenarioScript<Core>, _ number: Int) {
        script.reach(number)
    }

    /// The input entries of ha-001 (see the script's `playInput()`).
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

    /// Watches the kept solution of level `number` (see the script's `watch(_:)`).
    public static func watch(_ script: inout ScenarioScript<Core>, _ number: Int) {
        script.watch(number)
    }

    /// The longest legal sweep of the open level (see the script's `sweep(firstSteps:)`).
    public static func sweep(_ script: inout ScenarioScript<Core>, firstSteps: Int) {
        script.sweep(firstSteps: firstSteps)
    }

    /// Sets the open level `number` to its target and commits (see the script's `setToTarget(_:)`).
    public static func setToTarget(_ script: inout ScenarioScript<Core>, _ number: Int) {
        script.setToTarget(number)
    }
}

/// Harmonic Archipelago's moves on a shared scenario script: the opening, catalog lookups, witness play, the
/// rejection set and the analogs that depend on the level (see the file header of
/// `HarmonicArchipelagoScenarios.swift`).
///
/// Cost: O(1) per action plus a digest when recorded. Deterministic.
extension ScenarioScript where Core == HarmonicArchipelagoExperienceCore {
    /// A script on the opening (ha-001 fresh, as `prepare(seed:)` gives for every seed); nil when the bundled catalog
    /// does not load or has no ha-001. Cost: one catalog read (cached per process). Deterministic.
    static func archipelagoOpening(id: ExperienceID) -> ArchipelagoScript? {
        guard let catalog = try? ArchipelagoCatalogCache.catalog(),
              let core = HarmonicArchipelagoExperienceCore.opening(catalog: catalog) else { return nil }
        return ArchipelagoScript(id: id, core: core)
    }

    /// The catalog id of level `number`: "ha-" and the number in three digits (`ha-001` … `ha-100`). Cost: O(1).
    static func archipelagoLevelID(_ number: Int) -> String {
        ArchipelagoLevelRules.idPrefix + ArchivedScenarioPlan.padded(number, 3)
    }

    /// The certified witness of `entry` (its target, tunes, fewest moves, solving settings and contrast; no
    /// certificate). Cost: O(tunes).
    static func witness(_ entry: ArchipelagoCurriculumEntry) -> ArchipelagoWitness {
        ArchipelagoWitness(target: entry.target, tunes: entry.tunes, fewestMoves: entry.fewestMoves,
                           solvingSettings: entry.solvingSettings, work: 1, contrast: entry.contrast,
                           certificate: nil)
    }

    /// The certified witness tunes of `entry` as `island.tuneMode [i, ±1]` and `island.tunePhase [i, ±1]` commands:
    /// the tune actions of `HarmonicArchipelagoReplay.tuneActions(for:)` on the entry's witness, without their final
    /// commit. Cost: O(tunes).
    static func witnessTunes(_ entry: ArchipelagoCurriculumEntry) -> [(control: String, values: [Double])] {
        var result: [(control: String, values: [Double])] = []
        for action in HarmonicArchipelagoReplay.tuneActions(for: witness(entry)) {
            switch action {
            case .tuneMode(let island, let by, _): result.append(("island.tuneMode", [Double(island), Double(by)]))
            case .tunePhase(let island, let by, _): result.append(("island.tunePhase", [Double(island), Double(by)]))
            default: break
            }
        }
        return result
    }

    /// The catalog entry of level `number`, or nil. Cost: O(levels).
    func catalogEntry(_ number: Int) -> ArchipelagoCurriculumEntry? {
        catalogEntry(levelID: Self.archipelagoLevelID(number))
    }

    /// The catalog entry whose level id is `id`, or nil. Cost: O(levels).
    func catalogEntry(levelID id: String) -> ArchipelagoCurriculumEntry? {
        for entry in core.catalog.entries where entry.level.id == id { return entry }
        return nil
    }

    /// Opens catalog level `number` (`level.open`), which must be accepted.
    mutating func open(_ number: Int) {
        send("level.open", [Double(number)], expect: .accepted)
    }

    /// Wins the open level `number` by its certified witness (the first tune after `firstSteps` steps, the others
    /// `gap` steps apart) and `play.commit`, which must solve it.
    mutating func win(_ number: Int, firstSteps: Int = 1, gap: Int = 1) {
        guard let entry = catalogEntry(number), core.levelID == entry.level.id else {
            require(false)
            return
        }
        let tunes: [(control: String, values: [Double])] = Self.witnessTunes(entry)
        require(tunes.count == entry.tuneCount)
        for (index, command) in tunes.enumerated() {
            send(command.control, command.values, steps: index == 0 ? firstSteps : gap, expect: .accepted)
        }
        send("play.commit", steps: tunes.isEmpty ? firstSteps : 1, expect: .accepted)
        require(core.outcome?.code == HarmonicArchipelagoExperienceCore.solvedCode)
    }

    /// From the opening, wins levels 1 … `number` − 1 by their witnesses (with `level.open` between them; each win
    /// opens the next level), then opens level `number` with `level.open`.
    mutating func reach(_ number: Int) {
        guard (1...ArchivedScenarioPlan.reachableLevels).contains(number) else {
            require(false)
            return
        }
        for previous in 1..<number {
            if previous > 1 { open(previous) }
            win(previous)
        }
        open(number)
    }

    /// The input entries of ha-001: its witness's first two tunes (the first twice when it has one) and an undo,
    /// ``HarmonicArchipelagoScenarios/inputGap`` steps apart; the play stays playing (no commit).
    mutating func playInput() {
        guard let entry = catalogEntry(1) else {
            require(false)
            return
        }
        let tunes: [(control: String, values: [Double])] = Self.witnessTunes(entry)
        guard let first = tunes.first else {
            require(false)
            return
        }
        let second: (control: String, values: [Double]) = tunes.count > 1 ? tunes[1] : first
        let gap: Int = HarmonicArchipelagoScenarios.inputGap
        for command in [first, second] {
            send(command.control, command.values, steps: gap, expect: .accepted)
        }
        send("play.undo", steps: gap, expect: .accepted)
        require(core.outcome == nil)
    }

    /// The rejection entries on the opening (see the file header): each must be refused, so the digest stays the
    /// initial one. Values that depend on the level (the first adjustable island, a fixed control, a mode index or
    /// phase step past an island's own, an island past the level's count) are taken from ha-001; the ones its level
    /// lacks are left out.
    mutating func playRejections() {
        let level: HarmonicArchipelagoLevel = core.play.level
        let islands: Int = level.islands.count
        guard let adjustable = level.adjustableIslands.first else {
            require(false)
            return
        }
        let a: Double = Double(adjustable)
        // Values outside the declared ranges (the engine refuses them `action.out-of-range`).
        refuse("island.tuneMode", [8, 1])
        refuse("island.tunePhase", [-1, 1])
        refuse("island.tunePhase", [a, 2])
        refuse("island.tuneMode", [a, -2])
        refuse("island.setMode", [8, 0])
        refuse("island.setMode", [a, 6])
        refuse("island.setPhase", [a, 16])
        refuse("island.setPhase", [a, -1])
        refuse("level.open", [0])
        refuse("level.open", [101])
        refuse("watch.start", [0])
        refuse("watch.start", [101])
        refuse("settings.tutorial", [2])
        refuse("settings.tutorial", [-1])
        refuse("settings.clues", [3])
        refuse("settings.clues", [-1])
        // Fractional values inside the ranges (the core refuses them `r03-g04.not-whole`).
        refuse("island.tunePhase", [0.5, 1])
        refuse("island.tunePhase", [a, 0.5])
        refuse("island.tuneMode", [a, 0.5])
        refuse("island.setMode", [0.5, 0])
        refuse("island.setPhase", [a, 1.5])
        refuse("level.open", [1.5])
        refuse("watch.start", [1.5])
        refuse("settings.tutorial", [0.5])
        refuse("settings.clues", [1.5])
        // The play's own refusals (`r03-g04.<reason>`): a tune of 0 (`amount`), a fixed control (`fixedIsland`), a
        // mode index or phase step past the island's own (`indexOutOfRange`, `stepOutOfRange`), an island past the
        // level (`unknownControl`), nothing to undo or redo.
        refuse("island.tunePhase", [a, 0])
        refuse("island.tuneMode", [a, 0])
        refuseFixedControls(level)
        refuseBeyondIslands(level)
        if islands <= HarmonicArchipelagoExperienceCore.islandRange.upperBound {
            refuse("island.tunePhase", [Double(islands), 1])
            refuse("island.setMode", [Double(islands), 0])
        }
        refuse("play.undo")
        refuse("play.redo")
        // The adapter's refusals: a locked level (`r03-g04.locked`), watching without a kept solution
        // (`r03-g04.no-solution`).
        refuse("level.open", [2])
        refuse("level.open", [100])
        refuse("watch.start", [1])
        refuse("watch.step")
        refuse("watch.stop")
        // Wrong value counts (the engine refuses them `action.wrong-value-count`).
        refuse("island.tunePhase")
        refuse("island.tunePhase", [a])
        refuse("island.tunePhase", [a, 1, 1])
        refuse("island.tuneMode", [a])
        refuse("island.setMode", [a])
        refuse("island.setPhase", [a, 0, 0])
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

    /// The `fixedIsland` refusals of `level`: a mode tune and set of the first island with one mode, and a phase
    /// tune and set of the first island with a one-step ring (each left out when the level has no such island).
    private mutating func refuseFixedControls(_ level: HarmonicArchipelagoLevel) {
        if let single = level.islands.firstIndex(where: { (island: ArchipelagoIsland) -> Bool in
            !island.hasModeControl
        }) {
            refuse("island.tuneMode", [Double(single), 1])
            refuse("island.setMode", [Double(single), 0])
        }
        if let still = level.islands.firstIndex(where: { (island: ArchipelagoIsland) -> Bool in
            !island.hasPhaseControl
        }) {
            refuse("island.tunePhase", [Double(still), 1])
            refuse("island.setPhase", [Double(still), 0])
        }
    }

    /// The `indexOutOfRange` and `stepOutOfRange` refusals of `level`: a mode set one past the modes of the first
    /// island whose mode count is inside the declared range, and a phase set one past the ring of the first island
    /// whose step count is (each left out when the level has no such island).
    private mutating func refuseBeyondIslands(_ level: HarmonicArchipelagoLevel) {
        let modeMax: Int = HarmonicArchipelagoExperienceCore.modeRange.upperBound
        let stepMax: Int = HarmonicArchipelagoExperienceCore.stepRange.upperBound
        if let index = level.islands.firstIndex(where: { (island: ArchipelagoIsland) -> Bool in
            island.hasModeControl && island.modes.count <= modeMax
        }) {
            refuse("island.setMode", [Double(index), Double(level.islands[index].modes.count)])
        }
        if let index = level.islands.firstIndex(where: { (island: ArchipelagoIsland) -> Bool in
            island.hasPhaseControl && island.steps <= stepMax
        }) {
            refuse("island.setPhase", [Double(index), Double(level.islands[index].steps)])
        }
    }

    /// One rejection entry: `control` with `values` at 0 steps, which must be refused.
    private mutating func refuse(_ control: String, _ values: [Double] = []) {
        send(control, values, steps: 0, expect: .refused)
    }

    /// Spends the open level's whole budget with alternating `island.tunePhase [a, 1]` and `[a, −1]` of its first
    /// adjustable island a, then commits, which must fail the level (`failed noMovesLeft`).
    ///
    /// Never solving: the alternation passes only the current settings and those with a's phase one step on, and
    /// both are judged here (`HarmonicArchipelagoField.judge`) and required unsolved before any move is sent; a must
    /// have a phase ring. The failed outcome is checked as well.
    mutating func fail() {
        let level: HarmonicArchipelagoLevel = core.play.level
        guard let a = level.adjustableIslands.first, level.islands[a].hasPhaseControl else {
            require(false)
            return
        }
        let base: ArchipelagoSettings = core.playState.settings
        var turned: ArchipelagoSettings = base
        turned.steps[a] = (base.steps[a] + 1) % level.islands[a].steps
        require(!HarmonicArchipelagoField.judge(level, settings: base).isSolved)
        require(!HarmonicArchipelagoField.judge(level, settings: turned).isSolved)
        let remaining: Int = level.budget - core.playState.movesSpent
        for index in 0..<max(remaining, 0) {
            send("island.tunePhase", [Double(a), index % 2 == 0 ? 1 : -1], expect: .accepted)
        }
        send("play.commit", expect: .accepted)
        require(core.outcome?.code == HarmonicArchipelagoExperienceCore.failedCode)
    }

    /// Watches the kept solution of level `number`: `watch.start [number]`, `watch.step` once per action of the kept
    /// solution (its commit included), one more `watch.step` refused (the end), then `watch.stop`.
    mutating func watch(_ number: Int) {
        guard let solution = core.keptSolution(level: Self.archipelagoLevelID(number)) else {
            require(false)
            return
        }
        send("watch.start", [Double(number)], expect: .accepted)
        for _ in 0..<solution.actions.count { send("watch.step", expect: .accepted) }
        send("watch.step", expect: .refused)
        send("watch.stop", expect: .accepted)
    }

    /// The longest legal sweep of the open level: `island.tunePhase [a, 1]` of its first adjustable island while the
    /// budget allows (the first tune after `firstSteps` steps, the others 1 step apart); no commit, so nothing is
    /// judged.
    mutating func sweep(firstSteps: Int = 1) {
        let level: HarmonicArchipelagoLevel = core.play.level
        guard let a = level.adjustableIslands.first else {
            require(false)
            return
        }
        let remaining: Int = level.budget - core.playState.movesSpent
        require(remaining > 0)
        for index in 0..<max(remaining, 0) {
            send("island.tunePhase", [Double(a), 1], steps: index == 0 ? firstSteps : 1, expect: .accepted)
        }
    }

    /// Sets the open level `number` to its certified target with the sets of `HarmonicArchipelagoReplay.setActions`
    /// (one `island.setMode` or `island.setPhase` per control whose target differs from the start, in variable
    /// order), then commits, which must solve the level. The level must be at its start (it was just opened); each
    /// changed control needs at least one witness tune, so the sets never exceed the witness's tunes and the budget
    /// always allows them.
    mutating func setToTarget(_ number: Int) {
        guard let entry = catalogEntry(number), core.levelID == entry.level.id else {
            require(false)
            return
        }
        require(core.playState.settings == HarmonicArchipelagoPlay.start(of: entry.level))
        for action in HarmonicArchipelagoReplay.setActions(entry.level, witness: Self.witness(entry)) {
            switch action {
            case .setMode(let island, let index, _):
                send("island.setMode", [Double(island), Double(index)], expect: .accepted)
            case .setPhase(let island, let step, _):
                send("island.setPhase", [Double(island), Double(step)], expect: .accepted)
            default: break
            }
        }
        send("play.commit", expect: .accepted)
        require(core.outcome?.code == HarmonicArchipelagoExperienceCore.solvedCode)
    }
}
#endif
