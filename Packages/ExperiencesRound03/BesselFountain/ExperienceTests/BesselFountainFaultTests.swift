// BesselFountainFaultTests — feature R03-G07-10 T-R03G0710-009 (agent I) (FR-R03G0710-005; US1; research R2,
// R3a, the Fountain's analogs of the archived fault table; after GradientLocksmithFaultTests of R03-G06-10 on the
// shared `FaultChecks`, line for line). The GL and input side of the archived fault cases R03-G07-F001 … F050, one
// test per GL-side fault kind, named by its two case ids (case f has kind (f − 1) mod 25, the numbering of
// `ArchivedScenarioPlan.faultKind` shared by every round-three game; the logic invariants of all 50 cases live in the
// scenario manifest, `fault-01` … `fault-50`, "nudge, idle steps" for every kind below). Every test opens the shell
// of `BesselFountainPresenter` with seed 0 (`FountainShellTest.kit`, in BesselFountainShellTest.swift) on bf-001,
// plays at most a few accepted actions and checks the digest kept and the drawing recovered, or a typed failure. The
// nudge of the shared bodies is the scenarios' (research R3a): f, the open level's first witness step
// `fountain.step [s, d, k]` (bf-001: `fountain.step [0, 1, 1]`, the level dial of its one amplitude slot raised a
// step, the level's whole witness; the fountain is judged only on `play.commit`, so the level stays playing):
//   F001/F026 context recreation      `FaultChecks.contextRecreation`: `recreateContext()` mid-level, frame drawn,
//                                     digest kept
//   F002/F027 rapid pause/resume      `FaultChecks.rapidPauseResume`: 20 suspend/resume pairs with a frame each, no
//                                     catch-up, digest kept
//   F004/F029 NaN payload             `FaultChecks.nanPayload`: `fountain.step [s, d, .nan]` refused
//                                     `.nonFinite(index: 2)` and `fountain.step [.nan, d, k]` through the port
//                                     refused `.nonFinite(index: 0)`, digest kept, no revision
//   F007/F032 end-of-level save       `FaultChecks.endOfLevelSave`: bf-001 won, snapshot, a fresh shell restores it
//                                     to the same digest, solved
//   F008/F033 thermal tier switch     `FaultChecks.tierSwitch`: tier 0 → 3 → 0 mid-level with frames, digest kept
//   F009/F034 display rotation        `FaultChecks.rotation`: live surface resized to the swapped size, frame drawn,
//                                     digest kept
//   F010/F035 motion reduction        `FaultChecks.motionReduction`: a reduce-motion shell reaches the same digests
//                                     through the nudge, undo and redo, frames drawn
//   F011/F036 screen reader focus     `FaultChecks.accessibilityTurn` on the adjustable element of f's dial (id
//                                     1000 + 2s + d): increment (selects the dial and steps it k = +1 = the nudge),
//                                     then activate (reads it)
//   F012/F037 corrupt save checksum   `FaultChecks.corruptSave`: a tampered encoded snapshot (payload
//                                     `{"level":"bf-002"}`) → `.checksumMismatch`; an undecodable payload →
//                                     `snapshot.corrupt`; the digest kept
//   F013/F038 shader variant failure  `FaultChecks.shaderFallbackAndRetry`: the lit drawing's setup seam
//                                     (`failSetupForTesting`) → `fallbackReason` and the flat frame; Retry (a new
//                                     context) draws lit again. The presenter's drawing is private to it, so the seam
//                                     is driven on `BesselFountainLitDrawing` itself at bf-001's start setting
//   F014/F039 memory warning          `FaultChecks.memoryWarning`: `shedCaches()` and the system warning, next frame
//                                     drawn, digest kept
//   F015/F040 double tap during drag  `FaultChecks.doubleTapDuringDrag`: pointer events through `handlePointer`: the
//                                     sweep's step is accepted exactly as the pure controller decides (at most
//                                     once), a double tap on the dial (it selects, sends nothing) adds none
//   F018/F043 camera clipping         `FaultChecks.cameraClipping`: extreme frame sizes (32 × 640, 640 × 32) are
//                                     non-blank
//   F019/F044 two-finger release      `FaultChecks.twoFingerRelease`: two pointers ending together: the pure
//                                     controller's count, at most one action, repeated ends add none
//   F021/F046 lost GL surface         `FaultChecks.lostSurface`: the surface resized to 0 × 0 (no frame), then back,
//                                     frame drawn
//   F022/F047 disk write interruption `FaultChecks.diskWriteInterruption` with `hint.next` as its nudge (as Color
//                                     Alchemy Spires' F022): the check sends its nudge twice, and a second
//                                     `fountain.step [0, 1, 1]` on bf-001 is refused (level limit 1); the
//                                     core accepts `hint.next` twice (the ladder is capped); a truncated snapshot is
//                                     refused; the previous snapshot restores to its digest
//   F023/F048 restarted process       `FaultChecks.restartedProcess`: snapshot, close, a new shell restores it, same
//                                     digest, frame drawn
//   F024/F049 keyboard focus handoff  `FaultChecks.keyboardHandoff`: the accessibility activate of f's dial element
//                                     selects it and sends nothing; then the key command of the input view's table
//                                     → (`.step(dial: d, direction: k)`, ↑ "Raise level" on bf-001) steps the
//                                     selected dial (= the nudge)
//   F025/F050 long procedural scene   `FaultChecks.longProceduralScene`: bf-001 … bf-004 won by their certified
//                                     witnesses, bf-005 opened, 120 frames at tier 0, digest kept
// Activating a dial's element selects it and reads it (`BesselFountainInteraction.accessibility`, R03-G07-06
// research D7), so the focus handoff of F024 is the element's activate. The input-view cases (F011, F024) drive
// `BesselFountainInputView` over the bf-001 fixture of `BesselFountainInputTests` with an output handler that
// forwards its play actions to the shell's port (the shared `ExperiencePortForwarder` with the presenter's
// `control(for:)`), as the presenter's panel view does; the view itself is built inside the presenter and is not
// reachable through the shell. The pointer cases (F015, F019) sweep f's dial by 1.5 step travels in f's direction
// (the input tests' sweep, 6 moves of 0.25 step travel, around the slot's mode ring when the shared ring is usable,
// else along screen x; one `.step(slot: s, dial: d, direction: k)` on release) from a view point that picks the dial
// clear of the ring centre, both resolved by the input tests' `twist`, `partPoint` and `sweep` at the authored camera.
// Seed 0 everywhere; small frames; at most 120 frames; no sleep, no clock, no wall-clock assertion. Explicit types,
// plain loops.
#if os(iOS)
import BesselFountainCore
import Foundation
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreUI
@testable import BesselFountainExperience
@testable import BesselFountainScene

/// The GL and input side of the archived fault cases F001 … F050 for Bessel Fountain, one test per GL-side fault
/// kind, each with seed 0, the digest kept and the drawing recovered or a typed failure (see the file header).
@Suite(.serialized) @MainActor struct BesselFountainFaultTests {
    /// Forwards the play actions of an input view's outputs to a port and keeps what was sent (the shared
    /// `ExperiencePortForwarder` with the presenter's `control(for:)` as its map).
    typealias Forwarder = ExperiencePortForwarder<BesselFountainAction>

    /// The level of the input and pointer cases: the opening level.
    static let inputLevel: String = FountainShellTest.openingID
    /// The view size of the pointer cases, points (the input tests' portrait viewport).
    static let viewSize: Vec2 = FountainShellTest.viewSize
    /// The time of the first event of a sweep, seconds on the event clock.
    static let sweepStart: Double = 1
    /// The offset of the resting second pointer of F019 from the sweep's touch-down, points.
    static let secondOffset: Vec2 = Vec2(40, 40)
    /// The tampered payload of F012: another level's id under the old checksum.
    static let tamperedPayload: String = #"{"level":"bf-002"}"#
    /// The level `level.open [5]` opens after four wins in F025.
    static let longSceneID: String = "bf-005"

    /// The shell kit.
    let kit: FountainShellTest.Kit = FountainShellTest.kit

    // MARK: - Helpers

    /// The nudge of every shared body: f, the open level's first witness step `fountain.step [s, d, k]` (research
    /// R3a).
    static func nudge(_ shell: FountainShellTest.Shell) throws -> FountainShellTest.Control {
        try FountainShellTest.nudge(shell)
    }

    /// The slot, dial and direction of a `fountain.step [s, d, k]` control (d 0 is the mode dial, 1 the level dial).
    static func step(_ control: FountainShellTest.Control) throws -> FountainMove {
        try #require(control.control == "fountain.step" && control.values.count == 3,
                     "not a step: \(control.control) \(control.values)")
        let dial: FountainDial = control.values[1] == 0 ? .mode : .level
        return FountainMove(slot: Int(control.values[0]), dial: dial, direction: Int(control.values[2]))
    }

    /// The bf-001 fixture of the input tests (start state, tier-0 snapshot, pickables).
    static func fixture() throws -> BesselFountainInputTests.Fixture {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        return try BesselFountainInputTests.fixture(Self.inputLevel, curriculum: curriculum)
    }

    /// An input view over bf-001 at its start (the input tests' fixture) whose play actions reach `shell`'s port.
    static func inputView(for shell: FountainShellTest.Shell) throws
        -> (view: BesselFountainInputView, forwarder: Forwarder) {
        let fixture: BesselFountainInputTests.Fixture = try Self.fixture()
        let core: BesselFountainExperienceCore = try FountainShellTest.kit.core(shell)
        #expect(core.levelID == fixture.level.id, "the shell is at \(core.levelID)")
        let view: BesselFountainInputView = BesselFountainInputView()
        let forwarder: Forwarder = view.layOutForwarding(
            to: shell.port, size: Self.viewSize, map: BesselFountainPresenter.control(for:),
            actions: { (output: FountainInteractionOutput) -> [BesselFountainAction] in output.actions })
        view.update(level: core.play.level, snapshot: fixture.snapshot, state: core.playState)
        return (view, forwarder)
    }

    /// The accessibility element of dial `dial` of slot `slot` (id 1000 + 2 · slot, + 1 for the level dial;
    /// data-model.md §Accessibility elements) of `view`.
    static func dialElement(_ view: BesselFountainInputView, slot: Int,
                            dial: FountainDial) throws -> UIAccessibilityElement {
        let id: Int = BesselFountainInputTests.elementID(slot: slot, dial: dial)
        let found: UIAccessibilityElement? = SceneAccessibilityProbe.elements(of: view)[id]
        return try #require(found, "slot \(slot) \(dial) has an accessibility element (id \(id))")
    }

    /// The number of play actions the pure controller makes for `events` on bf-001 at its start (the shared
    /// `FaultChecks.pureActions`).
    static func pureActions(_ events: [PointerEvent], fixture: BesselFountainInputTests.Fixture) -> Int {
        FaultChecks.pureActions(events, driver: BesselFountainInputTests.makePure(fixture, view: Self.viewSize),
                                viewport: Self.viewSize, snapshot: fixture.snapshot, state: fixture.state,
                                tick: fixture.state.lastTick,
                                actions: { (output: FountainInteractionOutput) -> Int in output.actions.count })
    }

    /// Hands `events` to the shell's canvas; the accepted actions it caused (`FaultChecks.pointerActions`).
    static func pointer(_ shell: FountainShellTest.Shell, _ events: [PointerEvent]) -> Int {
        FaultChecks.pointerActions(shell, events, viewSize: Self.viewSize)
    }

    /// The sweep of f's dial (bf-001's first witness step) at the authored camera: the touch-down point (a view
    /// point that picks the dial, clear of the slot's ring centre) and the one-pointer sweep of 1.5 step travels in
    /// f's direction from it (one `.step(slot: s, dial: d, direction: k)` on release).
    static func twist(_ fixture: BesselFountainInputTests.Fixture) throws
        -> (touch: Vec2, events: [PointerEvent]) {
        guard let move = fixture.entry.steps.first else {
            Issue.record("\(fixture.level.id) has no witness step for a sweep")
            throw ExperienceShellKitFailure("no sweep on \(fixture.level.id)")
        }
        let camera: OrbitCamera = BesselFountainInputTests.makePure(fixture, view: Self.viewSize).camera
        let ring: RingTwist? = BesselFountainInputTests.twist(fixture, slot: move.slot, camera: camera,
                                                              view: Self.viewSize)
        let start: Vec2? = BesselFountainInputTests.partPoint(fixture, id: move.slot,
                                                              wanted: .dial(slot: move.slot, dial: move.dial),
                                                              camera: camera, view: Self.viewSize, twist: ring)
        let touch: Vec2 = try #require(start, "a view point picks slot \(move.slot) \(move.dial)")
        let events: [PointerEvent] = BesselFountainInputTests.sweep(from: touch, ring: ring,
                                                                    direction: move.direction, t0: Self.sweepStart,
                                                                    release: true)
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
        try await FaultChecks.nanPayload(kit) { (shell: FountainShellTest.Shell) in
            let move: FountainMove = try Self.step(try Self.nudge(shell))
            let dial: Double = move.dial == .mode ? 0 : 1
            return (handle: (control: (control: "fountain.step", values: [Double(move.slot), dial, Double.nan]),
                             label: "NaN step"),
                    port: (control: (control: "fountain.step", values: [Double.nan, dial, Double(move.direction)]),
                           label: "NaN slot"))
        }
    }

    // MARK: - F007/F032 end-of-level save

    @Test func endOfLevelSaveF007F032() async throws {
        try await FaultChecks.endOfLevelSave(kit, solvedCode: PuzzleCoreParts.solvedCode, win: FountainShellTest.win)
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
        let shell: FountainShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let nudge: FountainShellTest.Control = try Self.nudge(shell)
        let move: FountainMove = try Self.step(nudge)
        try #require(move.direction == 1, "the increment steps +1; f is \(nudge.values)")
        let made: (view: BesselFountainInputView, forwarder: Forwarder) = try Self.inputView(for: shell)
        let element: UIAccessibilityElement = try Self.dialElement(made.view, slot: move.slot, dial: move.dial)
        // Increment selects f's dial and steps it +1 (the nudge); activate then reads it and sends nothing.
        try await FaultChecks.accessibilityTurn(kit, shell: shell, host: host, element: element,
                                                forwarder: made.forwarder, control: nudge, unit: "step")
    }

    // MARK: - F012/F037 corrupt save checksum

    @Test func corruptSaveF012F037() async throws {
        try await FaultChecks.corruptSave(kit, nudge: Self.nudge, tamperedPayload: Self.tamperedPayload)
    }

    // MARK: - F013/F038 shader variant compile failure

    @Test func shaderVariantFailureF013F038() throws {
        let fixture: BesselFountainInputTests.Fixture = try Self.fixture()
        let look: FountainLook = try FountainLookTable.standard.look(tier: 0)
        let drawing: BesselFountainLitDrawing = BesselFountainLitDrawing(level: fixture.level,
                                                                         setting: fixture.state.setting,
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
        let fixture: BesselFountainInputTests.Fixture = try Self.fixture()
        let drag: (touch: Vec2, events: [PointerEvent]) = try Self.twist(fixture)
        // A tap of a second pointer on f's dial while the sweep is held, then a full sweep and a double tap on the
        // same point: the sweep's one step; a tap on a dial selects it and sends nothing.
        try await FaultChecks.doubleTapDuringDrag(kit, gesture: drag.events, tap: drag.touch,
                                                  pure: { Self.pureActions($0, fixture: fixture) },
                                                  pointer: { Self.pointer($0, $1) },
                                                  name: "sweep", unit: "step")
    }

    // MARK: - F018/F043 camera clipping

    @Test func cameraClippingF018F043() async throws {
        try await FaultChecks.cameraClipping(kit, nudge: Self.nudge)
    }

    // MARK: - F019/F044 two fingers release simultaneously

    @Test func twoFingerReleaseF019F044() async throws {
        let fixture: BesselFountainInputTests.Fixture = try Self.fixture()
        let drag: (touch: Vec2, events: [PointerEvent]) = try Self.twist(fixture)
        // Pointer 1 sweeps f's dial while pointer 2 rests; both end on the same timestamp.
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
        // The check sends its nudge twice; a second `fountain.step [0, 1, 1]` on bf-001 is refused (`levelLimit` or
        // `pumpOverrun`: the level dial is at its limit 1 after one step), so the two saves come from two hint steps,
        // which the core accepts twice (the ladder is capped) and keeps in the snapshot, as Color Alchemy Spires' F022.
        try await FaultChecks.diskWriteInterruption(kit, nudge: { _ in (control: "hint.next", values: []) })
    }

    // MARK: - F023/F048 restarted process

    @Test func restartedProcessF023F048() async throws {
        try await FaultChecks.restartedProcess(kit, nudge: Self.nudge)
    }

    // MARK: - F024/F049 keyboard focus handoff

    @Test func keyboardFocusF024F049() async throws {
        try await FaultChecks.keyboardHandoff(
            kit, unit: "step",
            resolve: { (key: UIKeyCommand) -> FountainKeyCommand? in BesselFountainInputView.command(of: key) },
            lookup: { (command: FountainKeyCommand, keys: [UIKeyCommand]) -> UIKeyCommand? in
                BesselFountainInputTests.key(for: command, in: keys)
            },
            focus: { (shell: FountainShellTest.Shell)
                throws -> KeyboardHandoff<BesselFountainAction, FountainKeyCommand> in
                let nudge: FountainShellTest.Control = try Self.nudge(shell)
                let move: FountainMove = try Self.step(nudge)
                let made: (view: BesselFountainInputView, forwarder: Forwarder) = try Self.inputView(for: shell)
                let element: UIAccessibilityElement = try Self.dialElement(made.view, slot: move.slot,
                                                                           dial: move.dial)
                // The handoff: activating the focused dial selects it, reads it and sends nothing.
                _ = element.accessibilityActivate()
                let wanted: FountainSelection = .dial(slot: move.slot, dial: move.dial)
                let selected: FountainSelection? = made.view.driver?.selection
                #expect(selected == wanted, "focus selected \(wanted): \(String(describing: selected))")
                #expect(made.forwarder.sent.isEmpty, "the focus sent \(made.forwarder.sent)")
                let view: BesselFountainInputView = made.view
                return KeyboardHandoff(forwarder: made.forwarder, keys: view.keyCommands ?? [],
                                       commands: [.step(dial: move.dial, direction: move.direction)],
                                       control: nudge,
                                       perform: { (command: FountainKeyCommand) in view.perform(command) })
            })
    }

    // MARK: - F025/F050 long procedural scene

    @Test func longProceduralSceneF025F050() async throws {
        try await FaultChecks.longProceduralScene(kit, win: FountainShellTest.win, openedID: Self.longSceneID)
    }
}
#endif
