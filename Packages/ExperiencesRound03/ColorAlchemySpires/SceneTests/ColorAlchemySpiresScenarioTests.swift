// ColorAlchemySpiresScenarioTests — feature R03-G05-10 (T-R03G0510-018, SC-R03G0510-002; contracts/api.md).
// Written before the code it proves (agent F), modelled on HarmonicArchipelagoScenarioTests (R03-G04-10). R03-G06-10
// (T-R03G0610-007, cleanup of research R2): the game-independent bodies run on `ArchivedScenarioChecks`
// (VisualCoreTestSupport), as Prism Symphony's do; every test method name stays, and only this game's values and its
// own probe, input-gap, solved-code and action-id checks remain here.
// - The scenario manifest of Color Alchemy Spires: 141 scenarios with unique names, in order the nine standard
//   scenarios, `full-playthrough`, `hero`, `acceptance-01` … `acceptance-80` and `fault-01` … `fault-50` (the order of
//   the shared `ArchivedScenarioBuilder`); a valid round-three game (`ScenarioManifestValidator`, 80 acceptance and
//   50 fault scenarios), seed 0 everywhere, every action on one of the core's 13 declared controls with values inside
//   the declared ranges unless the entry records a refusal; `manifest(for:)` equal to `scenarios()` and nil for
//   another experience.
// - The archived plan: game code R03-G05, level prefix cas, 80 seeds; row 1's title (round3.md, R03-G05-S001, seed
//   eb7e55f64d06); every row's title names its archived id and the level it runs on (research.md R3).
// - The builder's constants (data-model.md): seed 0, round 3, 30 idle steps, an input gap of 10, 5 reentry cycles,
//   the playthrough levels 1, 2 and 3, the experience id, the backdrop frame probes and the solved code
//   "level-solved".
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
// The frame probes and the solved code are read through the `ArchivedScenarioGame` requirements (the shared checks are
// generic over the game), so the test holds whatever extra members the scenario file declares next to them.
// Host-run (`swift test`); explicit types, plain loops; no clock.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreTestSupport
@testable import ColorAlchemySpiresCore
@testable import ColorAlchemySpiresScene

/// The id of the manifest's experience.
private let scenarioID: ExperienceID = ExperienceID(rawValue: "r03-g05.color-alchemy-spires")!

/// The manifest, built once per test process.
private let builtManifest: ScenarioManifest? = ColorAlchemySpiresScenarios.manifest(for: scenarioID)

/// The shared scenario checks of this game.
private typealias Checks = ArchivedScenarioChecks<ColorAlchemySpiresScenarios>

/// The probes `hero` and the Graphics rows expect: the two backdrop corners, both `dark` (data-model.md).
private let backdropProbes: [String: String] = [
    "backdrop-top-left": FrameColorClass.dark.rawValue,
    "backdrop-bottom-left": FrameColorClass.dark.rawValue,
]

@Suite struct ColorAlchemySpiresScenarioTests {
    typealias Core = ColorAlchemySpiresExperienceCore

    /// The replay slices: scenario index i belongs to slice i mod `sliceCount`.
    static let sliceCount: Int = 8

    /// Records nothing when `problems` is empty, else one issue listing them.
    private static func expectNone(_ problems: [String], sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(problems.isEmpty, Comment(rawValue: problems.joined(separator: "\n")), sourceLocation: sourceLocation)
    }

    @Test func theConstantsAndThePlanAreTheContracts() throws {
        Self.expectNone(Checks.constants(id: scenarioID, controls: 13, prefix: "cas", firstSeed: "eb7e55f64d06"))
        #expect(ColorAlchemySpiresScenarios.inputGap == 10)
        #expect(ColorAlchemySpiresScenarios.frameProbes == backdropProbes, "two backdrop corners, dark")
        let shared: BackdropFrameProbes = BackdropFrameProbes(.topLeft, .bottomLeft)
        #expect(shared.probes == backdropProbes, "the shared pair (L3)")
        #expect(ColorAlchemySpiresScenarios.solvedCode == PuzzleCoreParts.solvedCode)
        #expect(Core.controls.map(\.id) == Core.actionIDs)
        #expect(Core.firstLevelID == "cas-001")
        #expect(ArchivedScenarioPlan.acceptanceRows == 80 && ArchivedScenarioPlan.faultCases == 50)
        let standard: [String] = ["launch-first-frame", "input-response", "completion", "rejection", "save-restore",
                                  "reset", "suspend-resume", "teardown-reentry", "cancel-prepare"]
        #expect(ScenarioManifest.standardNames == standard)
        let optionalPlan: ArchivedScenarioPlan? = ColorAlchemySpiresScenarios.plan
        let plan: ArchivedScenarioPlan = try #require(optionalPlan)
        #expect(plan.seeds.last == "1388c56a6260", "round3.md S080")
    }

    /// Every acceptance row's title comes from the plan: its archived id first, the level it runs on last.
    @Test func everyAcceptanceTitleNamesItsRowAndItsLevel() throws {
        Self.expectNone(Checks.titles())
    }

    @Test func theManifestHas141UniquelyNamedScenariosInOrder() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        Self.expectNone(Checks.names(manifest))
    }

    @Test func theManifestIsAValidRoundThreeGame() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        let other: ExperienceID = try #require(ExperienceID(rawValue: "r03-g04.harmonic-archipelago"))
        Self.expectNone(Checks.validity(manifest, id: scenarioID, other: other))
    }

    @Test func everyActionFitsADeclaredControlAndEveryScenarioStartsAtSeedZero() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        #expect(Set(Core.controls.map(\.id)) == Set(Core.actionIDs))
        Self.expectNone(Checks.declaredControls(manifest))
    }

    @Test func theScenariosThatMustEndInAnOutcomeOrProbeDeclareIt() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        #expect(ColorAlchemySpiresScenarios.solvedCode == "level-solved")
        #expect(ColorAlchemySpiresScenarios.frameProbes == backdropProbes, "hero probes are backdrop classes")
        Self.expectNone(Checks.declarations(manifest))
    }

    /// Replays the scenarios of slice `slice` twice each and compares them with their expectations.
    @Test(arguments: 0..<ColorAlchemySpiresScenarioTests.sliceCount)
    func everyScenarioReplaysTwiceToItsExpectations(slice: Int) async throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        Self.expectNone(await Checks.replays(manifest, id: scenarioID, slice: slice, of: Self.sliceCount))
    }

    @Test func theEncodedManifestIsBelowTheLimitAndDecodesToItself() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        Self.expectNone(Checks.encoding(manifest))
    }

    /// The JSON form with the control ids, as Harmonic Archipelago writes it. `UPDATE_SCENARIO_MANIFEST=1` rewrites it.
    @Test func theCommittedManifestFileMatches() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        // SceneTests/<this file> → ColorAlchemySpires/scenario-manifest.json
        let file: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("scenario-manifest.json")
        Self.expectNone(Checks.committedFile(manifest, at: file))
    }

    @Test func theSchemaOneExampleRestoresToAFreshOpening() async throws {
        Self.expectNone(await Checks.schemaExample(Core.schemaOneMigrationExample(), id: scenarioID))
    }
}
#endif
