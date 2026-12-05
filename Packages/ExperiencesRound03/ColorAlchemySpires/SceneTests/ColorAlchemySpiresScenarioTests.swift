// ColorAlchemySpiresScenarioTests — feature R03-G05-10 (T-R03G0510-018, SC-R03G0510-002; contracts/api.md).
// Written before the code it proves (agent F), modelled on HarmonicArchipelagoScenarioTests (R03-G04-10).
// - The scenario manifest of Color Alchemy Spires: 141 scenarios with unique names, in order the nine standard
//   scenarios, `full-playthrough`, `hero`, `acceptance-01` … `acceptance-80` and `fault-01` … `fault-50` (the order of
//   the shared `ArchivedScenarioBuilder`); a valid round-three game (`ScenarioManifestValidator`, 80 acceptance and
//   50 fault scenarios), seed 0 everywhere, every action on one of the core's 13 declared controls with values inside
//   the declared ranges unless the entry records a refusal; `manifest(for:)` equal to `scenarios()` and nil for
//   another experience.
// - The archived plan: game code R03-G05, level prefix cas, 80 seeds; row 1's title (round3.md, R03-G05-S001, seed
//   eb7e55f64d06); every row's title names its archived id and the level it runs on (research.md R3).
// - The builder's constants (data-model.md): seed 0, round 3, 30 idle steps, 5 reentry cycles, the playthrough
//   levels 1, 2 and 3, the experience id, the backdrop frame probes and the solved code "level-solved".
// - Every scenario replayed twice on a fresh engine (seed 0), as the verification runner plays it (`run(steps:)`,
//   `handle(control:values:)`, the digest after each entry), reaches its expected per-entry results and digests, its
//   initial and final digest, its outcome and (where asked) the initial digest after a reset; the two replays
//   agree. The replays run in slices, so every test stays short.
// - The encoded manifest is below `ScenarioManifest.maxBytes` (4 MiB) and decodes to itself; the committed
//   `scenario-manifest.json` equals the regenerated JSON (the manifest plus the control ids, sorted keys, pretty
//   printed, one trailing newline) byte for byte; only `UPDATE_SCENARIO_MANIFEST=1` rewrites it.
// - `schemaOneMigrationExample()` (research.md R4, T-R03G0510-009): a schema-1 snapshot of this experience that
//   restores through the migration chain to the digest of a fresh `prepare(seed: 0)`, and passes the registry's
//   `SnapshotMigrationCheck`.
// The frame probes and the solved code are read through the `ArchivedScenarioGame` requirements (a generic
// accessor), so the test holds whatever extra members the scenario file declares next to them.
// Host-run (`swift test`); explicit types, plain loops; no clock.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import Testing
import VisualCoreExperience
@testable import ColorAlchemySpiresCore
@testable import ColorAlchemySpiresScene

/// The id of the manifest's experience.
private let scenarioID: ExperienceID = ExperienceID(rawValue: "r03-g05.color-alchemy-spires")!

/// The manifest, built once per test process.
private let builtManifest: ScenarioManifest? = ColorAlchemySpiresScenarios.manifest(for: scenarioID)

/// What one replay of a scenario shows: the digests, the result of every action and the digest after every entry.
struct SpiresScenarioReplay: Equatable {
    var initial: String
    var results: [String]
    var entryDigests: [String]
    var final: String
    var outcome: String?
    /// The digest after `reset()` at the end of the play.
    var afterReset: String
}

/// Plays `spec` on a fresh engine as the runner plays it: prepare with the scenario's seed, activate, then for every
/// entry its fixed steps, its action (if any) and the digest after it.
private func replay(_ spec: ScenarioSpec) async throws -> SpiresScenarioReplay {
    var engine: ExperienceEngine<ColorAlchemySpiresExperienceCore> =
        ExperienceEngine<ColorAlchemySpiresExperienceCore>(id: scenarioID)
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
    return SpiresScenarioReplay(initial: initial, results: results, entryDigests: entryDigests, final: final,
                                outcome: outcome, afterReset: afterReset)
}

/// The digest of a fresh engine prepared with `seed` and activated.
private func freshDigest(seed: UInt64) async throws -> String {
    var engine: ExperienceEngine<ColorAlchemySpiresExperienceCore> =
        ExperienceEngine<ColorAlchemySpiresExperienceCore>(id: scenarioID)
    try await engine.prepare(seed: seed)
    try engine.activate()
    return try engine.digest().hex
}

/// The frame probes of `game` as its `ArchivedScenarioGame` requirement declares them: probe name → colour class.
/// Read through the protocol, so a scenario file that also keeps a `BackdropFrameProbes` value compiles unchanged.
private func declaredProbes<Game: ArchivedScenarioGame>(_ game: Game.Type) -> [String: String] {
    Game.frameProbes
}

/// The solved outcome code of `game` as its `ArchivedScenarioGame` requirement declares it.
private func declaredSolvedCode<Game: ArchivedScenarioGame>(_ game: Game.Type) -> String {
    Game.solvedCode
}

/// The probes `hero` and the Graphics rows expect: the two backdrop corners, both `dark` (data-model.md).
private let backdropProbes: [String: String] = [
    "backdrop-top-left": FrameColorClass.dark.rawValue,
    "backdrop-bottom-left": FrameColorClass.dark.rawValue,
]

/// A two-digit, zero-padded number (`7` → `"07"`).
private func twoDigits(_ number: Int) -> String {
    number < 10 ? "0\(number)" : "\(number)"
}

/// A three-digit, zero-padded number (`7` → `"007"`).
private func threeDigits(_ number: Int) -> String {
    number < 10 ? "00\(number)" : (number < 100 ? "0\(number)" : "\(number)")
}

@Suite struct ColorAlchemySpiresScenarioTests {
    typealias Core = ColorAlchemySpiresExperienceCore

    /// The replay slices: scenario index i belongs to slice i mod `sliceCount`.
    static let sliceCount: Int = 8

    /// The names the manifest must carry, in order.
    static func expectedNames() -> [String] {
        var names: [String] = ScenarioManifest.standardNames + ["full-playthrough", "hero"]
        for row in 1...80 { names.append("acceptance-" + twoDigits(row)) }
        for fault in 1...50 { names.append("fault-" + twoDigits(fault)) }
        return names
    }

    @Test func theConstantsAndThePlanAreTheContracts() throws {
        #expect(ColorAlchemySpiresScenarios.manifestSeed == 0)
        #expect(ColorAlchemySpiresScenarios.idleSteps == 30)
        #expect(ColorAlchemySpiresScenarios.manifestRound == 3)
        #expect(ColorAlchemySpiresScenarios.reentryCycles == 5)
        #expect(ColorAlchemySpiresScenarios.playthroughLevels == [1, 2, 3])
        #expect(ColorAlchemySpiresScenarios.experienceID == scenarioID.rawValue)
        #expect(declaredProbes(ColorAlchemySpiresScenarios.self) == backdropProbes, "two backdrop corners, dark")
        let shared: BackdropFrameProbes = BackdropFrameProbes(.topLeft, .bottomLeft)
        #expect(shared.probes == backdropProbes, "the shared pair (L3)")
        #expect(declaredSolvedCode(ColorAlchemySpiresScenarios.self) == PuzzleCoreParts.solvedCode)
        #expect(PuzzleCoreParts.solvedCode == "level-solved")
        #expect(Core.controls.count == 13)
        #expect(Core.controls.map(\.id) == Core.actionIDs)
        #expect(ArchivedScenarioPlan.acceptanceRows == 80 && ArchivedScenarioPlan.faultCases == 50)
        let standard: [String] = ["launch-first-frame", "input-response", "completion", "rejection", "save-restore",
                                  "reset", "suspend-resume", "teardown-reentry", "cancel-prepare"]
        #expect(ScenarioManifest.standardNames == standard)
        let optionalPlan: ArchivedScenarioPlan? = ColorAlchemySpiresScenarios.plan
        let plan: ArchivedScenarioPlan = try #require(optionalPlan)
        #expect(plan.gameCode == "R03-G05")
        #expect(plan.levelPrefix == "cas")
        #expect(plan.seeds.count == 80)
        #expect(plan.seeds.first == "eb7e55f64d06" && plan.seeds.last == "1388c56a6260", "round3.md S001 and S080")
        #expect(plan.levelID(1) == "cas-001")
        #expect(plan.levelID(1) == Core.firstLevelID)
        let title: String = plan.acceptanceTitle(1)
        let start: String = "R03-G05-S001 Load/reset: archived level 014, seed eb7e55f64d06, config group 1; "
            + "runs on cas-001"
        #expect(title.hasPrefix(start), Comment(rawValue: "title: \(title)"))
    }

    /// Every acceptance row's title comes from the plan: its archived id first, the level it runs on last.
    @Test func everyAcceptanceTitleNamesItsRowAndItsLevel() throws {
        let optionalPlan: ArchivedScenarioPlan? = ColorAlchemySpiresScenarios.plan
        let plan: ArchivedScenarioPlan = try #require(optionalPlan)
        var seen: Set<String> = []
        for row in 1...80 {
            let title: String = plan.acceptanceTitle(row)
            let code: String = "R03-G05-S" + threeDigits(row) + " "
            let level: String = "; runs on " + plan.levelID(ArchivedScenarioPlan.analogLevel(row))
            #expect(title.hasPrefix(code), Comment(rawValue: "row \(row): \(title)"))
            #expect(title.hasSuffix(level), Comment(rawValue: "row \(row): \(title)"))
            #expect(!title.contains("seed ?"), Comment(rawValue: "row \(row) has its archived seed"))
            seen.insert(title)
        }
        #expect(seen.count == 80, "the titles are unique")
    }

    @Test func theManifestHas141UniquelyNamedScenariosInOrder() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        let names: [String] = manifest.scenarios.map(\.name)
        let expected: [String] = Self.expectedNames()
        #expect(expected.count == 141)
        #expect(names.count == 141)
        #expect(Set(names).count == names.count, "the names are unique")
        #expect(names == expected, Comment(rawValue: "names: \(names)"))
        var acceptance: Int = 0
        var faults: Int = 0
        var standard: Int = 0
        let standardSet: Set<String> = Set(ScenarioManifest.standardNames)
        for name in names {
            if name.hasPrefix("acceptance-") { acceptance += 1 }
            if name.hasPrefix("fault-") { faults += 1 }
            if standardSet.contains(name) { standard += 1 }
        }
        #expect(acceptance == 80 && faults == 50 && standard == 9)
    }

    @Test func theManifestIsAValidRoundThreeGame() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        #expect(manifest.experience == scenarioID)
        #expect(manifest.kind == .game && manifest.round == 3)
        let content: ContentRequirement = ContentRequirement(acceptance: 80, faults: 50, levels: 100)
        let problems: [String] = ScenarioManifestValidator.problems(manifest, controls: Core.controls,
                                                                    content: content)
        #expect(problems.isEmpty, Comment(rawValue: "\(problems)"))
        let scenarios: [ScenarioSpec] = ColorAlchemySpiresScenarios.scenarios()
        #expect(scenarios == manifest.scenarios, "manifest(for:) carries scenarios() in order")
        let other: ExperienceID = try #require(ExperienceID(rawValue: "r03-g04.harmonic-archipelago"))
        #expect(ColorAlchemySpiresScenarios.manifest(for: other) == nil)
    }

    @Test func everyActionFitsADeclaredControlAndEveryScenarioStartsAtSeedZero() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        var ranges: [String: [ClosedRange<Double>]] = [:]
        for control in Core.controls { ranges[control.id] = control.ranges }
        #expect(Set(ranges.keys) == Set(Core.actionIDs))
        for spec in manifest.scenarios {
            #expect(spec.seed == ColorAlchemySpiresScenarios.manifestSeed, Comment(rawValue: "\(spec.name) seed"))
            for entry in spec.entries {
                guard let action = entry.action else { continue }
                guard let declared = ranges[action.control] else {
                    Issue.record(Comment(rawValue: "\(spec.name): undeclared control \(action.control)"))
                    continue
                }
                let refused: Bool = entry.result != nil && entry.result != "accepted"
                if refused { continue }
                #expect(action.values.count == declared.count,
                        Comment(rawValue: "\(spec.name) \(action.control): \(action.values.count) values"))
                var index: Int = 0
                while index < action.values.count && index < declared.count {
                    let value: Double = action.values[index]
                    #expect(declared[index].contains(value),
                            Comment(rawValue: "\(spec.name) \(action.control) value \(index): \(value)"))
                    index += 1
                }
            }
        }
    }

    @Test func theScenariosThatMustEndInAnOutcomeOrProbeDeclareIt() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        for spec in manifest.scenarios {
            switch spec.name {
            case "completion", "full-playthrough":
                #expect(spec.expect.outcome == "level-solved", Comment(rawValue: "\(spec.name) outcome"))
                #expect(declaredSolvedCode(ColorAlchemySpiresScenarios.self) == "level-solved")
            case "hero":
                #expect(spec.expect.probes == backdropProbes, "hero probes are backdrop classes")
            case "rejection":
                var actions: Int = 0
                for entry in spec.entries where entry.action != nil {
                    actions += 1
                    #expect(entry.result != nil && entry.result != "accepted", "rejection refuses every action")
                }
                #expect(actions >= 1)
            default:
                break
            }
            let extra: Bool = spec.name == "full-playthrough" || spec.name == "hero"
                || spec.name.hasPrefix("acceptance-") || spec.name.hasPrefix("fault-")
            if extra {
                #expect(spec.expect.initialDigest != nil, Comment(rawValue: "\(spec.name) has an initial digest"))
                #expect(spec.expect.finalDigest != nil, Comment(rawValue: "\(spec.name) has a final digest"))
            }
        }
    }

    /// Replays the scenarios of slice `slice` twice each and compares them with their expectations.
    @Test(arguments: 0..<ColorAlchemySpiresScenarioTests.sliceCount)
    func everyScenarioReplaysTwiceToItsExpectations(slice: Int) async throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        var index: Int = slice
        while index < manifest.scenarios.count {
            let spec: ScenarioSpec = manifest.scenarios[index]
            index += Self.sliceCount
            let first: SpiresScenarioReplay = try await replay(spec)
            let second: SpiresScenarioReplay = try await replay(spec)
            #expect(first == second, Comment(rawValue: "\(spec.name): two replays differ"))
            Self.compare(first, with: spec)
        }
    }

    /// Compares one replay with the scenario's per-entry results and digests, its digests and its outcome.
    static func compare(_ played: SpiresScenarioReplay, with spec: ScenarioSpec) {
        let name: String = spec.name
        if let initial = spec.expect.initialDigest {
            #expect(played.initial == initial, Comment(rawValue: "\(name) initial: \(played.initial)"))
        }
        var actionIndex: Int = 0
        var entryIndex: Int = 0
        for entry in spec.entries {
            if entry.action != nil {
                let expected: String = entry.result ?? "accepted"
                let got: String = actionIndex < played.results.count ? played.results[actionIndex] : "none"
                #expect(got == expected, Comment(rawValue: "\(name) action \(actionIndex + 1): \(got)"))
                actionIndex += 1
            }
            if let digest = entry.digest {
                let got: String = entryIndex < played.entryDigests.count ? played.entryDigests[entryIndex] : "none"
                #expect(got == digest, Comment(rawValue: "\(name) entry \(entryIndex + 1) digest: \(got)"))
            }
            entryIndex += 1
        }
        if let final = spec.expect.finalDigest {
            #expect(played.final == final, Comment(rawValue: "\(name) final: \(played.final)"))
        }
        if let outcome = spec.expect.outcome {
            let got: String = played.outcome ?? "none"
            #expect(got == outcome, Comment(rawValue: "\(name) outcome: \(got)"))
        }
        if spec.expect.resetDigest == true {
            #expect(played.afterReset == played.initial, Comment(rawValue: "\(name) reset: \(played.afterReset)"))
        }
    }

    @Test func theEncodedManifestIsBelowTheLimitAndDecodesToItself() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        let data: Data = manifest.encoded()
        #expect(!data.isEmpty, "every action value is finite")
        #expect(ScenarioManifest.maxBytes <= 4 * 1_024 * 1_024, "the limit is at most 4 MiB")
        #expect(data.count < ScenarioManifest.maxBytes, Comment(rawValue: "\(data.count) bytes"))
        let decoded: ScenarioManifest = try ScenarioManifest(data: data)
        #expect(decoded == manifest)
    }

    /// The JSON form with the control ids, as Harmonic Archipelago writes it. `UPDATE_SCENARIO_MANIFEST=1` rewrites it.
    @Test func theCommittedManifestFileMatches() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        // SceneTests/<this file> → ColorAlchemySpires/scenario-manifest.json
        let file: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("scenario-manifest.json")
        let parsed: Any = try JSONSerialization.jsonObject(with: manifest.encoded())
        var object: [String: Any] = try #require(parsed as? [String: Any])
        object["controls"] = Core.controls.map(\.id)
        let body: Data = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .prettyPrinted])
        let data: Data = body + Data("\n".utf8)
        #expect(data.count < ScenarioManifest.maxBytes, Comment(rawValue: "\(data.count) bytes"))
        if ProcessInfo.processInfo.environment["UPDATE_SCENARIO_MANIFEST"] == "1" { try data.write(to: file) }
        let committed: Data = try Data(contentsOf: file)
        #expect(committed == data, "run with UPDATE_SCENARIO_MANIFEST=1 and commit the file")
        let reread: ScenarioManifest = try ScenarioManifest(data: committed)
        #expect(reread == manifest, "the committed file reads back as the manifest")
    }

    @Test func theSchemaOneExampleRestoresToAFreshOpening() async throws {
        let example: MigrationExample = try #require(Core.schemaOneMigrationExample())
        #expect(example.version == 1)
        let snapshot: ExperienceSnapshot = try ExperienceSnapshot(data: example.snapshot)
        #expect(snapshot.schemaVersion == 1)
        #expect(snapshot.experience == scenarioID)
        #expect(Core.migrations.currentVersion > 1, "schema 1 is an earlier version")
        let fresh: String = try await freshDigest(seed: 0)
        #expect(example.expectedDigest == fresh, Comment(rawValue: "expected: \(example.expectedDigest)"))
        var restoredDigests: [String] = []
        for _ in 0..<2 {
            var engine: ExperienceEngine<Core> = ExperienceEngine<Core>(id: scenarioID)
            try await engine.prepare(seed: snapshot.seed)
            try engine.activate()
            try engine.restore(snapshot)
            restoredDigests.append(try engine.digest().hex)
        }
        #expect(restoredDigests == [fresh, fresh], Comment(rawValue: "restored: \(restoredDigests)"))
        let problems: [String] = await SnapshotMigrationCheck.problems(for: Core.self, id: scenarioID,
                                                                       examples: [example])
        #expect(problems.isEmpty, Comment(rawValue: "\(problems)"))
    }
}
#endif
