// PrismSymphonyFaultTests — feature R03-G03-10 T-R03G0310-008 (agent H) (FR-R03G0310-005; SC-R03G0310-003; US1;
// research R3a, Prism's analogs of the archived fault table; after RippleClockworkFaultTests of R03-G02-10). The GL and
// input side of the archived fault cases, one test per GL-side fault kind, named by its two case ids (case f has
// kind (f − 1) mod 25, the numbering of `ArchivedScenarioPlan.faultKind` shared by every round-three game; the logic
// invariants of all 50 cases live in the scenario manifest, `fault-01` … `fault-50`). Every test opens the shell of
// `PrismSymphonyPresenter` with seed 0 (`PrismShellTest`, in PrismSymphonyPresenterTests.swift) on ps-001 (prisms 0
// and 1 adjustable, prism 2 fixed), plays at most a few accepted actions and checks the digest kept and the drawing
// recovered, or a typed failure. p is ps-001's first adjustable prism:
//   F001/F026 context recreation      `recreateContext()` mid-level (teardown + setup), frame drawn, digest kept
//   F002/F027 rapid pause/resume      20 suspend/resume pairs with a frame each, no catch-up, digest kept
//   F004/F029 NaN payload             `prism.turn [p, .nan]` refused `.nonFinite(index: 1)`, `prism.set [.nan, 1]`
//                                     refused `.nonFinite(index: 0)`, digest kept, no revision
//   F007/F032 end-of-level save       ps-001 won, snapshot, a fresh shell restores it to the same digest, solved
//   F008/F033 thermal tier switch     tier 0 → 3 → 0 mid-level with frames, digest kept
//   F009/F034 display rotation        live surface resized to the swapped size, frame drawn, digest kept
//   F010/F035 motion reduction        a reduce-motion shell reaches the same digests, frames drawn
//   F011/F036 screen reader focus     the input view's accessibility increment + activate of prism p =
//                                     `prism.turn [p, 1]`
//   F012/F037 corrupt save checksum   a tampered encoded snapshot → `.checksumMismatch`; an undecodable payload →
//                                     `snapshot.corrupt`; the digest kept
//   F013/F038 shader variant failure  the lit drawing's setup seam (`failSetupForTesting`) → `fallbackReason` and the
//                                     unlit frame; Retry (a new context) draws lit again. The presenter's drawing is
//                                     private to it, so the seam is driven on `PrismSymphonyLitDrawing` itself
//   F014/F039 memory warning          `shedCaches()` and the system warning, next frame drawn, digest kept
//   F015/F040 double tap during drag  pointer events through `handlePointer`: the twist's action is accepted exactly
//                                     as the pure controller decides (at most once), a double tap adds none
//   F018/F043 camera clipping         extreme frame sizes (32 × 640, 640 × 32) are non-blank
//   F019/F044 two-finger release      two pointers ending together: the pure controller's count, at most one action,
//                                     repeated ends add none
//   F021/F046 lost GL surface         the surface resized to 0 × 0 (no frame), then back, frame drawn
//   F022/F047 disk write interruption a truncated snapshot is refused; the previous snapshot restores to its digest
//   F023/F048 restarted process       snapshot, close, a new shell restores it, same digest, frame drawn
//   F024/F049 keyboard focus handoff  accessibility focus onto prism p, then the key commands → and Return of the
//                                     input view's table turn the focused prism (= `prism.turn [p, 1]`)
//   F025/F050 long procedural scene   ps-001 … ps-004 won by their certified witnesses, ps-005 opened, 120 frames at
//                                     tier 0, digest kept
// The input-view cases (F011, F024) drive `PrismSymphonyInputView` over the ps-001 fixture of
// `PrismSymphonyInputTests` with an output handler that forwards its play actions to the shell's port, as the
// presenter's controls do; the view itself is built inside `makeControls` and is not reachable through the shell. The
// pointer cases (F015, F019) use the input tests' prism twist (6 tangential moves of 0.375 step travels, one action)
// on the first adjustable prism of ps-001 that a view point picks. Seed 0 everywhere; small frames; at most 120
// frames; no sleep, no clock, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import PrismSymphonyCore
import PrismSymphonyScene
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
@testable import PrismSymphonyExperience

/// Forwards the play actions of an input view's outputs to a port and keeps what was sent (test only).
@MainActor final class PrismPortForwarder {
    let port: ExperienceActionPort
    private(set) var sent: [String] = []
    private(set) var results: [ActionResult] = []

    init(port: ExperienceActionPort) {
        self.port = port
    }

    /// Sends every action of `output` through the port, in order.
    func deliver(_ output: PrismInteractionOutput) {
        for action in output.actions {
            let control: PrismShellTest.Control = PrismShellTest.control(action)
            sent.append(Self.text(control))
            results.append(port.send(control.control, control.values))
        }
    }

    /// "<control> <values>" of `control`, as `sent` records it.
    static func text(_ control: PrismShellTest.Control) -> String {
        "\(control.control) \(control.values)"
    }
}

@Suite(.serialized) @MainActor struct PrismSymphonyFaultTests {
    /// The suspend/resume pairs of F002.
    static let pauses: Int = 20
    /// The frames of the long procedural scene (F025).
    static let longFrames: Int = 120
    /// The long scene's frame edge in pixels.
    static let longEdge: Int = 64
    /// The level of the input and pointer cases: the opening level.
    static let inputLevel: String = PrismShellTest.openingID
    /// The arc of one tangential twist move, in step travels (the input tests' twist).
    static let twistArc: Double = 0.375
    /// The tangential moves of one twist (2.25 step travels: one action).
    static let twistMoves: Int = 6

    // MARK: - Helpers

    /// The first turn of every case: `prism.turn [p, 1]` on the shell's first adjustable prism.
    static func turn(_ shell: PrismShellTest.Shell) throws -> PrismShellTest.Control {
        PrismShellTest.turn(try PrismShellTest.firstAdjustable(shell), by: 1)
    }

    /// An input view over ps-001 at its start (the input tests' fixture) whose play actions reach `shell`'s port.
    static func inputView(for shell: PrismShellTest.Shell) throws
        -> (view: PrismSymphonyInputView, forwarder: PrismPortForwarder) {
        let fixture: PrismSymphonyInputTests.Fixture = try PrismSymphonyInputTests.fixture(Self.inputLevel)
        let core: PrismSymphonyExperienceCore = try PrismShellTest.core(shell)
        #expect(core.levelID == fixture.level.id, "the shell is at \(core.levelID)")
        let forwarder: PrismPortForwarder = PrismPortForwarder(port: shell.port)
        let view: PrismSymphonyInputView = PrismSymphonyInputView()
        let size: Vec2 = PrismSymphonyInputTests.viewport
        view.frame = CGRect(x: 0, y: 0, width: size.x, height: size.y)
        view.layoutIfNeeded()
        view.onOutput = { (output: PrismInteractionOutput) in
            forwarder.deliver(output)
        }
        view.update(level: core.play.level, snapshot: fixture.snapshot, state: core.playState,
                    tick: core.playState.lastTick + 1)
        return (view, forwarder)
    }

    /// The number of play actions the pure controller makes for `events` on ps-001 at its start.
    static func pureActions(_ events: [PointerEvent], fixture: PrismSymphonyInputTests.Fixture) -> Int {
        var pure: PrismSymphonyInteraction = PrismSymphonyInputTests.makePure(fixture)
        var count: Int = 0
        for event in events {
            let output: PrismInteractionOutput = pure.handle(event, viewport: PrismShellTest.viewSize,
                                                             snapshot: fixture.snapshot, state: fixture.state,
                                                             tick: PrismSymphonyInputTests.tick)
            count += output.actions.count
        }
        return count
    }

    /// Hands `events` to the shell's canvas; the accepted actions it caused.
    static func pointer(_ shell: PrismShellTest.Shell, _ events: [PointerEvent]) -> Int {
        let before: Int = shell.engine.acceptedActions
        for event in events { shell.handlePointer(event, viewSize: PrismShellTest.viewSize) }
        return shell.engine.acceptedActions - before
    }

    /// The touch on the first adjustable prism of ps-001 that a view point picks at the authored camera, and the
    /// one-pointer twist from it (one action on that prism).
    static func prismTwist(_ fixture: PrismSymphonyInputTests.Fixture) throws
        -> (touch: Vec2, events: [PointerEvent]) {
        let camera: OrbitCamera = PrismSymphonyInputTests.makePure(fixture).camera
        var found: (touch: Vec2, twist: RingTwist?)? = nil
        for prism in fixture.level.adjustablePrisms where found == nil {
            found = PrismSymphonyInputTests.prismTouch(fixture, prism: prism, camera: camera)
        }
        let touch: (touch: Vec2, twist: RingTwist?) = try #require(found, "a view point picks an adjustable prism")
        let arc: Double = PrismSymphonyInputSettings.standard.stepTravel * Self.twistArc
        let events: [PointerEvent] = PrismSymphonyInputTests.twistDrag(from: touch.touch, twist: touch.twist,
                                                                       arc: arc, moves: Self.twistMoves)
        return (touch.touch, events)
    }

    // MARK: - F001/F026 EGL context recreation

    @Test func contextRecreationF001F026() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.offscreenHost(shell)
        PrismShellTest.send(shell, [try Self.turn(shell)], label: "F001")
        _ = try PrismShellTest.still(host)
        let digest: String = try PrismShellTest.digest(shell)
        let generation: Int = host.generation
        host.recreateContext()
        #expect(host.generation > generation, "a new context generation")
        #expect(shell.isSetUp, "the presenter was set up again")
        #expect(shell.state == .active, "state \(shell.state)")
        #expect(PrismShellTest.nonBlank(try PrismShellTest.still(host)), "the frame after recreation is blank")
        #expect(try PrismShellTest.digest(shell) == digest, "recreation changed the digest")
        #expect(host.resources.stats.leaked == 0, "leaked GL objects after recreation")
        try PrismShellTest.close(shell, host, label: "F001")
    }

    // MARK: - F002/F027 rapid pause/resume

    @Test func rapidPauseResumeF002F027() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.offscreenHost(shell)
        PrismShellTest.send(shell, [try Self.turn(shell)], label: "F002")
        let digest: String = try PrismShellTest.digest(shell)
        let steps: Int = shell.engine.stepIndex
        for pair in 1...Self.pauses {
            try shell.suspend()
            #expect(shell.state == .suspended, "pair \(pair): \(shell.state)")
            _ = try PrismShellTest.still(host, width: 32, height: 32)
            try shell.resume()
        }
        #expect(shell.state == .active, "state \(shell.state)")
        #expect(shell.engine.stepIndex == steps, "no catch-up: \(shell.engine.stepIndex) steps, was \(steps)")
        #expect(try PrismShellTest.digest(shell) == digest, "pausing changed the digest")
        #expect(PrismShellTest.nonBlank(try PrismShellTest.still(host)), "the frame after resuming is blank")
        try PrismShellTest.close(shell, host, label: "F002")
    }

    // MARK: - F004/F029 NaN input payload

    @Test func nanPayloadF004F029() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.offscreenHost(shell)
        let prism: Int = try PrismShellTest.firstAdjustable(shell)
        let digest: String = try PrismShellTest.digest(shell)
        let revision: Int = shell.port.revision
        let result: ActionResult = shell.handle(control: "prism.turn", values: [Double(prism), Double.nan])
        #expect(result == .rejected(.nonFinite(index: 1)), "NaN turn: \(result.code)")
        let viaPort: ActionResult = shell.port.send("prism.set", [Double.nan, 1])
        #expect(viaPort == .rejected(.nonFinite(index: 0)), "NaN set: \(viaPort.code)")
        #expect(try PrismShellTest.digest(shell) == digest, "a refused NaN changed the digest")
        #expect(shell.port.revision == revision, "a refused action is no revision")
        #expect(PrismShellTest.nonBlank(try PrismShellTest.still(host)), "the frame after the refusal is blank")
        try PrismShellTest.close(shell, host, label: "F004")
    }

    // MARK: - F007/F032 end-of-level save

    @Test func endOfLevelSaveF007F032() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.offscreenHost(shell)
        try PrismShellTest.win(shell, 1)
        let digest: String = try PrismShellTest.digest(shell)
        let saved: ExperienceSnapshot = try shell.snapshot()
        try PrismShellTest.close(shell, host, label: "F007 first")

        let fresh: PrismShellTest.Shell = try await PrismShellTest.open()
        let freshHost: RenderHost = try PrismShellTest.offscreenHost(fresh)
        try fresh.restore(saved)
        #expect(try PrismShellTest.digest(fresh) == digest, "the restored save has another digest")
        #expect(fresh.engine.outcome?.code == PrismSymphonyExperienceCore.solvedCode, "the restored level is solved")
        #expect(PrismShellTest.nonBlank(try PrismShellTest.still(freshHost)), "the restored frame is blank")
        try PrismShellTest.close(fresh, freshHost, label: "F007 restored")
    }

    // MARK: - F008/F033 graphics thermal tier switch

    @Test func tierSwitchF008F033() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.offscreenHost(shell)
        PrismShellTest.send(shell, [try Self.turn(shell)], label: "F008")
        let digest: String = try PrismShellTest.digest(shell)
        let tiers: [Int] = [0, 3, 0]
        for tier in tiers {
            try shell.setQualityTier(tier)
            #expect(PrismShellTest.nonBlank(try PrismShellTest.still(host)), "tier \(tier): blank frame")
            #expect(try PrismShellTest.digest(shell) == digest, "tier \(tier) changed the digest")
        }
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        try PrismShellTest.close(shell, host, label: "F008")
    }

    // MARK: - F009/F034 display rotation

    @Test func rotationF009F034() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.laidOutHost(shell.scene, width: 120, height: 260)
        PrismShellTest.send(shell, [try Self.turn(shell)], label: "F009")
        #expect(PrismShellTest.drawLive(host), "portrait frame drawn")
        let portrait: (width: Int, height: Int) = host.pixelSize
        let digest: String = try PrismShellTest.digest(shell)
        host.view.frame = CGRect(x: 0, y: 0, width: 260, height: 120)
        host.view.layoutIfNeeded()
        #expect(PrismShellTest.drawLive(host), "landscape frame drawn")
        let landscape: (width: Int, height: Int) = host.pixelSize
        #expect(landscape.width == portrait.height && landscape.height == portrait.width,
                "swapped size: \(landscape) after \(portrait)")
        let live: (rgba: [UInt8], width: Int, height: Int) = PrismShellTest.livePixels(host)
        #expect(FrameChecks.isNonBlank(live.rgba, width: live.width, height: live.height), "landscape frame blank")
        #expect(try PrismShellTest.digest(shell) == digest, "rotation changed the digest")
        try PrismShellTest.close(shell, host, label: "F009")
    }

    // MARK: - F010/F035 motion reduction

    @Test func motionReductionF010F035() async throws {
        let plain: PrismShellTest.Shell = try await PrismShellTest.open()
        let reduced: PrismShellTest.Shell = try await PrismShellTest.open(reduceMotion: true)
        let plainHost: RenderHost = try PrismShellTest.offscreenHost(plain)
        let reducedHost: RenderHost = try PrismShellTest.offscreenHost(reduced)
        let plainOpening: String = try PrismShellTest.digest(plain)
        let reducedOpening: String = try PrismShellTest.digest(reduced)
        #expect(plainOpening == reducedOpening, "reduce motion changed the opening digest")
        let script: [PrismShellTest.Control] = [try Self.turn(plain), (control: "play.undo", values: []),
                                                (control: "play.redo", values: [])]
        for item in script {
            PrismShellTest.send(plain, [item], label: "F010 plain")
            PrismShellTest.send(reduced, [item], label: "F010 reduced")
            let a: String = try PrismShellTest.digest(plain)
            let b: String = try PrismShellTest.digest(reduced)
            #expect(a == b, "\(item.control): reduce motion changed the digest")
            #expect(PrismShellTest.nonBlank(try PrismShellTest.still(reducedHost)), "\(item.control): blank frame")
            _ = try PrismShellTest.still(plainHost)
        }
        try PrismShellTest.close(plain, plainHost, label: "F010 plain")
        try PrismShellTest.close(reduced, reducedHost, label: "F010 reduced")
    }

    // MARK: - F011/F036 screen reader focus

    @Test func screenReaderFocusF011F036() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.offscreenHost(shell)
        _ = try PrismShellTest.still(host)
        let turn: PrismShellTest.Control = try Self.turn(shell)
        let prism: Int = try PrismShellTest.firstAdjustable(shell)
        let made: (view: PrismSymphonyInputView, forwarder: PrismPortForwarder) = try Self.inputView(for: shell)
        let found: UIAccessibilityElement? = PrismSymphonyInputTests.elements(made.view)[prism]
        let element: UIAccessibilityElement = try #require(found, "prism \(prism) has an accessibility element")
        element.accessibilityIncrement()
        _ = element.accessibilityActivate()
        #expect(made.forwarder.sent == [PrismPortForwarder.text(turn)], "sent \(made.forwarder.sent)")
        #expect(made.forwarder.results == [.accepted], "results \(made.forwarder.results)")
        let bare: String = try await PrismShellTest.bareDigest([turn])
        #expect(try PrismShellTest.digest(shell) == bare, "the accessibility turn differs from prism.turn [p, 1]")
        #expect(PrismShellTest.nonBlank(try PrismShellTest.still(host)), "the frame after the turn is blank")
        try PrismShellTest.close(shell, host, label: "F011")
    }

    // MARK: - F012/F037 corrupt save checksum

    @Test func corruptSaveF012F037() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.offscreenHost(shell)
        PrismShellTest.send(shell, [try Self.turn(shell)], label: "F012")
        let digest: String = try PrismShellTest.digest(shell)
        let good: ExperienceSnapshot = try shell.snapshot()

        // A tampered payload under the old checksum: the envelope is refused.
        let encoded: Data = try good.encoded()
        let object: Any = try JSONSerialization.jsonObject(with: encoded)
        var fields: [String: Any] = try #require(object as? [String: Any], "the snapshot is a JSON object")
        fields["payload"] = #"{"level":"ps-002"}"#
        let tampered: Data = try JSONSerialization.data(withJSONObject: fields, options: [.sortedKeys])
        var envelopeError: SnapshotError?
        do throws(SnapshotError) {
            _ = try ExperienceSnapshot(data: tampered)
        } catch {
            envelopeError = error
        }
        #expect(envelopeError == .checksumMismatch, "tampered: \(String(describing: envelopeError))")

        // A well-formed envelope whose payload is not a save: the restore is refused with a typed failure.
        let broken: ExperienceSnapshot = try ExperienceSnapshot(
            experience: good.experience, schemaVersion: good.schemaVersion, seed: good.seed, stepIndex: 0,
            digest: good.digest, payload: Data(#"{"level":"broken","schema":2}"#.utf8))
        let refused: ExperienceError? = PrismShellTest.refusal { try shell.restore(broken) }
        #expect(refused?.code == "snapshot.corrupt", "undecodable payload: \(String(describing: refused))")
        #expect(try PrismShellTest.digest(shell) == digest, "a refused restore changed the digest")
        #expect(shell.state == .active, "state \(shell.state)")
        #expect(PrismShellTest.nonBlank(try PrismShellTest.still(host)), "the frame after the refusal is blank")
        try PrismShellTest.close(shell, host, label: "F012")
    }

    // MARK: - F013/F038 shader variant compile failure

    @Test func shaderVariantFailureF013F038() throws {
        let fixture: PrismSymphonyInputTests.Fixture = try PrismSymphonyInputTests.fixture(Self.inputLevel)
        let look: PrismLook = try PrismLookTable.standard.tier(0)
        let drawing: PrismSymphonyLitDrawing = PrismSymphonyLitDrawing(snapshot: fixture.snapshot,
                                                                       level: fixture.level,
                                                                       settings: fixture.state.settings,
                                                                       look: look, reduceFlashing: false)
        drawing.camera = PrismSymphonySceneCompiler.camera(fixture.snapshot)
        drawing.failSetupForTesting = true
        let host: RenderHost = try RenderHost(scene: drawing)
        let failed: StillImage = try PrismShellTest.still(host)
        #expect(drawing.fallbackReason != nil, "a refused program reports a typed reason")
        #expect(drawing.gpuParts == 0, "no lit part survives the failure")
        #expect(PrismShellTest.nonBlank(failed), "the unlit fallback draws the scene")
        #expect(host.lastError == nil, "the host keeps drawing: \(String(describing: host.lastError))")
        print("PROBE fault-shader reason=\(drawing.fallbackReason ?? "nil")")

        // Retry: a new context is a new attempt at the lit path.
        drawing.failSetupForTesting = false
        host.recreateContext()
        let retried: StillImage = try PrismShellTest.still(host)
        #expect(drawing.fallbackReason == nil, "retry: \(drawing.fallbackReason ?? "")")
        #expect(drawing.gpuParts > 0, "retry built the lit parts")
        #expect(PrismShellTest.nonBlank(retried), "the retried frame is blank")
        host.destroy()
        #expect(drawing.gpuParts == 0, "\(drawing.gpuParts) lit parts after close")
        #expect(host.resources.stats.leaked == 0, "leaked GL objects")
    }

    // MARK: - F014/F039 out of memory warning

    @Test func memoryWarningF014F039() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.offscreenHost(shell)
        PrismShellTest.send(shell, [try Self.turn(shell)], label: "F014")
        _ = try PrismShellTest.still(host)
        let digest: String = try PrismShellTest.digest(shell)
        try shell.shedCaches()
        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        #expect(try PrismShellTest.digest(shell) == digest, "shedding changed the digest")
        #expect(PrismShellTest.nonBlank(try PrismShellTest.still(host)), "the frame after the warning is blank")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        #expect(host.resources.stats.leaked == 0, "leaked GL objects after the warning")
        try PrismShellTest.close(shell, host, label: "F014")
    }

    // MARK: - F015/F040 double tap during drag

    @Test func doubleTapDuringDragF015F040() async throws {
        let fixture: PrismSymphonyInputTests.Fixture = try PrismSymphonyInputTests.fixture(Self.inputLevel)
        let twist: (touch: Vec2, events: [PointerEvent]) = try Self.prismTwist(fixture)
        let events: [PointerEvent] = twist.events
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.offscreenHost(shell)
        _ = try PrismShellTest.still(host)

        // A tap of a second pointer while the twist is held: exactly what the pure controller decides, never twice.
        let held: Int = events.count - 1
        var during: [PointerEvent] = Array(events[0..<held])
        let tapTime: Double = events[held - 1].timestamp
        during.append(PointerEvent(id: 2, phase: .began, location: twist.touch, timestamp: tapTime))
        during.append(PointerEvent(id: 2, phase: .ended, location: twist.touch, timestamp: tapTime))
        during.append(events[held])
        let expected: Int = Self.pureActions(during, fixture: fixture)
        let accepted: Int = Self.pointer(shell, during)
        #expect(accepted == expected && accepted <= 1, "twist + tap: \(accepted) accepted, pure \(expected)")

        // A full twist, then a double tap on the same prism: the twist's one action, the taps add none.
        try shell.reset()
        _ = try PrismShellTest.still(host)
        let opening: String = try PrismShellTest.digest(shell)
        let end: Double = events[events.count - 1].timestamp
        var sequence: [PointerEvent] = events
        for tap in 0..<2 {
            let time: Double = end + 0.05 * Double(tap + 1)
            sequence.append(PointerEvent(id: 3 + tap, phase: .began, location: twist.touch, timestamp: time))
            sequence.append(PointerEvent(id: 3 + tap, phase: .ended, location: twist.touch, timestamp: time + 0.01))
        }
        let actions: Int = Self.pointer(shell, sequence)
        #expect(actions == 1, "twist then double tap: \(actions) accepted actions")
        #expect(Self.pureActions(sequence, fixture: fixture) == 1, "the pure controller makes one action")
        #expect(try PrismShellTest.digest(shell) != opening, "the twist's action changed the digest")
        try PrismShellTest.close(shell, host, label: "F015")
    }

    // MARK: - F018/F043 camera clipping

    @Test func cameraClippingF018F043() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.offscreenHost(shell)
        PrismShellTest.send(shell, [try Self.turn(shell)], label: "F018")
        let digest: String = try PrismShellTest.digest(shell)
        let sizes: [(width: Int, height: Int)] = [(32, 640), (640, 32)]
        for size in sizes {
            let image: StillImage = try PrismShellTest.still(host, width: size.width, height: size.height)
            #expect(PrismShellTest.nonBlank(image), "\(size.width) × \(size.height): blank frame")
        }
        #expect(try PrismShellTest.digest(shell) == digest, "framing changed the digest")
        try PrismShellTest.close(shell, host, label: "F018")
    }

    // MARK: - F019/F044 two fingers release simultaneously

    @Test func twoFingerReleaseF019F044() async throws {
        let fixture: PrismSymphonyInputTests.Fixture = try PrismSymphonyInputTests.fixture(Self.inputLevel)
        let twist: (touch: Vec2, events: [PointerEvent]) = try Self.prismTwist(fixture)
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.offscreenHost(shell)
        _ = try PrismShellTest.still(host)

        // Pointer 1 twists the prism while pointer 2 rests; both end on the same timestamp.
        let second: Vec2 = Vec2(twist.touch.x + 40, twist.touch.y + 40)
        let last: PointerEvent = twist.events[twist.events.count - 1]
        var events: [PointerEvent] = [twist.events[0],
                                      PointerEvent(id: 2, phase: .began, location: second, timestamp: 1)]
        for index in 1..<(twist.events.count - 1) { events.append(twist.events[index]) }
        let release: Double = last.timestamp
        events.append(PointerEvent(id: 1, phase: .ended, location: last.location, timestamp: release))
        events.append(PointerEvent(id: 2, phase: .ended, location: second, timestamp: release))
        let expected: Int = Self.pureActions(events, fixture: fixture)
        let accepted: Int = Self.pointer(shell, events)
        #expect(accepted == expected && accepted <= 1, "two-finger release: \(accepted) accepted, pure \(expected)")

        let digest: String = try PrismShellTest.digest(shell)
        let repeated: [PointerEvent] = [PointerEvent(id: 1, phase: .ended, location: last.location, timestamp: release),
                                        PointerEvent(id: 2, phase: .ended, location: second, timestamp: release)]
        #expect(Self.pointer(shell, repeated) == 0, "repeated ends added an action")
        #expect(try PrismShellTest.digest(shell) == digest, "repeated ends changed the digest")
        try PrismShellTest.close(shell, host, label: "F019")
    }

    // MARK: - F021/F046 lost GL surface

    @Test func lostSurfaceF021F046() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.laidOutHost(shell.scene)
        PrismShellTest.send(shell, [try Self.turn(shell)], label: "F021")
        #expect(PrismShellTest.drawLive(host), "a frame before the loss")
        let digest: String = try PrismShellTest.digest(shell)
        host.view.frame = .zero
        host.view.layoutIfNeeded()
        #expect(host.pixelSize.width == 0 && host.pixelSize.height == 0, "surface \(host.pixelSize)")
        #expect(!host.renderOneFrame(present: false), "no frame without a surface")
        let edge: Double = PrismShellTest.liveEdge
        host.view.frame = CGRect(x: 0, y: 0, width: edge, height: edge)
        host.view.layoutIfNeeded()
        #expect(PrismShellTest.drawLive(host), "a frame after the surface came back")
        let live: (rgba: [UInt8], width: Int, height: Int) = PrismShellTest.livePixels(host)
        #expect(FrameChecks.isNonBlank(live.rgba, width: live.width, height: live.height), "the frame is blank")
        #expect(try PrismShellTest.digest(shell) == digest, "the surface loss changed the digest")
        try PrismShellTest.close(shell, host, label: "F021")
    }

    // MARK: - F022/F047 disk write interruption

    @Test func diskWriteInterruptionF022F047() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.offscreenHost(shell)
        let turn: PrismShellTest.Control = try Self.turn(shell)
        PrismShellTest.send(shell, [turn], label: "F022")
        let previous: ExperienceSnapshot = try shell.snapshot()
        let previousData: Data = try previous.encoded()
        PrismShellTest.send(shell, [turn], label: "F022 second")
        let next: Data = try shell.snapshot().encoded()
        let interrupted: Data = next.prefix(next.count / 2)
        var readError: SnapshotError?
        do throws(SnapshotError) {
            _ = try ExperienceSnapshot(data: interrupted)
        } catch {
            readError = error
        }
        #expect(readError?.code == "snapshot.corrupt", "the half-written save: \(String(describing: readError))")
        let reread: ExperienceSnapshot = try ExperienceSnapshot(data: previousData)
        try shell.restore(reread)
        #expect(try PrismShellTest.digest(shell) == previous.digest.hex, "the previous save restores to its digest")
        #expect(PrismShellTest.nonBlank(try PrismShellTest.still(host)), "the restored frame is blank")
        try PrismShellTest.close(shell, host, label: "F022")
    }

    // MARK: - F023/F048 restarted process

    @Test func restartedProcessF023F048() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.offscreenHost(shell)
        PrismShellTest.send(shell, [try Self.turn(shell)], label: "F023")
        let digest: String = try PrismShellTest.digest(shell)
        let saved: Data = try shell.snapshot().encoded()
        try PrismShellTest.close(shell, host, label: "F023 before")

        let restarted: PrismShellTest.Shell = try await PrismShellTest.open()
        let restartedHost: RenderHost = try PrismShellTest.offscreenHost(restarted)
        try restarted.restore(try ExperienceSnapshot(data: saved))
        #expect(try PrismShellTest.digest(restarted) == digest, "the restarted shell has another digest")
        #expect(PrismShellTest.nonBlank(try PrismShellTest.still(restartedHost)), "the restarted frame is blank")
        try PrismShellTest.close(restarted, restartedHost, label: "F023 after")
    }

    // MARK: - F024/F049 keyboard focus handoff

    @Test func keyboardFocusF024F049() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.offscreenHost(shell)
        _ = try PrismShellTest.still(host)
        let turn: PrismShellTest.Control = try Self.turn(shell)
        let prism: Int = try PrismShellTest.firstAdjustable(shell)
        let made: (view: PrismSymphonyInputView, forwarder: PrismPortForwarder) = try Self.inputView(for: shell)
        made.view.accessibilityFocus(id: prism)
        #expect(made.view.interaction?.selection == .prism(prism), "focus selected prism \(prism)")
        let wanted: [PrismKeyCommand] = [.pendingUp, .apply]
        let table: [UIKeyCommand] = made.view.keyCommands ?? []
        for command in wanted {
            let key: UIKeyCommand? = PrismSymphonyInputTests.key(for: command, in: table)
            let found: UIKeyCommand = try #require(key, "the key table has \(command)")
            let resolved: PrismKeyCommand = try #require(PrismSymphonyInputView.command(of: found))
            made.view.perform(resolved)
        }
        #expect(made.forwarder.sent == [PrismPortForwarder.text(turn)], "sent \(made.forwarder.sent)")
        #expect(made.forwarder.results == [.accepted], "results \(made.forwarder.results)")
        let bare: String = try await PrismShellTest.bareDigest([turn])
        #expect(try PrismShellTest.digest(shell) == bare, "the key turn differs from prism.turn [p, 1]")
        try PrismShellTest.close(shell, host, label: "F024")
    }

    // MARK: - F025/F050 long procedural scene

    @Test func longProceduralSceneF025F050() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.offscreenHost(shell)
        for number in 1...4 { try PrismShellTest.win(shell, number) }
        PrismShellTest.send(shell, [(control: "level.open", values: [5])], label: "F025")
        let opened: String = try PrismShellTest.core(shell).levelID
        #expect(opened == "ps-005", "opened \(opened)")
        try shell.setQualityTier(0)
        let digest: String = try PrismShellTest.digest(shell)
        var last: StillImage?
        for _ in 0..<Self.longFrames {
            last = try PrismShellTest.still(host, width: Self.longEdge, height: Self.longEdge)
        }
        let image: StillImage = try #require(last, "no frame drawn")
        #expect(PrismShellTest.nonBlank(image), "frame \(Self.longFrames) is blank")
        #expect(try PrismShellTest.digest(shell) == digest, "\(Self.longFrames) frames changed the digest")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        #expect(host.resources.stats.leaked == 0, "leaked GL objects")
        try PrismShellTest.close(shell, host, label: "F025")
    }
}
#endif
