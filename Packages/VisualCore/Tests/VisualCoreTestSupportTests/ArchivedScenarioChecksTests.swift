// ArchivedScenarioChecksTests — feature R03-G05-10 T-R03G0510-003 (agent B) (FR-R03G0510-012; research R2 lift P4;
// contract specs/r03-g05-10-implementation-lock-and-device-read/contracts/api.md, section "VisualCoreTestSupport").
// Written before the code it proves. `ArchivedScenarioChecks` on a test-only counter game (seed 0, five levels,
// level n solved by n turns of +1 and a commit, the solution kept and watchable, save schema 2 whose schema 1 named
// the position "pos"): the game passes every check, and one planted defect per check is named by that check — a
// wrong constant, a missing plan, a dropped or repeated name, another round or experience, a wrong seed, an
// undeclared control and an out-of-range value, a missing outcome, probe or digest, two differing replays and a
// wrong entry digest or outcome, a non-finite or too large encoding, a stale or missing committed file (rewritten
// only under UPDATE_SCENARIO_MANIFEST=1) and a wrong, misplaced or missing schema-1 example. The counter core is the
// kept-solution core of VisualCoreExperienceTests' ArchivedScenarioGameDefaultsTests, declared again here because
// test targets cannot share sources. Files go to the temporary directory only. No clock, no random source.
// T-R03G0710-030: the frame-probe and solved-code accessors return the game's statics; a dark backdrop pair of two
// distinct corners is recognised, one corner twice, another colour class and an extra or missing probe are refused.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import Testing
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreTestSupport

/// A step puzzle of five levels with kept solutions: `dial.turn [0, d]` moves the position by a whole d ≠ 0,
/// `play.commit` solves level n when the position is n (keeping its n turns and the commit) and unlocks the next,
/// `level.open [n]` opens an unlocked level fresh, `watch.start [n]` / `watch.step` / `watch.stop` step a kept
/// solution, `play.undo`/`play.redo`/`play.restart` work on the turns, `settings.*` change nothing digested. Its
/// save (schema 2) is `{"level", "position", "unlocked"}`; schema 1 named the position "pos".
private struct CounterCore: ExperienceCore, Equatable {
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

    static func == (lhs: CounterCore, rhs: CounterCore) -> Bool {
        lhs.level == rhs.level && lhs.unlocked == rhs.unlocked && lhs.position == rhs.position
            && lhs.history == rhs.history && lhs.future == rhs.future && lhs.committed == rhs.committed
            && lhs.kept == rhs.kept && lhs.watching?.level == rhs.watching?.level
            && lhs.watching?.index == rhs.watching?.index
    }

    static var migrations: MigrationChain {
        MigrationChain(currentVersion: 2, steps: [1: { object in
            var upgraded: [String: Any] = object
            upgraded["position"] = object["pos"] ?? 0
            upgraded["pos"] = nil
            return upgraded
        }])
    }
    static var controls: [ExperienceControl] {
        [ExperienceControl(id: "dial.turn", ranges: [0...0, -9...9]), ExperienceControl(id: "play.commit"),
         ExperienceControl(id: "play.undo"), ExperienceControl(id: "play.redo"), ExperienceControl(id: "play.restart"),
         ExperienceControl(id: "level.open", ranges: [1...100]),
         ExperienceControl(id: "watch.start", ranges: [1...100]),
         ExperienceControl(id: "watch.step"), ExperienceControl(id: "watch.stop"),
         ExperienceControl(id: "settings.tutorial", ranges: [0...1]),
         ExperienceControl(id: "settings.clues", ranges: [0...2])]
    }
    static func prepare(seed: UInt64) async throws -> CounterCore { CounterCore() }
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
    mutating func reset() { self = CounterCore() }
    func snapshotPayload() throws -> Data {
        try JSONSerialization.data(withJSONObject: ["level": level, "position": position, "unlocked": unlocked],
                                   options: [.sortedKeys])
    }
    static func restore(payload: Data, seed: UInt64) throws -> CounterCore {
        guard let object = try JSONSerialization.jsonObject(with: payload) as? [String: Any],
              let level = object["level"] as? Int, let position = object["position"] as? Int,
              let unlocked = object["unlocked"] as? Int else { throw CocoaError(.coderReadCorrupt) }
        var core: CounterCore = CounterCore()
        core.level = level
        core.position = position
        core.unlocked = unlocked
        return core
    }
    func writeDigest(into builder: inout DigestBuilder) throws(DigestError) {
        builder.add(level)
        builder.add(unlocked)
        builder.add(position)
        builder.add(committed == nil ? 0 : (committed == "level-solved" ? 1 : 2))
        builder.add(watching?.index ?? -1)
    }
    var outcome: ExperienceOutcome? { committed.flatMap { ExperienceOutcome(code: $0) } }
    /// The kept action count of the level whose id is `id` ("ct-00n").
    func keptCount(level id: String) -> Int? {
        guard id.hasPrefix("ct-"), let number = Int(id.dropFirst(3)) else { return nil }
        return kept[number]
    }
}

/// The values and moves of a test game on ``CounterCore`` (open, reach and watch are the defaults); the conforming
/// enums add or override single members.
private protocol CounterBase: ArchivedScenarioGame where Core == CounterCore {}

extension CounterBase {
    static var experienceID: String { "r03-g97.counter-checks" }
    static var manifestSeed: UInt64 { 0 }
    static var manifestRound: Int { 3 }
    static var playthroughLevels: [Int] { [1, 2, 3] }
    static var idleSteps: Int { 30 }
    static var reentryCycles: Int { 5 }
    static var plan: ArchivedScenarioPlan? {
        let seeds: [String] = (1...80).map { "000000000" + ArchivedScenarioPlan.padded($0, 3) }
        return ArchivedScenarioPlan(gameCode: "R03-G97", levelPrefix: "ct", seeds: seeds)
    }
    static var frameProbes: [String: String] { BackdropFrameProbes(.topLeft, .bottomLeft).probes }
    static var solvedCode: String { "level-solved" }

    static func opening(id: ExperienceID) -> ScenarioScript<CounterCore>? {
        ScenarioScript(id: id, core: CounterCore())
    }
    static func nudge(_ script: ScenarioScript<CounterCore>) -> Command { ("dial.turn", [0, 1]) }
    static func nudgeBack(_ script: ScenarioScript<CounterCore>) -> Command { ("dial.turn", [0, -1]) }
    static func accessibilityPrelude(_ script: ScenarioScript<CounterCore>) -> [Command] { [("settings.clues", [1])] }
    static func zeroTickInjections(_ script: ScenarioScript<CounterCore>) -> [Command] { [("dial.turn", [0, 0])] }
    static func nanInjections(_ script: ScenarioScript<CounterCore>) -> [Command] { [("dial.turn", [0, 0.5])] }
    static func negativeInjections(_ script: ScenarioScript<CounterCore>) -> [Command] { [("level.open", [-1])] }
    static func excessInjections(_ script: ScenarioScript<CounterCore>) -> [Command] { [("dial.turn", [1, 1])] }

    static func win(_ script: inout ScenarioScript<CounterCore>, _ number: Int, firstSteps: Int, gap: Int) {
        script.require(script.core.level == number)
        for index in 0..<number {
            script.send("dial.turn", [0, 1], steps: index == 0 ? firstSteps : gap, expect: .accepted)
        }
        script.send("play.commit", expect: .accepted)
        script.require(script.core.outcome?.code == solvedCode)
    }
    static func playInput(_ script: inout ScenarioScript<CounterCore>) {
        script.send("dial.turn", [0, 1], steps: 10, expect: .accepted)
        script.send("play.undo", steps: 10, expect: .accepted)
    }
    static func playRejections(_ script: inout ScenarioScript<CounterCore>) {
        script.refuse("dial.turn", [0, 0])
        script.refuse("play.undo")
        script.refuse("level.open", [2])
        script.refuse("watch.start", [1])
        script.refuse("watch.step")
    }
    static func fail(_ script: inout ScenarioScript<CounterCore>) {
        script.send("dial.turn", [0, -1], expect: .accepted)
        script.send("play.commit", expect: .accepted)
    }
    static func sweep(_ script: inout ScenarioScript<CounterCore>, firstSteps: Int) {
        script.send("dial.turn", [0, 9], steps: firstSteps, expect: .accepted)
        script.send("dial.turn", [0, -9], expect: .accepted)
    }
    static func setToTarget(_ script: inout ScenarioScript<CounterCore>, _ number: Int) {
        script.send("dial.turn", [0, Double(number)], expect: .accepted)
        script.send("play.commit", expect: .accepted)
        script.require(script.core.outcome?.code == solvedCode)
    }
}

/// The counter game: the defaults plus its kept action count.
private enum CounterGame: CounterBase {
    typealias Core = CounterCore
    static func keptActionCount(_ core: CounterCore, level id: String) -> Int? { core.keptCount(level: id) }
}

/// A counter game with a planted round and idle-step count.
private enum OffGame: CounterBase {
    typealias Core = CounterCore
    static var manifestRound: Int { 4 }
    static var idleSteps: Int { 31 }
}

/// A counter game without an archived plan.
private enum NoPlanGame: CounterBase {
    typealias Core = CounterCore
    static var plan: ArchivedScenarioPlan? { nil }
}

/// The checks of the counter game.
private typealias Checks = ArchivedScenarioChecks<CounterGame>

/// The counter game's manifest, built once per test process.
private let counterManifest: ScenarioManifest? = {
    guard let id = ExperienceID(rawValue: CounterGame.experienceID) else { return nil }
    return CounterGame.manifest(for: id)
}()

/// `manifest` with the scenario named `name` replaced by `change(scenario)`.
private func changing(_ manifest: ScenarioManifest, _ name: String,
                      _ change: (ScenarioSpec) -> ScenarioSpec) -> ScenarioManifest {
    let scenarios: [ScenarioSpec] = manifest.scenarios.map { $0.name == name ? change($0) : $0 }
    return ScenarioManifest(experience: manifest.experience, kind: manifest.kind, round: manifest.round,
                            scenarios: scenarios)
}

/// `spec` with other entries, seed or expectations.
private func respec(_ spec: ScenarioSpec, seed: UInt64? = nil, entries: [ScenarioStep]? = nil,
                    expect: ScenarioExpectations? = nil) -> ScenarioSpec {
    ScenarioSpec(name: spec.name, seed: seed ?? spec.seed, entries: entries ?? spec.entries,
                 expect: expect ?? spec.expect, cycles: spec.cycles, seconds: spec.seconds)
}

/// `expect` with the outcome, probes or final digest replaced (`.some(nil)` clears one).
private func reexpect(_ expect: ScenarioExpectations, outcome: String?? = nil, probes: [String: String]?? = nil,
                      finalDigest: String?? = nil) -> ScenarioExpectations {
    ScenarioExpectations(initialDigest: expect.initialDigest, finalDigest: finalDigest ?? expect.finalDigest,
                         outcome: outcome ?? expect.outcome, probes: probes ?? expect.probes,
                         resetDigest: expect.resetDigest)
}

/// The schema-1 example of the counter game for `experience` with the position `pos`.
private func counterExample(pos: Int, experience: String = CounterGame.experienceID) -> MigrationExample? {
    let payload: Data = Data("{\"level\":1,\"pos\":\(pos),\"unlocked\":1}".utf8)
    return SchemaOneExample.migrationExample(CounterCore.self, experienceID: experience, payload: payload, seed: 0)
}

/// A file in the temporary directory, distinct per test and process; removed first.
private func temporaryFile(_ name: String) -> URL {
    let file: URL = FileManager.default.temporaryDirectory
        .appendingPathComponent("archived-scenario-checks-\(ProcessInfo.processInfo.processIdentifier)-\(name).json")
    try? FileManager.default.removeItem(at: file)
    return file
}

@Suite struct ArchivedScenarioChecksTests {
    private static func id() throws -> ExperienceID {
        try #require(ExperienceID(rawValue: CounterGame.experienceID))
    }
    private static func other() throws -> ExperienceID { try #require(ExperienceID(rawValue: "r03-g96.other-checks")) }
    private static let update: [String: String] = ["UPDATE_SCENARIO_MANIFEST": "1"]

    @Test func theCounterGamePassesEveryCheck() async throws {
        let id: ExperienceID = try Self.id()
        let file: URL = temporaryFile("pass")
        defer { try? FileManager.default.removeItem(at: file) }
        #expect(Checks.scenarioCount == 141)
        #expect(Checks.expectedNames().count == 141)
        #expect(Checks.gameCode(of: id) == "R03-G97")
        let example: MigrationExample? = counterExample(pos: 0)
        let written: [String] = await Checks.problems(id: id, controls: 11, prefix: "ct", firstSeed: "000000000001",
                                                      manifestPath: file, example: example, other: try Self.other(),
                                                      environment: Self.update)
        #expect(written.isEmpty, Comment(rawValue: "\(written)"))
        let again: [String] = await Checks.problems(id: id, controls: 11, prefix: "ct", firstSeed: "000000000001",
                                                    manifestPath: file, example: example, other: try Self.other(),
                                                    environment: [:])
        #expect(again.isEmpty, Comment(rawValue: "\(again)"))
        let manifest: ScenarioManifest = try #require(counterManifest)
        var sliced: [String] = []
        for slice in 0..<3 { sliced += await Checks.replays(manifest, id: id, slice: slice, of: 3) }
        #expect(sliced.isEmpty, Comment(rawValue: "\(sliced)"))
    }

    @Test func theConstantsNameEachWrongValue() throws {
        let id: ExperienceID = try Self.id()
        let off: [String] = ArchivedScenarioChecks<OffGame>.constants(id: id, controls: 11, prefix: "ct",
                                                                      firstSeed: "000000000001")
        #expect(off == ["manifest round 4, expected 3", "idle steps 31, expected 30"])
        let wrong: [String] = Checks.constants(id: id, controls: 12, prefix: "zz", firstSeed: "000000000002")
        #expect(wrong.contains("11 controls, expected 12"))
        #expect(wrong.contains("level prefix ct, expected zz"))
        #expect(wrong.contains("level 1 id ct-001, expected zz-001"))
        #expect(wrong.contains { $0.hasPrefix("title: R03-G97-S001 Load/reset") })
        let otherID: [String] = Checks.constants(id: try Self.other(), controls: 11, prefix: "ct",
                                                 firstSeed: "000000000001")
        #expect(otherID.contains("experience id r03-g97.counter-checks, expected r03-g96.other-checks"))
        #expect(otherID.contains("game code R03-G97, expected R03-G96"))
    }

    @Test func aMissingPlanIsNamedByTheTitlesAndTheConstants() throws {
        #expect(ArchivedScenarioChecks<NoPlanGame>.titles() == ["no archived plan"])
        let constants: [String] = ArchivedScenarioChecks<NoPlanGame>.constants(id: try Self.id(), controls: 11,
                                                                               prefix: "ct", firstSeed: "")
        #expect(constants == ["no archived plan"])
        #expect(Checks.titles().isEmpty)
    }

    @Test func aDroppedOrRepeatedNameIsNamed() throws {
        let manifest: ScenarioManifest = try #require(counterManifest)
        let dropped: ScenarioManifest = ScenarioManifest(experience: manifest.experience, kind: .game, round: 3,
                                                         scenarios: Array(manifest.scenarios.dropLast()))
        let droppedProblems: [String] = Checks.names(dropped)
        #expect(droppedProblems.contains("140 scenarios, expected 141"))
        #expect(droppedProblems.contains { $0.hasPrefix("names: ") })
        #expect(droppedProblems.contains("80 acceptance, 49 fault and 9 standard scenarios"))
        let hero: ScenarioSpec = try #require(manifest.scenarios.first { $0.name == "hero" })
        let twice: ScenarioManifest = changing(manifest, "fault-50") { _ in hero }
        #expect(Checks.names(twice).contains("the names are unique"))
        #expect(Checks.names(manifest).isEmpty)
    }

    @Test func anotherRoundOrExperienceIsNamed() throws {
        let manifest: ScenarioManifest = try #require(counterManifest)
        let id: ExperienceID = try Self.id()
        let other: ExperienceID = try Self.other()
        let roundTwo: ScenarioManifest = ScenarioManifest(experience: id, kind: .game, round: 2,
                                                          scenarios: manifest.scenarios)
        #expect(Checks.validity(roundTwo, id: id, other: other) == ["kind game, round 2, expected game, round 3"])
        let elsewhere: [String] = Checks.validity(manifest, id: other, other: other)
        #expect(elsewhere == ["experience r03-g97.counter-checks, expected r03-g96.other-checks"])
        #expect(Checks.validity(manifest, id: id, other: id) == ["a manifest for r03-g97.counter-checks"])
        #expect(Checks.validity(manifest, id: id, other: other).isEmpty)
    }

    @Test func aWrongSeedAnUndeclaredControlAndAnOutOfRangeValueAreNamed() throws {
        let manifest: ScenarioManifest = try #require(counterManifest)
        let seeded: ScenarioManifest = changing(manifest, "reset") { respec($0, seed: 7) }
        #expect(Checks.declaredControls(seeded) == ["reset seed"])
        let planted: [ScenarioStep] = [ScenarioStep(steps: 1, action: ScriptedAction("dial.spin", [1])),
                                       ScenarioStep(steps: 1, action: ScriptedAction("dial.turn", [0, 12])),
                                       ScenarioStep(steps: 1, action: ScriptedAction("level.open", [1, 2])),
                                       ScenarioStep(steps: 0, action: ScriptedAction("dial.turn", [5, 5]),
                                                    result: "rule.no-turn")]
        let wrong: ScenarioManifest = changing(manifest, "suspend-resume") { respec($0, entries: planted) }
        #expect(Checks.declaredControls(wrong) == ["suspend-resume: undeclared control dial.spin",
                                                   "suspend-resume dial.turn value 1: 12.0",
                                                   "suspend-resume level.open: 2 values"])
        #expect(Checks.declaredControls(manifest).isEmpty)
    }

    @Test func aMissingOutcomeProbeOrDigestIsNamed() throws {
        let manifest: ScenarioManifest = try #require(counterManifest)
        var planted: ScenarioManifest = changing(manifest, "completion") {
            respec($0, expect: reexpect($0.expect, outcome: .some(nil)))
        }
        planted = changing(planted, "hero") { respec($0, expect: reexpect($0.expect, probes: .some(["a": "dark"]))) }
        planted = changing(planted, "acceptance-01") {
            respec($0, expect: reexpect($0.expect, finalDigest: .some(nil)))
        }
        planted = changing(planted, "rejection") { spec in
            respec(spec, entries: spec.entries.map {
                ScenarioStep(steps: $0.steps, action: $0.action, result: "accepted", digest: $0.digest)
            })
        }
        let problems: [String] = Checks.declarations(planted)
        #expect(problems.contains("completion outcome"))
        #expect(problems.contains("hero probes are backdrop classes"))
        #expect(problems.contains("acceptance-01 has a final digest"))
        #expect(problems.contains("rejection refuses every action"))
        #expect(Checks.declarations(manifest).isEmpty)
    }

    @Test func replaysThatDifferOrMissTheirExpectationsAreNamed() async throws {
        let manifest: ScenarioManifest = try #require(counterManifest)
        let id: ExperienceID = try Self.id()
        let completion: ScenarioSpec = try #require(manifest.scenarios.first { $0.name == "completion" })
        let first: ArchivedScenarioReplay = try await Checks.replay(completion, id: id)
        var second: ArchivedScenarioReplay = first
        second.results[0] = "rule.planted"
        #expect(Checks.compare(first, second, with: completion) == ["completion: two replays differ"])
        #expect(Checks.compare(first, first, with: completion).isEmpty)
        let entries: [ScenarioStep] = completion.entries.enumerated().map { index, entry in
            index == 0 ? ScenarioStep(steps: entry.steps, action: entry.action, result: entry.result,
                                      digest: String(repeating: "0", count: 64)) : entry
        }
        let planted: ScenarioManifest = changing(manifest, "completion") {
            respec($0, entries: entries, expect: reexpect($0.expect, outcome: .some("level-failed")))
        }
        let index: Int = try #require(planted.scenarios.firstIndex { $0.name == "completion" })
        let problems: [String] = await Checks.replays(planted, id: id, slice: index, of: planted.scenarios.count)
        #expect(problems == ["completion entry 1 digest: \(first.entryDigests[0])", "completion outcome: level-solved"])
    }

    @Test func aTooLargeOrNonFiniteManifestIsNamed() throws {
        let manifest: ScenarioManifest = try #require(counterManifest)
        let size: Int = manifest.encoded().count
        #expect(Checks.encoding(manifest, limit: 100) == ["\(size) bytes"])
        let nonFinite: ScenarioManifest = changing(manifest, "reset") {
            respec($0, entries: [ScenarioStep(steps: 1, action: ScriptedAction("dial.turn", [0, .nan]))])
        }
        #expect(Checks.encoding(nonFinite) == ["every action value is finite"])
        #expect(Checks.encoding(manifest).isEmpty)
    }

    @Test func theCommittedFileIsRewrittenOnlyUnderTheUpdateVariable() throws {
        let manifest: ScenarioManifest = try #require(counterManifest)
        let file: URL = temporaryFile("committed")
        defer { try? FileManager.default.removeItem(at: file) }
        #expect(Checks.committedFile(manifest, at: file, environment: [:]) == ["cannot read \(file.lastPathComponent)"])
        try Data("{}\n".utf8).write(to: file)
        #expect(Checks.committedFile(manifest, at: file, environment: ["UPDATE_SCENARIO_MANIFEST": "0"])
                == ["run with UPDATE_SCENARIO_MANIFEST=1 and commit the file",
                    "the committed file reads back as the manifest"])
        #expect(try Data(contentsOf: file) == Data("{}\n".utf8), "only UPDATE_SCENARIO_MANIFEST=1 rewrites it")
        #expect(Checks.committedFile(manifest, at: file, environment: Self.update).isEmpty)
        let regenerated: Data = try #require(Checks.regenerated(manifest))
        #expect(try Data(contentsOf: file) == regenerated)
        #expect(regenerated.last == UInt8(ascii: "\n"))
        let object: Any = try JSONSerialization.jsonObject(with: regenerated)
        let controls: [String]? = (object as? [String: Any])?["controls"] as? [String]
        #expect(controls == CounterCore.controls.map(\.id))
        #expect(Checks.committedFile(manifest, at: file, environment: [:]).isEmpty)
    }

    @Test func aWrongOrMissingSchemaOneExampleIsNamed() async throws {
        let id: ExperienceID = try Self.id()
        #expect(await Checks.schemaExample(nil, id: id) == ["no schema-1 example"])
        #expect(await Checks.schemaExample(counterExample(pos: 0), id: id).isEmpty)
        let moved: [String] = await Checks.schemaExample(counterExample(pos: 3), id: id)
        #expect(moved.count == 2, Comment(rawValue: "\(moved)"))
        #expect(moved.first?.hasPrefix("expected: ") == true)
        #expect(moved.last?.hasPrefix("restored: ") == true)
        let good: MigrationExample = try #require(counterExample(pos: 0))
        let versionTwo: MigrationExample = MigrationExample(version: 2, snapshot: good.snapshot,
                                                            expectedDigest: good.expectedDigest)
        let wrongVersion: [String] = await Checks.schemaExample(versionTwo, id: id)
        #expect(wrongVersion.first == "example version 2, expected 1")
        #expect(wrongVersion.contains("version 2: not an earlier version (current is 2)"))
        let elsewhere: MigrationExample? = counterExample(pos: 0, experience: "r03-g96.other-checks")
        let foreign: [String] = await Checks.schemaExample(elsewhere, id: id)
        #expect(foreign.first == "a snapshot of r03-g96.other-checks, expected r03-g97.counter-checks")
    }

    @Test func theDeclaredProbesAndSolvedCodeAreTheGamesStatics() {
        let probes: [String: String] = Checks.declaredProbes(CounterGame.self)
        #expect(probes == CounterGame.frameProbes)
        #expect(probes == ["backdrop-top-left": "dark", "backdrop-bottom-left": "dark"])
        #expect(ArchivedScenarioChecks.declaredProbes(OffGame.self) == OffGame.frameProbes)
        #expect(Checks.declaredSolvedCode(CounterGame.self) == CounterGame.solvedCode)
        #expect(ArchivedScenarioChecks.declaredSolvedCode(NoPlanGame.self) == "level-solved")
    }

    @Test func aDarkBackdropPairOfTwoDistinctCornersIsRecognised() {
        let leftEdge: [String: String] = BackdropFrameProbes(.topLeft, .bottomLeft).probes
        let diagonal: [String: String] = BackdropFrameProbes(.topRight, .bottomLeft, colorClass: .dark).probes
        #expect(Checks.isDarkBackdropPair(leftEdge))
        #expect(Checks.isDarkBackdropPair(diagonal))
        #expect(Checks.isDarkBackdropPair(["backdrop-bottom-right": "dark", "backdrop-top-left": "dark"]))
    }

    @Test func aSameCornerAnotherClassOrAnExtraOrMissingProbeIsRefused() {
        // One corner twice cannot be built (`BackdropFrameProbes.probes` is a literal that traps on a repeated key);
        // its probe set would be the single entry refused below.
        #expect(!Checks.isDarkBackdropPair(BackdropFrameProbes(.topLeft, .bottomRight, colorClass: .light).probes))
        #expect(!Checks.isDarkBackdropPair(["backdrop-top-left": "dark", "backdrop-top-right": "light"]))
        var extra: [String: String] = BackdropFrameProbes(.topLeft, .bottomLeft).probes
        extra["backdrop-top-right"] = "dark"
        #expect(!Checks.isDarkBackdropPair(extra))
        var renamed: [String: String] = BackdropFrameProbes(.topLeft, .bottomLeft).probes
        renamed["scene-centre"] = "dark"
        #expect(!Checks.isDarkBackdropPair(renamed))
        #expect(!Checks.isDarkBackdropPair(["backdrop-top-left": "dark"]))
        #expect(!Checks.isDarkBackdropPair(["top-left": "dark", "bottom-left": "dark"]))
        #expect(!Checks.isDarkBackdropPair([:]))
    }
}
#endif
