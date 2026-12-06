// PuzzleSessionTestHostTests — feature R03-G06-06 T-R03G0606-044 (agent H): the shared presenter defaults of the
// round-three session-test hosts (`PuzzleSessionTestHosting`) on a plain main-actor host over the test-only tally
// puzzle (`TallyPuzzle.swift`) that logs every hook it is called through; the games' UIKit hosts are proven by their
// own simulator runs (their PROBE lines and transcripts unchanged).
// - `drain`: each output's feedback is presented before its play actions are applied, outputs in order, one `sync`
//   at the end; drained outputs are not delivered again.
// - `apply(_:)`: accepted clears the refusal text, then advances the tutorial, then the tick (no `sync`); a stale
//   action is refused with the engine's code, reported once, the digest unchanged.
// - `act`: the control goes through `sendControl`, accepted clears the refusal text, a refusal keeps it, both `sync`;
//   it is also the `PuzzleSessionHosting.act` witness of a host conforming to both protocols.
// - `checkpoint`: core digest, frame, accessibility in that order, one PROBE line equal to `probe(code: lastCode)`.
// - `controlID(identifier:prefix:)`: "scene-object-<id>" read, everything else nil.
// Explicit types, plain loops; no clock, no random source, no file access.
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreTestSupport

/// An output of the test host's imagined input view: feedback texts and play actions.
struct TallyTestOutput: Sendable, Equatable {
    /// The feedback texts; the last one becomes the refusal text.
    var feedback: [String]
    /// The play actions, in order.
    var moves: [TallyAction]
}

/// A plain host over a tally core that logs every hook of `PuzzleSessionTestHosting`; it also conforms to
/// `PuzzleSessionHosting`, whose `act` and `checkpoint` it takes from the shared defaults.
@MainActor final class TallyTestHost: PuzzleSessionTestHosting, PuzzleSessionHosting {
    /// The core and the tick of its last action.
    var driver: CoreDriver<TallyCore>
    var lastCode: String = "accepted"
    var refusalText: String? = nil
    var drainedOutputs: Int = 0
    /// The outputs the test appends, as an input view would.
    var recordedOutputs: [TallyTestOutput] = []
    /// Every hook called, in order.
    var events: [String] = []
    /// The PROBE lines logged.
    var probes: [String] = []

    /// A host over `core` at its play's tick.
    init(core: TallyCore) {
        self.driver = CoreDriver<TallyCore>(core: core, tick: core.playState.tick)
    }

    var core: TallyCore { driver.core }
    var shownText: String? { refusalText }
    var lastAnnouncement: String? { refusalText }
    var hasSelection: Bool { false }

    static func experienceAction(_ move: TallyAction) -> ExperienceAction {
        switch move {
        case .add(let amount, let tick):
            return ExperienceAction(control: "tally.add", values: [Double(amount)], step: tick)
        case .undo(let tick):
            return ExperienceAction(control: "play.undo", step: tick)
        case .redo(let tick):
            return ExperienceAction(control: "play.redo", step: tick)
        case .restart(let tick):
            return ExperienceAction(control: "play.restart", step: tick)
        case .commit(let tick):
            return ExperienceAction(control: "play.commit", step: tick)
        }
    }

    func moves(of output: TallyTestOutput) -> [TallyAction] {
        output.moves
    }

    func presentFeedback(of output: TallyTestOutput) {
        events.append("present \(output.feedback)")
        if let text = output.feedback.last { refusalText = text }
    }

    func applyToCore(_ action: ExperienceAction) -> ActionResult {
        events.append("core \(action.control)@\(action.step)")
        return driver.core.apply(action)
    }

    func advanceTick(after move: TallyAction) {
        events.append("tick \(move.tick)")
        driver.tick = max(driver.tick, move.tick)
    }

    func advanceTutorial(after move: TallyAction) {
        events.append("tutorial")
    }

    func reportRefusal(of move: TallyAction) {
        events.append("refused \(move.tick)")
        refusalText = "refused"
    }

    func sendControl(_ control: String, _ values: [Double]) -> ActionResult {
        events.append("control \(control)")
        return driver.act(control, values)
    }

    func sync() throws {
        events.append("sync")
    }

    func coreDigest() throws -> String {
        events.append("digest")
        return try driver.digest(domain: TallyFixture.experienceID)
    }

    func frameDigest(_ label: String) throws -> String {
        events.append("frame \(label)")
        return TallyGame.fingerprint(core.shown.state)
    }

    func accessibilityValue() -> String {
        events.append("a11y")
        return "status: \(refusalText ?? "")"
    }

    func logProbe(_ line: String) {
        probes.append(line)
    }

    func showRefusal(_ text: String) {
        refusalText = text
    }

    func finish(_ label: String) {
        events.append("finish \(label)")
    }
}

/// Sends `control` through the `PuzzleSessionHosting` requirement (the shared script's path).
@MainActor func actThroughSessionHosting<Host: PuzzleSessionHosting>(_ host: Host, _ control: String,
                                                                      _ values: [Double]) throws -> ActionResult {
    try host.act(control, values)
}

@Suite(.serialized) @MainActor struct PuzzleSessionTestHostTests {
    /// A fresh host over tl-001.
    static func host() async throws -> TallyTestHost {
        TallyTestHost(core: try await TallyCore.prepare(seed: 0))
    }

    @Test func drainPresentsThenAppliesInOrderAndSyncsOnce() async throws {
        let host: TallyTestHost = try await Self.host()
        let start: Int = host.driver.tick
        host.recordedOutputs.append(TallyTestOutput(feedback: ["first"], moves: [.add(amount: 1, tick: start + 1)]))
        host.recordedOutputs.append(TallyTestOutput(feedback: [], moves: [.add(amount: 2, tick: start + 2),
                                                                          .commit(tick: start + 3)]))
        try host.drain()
        let expected: [String] = [
            "present [\"first\"]", "core tally.add@\(start + 1)", "tutorial", "tick \(start + 1)",
            "present []", "core tally.add@\(start + 2)", "tutorial", "tick \(start + 2)",
            "core play.commit@\(start + 3)", "tutorial", "tick \(start + 3)", "sync"]
        #expect(host.events == expected, "\(host.events)")
        #expect(host.drainedOutputs == 2)
        #expect(host.refusalText == nil, "an accepted action clears the presented text")
        #expect(host.lastCode == "accepted")
        #expect(host.driver.tick == start + 3)
        #expect(host.core.playState.status == .solved)
        host.events = []
        try host.drain()
        #expect(host.events == ["sync"], "drained outputs are delivered once: \(host.events)")
    }

    @Test func applyClearsAdvancesAndReportsAStaleRefusal() async throws {
        let host: TallyTestHost = try await Self.host()
        let start: Int = host.driver.tick
        host.refusalText = "old"
        let accepted: ActionResult = host.apply(.add(amount: 1, tick: start + 1))
        #expect(accepted.isAccepted)
        #expect(host.events == ["core tally.add@\(start + 1)", "tutorial", "tick \(start + 1)"], "\(host.events)")
        #expect(host.refusalText == nil && host.driver.tick == start + 1)
        let digest: String = try host.coreDigest()
        host.events = []
        let stale: ActionResult = host.apply(.add(amount: 1, tick: start))
        #expect(!stale.isAccepted)
        #expect(stale.code == PuzzleSessionScript.ruleCode(PuzzleRuleCode<TallyCodes>.play("staleTick")))
        #expect(host.lastCode == stale.code)
        #expect(host.events == ["core tally.add@\(start)", "refused \(start)"], "\(host.events)")
        #expect(host.refusalText == "refused" && host.driver.tick == start + 1)
        let after: String = try host.coreDigest()
        #expect(after == digest, "the stale refusal changed the digest")
    }

    @Test func actSendsTheControlKeepsARefusalTextAndSyncs() async throws {
        let host: TallyTestHost = try await Self.host()
        host.refusalText = "shown"
        let locked: ActionResult = try host.act("level.open", [2])
        #expect(locked.code == PuzzleSessionScript.ruleCode(PuzzleRuleCode<TallyCodes>.locked))
        #expect(host.lastCode == locked.code && host.refusalText == "shown")
        #expect(host.events == ["control level.open", "sync"], "\(host.events)")
        host.events = []
        let added: ActionResult = try actThroughSessionHosting(host, "tally.add", [1])
        #expect(added.isAccepted && host.refusalText == nil && host.lastCode == "accepted")
        #expect(host.events == ["control tally.add", "sync"], "the shared act is the witness: \(host.events)")
    }

    @Test func checkpointReadsInOrderAndLogsItsProbeLine() async throws {
        let host: TallyTestHost = try await Self.host()
        _ = try host.act("level.open", [2])
        host.events = []
        let checkpoint: SessionCheckpoint = try host.checkpoint("locked")
        #expect(host.events == ["digest", "frame locked", "a11y"], "\(host.events)")
        #expect(checkpoint.name == "locked")
        let digest: String = try host.driver.digest(domain: TallyFixture.experienceID)
        #expect(checkpoint.core == digest)
        #expect(checkpoint.frame == TallyGame.fingerprint(host.core.shown.state))
        #expect(checkpoint.accessibility == "status: ")
        #expect(host.probes == [checkpoint.probe(code: host.lastCode)], "\(host.probes)")
        #expect(host.probes.first?.hasPrefix("PROBE session locked core=") == true)
    }

    @Test func controlIDReadsTheObjectElementIdentifier() {
        #expect(TallyTestHost.objectElementPrefix == "scene-object-")
        #expect(TallyTestHost.controlID(identifier: "scene-object-12") == 12)
        #expect(TallyTestHost.controlID(identifier: "scene-object-0") == 0)
        #expect(TallyTestHost.controlID(identifier: nil) == nil)
        #expect(TallyTestHost.controlID(identifier: "scene-object-") == nil)
        #expect(TallyTestHost.controlID(identifier: "scene-object-x") == nil)
        #expect(TallyTestHost.controlID(identifier: "guide-status") == nil)
        #expect(TallyTestHost.controlID(identifier: "dial-4", prefix: "dial-") == 4)
    }
}
