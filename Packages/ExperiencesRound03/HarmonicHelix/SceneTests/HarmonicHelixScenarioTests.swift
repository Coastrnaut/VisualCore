// HarmonicHelixScenarioTests — feature R03-G01-10 T-R03G0110-004 (agent B) (FR-R03G0110-003, 005; SC-R03G0110-002;
// research R3, R3a, R4; contracts/api.md). Written before the code it proves (T-R03G0110-002, 003).
// - The scenario manifest of Harmonic Helix: 141 scenarios with unique names, in order the nine standard scenarios,
//   `full-playthrough`, `hero`, `acceptance-01` … `acceptance-80` and `fault-01` … `fault-50`; a valid round-three
//   game (`ScenarioManifestValidator`, 80 acceptance and 50 fault scenarios), seed 0 everywhere, every action on one
//   of the core's 12 declared controls; `manifest(for:)` equal to `scenarios()` and nil for another experience.
// - Every scenario replayed twice on a fresh engine (seed 0), as the verification runner plays it (`run(steps:)`,
//   `handle(control:values:)`, the digest after each entry), reaches its expected per-entry results and digests, its
//   initial and final digest, its outcome and (where asked) the initial digest after a reset; the two replays
//   agree. The replays run in slices, so every test stays short.
// - The encoded manifest is below `ScenarioManifest.maxBytes` and decodes to itself; the committed
//   `scenario-manifest.json` equals the regenerated JSON (the manifest plus the control ids, sorted keys, pretty
//   printed, one trailing newline) byte for byte; `UPDATE_SCENARIO_MANIFEST=1` rewrites it.
// - `schemaOneExample()`: a schema-1 snapshot of this experience that restores through the migration chain to the
//   digest of a fresh `prepare(seed: 0)`, and passes the registry's `SnapshotMigrationCheck`.
// Host-run (`swift test`); explicit types, plain loops; no clock.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import Testing
import VisualCoreExperience
@testable import HarmonicHelixCore
@testable import HarmonicHelixScene

/// The id of the manifest's experience.
private let scenarioID: ExperienceID = ExperienceID(rawValue: "r03-g01.harmonic-helix")!

/// The manifest, built once per test process.
private let builtManifest: ScenarioManifest? = HarmonicHelixScenarios.manifest(for: scenarioID)

/// What one replay of a scenario shows: the digests, the result of every action and the digest after every entry.
struct HelixReplay: Equatable {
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
private func replay(_ spec: ScenarioSpec) async throws -> HelixReplay {
    var engine: ExperienceEngine<HarmonicHelixExperienceCore> =
        ExperienceEngine<HarmonicHelixExperienceCore>(id: scenarioID)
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
    return HelixReplay(initial: initial, results: results, entryDigests: entryDigests, final: final,
                       outcome: outcome, afterReset: afterReset)
}

/// The digest of a fresh engine prepared with `seed` and activated.
private func freshDigest(seed: UInt64) async throws -> String {
    var engine: ExperienceEngine<HarmonicHelixExperienceCore> =
        ExperienceEngine<HarmonicHelixExperienceCore>(id: scenarioID)
    try await engine.prepare(seed: seed)
    try engine.activate()
    return try engine.digest().hex
}

/// A two-digit, zero-padded number (`7` → `"07"`).
private func twoDigits(_ number: Int) -> String {
    number < 10 ? "0\(number)" : "\(number)"
}

@Suite struct HarmonicHelixScenarioTests {
    typealias Core = HarmonicHelixExperienceCore

    /// The replay slices: scenario index i belongs to slice i mod `sliceCount`.
    static let sliceCount: Int = 8

    /// The names the manifest must carry, in order.
    static func expectedNames() -> [String] {
        var names: [String] = ScenarioManifest.standardNames + ["full-playthrough", "hero"]
        for row in 1...80 { names.append("acceptance-" + twoDigits(row)) }
        for fault in 1...50 { names.append("fault-" + twoDigits(fault)) }
        return names
    }

    @Test func theConstantsAreTheContracts() {
        #expect(HarmonicHelixScenarios.manifestSeed == 0)
        #expect(HarmonicHelixScenarios.manifestRound == 3)
        #expect(HarmonicHelixScenarios.acceptanceRows == 80)
        #expect(HarmonicHelixScenarios.faultCases == 50)
        #expect(Core.controls.count == 12)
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
        #expect(names.contains("full-playthrough") && names.contains("hero"))
    }

    @Test func theManifestIsAValidRoundThreeGame() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        #expect(manifest.experience == scenarioID)
        #expect(manifest.kind == .game && manifest.round == 3)
        let content: ContentRequirement = ContentRequirement(acceptance: 80, faults: 50, levels: 100)
        let problems: [String] = ScenarioManifestValidator.problems(manifest, controls: Core.controls,
                                                                    content: content)
        #expect(problems.isEmpty, Comment(rawValue: "\(problems)"))
        let scenarios: [ScenarioSpec] = HarmonicHelixScenarios.scenarios()
        #expect(scenarios == manifest.scenarios, "manifest(for:) carries scenarios() in order")
        let other: ExperienceID = try #require(ExperienceID(rawValue: "r02-g16.starlit-cartouche"))
        #expect(HarmonicHelixScenarios.manifest(for: other) == nil)
    }

    @Test func everyActionNamesADeclaredControlAndEveryScenarioStartsAtSeedZero() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        var declared: Set<String> = []
        for control in Core.controls { declared.insert(control.id) }
        #expect(declared == Set(Core.actionIDs))
        for spec in manifest.scenarios {
            #expect(spec.seed == HarmonicHelixScenarios.manifestSeed, Comment(rawValue: "\(spec.name) seed"))
            for entry in spec.entries {
                guard let action = entry.action else { continue }
                #expect(declared.contains(action.control),
                        Comment(rawValue: "\(spec.name): undeclared control \(action.control)"))
            }
        }
    }

    @Test func theScenariosThatMustEndInAnOutcomeOrProbeDeclareIt() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        for spec in manifest.scenarios {
            switch spec.name {
            case "completion", "full-playthrough":
                #expect(spec.expect.outcome == Core.solvedCode, Comment(rawValue: "\(spec.name) outcome"))
            case "hero":
                #expect(spec.expect.probes == HarmonicHelixFrameProbes.expectations, "hero probes are backdrop classes")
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
    @Test(arguments: 0..<HarmonicHelixScenarioTests.sliceCount)
    func everyScenarioReplaysTwiceToItsExpectations(slice: Int) async throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        var index: Int = slice
        while index < manifest.scenarios.count {
            let spec: ScenarioSpec = manifest.scenarios[index]
            index += Self.sliceCount
            let first: HelixReplay = try await replay(spec)
            let second: HelixReplay = try await replay(spec)
            #expect(first == second, Comment(rawValue: "\(spec.name): two replays differ"))
            Self.compare(first, with: spec)
        }
    }

    /// Compares one replay with the scenario's per-entry results and digests, its digests and its outcome.
    static func compare(_ played: HelixReplay, with spec: ScenarioSpec) {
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
        #expect(data.count < ScenarioManifest.maxBytes, Comment(rawValue: "\(data.count) bytes"))
        let decoded: ScenarioManifest = try ScenarioManifest(data: data)
        #expect(decoded == manifest)
    }

    /// The JSON form with the control ids, as round two writes it. `UPDATE_SCENARIO_MANIFEST=1` rewrites it.
    @Test func theCommittedManifestFileMatches() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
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
        let snapshot: ExperienceSnapshot = try #require(Core.schemaOneExample())
        #expect(snapshot.schemaVersion == 1)
        #expect(snapshot.experience == scenarioID)
        #expect(Core.migrations.currentVersion > 1, "schema 1 is an earlier version")
        let fresh: String = try await freshDigest(seed: 0)
        var restoredDigests: [String] = []
        for _ in 0..<2 {
            var engine: ExperienceEngine<Core> = ExperienceEngine<Core>(id: scenarioID)
            try await engine.prepare(seed: snapshot.seed)
            try engine.activate()
            try engine.restore(snapshot)
            restoredDigests.append(try engine.digest().hex)
        }
        #expect(restoredDigests == [fresh, fresh], Comment(rawValue: "restored: \(restoredDigests)"))
        let example: MigrationExample = MigrationExample(version: 1, snapshot: try snapshot.encoded(),
                                                         expectedDigest: fresh)
        let problems: [String] = await SnapshotMigrationCheck.problems(for: Core.self, id: scenarioID,
                                                                       examples: [example])
        #expect(problems.isEmpty, Comment(rawValue: "\(problems)"))
    }
}
#endif
