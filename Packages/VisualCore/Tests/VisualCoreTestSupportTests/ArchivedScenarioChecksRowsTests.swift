// ArchivedScenarioChecksRowsTests — feature R03-G08-10 T-R03G0810-003 (agent A) (research R2 lifts C1 and C2;
// contract specs/r03-g08-10-implementation-lock-and-device-read/contracts/api.md, C1 and C2). Written before the code
// it proves. The checks are reached as `ArchivedScenarioChecks<CounterGame>` (the counter game of
// `ArchivedScenarioChecksTests.swift`); the manifests are literals built here with plain loops.
// - `compatibilityRows`: six passing "iOS compatibility" rows give (6, []); each issue text appears word for word,
//   exactly once, when planted: "<name> missing", "<name> outcome level-failed", "<name> turn refused: <result>",
//   "<name> has no turn", and with `commitLast` only "<name> ends on <control>, not play.commit" and "<name> commit
//   refused: <result>"; a set of two move controls counts entries of either; another condition counts its rows.
// - `rejectionCarries`: a carried set gives []; "rejection lacks <code>", "<code> is carried; drop its left-out
//   reason: <reason>", "<code> left out without a reason", "rejection accepts an action" and "rejection missing"
//   appear exactly when planted; entries without an action are not read.
// No clock, no random source, no file access.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreTestSupport

/// The row checks of the counter game.
private typealias RowChecks = ArchivedScenarioChecks<CounterGame>

/// The acceptance rows whose archived condition is "iOS compatibility".
private let compatibilityRowNumbers: [Int] = [12, 24, 36, 48, 60, 72]

/// An action entry of one step with `control` and result `result` (nil records none).
private func actionEntry(_ control: String, _ result: String? = "accepted") -> ScenarioStep {
    ScenarioStep(steps: 1, action: ScriptedAction(control, []), result: result)
}

/// A scenario named `name` with `entries` and the expected outcome `outcome`.
private func rowSpec(_ name: String, _ entries: [ScenarioStep], outcome: String? = "level-solved") -> ScenarioSpec {
    ScenarioSpec(name: name, seed: 0, entries: entries, expect: ScenarioExpectations(outcome: outcome))
}

/// A manifest of the counter game's experience with `scenarios`.
private func rowManifest(_ scenarios: [ScenarioSpec]) throws -> ScenarioManifest {
    let id: ExperienceID = try #require(ExperienceID(rawValue: CounterGame.experienceID))
    return ScenarioManifest(experience: id, kind: .game, round: 3, scenarios: scenarios)
}

/// The six compatibility rows, each with `entries`, except row `row` (when given), which gets `planted` or, when
/// `planted` is nil, is left out.
private func compatibilityManifest(_ entries: [ScenarioStep], plant row: Int? = nil,
                                   _ planted: ScenarioSpec? = nil) throws -> ScenarioManifest {
    var scenarios: [ScenarioSpec] = []
    for number in compatibilityRowNumbers {
        let name: String = ArchivedScenarioPlan.acceptanceName(number)
        if number == row {
            if let planted { scenarios.append(planted) }
            continue
        }
        scenarios.append(rowSpec(name, entries))
    }
    return try rowManifest(scenarios)
}

@Suite struct ArchivedScenarioChecksRowsTests {
    /// Gradient Locksmith's shape: two accepted turns, no commit.
    private static let turns: [ScenarioStep] = [actionEntry("lock.turn"), ScenarioStep(steps: 3),
                                                actionEntry("lock.turn")]
    /// Bessel Fountain's shape: two accepted steps and an accepted commit last.
    private static let steps: [ScenarioStep] = [actionEntry("fountain.step"), actionEntry("fountain.step"),
                                                actionEntry("play.commit")]
    private static let row: String = "acceptance-12"

    private static func turnRows(_ manifest: ScenarioManifest) -> (rows: Int, problems: [String]) {
        RowChecks.compatibilityRows(manifest, moveControls: ["lock.turn"], noun: "turn", commitLast: false)
    }

    private static func stepRows(_ manifest: ScenarioManifest) -> (rows: Int, problems: [String]) {
        RowChecks.compatibilityRows(manifest, moveControls: ["fountain.step"], noun: "step", commitLast: true)
    }

    // MARK: compatibilityRows

    @Test func sixPassingCompatibilityRowsGiveSixAndNoProblem() throws {
        let turned: (rows: Int, problems: [String]) = Self.turnRows(try compatibilityManifest(Self.turns))
        #expect(turned.rows == 6)
        #expect(turned.problems.isEmpty, Comment(rawValue: "\(turned.problems)"))
        let stepped: (rows: Int, problems: [String]) = Self.stepRows(try compatibilityManifest(Self.steps))
        #expect(stepped.rows == 6)
        #expect(stepped.problems.isEmpty, Comment(rawValue: "\(stepped.problems)"))
    }

    @Test func aMissingRowIsAProblemNeverAPass() throws {
        let manifest: ScenarioManifest = try compatibilityManifest(Self.turns, plant: 12)
        let checked: (rows: Int, problems: [String]) = Self.turnRows(manifest)
        #expect(checked.rows == 6)
        #expect(checked.problems == ["acceptance-12 missing"])
        let empty: (rows: Int, problems: [String]) = Self.stepRows(try rowManifest([]))
        #expect(empty.rows == 6)
        var expected: [String] = []
        for number in compatibilityRowNumbers {
            expected.append("\(ArchivedScenarioPlan.acceptanceName(number)) missing")
        }
        #expect(empty.problems == expected)
    }

    @Test func anotherOutcomeIsNamed() throws {
        let failed: ScenarioSpec = rowSpec(Self.row, Self.turns, outcome: "level-failed")
        #expect(Self.turnRows(try compatibilityManifest(Self.turns, plant: 12, failed)).problems
                == ["acceptance-12 outcome level-failed"])
        let undeclared: ScenarioSpec = rowSpec(Self.row, Self.turns, outcome: nil)
        #expect(Self.turnRows(try compatibilityManifest(Self.turns, plant: 12, undeclared)).problems
                == ["acceptance-12 outcome none"])
    }

    @Test func aRefusedMoveIsNamedWithItsResult() throws {
        let entries: [ScenarioStep] = [actionEntry("lock.turn"), actionEntry("lock.turn", "rule.no-turn")]
        let planted: ScenarioSpec = rowSpec(Self.row, entries)
        #expect(Self.turnRows(try compatibilityManifest(Self.turns, plant: 12, planted)).problems
                == ["acceptance-12 turn refused: rule.no-turn"])
        let unrecorded: ScenarioSpec = rowSpec(Self.row, [actionEntry("lock.turn", nil)])
        #expect(Self.turnRows(try compatibilityManifest(Self.turns, plant: 12, unrecorded)).problems.isEmpty)
    }

    @Test func aRowWithoutAMoveIsNamed() throws {
        let entries: [ScenarioStep] = [ScenarioStep(steps: 2), actionEntry("play.undo"), actionEntry("play.commit")]
        let planted: ScenarioSpec = rowSpec(Self.row, entries)
        #expect(Self.turnRows(try compatibilityManifest(Self.turns, plant: 12, planted)).problems
                == ["acceptance-12 has no turn"])
    }

    @Test func aRowThatDoesNotEndOnTheCommitIsNamedOnlyWithCommitLast() throws {
        let entries: [ScenarioStep] = [actionEntry("fountain.step"), actionEntry("play.commit"),
                                       actionEntry("fountain.step")]
        let manifest: ScenarioManifest = try compatibilityManifest(Self.steps, plant: 12, rowSpec(Self.row, entries))
        #expect(Self.stepRows(manifest).problems == ["acceptance-12 ends on fountain.step, not play.commit"])
        let lenient: (rows: Int, problems: [String]) = RowChecks.compatibilityRows(
            manifest, moveControls: ["fountain.step"], noun: "step", commitLast: false)
        #expect(lenient.problems.isEmpty, Comment(rawValue: "\(lenient.problems)"))
        let noAction: ScenarioSpec = rowSpec(Self.row, [ScenarioStep(steps: 4)])
        #expect(Self.stepRows(try compatibilityManifest(Self.steps, plant: 12, noAction)).problems
                == ["acceptance-12 has no step", "acceptance-12 ends on none, not play.commit"])
    }

    @Test func aRefusedCommitIsNamedOnlyWithCommitLast() throws {
        let entries: [ScenarioStep] = [actionEntry("fountain.step"), actionEntry("play.commit", "rule.committed")]
        let manifest: ScenarioManifest = try compatibilityManifest(Self.steps, plant: 12, rowSpec(Self.row, entries))
        #expect(Self.stepRows(manifest).problems == ["acceptance-12 commit refused: rule.committed"])
        let lenient: (rows: Int, problems: [String]) = RowChecks.compatibilityRows(
            manifest, moveControls: ["fountain.step"], noun: "step", commitLast: false)
        #expect(lenient.problems.isEmpty, Comment(rawValue: "\(lenient.problems)"))
    }

    @Test func twoMoveControlsCountEntriesOfEither() throws {
        let controls: Set<String> = ["prism.phase", "prism.harmonic"]
        let both: [ScenarioStep] = [actionEntry("prism.phase"), actionEntry("prism.harmonic"),
                                    actionEntry("play.commit")]
        let harmonicOnly: ScenarioSpec = rowSpec(Self.row, [actionEntry("prism.harmonic"), actionEntry("play.commit")])
        let mixed: ScenarioManifest = try compatibilityManifest(both, plant: 12, harmonicOnly)
        let passed: (rows: Int, problems: [String]) = RowChecks.compatibilityRows(
            mixed, moveControls: controls, noun: "move", commitLast: true)
        #expect(passed.rows == 6)
        #expect(passed.problems.isEmpty, Comment(rawValue: "\(passed.problems)"))
        let refused: ScenarioSpec = rowSpec(Self.row, [actionEntry("prism.phase"),
                                                       actionEntry("prism.harmonic", "rule.limit"),
                                                       actionEntry("play.commit")])
        let planted: ScenarioManifest = try compatibilityManifest(both, plant: 12, refused)
        #expect(RowChecks.compatibilityRows(planted, moveControls: controls, noun: "move", commitLast: true).problems
                == ["acceptance-12 move refused: rule.limit"])
        let phaseOnly: (rows: Int, problems: [String]) = RowChecks.compatibilityRows(
            mixed, moveControls: ["prism.phase"], noun: "move", commitLast: true)
        #expect(phaseOnly.problems == ["acceptance-12 has no move"])
    }

    @Test func anotherConditionChecksItsOwnRows() throws {
        let checked: (rows: Int, problems: [String]) = RowChecks.compatibilityRows(
            try compatibilityManifest(Self.turns), condition: "Win", moveControls: ["lock.turn"], noun: "turn",
            commitLast: false)
        #expect(checked.rows == 7, "rows 2, 14, 26, 38, 50, 62 and 74")
        #expect(checked.problems.count == 7)
        #expect(checked.problems.first == "acceptance-02 missing")
    }

    // MARK: rejectionCarries

    private static let required: [String] = ["rule.blocked", "rule.limit"]
    private static let leftOut: [String: String] = ["rule.watching": "no kept solution on the opening level"]

    /// A rejection scenario whose action entries carry `results`, plus a step-only entry.
    private static func rejection(_ results: [String], name: String = "rejection") throws -> ScenarioManifest {
        var entries: [ScenarioStep] = [ScenarioStep(steps: 1)]
        for result in results { entries.append(actionEntry("dial.turn", result)) }
        return try rowManifest([rowSpec(name, entries, outcome: nil)])
    }

    @Test func aCarriedSetGivesNoProblem() throws {
        let manifest: ScenarioManifest = try Self.rejection(["rule.limit", "rule.blocked", "rule.limit"])
        #expect(RowChecks.rejectionCarries(manifest, required: Self.required, leftOut: Self.leftOut).isEmpty)
        #expect(RowChecks.rejectionCarries(manifest, required: [], leftOut: [:]).isEmpty)
    }

    @Test func aLackingCodeIsNamedAndAStepEntryIsNotRead() throws {
        let manifest: ScenarioManifest = try Self.rejection(["rule.blocked"])
        #expect(RowChecks.rejectionCarries(manifest, required: Self.required, leftOut: Self.leftOut)
                == ["rejection lacks rule.limit"])
        let stepOnly: ScenarioSpec = rowSpec("rejection", [actionEntry("dial.turn", "rule.blocked"),
                                                           ScenarioStep(steps: 1, result: "rule.limit")], outcome: nil)
        #expect(RowChecks.rejectionCarries(try rowManifest([stepOnly]), required: Self.required,
                                           leftOut: Self.leftOut) == ["rejection lacks rule.limit"])
    }

    @Test func aCarriedLeftOutCodeOrAnEmptyReasonIsNamedInCodeOrder() throws {
        let manifest: ScenarioManifest = try Self.rejection(["rule.blocked", "rule.limit", "rule.watching"])
        #expect(RowChecks.rejectionCarries(manifest, required: Self.required, leftOut: Self.leftOut)
                == ["rule.watching is carried; drop its left-out reason: no kept solution on the opening level"])
        let reasons: [String: String] = ["rule.zero": "", "rule.away": ""]
        let carried: ScenarioManifest = try Self.rejection(["rule.blocked", "rule.limit"])
        #expect(RowChecks.rejectionCarries(carried, required: Self.required, leftOut: reasons)
                == ["rule.away left out without a reason", "rule.zero left out without a reason"])
    }

    @Test func anAcceptedActionIsNamed() throws {
        let manifest: ScenarioManifest = try Self.rejection(["rule.blocked", "accepted", "rule.limit"])
        #expect(RowChecks.rejectionCarries(manifest, required: Self.required, leftOut: Self.leftOut)
                == ["rejection accepts an action"])
    }

    @Test func aMissingRejectionScenarioIsAProblemNeverAPass() throws {
        let other: ScenarioManifest = try Self.rejection(["rule.blocked", "rule.limit"], name: "refusals")
        #expect(RowChecks.rejectionCarries(other, required: Self.required, leftOut: Self.leftOut)
                == ["rejection missing"])
        #expect(RowChecks.rejectionCarries(other, required: [], leftOut: [:]) == ["rejection missing"])
        #expect(RowChecks.rejectionCarries(other, required: Self.required, leftOut: Self.leftOut,
                                           scenario: "refusals").isEmpty)
    }
}
#endif
