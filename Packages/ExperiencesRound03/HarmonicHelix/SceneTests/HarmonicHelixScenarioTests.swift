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
// R03-G05-10 T-R03G0510-007 (agent L, lift P4): the game-independent bodies run on `ArchivedScenarioChecks`
// (VisualCoreTestSupport), which also check the builder's constants, the archived plan (game code R03-G01, prefix hh,
// row 1's seed 518e0c5841c4), every acceptance title and the declared value ranges of every accepted action; every
// test method name stays, and only this game's values and its own action-id checks remain here.
// Host-run (`swift test`); explicit types, plain loops; no clock.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreTestSupport
@testable import HarmonicHelixCore
@testable import HarmonicHelixScene

/// The id of the manifest's experience.
private let scenarioID: ExperienceID = ExperienceID(rawValue: "r03-g01.harmonic-helix")!

/// The manifest, built once per test process.
private let builtManifest: ScenarioManifest? = HarmonicHelixScenarios.manifest(for: scenarioID)

/// The shared scenario checks of this game.
private typealias Checks = ArchivedScenarioChecks<HarmonicHelixScenarios>

/// What one replay of a scenario shows: the digests, the result of every action and the digest after every entry
/// (the shared `ArchivedScenarioReplay`).
typealias HelixReplay = ArchivedScenarioReplay

@Suite struct HarmonicHelixScenarioTests {
    typealias Core = HarmonicHelixExperienceCore

    /// The replay slices: scenario index i belongs to slice i mod `sliceCount`.
    static let sliceCount: Int = 8

    /// Records nothing when `problems` is empty, else one issue listing them.
    private static func expectNone(_ problems: [String], sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(problems.isEmpty, Comment(rawValue: problems.joined(separator: "\n")), sourceLocation: sourceLocation)
    }

    /// The names the manifest must carry, in order (`ArchivedScenarioChecks.expectedNames()`).
    static func expectedNames() -> [String] {
        Checks.expectedNames()
    }

    @Test func theConstantsAreTheContracts() {
        Self.expectNone(Checks.constants(id: scenarioID, controls: 12, prefix: "hh", firstSeed: "518e0c5841c4"))
        #expect(HarmonicHelixScenarios.acceptanceRows == 80)
        #expect(HarmonicHelixScenarios.faultCases == 50)
        Self.expectNone(Checks.titles())
    }

    @Test func theManifestHas141UniquelyNamedScenariosInOrder() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        #expect(Self.expectedNames().count == 141)
        Self.expectNone(Checks.names(manifest))
    }

    @Test func theManifestIsAValidRoundThreeGame() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        let other: ExperienceID = try #require(ExperienceID(rawValue: "r02-g16.starlit-cartouche"))
        Self.expectNone(Checks.validity(manifest, id: scenarioID, other: other))
    }

    @Test func everyActionNamesADeclaredControlAndEveryScenarioStartsAtSeedZero() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        #expect(Set(Core.controls.map(\.id)) == Set(Core.actionIDs))
        Self.expectNone(Checks.declaredControls(manifest))
    }

    @Test func theScenariosThatMustEndInAnOutcomeOrProbeDeclareIt() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        #expect(HarmonicHelixScenarios.frameProbes == HarmonicHelixFrameProbes.expectations)
        Self.expectNone(Checks.declarations(manifest))
    }

    /// Replays the scenarios of slice `slice` twice each and compares them with their expectations.
    @Test(arguments: 0..<HarmonicHelixScenarioTests.sliceCount)
    func everyScenarioReplaysTwiceToItsExpectations(slice: Int) async throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        Self.expectNone(await Checks.replays(manifest, id: scenarioID, slice: slice, of: Self.sliceCount))
    }

    /// Compares one replay with the scenario's per-entry results and digests, its digests and its outcome
    /// (`ArchivedScenarioChecks.compare`).
    static func compare(_ played: HelixReplay, with spec: ScenarioSpec) {
        expectNone(Checks.compare(played, played, with: spec))
    }

    @Test func theEncodedManifestIsBelowTheLimitAndDecodesToItself() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        Self.expectNone(Checks.encoding(manifest))
    }

    /// The JSON form with the control ids, as round two writes it. `UPDATE_SCENARIO_MANIFEST=1` rewrites it.
    @Test func theCommittedManifestFileMatches() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        // SceneTests/<this file> → HarmonicHelix/scenario-manifest.json
        let file: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("scenario-manifest.json")
        Self.expectNone(Checks.committedFile(manifest, at: file))
    }

    /// The schema-1 snapshot, encoded as a version-1 example whose expected digest is a fresh opening's (as before).
    @Test func theSchemaOneExampleRestoresToAFreshOpening() async throws {
        let snapshot: ExperienceSnapshot = try #require(Core.schemaOneExample())
        let opening: String? = await Checks.freshDigest(id: scenarioID, seed: 0)
        let fresh: String = try #require(opening, "a fresh opening can be digested")
        let example: MigrationExample = MigrationExample(version: 1, snapshot: try snapshot.encoded(),
                                                         expectedDigest: fresh)
        Self.expectNone(await Checks.schemaExample(example, id: scenarioID))
    }
}
#endif
