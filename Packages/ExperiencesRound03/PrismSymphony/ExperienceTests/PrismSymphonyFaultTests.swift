// PrismSymphonyFaultTests — feature R03-G03-10 T-R03G0310-008 (agent H) (FR-R03G0310-005; SC-R03G0310-003; US1;
// research R3a, Prism's analogs of the archived fault table; after RippleClockworkFaultTests of R03-G02-10); shared
// bodies since R03-G05-10 (T-R03G0510-007, research R2 P1/P3). The GL and input side of the archived fault cases, one
// test per GL-side fault kind, named by its two case ids (case f has kind (f − 1) mod 25, the numbering of
// `ArchivedScenarioPlan.faultKind` shared by every round-three game; the logic invariants of all 50 cases live in the
// scenario manifest, `fault-01` … `fault-50`). Every test opens the shell of `PrismSymphonyPresenter` with seed 0
// (`PrismShellTest.kit`, in PrismSymphonyPresenterTests.swift) on ps-001 (prisms 0 and 1 adjustable, prism 2 fixed),
// plays at most a few accepted actions and checks the digest kept and the drawing recovered, or a typed failure. p is
// ps-001's first adjustable prism and the nudge of the shared bodies is `prism.turn [p, 1]`:
//   F001/F026 context recreation      `FaultChecks.contextRecreation`: `recreateContext()` mid-level (teardown +
//                                     setup), frame drawn, digest kept
//   F002/F027 rapid pause/resume      `FaultChecks.rapidPauseResume`: 20 suspend/resume pairs with a frame each, no
//                                     catch-up, digest kept
//   F004/F029 NaN payload             `FaultChecks.nanPayload`: `prism.turn [p, .nan]` refused
//                                     `.nonFinite(index: 1)`, `prism.set [.nan, 1]` refused `.nonFinite(index: 0)`,
//                                     digest kept, no revision
//   F007/F032 end-of-level save       `FaultChecks.endOfLevelSave`: ps-001 won, snapshot, a fresh shell restores it
//                                     to the same digest, solved
//   F008/F033 thermal tier switch     `FaultChecks.tierSwitch`: tier 0 → 3 → 0 mid-level with frames, digest kept
//   F009/F034 display rotation        `FaultChecks.rotation`: live surface resized to the swapped size, frame drawn,
//                                     digest kept
//   F010/F035 motion reduction        `FaultChecks.motionReduction`: a reduce-motion shell reaches the same digests
//                                     (the turn, undo, redo), frames drawn
//   F011/F036 screen reader focus     the input view's accessibility increment + activate of prism p =
//                                     `prism.turn [p, 1]`
//   F012/F037 corrupt save checksum   `FaultChecks.corruptSave`: a tampered encoded snapshot (payload
//                                     `{"level":"ps-002"}`) → `.checksumMismatch`; an undecodable payload →
//                                     `snapshot.corrupt`; the digest kept
//   F013/F038 shader variant failure  the lit drawing's setup seam (`failSetupForTesting`) → `fallbackReason` and the
//                                     unlit frame; Retry (a new context) draws lit again. The presenter's drawing is
//                                     private to it, so the seam is driven on `PrismSymphonyLitDrawing` itself
//   F014/F039 memory warning          `FaultChecks.memoryWarning`: `shedCaches()` and the system warning, next frame
//                                     drawn, digest kept
//   F015/F040 double tap during drag  pointer events through `handlePointer`: the twist's action is accepted exactly
//                                     as the pure controller decides (at most once), a double tap adds none
//   F018/F043 camera clipping         `FaultChecks.cameraClipping`: extreme frame sizes (32 × 640, 640 × 32) are
//                                     non-blank
//   F019/F044 two-finger release      two pointers ending together: the pure controller's count, at most one action,
//                                     repeated ends add none
//   F021/F046 lost GL surface         `FaultChecks.lostSurface`: the surface resized to 0 × 0 (no frame), then back,
//                                     frame drawn
//   F022/F047 disk write interruption `FaultChecks.diskWriteInterruption`: a truncated snapshot is refused; the
//                                     previous snapshot restores to its digest
//   F023/F048 restarted process       `FaultChecks.restartedProcess`: snapshot, close, a new shell restores it, same
//                                     digest, frame drawn
//   F024/F049 keyboard focus handoff  accessibility focus onto prism p, then the key commands → and Return of the
//                                     input view's table turn the focused prism (= `prism.turn [p, 1]`)
//   F025/F050 long procedural scene   `FaultChecks.longProceduralScene`: ps-001 … ps-004 won by their certified
//                                     witnesses, ps-005 opened, 120 frames at tier 0, digest kept
// The input-view cases (F011, F024) drive `PrismSymphonyInputView` over the ps-001 fixture of
// `PrismSymphonyInputTests` with an output handler that forwards its play actions to the shell's port (the shared
// `ExperiencePortForwarder`), as the presenter's controls do; the view itself is built inside `makeControls` and is
// not reachable through the shell. The pointer cases (F015, F019) use the input tests' prism twist (6 tangential moves
// of 0.375 step travels, one action) on the first adjustable prism of ps-001 that a view point picks. Seed 0
// everywhere; small frames; at most 120 frames; no sleep, no clock, no wall-clock assertion. Explicit types, plain
// loops.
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

/// Forwards the play actions of an input view's outputs to a port and keeps what was sent (test only; the shared
/// `ExperiencePortForwarder` with `PrismShellTest.control`).
typealias PrismPortForwarder = ExperiencePortForwarder<PrismSymphonyAction>

/// The GL and input side of the archived fault cases F001 … F050 for Prism Symphony, one test per GL-side fault kind,
/// each with seed 0, the digest kept and the drawing recovered or a typed failure (see the file header).
@Suite(.serialized) @MainActor struct PrismSymphonyFaultTests {
    /// The level of the input and pointer cases: the opening level.
    static let inputLevel: String = PrismShellTest.openingID
    /// The arc of one tangential twist move, in step travels (the input tests' twist).
    static let twistArc: Double = 0.375
    /// The tangential moves of one twist (2.25 step travels: one action).
    static let twistMoves: Int = 6

    /// The shell kit.
    let kit: PrismShellTest.Kit = PrismShellTest.kit

    // MARK: - Helpers

    /// The first turn of every case: `prism.turn [p, 1]` on the shell's first adjustable prism.
    static func turn(_ shell: PrismShellTest.Shell) throws -> PrismShellTest.Control {
        PrismShellTest.turn(try PrismShellTest.firstAdjustable(shell), by: 1)
    }

    /// An input view over ps-001 at its start (the input tests' fixture) whose play actions reach `shell`'s port.
    static func inputView(for shell: PrismShellTest.Shell) throws
        -> (view: PrismSymphonyInputView, forwarder: PrismPortForwarder) {
        let fixture: PrismSymphonyInputTests.Fixture = try PrismSymphonyInputTests.fixture(Self.inputLevel)
        let core: PrismSymphonyExperienceCore = try PrismShellTest.kit.core(shell)
        #expect(core.levelID == fixture.level.id, "the shell is at \(core.levelID)")
        let forwarder: PrismPortForwarder = PrismPortForwarder(port: shell.port, map: PrismShellTest.control)
        let view: PrismSymphonyInputView = PrismSymphonyInputView()
        let size: Vec2 = PrismSymphonyInputTests.viewport
        view.frame = CGRect(x: 0, y: 0, width: size.x, height: size.y)
        view.layoutIfNeeded()
        view.onOutput = { (output: PrismInteractionOutput) in
            forwarder.deliver(output.actions)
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
        try await FaultChecks.contextRecreation(kit, nudge: Self.turn)
    }

    // MARK: - F002/F027 rapid pause/resume

    @Test func rapidPauseResumeF002F027() async throws {
        try await FaultChecks.rapidPauseResume(kit, nudge: Self.turn)
    }

    // MARK: - F004/F029 NaN input payload

    @Test func nanPayloadF004F029() async throws {
        try await FaultChecks.nanPayload(kit) { (shell: PrismShellTest.Shell) in
            let prism: Int = try PrismShellTest.firstAdjustable(shell)
            return (handle: (control: (control: "prism.turn", values: [Double(prism), Double.nan]),
                             label: "NaN turn"),
                    port: (control: (control: "prism.set", values: [Double.nan, 1]), label: "NaN set"))
        }
    }

    // MARK: - F007/F032 end-of-level save

    @Test func endOfLevelSaveF007F032() async throws {
        try await FaultChecks.endOfLevelSave(kit, solvedCode: PrismSymphonyExperienceCore.solvedCode,
                                             win: PrismShellTest.win)
    }

    // MARK: - F008/F033 graphics thermal tier switch

    @Test func tierSwitchF008F033() async throws {
        try await FaultChecks.tierSwitch(kit, nudge: Self.turn)
    }

    // MARK: - F009/F034 display rotation

    @Test func rotationF009F034() async throws {
        try await FaultChecks.rotation(kit, nudge: Self.turn)
    }

    // MARK: - F010/F035 motion reduction

    @Test func motionReductionF010F035() async throws {
        try await FaultChecks.motionReduction(kit, nudge: Self.turn)
    }

    // MARK: - F011/F036 screen reader focus

    @Test func screenReaderFocusF011F036() async throws {
        let shell: PrismShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let turn: PrismShellTest.Control = try Self.turn(shell)
        let prism: Int = try PrismShellTest.firstAdjustable(shell)
        let made: (view: PrismSymphonyInputView, forwarder: PrismPortForwarder) = try Self.inputView(for: shell)
        let found: UIAccessibilityElement? = PrismSymphonyInputTests.elements(made.view)[prism]
        let element: UIAccessibilityElement = try #require(found, "prism \(prism) has an accessibility element")
        element.accessibilityIncrement()
        _ = element.accessibilityActivate()
        #expect(made.forwarder.sent == [PrismPortForwarder.text(turn)], "sent \(made.forwarder.sent)")
        #expect(made.forwarder.results == [.accepted], "results \(made.forwarder.results)")
        let bare: String = try await kit.bareDigest([turn])
        #expect(try kit.digest(shell) == bare, "the accessibility turn differs from prism.turn [p, 1]")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after the turn is blank")
        try kit.close(shell, host, label: "F011")
    }

    // MARK: - F012/F037 corrupt save checksum

    @Test func corruptSaveF012F037() async throws {
        try await FaultChecks.corruptSave(kit, nudge: Self.turn, tamperedPayload: #"{"level":"ps-002"}"#)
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
        let failed: StillImage = try kit.still(host)
        #expect(drawing.fallbackReason != nil, "a refused program reports a typed reason")
        #expect(drawing.gpuParts == 0, "no lit part survives the failure")
        #expect(kit.nonBlank(failed), "the unlit fallback draws the scene")
        #expect(host.lastError == nil, "the host keeps drawing: \(String(describing: host.lastError))")
        print("PROBE fault-shader reason=\(drawing.fallbackReason ?? "nil")")

        // Retry: a new context is a new attempt at the lit path.
        drawing.failSetupForTesting = false
        host.recreateContext()
        let retried: StillImage = try kit.still(host)
        #expect(drawing.fallbackReason == nil, "retry: \(drawing.fallbackReason ?? "")")
        #expect(drawing.gpuParts > 0, "retry built the lit parts")
        #expect(kit.nonBlank(retried), "the retried frame is blank")
        host.destroy()
        #expect(drawing.gpuParts == 0, "\(drawing.gpuParts) lit parts after close")
        #expect(host.resources.stats.leaked == 0, "leaked GL objects")
    }

    // MARK: - F014/F039 out of memory warning

    @Test func memoryWarningF014F039() async throws {
        try await FaultChecks.memoryWarning(kit, nudge: Self.turn)
    }

    // MARK: - F015/F040 double tap during drag

    @Test func doubleTapDuringDragF015F040() async throws {
        let fixture: PrismSymphonyInputTests.Fixture = try PrismSymphonyInputTests.fixture(Self.inputLevel)
        let twist: (touch: Vec2, events: [PointerEvent]) = try Self.prismTwist(fixture)
        let events: [PointerEvent] = twist.events
        let shell: PrismShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)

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
        _ = try kit.still(host)
        let opening: String = try kit.digest(shell)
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
        #expect(try kit.digest(shell) != opening, "the twist's action changed the digest")
        try kit.close(shell, host, label: "F015")
    }

    // MARK: - F018/F043 camera clipping

    @Test func cameraClippingF018F043() async throws {
        try await FaultChecks.cameraClipping(kit, nudge: Self.turn)
    }

    // MARK: - F019/F044 two fingers release simultaneously

    @Test func twoFingerReleaseF019F044() async throws {
        let fixture: PrismSymphonyInputTests.Fixture = try PrismSymphonyInputTests.fixture(Self.inputLevel)
        let twist: (touch: Vec2, events: [PointerEvent]) = try Self.prismTwist(fixture)
        let shell: PrismShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)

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

        let digest: String = try kit.digest(shell)
        let repeated: [PointerEvent] = [PointerEvent(id: 1, phase: .ended, location: last.location, timestamp: release),
                                        PointerEvent(id: 2, phase: .ended, location: second, timestamp: release)]
        #expect(Self.pointer(shell, repeated) == 0, "repeated ends added an action")
        #expect(try kit.digest(shell) == digest, "repeated ends changed the digest")
        try kit.close(shell, host, label: "F019")
    }

    // MARK: - F021/F046 lost GL surface

    @Test func lostSurfaceF021F046() async throws {
        try await FaultChecks.lostSurface(kit, nudge: Self.turn)
    }

    // MARK: - F022/F047 disk write interruption

    @Test func diskWriteInterruptionF022F047() async throws {
        try await FaultChecks.diskWriteInterruption(kit, nudge: Self.turn)
    }

    // MARK: - F023/F048 restarted process

    @Test func restartedProcessF023F048() async throws {
        try await FaultChecks.restartedProcess(kit, nudge: Self.turn)
    }

    // MARK: - F024/F049 keyboard focus handoff

    @Test func keyboardFocusF024F049() async throws {
        let shell: PrismShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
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
        let bare: String = try await kit.bareDigest([turn])
        #expect(try kit.digest(shell) == bare, "the key turn differs from prism.turn [p, 1]")
        try kit.close(shell, host, label: "F024")
    }

    // MARK: - F025/F050 long procedural scene

    @Test func longProceduralSceneF025F050() async throws {
        try await FaultChecks.longProceduralScene(kit, win: PrismShellTest.win, openedID: "ps-005")
    }
}
#endif
