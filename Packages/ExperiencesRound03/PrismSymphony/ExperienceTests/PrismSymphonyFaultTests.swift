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
//   F015/F040 double tap during drag  `FaultChecks.doubleTapDuringDrag`: pointer events through `handlePointer`: the
//                                     twist's action is accepted exactly as the pure controller decides (at most
//                                     once), a double tap adds none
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
// R03-G06-06 T-R03G0606-053 (agent Z): F011 finds and requires its element here, then runs the shared
// `FaultChecks.accessibilityTurn` (the drive, the forwarded control, the bare digest, a non-blank frame).
// R03-G06-10 (T-R03G0610-007): F024 adopts the lift S7 `FaultChecks.keyboardHandoff` (focus and selection stay here).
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
import VisualCoreUI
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
        let view: PrismSymphonyInputView = PrismSymphonyInputView()
        let forwarder: PrismPortForwarder = view.layOutForwarding(
            to: shell.port, size: PrismSymphonyInputTests.viewport, map: PrismShellTest.control,
            actions: { (output: PrismInteractionOutput) -> [PrismSymphonyAction] in output.actions })
        view.update(level: core.play.level, snapshot: fixture.snapshot, state: core.playState,
                    tick: core.playState.lastTick + 1)
        return (view, forwarder)
    }

    /// The number of play actions the pure controller makes for `events` on ps-001 at its start (the shared
    /// `FaultChecks.pureActions`).
    static func pureActions(_ events: [PointerEvent], fixture: PrismSymphonyInputTests.Fixture) -> Int {
        FaultChecks.pureActions(events, driver: PrismSymphonyInputTests.makePure(fixture),
                                viewport: PrismShellTest.viewSize, snapshot: fixture.snapshot, state: fixture.state,
                                tick: PrismSymphonyInputTests.tick,
                                actions: { (output: PrismInteractionOutput) -> Int in output.actions.count })
    }

    /// Hands `events` to the shell's canvas; the accepted actions it caused (`FaultChecks.pointerActions`).
    static func pointer(_ shell: PrismShellTest.Shell, _ events: [PointerEvent]) -> Int {
        FaultChecks.pointerActions(shell, events, viewSize: PrismShellTest.viewSize)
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
        let events: [PointerEvent] = ScenePointerScript.twist(from: touch.touch, twist: touch.twist,
                                                                       arc: arc, moves: Self.twistMoves).events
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
        let found: UIAccessibilityElement? = SceneAccessibilityProbe.elements(of: made.view)[prism]
        let element: UIAccessibilityElement = try #require(found, "prism \(prism) has an accessibility element")
        try await FaultChecks.accessibilityTurn(kit, shell: shell, host: host, element: element,
                                                forwarder: made.forwarder, control: turn,
                                                reference: "prism.turn [p, 1]")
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
        try FaultChecks.shaderFallbackAndRetry(kit, drawing: drawing, gpuParts: { $0.gpuParts },
                                               failSetup: { $0.failSetupForTesting = $1 })
    }

    // MARK: - F014/F039 out of memory warning

    @Test func memoryWarningF014F039() async throws {
        try await FaultChecks.memoryWarning(kit, nudge: Self.turn)
    }

    // MARK: - F015/F040 double tap during drag

    @Test func doubleTapDuringDragF015F040() async throws {
        let fixture: PrismSymphonyInputTests.Fixture = try PrismSymphonyInputTests.fixture(Self.inputLevel)
        let twist: (touch: Vec2, events: [PointerEvent]) = try Self.prismTwist(fixture)
        // A tap of a second pointer while the twist is held, then a full twist and a double tap on the same prism:
        // the twist's one action, the taps add none.
        try await FaultChecks.doubleTapDuringDrag(kit, gesture: twist.events, tap: twist.touch,
                                                  pure: { Self.pureActions($0, fixture: fixture) },
                                                  pointer: { Self.pointer($0, $1) },
                                                  name: "twist", unit: "action")
    }

    // MARK: - F018/F043 camera clipping

    @Test func cameraClippingF018F043() async throws {
        try await FaultChecks.cameraClipping(kit, nudge: Self.turn)
    }

    // MARK: - F019/F044 two fingers release simultaneously

    @Test func twoFingerReleaseF019F044() async throws {
        let fixture: PrismSymphonyInputTests.Fixture = try PrismSymphonyInputTests.fixture(Self.inputLevel)
        let twist: (touch: Vec2, events: [PointerEvent]) = try Self.prismTwist(fixture)
        // Pointer 1 twists the prism while pointer 2 rests; both end on the same timestamp.
        try await FaultChecks.twoFingerRelease(kit, gesture: twist.events,
                                               second: Vec2(twist.touch.x + 40, twist.touch.y + 40),
                                               secondBegan: 1,
                                               pure: { Self.pureActions($0, fixture: fixture) },
                                               pointer: { Self.pointer($0, $1) })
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
        // The shared F024 (`FaultChecks.keyboardHandoff`): shell, host and frame; then the focus below; then → and
        // Return from the key table (the input tests' lookup), the forwarded turn, the bare digest and the close.
        try await FaultChecks.keyboardHandoff(
            kit, unit: "turn", resolve: { (key: UIKeyCommand) -> PrismKeyCommand? in
                PrismSymphonyInputView.command(of: key)
            },
            lookup: { (command: PrismKeyCommand, keys: [UIKeyCommand]) -> UIKeyCommand? in
                PrismSymphonyInputTests.key(for: command, in: keys)
            },
            focus: { (shell: PrismShellTest.Shell) -> KeyboardHandoff<PrismSymphonyAction, PrismKeyCommand> in
                let turn: PrismShellTest.Control = try Self.turn(shell)
                let prism: Int = try PrismShellTest.firstAdjustable(shell)
                let made: (view: PrismSymphonyInputView, forwarder: PrismPortForwarder) =
                    try Self.inputView(for: shell)
                made.view.accessibilityFocus(id: prism)
                #expect(made.view.interaction?.selection == .prism(prism), "focus selected prism \(prism)")
                let view: PrismSymphonyInputView = made.view
                return KeyboardHandoff(forwarder: made.forwarder, keys: made.view.keyCommands ?? [],
                                       commands: [.pendingUp, .apply], control: turn,
                                       reference: "prism.turn [p, 1]",
                                       perform: { (command: PrismKeyCommand) in view.perform(command) })
            })
    }

    // MARK: - F025/F050 long procedural scene

    @Test func longProceduralSceneF025F050() async throws {
        try await FaultChecks.longProceduralScene(kit, win: PrismShellTest.win, openedID: "ps-005")
    }
}
#endif
