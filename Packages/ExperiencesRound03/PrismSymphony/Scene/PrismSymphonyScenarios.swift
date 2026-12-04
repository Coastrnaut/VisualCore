// PrismSymphonyScenarios — feature R03-G03-10 T-R03G0310-017 (agent D) (FR-R03G0310-005; SC-R03G0310-002; research
// R3, R3a; data-model.md §Archived scenario game; contracts/api.md). The scenario manifest the verification runner
// plays for Prism Symphony, a round-three game, all short (owner rule of 2026-11-13). Unlike Harmonic Helix's and
// Ripple Clockwork's first manifests, this file holds only the game's moves: the manifest assembly, the nine standard
// scenarios and the acceptance and fault dispatches are the shared `ArchivedScenarioBuilder` over the
// `ArchivedScenarioGame` conformance below (VisualCoreExperience, R03-G03-10; owner reuse ruling of 2026-12-03), on
// the shared `ArchivedScenarioPlan` and `ScenarioScript`. Every scenario is prepared with seed 0, which opens ps-001
// fresh (every seed does, R03-G03-08). A witness turn is `prism.turn [p, ±1]` (the turn actions of
// `PrismSymphonyReplay.turnActions(for:)` without their commit); its tick is the engine's step index, which never
// decreases, so no turn is stale. 141 scenarios, in this order:
//   - the nine standard ones: launch-first-frame (initial digest), input-response (the first two witness turns of
//     ps-001 and an undo, 10 steps apart), completion (ps-001's witness and `play.commit`, `level-solved`), rejection
//     (only refused actions: values outside the declared ranges, fractional values `r03-g03.not-whole`, wrong value
//     counts, the play's refusals — a turn of 0, a turn or set of a fixed prism `fixedPrism`, a set index past the
//     prism's allowed transfers `indexOutOfRange`, a prism past the level's count `unknownControl`, nothing to undo
//     or redo — a locked `level.open`, watching without a kept solution; never an undeclared control), save-restore
//     and reset (input-response's entries; final digest, reset digest), suspend-resume, teardown-reentry (5 cycles)
//     and cancel-prepare (no entries);
//   - `full-playthrough`: ps-001, ps-002 and ps-003 won by their certified witnesses and `play.commit`, with
//     `level.open` between them (each win opens the next level), outcome `level-solved`;
//   - `hero`: ps-001 won; outcome `level-solved` and the frame probes of ``PrismSymphonyFrameProbes``;
//   - `acceptance-01` … `acceptance-80`: one per archived row R03-G03-S001 … S080 (docs/archive/planning/rounds/
//     round3.md §R03-G03, lines 4157 … 4236), named and titled by ``PrismSymphonyScenarios/plan``. Row r keeps its
//     archived condition and its archived level, seed and config group as text, but runs on level (r − 1) mod 5 + 1
//     (research R3: every seed opens ps-001 and the checked restore refuses a locked level, so only the levels
//     reachable in at most four certified wins are scripted). It first wins the levels before its level by their
//     certified witnesses and `play.commit`, opens its level with `level.open`, then plays the analog of its
//     condition (research R3a; a is the level's first adjustable prism and w the level's certified witness):
//       Load/reset        `prism.turn [a, 1]`, `play.restart`: the digest right after `level.open` again;
//       Win               w, `play.commit`: `level-solved`;
//       Failure           alternating `prism.turn [a, 1]` and `[a, −1]` spending the whole budget, `play.commit`:
//                         `level-failed` (never solving: the level's only solving setting moves another prism);
//       Undo/redo         `prism.turn [a, 1]`, `play.undo`, `play.redo`, the divergent `prism.turn [a, −1]`, then
//                         `play.redo` refused (`r03-g03.nothingToRedo`);
//       Replay            w, `play.commit`, `watch.start [L]`, `watch.step` × the kept solution's action count (its
//                         commit included), one more `watch.step` refused (`r03-g03.watch-end`), `watch.stop`;
//       Gesture           w's turns as a twist's stream (0 steps apart), `play.commit`: `level-solved`;
//       Accessibility     `settings.clues [1]`, `hint.next`, then w and `play.commit` (settings and the ladder level
//                         are not digested; one hint does not make the play aided);
//       Graphics          w, `play.commit`; the probes of ``PrismSymphonyFrameProbes``;
//       Performance       the longest legal sweep: `prism.turn [a, 1]` while the budget allows (at most 50), then
//                         ``PrismSymphonyScenarios/idleSteps`` idle steps;
//       Privacy           `settings.tutorial` 0 and 1, `settings.clues` 0, 1 and 2: the play part unchanged;
//       Backgrounding     `prism.turn [a, 1]`, then idle steps: the digest unchanged (lifecycle: `suspend-resume`);
//       iOS compatibility `prism.set` of every adjustable prism whose target index differs from its start, in level
//                         order, `play.commit`: `level-solved`;
//   - `fault-01` … `fault-50`: one per archived case F001 … F050, titled by the plan, on level (f − 1) mod 5 + 1
//     reached the same way, the case's tick count (9 · f) spent as the steps before its injection entry, then the
//     logic part of its mutation (research R3a): "turn, idle ticks" (`prism.turn [a, 1]`, idle steps, final digest =
//     the digest after the turn) for the GL-side and lifecycle kinds, whose rendering part is
//     `PrismSymphonyFaultTests` on the simulator, and for a drag's double tap and a two-finger release (one turn
//     accepted once); `prism.turn [a, 0]` refused (invalid zero tick, `r03-g03.invalidAmount`); `prism.turn [a, 0.5]`
//     refused (NaN input payload: JSON carries no NaN; the core refuses it `r03-g03.not-whole`); `prism.set [a, −1]`
//     refused (negative parameter, outside the declared range); `prism.set [24, 0]` (outside the declared range) and
//     `prism.turn [n, 1]` with n the level's prism count (`r03-g03.unknownControl`) refused (excess object count); w
//     and `play.commit` (end-of-level save); `level.open [101]` and the locked next level refused (level catalog
//     mismatch); `settings.tutorial [0]` with the play unchanged (unavailable optional feature); `play.undo` past the
//     start refused (multiple undo stacks); the full sweep (long procedural scene). A refused injection leaves the
//     digest unchanged.
//
// Every expected result code, digest and outcome is derived by the builder playing these moves on a
// `PrismSymphonyExperienceCore` exactly as the engine plays them (`ScenarioScript`: each entry's steps through
// `update(step:)`, then the action stamped with the step index, checked by `ExperienceInput.validate` against the
// core's 13 controls first, a refused action changing nothing; digests with the experience id as domain), never
// written by hand. The moves' own invariants (an accepted witness turn, a solved or failed commit, a refused
// injection) are checked while building (`require`): if one does not hold, `manifest(for:)` returns nil and the
// scenario tests fail instead of recording a wrong expectation.
//
// Size: the prefix that reaches ps-00L has one entry per witness turn of the levels before it, their commits and
// opens (well under 100 entries); the 141 scenarios stay far under `ScenarioManifest.maxBytes` (4 MiB). The JSON file
// is written by the scenario tests with UPDATE_SCENARIO_MANIFEST=1. Every loop is bounded (levels ≤ 5, witness ≤ 50
// turns, budget ≤ 50, prisms ≤ 24, steps ≤ 450 per entry); deterministic; no clock, no random source.
import Foundation
import PrismSymphonyCore
import VisualCoreExperience

/// The frame probes of Prism Symphony (FR-R03G0310-004): two points of the backdrop, outside the fitted scene, whose
/// colour class is `dark` (the lit drawing clears to black). The presenter's `probes(_:)` must return exactly
/// ``frameProbes`` once the real scene has drawn a frame (none for the fallback), and the manifest's `hero` and
/// Graphics acceptance scenarios expect exactly ``probes``: the runner compares a manifest probe with the colour class
/// it reads at the presenter's probe of the same name, so a probe value is always a `FrameColorClass` raw value.
public enum PrismSymphonyFrameProbes {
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
/// The shared scenario script played on Prism Symphony's experience core.
typealias PrismScript = ScenarioScript<PrismSymphonyExperienceCore>

/// The scenario manifest of Prism Symphony (see the file header): 141 scenarios built by the shared
/// `ArchivedScenarioBuilder` from the moves below, every expectation derived by play.
///
/// Cost: one build plays a few thousand actions on value copies of the core (milliseconds plus the digests).
/// Deterministic; reads no clock and no random source.
public enum PrismSymphonyScenarios: ArchivedScenarioGame {
    /// The experience core the scenarios are played on.
    public typealias Core = PrismSymphonyExperienceCore

    /// The seed of every scenario: 0, which opens ps-001 fresh.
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
    /// The experience id the default manifest is written for: "r03-g03.prism-symphony".
    public static let experienceID: String = PrismSymphonyExperienceCore.exampleExperienceID
    /// The outcome code of a solved play, `level-solved`.
    public static let solvedCode: String = PrismSymphonyExperienceCore.solvedCode
    /// The probes the `hero` and Graphics scenarios expect: ``PrismSymphonyFrameProbes/probes``.
    public static let frameProbes: [String: String] = PrismSymphonyFrameProbes.probes

    /// The archived seeds of rows R03-G03-S001 … S080, verbatim and in row order (round3.md §R03-G03, lines
    /// 4157 … 4236, the seed after "with seed" in each row's second column).
    static let archivedSeeds: [String] = [
        "9b43baaae5dd", "889e1adf29de", "eabd5533c3a2", "5889dfa9e756", "e710c4a11824", "21205ea02c70",
        "c323716a5017", "c5e1a5d608db", "f9b12a551a68", "c5ac6c763811", "7900ab9e559c", "b357719be953",
        "ba16890bed1a", "25020a7e343b", "ed0bb56886f2", "e8d1d64eece4", "a675456ec871", "6ec3aee3e7ab",
        "cd342cd4753c", "296d44e6faf6", "a8b1628f5657", "0db53727efa9", "a62653408959", "3426af0f5429",
        "4b5533742086", "05192714731a", "8b0f0008dc62", "9aa80b5e16ad", "ead5d6f89292", "3964189fc389",
        "3dc90e554c4e", "7870302ff28a", "b5a3418c2bf9", "06b9a566e362", "69bff6636051", "f7cc91572dea",
        "97a9034b24a0", "b0f004d2aa7e", "0d0010e9794e", "52b40c0590e3", "e79c4c1d9fc5", "c724e575ec38",
        "4509e6f2a98d", "558a4ae91e6c", "e50c5d42f4a5", "58559f270b34", "ccce796f0c67", "8f1faca55835",
        "de0a5fc1330f", "b890252ec098", "643b5f273693", "cd636f257577", "5802d9d9501f", "fb3f32641881",
        "b6cbfb3e2d32", "793acdae5e72", "cfe458cda652", "9ddab0738a36", "b569ecde01ca", "e6dedff60fb9",
        "15c993705603", "acf9837fab53", "3818994632b4", "19bd9d38c5a4", "aa46772c3a2e", "59cc30f1e860",
        "9e837f4752dd", "8d9fdd8f42d2", "33d88698e270", "644a7db64666", "49cc43fb0b89", "4af2462b275a",
        "7fd7cf1e7b7f", "b822410e302f", "aa329fe33f0d", "7453bdad8d41", "f5a95137583c", "1d77adb76874",
        "83c4c12b54b6", "55479069bec7",
    ]

    /// The archived plan of Prism Symphony: game code "R03-G03", level prefix "ps" and the 80 archived seeds of rows
    /// S001 … S080 (its names, conditions, kinds, tick counts and titles). Nil only if the seeds were malformed (they
    /// are not; the scenario tests check it), and then ``manifest(for:)`` is nil too. Cost: O(1) after the first read.
    public static let plan: ArchivedScenarioPlan? =
        ArchivedScenarioPlan(gameCode: "R03-G03", levelPrefix: "ps", seeds: archivedSeeds)

    // MARK: Manifest

    /// The scenarios of the default manifest (experience ``experienceID``), in manifest order; empty when the
    /// manifest cannot be built (see ``manifest(for:)``).
    ///
    /// Cost: as ``manifest(for:)``. Deterministic.
    public static func scenarios() -> [ScenarioSpec] {
        ArchivedScenarioBuilder<PrismSymphonyScenarios>.scenarios()
    }

    /// The scenario manifest of the experience `id`: kind `game`, round 3, the 141 scenarios of the file header with
    /// every expectation derived by play (`ArchivedScenarioBuilder`). Nil for another experience's id, when the plan
    /// is nil, when the bundled catalog does not load, when a digest cannot be written or when a move's own invariant
    /// does not hold (a refused witness turn, an unsolved win, an accepted injection, …).
    ///
    /// Cost: a few thousand actions and digests. Deterministic.
    public static func manifest(for id: ExperienceID) -> ScenarioManifest? {
        ArchivedScenarioBuilder<PrismSymphonyScenarios>.manifest(for: id)
    }

    // MARK: Protocol values

    /// The open level's first adjustable prism (a), or 0 when the level has none (never for the catalog: every
    /// level has an adjustable prism). Cost: O(prisms).
    static func firstAdjustable(_ script: ScenarioScript<Core>) -> Int {
        script.core.play.level.adjustablePrisms.first ?? 0
    }

    /// A script on the opening (ps-001 fresh); nil when the bundled catalog does not load. Cost: one catalog read.
    public static func opening(id: ExperienceID) -> ScenarioScript<Core>? {
        PrismScript.prismOpening(id: id)
    }

    /// The nudge, one accepted move: `prism.turn [a, 1]` on the open level's first adjustable prism a.
    /// Cost: O(prisms).
    public static func nudge(_ script: ScenarioScript<Core>) -> (control: String, values: [Double]) {
        ("prism.turn", [Double(firstAdjustable(script)), 1])
    }

    /// The nudge's inverse: `prism.turn [a, −1]` (a divergent move after an undo). Cost: O(prisms).
    public static func nudgeBack(_ script: ScenarioScript<Core>) -> (control: String, values: [Double]) {
        ("prism.turn", [Double(firstAdjustable(script)), -1])
    }

    /// The entries before the Accessibility win: `settings.clues [1]` and `hint.next` (neither is digested; one
    /// hint does not make the play aided). Cost: O(1).
    public static func accessibilityPrelude(_ script: ScenarioScript<Core>) -> [(control: String, values: [Double])] {
        [("settings.clues", [1]), ("hint.next", [])]
    }

    /// The invalid zero tick injection: `prism.turn [a, 0]` (`r03-g03.invalidAmount`). Cost: O(prisms).
    public static func zeroTickInjections(_ script: ScenarioScript<Core>) -> [(control: String, values: [Double])] {
        [("prism.turn", [Double(firstAdjustable(script)), 0])]
    }

    /// The NaN payload injection: `prism.turn [a, 0.5]` (JSON carries no NaN; `r03-g03.not-whole`). Cost: O(prisms).
    public static func nanInjections(_ script: ScenarioScript<Core>) -> [(control: String, values: [Double])] {
        [("prism.turn", [Double(firstAdjustable(script)), 0.5])]
    }

    /// The negative parameter injection: `prism.set [a, −1]` (outside the declared range). Cost: O(prisms).
    public static func negativeInjections(_ script: ScenarioScript<Core>) -> [(control: String, values: [Double])] {
        [("prism.set", [Double(firstAdjustable(script)), -1])]
    }

    /// The excess object count injections: `prism.set [24, 0]` (outside the declared range) and `prism.turn [n, 1]`
    /// with n the open level's prism count (`r03-g03.unknownControl`, or outside the range for 24 prisms).
    /// Cost: O(1).
    public static func excessInjections(_ script: ScenarioScript<Core>) -> [(control: String, values: [Double])] {
        [("prism.set", [24, 0]), ("prism.turn", [Double(script.core.play.level.prisms.count), 1])]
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

    /// The input entries of ps-001 (see the script's `playInput()`).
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

/// Prism Symphony's moves on a shared scenario script: the opening, catalog lookups, witness play, the rejection set
/// and the analogs that depend on the level (see the file header of `PrismSymphonyScenarios.swift`).
///
/// Cost: O(1) per action plus a digest when recorded. Deterministic.
extension ScenarioScript where Core == PrismSymphonyExperienceCore {
    /// A script on the opening (ps-001 fresh, as `prepare(seed:)` gives for every seed); nil when the bundled catalog
    /// does not load or has no ps-001. Cost: one catalog read (cached per process). Deterministic.
    static func prismOpening(id: ExperienceID) -> PrismScript? {
        guard let catalog = try? PrismCatalogCache.catalog(),
              let core = PrismSymphonyExperienceCore.opening(catalog: catalog) else { return nil }
        return PrismScript(id: id, core: core)
    }

    /// The certified witness turns of `entry` as `prism.turn [p, ±1]` commands: the turn actions of
    /// `PrismSymphonyReplay.turnActions(for:)` on the entry's witness, without their final commit. Cost: O(turns).
    static func witnessTurns(_ entry: PrismCurriculumEntry) -> [(control: String, values: [Double])] {
        let witness: PrismWitness = PrismWitness(target: entry.target, turns: entry.turns,
                                                 fewestSets: entry.fewestSets,
                                                 solvingSettings: entry.solvingSettings, work: 1,
                                                 contrast: entry.contrast, certificate: nil)
        var result: [(control: String, values: [Double])] = []
        for action in PrismSymphonyReplay.turnActions(for: witness) {
            if case .turn(let prism, let by, _) = action {
                result.append(("prism.turn", [Double(prism), Double(by)]))
            }
        }
        return result
    }

    /// The catalog entry of level `number`, or nil. Cost: O(levels).
    func catalogEntry(_ number: Int) -> PrismCurriculumEntry? {
        let levelID: String = PrismCatalogCache.id(number: number)
        for entry in core.catalog.entries where entry.level.id == levelID { return entry }
        return nil
    }

    /// Opens catalog level `number` (`level.open`), which must be accepted.
    mutating func open(_ number: Int) {
        send("level.open", [Double(number)], expect: .accepted)
    }

    /// Wins the open level `number` by its certified witness (the first turn after `firstSteps` steps, the others
    /// `gap` steps apart) and `play.commit`, which must solve it.
    mutating func win(_ number: Int, firstSteps: Int = 1, gap: Int = 1) {
        guard let entry = catalogEntry(number), core.levelID == entry.level.id else {
            require(false)
            return
        }
        let turns: [(control: String, values: [Double])] = Self.witnessTurns(entry)
        require(turns.count == entry.turnCount)
        for (index, command) in turns.enumerated() {
            send(command.control, command.values, steps: index == 0 ? firstSteps : gap, expect: .accepted)
        }
        send("play.commit", steps: turns.isEmpty ? firstSteps : 1, expect: .accepted)
        require(core.outcome?.code == PrismSymphonyExperienceCore.solvedCode)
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

    /// The input entries of ps-001: its witness's first two turns (the first twice when it has one) and an undo,
    /// ``PrismSymphonyScenarios/inputGap`` steps apart; the play stays playing (no commit).
    mutating func playInput() {
        guard let entry = catalogEntry(1) else {
            require(false)
            return
        }
        let turns: [(control: String, values: [Double])] = Self.witnessTurns(entry)
        guard let first = turns.first else {
            require(false)
            return
        }
        let second: (control: String, values: [Double]) = turns.count > 1 ? turns[1] : first
        let gap: Int = PrismSymphonyScenarios.inputGap
        for command in [first, second] {
            send(command.control, command.values, steps: gap, expect: .accepted)
        }
        send("play.undo", steps: gap, expect: .accepted)
        require(core.outcome == nil)
    }

    /// The rejection entries on the opening (see the file header): each must be refused, so the digest stays the
    /// initial one. Values that depend on the level (the first adjustable prism, a fixed prism, an index past the
    /// prism's transfers, a prism past the level's count) are taken from ps-001; the ones its level lacks are left
    /// out.
    mutating func playRejections() {
        let level: PrismSymphonyLevel = core.play.level
        let prisms: Int = level.prisms.count
        guard let adjustable = level.adjustablePrisms.first else {
            require(false)
            return
        }
        let a: Double = Double(adjustable)
        let transfers: Int = level.prisms[adjustable].allowed.count
        let fixed: Int? = level.prisms.firstIndex { (prism: SpectralPrism) -> Bool in !prism.isAdjustable }
        // Values outside the declared ranges (the engine refuses them `action.out-of-range`).
        refuse("prism.turn", [24, 1])
        refuse("prism.turn", [-1, 1])
        refuse("prism.turn", [a, 2])
        refuse("prism.turn", [a, -2])
        refuse("prism.set", [24, 0])
        refuse("prism.set", [a, 11])
        refuse("prism.set", [a, -1])
        refuse("level.open", [0])
        refuse("level.open", [101])
        refuse("watch.start", [0])
        refuse("watch.start", [101])
        refuse("settings.tutorial", [2])
        refuse("settings.tutorial", [-1])
        refuse("settings.clues", [3])
        refuse("settings.clues", [-1])
        // Fractional values inside the ranges (the core refuses them `r03-g03.not-whole`).
        refuse("prism.turn", [0.5, 1])
        refuse("prism.turn", [a, 0.5])
        refuse("prism.set", [0.5, 0])
        refuse("prism.set", [a, 1.5])
        refuse("level.open", [1.5])
        refuse("watch.start", [1.5])
        refuse("settings.tutorial", [0.5])
        refuse("settings.clues", [1.5])
        // The play's own refusals (`r03-g03.<reason>`): a turn of 0 (`invalidAmount`), a fixed prism (`fixedPrism`),
        // an index past the prism's transfers (`indexOutOfRange`), a prism past the level (`unknownControl`),
        // nothing to undo or redo.
        refuse("prism.turn", [a, 0])
        if let fixed {
            refuse("prism.turn", [Double(fixed), 1])
            refuse("prism.set", [Double(fixed), 0])
        }
        if transfers <= PrismSymphonyExperienceCore.setRange.upperBound {
            refuse("prism.set", [a, Double(transfers)])
        }
        if prisms <= PrismSymphonyExperienceCore.prismRange.upperBound {
            refuse("prism.turn", [Double(prisms), 1])
            refuse("prism.set", [Double(prisms), 0])
        }
        refuse("play.undo")
        refuse("play.redo")
        // The adapter's refusals: a locked level (`r03-g03.locked`), watching without a kept solution
        // (`r03-g03.no-solution`).
        refuse("level.open", [2])
        refuse("level.open", [100])
        refuse("watch.start", [1])
        refuse("watch.step")
        refuse("watch.stop")
        // Wrong value counts (the engine refuses them `action.wrong-value-count`).
        refuse("prism.turn")
        refuse("prism.turn", [a])
        refuse("prism.turn", [a, 1, 1])
        refuse("prism.set", [a])
        refuse("prism.set", [a, 0, 0])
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

    /// One rejection entry: `control` with `values` at 0 steps, which must be refused.
    private mutating func refuse(_ control: String, _ values: [Double] = []) {
        send(control, values, steps: 0, expect: .refused)
    }

    /// Spends the open level's whole budget with alternating `prism.turn [a, 1]` and `prism.turn [a, −1]` of its
    /// first adjustable prism a, then commits, which must fail the level (`failed noMovesLeft`).
    ///
    /// Never solving: a catalog level has exactly one solving setting (`solvingSettings == 1`), and the play turns
    /// only a, so every setting it passes leaves every other prism at its start index; the move is played only when
    /// the target moves some other adjustable prism off its start (true for ps-001 … ps-005, whose targets all move
    /// prism 1), so no setting on the way and none at the commit can solve. The failed outcome is checked as well.
    mutating func fail() {
        let level: PrismSymphonyLevel = core.play.level
        guard let entry = catalogEntry(levelID: level.id), let a = level.adjustablePrisms.first else {
            require(false)
            return
        }
        let start: [Int] = level.startSettings.indices
        let target: [Int] = entry.target.indices
        var elsewhere: Bool = false
        for prism in level.adjustablePrisms where prism != a && prism < target.count && prism < start.count {
            if target[prism] != start[prism] { elsewhere = true }
        }
        require(entry.solvingSettings == 1 && elsewhere && !level.certifiedImpossible)
        let remaining: Int = level.budget - core.playState.movesSpent
        for index in 0..<max(remaining, 0) {
            send("prism.turn", [Double(a), index % 2 == 0 ? 1 : -1], expect: .accepted)
        }
        send("play.commit", expect: .accepted)
        require(core.outcome?.code == PrismSymphonyExperienceCore.failedCode)
    }

    /// The catalog entry whose level id is `id`, or nil. Cost: O(levels).
    func catalogEntry(levelID id: String) -> PrismCurriculumEntry? {
        for entry in core.catalog.entries where entry.level.id == id { return entry }
        return nil
    }

    /// Watches the kept solution of level `number`: `watch.start [number]`, `watch.step` once per action of the kept
    /// solution (its commit included), one more `watch.step` refused (the end), then `watch.stop`.
    mutating func watch(_ number: Int) {
        guard let solution = core.keptSolution(level: PrismCatalogCache.id(number: number)) else {
            require(false)
            return
        }
        send("watch.start", [Double(number)], expect: .accepted)
        for _ in 0..<solution.actions.count { send("watch.step", expect: .accepted) }
        send("watch.step", expect: .refused)
        send("watch.stop", expect: .accepted)
    }

    /// The longest legal sweep of the open level: `prism.turn [a, 1]` of its first adjustable prism while the budget
    /// allows (the first turn after `firstSteps` steps, the others 1 step apart); no commit, so nothing is judged.
    mutating func sweep(firstSteps: Int = 1) {
        let level: PrismSymphonyLevel = core.play.level
        guard let a = level.adjustablePrisms.first else {
            require(false)
            return
        }
        let remaining: Int = level.budget - core.playState.movesSpent
        require(remaining > 0)
        for index in 0..<max(remaining, 0) {
            send("prism.turn", [Double(a), 1], steps: index == 0 ? firstSteps : 1, expect: .accepted)
        }
    }

    /// Sets every adjustable prism of the open level `number` whose certified target index differs from its current
    /// index with `prism.set`, in level order, then commits, which must solve the level. Each changed prism needs at
    /// least one witness turn, so the sets never exceed the witness's turns and the budget always allows them.
    mutating func setToTarget(_ number: Int) {
        guard let entry = catalogEntry(number), core.levelID == entry.level.id else {
            require(false)
            return
        }
        let current: [Int] = core.playState.settings.indices
        let target: [Int] = entry.target.indices
        for prism in entry.level.adjustablePrisms where prism < current.count && prism < target.count {
            if target[prism] != current[prism] {
                send("prism.set", [Double(prism), Double(target[prism])], expect: .accepted)
            }
        }
        send("play.commit", expect: .accepted)
        require(core.outcome?.code == PrismSymphonyExperienceCore.solvedCode)
    }
}
#endif
