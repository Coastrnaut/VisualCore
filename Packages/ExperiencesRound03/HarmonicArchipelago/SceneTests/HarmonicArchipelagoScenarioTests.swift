// HarmonicArchipelagoScenarioTests — feature R03-G04-10 (T-R03G0410-018, SC-R03G0410-002; contracts/api.md).
// Written before the code it proves (agent J), modelled on PrismSymphonyScenarioTests (R03-G03-10). R03-G05-10
// (T-R03G0510-003, lift P4): the game-independent bodies run on `ArchivedScenarioChecks` (VisualCoreTestSupport);
// every test method name stays, and only this game's values and its own probe and action-id checks remain here.
// - The scenario manifest of Harmonic Archipelago: 141 scenarios with unique names, in order the nine standard
//   scenarios, `full-playthrough`, `hero`, `acceptance-01` … `acceptance-80` and `fault-01` … `fault-50`; a valid
//   round-three game (`ScenarioManifestValidator`, 80 acceptance and 50 fault scenarios), seed 0 everywhere, every
//   action on one of the core's 15 declared controls with values inside the declared ranges unless the entry records
//   a refusal; `manifest(for:)` equal to `scenarios()` and nil for another experience.
// - The archived plan: game code R03-G04, level prefix ha, 80 seeds; row 1's title (round3.md, R03-G04-S001, seed
//   dc78e5ea641b); every row's title names its archived id and the level it runs on (research.md R3).
// - The builder's constants (data-model.md): seed 0, round 3, 30 idle steps, 5 reentry cycles, the playthrough
//   levels 1, 2 and 3, the experience id, the frame probes and the solved code.
// - Every scenario replayed twice on a fresh engine (seed 0), as the verification runner plays it (`run(steps:)`,
//   `handle(control:values:)`, the digest after each entry), reaches its expected per-entry results and digests, its
//   initial and final digest, its outcome and (where asked) the initial digest after a reset; the two replays
//   agree. The replays run in slices, so every test stays short.
// - The encoded manifest is below `ScenarioManifest.maxBytes` (4 MiB) and decodes to itself; the committed
//   `scenario-manifest.json` equals the regenerated JSON (the manifest plus the control ids, sorted keys, pretty
//   printed, one trailing newline) byte for byte; only `UPDATE_SCENARIO_MANIFEST=1` rewrites it.
// - `schemaOneMigrationExample()` (research.md R4): a schema-1 snapshot of this experience that restores through the
//   migration chain to the digest of a fresh `prepare(seed: 0)`, and passes the registry's `SnapshotMigrationCheck`.
// Host-run (`swift test`); explicit types, plain loops; no clock.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreTestSupport
@testable import HarmonicArchipelagoCore
@testable import HarmonicArchipelagoScene

/// The id of the manifest's experience.
private let scenarioID: ExperienceID = ExperienceID(rawValue: "r03-g04.harmonic-archipelago")!

/// The manifest, built once per test process.
private let builtManifest: ScenarioManifest? = HarmonicArchipelagoScenarios.manifest(for: scenarioID)

/// The shared scenario checks of this game.
private typealias Checks = ArchivedScenarioChecks<HarmonicArchipelagoScenarios>

@Suite struct HarmonicArchipelagoScenarioTests {
    typealias Core = HarmonicArchipelagoExperienceCore

    /// The replay slices: scenario index i belongs to slice i mod `sliceCount`.
    static let sliceCount: Int = 8

    /// Records nothing when `problems` is empty, else one issue listing them.
    private static func expectNone(_ problems: [String], sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(problems.isEmpty, Comment(rawValue: problems.joined(separator: "\n")), sourceLocation: sourceLocation)
    }

    @Test func theConstantsAndThePlanAreTheContracts() throws {
        Self.expectNone(Checks.constants(id: scenarioID, controls: 15, prefix: "ha", firstSeed: "dc78e5ea641b"))
        #expect(HarmonicArchipelagoScenarios.frameProbes == HarmonicArchipelagoFrameProbes.probes)
        #expect(HarmonicArchipelagoScenarios.solvedCode == Core.solvedCode)
        let dark: String = FrameColorClass.dark.rawValue
        let corners: [String: String] = ["backdrop-top-left": dark, "backdrop-bottom-left": dark]
        #expect(HarmonicArchipelagoFrameProbes.probes == corners, "two backdrop corners, dark")
        #expect(Core.controls.map(\.id) == Core.actionIDs)
        #expect(ArchivedScenarioPlan.acceptanceRows == 80 && ArchivedScenarioPlan.faultCases == 50)
        let standard: [String] = ["launch-first-frame", "input-response", "completion", "rejection", "save-restore",
                                  "reset", "suspend-resume", "teardown-reentry", "cancel-prepare"]
        #expect(ScenarioManifest.standardNames == standard)
    }

    /// Every acceptance row's title comes from the plan: its archived id first, the level it runs on last.
    @Test func everyAcceptanceTitleNamesItsRowAndItsLevel() {
        Self.expectNone(Checks.titles())
    }

    @Test func theManifestHas141UniquelyNamedScenariosInOrder() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        Self.expectNone(Checks.names(manifest))
    }

    @Test func theManifestIsAValidRoundThreeGame() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        let other: ExperienceID = try #require(ExperienceID(rawValue: "r03-g03.prism-symphony"))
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
        Self.expectNone(Checks.declarations(manifest))
    }

    /// Replays the scenarios of slice `slice` twice each and compares them with their expectations.
    @Test(arguments: 0..<HarmonicArchipelagoScenarioTests.sliceCount)
    func everyScenarioReplaysTwiceToItsExpectations(slice: Int) async throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        Self.expectNone(await Checks.replays(manifest, id: scenarioID, slice: slice, of: Self.sliceCount))
    }

    @Test func theEncodedManifestIsBelowTheLimitAndDecodesToItself() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        Self.expectNone(Checks.encoding(manifest))
    }

    /// The JSON form with the control ids, as Prism Symphony writes it. `UPDATE_SCENARIO_MANIFEST=1` rewrites it.
    @Test func theCommittedManifestFileMatches() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        // SceneTests/<this file> → HarmonicArchipelago/scenario-manifest.json
        let file: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("scenario-manifest.json")
        Self.expectNone(Checks.committedFile(manifest, at: file))
    }

    @Test func theSchemaOneExampleRestoresToAFreshOpening() async throws {
        Self.expectNone(await Checks.schemaExample(Core.schemaOneMigrationExample(), id: scenarioID))
    }
}
#endif
