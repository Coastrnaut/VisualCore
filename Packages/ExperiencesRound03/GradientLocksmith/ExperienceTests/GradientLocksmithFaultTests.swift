// GradientLocksmithFaultTests — feature R03-G06-10 T-R03G0610-011 (agent I) (FR-R03G0610-005; US1; research R2,
// R3a, Locksmith's analogs of the archived fault table; after ColorAlchemySpiresFaultTests of R03-G05-10 as adopted
// onto the shared `FaultChecks`, and HarmonicArchipelagoFaultTests' F024 on the shared keyboard handoff, lift S7). The
// GL and input side of the archived fault cases R03-G06-F001 … F050, one test per GL-side fault kind, named by its
// two case ids (case f has kind (f − 1) mod 25, the numbering of `ArchivedScenarioPlan.faultKind` shared by every
// round-three game; the logic invariants of all 50 cases live in the scenario manifest, `fault-01` … `fault-50`,
// "nudge, idle steps" for every kind below). Every test opens the shell of `GradientLocksmithPresenter` with seed 0
// (`LocksmithShellTest.kit`, in GradientLocksmithShellTest.swift) on gl-001, plays at most a few accepted actions and
// checks the digest kept and the drawing recovered, or a typed failure. The nudge of the shared bodies is the
// scenarios' (research R3a): `lock.turn [w0, 1]` with w0 the open level's first free wheel (gl-001: `lock.turn
// [1, 1]`, the level's whole witness; the lock opens only on `play.commit`, so the level stays playing):
//   F001/F026 context recreation      `FaultChecks.contextRecreation`: `recreateContext()` mid-level, frame drawn,
//                                     digest kept
//   F002/F027 rapid pause/resume      `FaultChecks.rapidPauseResume`: 20 suspend/resume pairs with a frame each, no
//                                     catch-up, digest kept
//   F004/F029 NaN payload             `FaultChecks.nanPayload`: `lock.turn [w0, .nan]` refused
//                                     `.nonFinite(index: 1)` and `lock.turn [.nan, 1]` through the port refused
//                                     `.nonFinite(index: 0)`, digest kept, no revision
//   F007/F032 end-of-level save       `FaultChecks.endOfLevelSave`: gl-001 won, snapshot, a fresh shell restores it
//                                     to the same digest, solved
//   F008/F033 thermal tier switch     `FaultChecks.tierSwitch`: tier 0 → 3 → 0 mid-level with frames, digest kept
//   F009/F034 display rotation        `FaultChecks.rotation`: live surface resized to the swapped size, frame drawn,
//                                     digest kept
//   F010/F035 motion reduction        `FaultChecks.motionReduction`: a reduce-motion shell reaches the same digests
//                                     through the nudge, undo and redo, frames drawn
//   F011/F036 screen reader focus     `FaultChecks.accessibilityTurn` on wheel w0's adjustable element (id w0):
//                                     increment (selects w0 and turns it +1 = the nudge), then activate (reads it)
//   F012/F037 corrupt save checksum   `FaultChecks.corruptSave`: a tampered encoded snapshot (payload
//                                     `{"level":"gl-002"}`) → `.checksumMismatch`; an undecodable payload →
//                                     `snapshot.corrupt`; the digest kept
//   F013/F038 shader variant failure  `FaultChecks.shaderFallbackAndRetry`: the lit drawing's setup seam
//                                     (`failSetupForTesting`) → `fallbackReason` and the Lambert frame; Retry (a new
//                                     context) draws lit again. The presenter's drawing is private to it, so the seam
//                                     is driven on `GradientLocksmithLitDrawing` itself at gl-001's start offsets
//   F014/F039 memory warning          `FaultChecks.memoryWarning`: `shedCaches()` and the system warning, next frame
//                                     drawn, digest kept
//   F015/F040 double tap during drag  `FaultChecks.doubleTapDuringDrag`: pointer events through `handlePointer`: the
//                                     twist's turn is accepted exactly as the pure controller decides (at most
//                                     once), a double tap on the wheel (it selects, sends nothing) adds none
//   F018/F043 camera clipping         `FaultChecks.cameraClipping`: extreme frame sizes (32 × 640, 640 × 32) are
//                                     non-blank
//   F019/F044 two-finger release      `FaultChecks.twoFingerRelease`: two pointers ending together: the pure
//                                     controller's count, at most one action, repeated ends add none
//   F021/F046 lost GL surface         `FaultChecks.lostSurface`: the surface resized to 0 × 0 (no frame), then back,
//                                     frame drawn
//   F022/F047 disk write interruption `FaultChecks.diskWriteInterruption`: the nudge twice (two +1 turns of w0, both
//                                     legal within gl-001's budget 5), a truncated snapshot is refused; the previous
//                                     snapshot restores to its digest
//   F023/F048 restarted process       `FaultChecks.restartedProcess`: snapshot, close, a new shell restores it, same
//                                     digest, frame drawn
//   F024/F049 keyboard focus handoff  `FaultChecks.keyboardHandoff`: the accessibility activate of wheel w0's element
//                                     selects it and sends nothing; then the key command of the input view's table
//                                     → (`.turn(1)`) turns the focused wheel (= the nudge)
//   F025/F050 long procedural scene   `FaultChecks.longProceduralScene`: gl-001 … gl-004 won by their certified
//                                     witnesses, gl-005 opened, 120 frames at tier 0, digest kept
// Activating a wheel's element selects it and reads it (`GradientLocksmithInteraction.accessibility`, R03-G06-06
// research D7), so the focus handoff of F024 is the element's activate. The input-view cases (F011, F024) drive
// `GradientLocksmithInputView` over the gl-001 fixture of `GradientLocksmithInputTests` with an output handler that
// forwards its play actions to the shell's port (the shared `ExperiencePortForwarder` with the presenter's
// `control(for:)`), as the presenter's panel view does; the view itself is built inside the presenter and is not
// reachable through the shell. The pointer cases (F015, F019) twist free wheel w0 by 1.5 step travels in its
// positive sense (the input tests' twist, 6 moves of 0.25 step travel; one `.turn(wheel: w0, direction: 1)` on
// release) from a view point that picks w0 clear of the ring centre, both resolved by the input tests' `twist` and
// `partPoint` at the authored camera. Seed 0 everywhere; small frames; at most 120 frames; no sleep, no clock, no
// wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import GradientLocksmithCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreUI
@testable import GradientLocksmithExperience
@testable import GradientLocksmithScene

/// The GL and input side of the archived fault cases F001 … F050 for Gradient Locksmith, one test per GL-side fault
/// kind, each with seed 0, the digest kept and the drawing recovered or a typed failure (see the file header).
@Suite(.serialized) @MainActor struct GradientLocksmithFaultTests {
    /// Forwards the play actions of an input view's outputs to a port and keeps what was sent (the shared
    /// `ExperiencePortForwarder` with the presenter's `control(for:)` as its map).
    typealias Forwarder = ExperiencePortForwarder<GradientLocksmithAction>

    /// The level of the input and pointer cases: the opening level.
    static let inputLevel: String = LocksmithShellTest.openingID
    /// The view size of the pointer cases, points (the input tests' portrait viewport).
    static let viewSize: Vec2 = LocksmithShellTest.viewSize
    /// The time of the first event of a twist, seconds on the event clock.
    static let twistStart: Double = 1
    /// The offset of the resting second pointer of F019 from the twist's touch-down, points.
    static let secondOffset: Vec2 = Vec2(40, 40)
    /// The tampered payload of F012: another level's id under the old checksum.
    static let tamperedPayload: String = #"{"level":"gl-002"}"#
    /// The level `level.open [5]` opens after four wins in F025.
    static let longSceneID: String = "gl-005"

    /// The shell kit.
    let kit: LocksmithShellTest.Kit = LocksmithShellTest.kit

    // MARK: - Helpers

    /// The nudge of every shared body: `lock.turn [w0, 1]` (research R3a).
    static func nudge(_ shell: LocksmithShellTest.Shell) throws -> LocksmithShellTest.Control {
        try LocksmithShellTest.nudge(shell)
    }

    /// The gl-001 fixture of the input tests (start state, tier-0 snapshot, pickables).
    static func fixture() throws -> GradientLocksmithInputTests.Fixture {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        return try GradientLocksmithInputTests.fixture(Self.inputLevel, curriculum: curriculum)
    }

    /// An input view over gl-001 at its start (the input tests' fixture) whose play actions reach `shell`'s port.
    static func inputView(for shell: LocksmithShellTest.Shell) throws
        -> (view: GradientLocksmithInputView, forwarder: Forwarder) {
        let fixture: GradientLocksmithInputTests.Fixture = try Self.fixture()
        let core: GradientLocksmithExperienceCore = try LocksmithShellTest.kit.core(shell)
        #expect(core.levelID == fixture.level.id, "the shell is at \(core.levelID)")
        let view: GradientLocksmithInputView = GradientLocksmithInputView()
        let forwarder: Forwarder = view.layOutForwarding(
            to: shell.port, size: Self.viewSize, map: GradientLocksmithPresenter.control(for:),
            actions: { (output: LockInteractionOutput) -> [GradientLocksmithAction] in output.actions })
        view.update(level: core.play.level, snapshot: fixture.snapshot, state: core.playState)
        return (view, forwarder)
    }

    /// The accessibility element of wheel `wheel` (id w, data-model.md §Accessibility elements) of `view`.
    static func wheelElement(_ view: GradientLocksmithInputView, wheel: Int) throws -> UIAccessibilityElement {
        let found: UIAccessibilityElement? = SceneAccessibilityProbe.elements(of: view)[wheel]
        return try #require(found, "wheel \(wheel) has an accessibility element")
    }

    /// The number of play actions the pure controller makes for `events` on gl-001 at its start (the shared
    /// `FaultChecks.pureActions`).
    static func pureActions(_ events: [PointerEvent], fixture: GradientLocksmithInputTests.Fixture) -> Int {
        FaultChecks.pureActions(events, driver: GradientLocksmithInputTests.makePure(fixture, view: Self.viewSize),
                                viewport: Self.viewSize, snapshot: fixture.snapshot, state: fixture.state,
                                tick: fixture.state.lastTick,
                                actions: { (output: LockInteractionOutput) -> Int in output.actions.count })
    }

    /// Hands `events` to the shell's canvas; the accepted actions it caused (`FaultChecks.pointerActions`).
    static func pointer(_ shell: LocksmithShellTest.Shell, _ events: [PointerEvent]) -> Int {
        FaultChecks.pointerActions(shell, events, viewSize: Self.viewSize)
    }

    /// The twist of the first free wheel w0 of gl-001 at the authored camera: the touch-down point (a view point
    /// that picks w0, clear of the ring centre) and the one-pointer twist of 1.5 step travels in the ring's positive
    /// sense from it (one `.turn(wheel: w0, direction: 1)` on release).
    static func twist(_ fixture: GradientLocksmithInputTests.Fixture) throws -> (touch: Vec2, events: [PointerEvent]) {
        guard let wheel = fixture.level.freeWheels.first else {
            Issue.record("\(fixture.level.id) has no free wheel for a twist")
            throw ExperienceShellKitFailure("no twist on \(fixture.level.id)")
        }
        let camera: OrbitCamera = GradientLocksmithInputTests.makePure(fixture, view: Self.viewSize).camera
        let ring: RingTwist? = GradientLocksmithInputTests.twist(fixture, wheel: wheel, camera: camera,
                                                                 view: Self.viewSize)
        let resolvedRing: RingTwist = try #require(ring, "wheel \(wheel) has a twist ring")
        let start: Vec2? = GradientLocksmithInputTests.partPoint(fixture, id: wheel, wanted: .wheel(wheel),
                                                                 camera: camera, view: Self.viewSize,
                                                                 twist: resolvedRing)
        let touch: Vec2 = try #require(start, "a view point picks wheel \(wheel)")
        let arc: Double = LockInputSettings.standard.stepTravel * GradientLocksmithInputTests.travelShare
        let events: [PointerEvent] = ScenePointerScript.twist(from: touch, twist: resolvedRing, arc: arc,
                                                              moves: GradientLocksmithInputTests.dragMoves,
                                                              t0: Self.twistStart).events
        return (touch, events)
    }

    // MARK: - F001/F026 EGL context recreation

    @Test func contextRecreationF001F026() async throws {
        try await FaultChecks.contextRecreation(kit, nudge: Self.nudge)
    }

    // MARK: - F002/F027 rapid pause/resume

    @Test func rapidPauseResumeF002F027() async throws {
        try await FaultChecks.rapidPauseResume(kit, nudge: Self.nudge)
    }

    // MARK: - F004/F029 NaN input payload

    @Test func nanPayloadF004F029() async throws {
        try await FaultChecks.nanPayload(kit) { (shell: LocksmithShellTest.Shell) in
            let wheel: Int = try LocksmithShellTest.firstFree(shell)
            return (handle: (control: (control: "lock.turn", values: [Double(wheel), Double.nan]),
                             label: "NaN turn"),
                    port: (control: (control: "lock.turn", values: [Double.nan, 1]), label: "NaN wheel"))
        }
    }

    // MARK: - F007/F032 end-of-level save

    @Test func endOfLevelSaveF007F032() async throws {
        try await FaultChecks.endOfLevelSave(kit, solvedCode: PuzzleCoreParts.solvedCode, win: LocksmithShellTest.win)
    }

    // MARK: - F008/F033 graphics thermal tier switch

    @Test func tierSwitchF008F033() async throws {
        try await FaultChecks.tierSwitch(kit, nudge: Self.nudge)
    }

    // MARK: - F009/F034 display rotation

    @Test func rotationF009F034() async throws {
        try await FaultChecks.rotation(kit, nudge: Self.nudge)
    }

    // MARK: - F010/F035 motion reduction

    @Test func motionReductionF010F035() async throws {
        try await FaultChecks.motionReduction(kit, nudge: Self.nudge)
    }

    // MARK: - F011/F036 screen reader focus

    @Test func screenReaderFocusF011F036() async throws {
        let shell: LocksmithShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let wheel: Int = try LocksmithShellTest.firstFree(shell)
        let nudge: LocksmithShellTest.Control = try Self.nudge(shell)
        let made: (view: GradientLocksmithInputView, forwarder: Forwarder) = try Self.inputView(for: shell)
        let element: UIAccessibilityElement = try Self.wheelElement(made.view, wheel: wheel)
        // Increment selects w0 and turns it +1 (the nudge); activate then reads it and sends nothing.
        try await FaultChecks.accessibilityTurn(kit, shell: shell, host: host, element: element,
                                                forwarder: made.forwarder, control: nudge, unit: "turn")
    }

    // MARK: - F012/F037 corrupt save checksum

    @Test func corruptSaveF012F037() async throws {
        try await FaultChecks.corruptSave(kit, nudge: Self.nudge, tamperedPayload: Self.tamperedPayload)
    }

    // MARK: - F013/F038 shader variant compile failure

    @Test func shaderVariantFailureF013F038() throws {
        let fixture: GradientLocksmithInputTests.Fixture = try Self.fixture()
        let look: LockLook = try LockLookTable.standard.look(tier: 0)
        let drawing: GradientLocksmithLitDrawing = GradientLocksmithLitDrawing(level: fixture.level,
                                                                               offsets: fixture.state.offsets,
                                                                               look: look, reduceFlashing: false)
        drawing.setBeat(0)
        try FaultChecks.shaderFallbackAndRetry(kit, drawing: drawing, gpuParts: { $0.gpuParts },
                                               failSetup: { $0.failSetupForTesting = $1 })
    }

    // MARK: - F014/F039 out of memory warning

    @Test func memoryWarningF014F039() async throws {
        try await FaultChecks.memoryWarning(kit, nudge: Self.nudge)
    }

    // MARK: - F015/F040 double tap during drag

    @Test func doubleTapDuringDragF015F040() async throws {
        let fixture: GradientLocksmithInputTests.Fixture = try Self.fixture()
        let drag: (touch: Vec2, events: [PointerEvent]) = try Self.twist(fixture)
        // A tap of a second pointer on wheel w0 while the twist is held, then a full twist and a double tap on the
        // same point: the twist's one turn; a tap on a free wheel selects it and sends nothing.
        try await FaultChecks.doubleTapDuringDrag(kit, gesture: drag.events, tap: drag.touch,
                                                  pure: { Self.pureActions($0, fixture: fixture) },
                                                  pointer: { Self.pointer($0, $1) },
                                                  name: "twist", unit: "turn")
    }

    // MARK: - F018/F043 camera clipping

    @Test func cameraClippingF018F043() async throws {
        try await FaultChecks.cameraClipping(kit, nudge: Self.nudge)
    }

    // MARK: - F019/F044 two fingers release simultaneously

    @Test func twoFingerReleaseF019F044() async throws {
        let fixture: GradientLocksmithInputTests.Fixture = try Self.fixture()
        let drag: (touch: Vec2, events: [PointerEvent]) = try Self.twist(fixture)
        // Pointer 1 twists wheel w0 while pointer 2 rests; both end on the same timestamp.
        try await FaultChecks.twoFingerRelease(kit, gesture: drag.events,
                                               second: Vec2(drag.touch.x + Self.secondOffset.x,
                                                            drag.touch.y + Self.secondOffset.y),
                                               secondBegan: drag.events[0].timestamp,
                                               pure: { Self.pureActions($0, fixture: fixture) },
                                               pointer: { Self.pointer($0, $1) })
    }

    // MARK: - F021/F046 lost GL surface

    @Test func lostSurfaceF021F046() async throws {
        try await FaultChecks.lostSurface(kit, nudge: Self.nudge)
    }

    // MARK: - F022/F047 disk write interruption

    @Test func diskWriteInterruptionF022F047() async throws {
        // The check sends its nudge twice: two +1 turns of w0 are both legal (gl-001's budget is 5 and the lock opens
        // only on `play.commit`), so each save follows an accepted turn.
        try await FaultChecks.diskWriteInterruption(kit, nudge: Self.nudge)
    }

    // MARK: - F023/F048 restarted process

    @Test func restartedProcessF023F048() async throws {
        try await FaultChecks.restartedProcess(kit, nudge: Self.nudge)
    }

    // MARK: - F024/F049 keyboard focus handoff

    @Test func keyboardFocusF024F049() async throws {
        try await FaultChecks.keyboardHandoff(
            kit, unit: "turn",
            resolve: { (key: UIKeyCommand) -> LockKeyCommand? in GradientLocksmithInputView.command(of: key) },
            lookup: { (command: LockKeyCommand, keys: [UIKeyCommand]) -> UIKeyCommand? in
                GradientLocksmithInputTests.key(for: command, in: keys)
            },
            focus: { (shell: LocksmithShellTest.Shell)
                throws -> KeyboardHandoff<GradientLocksmithAction, LockKeyCommand> in
                let wheel: Int = try LocksmithShellTest.firstFree(shell)
                let nudge: LocksmithShellTest.Control = try Self.nudge(shell)
                let made: (view: GradientLocksmithInputView, forwarder: Forwarder) = try Self.inputView(for: shell)
                let element: UIAccessibilityElement = try Self.wheelElement(made.view, wheel: wheel)
                // The handoff: activating the focused wheel selects it, reads it and sends nothing.
                _ = element.accessibilityActivate()
                let selected: LockSelection? = made.view.driver?.selection
                #expect(selected == .wheel(wheel), "focus selected wheel \(wheel): \(String(describing: selected))")
                #expect(made.forwarder.sent.isEmpty, "the focus sent \(made.forwarder.sent)")
                let view: GradientLocksmithInputView = made.view
                return KeyboardHandoff(forwarder: made.forwarder, keys: view.keyCommands ?? [],
                                       commands: [.turn(1)], control: nudge,
                                       perform: { (command: LockKeyCommand) in view.perform(command) })
            })
    }

    // MARK: - F025/F050 long procedural scene

    @Test func longProceduralSceneF025F050() async throws {
        try await FaultChecks.longProceduralScene(kit, win: LocksmithShellTest.win, openedID: Self.longSceneID)
    }
}
#endif
