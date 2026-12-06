// ArchivedScenarioChecks — feature R03-G05-10 T-R03G0510-003 (agent B) (FR-R03G0510-012; research R2 lift P4;
// contract specs/r03-g05-10-implementation-lock-and-device-read/contracts/api.md, section "VisualCoreTestSupport").
// The game-independent checks of a round-three game's `*ScenarioTests.swift`, lifted from Harmonic Helix, Ripple
// Clockwork, Prism Symphony and Harmonic Archipelago, whose scenario tests repeated them with only names changed:
// the builder's constants and the archived plan, every acceptance title, 141 unique names in order, a valid
// round-three manifest, seed 0 and declared controls (values inside the declared ranges unless the entry records a
// refusal), the outcome, probe and digest declarations, every scenario replayed twice on a fresh engine as the
// verification runner plays it, the encoded size below `ScenarioManifest.maxBytes` (4 MiB), the committed
// `scenario-manifest.json` equal to its regeneration (rewritten only under `UPDATE_SCENARIO_MANIFEST=1`) and the
// schema-1 example restoring to the digest of a fresh opening. Test-only (rule R5): this module imports neither
// `XCTest` nor `Testing`; every check returns its problem texts (empty when it holds), worded as the games' tests
// word their expectations, and the game's test records them. Compiles only under DEBUG or VISUALCORE_AUTOMATION, as
// the manifest types do. No clock, no random source; file access only in ``ArchivedScenarioChecks/committedFile``.
// Feature R03-G07-10 T-R03G0710-030 (FR-R03G0710-012) adds the frame-probe and solved-code accessors and the dark
// backdrop pair test, lifted from Gradient Locksmith and Bessel Fountain, whose scenario tests repeated them verbatim.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import VisualCoreExperience

/// What one replay of a scenario shows: the digests, the result of every action and the digest after every entry.
///
/// Cost: O(entries) strings. Deterministic for a deterministic core.
public struct ArchivedScenarioReplay: Sendable, Equatable {
    /// The digest after `prepare(seed:)` and `activate()`.
    public var initial: String
    /// The result code of every action, in entry order.
    public var results: [String]
    /// The digest after every entry, in entry order.
    public var entryDigests: [String]
    /// The digest after the last entry.
    public var final: String
    /// The outcome code after the last entry, nil when there is none.
    public var outcome: String?
    /// The digest after `reset()` at the end of the play.
    public var afterReset: String

    /// A replay with the given readings. Cost: O(1).
    public init(initial: String, results: [String], entryDigests: [String], final: String, outcome: String?,
                afterReset: String) {
        self.initial = initial
        self.results = results
        self.entryDigests = entryDigests
        self.final = final
        self.outcome = outcome
        self.afterReset = afterReset
    }
}

/// The scenario checks of a round-three ``ArchivedScenarioGame``, each returning its problem texts in a stable order
/// (empty when it holds). ``problems(id:controls:prefix:firstSeed:manifestPath:example:other:environment:)`` runs
/// them all; a game's test calls the named parts from its own test methods so every test id stays.
///
/// Fail-closed: a manifest, file or example that cannot be read is a problem, never a skipped check. Cost: the
/// replays dominate (two engine plays per scenario); everything else is linear in the manifest. Deterministic.
public enum ArchivedScenarioChecks<Game: ArchivedScenarioGame> {
    /// The number of scenarios of a round-three manifest: 9 standard, `full-playthrough`, `hero`, 80 acceptance
    /// rows and 50 fault cases.
    public static var scenarioCount: Int {
        ScenarioManifest.standardNames.count + 2 + ArchivedScenarioPlan.acceptanceRows
            + ArchivedScenarioPlan.faultCases
    }

    /// The environment variable whose value "1" lets ``committedFile(_:at:environment:)`` rewrite the file.
    public static var updateVariable: String { "UPDATE_SCENARIO_MANIFEST" }

    /// The names the manifest must carry, in order: the standard names, `full-playthrough`, `hero`,
    /// `acceptance-01` … `acceptance-80` and `fault-01` … `fault-50`. Cost: O(141). Deterministic.
    public static func expectedNames() -> [String] {
        var names: [String] = ScenarioManifest.standardNames + ["full-playthrough", "hero"]
        for row in 1...ArchivedScenarioPlan.acceptanceRows { names.append(ArchivedScenarioPlan.acceptanceName(row)) }
        for fault in 1...ArchivedScenarioPlan.faultCases { names.append(ArchivedScenarioPlan.faultName(fault)) }
        return names
    }

    /// The archived game code of `id`: its part before the dot in upper case ("r03-g04.harmonic-archipelago" →
    /// "R03-G04"). Cost: O(length). Deterministic.
    public static func gameCode(of id: ExperienceID) -> String {
        String(id.rawValue.prefix { $0 != "." }).uppercased()
    }

    // MARK: Constants and plan

    /// The builder's constants and the archived plan: seed 0, round 3, 30 idle steps, 5 reentry cycles, the
    /// playthrough levels 1, 2 and 3, the experience id `id`, the solved code "level-solved", `controls` declared
    /// controls with unique ids; the plan's game code (from `id`), level prefix `prefix`, 80 seeds, level 1 id
    /// "`prefix`-001" and row 1's title "<code>-S001 Load/reset: archived level 014, seed `firstSeed`, config group
    /// 1; runs on `prefix`-001".
    ///
    /// Cost: O(controls + 80). Deterministic.
    public static func constants(id: ExperienceID, controls: Int, prefix: String, firstSeed: String) -> [String] {
        var problems: [String] = []
        if Game.manifestSeed != 0 { problems.append("manifest seed \(Game.manifestSeed), expected 0") }
        if Game.manifestRound != 3 { problems.append("manifest round \(Game.manifestRound), expected 3") }
        if Game.idleSteps != 30 { problems.append("idle steps \(Game.idleSteps), expected 30") }
        if Game.reentryCycles != 5 { problems.append("reentry cycles \(Game.reentryCycles), expected 5") }
        if Game.playthroughLevels != [1, 2, 3] {
            problems.append("playthrough levels \(Game.playthroughLevels), expected [1, 2, 3]")
        }
        if Game.experienceID != id.rawValue {
            problems.append("experience id \(Game.experienceID), expected \(id.rawValue)")
        }
        if Game.solvedCode != "level-solved" {
            problems.append("solved code \(Game.solvedCode), expected level-solved")
        }
        let declared: [String] = Game.Core.controls.map(\.id)
        if declared.count != controls { problems.append("\(declared.count) controls, expected \(controls)") }
        if Set(declared).count != declared.count { problems.append("the control ids are not unique") }
        guard let plan = Game.plan else {
            problems.append("no archived plan")
            return problems
        }
        let code: String = gameCode(of: id)
        if plan.gameCode != code { problems.append("game code \(plan.gameCode), expected \(code)") }
        if plan.levelPrefix != prefix { problems.append("level prefix \(plan.levelPrefix), expected \(prefix)") }
        if plan.seeds.count != ArchivedScenarioPlan.acceptanceRows {
            problems.append("\(plan.seeds.count) seeds, expected \(ArchivedScenarioPlan.acceptanceRows)")
        }
        let first: String = prefix + "-001"
        if plan.levelID(1) != first { problems.append("level 1 id \(plan.levelID(1)), expected \(first)") }
        let title: String = plan.acceptanceTitle(1)
        let start: String = code + "-S001 Load/reset: archived level 014, seed " + firstSeed + ", config group 1; "
            + "runs on " + first
        if !title.hasPrefix(start) { problems.append("title: \(title)") }
        return problems
    }

    /// Every acceptance row's title comes from the plan: its archived id ("<code>-S<row>") first, "; runs on " and
    /// the level it runs on last, its archived seed (never "seed ?"), and the 80 titles unique.
    ///
    /// Cost: O(80). Deterministic.
    public static func titles() -> [String] {
        guard let plan = Game.plan else { return ["no archived plan"] }
        var problems: [String] = []
        var seen: Set<String> = []
        for row in 1...ArchivedScenarioPlan.acceptanceRows {
            let title: String = plan.acceptanceTitle(row)
            let code: String = plan.gameCode + "-S" + ArchivedScenarioPlan.padded(row, 3) + " "
            let level: String = "; runs on " + plan.levelID(ArchivedScenarioPlan.analogLevel(row))
            if !title.hasPrefix(code) || !title.hasSuffix(level) { problems.append("row \(row): \(title)") }
            if title.contains("seed ?") { problems.append("row \(row) has its archived seed") }
            seen.insert(title)
        }
        if seen.count != ArchivedScenarioPlan.acceptanceRows { problems.append("the titles are unique") }
        return problems
    }

    // MARK: Manifest shape

    /// 141 uniquely named scenarios in the order of ``expectedNames()``: 80 acceptance, 50 fault and 9 standard.
    ///
    /// Cost: O(scenarios). Deterministic.
    public static func names(_ manifest: ScenarioManifest) -> [String] {
        var problems: [String] = []
        let names: [String] = manifest.scenarios.map(\.name)
        if names.count != scenarioCount { problems.append("\(names.count) scenarios, expected \(scenarioCount)") }
        if Set(names).count != names.count { problems.append("the names are unique") }
        if names != expectedNames() { problems.append("names: \(names)") }
        var acceptance: Int = 0
        var faults: Int = 0
        var standard: Int = 0
        let standardSet: Set<String> = Set(ScenarioManifest.standardNames)
        for name in names {
            if name.hasPrefix("acceptance-") { acceptance += 1 }
            if name.hasPrefix("fault-") { faults += 1 }
            if standardSet.contains(name) { standard += 1 }
        }
        if acceptance != 80 || faults != 50 || standard != 9 {
            problems.append("\(acceptance) acceptance, \(faults) fault and \(standard) standard scenarios")
        }
        return problems
    }

    /// A valid round-three game manifest of `id`: its experience, kind `game` and round 3, no
    /// `ScenarioManifestValidator` problem (80 acceptance and 50 fault scenarios, 100 levels; its texts verbatim),
    /// `scenarios()` equal to the manifest's scenarios and no manifest for the experience `other`.
    ///
    /// Cost: two manifest builds (``ArchivedScenarioGame`` `scenarios()` and `manifest(for: other)`). Deterministic.
    public static func validity(_ manifest: ScenarioManifest, id: ExperienceID, other: ExperienceID) -> [String] {
        var problems: [String] = []
        if manifest.experience != id { problems.append("experience \(manifest.experience), expected \(id)") }
        if manifest.kind != .game || manifest.round != 3 {
            problems.append("kind \(manifest.kind.rawValue), round \(manifest.round.map(String.init) ?? "none"), "
                + "expected game, round 3")
        }
        let content: ContentRequirement = ContentRequirement(acceptance: 80, faults: 50, levels: 100)
        problems += ScenarioManifestValidator.problems(manifest, controls: Game.Core.controls, content: content)
        if Game.scenarios() != manifest.scenarios { problems.append("manifest(for:) carries scenarios() in order") }
        if Game.manifest(for: other) != nil { problems.append("a manifest for \(other)") }
        return problems
    }

    /// Every scenario starts at ``ArchivedScenarioGame/manifestSeed``, and every action names a declared control
    /// and, unless its entry records a refusal, carries one value per declared range, each inside its range.
    ///
    /// Cost: O(entries · values). Deterministic.
    public static func declaredControls(_ manifest: ScenarioManifest) -> [String] {
        var problems: [String] = []
        var ranges: [String: [ClosedRange<Double>]] = [:]
        for control in Game.Core.controls { ranges[control.id] = control.ranges }
        for spec in manifest.scenarios {
            if spec.seed != Game.manifestSeed { problems.append("\(spec.name) seed") }
            for entry in spec.entries {
                guard let action = entry.action else { continue }
                guard let declared = ranges[action.control] else {
                    problems.append("\(spec.name): undeclared control \(action.control)")
                    continue
                }
                let refused: Bool = entry.result != nil && entry.result != "accepted"
                if refused { continue }
                if action.values.count != declared.count {
                    problems.append("\(spec.name) \(action.control): \(action.values.count) values")
                }
                var index: Int = 0
                while index < action.values.count && index < declared.count {
                    let value: Double = action.values[index]
                    if !declared[index].contains(value) {
                        problems.append("\(spec.name) \(action.control) value \(index): \(value)")
                    }
                    index += 1
                }
            }
        }
        return problems
    }

    /// The scenarios that must end in an outcome or probe declare it: completion and `full-playthrough` the solved
    /// code, `hero` the game's frame probes, rejection at least one action and every action refused, and
    /// `full-playthrough`, `hero`, every acceptance row and fault case an initial and a final digest.
    ///
    /// Cost: O(entries). Deterministic.
    public static func declarations(_ manifest: ScenarioManifest) -> [String] {
        var problems: [String] = []
        for spec in manifest.scenarios {
            switch spec.name {
            case "completion", "full-playthrough":
                if spec.expect.outcome != Game.solvedCode { problems.append("\(spec.name) outcome") }
            case "hero":
                if spec.expect.probes != Game.frameProbes { problems.append("hero probes are backdrop classes") }
            case "rejection":
                var actions: Int = 0
                for entry in spec.entries where entry.action != nil {
                    actions += 1
                    if entry.result == nil || entry.result == "accepted" {
                        problems.append("rejection refuses every action")
                    }
                }
                if actions < 1 { problems.append("rejection has no action") }
            default:
                break
            }
            let extra: Bool = spec.name == "full-playthrough" || spec.name == "hero"
                || spec.name.hasPrefix("acceptance-") || spec.name.hasPrefix("fault-")
            if extra {
                if spec.expect.initialDigest == nil { problems.append("\(spec.name) has an initial digest") }
                if spec.expect.finalDigest == nil { problems.append("\(spec.name) has a final digest") }
            }
        }
        return problems
    }

    // MARK: Replay

    /// Plays `spec` on a fresh engine of the experience `id` as the runner plays it: prepare with the scenario's
    /// seed, activate, then for every entry its fixed steps, its action (if any) and the digest after it; at the end
    /// the outcome and the digest after `reset()`. Throws the engine's error.
    ///
    /// Cost: the scenario's steps and actions plus one digest per entry. Deterministic for a deterministic core.
    public static func replay(_ spec: ScenarioSpec, id: ExperienceID) async throws -> ArchivedScenarioReplay {
        var engine: ExperienceEngine<Game.Core> = ExperienceEngine<Game.Core>(id: id)
        try await engine.prepare(seed: spec.seed)
        try engine.activate()
        let initial: String = try engine.digest().hex
        var results: [String] = []
        var entryDigests: [String] = []
        for entry in spec.entries {
            try engine.run(steps: entry.steps)
            if let action = entry.action {
                let result: ActionResult = engine.handle(control: action.control, values: action.values)
                results.append(result.code)
            }
            entryDigests.append(try engine.digest().hex)
        }
        let final: String = try engine.digest().hex
        let outcome: String? = engine.outcome?.code
        try engine.reset()
        let afterReset: String = try engine.digest().hex
        return ArchivedScenarioReplay(initial: initial, results: results, entryDigests: entryDigests, final: final,
                                      outcome: outcome, afterReset: afterReset)
    }

    /// Compares two replays of `spec` with each other and the first with the scenario's per-entry results and
    /// digests, its initial and final digest, its outcome and (where asked) the initial digest after a reset.
    ///
    /// Cost: O(entries). Deterministic.
    public static func compare(_ first: ArchivedScenarioReplay, _ second: ArchivedScenarioReplay,
                               with spec: ScenarioSpec) -> [String] {
        let name: String = spec.name
        var problems: [String] = []
        if first != second { problems.append("\(name): two replays differ") }
        if let initial = spec.expect.initialDigest, first.initial != initial {
            problems.append("\(name) initial: \(first.initial)")
        }
        var actionIndex: Int = 0
        var entryIndex: Int = 0
        for entry in spec.entries {
            if entry.action != nil {
                let expected: String = entry.result ?? "accepted"
                let got: String = actionIndex < first.results.count ? first.results[actionIndex] : "none"
                if got != expected { problems.append("\(name) action \(actionIndex + 1): \(got)") }
                actionIndex += 1
            }
            if let digest = entry.digest {
                let got: String = entryIndex < first.entryDigests.count ? first.entryDigests[entryIndex] : "none"
                if got != digest { problems.append("\(name) entry \(entryIndex + 1) digest: \(got)") }
            }
            entryIndex += 1
        }
        if let final = spec.expect.finalDigest, first.final != final {
            problems.append("\(name) final: \(first.final)")
        }
        if let outcome = spec.expect.outcome {
            let got: String = first.outcome ?? "none"
            if got != outcome { problems.append("\(name) outcome: \(got)") }
        }
        if spec.expect.resetDigest == true, first.afterReset != first.initial {
            problems.append("\(name) reset: \(first.afterReset)")
        }
        return problems
    }

    /// Replays every scenario of slice `slice` (scenario index i belongs to slice i mod `sliceCount`) twice and
    /// compares the replays (``compare(_:_:with:)``); a replay the engine refuses is "<name>: replay failed (error)".
    /// A `sliceCount` below 1 is treated as 1.
    ///
    /// Cost: two replays per scenario of the slice. Deterministic.
    public static func replays(_ manifest: ScenarioManifest, id: ExperienceID, slice: Int = 0,
                               of sliceCount: Int = 1) async -> [String] {
        let step: Int = max(sliceCount, 1)
        var problems: [String] = []
        var index: Int = max(slice, 0)
        while index < manifest.scenarios.count {
            let spec: ScenarioSpec = manifest.scenarios[index]
            index += step
            do {
                let first: ArchivedScenarioReplay = try await replay(spec, id: id)
                let second: ArchivedScenarioReplay = try await replay(spec, id: id)
                problems += compare(first, second, with: spec)
            } catch {
                problems.append("\(spec.name): replay failed (\(error))")
            }
        }
        return problems
    }

    // MARK: Encoding and the committed file

    /// The encoded manifest is not empty (every action value finite), below `limit` bytes (by default
    /// `ScenarioManifest.maxBytes`, itself at most 4 MiB) and decodes to the manifest.
    ///
    /// Cost: one encoding and one decoding. Deterministic.
    public static func encoding(_ manifest: ScenarioManifest, limit: Int = ScenarioManifest.maxBytes) -> [String] {
        var problems: [String] = []
        if ScenarioManifest.maxBytes > 4 * 1_024 * 1_024 { problems.append("the limit is at most 4 MiB") }
        let data: Data = manifest.encoded()
        if data.isEmpty {
            problems.append("every action value is finite")
            return problems
        }
        if data.count >= limit { problems.append("\(data.count) bytes") }
        do {
            let decoded: ScenarioManifest = try ScenarioManifest(data: data)
            if decoded != manifest { problems.append("the encoded manifest decodes to another manifest") }
        } catch {
            problems.append("the encoded manifest does not decode (\(error))")
        }
        return problems
    }

    /// The committed JSON form of `manifest`: the encoded manifest plus `controls` (the core's control ids in
    /// declaration order), sorted keys, pretty printed, one trailing newline. Nil when the manifest cannot be
    /// encoded or re-serialised.
    ///
    /// Cost: one encoding, one parse and one serialisation. Deterministic.
    public static func regenerated(_ manifest: ScenarioManifest) -> Data? {
        let encoded: Data = manifest.encoded()
        guard !encoded.isEmpty,
              var object = (try? JSONSerialization.jsonObject(with: encoded)) as? [String: Any] else { return nil }
        object["controls"] = Game.Core.controls.map(\.id)
        guard let body = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .prettyPrinted])
        else { return nil }
        return body + Data("\n".utf8)
    }

    /// The committed file at `file` equals ``regenerated(_:)`` byte for byte, is below `ScenarioManifest.maxBytes`
    /// and reads back as the manifest. When the ``updateVariable`` entry of `environment` is "1" the file is first
    /// rewritten with the regeneration (nothing else ever writes it). Problem texts name the file by its last path
    /// component only.
    ///
    /// Cost: one regeneration, at most one write and one read of the file. Deterministic for a given file.
    public static func committedFile(_ manifest: ScenarioManifest, at file: URL,
                                     environment: [String: String] = ProcessInfo.processInfo.environment)
        -> [String] {
        guard let data = regenerated(manifest) else { return ["the manifest JSON cannot be regenerated"] }
        var problems: [String] = []
        let name: String = file.lastPathComponent
        if data.count >= ScenarioManifest.maxBytes { problems.append("\(data.count) bytes") }
        if environment[updateVariable] == "1" {
            do {
                try data.write(to: file)
            } catch {
                problems.append("cannot write \(name)")
            }
        }
        guard let committed = try? Data(contentsOf: file) else {
            problems.append("cannot read \(name)")
            return problems
        }
        if committed != data { problems.append("run with UPDATE_SCENARIO_MANIFEST=1 and commit the file") }
        let reread: ScenarioManifest? = try? ScenarioManifest(data: committed)
        if reread != manifest { problems.append("the committed file reads back as the manifest") }
        return problems
    }

    // MARK: Schema-1 example

    /// The digest of a fresh engine of the experience `id` prepared with `seed` and activated; nil when the engine
    /// refuses. Cost: one preparation and one digest.
    public static func freshDigest(id: ExperienceID, seed: UInt64) async -> String? {
        var engine: ExperienceEngine<Game.Core> = ExperienceEngine<Game.Core>(id: id)
        do {
            try await engine.prepare(seed: seed)
            try engine.activate()
            return try engine.digest().hex
        } catch {
            return nil
        }
    }

    /// The schema-1 example `example` (the game's `schemaOneMigrationExample()`): present, version 1, a snapshot of
    /// schema 1 of the experience `id`, the core's current schema above 1, its expected digest the digest of a fresh
    /// opening at seed 0, two restores on fresh engines both reaching that digest, and no
    /// `SnapshotMigrationCheck` problem (its texts verbatim).
    ///
    /// Cost: three preparations, two restores through the migration chain and the migration check. Deterministic.
    public static func schemaExample(_ example: MigrationExample?, id: ExperienceID) async -> [String] {
        guard let example else { return ["no schema-1 example"] }
        var problems: [String] = []
        if example.version != 1 { problems.append("example version \(example.version), expected 1") }
        let snapshot: ExperienceSnapshot
        do {
            snapshot = try ExperienceSnapshot(data: example.snapshot)
        } catch {
            problems.append("the example is not a snapshot (\(error))")
            return problems
        }
        if snapshot.schemaVersion != 1 { problems.append("snapshot schema \(snapshot.schemaVersion), expected 1") }
        if snapshot.experience != id { problems.append("a snapshot of \(snapshot.experience), expected \(id)") }
        if Game.Core.migrations.currentVersion <= 1 { problems.append("schema 1 is an earlier version") }
        guard let fresh = await freshDigest(id: id, seed: 0) else {
            problems.append("a fresh opening cannot be digested")
            return problems
        }
        if example.expectedDigest != fresh { problems.append("expected: \(example.expectedDigest)") }
        var restoredDigests: [String] = []
        for _ in 0..<2 {
            var engine: ExperienceEngine<Game.Core> = ExperienceEngine<Game.Core>(id: id)
            do {
                try await engine.prepare(seed: snapshot.seed)
                try engine.activate()
                try engine.restore(snapshot)
                restoredDigests.append(try engine.digest().hex)
            } catch {
                restoredDigests.append("refused (\(error))")
            }
        }
        if restoredDigests != [fresh, fresh] { problems.append("restored: \(restoredDigests)") }
        problems += await SnapshotMigrationCheck.problems(for: Game.Core.self, id: id, examples: [example])
        return problems
    }

    // MARK: Frame probes and solved code

    /// The frame probes `game` declares through its ``ArchivedScenarioGame`` requirement: probe name → colour class.
    /// `game` is the checked game itself; it lets `ArchivedScenarioChecks.declaredProbes(MyGame.self)` infer `Game`.
    ///
    /// Cost: whatever `Game.frameProbes` costs (O(1) for a ``BackdropFrameProbes`` value). Deterministic.
    public static func declaredProbes(_ game: Game.Type) -> [String: String] {
        Game.frameProbes
    }

    /// The solved outcome code `game` declares through its ``ArchivedScenarioGame`` requirement. `game` is the
    /// checked game itself; it lets `ArchivedScenarioChecks.declaredSolvedCode(MyGame.self)` infer `Game`.
    ///
    /// Cost: whatever `Game.solvedCode` costs (O(1) for a constant). Deterministic.
    public static func declaredSolvedCode(_ game: Game.Type) -> String {
        Game.solvedCode
    }

    /// Whether `probes` is exactly the probe set of a ``BackdropFrameProbes`` pair of two distinct corners, both
    /// `dark`: two `backdrop-<corner>` names of different corners, each mapped to "dark", and nothing else. One
    /// corner twice, another colour class or an extra or missing entry is refused. Independent of `Game`.
    ///
    /// Cost: O(12) pair comparisons (four corners, ordered pairs of distinct ones). Deterministic.
    public static func isDarkBackdropPair(_ probes: [String: String]) -> Bool {
        let corners: [BackdropFrameProbes.Corner] = BackdropFrameProbes.Corner.allCases
        for first in corners {
            for second in corners where second != first {
                let pair: BackdropFrameProbes = BackdropFrameProbes(first, second, colorClass: .dark)
                if pair.probes == probes { return true }
            }
        }
        return false
    }

    // MARK: Everything

    /// Every check in this order: ``constants(id:controls:prefix:firstSeed:)``, ``titles()``, then on
    /// `Game.manifest(for: id)` (or "no manifest for <id>") ``names(_:)``, ``validity(_:id:other:)``,
    /// ``declaredControls(_:)``, ``declarations(_:)``, ``replays(_:id:slice:of:)`` (one slice),
    /// ``encoding(_:limit:)`` and ``committedFile(_:at:environment:)`` at `manifestPath`, and last
    /// ``schemaExample(_:id:)``.
    ///
    /// Cost: one manifest build plus the sum of the parts (the replays dominate). Deterministic.
    public static func problems(id: ExperienceID, controls: Int, prefix: String, firstSeed: String,
                                manifestPath: URL, example: MigrationExample?, other: ExperienceID,
                                environment: [String: String] = ProcessInfo.processInfo.environment) async
        -> [String] {
        var problems: [String] = constants(id: id, controls: controls, prefix: prefix, firstSeed: firstSeed)
        problems += titles()
        if let manifest = Game.manifest(for: id) {
            problems += names(manifest)
            problems += validity(manifest, id: id, other: other)
            problems += declaredControls(manifest)
            problems += declarations(manifest)
            problems += await replays(manifest, id: id)
            problems += encoding(manifest)
            problems += committedFile(manifest, at: manifestPath, environment: environment)
        } else {
            problems.append("no manifest for \(id)")
        }
        problems += await schemaExample(example, id: id)
        return problems
    }
}
#endif
