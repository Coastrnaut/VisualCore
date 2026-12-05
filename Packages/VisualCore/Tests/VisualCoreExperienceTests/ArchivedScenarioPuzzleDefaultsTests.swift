// ArchivedScenarioPuzzleDefaultsTests — feature R03-G05-10 T-R03G0510-004 (agent C) (research R2 P5; contract
// specs/r03-g05-10-implementation-lock-and-device-read/contracts/api.md). Written before the code it proves:
// - the builder constants default to the values every round-three game declares (seed 0, round 3, playthrough
//   [1, 2, 3], idle 30, reentry 5, input gap 10), and a game's own member wins;
// - on a puzzle core (`LiftCore` of PuzzleExperienceCoreTests, the adder game "ad-001" … "ad-003") the solved code is
//   "level-solved", the kept action count is the kept solution's (nil without one) and the Accessibility prelude is
//   `settings.clues [1]`, `hint.next`, both accepted;
// - the six move forwarders of `ArchivedScenarioMoving` call the table's closures with the same arguments;
// - each `SharedRefusalRows` block is the games' rows verbatim (copied from the four `playRejections`), and
//   `refuseShared` sends them at 0 steps, all refused, in order.
// Seed 0; no clock, no random source.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreSimulation

/// A puzzle test game on ``LiftCore`` that takes every default: constants, puzzle defaults and the move table, whose
/// closures each send `settings.tutorial [1]` with a step count that encodes the call's arguments.
private enum LiftScenarios: ArchivedScenarioMoving {
    typealias Core = LiftCore

    static var experienceID: String { "r03-g99.lift-test" }
    static var plan: ArchivedScenarioPlan? { nil }
    static var frameProbes: [String: String] { [:] }

    static func opening(id: ExperienceID) -> ScenarioScript<LiftCore>? {
        guard let session = PuzzleSession<AdderGame>.opening(catalog: AdderCatalog.standard) else { return nil }
        return ScenarioScript(id: id, core: LiftCore(session: session))
    }
    static func nudge(_ script: ScenarioScript<LiftCore>) -> Command { ("adder.add", [1]) }
    static func nudgeBack(_ script: ScenarioScript<LiftCore>) -> Command { ("adder.add", [2]) }
    static func zeroTickInjections(_ script: ScenarioScript<LiftCore>) -> [Command] { [("adder.add", [0])] }
    static func nanInjections(_ script: ScenarioScript<LiftCore>) -> [Command] { [("adder.add", [0.5])] }
    static func negativeInjections(_ script: ScenarioScript<LiftCore>) -> [Command] { [("adder.add", [-1])] }
    static func excessInjections(_ script: ScenarioScript<LiftCore>) -> [Command] { [("adder.add", [10])] }

    static let moves: ArchivedScenarioMoves<LiftCore> = ArchivedScenarioMoves(
        win: { (script: inout ScenarioScript<LiftCore>, number: Int, first: Int, gap: Int) in
            script.send("settings.tutorial", [1], steps: 100 * number + 10 * first + gap, expect: .accepted)
        },
        playInput: { (script: inout ScenarioScript<LiftCore>) in
            script.send("settings.tutorial", [1], steps: 1, expect: .accepted)
        },
        playRejections: { (script: inout ScenarioScript<LiftCore>) in script.refuse("adder.add", [0]) },
        fail: { (script: inout ScenarioScript<LiftCore>) in
            script.send("settings.tutorial", [1], steps: 2, expect: .accepted)
        },
        sweep: { (script: inout ScenarioScript<LiftCore>, first: Int) in
            script.send("settings.tutorial", [1], steps: 1000 + first, expect: .accepted)
        },
        setToTarget: { (script: inout ScenarioScript<LiftCore>, number: Int) in
            script.send("settings.tutorial", [1], steps: 2000 + number, expect: .accepted)
        })
}

/// A test game that declares its own idle steps and solved code (its own members must win over the defaults).
private enum OwnValuesScenarios: ArchivedScenarioMoving {
    typealias Core = LiftCore

    static var experienceID: String { "r03-g99.own-test" }
    static var plan: ArchivedScenarioPlan? { nil }
    static var frameProbes: [String: String] { [:] }
    static var idleSteps: Int { 7 }
    static var solvedCode: String { "own-solved" }

    static func opening(id: ExperienceID) -> ScenarioScript<LiftCore>? { LiftScenarios.opening(id: id) }
    static func nudge(_ script: ScenarioScript<LiftCore>) -> Command { ("adder.add", [1]) }
    static func nudgeBack(_ script: ScenarioScript<LiftCore>) -> Command { ("adder.add", [2]) }
    static func accessibilityPrelude(_ script: ScenarioScript<LiftCore>) -> [Command] { [] }
    static func zeroTickInjections(_ script: ScenarioScript<LiftCore>) -> [Command] { [] }
    static func nanInjections(_ script: ScenarioScript<LiftCore>) -> [Command] { [] }
    static func negativeInjections(_ script: ScenarioScript<LiftCore>) -> [Command] { [] }
    static func excessInjections(_ script: ScenarioScript<LiftCore>) -> [Command] { [] }
    static let moves: ArchivedScenarioMoves<LiftCore> = LiftScenarios.moves
}

@Suite struct ArchivedScenarioPuzzleDefaultsTests {
    /// The test experience id.
    private static func id() throws -> ExperienceID {
        try #require(ExperienceID(rawValue: LiftScenarios.experienceID))
    }

    /// A script on the adder game's opening.
    private static func opening() throws -> ScenarioScript<LiftCore> {
        try #require(LiftScenarios.opening(id: try id()))
    }

    // MARK: Constants

    @Test func theConstantsAreTheRoundThreeValues() {
        #expect(LiftScenarios.manifestSeed == 0)
        #expect(LiftScenarios.manifestRound == 3)
        #expect(LiftScenarios.playthroughLevels == [1, 2, 3])
        #expect(LiftScenarios.idleSteps == 30)
        #expect(LiftScenarios.reentryCycles == 5)
        #expect(LiftScenarios.inputGap == 10)
    }

    @Test func aGamesOwnMembersWin() throws {
        #expect(OwnValuesScenarios.idleSteps == 7)
        #expect(OwnValuesScenarios.solvedCode == "own-solved")
        #expect(OwnValuesScenarios.accessibilityPrelude(try Self.opening()).isEmpty)
        #expect(OwnValuesScenarios.reentryCycles == 5)
    }

    // MARK: Puzzle defaults

    @Test func theSolvedCodeIsTheSharedOne() {
        #expect(LiftScenarios.solvedCode == "level-solved")
        #expect(LiftScenarios.solvedCode == PuzzleCoreParts.solvedCode)
    }

    @Test func theKeptActionCountIsTheKeptSolutionsCommitIncluded() throws {
        var script: ScenarioScript<LiftCore> = try Self.opening()
        #expect(LiftScenarios.keptActionCount(script.core, level: "ad-001") == nil)
        script.send("adder.add", [1], expect: .accepted)
        script.send("adder.add", [2], expect: .accepted)
        script.send("play.commit", expect: .accepted)
        #expect(script.core.outcome?.code == "level-solved")
        let kept: Int? = script.core.keptSolution(level: "ad-001")?.actions.count
        #expect(kept != nil)
        #expect(LiftScenarios.keptActionCount(script.core, level: "ad-001") == kept)
        #expect(LiftScenarios.keptActionCount(script.core, level: "ad-002") == nil)
        #expect(!script.broken)
    }

    @Test func thePreludeIsCluesOnThenOneHintBothAccepted() throws {
        var script: ScenarioScript<LiftCore> = try Self.opening()
        let prelude: [ScriptedAction] = LiftScenarios.accessibilityPrelude(script).map { (command) -> ScriptedAction in
            ScriptedAction(command.control, command.values)
        }
        #expect(prelude == [ScriptedAction("settings.clues", [1]), ScriptedAction("hint.next")])
        for command in LiftScenarios.accessibilityPrelude(script) {
            script.send(command.control, command.values, expect: .accepted)
        }
        #expect(!script.broken)
    }

    // MARK: Move forwarders

    @Test func theSixForwardersCallTheTableWithTheSameArguments() throws {
        var script: ScenarioScript<LiftCore> = try Self.opening()
        LiftScenarios.win(&script, 3, firstSteps: 4, gap: 5)
        LiftScenarios.playInput(&script)
        LiftScenarios.playRejections(&script)
        LiftScenarios.fail(&script)
        LiftScenarios.sweep(&script, firstSteps: 6)
        LiftScenarios.setToTarget(&script, 2)
        #expect(script.entries.map(\.steps) == [345, 1, 0, 2, 1006, 2002])
        #expect(script.entries[2].action == ScriptedAction("adder.add", [0]))
        #expect(!script.broken)
    }

    // MARK: Shared refusal rows

    @Test func theBlocksAreTheGamesRowsVerbatim() {
        #expect(SharedRefusalRows.tailRanges(negativeSettings: true).rows == [
            ScriptedAction("level.open", [0]), ScriptedAction("level.open", [101]),
            ScriptedAction("watch.start", [0]), ScriptedAction("watch.start", [101]),
            ScriptedAction("settings.tutorial", [2]), ScriptedAction("settings.tutorial", [-1]),
            ScriptedAction("settings.clues", [3]), ScriptedAction("settings.clues", [-1]),
        ])
        #expect(SharedRefusalRows.tailRanges(negativeSettings: false).rows == [
            ScriptedAction("level.open", [0]), ScriptedAction("level.open", [101]),
            ScriptedAction("watch.start", [0]), ScriptedAction("watch.start", [101]),
            ScriptedAction("settings.tutorial", [2]), ScriptedAction("settings.clues", [3]),
        ])
        #expect(SharedRefusalRows.tailFractions.rows == [
            ScriptedAction("level.open", [1.5]), ScriptedAction("watch.start", [1.5]),
            ScriptedAction("settings.tutorial", [0.5]), ScriptedAction("settings.clues", [1.5]),
        ])
        #expect(SharedRefusalRows.emptyHistory.rows == [ScriptedAction("play.undo"), ScriptedAction("play.redo")])
        #expect(SharedRefusalRows.adapter(lastLevel: true).rows == [
            ScriptedAction("level.open", [2]), ScriptedAction("level.open", [100]), ScriptedAction("watch.start", [1]),
            ScriptedAction("watch.step"), ScriptedAction("watch.stop"),
        ])
        #expect(SharedRefusalRows.adapter(lastLevel: false).rows == [
            ScriptedAction("level.open", [2]), ScriptedAction("watch.start", [1]), ScriptedAction("watch.step"),
            ScriptedAction("watch.stop"),
        ])
        let counts: [ScriptedAction] = [
            ScriptedAction("play.undo", [1]), ScriptedAction("play.redo", [1]), ScriptedAction("play.restart", [1]),
            ScriptedAction("play.commit", [1]), ScriptedAction("level.open"), ScriptedAction("level.open", [1, 1]),
            ScriptedAction("hint.next", [1]), ScriptedAction("watch.start"), ScriptedAction("watch.step", [1]),
            ScriptedAction("watch.stop", [1]), ScriptedAction("settings.tutorial"), ScriptedAction("settings.clues"),
            ScriptedAction("settings.clues", [1, 1]),
        ]
        #expect(SharedRefusalRows.tailValueCounts(hint: true).rows == counts)
        var withoutHint: [ScriptedAction] = counts
        withoutHint.remove(at: 6)
        #expect(SharedRefusalRows.tailValueCounts(hint: false).rows == withoutHint)
    }

    @Test func refuseSharedSendsEveryRowRefusedAtZeroStepsInOrder() throws {
        let blocks: [SharedRefusalRows] = [
            .tailRanges(negativeSettings: true), .tailFractions, .emptyHistory, .adapter(lastLevel: true),
            .tailValueCounts(hint: true), .tailRanges(negativeSettings: false), .adapter(lastLevel: false),
            .tailValueCounts(hint: false),
        ]
        var expected: [ScriptedAction] = []
        for block in blocks {
            expected += block.rows
        }
        var shared: ScenarioScript<LiftCore> = try Self.opening()
        var byHand: ScenarioScript<LiftCore> = try Self.opening()
        for block in blocks {
            shared.refuseShared(block)
            for row in block.rows {
                byHand.refuse(row.control, row.values)
            }
        }
        #expect(shared.entries.compactMap(\.action) == expected)
        #expect(shared.entries.allSatisfy { (entry: ScenarioStep) -> Bool in entry.steps == 0 })
        #expect(shared.entries.allSatisfy { (entry: ScenarioStep) -> Bool in entry.result != "accepted" })
        #expect(!shared.broken)
        #expect(shared.entries == byHand.entries)
        #expect(shared.digest() == (try Self.opening()).digest())
    }
}
#endif
