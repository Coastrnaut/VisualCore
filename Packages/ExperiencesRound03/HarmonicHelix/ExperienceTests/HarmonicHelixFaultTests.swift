// HarmonicHelixFaultTests — feature R03-G01-10 T-R03G0110-007 (agent D) (FR-R03G0110-005; SC-R03G0110-003; US1;
// research R3a, the "Simulator part" column of the fault table). The GL and input side of the archived fault cases,
// one test per fault kind with a simulator part, named by its two case ids (the logic invariants of all 50 cases
// live in the scenario manifest, `fault-01` … `fault-50`). Every test opens the shell of `HarmonicHelixPresenter`
// with seed 0 (`HelixShellTest`, in HarmonicHelixPresenterTests.swift), plays at most a few accepted actions and
// checks the digest kept and the drawing recovered, or a typed failure:
//   F001/F026 context recreation      `recreateContext()` mid-level (teardown + setup), frame drawn, digest kept
//   F002/F027 rapid pause/resume      20 suspend/resume pairs with a frame each, no catch-up, digest kept
//   F004/F029 NaN payload             `dial.turn [0, .nan]` refused `.nonFinite(index: 1)`, digest kept
//   F007/F032 end-of-level save       hh-001 won, snapshot, a fresh shell restores it to the same digest, solved
//   F008/F033 thermal tier switch     tier 0 → 3 → 0 mid-level with frames, digest kept
//   F009/F034 display rotation        live surface resized to the swapped size, frame drawn, digest kept
//   F010/F035 motion reduction        a reduce-motion shell reaches the same digests, frames drawn
//   F011/F036 screen reader focus     the input view's accessibility increment + activate of dial 0 = `dial.turn`
//   F012/F037 corrupt save checksum   a tampered encoded snapshot → `.checksumMismatch`; an undecodable payload →
//                                     `snapshot.corrupt`; the digest kept
//   F013/F038 shader compile failure  the lit drawing's program seam (`failProgramForTesting`) → `fallbackReason`
//                                     and the unlit frame; Retry (a new context) draws lit again. The presenter's
//                                     drawing is private to it, so the seam is driven on `HarmonicHelixLitDrawing`
//                                     itself; the shell's typed path for a throwing setup (`experience.setup-failed`)
//                                     cannot be reached without a presenter seam (see the report)
//   F014/F039 memory warning          `shedCaches()` and the system warning, next frame drawn, digest kept
//   F015/F040 double tap during drag  pointer events through `handlePointer`: the drag's turn is accepted exactly
//                                     as the pure controller decides (at most once), a double tap adds none
//   F018/F043 camera clipping         extreme frame sizes (32 × 640, 640 × 32) are non-blank
//   F019/F044 two-finger release      two pointers ending together: the pure controller's count, at most one turn,
//                                     repeated ends add none
//   F021/F046 lost GL surface         the surface resized to 0 × 0 (no frame), then back, frame drawn
//   F022/F047 disk write interruption a truncated snapshot is refused; the previous snapshot restores to its digest
//   F023/F048 restarted process       snapshot, close, a new shell restores it, same digest, frame drawn
//   F024/F049 keyboard focus handoff  accessibility focus onto dial 0, then the key commands → and Return of the
//                                     input view's table turn the focused dial (= `dial.turn [0, 1]`)
//   F025/F050 long procedural scene   hh-001 … hh-004 won by their certified witnesses, hh-005 opened, 120 frames
//                                     at tier 0, digest kept
// The input-view cases (F011, F024) drive `HarmonicHelixInputView` with a handler that forwards its play actions to
// the shell's port, as the presenter's controls do; the view itself is built inside `makeControls` and is not
// reachable through the shell. Seed 0 everywhere; small frames; no sleep, no clock, no wall-clock assertion.
// R03-G05-10 T-R03G0510-007 (agent L): adopts the shared lifts P1 (`ExperienceShellKit`, through `HelixShellTest.kit`)
// and P3 (`FaultChecks`): F001, F002, F004, F007, F008, F009, F010, F012, F014, F018, F021, F022, F023 and F025 run
// the shared bodies with Helix's nudge (`dial.turn [0, 1]`), win and values (NaN `dial.turn [0, .nan]` and
// `dial.set [.nan, 1]`, tampered payload `{"level":"hh-002"}`, hh-005 opened after four wins); F011, F013, F015, F019
// and F024 (input view, lit drawing seam, pointers) stay here on the kit's helpers; the forwarder is the shared
// `ExperiencePortForwarder<HarmonicHelixAction>`. Every test method name and issue text is unchanged.
#if os(iOS)
import Foundation
import HarmonicHelixCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
@testable import HarmonicHelixExperience
@testable import HarmonicHelixScene

/// Forwards the play actions of an input view's outputs to a port and keeps what was sent (test only): the shared
/// `ExperiencePortForwarder` with Helix's action-to-control mapping (`HelixShellTest.control`).
typealias HelixPortForwarder = ExperiencePortForwarder<HarmonicHelixAction>

@Suite(.serialized) @MainActor struct HarmonicHelixFaultTests {
    /// The suspend/resume pairs of F002: `FaultChecks.pauses` (20).
    static let pauses: Int = FaultChecks.pauses
    /// The frames of the long procedural scene (F025): `FaultChecks.longFrames` (120).
    static let longFrames: Int = FaultChecks.longFrames
    /// The long scene's frame edge in pixels: `FaultChecks.longEdge` (64).
    static let longEdge: Int = FaultChecks.longEdge
    /// The first turn of every case: `dial.turn [0, 1]` (``HelixShellTest/turn``).
    static let turn: HelixShellTest.Control = HelixShellTest.turn

    /// The shell kit.
    let kit: HelixShellTest.Kit = HelixShellTest.kit

    // MARK: - Helpers

    /// An input view over hh-001 at its start (the input tests' fixture) whose play actions reach `shell`'s port.
    static func inputView(for shell: HelixShellTest.Shell) throws
        -> (view: HarmonicHelixInputView, forwarder: HelixPortForwarder) {
        let fixture: HarmonicHelixInputTests.Fixture = try HarmonicHelixInputTests.fixture()
        let core: HarmonicHelixExperienceCore = try HelixShellTest.kit.core(shell)
        #expect(core.levelID == fixture.level.id, "the shell is at \(core.levelID)")
        let forwarder: HelixPortForwarder = HelixPortForwarder(port: shell.port, map: HelixShellTest.control)
        let interaction: HarmonicHelixInteraction = HarmonicHelixInputTests.makePure(fixture)
        let handler: @MainActor (HelixInteractionOutput) -> Void = { (output: HelixInteractionOutput) in
            forwarder.deliver(output.actions)
        }
        let view: HarmonicHelixInputView = HarmonicHelixInputView(interaction: interaction, handler: handler)
        let size: Vec2 = HarmonicHelixInputTests.viewport
        view.frame = CGRect(x: 0, y: 0, width: size.x, height: size.y)
        view.layoutIfNeeded()
        view.update(snapshot: fixture.snapshot, state: core.playState, tick: core.playState.lastTick + 1)
        return (view, forwarder)
    }

    /// The number of play actions the pure controller makes for `events` on hh-001 at its start.
    static func pureActions(_ events: [PointerEvent], fixture: HarmonicHelixInputTests.Fixture) -> Int {
        var pure: HarmonicHelixInteraction = HarmonicHelixInputTests.makePure(fixture)
        var count: Int = 0
        for event in events {
            let output: HelixInteractionOutput = pure.handle(event, viewport: HelixShellTest.viewSize,
                                                             snapshot: fixture.snapshot, state: fixture.state,
                                                             tick: HarmonicHelixInputTests.tick)
            count += output.actions.count
        }
        return count
    }

    /// Hands `events` to the shell's canvas; the accepted actions it caused.
    static func pointer(_ shell: HelixShellTest.Shell, _ events: [PointerEvent]) -> Int {
        let before: Int = shell.engine.acceptedActions
        for event in events { shell.handlePointer(event, viewSize: HelixShellTest.viewSize) }
        return shell.engine.acceptedActions - before
    }

    /// The touch on spiral 0 of hh-001 at the authored camera and one step of a two-step drag along it.
    static func spiralDrag(_ fixture: HarmonicHelixInputTests.Fixture) throws -> (touch: Vec2, step: Vec2) {
        let camera: OrbitCamera = HarmonicHelixInputTests.makePure(fixture).camera
        let found: (touch: Vec2, direction: Vec2)? = HarmonicHelixInputTests.spiralTouch(fixture, camera: camera)
        let touch: (touch: Vec2, direction: Vec2) = try #require(found, "a view point picks spiral 0")
        let travel: Double = HelixInputSettings.standard.stepTravel * 2 / 4
        return (touch.touch, Vec2(touch.direction.x * travel, touch.direction.y * travel))
    }

    // MARK: - F001/F026 EGL context recreation

    @Test func contextRecreationF001F026() async throws {
        try await FaultChecks.contextRecreation(kit, nudge: HelixShellTest.nudge)
    }

    // MARK: - F002/F027 rapid pause/resume

    @Test func rapidPauseResumeF002F027() async throws {
        try await FaultChecks.rapidPauseResume(kit, nudge: HelixShellTest.nudge, pairs: Self.pauses)
    }

    // MARK: - F004/F029 NaN input payload

    @Test func nanPayloadF004F029() async throws {
        try await FaultChecks.nanPayload(kit) { (_: HelixShellTest.Shell) in
            (handle: (control: (control: "dial.turn", values: [0, Double.nan]), label: "NaN"),
             port: (control: (control: "dial.set", values: [Double.nan, 1]), label: "NaN dial"))
        }
    }

    // MARK: - F007/F032 end-of-level save

    @Test func endOfLevelSaveF007F032() async throws {
        try await FaultChecks.endOfLevelSave(kit, solvedCode: HarmonicHelixExperienceCore.solvedCode,
                                             win: HelixShellTest.win)
    }

    // MARK: - F008/F033 graphics thermal tier switch

    @Test func thermalTierSwitchF008F033() async throws {
        try await FaultChecks.tierSwitch(kit, nudge: HelixShellTest.nudge, tiers: [0, 3, 0])
    }

    // MARK: - F009/F034 display rotation

    @Test func displayRotationF009F034() async throws {
        try await FaultChecks.rotation(kit, nudge: HelixShellTest.nudge)
    }

    // MARK: - F010/F035 motion reduction

    @Test func motionReductionF010F035() async throws {
        try await FaultChecks.motionReduction(kit, nudge: HelixShellTest.nudge, then: FaultChecks.undoRedo)
    }

    // MARK: - F011/F036 screen reader focus

    @Test func screenReaderFocusF011F036() async throws {
        let shell: HelixShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let made: (view: HarmonicHelixInputView, forwarder: HelixPortForwarder) = try Self.inputView(for: shell)
        let elements: [UIAccessibilityElement] = HarmonicHelixInputTests.accessibility(made.view).elements
        var dial: UIAccessibilityElement?
        for element in elements where element.accessibilityIdentifier == "scene-object-0" { dial = element }
        let element: UIAccessibilityElement = try #require(dial, "dial 0 has an accessibility element")
        element.accessibilityIncrement()
        _ = element.accessibilityActivate()
        #expect(made.forwarder.sent == ["dial.turn [0.0, 1.0]"], "sent \(made.forwarder.sent)")
        #expect(made.forwarder.results == [.accepted], "results \(made.forwarder.results)")
        let bare: String = try await kit.bareDigest([Self.turn])
        #expect(try kit.digest(shell) == bare, "the accessibility turn differs from dial.turn [0, 1]")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after the turn is blank")
        try kit.close(shell, host, label: "F011")
    }

    // MARK: - F012/F037 corrupt save checksum

    @Test func corruptSaveF012F037() async throws {
        try await FaultChecks.corruptSave(kit, nudge: HelixShellTest.nudge, tamperedPayload: #"{"level":"hh-002"}"#)
    }

    // MARK: - F013/F038 shader variant compile failure

    @Test func shaderFailureF013F038() throws {
        let fixture: HarmonicHelixInputTests.Fixture = try HarmonicHelixInputTests.fixture()
        let look: HelixLook = try HelixLookTable.standard.look(tier: 0)
        let camera: OrbitCamera = HelixSceneFraming.camera(fixture.snapshot)
        let drawing: HarmonicHelixLitDrawing = HarmonicHelixLitDrawing(snapshot: fixture.snapshot, look: look,
                                                                       camera: camera)
        drawing.failProgramForTesting = true
        let host: RenderHost = try RenderHost(scene: drawing)
        let failed: StillImage = try kit.still(host)
        #expect(drawing.fallbackReason != nil, "a refused program reports a typed reason")
        #expect(drawing.gpuParts == 0, "no lit part survives the failure")
        #expect(kit.nonBlank(failed), "the unlit fallback draws the scene")
        #expect(host.lastError == nil, "the host keeps drawing: \(String(describing: host.lastError))")
        print("PROBE fault-shader reason=\(drawing.fallbackReason ?? "nil")")

        // Retry: a new context is a new attempt at the lit path.
        drawing.failProgramForTesting = false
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
        try await FaultChecks.memoryWarning(kit, nudge: HelixShellTest.nudge)
    }

    // MARK: - F015/F040 double tap during drag

    @Test func doubleTapDuringDragF015F040() async throws {
        let fixture: HarmonicHelixInputTests.Fixture = try HarmonicHelixInputTests.fixture()
        let drag: (touch: Vec2, step: Vec2) = try Self.spiralDrag(fixture)
        let events: [PointerEvent] = HarmonicHelixInputTests.drag(from: drag.touch, step: drag.step, moves: 4)
        let shell: HelixShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)

        // A tap of a second pointer while the drag is held: exactly what the pure controller decides, never twice.
        let held: Int = events.count - 1
        var during: [PointerEvent] = Array(events[0..<held])
        let tapTime: Double = events[held - 1].timestamp
        during.append(PointerEvent(id: 2, phase: .began, location: drag.touch, timestamp: tapTime))
        during.append(PointerEvent(id: 2, phase: .ended, location: drag.touch, timestamp: tapTime))
        during.append(events[held])
        let expected: Int = Self.pureActions(during, fixture: fixture)
        let accepted: Int = Self.pointer(shell, during)
        #expect(accepted == expected && accepted <= 1, "drag + tap: \(accepted) accepted, pure \(expected)")

        // A full drag, then a double tap on the same spiral: the drag's one turn, the taps add none.
        try shell.reset()
        _ = try kit.still(host)
        let opening: String = try kit.digest(shell)
        let end: Double = events[events.count - 1].timestamp
        var sequence: [PointerEvent] = events
        for tap in 0..<2 {
            let time: Double = end + 0.05 * Double(tap + 1)
            sequence.append(PointerEvent(id: 3 + tap, phase: .began, location: drag.touch, timestamp: time))
            sequence.append(PointerEvent(id: 3 + tap, phase: .ended, location: drag.touch, timestamp: time + 0.01))
        }
        let turns: Int = Self.pointer(shell, sequence)
        #expect(turns == 1, "drag then double tap: \(turns) accepted turns")
        #expect(Self.pureActions(sequence, fixture: fixture) == 1, "the pure controller makes one turn")
        #expect(try kit.digest(shell) != opening, "the drag's turn changed the digest")
        try kit.close(shell, host, label: "F015")
    }

    // MARK: - F018/F043 camera clipping

    @Test func cameraClippingF018F043() async throws {
        try await FaultChecks.cameraClipping(kit, nudge: HelixShellTest.nudge)
    }

    // MARK: - F019/F044 two fingers release simultaneously

    @Test func twoFingerReleaseF019F044() async throws {
        let fixture: HarmonicHelixInputTests.Fixture = try HarmonicHelixInputTests.fixture()
        let drag: (touch: Vec2, step: Vec2) = try Self.spiralDrag(fixture)
        let shell: HelixShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)

        let second: Vec2 = Vec2(drag.touch.x + 40, drag.touch.y + 40)
        var events: [PointerEvent] = [PointerEvent(id: 1, phase: .began, location: drag.touch, timestamp: 1),
                                      PointerEvent(id: 2, phase: .began, location: second, timestamp: 1)]
        var p: Vec2 = drag.touch
        for i in 1...4 {
            p = Vec2(p.x + drag.step.x, p.y + drag.step.y)
            events.append(PointerEvent(id: 1, phase: .moved, location: p, timestamp: 1 + Double(i) / 60))
        }
        let release: Double = 1 + 5.0 / 60
        events.append(PointerEvent(id: 1, phase: .ended, location: p, timestamp: release))
        events.append(PointerEvent(id: 2, phase: .ended, location: second, timestamp: release))
        let expected: Int = Self.pureActions(events, fixture: fixture)
        let accepted: Int = Self.pointer(shell, events)
        #expect(accepted == expected && accepted <= 1, "two-finger release: \(accepted) accepted, pure \(expected)")

        let digest: String = try kit.digest(shell)
        let repeated: [PointerEvent] = [PointerEvent(id: 1, phase: .ended, location: p, timestamp: release),
                                        PointerEvent(id: 2, phase: .ended, location: second, timestamp: release)]
        #expect(Self.pointer(shell, repeated) == 0, "repeated ends added a turn")
        #expect(try kit.digest(shell) == digest, "repeated ends changed the digest")
        try kit.close(shell, host, label: "F019")
    }

    // MARK: - F021/F046 lost GL surface

    @Test func lostSurfaceF021F046() async throws {
        try await FaultChecks.lostSurface(kit, nudge: HelixShellTest.nudge)
    }

    // MARK: - F022/F047 disk write interruption

    @Test func diskWriteInterruptionF022F047() async throws {
        try await FaultChecks.diskWriteInterruption(kit, nudge: HelixShellTest.nudge)
    }

    // MARK: - F023/F048 restarted process

    @Test func restartedProcessF023F048() async throws {
        try await FaultChecks.restartedProcess(kit, nudge: HelixShellTest.nudge)
    }

    // MARK: - F024/F049 keyboard focus handoff

    @Test func keyboardFocusHandoffF024F049() async throws {
        let shell: HelixShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let made: (view: HarmonicHelixInputView, forwarder: HelixPortForwarder) = try Self.inputView(for: shell)
        made.view.accessibilityFocus(dial: 0)
        #expect(made.view.interaction.selection == 0, "focus selected dial 0")
        let wanted: [HelixKeyCommand] = [.pendingUp, .apply]
        for command in wanted {
            var key: UIKeyCommand?
            let table: [UIKeyCommand] = made.view.keyCommands ?? []
            for candidate in table where HarmonicHelixInputView.command(of: candidate) == command { key = candidate }
            let found: UIKeyCommand = try #require(key, "the key table has \(command)")
            let resolved: HelixKeyCommand = try #require(HarmonicHelixInputView.command(of: found))
            made.view.perform(resolved)
        }
        #expect(made.forwarder.sent == ["dial.turn [0.0, 1.0]"], "sent \(made.forwarder.sent)")
        #expect(made.forwarder.results == [.accepted], "results \(made.forwarder.results)")
        let bare: String = try await kit.bareDigest([Self.turn])
        #expect(try kit.digest(shell) == bare, "the key turn differs from dial.turn [0, 1]")
        try kit.close(shell, host, label: "F024")
    }

    // MARK: - F025/F050 long procedural scene

    @Test func longProceduralSceneF025F050() async throws {
        try await FaultChecks.longProceduralScene(kit, win: HelixShellTest.win, wins: 4,
                                                  open: (control: "level.open", values: [5]), openedID: "hh-005",
                                                  frames: Self.longFrames, edge: Self.longEdge)
    }
}
#endif
