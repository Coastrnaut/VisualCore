// ArchivedScenarioBuilderTests — feature R03-G03-10 T-R03G0310-002 (agent A) (FR-R03G0310-012; research R2; contract
// specs/r03-g03-10-implementation-lock-and-device-read/contracts/api.md): the shared builder assembles a round-three
// game's 141 scenarios in manifest order from the game's values and moves only. A tiny step core (five levels, level
// n solved by n turns of +1 and a commit) and its test game prove the order and names, the id check, the fail-closed
// nils (an unsolved win, a refused nudge, no plan), determinism, the Accessibility prelude before the win and the
// zero-tick injections' steps (the case's 9 · f ticks, then 1). Seed 0, no clock, each test well under a second.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import Testing
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCorePersistence

/// A step puzzle of five levels: `dial.turn [0, d]` moves the position by a whole d ≠ 0, `play.commit` solves level n
/// when the position is n (else fails it) and unlocks the next, `level.open [n]` opens an unlocked level fresh,
/// `play.undo`/`play.redo`/`play.restart` work on the turns, `settings.*` change nothing digested. Only the level,
/// the unlocked level, the position and the outcome are digested.
private struct StepCore: ExperienceCore, Codable, Equatable {
    var level = 1
    var unlocked = 1
    var position = 0
    var history: [Int] = []
    var future: [Int] = []
    var committed: String?
    var tutorial = 1
    var clues = 0

    static var migrations: MigrationChain { MigrationChain(currentVersion: 1) }
    static var controls: [ExperienceControl] {
        [ExperienceControl(id: "dial.turn", ranges: [0...0, -9...9]), ExperienceControl(id: "play.commit"),
         ExperienceControl(id: "play.undo"), ExperienceControl(id: "play.redo"), ExperienceControl(id: "play.restart"),
         ExperienceControl(id: "level.open", ranges: [1...100]),
         ExperienceControl(id: "settings.tutorial", ranges: [0...1]),
         ExperienceControl(id: "settings.clues", ranges: [0...2])]
    }
    static func prepare(seed: UInt64) async throws -> StepCore { StepCore() }
    mutating func update(step: Int) {}
    mutating func apply(_ action: ExperienceAction) -> ActionResult {
        let values: [Double] = action.values
        guard values.allSatisfy({ $0 == $0.rounded() }) else { return .rejected(.rule(code: "not-whole")) }
        switch action.control {
        case "dial.turn":
            let delta = Int(values[1])
            guard committed == nil, delta != 0 else { return .rejected(.rule(code: "no-turn")) }
            history.append(position)
            future = []
            position += delta
        case "play.commit":
            guard committed == nil else { return .rejected(.rule(code: "committed")) }
            committed = position == level ? "level-solved" : "level-failed"
            if position == level { unlocked = max(unlocked, level + 1) }
        case "play.undo":
            guard committed == nil, let last = history.popLast() else { return .rejected(.rule(code: "no-undo")) }
            future.append(position)
            position = last
        case "play.redo":
            guard committed == nil, let next = future.popLast() else { return .rejected(.rule(code: "no-redo")) }
            history.append(position)
            position = next
        case "play.restart":
            open(level)
        case "level.open":
            guard Int(values[0]) <= unlocked else { return .rejected(.rule(code: "locked")) }
            open(Int(values[0]))
        case "settings.tutorial":
            tutorial = Int(values[0])
        default:   // settings.clues
            clues = Int(values[0])
        }
        return .accepted
    }
    mutating func open(_ number: Int) {
        level = number
        position = 0
        history = []
        future = []
        committed = nil
    }
    mutating func reset() { self = StepCore() }
    func writeDigest(into builder: inout DigestBuilder) throws(DigestError) {
        builder.add(level)
        builder.add(unlocked)
        builder.add(position)
        builder.add(committed == nil ? 0 : (committed == "level-solved" ? 1 : 2))
    }
    var outcome: ExperienceOutcome? { committed.flatMap { ExperienceOutcome(code: $0) } }
}

/// The moves and values of a test game on ``StepCore``; the conforming enums override single members.
private protocol StepGame: ArchivedScenarioGame where Core == StepCore {}

extension StepGame {
    static var experienceID: String { "r03-g99.builder-test" }
    static var manifestSeed: UInt64 { 0 }
    static var manifestRound: Int { 3 }
    static var playthroughLevels: [Int] { [1, 2, 3] }
    static var idleSteps: Int { 30 }
    static var reentryCycles: Int { 5 }
    static var plan: ArchivedScenarioPlan? {
        let seeds: [String] = (1...80).map { "000000000" + ArchivedScenarioPlan.padded($0, 3) }
        return ArchivedScenarioPlan(gameCode: "R03-G99", levelPrefix: "bt", seeds: seeds)
    }
    static var frameProbes: [String: String] { ["backdrop-top-left": "dark"] }
    static var solvedCode: String { "level-solved" }

    static func opening(id: ExperienceID) -> ScenarioScript<StepCore>? { ScenarioScript(id: id, core: StepCore()) }
    static func nudge(_ script: ScenarioScript<StepCore>) -> Command { ("dial.turn", [0, 1]) }
    static func nudgeBack(_ script: ScenarioScript<StepCore>) -> Command { ("dial.turn", [0, -1]) }
    static func accessibilityPrelude(_ script: ScenarioScript<StepCore>) -> [Command] {
        [("settings.clues", [1]), ("settings.tutorial", [1])]
    }
    static func zeroTickInjections(_ script: ScenarioScript<StepCore>) -> [Command] {
        [("dial.turn", [0, 0]), ("dial.turn", [0, 0.5])]
    }
    static func nanInjections(_ script: ScenarioScript<StepCore>) -> [Command] { [("dial.turn", [0, 0.5])] }
    static func negativeInjections(_ script: ScenarioScript<StepCore>) -> [Command] { [("level.open", [-1])] }
    static func excessInjections(_ script: ScenarioScript<StepCore>) -> [Command] {
        [("dial.turn", [Double(script.core.level), 1])]
    }

    static func open(_ script: inout ScenarioScript<StepCore>, _ number: Int) {
        script.send("level.open", [Double(number)], expect: .accepted)
    }
    static func win(_ script: inout ScenarioScript<StepCore>, _ number: Int, firstSteps: Int, gap: Int) {
        script.require(script.core.level == number)
        for index in 0..<number {
            script.send("dial.turn", [0, 1], steps: index == 0 ? firstSteps : gap, expect: .accepted)
        }
        script.send("play.commit", expect: .accepted)
        script.require(script.core.outcome?.code == solvedCode)
    }
    static func reach(_ script: inout ScenarioScript<StepCore>, _ number: Int) {
        script.require((1...ArchivedScenarioPlan.reachableLevels).contains(number))
        for previous in 1..<max(number, 1) {
            if previous > 1 { open(&script, previous) }
            win(&script, previous, firstSteps: 1, gap: 1)
        }
        open(&script, number)
    }
    static func playInput(_ script: inout ScenarioScript<StepCore>) {
        script.send("dial.turn", [0, 1], steps: 10, expect: .accepted)
        script.send("dial.turn", [0, 1], steps: 10, expect: .accepted)
        script.send("play.undo", steps: 10, expect: .accepted)
        script.require(script.core.outcome == nil)
    }
    static func playRejections(_ script: inout ScenarioScript<StepCore>) {
        let rejections: [Command] = [("dial.turn", [1, 1]), ("dial.turn", [0, 0]), ("play.undo", []),
                                     ("play.redo", []), ("level.open", [2]), ("settings.clues", [3])]
        for command in rejections { script.send(command.control, command.values, steps: 0, expect: .refused) }
    }
    static func fail(_ script: inout ScenarioScript<StepCore>) {
        script.send("dial.turn", [0, -1], expect: .accepted)
        script.send("play.commit", expect: .accepted)
        script.require(script.core.outcome?.code == "level-failed")
    }
    static func watch(_ script: inout ScenarioScript<StepCore>, _ number: Int) {
        script.require(script.core.outcome?.code == solvedCode && script.core.level == number)
    }
    static func sweep(_ script: inout ScenarioScript<StepCore>, firstSteps: Int) {
        script.send("dial.turn", [0, 9], steps: firstSteps, expect: .accepted)
        script.send("dial.turn", [0, -9], expect: .accepted)
    }
    static func setToTarget(_ script: inout ScenarioScript<StepCore>, _ number: Int) {
        script.send("dial.turn", [0, Double(number)], expect: .accepted)
        script.send("play.commit", expect: .accepted)
        script.require(script.core.outcome?.code == solvedCode)
    }
}

/// The test game as specified.
private enum PlainGame: StepGame { typealias Core = StepCore }

/// A game whose win never commits, so completion is not solved.
private enum UnsolvedGame: StepGame {
    typealias Core = StepCore
    static func win(_ script: inout ScenarioScript<StepCore>, _ number: Int, firstSteps: Int, gap: Int) {
        script.send("dial.turn", [0, 1], steps: firstSteps, expect: .accepted)
    }
}

/// A game whose nudge is refused by the core (a zero turn).
private enum RefusedNudgeGame: StepGame {
    typealias Core = StepCore
    static func nudge(_ script: ScenarioScript<StepCore>) -> Command { ("dial.turn", [0, 0]) }
}

/// A game without a plan.
private enum PlanlessGame: StepGame {
    typealias Core = StepCore
    static var plan: ArchivedScenarioPlan? { nil }
}

@Suite struct ArchivedScenarioBuilderTests {
    private typealias Builder = ArchivedScenarioBuilder<PlainGame>

    private static func id() throws -> ExperienceID { try #require(ExperienceID(rawValue: PlainGame.experienceID)) }

    @Test func theManifestHas141ScenariosInOrder() throws {
        let manifest = try #require(Builder.manifest(for: try Self.id()))
        #expect(manifest.kind == .game)
        #expect(manifest.round == 3)
        let standard = ["launch-first-frame", "input-response", "completion", "rejection", "save-restore", "reset",
                        "suspend-resume", "teardown-reentry", "cancel-prepare", "full-playthrough", "hero"]
        let names = standard + (1...80).map { ArchivedScenarioPlan.acceptanceName($0) }
            + (1...50).map { ArchivedScenarioPlan.faultName($0) }
        #expect(manifest.scenarios.count == 141)
        #expect(manifest.scenarios.map(\.name) == names)
        #expect(manifest.scenarios.allSatisfy { $0.seed == 0 })
        #expect(Builder.scenarios() == manifest.scenarios)
        let hero = try #require(manifest.scenarios.first { $0.name == "hero" })
        #expect(hero.expect.outcome == "level-solved")
        #expect(hero.expect.probes == PlainGame.frameProbes)
        #expect(manifest.scenarios.first { $0.name == "teardown-reentry" }?.cycles == 5)
    }

    @Test func anotherIdGivesNoManifest() throws {
        let other = try #require(ExperienceID(rawValue: "r03-g98.other-test"))
        #expect(Builder.manifest(for: other) == nil)
    }

    @Test func aBrokenMoveOrAMissingPlanGivesNoManifest() throws {
        let id = try Self.id()
        #expect(ArchivedScenarioBuilder<UnsolvedGame>.manifest(for: id) == nil)
        #expect(ArchivedScenarioBuilder<UnsolvedGame>.scenarios().isEmpty)
        #expect(ArchivedScenarioBuilder<RefusedNudgeGame>.manifest(for: id) == nil)
        #expect(ArchivedScenarioBuilder<RefusedNudgeGame>.acceptanceScenario(row: 1, id: id, initial: "") == nil)
        #expect(ArchivedScenarioBuilder<PlanlessGame>.manifest(for: id) == nil)
    }

    @Test func twoBuildsAreEqual() throws {
        let id = try Self.id()
        #expect(Builder.manifest(for: id) != nil)
        #expect(Builder.manifest(for: id) == Builder.manifest(for: id))
    }

    @Test func theAccessibilityPreludeComesBeforeTheWin() throws {
        let id = try Self.id()
        let initial = try #require(PlainGame.opening(id: id)?.digest())
        #expect(ArchivedScenarioPlan.condition(7) == "Accessibility")
        let spec = try #require(Builder.acceptanceScenario(row: 7, id: id, initial: initial))
        var reached = try #require(PlainGame.opening(id: id))
        PlainGame.reach(&reached, ArchivedScenarioPlan.analogLevel(7))
        let start = reached.entries.count
        let actions = spec.entries.map(\.action)
        #expect(actions[start] == ScriptedAction("settings.clues", [1]))
        #expect(actions[start + 1] == ScriptedAction("settings.tutorial", [1]))
        #expect(actions[start + 2] == ScriptedAction("dial.turn", [0, 1]))
        #expect(spec.entries.last?.action == ScriptedAction("play.commit"))
        #expect(spec.entries[start...].allSatisfy { $0.digest != nil })
        #expect(spec.expect.outcome == "level-solved")
    }

    @Test func theZeroTickInjectionsSpendTheCaseTicksFirst() throws {
        let id = try Self.id()
        let initial = try #require(PlainGame.opening(id: id)?.digest())
        for number in [3, 28] {
            #expect(ArchivedScenarioPlan.faultKind(number) == "invalid zero tick")
            let spec = try #require(Builder.faultScenario(number: number, id: id, initial: initial))
            var reached = try #require(PlainGame.opening(id: id))
            PlainGame.reach(&reached, ArchivedScenarioPlan.analogLevel(number))
            let injected = Array(spec.entries[reached.entries.count...])
            #expect(injected.map(\.steps) == [9 * number, 1])
            let expected = [ScriptedAction("dial.turn", [0, 0]), ScriptedAction("dial.turn", [0, 0.5])]
            #expect(injected.compactMap(\.action) == expected)
            #expect(injected.allSatisfy { $0.result != "accepted" && $0.digest != nil })
            #expect(spec.expect.finalDigest == reached.digest())
        }
    }
}
#endif
