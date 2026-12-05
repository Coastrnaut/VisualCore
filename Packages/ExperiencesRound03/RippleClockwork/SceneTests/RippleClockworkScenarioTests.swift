// RippleClockworkScenarioTests — feature R03-G02-10 T-R03G0210-017 (agent F) (SC-R03G0210-002; contracts/api.md).
// Written before the code it proves, modelled on HarmonicHelixScenarioTests (R03-G01-10). R03-G05-10
// (T-R03G0510-007, lift P4): the game-independent bodies run on `ArchivedScenarioChecks` (VisualCoreTestSupport);
// every test method name stays, and only this game's values and its own count, plan and action-id checks remain here.
// - The scenario manifest of Ripple Clockwork: 141 scenarios with unique names, in order the nine standard scenarios,
//   `full-playthrough`, `hero`, `acceptance-01` … `acceptance-80` and `fault-01` … `fault-50`; a valid round-three
//   game (`ScenarioManifestValidator`, 80 acceptance and 50 fault scenarios), seed 0 everywhere, every action on one
//   of the core's 14 declared controls with values inside the declared ranges unless the entry records a refusal;
//   `manifest(for:)` equal to `scenarios()` and nil for another experience.
// - The archived plan: game code R03-G02, level prefix rc, 80 seeds; row 1's title (seed 947dca9d340a); the
//   builder's constants (seed 0, round 3, 30 idle steps, 5 reentry cycles, playthrough levels 1, 2 and 3, the
//   experience id and the solved code).
// - Every scenario replayed twice on a fresh engine (seed 0), as the verification runner plays it (`run(steps:)`,
//   `handle(control:values:)`, the digest after each entry), reaches its expected per-entry results and digests, its
//   initial and final digest, its outcome and (where asked) the initial digest after a reset; the two replays
//   agree. The replays run in slices, so every test stays short.
// - The encoded manifest is below `ScenarioManifest.maxBytes` and decodes to itself; the committed
//   `scenario-manifest.json` equals the regenerated JSON (the manifest plus the control ids, sorted keys, pretty
//   printed, one trailing newline) byte for byte; `UPDATE_SCENARIO_MANIFEST=1` rewrites it.
// - `schemaOneMigrationExample()`: a schema-1 snapshot of this experience that restores through the migration chain
//   to the digest of a fresh `prepare(seed: 0)`, and passes the registry's `SnapshotMigrationCheck`.
// Host-run (`swift test`); explicit types, plain loops; no clock.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreTestSupport
@testable import RippleClockworkCore
@testable import RippleClockworkScene

/// The id of the manifest's experience.
private let scenarioID: ExperienceID = ExperienceID(rawValue: "r03-g02.ripple-clockwork")!

/// The manifest, built once per test process.
private let builtManifest: ScenarioManifest? = RippleClockworkScenarios.manifest(for: scenarioID)

/// The shared scenario checks of this game.
private typealias Checks = ArchivedScenarioChecks<RippleClockworkScenarios>

@Suite struct RippleClockworkScenarioTests {
    typealias Core = RippleClockworkExperienceCore

    /// The replay slices: scenario index i belongs to slice i mod `sliceCount`.
    static let sliceCount: Int = 8

    /// The names the manifest must carry, in order (`ArchivedScenarioChecks.expectedNames()`).
    static func expectedNames() -> [String] {
        Checks.expectedNames()
    }

    /// Records nothing when `problems` is empty, else one issue listing them.
    private static func expectNone(_ problems: [String], sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(problems.isEmpty, Comment(rawValue: problems.joined(separator: "\n")), sourceLocation: sourceLocation)
    }

    @Test func theConstantsAndThePlanAreTheContracts() throws {
        Self.expectNone(Checks.constants(id: scenarioID, controls: 14, prefix: "rc", firstSeed: "947dca9d340a"))
        #expect(ArchivedScenarioPlan.acceptanceRows == 80 && ArchivedScenarioPlan.faultCases == 50)
        let standard: [String] = ["launch-first-frame", "input-response", "completion", "rejection", "save-restore",
                                  "reset", "suspend-resume", "teardown-reentry", "cancel-prepare"]
        #expect(ScenarioManifest.standardNames == standard)
    }

    @Test func theManifestHas141UniquelyNamedScenariosInOrder() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        #expect(Self.expectedNames().count == 141)
        Self.expectNone(Checks.names(manifest))
    }

    @Test func theManifestIsAValidRoundThreeGame() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        let other: ExperienceID = try #require(ExperienceID(rawValue: "r03-g01.harmonic-helix"))
        Self.expectNone(Checks.validity(manifest, id: scenarioID, other: other))
    }

    @Test func everyActionFitsADeclaredControlAndEveryScenarioStartsAtSeedZero() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        #expect(Set(Core.controls.map(\.id)) == Set(Core.actionIDs))
        Self.expectNone(Checks.declaredControls(manifest))
    }

    @Test func theScenariosThatMustEndInAnOutcomeOrProbeDeclareIt() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        #expect(Core.solvedCode == "level-solved")
        #expect(RippleClockworkScenarios.frameProbes == RippleClockworkFrameProbes.probes,
                "hero probes are backdrop classes")
        Self.expectNone(Checks.declarations(manifest))
    }

    /// Replays the scenarios of slice `slice` twice each and compares them with their expectations.
    @Test(arguments: 0..<RippleClockworkScenarioTests.sliceCount)
    func everyScenarioReplaysTwiceToItsExpectations(slice: Int) async throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        Self.expectNone(await Checks.replays(manifest, id: scenarioID, slice: slice, of: Self.sliceCount))
    }

    @Test func theEncodedManifestIsBelowTheLimitAndDecodesToItself() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        Self.expectNone(Checks.encoding(manifest))
    }

    /// The JSON form with the control ids, as Helix writes it. `UPDATE_SCENARIO_MANIFEST=1` rewrites it.
    @Test func theCommittedManifestFileMatches() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        // SceneTests/<this file> → RippleClockwork/scenario-manifest.json
        let file: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("scenario-manifest.json")
        Self.expectNone(Checks.committedFile(manifest, at: file))
    }

    @Test func theSchemaOneExampleRestoresToAFreshOpening() async throws {
        Self.expectNone(await Checks.schemaExample(Core.schemaOneMigrationExample(), id: scenarioID))
    }
}
#endif
