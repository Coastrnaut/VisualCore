// BesselFountainScenarioTests — feature R03-G07-10 (T-R03G0710-016, SC-R03G0710-002; contracts/api.md).
// Written before the code it proves (agent F), modelled on GradientLocksmithScenarioTests: the game-independent
// bodies run on `ArchivedScenarioChecks` (VisualCoreTestSupport); only this game's values and its own probe,
// action-id, rejection and iOS compatibility checks are here.
// - The scenario manifest of Bessel Fountain: 141 scenarios with unique names, in order the nine standard
//   scenarios, `full-playthrough`, `hero`, `acceptance-01` … `acceptance-80` and `fault-01` … `fault-50`; a valid
//   round-three game (`ScenarioManifestValidator`, 80 acceptance and 50 fault scenarios), seed 0 everywhere, every
//   action on one of the core's 12 declared controls with values inside the declared ranges unless the entry records
//   a refusal; `manifest(for:)` equal to `scenarios()` and nil for another experience.
// - The archived plan (`BesselFountainScenarios.plan`): game code R03-G07, level prefix bf, 80 seeds; row 1's title
//   (round3.md, R03-G07-S001, archived level 014, seed d27ea3875727); every row's title names its archived id and
//   the level it runs on.
// - The builder's constants (research R3): seed 0, round 3, 30 idle steps, 5 reentry cycles, the playthrough levels
//   1, 2 and 3, the experience id, the backdrop frame probes (two corners, `dark`) and the solved code.
// - `completion` and `full-playthrough` declare `level-solved`; `rejection` refuses every action (the shared
//   declaration check) and carries every refusal bf-001 offers from its opening (research R3a); the cases no
//   all-refused script on bf-001 can reach are left out with their reasons recorded below (`leftOutRejections`).
// - Every iOS compatibility row (rows 12, 24, 36, 48, 60, 72: the witness's steps stably sorted by (slot, dial), or
//   the witness's own order where a sorted step would be refused; clarify answer on legality) declares
//   `level-solved`, its `fountain.step` actions are accepted and it ends on an accepted `play.commit`.
// - Every scenario replayed twice on a fresh engine (seed 0), as the verification runner plays it (`run(steps:)`,
//   `handle(control:values:)`, the digest after each entry), reaches its expected per-entry results and digests, its
//   initial and final digest, its outcome and (where asked) the initial digest after a reset; the two replays
//   agree. The replays run in slices, so every test stays short.
// - The encoded manifest is below `ScenarioManifest.maxBytes` (4 MiB) and decodes to itself; the committed
//   `scenario-manifest.json` equals the regenerated JSON (the manifest plus the control ids, sorted keys, pretty
//   printed, one trailing newline) byte for byte; only `UPDATE_SCENARIO_MANIFEST=1` rewrites it.
// - `schemaOneMigrationExample()` (T-R03G0710-007, `SchemaOneExampling`): a schema-1 snapshot of bf-001 that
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
@testable import BesselFountainCore
@testable import BesselFountainScene

/// The id of the manifest's experience.
private let scenarioID: ExperienceID = ExperienceID(rawValue: "r03-g07.bessel-fountain")!

/// The manifest, built once per test process.
private let builtManifest: ScenarioManifest? = BesselFountainScenarios.manifest(for: scenarioID)

/// The shared scenario checks of this game.
private typealias Checks = ArchivedScenarioChecks<BesselFountainScenarios>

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

@Suite struct BesselFountainScenarioTests {
    typealias Core = BesselFountainExperienceCore

    /// The replay slices: scenario index i belongs to slice i mod `sliceCount`.
    static let sliceCount: Int = 8

    /// The archived condition of the iOS compatibility rows.
    static let iosCompatibility: String = "iOS compatibility"

    /// The refusal results the rejection scenario must carry: every one bf-001 offers from its opening, where every
    /// action is refused and so nothing changes (research R3a).
    static let requiredRejections: [String] = [
        "action.out-of-range", "action.wrong-value-count", "action.rule.r03-g07.not-whole",
        "action.rule.r03-g07.modeLocked", "action.rule.r03-g07.badDirection", "action.rule.r03-g07.nothingToUndo",
        "action.rule.r03-g07.nothingToRedo", "action.rule.r03-g07.locked", "action.rule.r03-g07.no-solution"
    ]

    /// The rejection cases left out for want of a reachable level (research R3a: "left out with the reason recorded
    /// in the scenario test; never invented"). The rejection scenario refuses every action, so it stays on bf-001's
    /// opening: one amplitude slot at level 0 with limit 1 and pump 1 (curriculum entry 0).
    static let leftOutRejections: [String: String] = [
        "action.rule.r03-g07.fixedSlot": "bf-001 has no fixed slot",
        "action.rule.r03-g07.levelLimit": "bf-001 opens at level 0 with limit 1: only an accepted step reaches L",
        "action.rule.r03-g07.pumpOverrun": "bf-001 opens with Σ |level| 0 and pump 1: only an accepted step reaches P"
    ]

    /// Records nothing when `problems` is empty, else one issue listing them.
    private static func expectNone(_ problems: [String], sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(problems.isEmpty, Comment(rawValue: problems.joined(separator: "\n")), sourceLocation: sourceLocation)
    }

    @Test func theConstantsAndThePlanAreTheContracts() throws {
        Self.expectNone(Checks.constants(id: scenarioID, controls: 12, prefix: "bf", firstSeed: "d27ea3875727"))
        let probes: [String: String] = declaredProbes(BesselFountainScenarios.self)
        #expect(probes.count == 2, "two backdrop probes")
        #expect(isDarkBackdropPair(probes), "two backdrop corners, dark: \(probes)")
        #expect(declaredSolvedCode(BesselFountainScenarios.self) == PuzzleCoreParts.solvedCode)
        #expect(Core.controls.map(\.id) == Core.actionIDs)
        #expect(Core.actionIDs.first == "fountain.step")
        #expect(Core.actionIDs.count == 12)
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
        let other: ExperienceID = try #require(ExperienceID(rawValue: "r03-g06.gradient-locksmith"))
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

    /// The rejection scenario carries every refusal bf-001's opening offers; a left-out case is absent and has its
    /// reason, so the record above stays true.
    @Test func theRejectionScenarioCarriesEveryReachableRefusal() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        let spec: ScenarioSpec = try #require(manifest.scenarios.first(where: { $0.name == "rejection" }))
        var results: Set<String> = []
        for entry in spec.entries where entry.action != nil {
            if let result = entry.result { results.insert(result) }
        }
        var problems: [String] = []
        for code in Self.requiredRejections where !results.contains(code) {
            problems.append("rejection lacks \(code)")
        }
        for (code, reason) in Self.leftOutRejections.sorted(by: { $0.key < $1.key }) {
            if results.contains(code) { problems.append("\(code) is carried; drop its left-out reason: \(reason)") }
            if reason.isEmpty { problems.append("\(code) left out without a reason") }
        }
        if results.contains("accepted") { problems.append("rejection accepts an action") }
        Self.expectNone(problems)
    }

    /// The iOS compatibility rows (the witness's steps sorted by (slot, dial), or the witness's own order where a
    /// sorted step would be refused) end solved: every `fountain.step` accepted, the last action an accepted
    /// `play.commit`.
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
            var steps: Int = 0
            var lastControl: String = "none"
            var lastResult: String = "accepted"
            for entry in spec.entries {
                guard let action = entry.action else { continue }
                lastControl = action.control
                lastResult = entry.result ?? "accepted"
                if action.control != "fountain.step" { continue }
                steps += 1
                if let result = entry.result, result != "accepted" {
                    problems.append("\(name) step refused: \(result)")
                }
            }
            if steps < 1 { problems.append("\(name) has no step") }
            if lastControl != "play.commit" { problems.append("\(name) ends on \(lastControl), not play.commit") }
            if lastResult != "accepted" { problems.append("\(name) commit refused: \(lastResult)") }
        }
        #expect(rows == 6, "rows 12, 24, 36, 48, 60 and 72")
        Self.expectNone(problems)
    }

    /// Replays the scenarios of slice `slice` twice each and compares them with their expectations.
    @Test(arguments: 0..<BesselFountainScenarioTests.sliceCount)
    func everyScenarioReplaysTwiceToItsExpectations(slice: Int) async throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        Self.expectNone(await Checks.replays(manifest, id: scenarioID, slice: slice, of: Self.sliceCount))
    }

    @Test func theEncodedManifestIsBelowTheLimitAndDecodesToItself() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        Self.expectNone(Checks.encoding(manifest))
    }

    /// The JSON form with the control ids, as Gradient Locksmith writes it. `UPDATE_SCENARIO_MANIFEST=1` rewrites it.
    @Test func theCommittedManifestFileMatches() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        // SceneTests/<this file> → BesselFountain/scenario-manifest.json
        let file: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("scenario-manifest.json")
        Self.expectNone(Checks.committedFile(manifest, at: file))
    }

    @Test func theSchemaOneExampleRestoresToAFreshOpening() async throws {
        Self.expectNone(await Checks.schemaExample(Core.schemaOneMigrationExample(), id: scenarioID))
    }
}
#endif
