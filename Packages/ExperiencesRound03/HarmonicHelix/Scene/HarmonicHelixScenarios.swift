// HarmonicHelixScenarios — feature R03-G01-10 T-R03G0110-003 (agent A) (FR-R03G0110-005; SC-R03G0110-002; research
// R3, R3a; data-model.md §Scenario manifest; contracts/api.md). The scenario manifest the verification runner plays for
// Harmonic Helix, a round-three game, all short (owner rule of 2026-11-13), on the pattern of Starlight Surveyors'
// (`StarlightSurveyorsScenarios.swift`, feature 543). Every scenario is prepared with seed 0, which opens hh-001 fresh
// (every seed does, R03-G01-08). 141 scenarios, in this order:
//   - the nine standard ones: launch-first-frame (initial digest), input-response (the first two witness turns of
//     hh-001 and an undo, 10 steps apart), completion (hh-001's witness and `play.commit`, `level-solved`), rejection
//     (only refused actions: values outside the declared ranges, fractional values `r03-g01.not-whole`, wrong value
//     counts, the play's refusals — zero and oversized turns, an unknown dial, a step out of range, nothing to undo or
//     redo — a locked `level.open`, watching without a kept solution; never an undeclared control), save-restore and
//     reset (input-response's entries; final digest, reset digest), suspend-resume, teardown-reentry (5 cycles) and
//     cancel-prepare (no entries);
//   - `full-playthrough`: hh-001, hh-002 and hh-003 won by their certified witnesses and `play.commit`, with
//     `level.open` between them (each win opens the next level), outcome `level-solved`;
//   - `hero`: hh-001 won; outcome `level-solved` and the frame probes of ``HarmonicHelixFrameProbes``;
//   - `acceptance-01` … `acceptance-80`: one per archived row R03-G01-S001 … S080 (docs/archive/planning/rounds/
//     round3.md §5.1.9). Row r keeps its archived condition (``acceptanceCondition(_:)``, the twelve conditions in the
//     archived cycle) and its archived level, seed and config group as text (``acceptanceTitle(_:)``), but runs on
//     level (r − 1) mod 5 + 1 (research R3: every seed opens hh-001 and the checked restore refuses a locked level, so
//     only the levels reachable in at most four certified wins are scripted). It first wins the levels before its level
//     by their certified witnesses and `play.commit`, opens its level with `level.open`, then plays the analog of its
//     condition (research R3a; d is the level's first dial, 0, and w the level's certified witness):
//       Load/reset        `dial.turn [d, 1]`, `play.restart`: the digest right after `level.open` again;
//       Win               w, `play.commit`: `level-solved`;
//       Failure           turns of d that spend the whole budget off the witness, `play.commit`: `level-failed`;
//       Undo/redo         `dial.turn [d, 1]`, `play.undo`, `play.redo`, the divergent `dial.turn [d, −1]`, then
//                         `play.redo` refused (`r03-g01.nothingToRedo`);
//       Replay            w, `play.commit`, `watch.start [L]`, `watch.step` × the kept solution's action count (its
//                         commit included), one more `watch.step` refused (`r03-g01.watch-end`), `watch.stop`;
//       Gesture           w's ±1 turns as a drag's stream (0 steps apart), `play.commit`: `level-solved`;
//       Accessibility     `settings.clues [1]`, then w and `play.commit` (settings are not digested);
//       Graphics          w, `play.commit`; the probes of ``HarmonicHelixFrameProbes``;
//       Performance       the longest legal sweep: `dial.set` of every dial to its last step and back to its start,
//                         then ``idleSteps`` idle steps (entries with steps and no action);
//       Privacy           `settings.tutorial` 0 and 1, `settings.clues` 0, 1 and 2: the play part unchanged;
//       Backgrounding     `dial.turn [d, 1]`, then idle steps: the digest unchanged (lifecycle: `suspend-resume`);
//       iOS compatibility `dial.set` of every dial to its witness target, `play.commit`: `level-solved`;
//   - `fault-01` … `fault-50`: one per archived case F001 … F050 (§5.1.10), title ``faultTitle(_:)``, on level
//     (f − 1) mod 5 + 1 reached the same way, the case's tick count (9 · f) spent as the steps before its injection
//     entry, then the logic part of its mutation (research R3a): "turn, idle ticks" (`dial.turn [d, 1]`, idle steps,
//     final digest = the digest after the turn) for the GL-side and lifecycle kinds, whose rendering part is
//     `HarmonicHelixFaultTests` on the simulator; `dial.turn [d, 0]` refused (invalid zero tick); `dial.turn [d, 0.5]`
//     refused (NaN input payload: JSON carries no NaN); `dial.set [d, −1]` refused (negative parameter); `dial.set
//     [6, 0]` and `dial.set [dials, 0]` refused (excess object count); w and `play.commit` (end-of-level save); one
//     `dial.turn` accepted once (double tap during drag, two fingers released together); `level.open [101]` and the
//     locked next level refused (level catalog mismatch); `settings.tutorial [0]` with the play unchanged (unavailable
//     optional feature); `play.undo` past the start refused (multiple undo stacks); the full sweep on hh-005 (long
//     procedural scene). A refused injection leaves the digest unchanged.
//
// Every expected result code, digest and outcome is derived by playing the entries on a `HarmonicHelixExperienceCore`
// exactly as the engine plays them (each entry's steps through `update(step:)`, then the action stamped with the step
// index, checked by `ExperienceInput.validate` against the core's 12 controls first, a refused action changing
// nothing; digests with the experience id as domain), never written by hand. The analogs' own invariants (an accepted
// witness, a solved or failed commit, a refused injection, a digest that must not move) are checked while building:
// if one does not hold, `manifest(for:)` returns nil and the scenario tests fail instead of recording a wrong
// expectation. Acceptance and fault scenarios carry the digest after every action of their analog part; the runner
// compares digests after actions only, so the digest across idle steps is proved by the final digest.
//
// Size: the prefix that reaches hh-00L has 1, 5, 11, 15 or 19 entries; an entry is about 80 bytes of JSON (about 160
// with a digest); a scenario is about 2 KiB, the 141 about 280 KiB compact (under 1 MiB pretty-printed), well under
// `ScenarioManifest.maxBytes` (4 MiB). The JSON file is written by the scenario tests with UPDATE_SCENARIO_MANIFEST=1.
// Every loop is bounded (levels ≤ 5, witness ≤ 64 actions, budget ≤ 50, steps ≤ 450 per entry); deterministic; no
// clock, no random source.
import Foundation
import HarmonicHelixCore
import VisualCoreExperience

/// The frame probes of Harmonic Helix (FR-R03G0110-005): two points of the backdrop, outside the fitted scene, whose
/// colour class is `dark` (the lit drawing clears to black). The presenter's `probes(_:)` must return exactly
/// ``probes`` once the real scene has drawn a frame (none for the fallback), and the manifest's `hero` and Graphics
/// acceptance scenarios expect exactly ``expectations``: the runner compares a manifest probe with the colour class it
/// reads at the presenter's probe of the same name, so a probe value is always a `FrameColorClass` raw value.
public enum HarmonicHelixFrameProbes {
    /// The name of the top-left backdrop probe.
    public static let topLeft: String = "backdrop-top-left"
    /// The name of the bottom-right backdrop probe.
    public static let bottomRight: String = "backdrop-bottom-right"
    /// The colour class both probes show: `dark`.
    public static let backdropClass: String = FrameColorClass.dark.rawValue

    /// The probes the presenter declares: (0.02, 0.02) and (0.98, 0.98), both `dark`. Cost: O(1).
    public static var probes: [FrameProbe] {
        [FrameProbe(name: topLeft, x: 0.02, y: 0.02, expected: backdropClass),
         FrameProbe(name: bottomRight, x: 0.98, y: 0.98, expected: backdropClass)].compactMap { $0 }
    }

    /// The probes a scenario expects: probe name → colour class. Cost: O(1).
    public static var expectations: [String: String] {
        [topLeft: backdropClass, bottomRight: backdropClass]
    }
}

#if DEBUG || VISUALCORE_AUTOMATION
/// The scenario manifest of Harmonic Helix (see the file header): 141 scenarios, every expectation derived by play.
///
/// Cost: one build plays about 1,500 actions on value copies of the core (a few milliseconds plus the digests).
/// Deterministic; reads no clock and no random source.
public enum HarmonicHelixScenarios {
    /// The seed of every scenario: 0, which opens hh-001 fresh.
    public static let manifestSeed: UInt64 = 0
    /// The round of the game in the manifest: 3.
    public static let manifestRound: Int = 3
    /// The number of acceptance scenarios (archived rows R03-G01-S001 … S080).
    public static let acceptanceRows: Int = 80
    /// The number of fault scenarios (archived cases F001 … F050).
    public static let faultCases: Int = 50
    /// The levels a row or case may run on: hh-001 … hh-005 (at most four certified wins from the opening).
    public static let reachableLevels: Int = 5
    /// The levels `full-playthrough` wins in order, with `level.open` between them.
    public static let playthroughLevels: [Int] = [1, 2, 3]
    /// The idle steps of an analog that proves the digest does not move without an action.
    public static let idleSteps: Int = 30
    /// The steps between the input actions of input-response, save-restore and reset.
    public static let inputGap: Int = 10
    /// The teardown and reentry cycles of `teardown-reentry`.
    public static let reentryCycles: Int = 5
    /// The experience id the default manifest is written for.
    public static let experienceID: String = HarmonicHelixExperienceCore.exampleExperienceID

    /// The twelve archived acceptance conditions, in the order the archived rows cycle through them (row r has
    /// condition (r − 1) mod 12; verbatim prefixes of the rows' second column).
    public static let acceptanceConditions: [String] = [
        "Load/reset", "Win", "Failure", "Undo/redo", "Replay", "Gesture", "Accessibility", "Graphics", "Performance",
        "Privacy", "Backgrounding", "iOS compatibility",
    ]

    /// The archived seeds of rows S001 … S080, verbatim (round3.md §5.1.9; for every row the archived level is
    /// (13 · r) mod 100 + 1 and the config group r mod 8, as the archive gives them).
    public static let acceptanceSeeds: [String] = [
        "518e0c5841c4", "0a572e213691", "01a4d24cac66", "ffdb6dea88c0", "96e0cd04a0e3", "aa26c85b94eb",
        "627ca5dcc639", "0a5aefb20a99", "ceea177756f9", "d6b00093d41a", "225a2ab32a97", "e3ebda31ee76",
        "bc7fd3915428", "72b21d4e7a29", "12148318c876", "e8cede9ef708", "1d1cc788b22b", "76df52309f7d",
        "6d7b5cb46cda", "cdb10410c777", "0e5ca831e9c5", "a3e4ebae6730", "78ef184a16cc", "d60275d14aee",
        "842ef6f86482", "0a65170dec7d", "e507f16b0cf2", "71d515be90f6", "fc4a0638703e", "70e6acbcba39",
        "aa6ae21eac8b", "24cd2118f995", "f60d0bea8745", "0b7fbc8fb4e1", "0b64a3df2cbc", "9991649ed735",
        "6771a1b0b98c", "3ecc27017656", "cdedf97853de", "4e5e48180e08", "fa2d9326ed0a", "d8df305dd7ba",
        "b2329abf8524", "f7f7385b2c0c", "85af45fff70b", "0e7f7275fe4a", "e0dd9dc4e3ff", "e5383d61eaf5",
        "3779e6efc981", "b0ca6f053ce6", "2888f4760762", "0c47eba71db9", "01a3b7df612b", "d5ed376763f2",
        "9f5015750c61", "339f23c00725", "5b59f896a765", "7eafdd522b88", "ab010b5a8c1f", "78560beba388",
        "1426d9dbbe68", "774063eea53a", "15d82926259f", "70148bdf52b4", "d6605e393f2a", "28dfbaeb8f03",
        "9791a96cc0de", "6eef38a378b6", "4463d0ad04db", "531d768816c0", "6b85b697344f", "74d6e97e4480",
        "7354ff8cdcba", "41a0a7faefe1", "8661b2cd5b72", "2809fa3de160", "ca711563e167", "dbfdd13bae74",
        "24f86ffbb62f", "7264b456fe4d",
    ]

    /// The 25 archived fault kinds (the mutation text after "inject"), in case order: case f has kind (f − 1) mod 25
    /// (the archived level is (17 · f) mod 100 + 1, the ticks 9 · f and the quality f mod 3).
    public static let faultKinds: [String] = [
        "EGL context recreation", "rapid pause/resume", "invalid zero tick", "NaN input payload",
        "negative parameter", "excess object count", "end-of-level save", "graphics thermal tier switch",
        "display rotation", "motion reduction", "screen reader focus", "corrupt save checksum",
        "shader variant compile fail", "out of memory warning", "double tap during drag", "level catalog mismatch",
        "unavailable optional feature", "camera clipping", "two fingers release simultaneously",
        "multiple undo stacks", "lost GL surface", "disk write interruption", "restarted process",
        "keyboard focus handoff", "long procedural scene",
    ]

    /// The result code of an accepted action.
    static let acceptedCode: String = "accepted"

    // MARK: Names and titles

    /// `number` written with at least `width` digits.
    static func padded(_ number: Int, _ width: Int) -> String {
        let digits: String = String(number)
        return String(repeating: "0", count: max(0, width - digits.count)) + digits
    }

    /// The scenario name of acceptance row `row` (1 … 80): `acceptance-01` … `acceptance-80`.
    public static func acceptanceName(_ row: Int) -> String { "acceptance-" + padded(row, 2) }

    /// The scenario name of fault case `number` (1 … 50): `fault-01` … `fault-50`.
    public static func faultName(_ number: Int) -> String { "fault-" + padded(number, 2) }

    /// The level a row or case runs on: (n − 1) mod 5 + 1 (hh-001 … hh-005).
    public static func analogLevel(_ number: Int) -> Int {
        ((number - 1) % reachableLevels + reachableLevels) % reachableLevels + 1
    }

    /// The archived condition of acceptance row `row` (1 … 80), for example "Load/reset" for row 1.
    public static func acceptanceCondition(_ row: Int) -> String {
        let count: Int = acceptanceConditions.count
        return acceptanceConditions[((row - 1) % count + count) % count]
    }

    /// The archived level of acceptance row `row`: (13 · row) mod 100 + 1 (014, 027, 040, …).
    public static func acceptanceArchivedLevel(_ row: Int) -> Int { (13 * row % 100 + 100) % 100 + 1 }

    /// The title of acceptance row `row` (1 … 80): the archived id, condition, level, seed and config group, and the
    /// level it runs on, for example "R03-G01-S001 Load/reset: archived level 014, seed 518e0c5841c4, config group 1;
    /// runs on hh-001".
    public static func acceptanceTitle(_ row: Int) -> String {
        let seed: String = (1...acceptanceSeeds.count).contains(row) ? acceptanceSeeds[row - 1] : "?"
        return "R03-G01-S" + padded(row, 3) + " " + acceptanceCondition(row) + ": archived level "
            + padded(acceptanceArchivedLevel(row), 3) + ", seed " + seed + ", config group " + String(row % 8)
            + "; runs on hh-" + padded(analogLevel(row), 3)
    }

    /// The archived kind of fault case `number` (1 … 50), for example "EGL context recreation" for case 1.
    public static func faultKind(_ number: Int) -> String {
        let count: Int = faultKinds.count
        return faultKinds[((number - 1) % count + count) % count]
    }

    /// The archived tick count of fault case `number`: 9 · number (the steps before its injection entry).
    public static func faultTicks(_ number: Int) -> Int { 9 * max(number, 0) }

    /// The title of fault case `number` (1 … 50), for example "F001 EGL context recreation: archived level 018 after
    /// 9 fixed ticks, quality 1; runs on hh-001".
    public static func faultTitle(_ number: Int) -> String {
        "F" + padded(number, 3) + " " + faultKind(number) + ": archived level "
            + padded((17 * number % 100 + 100) % 100 + 1, 3) + " after " + String(faultTicks(number))
            + " fixed ticks, quality " + String(number % 3) + "; runs on hh-" + padded(analogLevel(number), 3)
    }

    // MARK: Manifest

    /// The scenarios of the default manifest (experience ``experienceID``), in manifest order; empty when the
    /// manifest cannot be built (see ``manifest(for:)``).
    public static func scenarios() -> [ScenarioSpec] {
        guard let id = ExperienceID(rawValue: experienceID) else { return [] }
        return manifest(for: id)?.scenarios ?? []
    }

    /// The scenario manifest of the experience `id`: kind `game`, round 3, the 141 scenarios of the file header with
    /// every expectation derived by play. Nil for another experience's id, when the bundled catalog does not load,
    /// when a digest cannot be written or when an analog's own invariant does not hold (a refused witness turn, an
    /// unsolved win, an accepted injection, …).
    ///
    /// Cost: about 1,500 actions and 1,000 digests. Deterministic.
    public static func manifest(for id: ExperienceID) -> ScenarioManifest? {
        guard id.rawValue == experienceID else { return nil }
        guard let fresh = HarmonicHelixScript(id: id), let initial = fresh.digest() else { return nil }
        var specs: [ScenarioSpec] = []
        guard let standard = standardScenarios(id: id, initial: initial) else { return nil }
        specs += standard
        for row in 1...acceptanceRows {
            guard let spec = acceptanceScenario(row: row, id: id, initial: initial) else { return nil }
            specs.append(spec)
        }
        for number in 1...faultCases {
            guard let spec = faultScenario(number: number, id: id, initial: initial) else { return nil }
            specs.append(spec)
        }
        return ScenarioManifest(experience: id, kind: .game, round: manifestRound, scenarios: specs)
    }

    /// The expectations of a played script: the initial digest, its final digest and its outcome, and `probes`.
    static func expectations(_ script: HarmonicHelixScript, initial: String,
                             probes: [String: String]? = nil) -> ScenarioExpectations? {
        guard let final = script.digest() else { return nil }
        return ScenarioExpectations(initialDigest: initial, finalDigest: final, outcome: script.core.outcome?.code,
                                    probes: probes)
    }

    /// A finished script as a scenario named `name`, or nil when it is broken or its digest cannot be written.
    static func spec(_ name: String, _ script: HarmonicHelixScript, initial: String,
                     probes: [String: String]? = nil) -> ScenarioSpec? {
        guard !script.broken, let expect = expectations(script, initial: initial, probes: probes) else { return nil }
        return ScenarioSpec(name: name, seed: manifestSeed, entries: script.entries, expect: expect)
    }

    // MARK: Standard, playthrough and hero

    /// The nine standard scenarios, `full-playthrough` and `hero` (see the file header); nil when one is broken.
    static func standardScenarios(id: ExperienceID, initial: String) -> [ScenarioSpec]? {
        guard var input = HarmonicHelixScript(id: id), var completion = HarmonicHelixScript(id: id),
              var rejection = HarmonicHelixScript(id: id), var playthrough = HarmonicHelixScript(id: id),
              var hero = HarmonicHelixScript(id: id) else { return nil }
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
              let completionSpec = spec("completion", completion, initial: initial),
              completionSpec.expect.outcome == HarmonicHelixExperienceCore.solvedCode,
              let playthroughSpec = spec("full-playthrough", playthrough, initial: initial),
              playthroughSpec.expect.outcome == HarmonicHelixExperienceCore.solvedCode,
              let heroSpec = spec("hero", hero, initial: initial, probes: HarmonicHelixFrameProbes.expectations),
              heroSpec.expect.outcome == HarmonicHelixExperienceCore.solvedCode else { return nil }
        let seed: UInt64 = manifestSeed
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
        guard var script = HarmonicHelixScript(id: id) else { return nil }
        let number: Int = analogLevel(row)
        script.reach(number)
        guard let opened = script.digest() else { return nil }
        script.recordsDigests = true
        var probes: [String: String]? = nil
        switch acceptanceCondition(row) {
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
            script.win(number)
        case "Graphics":
            script.win(number)
            probes = HarmonicHelixFrameProbes.expectations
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
        return spec(acceptanceName(row), script, initial: initial, probes: probes)
    }

    // MARK: Fault cases

    /// The scenario of fault case `number` (see the file header); nil when it cannot be scripted.
    static func faultScenario(number: Int, id: ExperienceID, initial: String) -> ScenarioSpec? {
        guard var script = HarmonicHelixScript(id: id) else { return nil }
        let level: Int = analogLevel(number)
        let ticks: Int = faultTicks(number)
        script.reach(level)
        script.recordsDigests = true
        switch faultKind(number) {
        case "invalid zero tick":
            script.refusedInjection("dial.turn", [0, 0], steps: ticks)
        case "NaN input payload":
            script.refusedInjection("dial.turn", [0, 0.5], steps: ticks)
        case "negative parameter":
            script.refusedInjection("dial.set", [0, -1], steps: ticks)
        case "excess object count":
            script.refusedInjection("dial.set", [6, 0], steps: ticks)
            script.refusedInjection("dial.set", [Double(script.core.play.level.dials.count), 0], steps: 1)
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
        return spec(faultName(number), script, initial: initial)
    }
}

/// A script being built: the core it is played on (exactly as the engine plays it), the step index, the entries with
/// their derived results (and digests while ``recordsDigests``) and whether an analog's invariant broke.
///
/// Cost: O(1) per action plus a digest when recorded. Deterministic.
struct HarmonicHelixScript {
    /// What an analog expects of an action.
    enum Expectation {
        /// The action must be accepted.
        case accepted
        /// The action must be refused (any code).
        case refused
    }

    /// The experience id, the digest domain.
    let id: ExperienceID
    /// The bundled catalog (the certified witnesses and targets).
    let catalog: HelixCurriculum
    /// The core after the entries so far.
    private(set) var core: HarmonicHelixExperienceCore
    /// The engine's step index after the entries so far.
    private(set) var step: Int = 0
    /// The entries so far, with their derived results.
    private(set) var entries: [ScenarioStep] = []
    /// Whether an entry with an action carries the digest after it.
    var recordsDigests: Bool = false
    /// Whether an expectation of the analog failed (the scenario is then not built).
    private(set) var broken: Bool = false

    /// A script on the opening (hh-001 fresh); nil when the bundled catalog does not load.
    init?(id: ExperienceID) {
        guard let catalog = try? HelixCatalogCache.catalog(),
              let core = HarmonicHelixExperienceCore.opening(catalog: catalog) else { return nil }
        self.id = id
        self.catalog = catalog
        self.core = core
    }

    /// The digest of the core as the engine computes it, or nil when it cannot be written.
    func digest() -> String? {
        var builder: DigestBuilder = DigestBuilder(domain: id.rawValue)
        do {
            try core.writeDigest(into: &builder)
        } catch {
            return nil
        }
        return builder.finish().hex
    }

    /// Marks the script broken unless `condition` holds.
    mutating func require(_ condition: Bool) {
        if !condition { broken = true }
    }

    /// Runs `count` fixed steps as the engine does (the core's `update(step:)` does nothing; the index advances).
    private mutating func run(_ count: Int) {
        for _ in 0..<max(count, 0) {
            core.update(step: step)
            step += 1
        }
    }

    /// Plays one entry: `steps` steps, then `control` with `values` stamped with the step index, checked against the
    /// declared controls first; a refused action changes nothing. Records the entry with its result code (and the
    /// digest when ``recordsDigests``) and marks the script broken when the result contradicts `expect`.
    @discardableResult
    mutating func send(_ control: String, _ values: [Double] = [], steps: Int = 1,
                       expect: Expectation) -> String {
        run(steps)
        let result: String
        if let rejection = ExperienceInput.validate(control: control, values: values,
                                                    controls: HarmonicHelixExperienceCore.controls) {
            result = rejection.code
        } else {
            var next: HarmonicHelixExperienceCore = core
            let answer: ActionResult = next.apply(ExperienceAction(control: control, values: values, step: step))
            if answer.isAccepted { core = next }
            result = answer.code
        }
        switch expect {
        case .accepted: require(result == HarmonicHelixScenarios.acceptedCode)
        case .refused: require(result != HarmonicHelixScenarios.acceptedCode)
        }
        let digest: String? = recordsDigests ? self.digest() : nil
        if recordsDigests { require(digest != nil) }
        entries.append(ScenarioStep(steps: steps, action: ScriptedAction(control, values), result: result,
                                    digest: digest))
        return result
    }

    /// An idle entry of `count` steps and no action; the digest must not move.
    mutating func idleUnchanged(_ count: Int) {
        let before: String? = digest()
        run(count)
        entries.append(ScenarioStep(steps: count))
        require(digest() == before)
    }

    /// A refused injection: `control` with `values` after `steps` steps must be refused and leave the digest as it was.
    mutating func refusedInjection(_ control: String, _ values: [Double], steps: Int) {
        let before: String? = digest()
        send(control, values, steps: steps, expect: .refused)
        require(digest() == before)
    }

    /// The catalog entry of level `number`, or nil.
    func entry(_ number: Int) -> HelixCurriculumEntry? {
        let id: String = HelixCatalogCache.id(number: number)
        for entry in catalog.entries where entry.level.id == id { return entry }
        return nil
    }

    /// Opens catalog level `number` (`level.open`), which must be accepted.
    mutating func open(_ number: Int) {
        send("level.open", [Double(number)], expect: .accepted)
    }

    /// Wins the open level `number` by its certified witness (`dial.turn [dial, ±1]` per turn; the first after
    /// `firstSteps` steps, the others `gap` steps apart) and `play.commit`, which must solve it.
    mutating func win(_ number: Int, firstSteps: Int = 1, gap: Int = 1) {
        guard let entry = entry(number), core.levelID == entry.level.id else {
            broken = true
            return
        }
        for (index, move) in entry.turns.enumerated() {
            send("dial.turn", [Double(move.dial), Double(move.delta)], steps: index == 0 ? firstSteps : gap,
                 expect: .accepted)
        }
        send("play.commit", steps: entry.turns.isEmpty ? firstSteps : 1, expect: .accepted)
        require(core.outcome?.code == HarmonicHelixExperienceCore.solvedCode)
    }

    /// From the opening, wins levels 1 … `number` − 1 by their witnesses (with `level.open` between them), then
    /// opens level `number` with `level.open`.
    mutating func reach(_ number: Int) {
        guard (1...HarmonicHelixScenarios.reachableLevels).contains(number) else {
            broken = true
            return
        }
        for previous in 1..<number {
            if previous > 1 { open(previous) }
            win(previous)
        }
        open(number)
    }

    /// The input entries of hh-001: its witness's first two turns (the first twice when it has one) and an undo,
    /// ``HarmonicHelixScenarios/inputGap`` steps apart; the play stays playing.
    mutating func playInput() {
        guard let entry = entry(1), let first = entry.turns.first else {
            broken = true
            return
        }
        let second: HelixMove = entry.turns.count > 1 ? entry.turns[1] : first
        let gap: Int = HarmonicHelixScenarios.inputGap
        send("dial.turn", [Double(first.dial), Double(first.delta)], steps: gap, expect: .accepted)
        send("dial.turn", [Double(second.dial), Double(second.delta)], steps: gap, expect: .accepted)
        send("play.undo", steps: gap, expect: .accepted)
        require(core.outcome == nil)
    }

    /// The rejection entries on the opening (see the file header): each must be refused, so the digest stays the
    /// initial one. Values that depend on the level (an oversized turn, an unknown dial, a step past the dial) are
    /// taken from hh-001.
    mutating func playRejections() {
        let level: HarmonicHelixLevel = core.play.level
        let dials: Int = level.dials.count
        let steps: Int = level.dials.first?.steps ?? 16
        // Values outside the declared ranges (the engine refuses them `action.out-of-range`).
        refuse("dial.turn", [6, 1])
        refuse("dial.turn", [-1, 1])
        refuse("dial.turn", [0, 33])
        refuse("dial.turn", [0, -33])
        refuse("dial.set", [0, 64])
        refuse("dial.set", [0, -1])
        refuse("level.open", [0])
        refuse("level.open", [101])
        refuse("watch.start", [0])
        refuse("watch.start", [101])
        refuse("settings.tutorial", [2])
        refuse("settings.clues", [3])
        // Fractional values (the core refuses them `r03-g01.not-whole`).
        refuse("dial.turn", [0.5, 1])
        refuse("dial.turn", [0, 0.5])
        refuse("dial.set", [0, 1.5])
        refuse("level.open", [1.5])
        refuse("watch.start", [1.5])
        refuse("settings.tutorial", [0.5])
        refuse("settings.clues", [1.5])
        // The play's own refusals (`r03-g01.<reason>`): a zero or oversized turn, an unknown dial, a step past the
        // dial, nothing to undo or redo.
        refuse("dial.turn", [0, 0])
        if steps + 1 <= HarmonicHelixExperienceCore.turnRange.upperBound {
            refuse("dial.turn", [0, Double(steps + 1)])
            refuse("dial.turn", [0, Double(-(steps + 1))])
        }
        if dials <= HarmonicHelixExperienceCore.dialRange.upperBound {
            refuse("dial.turn", [Double(dials), 1])
            refuse("dial.set", [Double(dials), 0])
        }
        if steps <= HarmonicHelixExperienceCore.setRange.upperBound {
            refuse("dial.set", [0, Double(steps)])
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
        refuse("play.undo", [1])
        refuse("play.redo", [1])
        refuse("play.restart", [1])
        refuse("play.commit", [1])
        refuse("level.open")
        refuse("level.open", [1, 1])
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

    /// Spends the open level's whole budget off its witness with turns of dial 0, then commits, which must fail the
    /// level. The first of four patterns (+1/−1 alternating, −1/+1 alternating, all +1, all −1) whose commit fails is
    /// played; it is chosen by playing each on a copy.
    mutating func fail() {
        let budget: Int = core.play.level.budget
        let patterns: [[Int]] = [[1, -1], [-1, 1], [1], [-1]]
        for pattern in patterns {
            var trial: HarmonicHelixScript = self
            for index in 0..<budget {
                trial.send("dial.turn", [0, Double(pattern[index % pattern.count])], expect: .accepted)
            }
            trial.send("play.commit", expect: .accepted)
            if !trial.broken && trial.core.outcome?.code == HarmonicHelixExperienceCore.failedCode {
                self = trial
                return
            }
        }
        broken = true
    }

    /// Watches the kept solution of level `number`: `watch.start [number]`, `watch.step` once per action of the kept
    /// solution, one more `watch.step` refused (the end), then `watch.stop`.
    mutating func watch(_ number: Int) {
        guard let solution = core.keptSolution(level: HelixCatalogCache.id(number: number)) else {
            broken = true
            return
        }
        send("watch.start", [Double(number)], expect: .accepted)
        for _ in 0..<solution.actions.count { send("watch.step", expect: .accepted) }
        send("watch.step", expect: .refused)
        send("watch.stop", expect: .accepted)
    }

    /// The longest legal sweep of the open level: `dial.set` of every dial to its last step and back to its start
    /// (the first entry after `firstSteps` steps), while the budget allows.
    mutating func sweep(firstSteps: Int = 1) {
        let level: HarmonicHelixLevel = core.play.level
        var steps: Int = firstSteps
        var spent: Int = 0
        for (index, dial) in level.dials.enumerated() where spent + 2 <= level.budget {
            send("dial.set", [Double(index), Double(dial.steps - 1)], steps: steps, expect: .accepted)
            send("dial.set", [Double(index), Double(dial.start)], expect: .accepted)
            steps = 1
            spent += 2
        }
        require(spent > 0)
    }

    /// Sets every dial of the open level `number` to its certified target with `dial.set`, then commits, which must
    /// solve the level.
    mutating func setToTarget(_ number: Int) {
        guard let entry = entry(number), core.levelID == entry.level.id else {
            broken = true
            return
        }
        for (index, target) in entry.target.enumerated() {
            send("dial.set", [Double(index), Double(target)], expect: .accepted)
        }
        send("play.commit", expect: .accepted)
        require(core.outcome?.code == HarmonicHelixExperienceCore.solvedCode)
    }
}
#endif
