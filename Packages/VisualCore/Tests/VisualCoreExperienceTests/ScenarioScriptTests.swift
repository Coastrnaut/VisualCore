// ScenarioScriptTests — feature R03-G02-10 T-R03G0210-003 (FR-R03G0210-012; contract
// specs/r03-g02-10-implementation-lock-and-device-read/contracts/api.md): a scenario script plays a core as the
// engine does. `send` runs the steps, validates against the declared controls (an undeclared or out-of-range action
// gets the validator's code), applies on a copy kept only when accepted, records the result and (while recording)
// the digest, and marks the script broken on a contradicted expectation; `idleUnchanged` and `refusedInjection` keep
// the digest; a broken script gives no spec; two identical scripts give equal specs.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import Testing
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCorePersistence

/// A counter: `count.add [1…3]` adds a whole amount up to 5 (more is refused `action.rule.full`); `count.poison`
/// makes the digest unwritable. Reports `counter-full` at 5. `update(step:)` counts updates outside the digest.
private struct CounterCore: ExperienceCore, Codable, Equatable {
    var count = 0
    var lastActionStep = -1
    var poisoned = false
    var updates = 0
    static var migrations: MigrationChain { MigrationChain(currentVersion: 1) }
    static var controls: [ExperienceControl] {
        [ExperienceControl(id: "count.add", ranges: [1...3]), ExperienceControl(id: "count.poison")]
    }
    static func prepare(seed: UInt64) async throws -> CounterCore { CounterCore() }
    mutating func update(step: Int) { updates += 1 }
    mutating func apply(_ action: ExperienceAction) -> ActionResult {
        if action.control == "count.poison" {
            poisoned = true
            return .accepted
        }
        let amount = Int(action.values[0])
        guard count + amount <= 5 else { return .rejected(.rule(code: "full")) }
        count += amount
        lastActionStep = action.step
        return .accepted
    }
    mutating func reset() { self = CounterCore() }
    func writeDigest(into builder: inout DigestBuilder) throws(DigestError) {
        builder.add(count)
        builder.add(lastActionStep)
        try builder.add(poisoned ? Double.nan : 0)
    }
    var outcome: ExperienceOutcome? { count == 5 ? ExperienceOutcome(code: "counter-full") : nil }
}

@Suite struct ScenarioScriptTests {
    private typealias Script = ScenarioScript<CounterCore>

    private static func script() throws -> Script {
        Script(id: try #require(ExperienceID(rawValue: "r03-g02.script-test")), core: CounterCore())
    }

    @Test func aFreshScriptIsEmptyAndWhole() throws {
        let script = try Self.script()
        #expect(script.step == 0)
        #expect(script.entries.isEmpty)
        #expect(!script.recordsDigests)
        #expect(!script.broken)
        #expect(Script.acceptedCode == "accepted")
        #expect(script.digest()?.count == 64)
    }

    @Test func anAcceptedActionRunsItsStepsAndIsRecorded() throws {
        var script = try Self.script()
        let result = script.send("count.add", [2], steps: 3, expect: .accepted)
        #expect(result == "accepted")
        #expect(script.step == 3)
        #expect(script.core.updates == 3)
        #expect(script.core.count == 2)
        #expect(script.core.lastActionStep == 3)
        let entry = ScenarioStep(steps: 3, action: ScriptedAction("count.add", [2]), result: "accepted")
        #expect(script.entries == [entry])
        #expect(!script.broken)
    }

    @Test func malformedActionsGetTheValidatorsCodeAndChangeNothing() throws {
        var script = try Self.script()
        let before = script.digest()
        let cases: [(String, [Double], String)] = [
            ("count.sub", [1], "action.unknown-control"),
            ("count.add", [4], "action.out-of-range"),
            ("count.add", [], "action.wrong-value-count"),
            ("count.add", [Double.nan], "action.non-finite"),
        ]
        for (control, values, code) in cases {
            #expect(script.send(control, values, steps: 0, expect: .refused) == code)
        }
        #expect(script.digest() == before)
        #expect(script.entries.map(\.result) == cases.map { $0.2 })
        #expect(!script.broken)
    }

    @Test func aCoreRefusalLeavesTheCoreAsItWas() throws {
        var script = try Self.script()
        script.send("count.add", [3], expect: .accepted)
        let kept = script.core
        #expect(script.send("count.add", [3], expect: .refused) == "action.rule.full")
        #expect(script.core.count == kept.count)
        #expect(script.core.lastActionStep == kept.lastActionStep)
        #expect(!script.broken)
    }

    @Test func aContradictedExpectationBreaksTheScript() throws {
        var accepted = try Self.script()
        accepted.send("count.add", [9], expect: .accepted)
        #expect(accepted.broken)
        var refused = try Self.script()
        refused.send("count.add", [1], expect: .refused)
        #expect(refused.broken)
        refused.send("count.add", [1], expect: .accepted)
        #expect(refused.broken)
    }

    @Test func recordedDigestsFollowEachActionAndAnUnwritableOneBreaks() throws {
        var script = try Self.script()
        script.recordsDigests = true
        script.send("count.add", [1], expect: .accepted)
        #expect(script.entries.last?.digest == script.digest())
        #expect(script.entries.last?.digest != nil)
        #expect(!script.broken)
        script.send("count.poison", expect: .accepted)
        #expect(script.entries.last?.digest == nil)
        #expect(script.broken)
    }

    @Test func idleStepsKeepTheDigestAndAreRecordedWithoutAction() throws {
        var script = try Self.script()
        script.send("count.add", [1], expect: .accepted)
        script.idleUnchanged(5)
        #expect(script.step == 6)
        #expect(script.entries.last == ScenarioStep(steps: 5))
        #expect(!script.broken)
    }

    @Test func aRefusedInjectionKeepsTheDigestAndAnAcceptedOneBreaks() throws {
        var script = try Self.script()
        script.refusedInjection("count.add", [0], steps: 2)
        #expect(script.entries.last?.result == "action.out-of-range")
        #expect(!script.broken)
        script.refusedInjection("count.add", [1], steps: 1)
        #expect(script.broken)
    }

    @Test func aSpecCarriesTheEntriesTheDigestsAndTheOutcome() throws {
        var script = try Self.script()
        let initial = try #require(script.digest())
        script.send("count.add", [3], expect: .accepted)
        script.send("count.add", [2], expect: .accepted)
        let probes = ["backdrop": "dark"]
        let spec = try #require(script.spec("completion", seed: 7, initial: initial, probes: probes))
        #expect(spec.name == "completion")
        #expect(spec.seed == 7)
        #expect(spec.entries == script.entries)
        #expect(spec.expect == ScenarioExpectations(initialDigest: initial, finalDigest: script.digest(),
                                                    outcome: "counter-full", probes: probes))
        #expect(script.expectations(initial: initial, probes: probes) == spec.expect)
    }

    @Test func aBrokenOrUnwritableScriptGivesNoSpec() throws {
        var broken = try Self.script()
        broken.require(false)
        #expect(broken.broken)
        #expect(broken.spec("broken", seed: 0, initial: "") == nil)
        var poisoned = try Self.script()
        poisoned.send("count.poison", expect: .accepted)
        #expect(!poisoned.broken)
        #expect(poisoned.expectations(initial: "") == nil)
        #expect(poisoned.spec("poisoned", seed: 0, initial: "") == nil)
    }

    @Test func twoIdenticalScriptsGiveEqualSpecs() throws {
        var specs: [ScenarioSpec] = []
        for _ in 0..<2 {
            var script = try Self.script()
            script.recordsDigests = true
            let initial = try #require(script.digest())
            script.send("count.add", [2], steps: 4, expect: .accepted)
            script.idleUnchanged(3)
            script.refusedInjection("count.add", [5], steps: 1)
            script.send("count.add", [1], expect: .accepted)
            specs.append(try #require(script.spec("determinism", seed: 1, initial: initial)))
        }
        #expect(specs[0] == specs[1])
    }
}
#endif
