// PolarWaveglassScenarioTests — feature R03-G09-10 (T-R03G0910-022; contracts/api.md C1, C2, D2, D3; research R3,
// R3a; spec Clarifications Q2, Q3).
// Written before the code it proves (agent E), modelled on PhasePrismScenarioTests: the game-independent bodies run
// on `ArchivedScenarioChecks` (VisualCoreTestSupport), the iOS compatibility rows through C1 `compatibilityRows`,
// the rejection coverage through C2 `rejectionCarries`, the Failure rows through D2 `openFailureRows` and the
// injections through D3 `injectionResults`; only this game's values, its pw-001 end-move check and its injection
// judge are here.
// - The scenario manifest of Polar Waveglass: 141 scenarios with unique names, in order the nine standard scenarios,
//   `full-playthrough`, `hero`, `acceptance-01` … `acceptance-80` and `fault-01` … `fault-50`; a valid round-three
//   game (`ScenarioManifestValidator`, 80 acceptance and 50 fault scenarios), seed 0 everywhere, every action on one
//   of the core's 14 declared controls with values inside the declared ranges unless the entry records a refusal;
//   `manifest(for:)` equal to `scenarios()` and nil for another experience.
// - The archived plan (`PolarWaveglassScenarios.plan`): game code R03-G09, level prefix pw, 80 seeds; row 1's title
//   (round3.md, R03-G09-S001, archived level 014, seed a87e25771ac4); every row's title names its archived id and
//   the level it runs on.
// - The builder's constants (research R3): seed 0, round 3, 30 idle steps, 5 reentry cycles, the playthrough levels
//   1, 2 and 3, the experience id, the backdrop frame probes (two corners, `dark`) and the solved code.
// - `completion` and `full-playthrough` declare `level-solved`; `rejection` refuses every action (the shared
//   declaration check) and carries every refusal pw-001 offers from its opening (research R3a, C2); the cases no
//   all-refused script on pw-001 can reach are left out with their reasons recorded below (`leftOutRejections`).
// - Every iOS compatibility row (rows 12, 24, 36, 48, 60, 72: the witness's moves sorted by (lens, dial: petals,
//   amplitude, twist) through `orderedIfLegal`, else the witness's own order) declares `level-solved`, its
//   `polar.petals`, `polar.amplitude` and `polar.twist` actions are accepted and it ends on an accepted
//   `play.commit` (C1, noun "move", `commitLast` true).
// - Every Failure row (rows 3, 15, 27, 39, 51, 63, 75; Clarifications Q2) ends open (D2): no outcome (never
//   `level-failed`), an accepted `play.commit`, and the last action a dial move refused `r03-g09.budgetExhausted`;
//   on pw-001 (row 51) f = `polar.twist [0, -1]` leaves the rim unsolved, so the pair is (f, f⁻¹): six alternations
//   (the budget) end back on twist 2, the commit is accepted and f is refused.
// - The injections of the four injecting fault kinds (research R3a, D3) are refused with their codes: zero tick
//   `polar.<f's dial> [0, 2]` out of range; NaN payload `polar.<f's dial> [0, 0.5]` `r03-g09.not-whole`; negative
//   parameter `polar.<f's dial> [−1, 1]` out of range; excess object index `polar.<f's dial> [4, 1]` out of range and
//   `polar.<f's dial> [n, 1]` `r03-g09.unknownControl` (n the level's lens count, 1 on pw-001 … pw-005).
// - Every scenario replayed twice on a fresh engine (seed 0), as the verification runner plays it, reaches its
//   expected per-entry results and digests, its initial and final digest, its outcome and (where asked) the initial
//   digest after a reset; the two replays agree. The replays run in slices, so every test stays short.
// - The encoded manifest is below `ScenarioManifest.maxBytes` (4 MiB) and decodes to itself; the committed
//   `scenario-manifest.json` equals the regenerated JSON byte for byte; only `UPDATE_SCENARIO_MANIFEST=1` rewrites
//   it.
// - `schemaOneMigrationExample()` (`SchemaOneExampling`, Clarifications Q3, research R4): a schema-1 snapshot of
//   pw-001 that restores through the migration chain to the digest of a fresh `prepare(seed: 0)`, and passes the
//   registry's `SnapshotMigrationCheck`.
// Every refusal code is built from the game's own sources (`ActionRejected.Reason`, `PolarCodes`, the shared
// `PuzzleRuleCode`), so a renamed reason fails here before the runner sees it.
// Host-run (`swift test`); explicit types, plain loops; no clock.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreTestSupport
@testable import PolarWaveglassCore
@testable import PolarWaveglassScene

/// The id of the manifest's experience.
private let scenarioID: ExperienceID = ExperienceID(rawValue: "r03-g09.polar-waveglass")!

/// The manifest, built once per test process.
private let builtManifest: ScenarioManifest? = PolarWaveglassScenarios.manifest(for: scenarioID)

/// The shared scenario checks of this game.
private typealias Checks = ArchivedScenarioChecks<PolarWaveglassScenarios>

/// Polar Waveglass's rule refusal codes under its prefix.
private typealias RuleCode = PuzzleRuleCode<PolarCodes>

@Suite struct PolarWaveglassScenarioTests {
    typealias Core = PolarWaveglassExperienceCore

    /// The replay slices: scenario index i belongs to slice i mod `sliceCount`.
    static let sliceCount: Int = 8

    /// The three dial controls: the move controls of the iOS compatibility rows (C1) and the Failure rows (D2).
    static let moveControls: Set<String> = ["polar.petals", "polar.amplitude", "polar.twist"]

    /// The trailing injected entries of each injecting fault kind (research R3a; D3's keys are the fault-kind texts
    /// of `ArchivedScenarioPlan.faultKind`).
    static let injectionCounts: [String: Int] = [
        "invalid zero tick": 1, "NaN input payload": 1, "negative parameter": 1, "excess object count": 2
    ]

    /// The engine's refusal of a value outside a control's declared range.
    static let outOfRange: String = "action.out-of-range"

    /// The ActionResult code of the play's own refusal `reason`: "action.rule.r03-g09.<reason>".
    static func playCode(_ reason: ActionRejected.Reason) -> String {
        "action.rule." + RuleCode.play(reason.rawValue)
    }

    /// The ActionResult code of the session's rule refusal `code` (already prefixed): "action.rule.<code>".
    static func sessionCode(_ code: String) -> String { "action.rule." + code }

    /// The refusal results the rejection scenario must carry: every one pw-001 offers from its opening, where every
    /// action is refused and so nothing changes (research R3a). In the order `playRejections()` first sends them: out
    /// of range, fractional, the play's refusals (fixed dial, direction 0, a lens past the level, nothing to undo or
    /// redo), the adapter's (locked, no solution), wrong value counts.
    static let requiredRejections: [String] = [
        outOfRange, sessionCode(RuleCode.notWhole), playCode(.fixedDial), playCode(.badDirection),
        playCode(.unknownControl), playCode(.nothingToUndo), playCode(.nothingToRedo), sessionCode(RuleCode.locked),
        sessionCode(RuleCode.noSolution), "action.wrong-value-count"
    ]

    /// The rejection cases left out (research R3a: "left out with the reason recorded in the scenario test; never
    /// invented"). The rejection scenario refuses every action, so it stays on pw-001's opening: one lens with fixed
    /// petals and amplitude and an adjustable twist, budget 6, open play with no tick yet.
    static let leftOutRejections: [String: String] = [
        playCode(.budgetExhausted): "pinned by the Failure analog: only accepted moves spend the budget",
        playCode(.levelEnded): "needs a solved level first: only an accepted commit ends the play",
        playCode(.staleTick): "the engine stamps the step index, so no scripted action carries a stale tick"
    ]

    /// The dial refusals the rejection scenario pins on pw-001 (research R3a): its petals and amplitude dials have
    /// allowed lists of one entry (`fixedDial`), direction 0 is `badDirection`, lens 1 does not exist
    /// (`unknownControl`).
    static let pinnedDialRefusals: [(control: String, values: [Double], code: String)] = [
        ("polar.petals", [0, 1], playCode(.fixedDial)),
        ("polar.amplitude", [0, 1], playCode(.fixedDial)),
        ("polar.twist", [0, 0], playCode(.badDirection)),
        ("polar.twist", [1, 1], playCode(.unknownControl))
    ]

    /// Records nothing when `problems` is empty, else one issue listing them.
    private static func expectNone(_ problems: [String], sourceLocation: SourceLocation = #_sourceLocation) {
        let message: String = problems.joined(separator: "\n")
        #expect(problems.isEmpty, Comment(rawValue: message), sourceLocation: sourceLocation)
    }

    /// The action entries of `spec`, in order.
    private static func actionEntries(_ spec: ScenarioSpec) -> [ScenarioStep] {
        var entries: [ScenarioStep] = []
        for entry in spec.entries where entry.action != nil { entries.append(entry) }
        return entries
    }

    /// The scenario named `name`, or nil.
    private static func scenario(_ manifest: ScenarioManifest, _ name: String) -> ScenarioSpec? {
        for spec in manifest.scenarios where spec.name == name { return spec }
        return nil
    }

    /// D3's judge of injected entry `index` of a fault case of kind `kind` (research R3a): its shape (a dial control,
    /// f's lens 0 on every reachable level, the kind's values; the excess pair `[4, 1]` then `[n, 1]` with n the lens
    /// count, 1 on every reachable level) and the result it must record. Which dial (f's) is checked per level by
    /// `theInjectionsUseTheFirstWitnessMovesDialAndLens`.
    static func judgeInjection(_ kind: String, _ index: Int,
                               _ action: ScriptedAction) -> (shape: Bool, expected: String) {
        let values: [Double] = action.values
        let onDial: Bool = values.count == 2 && moveControls.contains(action.control)
        switch kind {
        case "invalid zero tick":
            return (onDial && values == [0, 2], outOfRange)
        case "NaN input payload":
            return (onDial && values == [0, 0.5], sessionCode(RuleCode.notWhole))
        case "negative parameter":
            return (onDial && values == [-1, 1], outOfRange)
        default:   // excess object count: [4, 1] past the declared lenses, then [n, 1] with n the lens count
            if index == 0 { return (onDial && values == [4, 1], outOfRange) }
            return (onDial && values == [1, 1], playCode(.unknownControl))
        }
    }

    @Test func theConstantsAndThePlanAreTheContracts() throws {
        Self.expectNone(Checks.constants(id: scenarioID, controls: 14, prefix: "pw", firstSeed: "a87e25771ac4"))
        let probes: [String: String] = Checks.declaredProbes(PolarWaveglassScenarios.self)
        let countMessage: String = "two backdrop probes"
        #expect(probes.count == 2, Comment(rawValue: countMessage))
        let pairMessage: String = "two backdrop corners, dark: \(probes)"
        #expect(Checks.isDarkBackdropPair(probes), Comment(rawValue: pairMessage))
        #expect(probes == PolarWaveglassFrameProbes.probes)
        #expect(Checks.declaredSolvedCode(PolarWaveglassScenarios.self) == PuzzleCoreParts.solvedCode)
        #expect(PolarWaveglassScenarios.experienceID == scenarioID.rawValue)
        #expect(Core.controls.map(\.id) == Core.actionIDs)
        #expect(Array(Core.actionIDs.prefix(3)) == ["polar.petals", "polar.amplitude", "polar.twist"])
        #expect(Core.actionIDs.count == 14)
        #expect(ArchivedScenarioPlan.acceptanceRows == 80 && ArchivedScenarioPlan.faultCases == 50)
        let plan: ArchivedScenarioPlan = try #require(PolarWaveglassScenarios.plan)
        #expect(plan.gameCode == "R03-G09" && plan.levelPrefix == "pw" && plan.seeds.count == 80)
        let standard: [String] = ["launch-first-frame", "input-response", "completion", "rejection", "save-restore",
                                  "reset", "suspend-resume", "teardown-reentry", "cancel-prepare"]
        #expect(ScenarioManifest.standardNames == standard)
    }

    /// The refusal codes this file pins exist in the game's sources, under the prefix "r03-g09".
    @Test func theRefusalCodesComeFromTheSources() {
        #expect(PolarCodes.codePrefix == "r03-g09")
        let reasons: [ActionRejected.Reason] = [.levelEnded, .staleTick, .unknownControl, .badDirection, .fixedDial,
                                                .budgetExhausted, .nothingToUndo, .nothingToRedo]
        #expect(Set(ActionRejected.Reason.allCases) == Set(reasons))
        #expect(Self.playCode(.fixedDial) == "action.rule.r03-g09.fixedDial")
        #expect(Self.playCode(.badDirection) == "action.rule.r03-g09.badDirection")
        #expect(Self.playCode(.unknownControl) == "action.rule.r03-g09.unknownControl")
        #expect(Self.playCode(.nothingToUndo) == "action.rule.r03-g09.nothingToUndo")
        #expect(Self.playCode(.nothingToRedo) == "action.rule.r03-g09.nothingToRedo")
        #expect(Self.playCode(.budgetExhausted) == "action.rule.r03-g09.budgetExhausted")
        // The scenarios' own constant is already the full ActionResult code.
        #expect(PolarWaveglassScenarios.budgetExhaustedCode == Self.playCode(.budgetExhausted))
        #expect(Self.sessionCode(RuleCode.notWhole) == "action.rule.r03-g09.not-whole")
        #expect(Self.sessionCode(RuleCode.locked) == "action.rule.r03-g09.locked")
        #expect(Self.sessionCode(RuleCode.noSolution) == "action.rule.r03-g09.no-solution")
        var all: Set<String> = Set(Self.requiredRejections)
        for code in Self.leftOutRejections.keys {
            let message: String = "\(code) both required and left out"
            #expect(!all.contains(code), Comment(rawValue: message))
            all.insert(code)
        }
        var reasonCodes: Set<String> = []
        for reason in ActionRejected.Reason.allCases { reasonCodes.insert(Self.playCode(reason)) }
        let coverMessage: String = "every play refusal is required or left out with a reason"
        #expect(reasonCodes.isSubset(of: all), Comment(rawValue: coverMessage))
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
        let other: ExperienceID = try #require(ExperienceID(rawValue: "r03-g08.phase-prism"))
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
        let solvedNames: [String] = ["completion", "full-playthrough"]
        for name in solvedNames {
            let spec: ScenarioSpec = try #require(Self.scenario(manifest, name))
            let outcome: String = spec.expect.outcome ?? "none"
            let message: String = "\(name) outcome \(outcome), expected level-solved"
            #expect(outcome == PuzzleCoreParts.solvedCode, Comment(rawValue: message))
        }
    }

    /// The rejection scenario carries every refusal pw-001's opening offers; a left-out case is absent and has its
    /// reason, so the record above stays true (C2). It pins pw-001's dial refusals by their exact actions.
    @Test func theRejectionScenarioCarriesEveryReachableRefusal() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        Self.expectNone(Checks.rejectionCarries(manifest, required: Self.requiredRejections,
                                                leftOut: Self.leftOutRejections))
        let spec: ScenarioSpec = try #require(Self.scenario(manifest, "rejection"))
        let entries: [ScenarioStep] = Self.actionEntries(spec)
        var problems: [String] = []
        for pinned in Self.pinnedDialRefusals {
            var found: Bool = false
            for entry in entries {
                guard let action = entry.action else { continue }
                if action.control != pinned.control || action.values != pinned.values { continue }
                found = true
                let result: String = entry.result ?? "accepted"
                if result != pinned.code {
                    problems.append("rejection \(pinned.control) \(pinned.values) \(result), "
                                    + "expected \(pinned.code)")
                }
            }
            if !found { problems.append("rejection lacks \(pinned.control) \(pinned.values)") }
        }
        Self.expectNone(problems)
    }

    /// The iOS compatibility rows (the witness's moves sorted by (lens, dial), or the witness's own order where a
    /// sorted move would be refused) end solved: every dial move accepted, the last action an accepted
    /// `play.commit` (C1).
    @Test func theIOSCompatibilityRowsEndSolved() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        let checked: (rows: Int, problems: [String]) = Checks.compatibilityRows(
            manifest, moveControls: Self.moveControls, noun: "move", commitLast: true)
        let message: String = "rows 12, 24, 36, 48, 60 and 72"
        #expect(checked.rows == 6, Comment(rawValue: message))
        Self.expectNone(checked.problems)
    }

    /// The Failure rows (Clarifications Q2): no curriculum level can end `level-failed`, so each spends its budget on
    /// the first pair that leaves the rim unsolved, commits (accepted, open, no outcome) and ends on that pair's move
    /// refused `r03-g09.budgetExhausted` (D2).
    @Test func theFailureRowsEndOpenWithTheBudgetSpent() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        let exhausted: String = Self.playCode(.budgetExhausted)
        #expect(exhausted == "action.rule.r03-g09.budgetExhausted")
        #expect(exhausted == PolarWaveglassScenarios.budgetExhaustedCode)
        let checked: (rows: Int, problems: [String]) = Checks.openFailureRows(
            manifest, moveControls: Self.moveControls, exhaustedCode: exhausted)
        let message: String = "rows 3, 15, 27, 39, 51, 63 and 75"
        #expect(checked.rows == 7, Comment(rawValue: message))
        Self.expectNone(checked.problems)
    }

    /// pw-001's Failure row (row 51): f = `polar.twist [0, -1]` (twist 2 → 1) leaves the rim unsolved, so the pair is
    /// (f, f⁻¹); the six moves of the budget alternate f and f⁻¹ back to twist 2, `play.commit` follows, and the row
    /// ends on f refused.
    @Test func theFailureRowOnTheFirstLevelEndsOnTheTwistRefused() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        let move: [Double] = [0, -1]
        let back: [Double] = [0, 1]
        var problems: [String] = []
        var rows: Int = 0
        for row in 1...ArchivedScenarioPlan.acceptanceRows {
            if ArchivedScenarioPlan.condition(row) != "Failure" || ArchivedScenarioPlan.analogLevel(row) != 1 {
                continue
            }
            rows += 1
            let name: String = ArchivedScenarioPlan.acceptanceName(row)
            guard let spec = Self.scenario(manifest, name) else {
                problems.append("\(name) missing")
                continue
            }
            let entries: [ScenarioStep] = Self.actionEntries(spec)
            if entries.count < 8 {
                problems.append("\(name) has \(entries.count) actions, expected at least 8")
                continue
            }
            let tail: [ScenarioStep] = Array(entries.suffix(8))
            for index in 0..<6 {
                guard let action = tail[index].action else { continue }
                let values: [Double] = index % 2 == 0 ? move : back
                if action.control != "polar.twist" || action.values != values {
                    problems.append("\(name) move \(index) is \(action.control) \(action.values), expected "
                                    + "polar.twist \(values)")
                }
                let result: String = tail[index].result ?? "accepted"
                if result != "accepted" { problems.append("\(name) move \(index) \(result), expected accepted") }
            }
            if let commit = tail[6].action, commit.control != "play.commit" {
                problems.append("\(name) commits with \(commit.control), not play.commit")
            }
            if let last = tail[7].action, last.control != "polar.twist" || last.values != move {
                problems.append("\(name) on pw-001 ends on \(last.control) \(last.values), expected polar.twist "
                                + "[0, -1]")
            }
        }
        let message: String = "row 51 is pw-001's Failure row"
        #expect(rows == 1, Comment(rawValue: message))
        Self.expectNone(problems)
    }

    /// The injections of the four injecting fault kinds are refused with their codes (research R3a, D3); the digest
    /// stays unchanged (proved by the replays, which compare every entry's digest).
    @Test func theInjectionsAreRefusedWithTheirCodes() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        let checked: (cases: Int, problems: [String]) = Checks.injectionResults(
            manifest, counts: Self.injectionCounts, judge: Self.judgeInjection)
        let message: String = "cases 3 … 6 and 28 … 31"
        #expect(checked.cases == 8, Comment(rawValue: message))
        Self.expectNone(checked.problems)
    }

    /// Every injection is on f's dial and lens of the level its case runs on ((f − 1) mod 5 + 1): f is the level's
    /// first certified witness move (twist on pw-001), read from the bundled catalog; the excess pair's second entry
    /// names the level's lens count.
    @Test func theInjectionsUseTheFirstWitnessMovesDialAndLens() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        let catalog: PolarCurriculum = try PolarWaveglassGame.loadCatalog()
        var problems: [String] = []
        for number in 1...ArchivedScenarioPlan.faultCases {
            let kind: String = ArchivedScenarioPlan.faultKind(number)
            guard let count = Self.injectionCounts[kind] else { continue }
            let name: String = ArchivedScenarioPlan.faultName(number)
            let levelID: String = PolarProgress.id(of: ArchivedScenarioPlan.analogLevel(number))
            var found: PolarCurriculumEntry? = nil
            for entry in catalog.entries where entry.level.id == levelID { found = entry }
            guard let entry = found, let first = entry.moves.first else {
                problems.append("\(name): no witness for \(levelID)")
                continue
            }
            let dial: String = PolarWaveglassScenarios.command(first).control
            let lens: Double = Double(first.variable.lens)
            guard let spec = Self.scenario(manifest, name) else {
                problems.append("\(name) missing")
                continue
            }
            let injected: [ScenarioStep] = Array(Self.actionEntries(spec).suffix(count))
            for (index, step) in injected.enumerated() {
                guard let action = step.action else { continue }
                if action.control != dial {
                    problems.append("\(name) injection \(index) on \(action.control), not \(dial)")
                }
                let values: [Double] = action.values
                if values.count != 2 { continue }
                var expectedLens: Double = lens
                if kind == "negative parameter" { expectedLens = -1 }
                if kind == "excess object count" { expectedLens = index == 0 ? 4 : Double(entry.level.lenses.count) }
                if values[0] != expectedLens {
                    problems.append("\(name) injection \(index) lens \(values[0]), expected \(expectedLens)")
                }
            }
        }
        Self.expectNone(problems)
    }

    /// The injection judge itself: each kind's shape and recorded code (research R3a).
    @Test func theInjectionJudgeNamesTheExpectedCodes() {
        let notWhole: String = "action.rule.r03-g09.not-whole"
        let unknown: String = "action.rule.r03-g09.unknownControl"
        let cases: [(kind: String, index: Int, action: ScriptedAction, expected: String)] = [
            ("invalid zero tick", 0, ScriptedAction("polar.twist", [0, 2]), Self.outOfRange),
            ("NaN input payload", 0, ScriptedAction("polar.amplitude", [0, 0.5]), notWhole),
            ("negative parameter", 0, ScriptedAction("polar.twist", [-1, 1]), Self.outOfRange),
            ("excess object count", 0, ScriptedAction("polar.amplitude", [4, 1]), Self.outOfRange),
            ("excess object count", 1, ScriptedAction("polar.amplitude", [1, 1]), unknown)
        ]
        for item in cases {
            let judged: (shape: Bool, expected: String) = Self.judgeInjection(item.kind, item.index, item.action)
            let message: String = "\(item.kind) \(item.index): \(judged.shape) \(judged.expected)"
            #expect(judged.shape && judged.expected == item.expected, Comment(rawValue: message))
        }
        let wrong: ScriptedAction = ScriptedAction("play.commit", [0, 2])
        #expect(!Self.judgeInjection("invalid zero tick", 0, wrong).shape)
    }

    /// Replays the scenarios of slice `slice` twice each and compares them with their expectations.
    @Test(arguments: 0..<PolarWaveglassScenarioTests.sliceCount)
    func everyScenarioReplaysTwiceToItsExpectations(slice: Int) async throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        Self.expectNone(await Checks.replays(manifest, id: scenarioID, slice: slice, of: Self.sliceCount))
    }

    @Test func theEncodedManifestIsBelowTheLimitAndDecodesToItself() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        #expect(ScenarioManifest.maxBytes == 4 * 1024 * 1024)
        Self.expectNone(Checks.encoding(manifest))
    }

    /// The JSON form with the control ids, as Phase Prism writes it. `UPDATE_SCENARIO_MANIFEST=1` rewrites it.
    @Test func theCommittedManifestFileMatches() throws {
        let manifest: ScenarioManifest = try #require(builtManifest)
        // SceneTests/<this file> → PolarWaveglass/scenario-manifest.json
        let file: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("scenario-manifest.json")
        Self.expectNone(Checks.committedFile(manifest, at: file))
    }

    @Test func theSchemaOneExampleRestoresToAFreshOpening() async throws {
        #expect(Core.exampleExperienceID == scenarioID.rawValue)
        #expect(Core.schemaOneExampleSeed == 0)
        Self.expectNone(await Checks.schemaExample(Core.schemaOneMigrationExample(), id: scenarioID))
    }
}
#endif
