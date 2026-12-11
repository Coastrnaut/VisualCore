// PhasePrismScenarioTests — feature R03-G08-10 (T-R03G0810-029, SC-R03G0810-002; FR-R03G0810-005; contracts/api.md;
// research R3, R3a; spec Clarifications Q2, Q3).
// Written before the code it proves (agent F), modelled on BesselFountainScenarioTests: the game-independent bodies
// run on `ArchivedScenarioChecks` (VisualCoreTestSupport), the iOS compatibility rows through C1
// `compatibilityRows` and the rejection coverage through C2 `rejectionCarries`; only this game's values and its own
// Failure-analog and injection checks are here.
// - The scenario manifest of Phase Prism: 141 scenarios with unique names, in order the nine standard scenarios,
//   `full-playthrough`, `hero`, `acceptance-01` … `acceptance-80` and `fault-01` … `fault-50`; a valid round-three
//   game (`ScenarioManifestValidator`, 80 acceptance and 50 fault scenarios), seed 0 everywhere, every action on one
//   of the core's 13 declared controls with values inside the declared ranges unless the entry records a refusal;
//   `manifest(for:)` equal to `scenarios()` and nil for another experience.
// - The archived plan (`PhasePrismScenarios.plan`): game code R03-G08, level prefix pp, 80 seeds; row 1's title
//   (round3.md, R03-G08-S001, archived level 014, seed cdcea0fe072b); every row's title names its archived id and
//   the level it runs on.
// - The builder's constants (research R3): seed 0, round 3, 30 idle steps, 5 reentry cycles, the playthrough levels
//   1, 2 and 3, the experience id, the backdrop frame probes (two corners, `dark`) and the solved code.
// - `completion` and `full-playthrough` declare `level-solved`; `rejection` refuses every action (the shared
//   declaration check) and carries every refusal pp-001 offers from its opening (research R3a, C2); the cases no
//   all-refused script on pp-001 can reach are left out with their reasons recorded below (`leftOutRejections`).
// - Every iOS compatibility row (rows 12, 24, 36, 48, 60, 72: the witness's moves stably sorted by (dial kind,
//   index), harmonic before phase, through `orderedIfLegal`, else the witness's own order) declares `level-solved`,
//   its `prism.phase` and `prism.harmonic` actions are accepted and it ends on an accepted `play.commit` (C1, noun
//   "move", `commitLast` true).
// - Every Failure row (rows 3, 15, 27, 39, 51, 63, 75; Clarifications Q2) ends open: no outcome (never
//   `level-failed`), an accepted `play.commit`, and the last action a dial move refused `r03-g08.budgetExhausted`;
//   on pp-001 (row 51) that move is `prism.phase [0, −1]` (f solves pp-001, so the pair is (f⁻¹, f)).
// - The injections of the four injecting fault kinds (research R3a) are refused with their codes: zero tick
//   `prism.phase [c, 2]` out of range; NaN payload `prism.phase [c, 0.5]` `r03-g08.not-whole`; negative parameter
//   `prism.phase [−1, 1]` out of range; excess object index `prism.phase [24, 1]` out of range, `prism.phase [n, 1]`
//   `r03-g08.unknownControl` and `prism.harmonic [m, 1]` `r03-g08.unknownControl` (out of range when m = 3).
// - Every scenario replayed twice on a fresh engine (seed 0), as the verification runner plays it, reaches its
//   expected per-entry results and digests, its initial and final digest, its outcome and (where asked) the initial
//   digest after a reset; the two replays agree. The replays run in slices, so every test stays short.
// - The encoded manifest is below `ScenarioManifest.maxBytes` (4 MiB) and decodes to itself; the committed
//   `scenario-manifest.json` equals the regenerated JSON byte for byte; only `UPDATE_SCENARIO_MANIFEST=1` rewrites
//   it.
// - `schemaOneMigrationExample()` (`SchemaOneExampling`, Clarifications Q3): a schema-1 snapshot of pp-001 that
//   restores through the migration chain to the digest of a fresh `prepare(seed: 0)`, and passes the registry's
//   `SnapshotMigrationCheck`.
// Every refusal code is built from the game's own sources (`PrismRejectReason`, `PrismCodes`, the shared
// `PuzzleRuleCode`), so a renamed reason fails here before the runner sees it.
// Host-run (`swift test`); explicit types, plain loops; no clock.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreTestSupport
@testable import PhasePrismCore
@testable import PhasePrismScene

/// The id of the manifest's experience.
private let scenarioID: ExperienceID = ExperienceID(rawValue: "r03-g08.phase-prism")!

/// The manifest, built once per test process.
private let builtManifest: ScenarioManifest? = PhasePrismScenarios.manifest(for: scenarioID)

/// The shared scenario checks of this game.
private typealias Checks = ArchivedScenarioChecks<PhasePrismScenarios>

/// Phase Prism's rule refusal codes under its prefix.
private typealias RuleCode = PuzzleRuleCode<PrismCodes>

@Suite struct PhasePrismScenarioTests {
    typealias Core = PhasePrismExperienceCore

    /// The replay slices: scenario index i belongs to slice i mod `sliceCount`.
    static let sliceCount: Int = 8

    /// The move controls of the iOS compatibility rows (C1).
    static let moveControls: Set<String> = ["prism.phase", "prism.harmonic"]

    /// The ActionResult code of the play's own refusal `reason`: "action.rule.r03-g08.<reason>".
    static func playCode(_ reason: PrismRejectReason) -> String {
        "action.rule." + RuleCode.play(reason.rawValue)
    }

    /// The ActionResult code of the session's rule refusal `code` (already prefixed): "action.rule.<code>".
    static func sessionCode(_ code: String) -> String { "action.rule." + code }

    /// The refusal results the rejection scenario must carry: every one pp-001 offers from its opening, where every
    /// action is refused and so nothing changes (research R3a).
    static let requiredRejections: [String] = [
        "action.out-of-range", "action.wrong-value-count", sessionCode(RuleCode.notWhole),
        playCode(.harmonicLocked), playCode(.badDirection), playCode(.unknownControl), playCode(.nothingToUndo),
        playCode(.nothingToRedo), sessionCode(RuleCode.locked), sessionCode(RuleCode.noSolution)
    ]

    /// The rejection cases left out (research R3a: "left out with the reason recorded in the scenario test; never
    /// invented"). The rejection scenario refuses every action, so it stays on pp-001's opening: one adjustable
    /// chamber, one packet with one allowed harmonic, budget 5, open play at tick 0.
    static let leftOutRejections: [String: String] = [
        playCode(.fixedChamber): "no fixed chamber on pp-001 … pp-005 (the first is pp-022); proved by the core tests",
        playCode(.budgetExhausted): "pinned by the Failure analog: only accepted moves spend the budget",
        playCode(.levelEnded): "needs a solved level first: only an accepted commit ends the play",
        playCode(.staleTick): "the engine stamps the step index, so no scripted action carries a stale tick"
    ]

    /// Records nothing when `problems` is empty, else one issue listing them.
    private static func expectNone(_ problems: [String], sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(problems.isEmpty, Comment(rawValue: problems.joined(separator: "\n")), sourceLocation: sourceLocation)
    }

    /// The action entries of `spec`, in order.
    private static func actionEntries(_ spec: ScenarioSpec) -> [ScenarioStep] {
        var entries: [ScenarioStep] = []
        for entry in spec.entries where entry.action != nil { entries.append(entry) }
        return entries
    }

    /// The scenario named `name`, or nil.
    private static func scenario(_ manifest: ScenarioManifest, _ name: String) -> ScenarioSpec? {
        manifest.scenarios.first(where: { $0.name == name })
    }

    @Test func theConstantsAndThePlanAreTheContracts() throws {
        Self.expectNone(Checks.constants(id: scenarioID, controls: 13, prefix: "pp", firstSeed: "cdcea0fe072b"))
        let probes: [String: String] = Checks.declaredProbes(PhasePrismScenarios.self)
        #expect(probes.count == 2, "two backdrop probes")
        #expect(Checks.isDarkBackdropPair(probes), "two backdrop corners, dark: \(probes)")
        #expect(probes == PhasePrismFrameProbes.probes)
        #expect(Checks.declaredSolvedCode(PhasePrismScenarios.self) == PuzzleCoreParts.solvedCode)
        #expect(Core.controls.map(\.id) == Core.actionIDs)
        #expect(Array(Core.actionIDs.prefix(2)) == ["prism.phase", "prism.harmonic"])
        #expect(Core.actionIDs.count == 13)
        #expect(ArchivedScenarioPlan.acceptanceRows == 80 && ArchivedScenarioPlan.faultCases == 50)
        let standard: [String] = ["launch-first-frame", "input-response", "completion", "rejection", "save-restore",
                                  "reset", "suspend-resume", "teardown-reentry", "cancel-prepare"]
        #expect(ScenarioManifest.standardNames == standard)
    }

    /// The refusal codes this file pins exist in the game's sources, under the prefix "r03-g08".
    @Test func theRefusalCodesComeFromTheSources() {
        #expect(PrismCodes.codePrefix == "r03-g08")
        let reasons: [PrismRejectReason] = [.levelEnded, .staleTick, .unknownControl, .badDirection, .fixedChamber,
                                            .harmonicLocked, .budgetExhausted, .nothingToUndo, .nothingToRedo]
        #expect(Set(PrismRejectReason.allCases) == Set(reasons))
        #expect(Self.playCode(.harmonicLocked) == "action.rule.r03-g08.harmonicLocked")
        #expect(Self.playCode(.budgetExhausted) == "action.rule.r03-g08.budgetExhausted")
        #expect(Self.sessionCode(RuleCode.notWhole) == "action.rule.r03-g08.not-whole")
        #expect(Self.sessionCode(RuleCode.locked) == "action.rule.r03-g08.locked")
        #expect(Self.sessionCode(RuleCode.noSolution) == "action.rule.r03-g08.no-solution")
        var all: Set<String> = Set(Self.requiredRejections)
        for code in Self.leftOutRejections.keys {
            #expect(!all.contains(code), "\(code) both required and left out")
            all.insert(code)
        }
        var reasonCodes: Set<String> = []
        for reason in PrismRejectReason.allCases { reasonCodes.insert(Self.playCode(reason)) }
        #expect(reasonCodes.isSubset(of: all), "every play refusal is required or left out with a reason")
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
        let other: ExperienceID = try #require(ExperienceID(rawValue: "r03-g07.bessel-fountain"))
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

    /// The rejection scenario carries every refusal pp-001's opening offers; a left-out case is absent and has its
    /// reason, so the record above stays true (C2).
    @Test func theRejectionScenarioCarriesEveryReachableRefusal() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        Self.expectNone(Checks.rejectionCarries(manifest, required: Self.requiredRejections,
                                                leftOut: Self.leftOutRejections))
        // pp-001's one packet has one allowed harmonic: `prism.harmonic [0, 1]` is the refusal that pins it.
        let spec: ScenarioSpec = try #require(Self.scenario(manifest, "rejection"))
        var locked: Bool = false
        for entry in Self.actionEntries(spec) {
            guard let action = entry.action else { continue }
            if action.control == "prism.harmonic" && action.values == [0, 1] {
                locked = entry.result == Self.playCode(.harmonicLocked)
            }
        }
        #expect(locked, "rejection refuses prism.harmonic [0, 1] as harmonicLocked")
    }

    /// The iOS compatibility rows (the witness's moves sorted by (dial kind, index), or the witness's own order
    /// where a sorted move would be refused) end solved: every `prism.phase` and `prism.harmonic` accepted, the last
    /// action an accepted `play.commit` (C1).
    @Test func theIOSCompatibilityRowsEndSolved() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        let checked: (rows: Int, problems: [String]) = Checks.compatibilityRows(
            manifest, moveControls: Self.moveControls, noun: "move", commitLast: true)
        #expect(checked.rows == 6, "rows 12, 24, 36, 48, 60 and 72")
        Self.expectNone(checked.problems)
    }

    /// The Failure rows (Clarifications Q2): no curriculum level can end `level-failed`, so each spends its budget on
    /// the first pair that leaves the crystal unsolved, commits (accepted, open, no outcome) and ends on that pair's
    /// move refused `r03-g08.budgetExhausted`.
    @Test func theFailureRowsEndOpenWithTheBudgetSpent() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        let exhausted: String = Self.playCode(.budgetExhausted)
        var problems: [String] = []
        var rows: Int = 0
        for row in 1...ArchivedScenarioPlan.acceptanceRows {
            if ArchivedScenarioPlan.condition(row) != "Failure" { continue }
            rows += 1
            let name: String = ArchivedScenarioPlan.acceptanceName(row)
            guard let spec = Self.scenario(manifest, name) else {
                problems.append("\(name) missing")
                continue
            }
            if let outcome = spec.expect.outcome { problems.append("\(name) outcome \(outcome), expected none") }
            let entries: [ScenarioStep] = Self.actionEntries(spec)
            var commits: Int = 0
            for (index, entry) in entries.enumerated() {
                guard let action = entry.action else { continue }
                let result: String = entry.result ?? "accepted"
                if result.contains(PuzzleCoreParts.failedCode) { problems.append("\(name) expects level-failed") }
                if index == entries.count - 1 { continue }
                if action.control == "play.commit" {
                    commits += 1
                    if result != "accepted" { problems.append("\(name) commit refused: \(result)") }
                }
            }
            if commits < 1 { problems.append("\(name) has no commit") }
            guard let last = entries.last, let action = last.action else {
                problems.append("\(name) has no action")
                continue
            }
            if !Self.moveControls.contains(action.control) {
                problems.append("\(name) ends on \(action.control), not a dial move")
            }
            let lastResult: String = last.result ?? "accepted"
            if lastResult != exhausted { problems.append("\(name) last move \(lastResult), expected \(exhausted)") }
            if entries.count >= 2, let before = entries[entries.count - 2].action, before.control != "play.commit" {
                problems.append("\(name) refused move follows \(before.control), not play.commit")
            }
            // pp-001: f = prism.phase [0, 1] solves, so the pair is (f⁻¹, f) and the refused move is f⁻¹.
            if ArchivedScenarioPlan.analogLevel(row) == 1
                && (action.control != "prism.phase" || action.values != [0, -1]) {
                problems.append("\(name) on pp-001 ends on \(action.control) \(action.values), expected prism.phase "
                                + "[0, -1]")
            }
        }
        #expect(rows == 7, "rows 3, 15, 27, 39, 51, 63 and 75")
        Self.expectNone(problems)
    }

    /// The injections of the four injecting fault kinds are refused with their codes (research R3a); the digest
    /// stays unchanged (proved by the replays, which compare every entry's digest).
    @Test func theInjectionsAreRefusedWithTheirCodes() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        let outOfRange: String = "action.out-of-range"
        let unknown: String = Self.playCode(.unknownControl)
        let notWhole: String = Self.sessionCode(RuleCode.notWhole)
        var problems: [String] = []
        var cases: Int = 0
        for number in 1...ArchivedScenarioPlan.faultCases {
            let kind: String = ArchivedScenarioPlan.faultKind(number)
            let count: Int
            switch kind {
            case "invalid zero tick", "NaN input payload", "negative parameter": count = 1
            case "excess object count": count = 3
            default: continue
            }
            cases += 1
            let name: String = ArchivedScenarioPlan.faultName(number)
            guard let spec = Self.scenario(manifest, name) else {
                problems.append("\(name) missing")
                continue
            }
            let entries: [ScenarioStep] = Self.actionEntries(spec)
            if entries.count < count {
                problems.append("\(name) has \(entries.count) actions, expected at least \(count)")
                continue
            }
            let injected: [ScenarioStep] = Array(entries.suffix(count))
            for (index, entry) in injected.enumerated() {
                guard let action = entry.action else { continue }
                let result: String = entry.result ?? "accepted"
                let values: [Double] = action.values
                var expected: String = "?"
                var shape: Bool = values.count == 2
                switch kind {
                case "invalid zero tick":
                    shape = shape && action.control == "prism.phase" && values[1] == 2
                    expected = outOfRange
                case "NaN input payload":
                    shape = shape && action.control == "prism.phase" && values[1] == 0.5
                    expected = notWhole
                case "negative parameter":
                    shape = shape && action.control == "prism.phase" && values == [-1, 1]
                    expected = outOfRange
                default:   // excess object count: [24, 1], [n, 1], harmonic [m, 1]
                    if index == 0 {
                        shape = shape && action.control == "prism.phase" && values == [24, 1]
                        expected = outOfRange
                    } else if index == 1 {
                        shape = shape && action.control == "prism.phase" && values[1] == 1
                            && values[0] >= 1 && values[0] <= 9
                        expected = unknown
                    } else {
                        shape = shape && action.control == "prism.harmonic" && values[1] == 1
                            && values[0] >= 1 && values[0] <= 3
                        expected = shape && values[0] == 3 ? outOfRange : unknown
                    }
                }
                if !shape { problems.append("\(name) injection \(index): \(action.control) \(values)") }
                if result != expected { problems.append("\(name) injection \(index) \(result), expected \(expected)") }
            }
            if spec.expect.outcome != nil { problems.append("\(name) declares an outcome after its injections") }
        }
        #expect(cases == 8, "cases 3 … 6 and 28 … 31")
        Self.expectNone(problems)
    }

    /// Replays the scenarios of slice `slice` twice each and compares them with their expectations.
    @Test(arguments: 0..<PhasePrismScenarioTests.sliceCount)
    func everyScenarioReplaysTwiceToItsExpectations(slice: Int) async throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        Self.expectNone(await Checks.replays(manifest, id: scenarioID, slice: slice, of: Self.sliceCount))
    }

    @Test func theEncodedManifestIsBelowTheLimitAndDecodesToItself() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        Self.expectNone(Checks.encoding(manifest))
    }

    /// The JSON form with the control ids, as Bessel Fountain writes it. `UPDATE_SCENARIO_MANIFEST=1` rewrites it.
    @Test func theCommittedManifestFileMatches() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        // SceneTests/<this file> → PhasePrism/scenario-manifest.json
        let file: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("scenario-manifest.json")
        Self.expectNone(Checks.committedFile(manifest, at: file))
    }

    @Test func theSchemaOneExampleRestoresToAFreshOpening() async throws {
        Self.expectNone(await Checks.schemaExample(Core.schemaOneMigrationExample(), id: scenarioID))
    }
}
#endif
