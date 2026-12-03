// RippleClockworkScenarios — feature R03-G02-10 T-R03G0210-018 (agent E) (FR-R03G0210-005; SC-R03G0210-002; research
// R3, R3a; data-model.md §Scenario manifest; contracts/api.md). The scenario manifest the verification runner plays for
// Ripple Clockwork, a round-three game, all short (owner rule of 2026-11-13), on the pattern of Harmonic Helix's
// (`HarmonicHelixScenarios.swift`, R03-G01-10) and built on the shared `ArchivedScenarioPlan` and `ScenarioScript`
// (VisualCoreExperience, R03-G02-10). Every scenario is prepared with seed 0, which opens rc-001 fresh (every seed
// does, R03-G02-08). A witness move of a control below the level's dial count is `dial.turn [control, delta]`, any
// other `selector.shift [control − dials, delta]` (the mapping of `RippleClockworkReplay.action(for:in:tick:)`); its
// tick is the engine's step index, which never decreases, so no move is stale. 141 scenarios, in this order:
//   - the nine standard ones: launch-first-frame (initial digest), input-response (the first two witness moves of
//     rc-001 and an undo, 10 steps apart), completion (rc-001's witness and `play.commit`, `level-solved`), rejection
//     (only refused actions: values outside the declared ranges, fractional values `r03-g02.not-whole`, wrong value
//     counts, the play's refusals — zero and oversized turns, an unknown dial or selector, a step out of range, a
//     ratio past its end, a zero shift, nothing to undo or redo — a locked `level.open`, watching without a kept
//     solution; never an undeclared control), save-restore and reset (input-response's entries; final digest, reset
//     digest), suspend-resume, teardown-reentry (5 cycles) and cancel-prepare (no entries);
//   - `full-playthrough`: rc-001, rc-002 and rc-003 won by their certified witnesses and `play.commit`, with
//     `level.open` between them (each win opens the next level), outcome `level-solved`;
//   - `hero`: rc-001 won; outcome `level-solved` and the frame probes of ``RippleClockworkFrameProbes``;
//   - `acceptance-01` … `acceptance-80`: one per archived row R03-G02-S001 … S080 (docs/archive/planning/rounds/
//     round3.md §5.2.9), named and titled by ``RippleClockworkScenarios/plan``. Row r keeps its archived condition and
//     its archived level, seed and config group as text, but runs on level (r − 1) mod 5 + 1 (research R3: every seed
//     opens rc-001 and the checked restore refuses a locked level, so only the levels reachable in at most four
//     certified wins are scripted). It first wins the levels before its level by their certified witnesses and
//     `play.commit`, opens its level with `level.open`, then plays the analog of its condition (research R3a; d is
//     dial 0 and w the level's certified witness):
//       Load/reset        `dial.turn [d, 1]`, `play.restart`: the digest right after `level.open` again;
//       Win               w, `play.commit`: `level-solved`;
//       Failure           ±1 turns of d that spend the whole budget off the witness, `play.commit`: `level-failed`;
//       Undo/redo         `dial.turn [d, 1]`, `play.undo`, `play.redo`, the divergent `dial.turn [d, −1]`, then
//                         `play.redo` refused (`r03-g02.nothingToRedo`);
//       Replay            w, `play.commit`, `watch.start [L]`, `watch.step` × the kept solution's action count (its
//                         commit included), one more `watch.step` refused (`r03-g02.watch-end`), `watch.stop`;
//       Gesture           w's moves as a drag's stream (0 steps apart), `play.commit`: `level-solved`;
//       Accessibility     `settings.clues [1]`, `hint.next`, then w and `play.commit` (settings and the ladder level
//                         are not digested; one hint does not make the play aided);
//       Graphics          w, `play.commit`; the probes of ``RippleClockworkFrameProbes``;
//       Performance       the longest legal sweep: `dial.set` of every dial to its last step (steps − 1, at most 63)
//                         and back to its start, while the budget allows, then ``idleSteps`` idle steps;
//       Privacy           `settings.tutorial` 0 and 1, `settings.clues` 0, 1 and 2: the play part unchanged;
//       Backgrounding     `dial.turn [d, 1]`, then idle steps: the digest unchanged (lifecycle: `suspend-resume`);
//       iOS compatibility `dial.set` of every dial whose target step differs from its start to that step, the
//                         witness's selector shifts in order, `play.commit`: `level-solved`;
//   - `fault-01` … `fault-50`: one per archived case F001 … F050 (§5.2.10), titled by the plan, on level
//     (f − 1) mod 5 + 1 reached the same way, the case's tick count (9 · f) spent as the steps before its injection
//     entry, then the logic part of its mutation (research R3a): "turn, idle ticks" (`dial.turn [d, 1]`, idle steps,
//     final digest = the digest after the turn) for the GL-side and lifecycle kinds, whose rendering part is
//     `RippleClockworkFaultTests` on the simulator, and for a drag's double tap and a two-finger release (one turn
//     accepted once); `dial.turn [d, 0]` and `selector.shift [0, 0]` refused (invalid zero tick); `dial.turn [d, 0.5]`
//     refused (NaN input payload: JSON carries no NaN; the core refuses it `r03-g02.not-whole`); `dial.set [d, −1]`
//     refused (negative parameter); `dial.set [3, 0]` and `selector.shift [2, 1]` refused (excess object count); w and
//     `play.commit` (end-of-level save); `level.open [101]` and the locked next level refused (level catalog
//     mismatch); `settings.tutorial [0]` with the play unchanged (unavailable optional feature); `play.undo` past the
//     start refused (multiple undo stacks); the full sweep on rc-005 (long procedural scene). A refused injection
//     leaves the digest unchanged.
//
// Every expected result code, digest and outcome is derived by playing the entries on a `RippleClockworkExperienceCore`
// exactly as the engine plays them (`ScenarioScript`: each entry's steps through `update(step:)`, then the action
// stamped with the step index, checked by `ExperienceInput.validate` against the core's 14 controls first, a refused
// action changing nothing; digests with the experience id as domain), never written by hand. The analogs' own
// invariants (an accepted witness move, a solved or failed commit, a refused injection, a digest that must not move)
// are checked while building: if one does not hold, `manifest(for:)` returns nil and the scenario tests fail instead
// of recording a wrong expectation. Acceptance and fault scenarios carry the digest after every action of their analog
// part; the runner compares digests after actions only, so the digest across idle steps is proved by the final digest.
//
// Size: the prefix that reaches rc-00L has one entry per witness move of the levels before it, their commits and
// opens (well under 100 entries); an entry is about 80 bytes of JSON (about 160 with a digest); the 141 scenarios stay
// far under `ScenarioManifest.maxBytes` (4 MiB). The JSON file is written by the scenario tests with
// UPDATE_SCENARIO_MANIFEST=1. Every loop is bounded (levels ≤ 5, witness ≤ 50 moves, budget ≤ 50, dials ≤ 3,
// steps ≤ 450 per entry); deterministic; no clock, no random source.
import Foundation
import RippleClockworkCore
import VisualCoreExperience

/// The frame probes of Ripple Clockwork (FR-R03G0210-005): two points of the backdrop, outside the fitted scene, whose
/// colour class is `dark` (the lit drawing clears to black). The presenter's `probes(_:)` must return exactly
/// ``frameProbes`` once the real scene has drawn a frame (none for the fallback), and the manifest's `hero` and
/// Graphics acceptance scenarios expect exactly ``probes``: the runner compares a manifest probe with the colour class
/// it reads at the presenter's probe of the same name, so a probe value is always a `FrameColorClass` raw value.
public enum RippleClockworkFrameProbes {
    /// The name of the top-left backdrop probe.
    public static let topLeft: String = "backdrop-top-left"
    /// The name of the bottom-right backdrop probe.
    public static let bottomRight: String = "backdrop-bottom-right"
    /// The colour class both probes show: `dark`.
    public static let backdropClass: String = FrameColorClass.dark.rawValue

    /// The probes a scenario expects: probe name → colour class (contracts/api.md). Cost: O(1).
    public static let probes: [String: String] = [topLeft: backdropClass, bottomRight: backdropClass]

    /// The probes the presenter declares: (0.02, 0.02) and (0.98, 0.98), both `dark`. Cost: O(1).
    public static var frameProbes: [FrameProbe] {
        [FrameProbe(name: topLeft, x: 0.02, y: 0.02, expected: backdropClass),
         FrameProbe(name: bottomRight, x: 0.98, y: 0.98, expected: backdropClass)].compactMap { $0 }
    }
}

#if DEBUG || VISUALCORE_AUTOMATION
/// The shared scenario script played on Ripple Clockwork's experience core.
typealias RippleScript = ScenarioScript<RippleClockworkExperienceCore>

/// The scenario manifest of Ripple Clockwork (see the file header): 141 scenarios, every expectation derived by play.
///
/// Cost: one build plays a few thousand actions on value copies of the core (milliseconds plus the digests).
/// Deterministic; reads no clock and no random source.
public enum RippleClockworkScenarios {
    /// The seed of every scenario: 0, which opens rc-001 fresh.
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
    /// The experience id the default manifest is written for: "r03-g02.ripple-clockwork".
    public static let experienceID: String = RippleClockworkExperienceCore.exampleExperienceID

    /// The archived seeds of rows R03-G02-S001 … S080, verbatim and in row order (round3.md §5.2.9, the seed after
    /// "with seed" in each row's second column).
    static let archivedSeeds: [String] = [
        "947dca9d340a", "46a16bf583b2", "1f8cbae67c3c", "01966dc458ca", "03e228947325", "f392ff44fda8",
        "0b6389eb3b51", "99784e9de99a", "e55c91e65209", "ace245c80f6a", "27276f93a420", "d8eb0561cf7f",
        "c93d696138dd", "e995933c8118", "7fc649428749", "cf62445df451", "2bbaeaf3b68a", "31cc5d75b8d9",
        "c301f51c6f6d", "10604a488ab9", "e003adab2213", "97801080391a", "2e7471997526", "f7ffbd2a7b60",
        "a3be94e44e88", "6d19b3a67b04", "a61b9c162082", "6f337fabd403", "44ccc1c72efc", "dbef08ba72f0",
        "96260b8bab88", "12e41777bbf8", "a333bedb8794", "b5acf6c3ccf6", "7ab80a8d267c", "092eacb485c1",
        "77f931159b8d", "46ae4e6f97fd", "980a89f352fd", "f408c8bd19c3", "b1e548600bd9", "67ff0e179369",
        "6dedcc1d58bb", "2eae830116b5", "50cd7f27cda4", "20e5c6914cec", "00a0963db023", "248217af624a",
        "0d0771e39ce2", "f4b523324ba5", "5c9cfd0cd816", "ff6851cc5698", "ead79ddf342b", "ab7531ecfca8",
        "faafd2f50c0a", "b3800ccfb94c", "ab1051543dba", "77b49cc5d92f", "7e365af579ed", "cd4607bb485e",
        "0addd3e549bc", "9735b842cfad", "e13d15dcf178", "56954b9bbcb1", "530c5dbbf25f", "c6c824f2d700",
        "26d5c14e9071", "64757e0571ac", "87c1b86391c2", "7fd5a6c60654", "3fe05470effa", "b2686e8ab7f0",
        "929ffe533788", "386dd14d522d", "eb2db32040b5", "94352163a812", "6487e1f19f1f", "cfbaf40a9986",
        "09548e30f4e2", "9eea20e9f959",
    ]

    /// The archived plan of Ripple Clockwork: game code "R03-G02", level prefix "rc" and the 80 archived seeds of rows
    /// S001 … S080 (its names, conditions, kinds, tick counts and titles). Nil only if the seeds were malformed (they
    /// are not; the scenario tests check it), and then ``manifest(for:)`` is nil too. Cost: O(1) after the first read.
    public static let plan: ArchivedScenarioPlan? =
        ArchivedScenarioPlan(gameCode: "R03-G02", levelPrefix: "rc", seeds: archivedSeeds)

    // MARK: Manifest

    /// The scenarios of the default manifest (experience ``experienceID``), in manifest order; empty when the
    /// manifest cannot be built (see ``manifest(for:)``).
    ///
    /// Cost: as ``manifest(for:)``. Deterministic.
    public static func scenarios() -> [ScenarioSpec] {
        guard let id = ExperienceID(rawValue: experienceID) else { return [] }
        return manifest(for: id)?.scenarios ?? []
    }

    /// The scenario manifest of the experience `id`: kind `game`, round 3, the 141 scenarios of the file header with
    /// every expectation derived by play. Nil for another experience's id, when the plan is nil, when the bundled
    /// catalog does not load, when a digest cannot be written or when an analog's own invariant does not hold (a
    /// refused witness move, an unsolved win, an accepted injection, …).
    ///
    /// Cost: a few thousand actions and digests. Deterministic.
    public static func manifest(for id: ExperienceID) -> ScenarioManifest? {
        guard id.rawValue == experienceID, plan != nil else { return nil }
        guard let fresh = RippleScript.rippleOpening(id: id), let initial = fresh.digest() else { return nil }
        var specs: [ScenarioSpec] = []
        guard let standard = standardScenarios(id: id, initial: initial) else { return nil }
        specs += standard
        for row in 1...ArchivedScenarioPlan.acceptanceRows {
            guard let spec = acceptanceScenario(row: row, id: id, initial: initial) else { return nil }
            specs.append(spec)
        }
        for number in 1...ArchivedScenarioPlan.faultCases {
            guard let spec = faultScenario(number: number, id: id, initial: initial) else { return nil }
            specs.append(spec)
        }
        return ScenarioManifest(experience: id, kind: .game, round: manifestRound, scenarios: specs)
    }

    // MARK: Standard, playthrough and hero

    /// The nine standard scenarios, `full-playthrough` and `hero` (see the file header); nil when one is broken.
    static func standardScenarios(id: ExperienceID, initial: String) -> [ScenarioSpec]? {
        guard var input = RippleScript.rippleOpening(id: id), var completion = RippleScript.rippleOpening(id: id),
              var rejection = RippleScript.rippleOpening(id: id), var playthrough = RippleScript.rippleOpening(id: id),
              var hero = RippleScript.rippleOpening(id: id) else { return nil }
        let heroProbes: [String: String] = RippleClockworkFrameProbes.probes
        let seed: UInt64 = manifestSeed
        let solved: String = RippleClockworkExperienceCore.solvedCode
        input.playInput()
        completion.win(1)
        rejection.playRejections()
        for (index, number) in playthroughLevels.enumerated() {
            if index > 0 { playthrough.open(number) }
            playthrough.win(number)
        }
        hero.win(1)
        guard !input.broken, !rejection.broken, let inputFinal = input.digest(),
              let rejectionFinal = rejection.digest(), rejectionFinal == initial,
              let completionSpec = completion.spec("completion", seed: seed, initial: initial),
              completionSpec.expect.outcome == solved,
              let playthroughSpec = playthrough.spec("full-playthrough", seed: seed, initial: initial),
              playthroughSpec.expect.outcome == solved,
              let heroSpec = hero.spec("hero", seed: seed, initial: initial, probes: heroProbes),
              heroSpec.expect.outcome == solved else { return nil }
        return [
            ScenarioSpec(name: "launch-first-frame", seed: seed, entries: [],
                         expect: ScenarioExpectations(initialDigest: initial)),
            ScenarioSpec(name: "input-response", seed: seed, entries: input.entries,
                         expect: ScenarioExpectations(initialDigest: initial, finalDigest: inputFinal)),
            completionSpec,
            ScenarioSpec(name: "rejection", seed: seed, entries: rejection.entries,
                         expect: ScenarioExpectations(initialDigest: initial, finalDigest: initial)),
            ScenarioSpec(name: "save-restore", seed: seed, entries: input.entries,
                         expect: ScenarioExpectations(initialDigest: initial, finalDigest: inputFinal)),
            ScenarioSpec(name: "reset", seed: seed, entries: input.entries,
                         expect: ScenarioExpectations(initialDigest: initial, resetDigest: true)),
            ScenarioSpec(name: "suspend-resume", seed: seed, entries: []),
            ScenarioSpec(name: "teardown-reentry", seed: seed, entries: [], cycles: reentryCycles),
            ScenarioSpec(name: "cancel-prepare", seed: seed, entries: []),
            playthroughSpec,
            heroSpec,
        ]
    }

    // MARK: Acceptance rows

    /// The scenario of acceptance row `row` (see the file header); nil when it cannot be scripted.
    static func acceptanceScenario(row: Int, id: ExperienceID, initial: String) -> ScenarioSpec? {
        guard var script = RippleScript.rippleOpening(id: id) else { return nil }
        let number: Int = ArchivedScenarioPlan.analogLevel(row)
        script.reach(number)
        guard let opened = script.digest() else { return nil }
        script.recordsDigests = true
        var probes: [String: String]? = nil
        switch ArchivedScenarioPlan.condition(row) {
        case "Load/reset":
            script.send("dial.turn", [0, 1], expect: .accepted)
            script.send("play.restart", expect: .accepted)
            script.require(script.digest() == opened)
        case "Win":
            script.win(number)
        case "Failure":
            script.fail()
        case "Undo/redo":
            script.send("dial.turn", [0, 1], expect: .accepted)
            let turned: String? = script.digest()
            script.send("play.undo", expect: .accepted)
            script.require(script.digest() == opened)
            script.send("play.redo", expect: .accepted)
            script.require(script.digest() == turned)
            script.send("dial.turn", [0, -1], expect: .accepted)
            script.send("play.redo", expect: .refused)
        case "Replay":
            script.win(number)
            script.watch(number)
        case "Gesture":
            script.win(number, gap: 0)
        case "Accessibility":
            script.send("settings.clues", [1], expect: .accepted)
            script.send("hint.next", expect: .accepted)
            script.win(number)
        case "Graphics":
            script.win(number)
            probes = RippleClockworkFrameProbes.probes
        case "Performance":
            script.sweep()
            script.idleUnchanged(idleSteps)
        case "Privacy":
            for value in [0.0, 1.0] { script.send("settings.tutorial", [value], expect: .accepted) }
            for value in [0.0, 1.0, 2.0] { script.send("settings.clues", [value], expect: .accepted) }
            script.require(script.digest() == opened)
        case "Backgrounding":
            script.send("dial.turn", [0, 1], expect: .accepted)
            script.idleUnchanged(idleSteps)
        default:   // iOS compatibility
            script.setToTarget(number)
        }
        return script.spec(ArchivedScenarioPlan.acceptanceName(row), seed: manifestSeed, initial: initial,
                           probes: probes)
    }

    // MARK: Fault cases

    /// The scenario of fault case `number` (see the file header); nil when it cannot be scripted.
    static func faultScenario(number: Int, id: ExperienceID, initial: String) -> ScenarioSpec? {
        guard var script = RippleScript.rippleOpening(id: id) else { return nil }
        let level: Int = ArchivedScenarioPlan.analogLevel(number)
        let ticks: Int = ArchivedScenarioPlan.faultTicks(number)
        script.reach(level)
        script.recordsDigests = true
        switch ArchivedScenarioPlan.faultKind(number) {
        case "invalid zero tick":
            script.refusedInjection("dial.turn", [0, 0], steps: ticks)
            script.refusedInjection("selector.shift", [0, 0], steps: 1)
        case "NaN input payload":
            script.refusedInjection("dial.turn", [0, 0.5], steps: ticks)
        case "negative parameter":
            script.refusedInjection("dial.set", [0, -1], steps: ticks)
        case "excess object count":
            script.refusedInjection("dial.set", [3, 0], steps: ticks)
            script.refusedInjection("selector.shift", [2, 1], steps: 1)
        case "end-of-level save":
            script.win(level, firstSteps: ticks)
        case "level catalog mismatch":
            script.refusedInjection("level.open", [101], steps: ticks)
            script.refusedInjection("level.open", [Double(level + 1)], steps: 1)
        case "unavailable optional feature":
            script.send("dial.turn", [0, 1], steps: ticks, expect: .accepted)
            let turned: String? = script.digest()
            script.send("settings.tutorial", [0], expect: .accepted)
            script.require(script.digest() == turned)
        case "multiple undo stacks":
            script.send("dial.turn", [0, 1], steps: ticks, expect: .accepted)
            script.send("play.undo", expect: .accepted)
            script.refusedInjection("play.undo", [], steps: 1)
        case "long procedural scene":
            script.sweep(firstSteps: ticks)
            script.idleUnchanged(idleSteps)
        default:   // turn, idle ticks: the GL-side and lifecycle kinds, a drag's single turn, a two-finger release
            script.send("dial.turn", [0, 1], steps: ticks, expect: .accepted)
            script.idleUnchanged(idleSteps)
        }
        return script.spec(ArchivedScenarioPlan.faultName(number), seed: manifestSeed, initial: initial)
    }
}

/// Ripple Clockwork's moves on a shared scenario script: the opening, catalog lookups, witness play, the rejection
/// set and the analogs that depend on the level (see the file header of `RippleClockworkScenarios.swift`).
///
/// Cost: O(1) per action plus a digest when recorded. Deterministic.
extension ScenarioScript where Core == RippleClockworkExperienceCore {
    /// A script on the opening (rc-001 fresh, as `prepare(seed:)` gives for every seed); nil when the bundled catalog
    /// does not load or has no rc-001. Cost: one catalog read (cached per process). Deterministic.
    static func rippleOpening(id: ExperienceID) -> RippleScript? {
        guard let catalog = try? ClockCatalogCache.catalog(),
              let core = RippleClockworkExperienceCore.opening(catalog: catalog) else { return nil }
        return RippleScript(id: id, core: core)
    }

    /// The control and values of one witness move on a level with `dials` dials: `dial.turn [control, delta]` below
    /// the dial count, else `selector.shift [control − dials, delta]`. Cost: O(1).
    static func command(for move: ClockMove, dials: Int) -> (control: String, values: [Double]) {
        if move.control < dials { return ("dial.turn", [Double(move.control), Double(move.delta)]) }
        return ("selector.shift", [Double(move.control - dials), Double(move.delta)])
    }

    /// The catalog entry of level `number`, or nil. Cost: O(levels).
    func catalogEntry(_ number: Int) -> ClockCurriculumEntry? {
        let levelID: String = ClockCatalogCache.id(number: number)
        for entry in core.catalog.entries where entry.level.id == levelID { return entry }
        return nil
    }

    /// Opens catalog level `number` (`level.open`), which must be accepted.
    mutating func open(_ number: Int) {
        send("level.open", [Double(number)], expect: .accepted)
    }

    /// Wins the open level `number` by its certified witness (the first move after `firstSteps` steps, the others
    /// `gap` steps apart) and `play.commit`, which must solve it.
    mutating func win(_ number: Int, firstSteps: Int = 1, gap: Int = 1) {
        guard let entry = catalogEntry(number), core.levelID == entry.level.id else {
            require(false)
            return
        }
        let dials: Int = entry.level.dials.count
        for (index, move) in entry.moves.enumerated() {
            let command: (control: String, values: [Double]) = Self.command(for: move, dials: dials)
            send(command.control, command.values, steps: index == 0 ? firstSteps : gap, expect: .accepted)
        }
        send("play.commit", steps: entry.moves.isEmpty ? firstSteps : 1, expect: .accepted)
        require(core.outcome?.code == RippleClockworkExperienceCore.solvedCode)
    }

    /// From the opening, wins levels 1 … `number` − 1 by their witnesses (with `level.open` between them), then
    /// opens level `number` with `level.open`.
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

    /// The input entries of rc-001: its witness's first two moves (the first twice when it has one) and an undo,
    /// ``RippleClockworkScenarios/inputGap`` steps apart; the play stays playing.
    mutating func playInput() {
        guard let entry = catalogEntry(1), let first = entry.moves.first else {
            require(false)
            return
        }
        let second: ClockMove = entry.moves.count > 1 ? entry.moves[1] : first
        let dials: Int = entry.level.dials.count
        let gap: Int = RippleClockworkScenarios.inputGap
        for move in [first, second] {
            let command: (control: String, values: [Double]) = Self.command(for: move, dials: dials)
            send(command.control, command.values, steps: gap, expect: .accepted)
        }
        send("play.undo", steps: gap, expect: .accepted)
        require(core.outcome == nil)
    }

    /// The rejection entries on the opening (see the file header): each must be refused, so the digest stays the
    /// initial one. Values that depend on the level (an oversized turn, an unknown dial or selector, a step past the
    /// dial, a ratio past its end) are taken from rc-001.
    mutating func playRejections() {
        let level: RippleClockworkLevel = core.play.level
        let dials: Int = level.dials.count
        let selectors: Int = level.ratios.count
        let steps: Int = level.dials.first?.steps ?? 16
        // Values outside the declared ranges (the engine refuses them `action.out-of-range`).
        refuse("dial.turn", [3, 1])
        refuse("dial.turn", [-1, 1])
        refuse("dial.turn", [0, 64])
        refuse("dial.turn", [0, -64])
        refuse("dial.set", [3, 0])
        refuse("dial.set", [0, 64])
        refuse("dial.set", [0, -1])
        refuse("selector.shift", [2, 1])
        refuse("selector.shift", [-1, 1])
        refuse("selector.shift", [0, 2])
        refuse("selector.shift", [0, -2])
        refuse("level.open", [0])
        refuse("level.open", [101])
        refuse("watch.start", [0])
        refuse("watch.start", [101])
        refuse("settings.tutorial", [2])
        refuse("settings.clues", [3])
        // Fractional values (the core refuses them `r03-g02.not-whole`).
        refuse("dial.turn", [0.5, 1])
        refuse("dial.turn", [0, 0.5])
        refuse("dial.set", [0, 1.5])
        refuse("selector.shift", [0.5, 1])
        refuse("selector.shift", [0, 0.5])
        refuse("level.open", [1.5])
        refuse("watch.start", [1.5])
        refuse("settings.tutorial", [0.5])
        refuse("settings.clues", [1.5])
        // The play's own refusals (`r03-g02.<reason>`): a zero or oversized turn, an unknown dial or selector, a step
        // past the dial, a zero shift, a ratio past its end, nothing to undo or redo.
        refuse("dial.turn", [0, 0])
        if steps + 1 <= RippleClockworkExperienceCore.turnRange.upperBound {
            refuse("dial.turn", [0, Double(steps + 1)])
            refuse("dial.turn", [0, Double(-(steps + 1))])
        }
        if dials <= RippleClockworkExperienceCore.dialRange.upperBound {
            refuse("dial.turn", [Double(dials), 1])
            refuse("dial.set", [Double(dials), 0])
        }
        if steps <= RippleClockworkExperienceCore.setRange.upperBound {
            refuse("dial.set", [0, Double(steps)])
        }
        if selectors <= RippleClockworkExperienceCore.selectorRange.upperBound {
            refuse("selector.shift", [Double(selectors), 1])
        }
        refuse("selector.shift", [0, 0])
        if let first = level.ratios.first, let index = core.playState.settings.ratioIndices.first {
            if index == 0 { refuse("selector.shift", [0, -1]) }
            if index == first.allowed.count - 1 { refuse("selector.shift", [0, 1]) }
        }
        refuse("play.undo")
        refuse("play.redo")
        // The adapter's refusals: a locked level, watching without a kept solution.
        refuse("level.open", [2])
        refuse("watch.start", [1])
        refuse("watch.step")
        refuse("watch.stop")
        // Wrong value counts (the engine refuses them `action.wrong-value-count`).
        refuse("dial.turn")
        refuse("dial.turn", [0])
        refuse("dial.turn", [0, 1, 1])
        refuse("dial.set", [0])
        refuse("selector.shift", [0])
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

    /// Spends the open level's whole budget off its witness with ±1 turns of dial 0, then commits, which must fail
    /// the level. The first of four patterns (+1/−1 alternating, −1/+1 alternating, all +1, all −1) whose commit fails
    /// is played; it is chosen by playing each on a copy.
    mutating func fail() {
        let budget: Int = core.play.level.budget
        let patterns: [[Int]] = [[1, -1], [-1, 1], [1], [-1]]
        for pattern in patterns {
            var trial: RippleScript = self
            for index in 0..<budget {
                trial.send("dial.turn", [0, Double(pattern[index % pattern.count])], expect: .accepted)
            }
            trial.send("play.commit", expect: .accepted)
            if !trial.broken && trial.core.outcome?.code == RippleClockworkExperienceCore.failedCode {
                self = trial
                return
            }
        }
        require(false)
    }

    /// Watches the kept solution of level `number`: `watch.start [number]`, `watch.step` once per action of the kept
    /// solution, one more `watch.step` refused (the end), then `watch.stop`.
    mutating func watch(_ number: Int) {
        guard let solution = core.keptSolution(level: ClockCatalogCache.id(number: number)) else {
            require(false)
            return
        }
        send("watch.start", [Double(number)], expect: .accepted)
        for _ in 0..<solution.actions.count { send("watch.step", expect: .accepted) }
        send("watch.step", expect: .refused)
        send("watch.stop", expect: .accepted)
    }

    /// The longest legal sweep of the open level: `dial.set` of every dial to its last step and back to the step it
    /// had (the first entry after `firstSteps` steps), while the budget allows.
    mutating func sweep(firstSteps: Int = 1) {
        let level: RippleClockworkLevel = core.play.level
        let starts: [Int] = core.playState.settings.dialSteps
        let budget: Int = level.budget - core.playState.movesSpent
        var steps: Int = firstSteps
        var spent: Int = 0
        for (index, dial) in level.dials.enumerated() where spent + 2 <= budget && index < starts.count {
            send("dial.set", [Double(index), Double(dial.steps - 1)], steps: steps, expect: .accepted)
            send("dial.set", [Double(index), Double(starts[index])], expect: .accepted)
            steps = 1
            spent += 2
        }
        require(spent > 0)
    }

    /// Sets every dial of the open level `number` whose certified target step differs from its current step with
    /// `dial.set`, plays the witness's selector shifts in order, then commits, which must solve the level. The moves
    /// spent never exceed the witness's, so the budget always allows them.
    mutating func setToTarget(_ number: Int) {
        guard let entry = catalogEntry(number), core.levelID == entry.level.id else {
            require(false)
            return
        }
        let dials: Int = entry.level.dials.count
        let current: [Int] = core.playState.settings.dialSteps
        for (index, target) in entry.target.dialSteps.enumerated() where index < current.count {
            if target != current[index] { send("dial.set", [Double(index), Double(target)], expect: .accepted) }
        }
        for move in entry.moves where move.control >= dials {
            let command: (control: String, values: [Double]) = Self.command(for: move, dials: dials)
            send(command.control, command.values, expect: .accepted)
        }
        send("play.commit", expect: .accepted)
        require(core.outcome?.code == RippleClockworkExperienceCore.solvedCode)
    }
}
#endif
