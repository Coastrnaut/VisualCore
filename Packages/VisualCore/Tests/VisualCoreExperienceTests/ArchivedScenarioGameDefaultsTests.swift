// ArchivedScenarioGameDefaultsTests — feature R03-G04-10 T-R03G0410-002 (agent A) (research R2 L2; contract
// specs/r03-g04-10-implementation-lock-and-device-read/contracts/api.md): the default members of
// `ArchivedScenarioGame` (`scenarios()`, `manifest(for:)`, `open`, `reach`, `watch`, `levelID(number:)`) and
// `ScenarioScript.refuse` give the same manifest, entry for entry, as members written the way Harmonic Helix, Ripple
// Clockwork and Prism Symphony wrote them. A tiny kept-solution core (five levels, level n solved by n turns of +1 and
// a commit, the solution kept and watchable) proves the equality, the Replay row's watch entries, nil on another id,
// that a game's own member wins over the default and that the default kept count (nil) fails closed. Seed 0, no clock.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import Testing
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCorePersistence

/// A step puzzle of five levels with kept solutions: `dial.turn [0, d]` moves the position by a whole d ≠ 0,
/// `play.commit` solves level n when the position is n (keeping its n turns and the commit) and unlocks the next,
/// `level.open [n]` opens an unlocked level fresh, `watch.start [n]` / `watch.step` / `watch.stop` step a kept
/// solution, `play.undo`/`play.redo`/`play.restart` work on the turns, `settings.*` change nothing digested.
private struct KeptCore: ExperienceCore, Equatable {
    var level = 1
    var unlocked = 1
    var position = 0
    var history: [Int] = []
    var future: [Int] = []
    var committed: String?
    var kept: [Int: Int] = [:]
    var watching: (level: Int, index: Int)?
    var tutorial = 1
    var clues = 0

    static func == (lhs: KeptCore, rhs: KeptCore) -> Bool {
        lhs.level == rhs.level && lhs.unlocked == rhs.unlocked && lhs.position == rhs.position
            && lhs.history == rhs.history && lhs.future == rhs.future && lhs.committed == rhs.committed
            && lhs.kept == rhs.kept && lhs.watching?.level == rhs.watching?.level
            && lhs.watching?.index == rhs.watching?.index
    }

    static var migrations: MigrationChain { MigrationChain(currentVersion: 1) }
    static var controls: [ExperienceControl] {
        [ExperienceControl(id: "dial.turn", ranges: [0...0, -9...9]), ExperienceControl(id: "play.commit"),
         ExperienceControl(id: "play.undo"), ExperienceControl(id: "play.redo"), ExperienceControl(id: "play.restart"),
         ExperienceControl(id: "level.open", ranges: [1...100]),
         ExperienceControl(id: "watch.start", ranges: [1...100]),
         ExperienceControl(id: "watch.step"), ExperienceControl(id: "watch.stop"),
         ExperienceControl(id: "settings.tutorial", ranges: [0...1]),
         ExperienceControl(id: "settings.clues", ranges: [0...2])]
    }
    static func prepare(seed: UInt64) async throws -> KeptCore { KeptCore() }
    mutating func update(step: Int) {}
    mutating func apply(_ action: ExperienceAction) -> ActionResult {
        let values: [Double] = action.values
        guard values.allSatisfy({ $0 == $0.rounded() }) else { return .rejected(.rule(code: "not-whole")) }
        if action.control.hasPrefix("watch.") { return watch(action.control, values) }
        guard watching == nil else { return .rejected(.rule(code: "watching")) }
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
            if position == level {
                unlocked = max(unlocked, level + 1)
                kept[level] = history.count + 1
            }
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
    mutating func watch(_ control: String, _ values: [Double]) -> ActionResult {
        switch control {
        case "watch.start":
            guard watching == nil, kept[Int(values[0])] != nil else { return .rejected(.rule(code: "no-kept")) }
            watching = (Int(values[0]), 0)
        case "watch.step":
            guard let now = watching, now.index < kept[now.level] ?? 0 else {
                return .rejected(.rule(code: "watch-end"))
            }
            watching = (now.level, now.index + 1)
        default:   // watch.stop
            guard watching != nil else { return .rejected(.rule(code: "not-watching")) }
            watching = nil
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
    mutating func reset() { self = KeptCore() }
    func snapshotPayload() throws -> Data { Data() }
    static func restore(payload: Data, seed: UInt64) throws -> KeptCore { KeptCore() }
    func writeDigest(into builder: inout DigestBuilder) throws(DigestError) {
        builder.add(level)
        builder.add(unlocked)
        builder.add(position)
        builder.add(committed == nil ? 0 : (committed == "level-solved" ? 1 : 2))
        builder.add(watching?.index ?? -1)
    }
    var outcome: ExperienceOutcome? { committed.flatMap { ExperienceOutcome(code: $0) } }
    /// The kept action count of the level whose id is `id` ("kt-00n").
    func keptCount(level id: String) -> Int? {
        guard id.hasPrefix("kt-"), let number = Int(id.dropFirst(3)) else { return nil }
        return kept[number]
    }
}

/// The values and the game-specific moves of a test game on ``KeptCore``, without open, reach and watch (which the
/// defaults supply); the conforming enums add or override single members.
private protocol KeptGame: ArchivedScenarioGame where Core == KeptCore {}

extension KeptGame {
    static var experienceID: String { "r03-g99.defaults-test" }
    static var manifestSeed: UInt64 { 0 }
    static var manifestRound: Int { 3 }
    static var playthroughLevels: [Int] { [1, 2, 3] }
    static var idleSteps: Int { 30 }
    static var reentryCycles: Int { 5 }
    static var plan: ArchivedScenarioPlan? {
        let seeds: [String] = (1...80).map { "000000000" + ArchivedScenarioPlan.padded($0, 3) }
        return ArchivedScenarioPlan(gameCode: "R03-G99", levelPrefix: "kt", seeds: seeds)
    }
    static var frameProbes: [String: String] { BackdropFrameProbes(.topLeft, .bottomLeft).probes }
    static var solvedCode: String { "level-solved" }

    static func opening(id: ExperienceID) -> ScenarioScript<KeptCore>? { ScenarioScript(id: id, core: KeptCore()) }
    static func nudge(_ script: ScenarioScript<KeptCore>) -> Command { ("dial.turn", [0, 1]) }
    static func nudgeBack(_ script: ScenarioScript<KeptCore>) -> Command { ("dial.turn", [0, -1]) }
    static func accessibilityPrelude(_ script: ScenarioScript<KeptCore>) -> [Command] { [("settings.clues", [1])] }
    static func zeroTickInjections(_ script: ScenarioScript<KeptCore>) -> [Command] { [("dial.turn", [0, 0])] }
    static func nanInjections(_ script: ScenarioScript<KeptCore>) -> [Command] { [("dial.turn", [0, 0.5])] }
    static func negativeInjections(_ script: ScenarioScript<KeptCore>) -> [Command] { [("level.open", [-1])] }
    static func excessInjections(_ script: ScenarioScript<KeptCore>) -> [Command] { [("dial.turn", [1, 1])] }

    static func win(_ script: inout ScenarioScript<KeptCore>, _ number: Int, firstSteps: Int, gap: Int) {
        script.require(script.core.level == number)
        for index in 0..<number {
            script.send("dial.turn", [0, 1], steps: index == 0 ? firstSteps : gap, expect: .accepted)
        }
        script.send("play.commit", expect: .accepted)
        script.require(script.core.outcome?.code == solvedCode)
    }
    static func playInput(_ script: inout ScenarioScript<KeptCore>) {
        script.send("dial.turn", [0, 1], steps: 10, expect: .accepted)
        script.send("play.undo", steps: 10, expect: .accepted)
    }
    static func playRejections(_ script: inout ScenarioScript<KeptCore>) {
        script.refuse("dial.turn", [0, 0])
        script.refuse("play.undo")
        script.refuse("level.open", [2])
        script.refuse("watch.start", [1])
        script.refuse("watch.step")
    }
    static func fail(_ script: inout ScenarioScript<KeptCore>) {
        script.send("dial.turn", [0, -1], expect: .accepted)
        script.send("play.commit", expect: .accepted)
    }
    static func sweep(_ script: inout ScenarioScript<KeptCore>, firstSteps: Int) {
        script.send("dial.turn", [0, 9], steps: firstSteps, expect: .accepted)
        script.send("dial.turn", [0, -9], expect: .accepted)
    }
    static func setToTarget(_ script: inout ScenarioScript<KeptCore>, _ number: Int) {
        script.send("dial.turn", [0, Double(number)], expect: .accepted)
        script.send("play.commit", expect: .accepted)
        script.require(script.core.outcome?.code == solvedCode)
    }
}

/// The script extension of a game written before the defaults, as Helix, Ripple and Prism wrote it.
extension ScenarioScript where Core == KeptCore {
    mutating func explicitOpen(_ number: Int) {
        send("level.open", [Double(number)], expect: .accepted)
    }
    mutating func explicitReach(_ number: Int) {
        guard (1...ArchivedScenarioPlan.reachableLevels).contains(number) else {
            require(false)
            return
        }
        for previous in 1..<number {
            if previous > 1 { explicitOpen(previous) }
            ExplicitGame.win(&self, previous, firstSteps: 1, gap: 1)
        }
        explicitOpen(number)
    }
    mutating func explicitWatch(_ number: Int) {
        guard let count = core.keptCount(level: "kt-" + ArchivedScenarioPlan.padded(number, 3)) else {
            require(false)
            return
        }
        send("watch.start", [Double(number)], expect: .accepted)
        for _ in 0..<count { send("watch.step", expect: .accepted) }
        send("watch.step", expect: .refused)
        send("watch.stop", expect: .accepted)
    }
}

/// A game with its own forwarders and moves, as the three games have them today.
private enum ExplicitGame: KeptGame {
    typealias Core = KeptCore
    static func scenarios() -> [ScenarioSpec] { ArchivedScenarioBuilder<ExplicitGame>.scenarios() }
    static func manifest(for id: ExperienceID) -> ScenarioManifest? {
        ArchivedScenarioBuilder<ExplicitGame>.manifest(for: id)
    }
    static func open(_ script: inout ScenarioScript<Core>, _ number: Int) { script.explicitOpen(number) }
    static func reach(_ script: inout ScenarioScript<Core>, _ number: Int) { script.explicitReach(number) }
    static func watch(_ script: inout ScenarioScript<Core>, _ number: Int) { script.explicitWatch(number) }
}

/// A game that adopts the defaults: it supplies only the kept action count.
private enum DefaultGame: KeptGame {
    typealias Core = KeptCore
    static func keptActionCount(_ core: KeptCore, level id: String) -> Int? { core.keptCount(level: id) }
}

/// A game that keeps the default watch but forgets the kept action count.
private enum NoKeptCountGame: KeptGame { typealias Core = KeptCore }

/// A game whose own reach (refusing every level) must win over the default.
private enum OwnReachGame: KeptGame {
    typealias Core = KeptCore
    static func keptActionCount(_ core: KeptCore, level id: String) -> Int? { core.keptCount(level: id) }
    static func reach(_ script: inout ScenarioScript<Core>, _ number: Int) { script.require(false) }
}

@Suite struct ArchivedScenarioGameDefaultsTests {
    private static func id() throws -> ExperienceID { try #require(ExperienceID(rawValue: DefaultGame.experienceID)) }

    @Test func theDefaultsGiveTheExplicitManifest() throws {
        let id = try Self.id()
        let explicit = try #require(ExplicitGame.manifest(for: id))
        let defaulted = try #require(DefaultGame.manifest(for: id))
        #expect(explicit.scenarios.count == 141)
        #expect(defaulted == explicit)
        #expect(DefaultGame.scenarios() == explicit.scenarios)
        #expect(DefaultGame.scenarios() == ArchivedScenarioBuilder<DefaultGame>.scenarios())
        for (left, right) in zip(defaulted.scenarios, explicit.scenarios) {
            #expect(left.entries == right.entries, "\(left.name)")
            #expect(left.expect == right.expect, "\(left.name)")
        }
    }

    @Test func theDefaultWatchStepsTheKeptSolutionToItsEnd() throws {
        let id = try Self.id()
        let row = try #require((1...80).first { ArchivedScenarioPlan.condition($0) == "Replay" })
        let number = ArchivedScenarioPlan.analogLevel(row)
        var script = try #require(DefaultGame.opening(id: id))
        DefaultGame.reach(&script, number)
        DefaultGame.win(&script, number, firstSteps: 1, gap: 1)
        let start = script.entries.count
        DefaultGame.watch(&script, number)
        let watched = script.entries[start...].map(\.action)
        let expected = [ScriptedAction("watch.start", [Double(number)])]
            + Array(repeating: ScriptedAction("watch.step"), count: number + 2)
            + [ScriptedAction("watch.stop")]
        #expect(watched == expected)
        #expect(script.entries.last?.result == "accepted")
        #expect(script.entries[script.entries.count - 2].result != "accepted")
        #expect(!script.broken)
    }

    @Test func theDefaultLevelIDIsThePlans() {
        #expect(DefaultGame.levelID(number: 1) == "kt-001")
        #expect(DefaultGame.levelID(number: 42) == "kt-042")
    }

    @Test func theDefaultReachRefusesAnUnreachableLevel() throws {
        var script = try #require(DefaultGame.opening(id: try Self.id()))
        DefaultGame.reach(&script, ArchivedScenarioPlan.reachableLevels + 1)
        #expect(script.broken)
        #expect(script.entries.isEmpty)
    }

    @Test func anotherIdGivesNoManifest() throws {
        let other = try #require(ExperienceID(rawValue: "r03-g98.other-test"))
        #expect(DefaultGame.manifest(for: other) == nil)
    }

    @Test func aGamesOwnMemberWinsAndTheDefaultKeptCountFailsClosed() throws {
        let id = try Self.id()
        #expect(OwnReachGame.manifest(for: id) == nil)
        #expect(NoKeptCountGame.keptActionCount(KeptCore(), level: "kt-001") == nil)
        #expect(NoKeptCountGame.manifest(for: id) == nil)
        #expect(NoKeptCountGame.scenarios().isEmpty)
    }

    @Test func refuseSendsARefusedEntryAtZeroSteps() throws {
        var script = try #require(DefaultGame.opening(id: try Self.id()))
        script.refuse("dial.turn", [0, 0])
        script.refuse("play.undo")
        #expect(script.entries.map(\.steps) == [0, 0])
        #expect(script.entries.map(\.action) == [ScriptedAction("dial.turn", [0, 0]), ScriptedAction("play.undo")])
        #expect(script.entries.allSatisfy { $0.result != "accepted" })
        #expect(!script.broken)
        script.refuse("dial.turn", [0, 1])
        #expect(script.broken)
    }
}
#endif
