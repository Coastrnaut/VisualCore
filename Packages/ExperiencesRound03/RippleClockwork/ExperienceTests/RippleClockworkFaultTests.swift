// RippleClockworkFaultTests — feature R03-G02-10 T-R03G0210-009 (agent H) (FR-R03G0210-005; SC-R03G0210-003; US1;
// research R3a, Ripple's analogs of the archived fault table; after HarmonicHelixFaultTests of R03-G01-10); shared
// bodies since R03-G05-10 (T-R03G0510-007; research R2, lifts P1/P3): F001, F002, F004, F007, F008, F009, F010,
// F012, F014, F018, F021, F022, F023 and F025 run through `FaultChecks` with this game's nudge (`dial.turn [0, 1]`),
// win and values; F011, F013, F015, F019 and F024 (input view, lit drawing seam, pointers) stay here on the kit's
// helpers; the forwarder is `ExperiencePortForwarder<RippleClockworkAction>`. Issue texts are unchanged. The GL and
// input side of the archived fault cases, one test per GL-side fault kind, named by its two case ids (case f has
// kind (f − 1) mod 25; the logic invariants of all 50 cases live in the scenario manifest, `fault-01` … `fault-50`,
// where every GL-side kind is "turn, idle steps"). Every test opens the shell of `RippleClockworkPresenter` with seed 0
// (`RippleShellTest.kit`, in RippleClockworkPresenterTests.swift) on rc-001 (one dial, gear 0), plays at most a few
// accepted actions and checks the digest kept and the drawing recovered, or a typed failure:
//   F001/F026 context recreation      `recreateContext()` mid-level (teardown + setup), frame drawn, digest kept
//   F002/F027 rapid pause/resume      20 suspend/resume pairs with a frame each, no catch-up, digest kept
//   F004/F029 NaN payload             `dial.turn [0, .nan]` refused `.nonFinite(index: 1)`, `selector.shift [.nan, 1]`
//                                     refused `.nonFinite(index: 0)`, digest kept, no revision
//   F007/F032 end-of-level save       rc-001 won, snapshot, a fresh shell restores it to the same digest, solved
//   F008/F033 thermal tier switch     tier 0 → 3 → 0 mid-level with frames, digest kept
//   F009/F034 display rotation        live surface resized to the swapped size, frame drawn, digest kept
//   F010/F035 motion reduction        a reduce-motion shell reaches the same digests, frames drawn
//   F011/F036 screen reader focus     the input view's accessibility increment + activate of gear 0 =
//                                     `dial.turn [0, 1]`
//   F012/F037 corrupt save checksum   a tampered encoded snapshot → `.checksumMismatch`; an undecodable payload →
//                                     `snapshot.corrupt`; the digest kept
//   F013/F038 shader variant failure  the lit drawing's setup seam (`failSetupForTesting`) → `fallbackReason` and the
//                                     unlit frame; Retry (a new context) draws lit again. The presenter's drawing is
//                                     private to it, so the seam is driven on `RippleClockworkLitDrawing` itself
//   F014/F039 memory warning          `shedCaches()` and the system warning, next frame drawn, digest kept
//   F015/F040 double tap during drag  pointer events through `handlePointer`: the twist's turn is accepted exactly as
//                                     the pure controller decides (at most once), a double tap adds none
//   F018/F043 camera clipping         extreme frame sizes (32 × 640, 640 × 32) are non-blank
//   F019/F044 two-finger release      two pointers ending together: the pure controller's count, at most one turn,
//                                     repeated ends add none
//   F021/F046 lost GL surface         the surface resized to 0 × 0 (no frame), then back, frame drawn
//   F022/F047 disk write interruption a truncated snapshot is refused; the previous snapshot restores to its digest
//   F023/F048 restarted process       snapshot, close, a new shell restores it, same digest, frame drawn
//   F024/F049 keyboard focus handoff  accessibility focus onto gear 0, then the key commands → and Return of the
//                                     input view's table turn the focused dial (= `dial.turn [0, 1]`)
//   F025/F050 long procedural scene   rc-001 … rc-004 won by their certified witnesses, rc-005 opened, 120 frames at
//                                     tier 0, digest kept
// The input-view cases (F011, F024) drive `RippleClockworkInputView` over the rc-001 fixture of
// `RippleClockworkInputTests` with a handler that forwards its play actions to the shell's port, as the presenter's
// controls do; the view itself is built inside `makeControls` and is not reachable through the shell. The pointer
// cases (F015, F019) use the input tests' ring-0 twist (6 tangential moves of 0.375 step travels, one turn). Seed 0
// everywhere; small frames; at most 120 frames; no sleep, no clock, no wall-clock assertion. Explicit types, plain
// loops.
#if os(iOS)
import Foundation
import RippleClockworkCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
@testable import RippleClockworkExperience
@testable import RippleClockworkScene

/// Forwards the play actions of an input view's outputs to a port and keeps what was sent (test only; the shared
/// `ExperiencePortForwarder`, lift P3, with `RippleShellTest.control` as its mapping).
typealias ClockPortForwarder = ExperiencePortForwarder<RippleClockworkAction>

/// The GL and input side of the archived fault cases F001 … F050 for Ripple Clockwork, one test per GL-side fault
/// kind, each with seed 0, the digest kept and the drawing recovered or a typed failure (see the file header).
@Suite(.serialized) @MainActor struct RippleClockworkFaultTests {
    /// The suspend/resume pairs of F002 (`FaultChecks.pauses`).
    static let pauses: Int = FaultChecks.pauses
    /// The frames of the long procedural scene (F025, `FaultChecks.longFrames`).
    static let longFrames: Int = FaultChecks.longFrames
    /// The long scene's frame edge in pixels (`FaultChecks.longEdge`).
    static let longEdge: Int = FaultChecks.longEdge
    /// The first turn of every case: `RippleShellTest.turn` (`dial.turn [0, 1]`).
    static let turn: RippleShellTest.Control = RippleShellTest.turn
    /// The level of the input and pointer cases: the opening level.
    static let inputLevel: String = "rc-001"
    /// The arc of one tangential twist move, in step travels (the input tests' twist).
    static let twistArc: Double = 0.375
    /// The tangential moves of one twist (2.25 step travels: one turn).
    static let twistMoves: Int = 6

    /// The shell kit.
    let kit: RippleShellTest.Kit = RippleShellTest.kit

    // MARK: - Helpers

    /// An input view over rc-001 at its start (the input tests' fixture) whose play actions reach `shell`'s port.
    static func inputView(for shell: RippleShellTest.Shell) throws
        -> (view: RippleClockworkInputView, forwarder: ClockPortForwarder) {
        let fixture: RippleClockworkInputTests.Fixture = try RippleClockworkInputTests.fixture(Self.inputLevel)
        let core: RippleClockworkExperienceCore = try RippleShellTest.kit.core(shell)
        #expect(core.levelID == fixture.level.id, "the shell is at \(core.levelID)")
        let forwarder: ClockPortForwarder = ClockPortForwarder(port: shell.port, map: RippleShellTest.control)
        let interaction: RippleClockworkInteraction = RippleClockworkInputTests.makePure(fixture)
        let handler: @MainActor (ClockInteractionOutput) -> Void = { (output: ClockInteractionOutput) in
            forwarder.deliver(output.actions)
        }
        let view: RippleClockworkInputView = RippleClockworkInputView(interaction: interaction, handler: handler)
        let size: Vec2 = RippleClockworkInputTests.viewport
        view.frame = CGRect(x: 0, y: 0, width: size.x, height: size.y)
        view.layoutIfNeeded()
        view.update(snapshot: fixture.snapshot, state: core.playState, tick: core.playState.lastTick + 1)
        return (view, forwarder)
    }

    /// The number of play actions the pure controller makes for `events` on rc-001 at its start.
    static func pureActions(_ events: [PointerEvent], fixture: RippleClockworkInputTests.Fixture) -> Int {
        var pure: RippleClockworkInteraction = RippleClockworkInputTests.makePure(fixture)
        var count: Int = 0
        for event in events {
            let output: ClockInteractionOutput = pure.handle(event, viewport: RippleShellTest.viewSize,
                                                             snapshot: fixture.snapshot, state: fixture.state,
                                                             tick: RippleClockworkInputTests.tick)
            count += output.actions.count
        }
        return count
    }

    /// Hands `events` to the shell's canvas; the accepted actions it caused.
    static func pointer(_ shell: RippleShellTest.Shell, _ events: [PointerEvent]) -> Int {
        let before: Int = shell.engine.acceptedActions
        for event in events { shell.handlePointer(event, viewSize: RippleShellTest.viewSize) }
        return shell.engine.acceptedActions - before
    }

    /// The touch on ring 0 of rc-001 at the authored camera and the one-pointer twist from it (one turn of dial 0).
    static func ringTwist(_ fixture: RippleClockworkInputTests.Fixture) throws
        -> (touch: Vec2, events: [PointerEvent]) {
        let camera: OrbitCamera = RippleClockworkInputTests.makePure(fixture).camera
        let found: (touch: Vec2, twist: RingTwist)? = RippleClockworkInputTests.ringTouch(fixture, gear: 0,
                                                                                         camera: camera)
        let touch: (touch: Vec2, twist: RingTwist) = try #require(found, "a view point picks ring 0")
        let arc: Double = RippleClockworkInputSettings.standard.stepTravel * Self.twistArc
        let twist: (events: [PointerEvent], travel: Double) = RippleClockworkInputTests.twistDrag(
            from: touch.touch, twist: touch.twist, arc: arc, moves: Self.twistMoves)
        return (touch.touch, twist.events)
    }

    // MARK: - F001/F026 EGL context recreation

    @Test func contextRecreationF001F026() async throws {
        try await FaultChecks.contextRecreation(kit, nudge: RippleShellTest.nudge)
    }

    // MARK: - F002/F027 rapid pause/resume

    @Test func rapidPauseResumeF002F027() async throws {
        try await FaultChecks.rapidPauseResume(kit, nudge: RippleShellTest.nudge, pairs: Self.pauses)
    }

    // MARK: - F004/F029 NaN input payload

    @Test func nanPayloadF004F029() async throws {
        let turn: RippleShellTest.Control = (control: "dial.turn", values: [0, Double.nan])
        let shift: RippleShellTest.Control = (control: "selector.shift", values: [Double.nan, 1])
        let handle: FaultChecks.NaNCase = (control: turn, label: "NaN turn")
        let port: FaultChecks.NaNCase = (control: shift, label: "NaN selector")
        try await FaultChecks.nanPayload(kit) { (_: RippleShellTest.Shell) -> (handle: FaultChecks.NaNCase,
                                                                             port: FaultChecks.NaNCase) in
            (handle: handle, port: port)
        }
    }

    // MARK: - F007/F032 end-of-level save

    @Test func endOfLevelSaveF007F032() async throws {
        try await FaultChecks.endOfLevelSave(kit, solvedCode: RippleClockworkExperienceCore.solvedCode,
                                             win: RippleShellTest.win)
    }

    // MARK: - F008/F033 graphics thermal tier switch

    @Test func tierSwitchF008F033() async throws {
        try await FaultChecks.tierSwitch(kit, nudge: RippleShellTest.nudge, tiers: [0, 3, 0])
    }

    // MARK: - F009/F034 display rotation

    @Test func rotationF009F034() async throws {
        try await FaultChecks.rotation(kit, nudge: RippleShellTest.nudge)
    }

    // MARK: - F010/F035 motion reduction

    @Test func motionReductionF010F035() async throws {
        try await FaultChecks.motionReduction(kit, nudge: RippleShellTest.nudge)
    }

    // MARK: - F011/F036 screen reader focus

    @Test func screenReaderFocusF011F036() async throws {
        let shell: RippleShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let made: (view: RippleClockworkInputView, forwarder: ClockPortForwarder) = try Self.inputView(for: shell)
        let elements: [UIAccessibilityElement] = RippleClockworkInputTests.accessibility(made.view).elements
        let found: UIAccessibilityElement? = RippleClockworkInputTests.element(0, in: elements)
        let element: UIAccessibilityElement = try #require(found, "gear 0 has an accessibility element")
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
        try await FaultChecks.corruptSave(kit, nudge: RippleShellTest.nudge,
                                          tamperedPayload: #"{"level":"rc-002"}"#)
    }

    // MARK: - F013/F038 shader variant compile failure

    @Test func shaderVariantFailureF013F038() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let entry: ClockCurriculumEntry = try RippleClockworkLitStillTests.entry(Self.inputLevel, in: curriculum)
        let snapshot: ClockSceneSnapshot = try RippleClockworkLitStillTests.scene(entry)
        let look: ClockLook = try ClockLookTable.standard.tier(0)
        let ripple: ClockRippleSheet = try RippleClockworkLitStillTests.sheet(entry, snapshot: snapshot, look: look)
        let drawing: RippleClockworkLitDrawing = RippleClockworkLitDrawing(snapshot: snapshot, sheet: ripple,
                                                                           look: look, reduceFlashing: false)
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
        try await FaultChecks.memoryWarning(kit, nudge: RippleShellTest.nudge)
    }

    // MARK: - F015/F040 double tap during drag

    @Test func doubleTapDuringDragF015F040() async throws {
        let fixture: RippleClockworkInputTests.Fixture = try RippleClockworkInputTests.fixture(Self.inputLevel)
        let twist: (touch: Vec2, events: [PointerEvent]) = try Self.ringTwist(fixture)
        let events: [PointerEvent] = twist.events
        let shell: RippleShellTest.Shell = try await kit.open()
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

        // A full twist, then a double tap on the same ring: the twist's one turn, the taps add none.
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
        let turns: Int = Self.pointer(shell, sequence)
        #expect(turns == 1, "twist then double tap: \(turns) accepted turns")
        #expect(Self.pureActions(sequence, fixture: fixture) == 1, "the pure controller makes one turn")
        #expect(try kit.digest(shell) != opening, "the twist's turn changed the digest")
        try kit.close(shell, host, label: "F015")
    }

    // MARK: - F018/F043 camera clipping

    @Test func cameraClippingF018F043() async throws {
        try await FaultChecks.cameraClipping(kit, nudge: RippleShellTest.nudge)
    }

    // MARK: - F019/F044 two fingers release simultaneously

    @Test func twoFingerReleaseF019F044() async throws {
        let fixture: RippleClockworkInputTests.Fixture = try RippleClockworkInputTests.fixture(Self.inputLevel)
        let twist: (touch: Vec2, events: [PointerEvent]) = try Self.ringTwist(fixture)
        let shell: RippleShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)

        // Pointer 1 twists ring 0 while pointer 2 rests; both end on the same timestamp.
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
        #expect(Self.pointer(shell, repeated) == 0, "repeated ends added a turn")
        #expect(try kit.digest(shell) == digest, "repeated ends changed the digest")
        try kit.close(shell, host, label: "F019")
    }

    // MARK: - F021/F046 lost GL surface

    @Test func lostSurfaceF021F046() async throws {
        try await FaultChecks.lostSurface(kit, nudge: RippleShellTest.nudge)
    }

    // MARK: - F022/F047 disk write interruption

    @Test func diskWriteInterruptionF022F047() async throws {
        try await FaultChecks.diskWriteInterruption(kit, nudge: RippleShellTest.nudge)
    }

    // MARK: - F023/F048 restarted process

    @Test func restartedProcessF023F048() async throws {
        try await FaultChecks.restartedProcess(kit, nudge: RippleShellTest.nudge)
    }

    // MARK: - F024/F049 keyboard focus handoff

    @Test func keyboardFocusF024F049() async throws {
        let shell: RippleShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let made: (view: RippleClockworkInputView, forwarder: ClockPortForwarder) = try Self.inputView(for: shell)
        made.view.accessibilityFocus(gear: 0)
        #expect(made.view.interaction.selection == 0, "focus selected gear 0")
        let wanted: [ClockKeyCommand] = [.pendingUp, .apply]
        let table: [UIKeyCommand] = made.view.keyCommands ?? []
        for command in wanted {
            var key: UIKeyCommand?
            for candidate in table where RippleClockworkInputView.command(of: candidate) == command { key = candidate }
            let found: UIKeyCommand = try #require(key, "the key table has \(command)")
            let resolved: ClockKeyCommand = try #require(RippleClockworkInputView.command(of: found))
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
        try await FaultChecks.longProceduralScene(kit, win: RippleShellTest.win, wins: 4,
                                                  open: (control: "level.open", values: [5]), openedID: "rc-005",
                                                  frames: Self.longFrames, edge: Self.longEdge)
    }
}
#endif
