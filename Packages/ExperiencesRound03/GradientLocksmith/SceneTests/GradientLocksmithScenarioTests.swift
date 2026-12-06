// GradientLocksmithScenarioTests — feature R03-G06-10 (T-R03G0610-018, SC-R03G0610-002; contracts/api.md).
// Written before the code it proves (agent F), modelled on PrismSymphonyScenarioTests and
// HarmonicArchipelagoScenarioTests: the game-independent bodies run on `ArchivedScenarioChecks`
// (VisualCoreTestSupport); only this game's values and its own probe, action-id and iOS compatibility checks are here.
// - The scenario manifest of Gradient Locksmith: 141 scenarios with unique names, in order the nine standard
//   scenarios, `full-playthrough`, `hero`, `acceptance-01` … `acceptance-80` and `fault-01` … `fault-50`; a valid
//   round-three game (`ScenarioManifestValidator`, 80 acceptance and 50 fault scenarios), seed 0 everywhere, every
//   action on one of the core's 12 declared controls with values inside the declared ranges unless the entry records
//   a refusal; `manifest(for:)` equal to `scenarios()` and nil for another experience.
// - The archived plan (`GradientLocksmithScenarios.plan`): game code R03-G06, level prefix gl, 80 seeds; row 1's
//   title (round3.md, R03-G06-S001, archived level 014, seed bf4e66fd5dbc); every row's title names its archived id
//   and the level it runs on.
// - The builder's constants (data-model.md): seed 0, round 3, 30 idle steps, 5 reentry cycles, the playthrough
//   levels 1, 2 and 3, the experience id, the backdrop frame probes (two corners, `dark`) and the solved code.
// - `completion` and `full-playthrough` declare `level-solved`; `rejection` refuses every action (the shared
//   declaration check); every iOS compatibility row (rows 12, 24, 36, 48, 60, 72: the witness's turns sorted by
//   wheel, spec clarification Q) declares `level-solved`, and its actions are accepted turns.
// - Every scenario replayed twice on a fresh engine (seed 0), as the verification runner plays it (`run(steps:)`,
//   `handle(control:values:)`, the digest after each entry), reaches its expected per-entry results and digests, its
//   initial and final digest, its outcome and (where asked) the initial digest after a reset; the two replays
//   agree. The replays run in slices, so every test stays short.
// - The encoded manifest is below `ScenarioManifest.maxBytes` (4 MiB) and decodes to itself; the committed
//   `scenario-manifest.json` equals the regenerated JSON (the manifest plus the control ids, sorted keys, pretty
//   printed, one trailing newline) byte for byte; only `UPDATE_SCENARIO_MANIFEST=1` rewrites it.
// - `schemaOneMigrationExample()` (T-R03G0610-009, `SchemaOneExampling`): a schema-1 snapshot of gl-001 that
//   restores through the migration chain to the digest of a fresh `prepare(seed: 0)`, and passes the registry's
//   `SnapshotMigrationCheck`.
// The frame probes and the solved code are read through the `ArchivedScenarioGame` requirements (a generic accessor),
// so the test holds whatever `BackdropFrameProbes` value the scenario file keeps next to them.
// Host-run (`swift test`); explicit types, plain loops; no clock.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreTestSupport
@testable import GradientLocksmithCore
@testable import GradientLocksmithScene

/// The id of the manifest's experience.
private let scenarioID: ExperienceID = ExperienceID(rawValue: "r03-g06.gradient-locksmith")!

/// The manifest, built once per test process.
private let builtManifest: ScenarioManifest? = GradientLocksmithScenarios.manifest(for: scenarioID)

/// The shared scenario checks of this game.
private typealias Checks = ArchivedScenarioChecks<GradientLocksmithScenarios>

/// The frame probes of `game` as its `ArchivedScenarioGame` requirement declares them: probe name → colour class.
private func declaredProbes<Game: ArchivedScenarioGame>(_ game: Game.Type) -> [String: String] {
    Game.frameProbes
}

/// The solved outcome code of `game` as its `ArchivedScenarioGame` requirement declares it.
private func declaredSolvedCode<Game: ArchivedScenarioGame>(_ game: Game.Type) -> String {
    Game.solvedCode
}

/// Whether `probes` is the probe set of a pair of distinct backdrop corners, both `dark` (`BackdropFrameProbes`).
private func isDarkBackdropPair(_ probes: [String: String]) -> Bool {
    let corners: [BackdropFrameProbes.Corner] = BackdropFrameProbes.Corner.allCases
    for first in corners {
        for second in corners where second != first {
            let pair: BackdropFrameProbes = BackdropFrameProbes(first, second, colorClass: .dark)
            if pair.probes == probes { return true }
        }
    }
    return false
}

@Suite struct GradientLocksmithScenarioTests {
    typealias Core = GradientLocksmithExperienceCore

    /// The replay slices: scenario index i belongs to slice i mod `sliceCount`.
    static let sliceCount: Int = 8

    /// The archived condition of the iOS compatibility rows.
    static let iosCompatibility: String = "iOS compatibility"

    /// Records nothing when `problems` is empty, else one issue listing them.
    private static func expectNone(_ problems: [String], sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(problems.isEmpty, Comment(rawValue: problems.joined(separator: "\n")), sourceLocation: sourceLocation)
    }

    @Test func theConstantsAndThePlanAreTheContracts() throws {
        Self.expectNone(Checks.constants(id: scenarioID, controls: 12, prefix: "gl", firstSeed: "bf4e66fd5dbc"))
        let probes: [String: String] = declaredProbes(GradientLocksmithScenarios.self)
        #expect(probes.count == 2, "two backdrop probes")
        #expect(isDarkBackdropPair(probes), "two backdrop corners, dark: \(probes)")
        #expect(declaredSolvedCode(GradientLocksmithScenarios.self) == PuzzleCoreParts.solvedCode)
        #expect(Core.controls.map(\.id) == Core.actionIDs)
        #expect(Core.actionIDs.first == "lock.turn")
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
        #expect(manifest.scenarios.count == 141)
        Self.expectNone(Checks.names(manifest))
    }

    @Test func theManifestIsAValidRoundThreeGame() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        let other: ExperienceID = try #require(ExperienceID(rawValue: "r03-g05.color-alchemy-spires"))
        Self.expectNone(Checks.validity(manifest, id: scenarioID, other: other))
    }

    @Test func everyActionFitsADeclaredControlAndEveryScenarioStartsAtSeedZero() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        #expect(Set(Core.controls.map(\.id)) == Set(Core.actionIDs))
        Self.expectNone(Checks.declaredControls(manifest))
    }

    @Test func theScenariosThatMustEndInAnOutcomeOrProbeDeclareIt() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        #expect(PuzzleCoreParts.solvedCode == "level-solved")
        Self.expectNone(Checks.declarations(manifest))
    }

    /// The iOS compatibility rows (the witness's turns sorted by wheel) end solved, every action an accepted
    /// `lock.turn`: the turns commute, so the sorted list reaches the target within the witness's budget.
    @Test func theIOSCompatibilityRowsEndSolved() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        var problems: [String] = []
        var rows: Int = 0
        for row in 1...ArchivedScenarioPlan.acceptanceRows {
            if ArchivedScenarioPlan.condition(row) != Self.iosCompatibility { continue }
            rows += 1
            let name: String = ArchivedScenarioPlan.acceptanceName(row)
            guard let spec = manifest.scenarios.first(where: { $0.name == name }) else {
                problems.append("\(name) missing")
                continue
            }
            let outcome: String = spec.expect.outcome ?? "none"
            if outcome != "level-solved" { problems.append("\(name) outcome \(outcome)") }
            var turns: Int = 0
            for entry in spec.entries {
                guard let action = entry.action, action.control == "lock.turn" else { continue }
                turns += 1
                if let result = entry.result, result != "accepted" {
                    problems.append("\(name) turn refused: \(result)")
                }
            }
            if turns < 1 { problems.append("\(name) has no turn") }
        }
        #expect(rows == 6, "rows 12, 24, 36, 48, 60 and 72")
        Self.expectNone(problems)
    }

    /// Replays the scenarios of slice `slice` twice each and compares them with their expectations.
    @Test(arguments: 0..<GradientLocksmithScenarioTests.sliceCount)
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
        // SceneTests/<this file> → GradientLocksmith/scenario-manifest.json
        let file: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("scenario-manifest.json")
        Self.expectNone(Checks.committedFile(manifest, at: file))
    }

    @Test func theSchemaOneExampleRestoresToAFreshOpening() async throws {
        Self.expectNone(await Checks.schemaExample(Core.schemaOneMigrationExample(), id: scenarioID))
    }
}
#endif
