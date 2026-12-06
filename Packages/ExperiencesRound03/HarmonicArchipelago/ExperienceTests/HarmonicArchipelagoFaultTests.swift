// HarmonicArchipelagoFaultTests — feature R03-G04-10 T-R03G0410-011 (agent L) (FR-R03G0410-005; SC-R03G0410-003;
// US1; research R3a, Archipelago's analogs of the archived fault table; after PrismSymphonyFaultTests of
// R03-G03-10); the shared GL-side bodies since R03-G05-10 (T-R03G0510-007; research R2, lifts P1 and P3:
// `ExperienceShellKit`, `FaultChecks` and `ExperiencePortForwarder` of VisualCoreExperienceHost). The GL and input
// side of the archived fault cases, one test per GL-side fault kind, named by its two case ids (case f has kind
// (f − 1) mod 25, the numbering of `ArchivedScenarioPlan.faultKind` shared by every round-three game; the logic
// invariants of all 50 cases live in the scenario manifest, `fault-01` … `fault-50`). Every test opens the shell of
// `HarmonicArchipelagoPresenter` with seed 0 (`ArchipelagoShellTest.kit`, in HarmonicArchipelagoPresenterTests.swift)
// on ha-001 (one adjustable island, one fixed island, one bridge), plays at most a few accepted actions and checks
// the digest kept and the drawing recovered, or a typed failure. a is ha-001's first adjustable island and its tune
// (the nudge of the shared bodies) is `island.tunePhase [a, 1]` when the island has a phase control, otherwise
// `island.tuneMode [a, 1]`:
//   F001/F026 context recreation      `FaultChecks.contextRecreation`: `recreateContext()` mid-level (teardown +
//                                     setup), frame drawn, digest kept
//   F002/F027 rapid pause/resume      `FaultChecks.rapidPauseResume`: 20 suspend/resume pairs with a frame each, no
//                                     catch-up, digest kept
//   F004/F029 NaN payload             `FaultChecks.nanPayload`: `island.tunePhase [a, .nan]` refused
//                                     `.nonFinite(index: 1)`, `island.setMode [.nan, 0]` refused
//                                     `.nonFinite(index: 0)`, digest kept, no revision
//   F007/F032 end-of-level save       `FaultChecks.endOfLevelSave`: ha-001 won, snapshot, a fresh shell restores it
//                                     to the same digest, solved
//   F008/F033 thermal tier switch     `FaultChecks.tierSwitch`: tier 0 → 3 → 0 mid-level with frames, digest kept
//   F009/F034 display rotation        `FaultChecks.rotation`: live surface resized to the swapped size, frame drawn,
//                                     digest kept
//   F010/F035 motion reduction        `FaultChecks.motionReduction`: a reduce-motion shell reaches the same digests
//                                     through the tune, undo and redo, frames drawn
//   F011/F036 screen reader focus     the input view's accessibility increment + activate of island a's tuned
//                                     control (phase element 400 + a, or mode element a) = the tune of a by 1
//   F012/F037 corrupt save checksum   `FaultChecks.corruptSave`: a tampered encoded snapshot (payload
//                                     `{"level":"ha-002"}`) → `.checksumMismatch`; an undecodable payload →
//                                     `snapshot.corrupt`; the digest kept
//   F013/F038 shader variant failure  the lit drawing's setup seam (`failSetupForTesting`) → `fallbackReason` and the
//                                     unlit frame; Retry (a new context) draws lit again. The presenter's drawing is
//                                     private to it, so the seam is driven on `HarmonicArchipelagoLitDrawing` itself
//   F014/F039 memory warning          `FaultChecks.memoryWarning`: `shedCaches()` and the system warning, next frame
//                                     drawn, digest kept
//   F015/F040 double tap during drag  `FaultChecks.doubleTapDuringDrag`: pointer events through `handlePointer`: the
//                                     drag's action is accepted exactly as the pure controller decides (at most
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
//   F024/F049 keyboard focus handoff  accessibility focus onto island a's tuned control, then the key commands → (or
//                                     ↑ for a mode-only island) and Return of the input view's table tune the focused
//                                     island (= the tune of a by 1)
//   F025/F050 long procedural scene   `FaultChecks.longProceduralScene`: ha-001 … ha-004 won by their certified
//                                     witnesses, ha-005 opened, 120 frames at tier 0, digest kept
// The input-view cases (F011, F024) drive `HarmonicArchipelagoInputView` over the ha-001 fixture of
// `HarmonicArchipelagoInputTests` with an output handler that forwards its play actions to the shell's port
// (`ArchipelagoPortForwarder`, the shared `ExperiencePortForwarder` with `ArchipelagoShellTest.control`), as the
// presenter's controls do; the view itself is built inside `makeControls` and is not reachable through the shell. The
// pointer cases (F015, F019) use the input tests' drags (6 moves of 0.375 step travels, one action): the crown twist
// on the first adjustable island of ha-001 whose phase control a view point picks, else the rock drag on its mode
// control. Every issue text is unchanged. Seed 0 everywhere; small frames; at most 120 frames; no sleep, no clock, no
// wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import HarmonicArchipelagoCore
import HarmonicArchipelagoScene
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreUI
@testable import HarmonicArchipelagoExperience

/// Forwards the play actions of an input view's outputs to a port and keeps what was sent (test only; the shared
/// `ExperiencePortForwarder` with `ArchipelagoShellTest.control` as its map).
typealias ArchipelagoPortForwarder = ExperiencePortForwarder<HarmonicArchipelagoAction>

/// The GL and input side of the archived fault cases F001 … F050 for Harmonic Archipelago, one test per GL-side fault
/// kind, each with seed 0, the digest kept and the drawing recovered or a typed failure (see the file header).
@Suite(.serialized) @MainActor struct HarmonicArchipelagoFaultTests {
    /// The level of the input and pointer cases: the opening level.
    static let inputLevel: String = ArchipelagoShellTest.openingID
    /// The share of a step travel of one drag move, in step travels (the input tests' drag).
    static let dragShare: Double = 0.375
    /// The moves of one drag (2.25 step travels: one action).
    static let dragMoves: Int = 6

    /// The shell kit.
    let kit: ArchipelagoShellTest.Kit = ArchipelagoShellTest.kit

    // MARK: - Helpers

    /// Whether the tune of island `island` of the shell's open level is a phase tune (else a mode tune).
    static func tunesPhase(_ shell: ArchipelagoShellTest.Shell, island: Int) throws -> Bool {
        let level: HarmonicArchipelagoLevel = try ArchipelagoShellTest.kit.core(shell).play.level
        return level.islands[island].hasPhaseControl
    }

    /// The first tune of every case: `island.tunePhase [a, 1]` (or `island.tuneMode [a, 1]` for a mode-only island)
    /// on the shell's first adjustable island a.
    static func turn(_ shell: ArchipelagoShellTest.Shell) throws -> ArchipelagoShellTest.Control {
        let island: Int = try ArchipelagoShellTest.firstAdjustable(shell)
        let phase: Bool = try tunesPhase(shell, island: island)
        return (control: phase ? "island.tunePhase" : "island.tuneMode", values: [Double(island), 1])
    }

    /// The accessibility element id of island `island`'s tuned control: its phase element 400 + i, else its mode
    /// element i (data-model.md §Accessibility elements).
    static func elementID(_ shell: ArchipelagoShellTest.Shell, island: Int) throws -> Int {
        try tunesPhase(shell, island: island) ? HarmonicArchipelagoPicking.phaseElementBase + island : island
    }

    /// An input view over ha-001 at its start (the input tests' fixture) whose play actions reach `shell`'s port.
    static func inputView(for shell: ArchipelagoShellTest.Shell) throws
        -> (view: HarmonicArchipelagoInputView, forwarder: ArchipelagoPortForwarder) {
        let fixture: HarmonicArchipelagoInputTests.Fixture = try HarmonicArchipelagoInputTests.fixture(Self.inputLevel)
        let core: HarmonicArchipelagoExperienceCore = try ArchipelagoShellTest.kit.core(shell)
        #expect(core.levelID == fixture.level.id, "the shell is at \(core.levelID)")
        let view: HarmonicArchipelagoInputView = HarmonicArchipelagoInputView()
        let forwarder: ArchipelagoPortForwarder = view.layOutForwarding(
            to: shell.port, size: HarmonicArchipelagoInputTests.viewport, map: ArchipelagoShellTest.control,
            actions: { (output: ArchipelagoInteractionOutput) -> [HarmonicArchipelagoAction] in output.actions })
        view.update(level: core.play.level, snapshot: fixture.snapshot, state: core.playState,
                    tick: core.playState.lastTick + 1)
        return (view, forwarder)
    }

    /// The number of play actions the pure controller makes for `events` on ha-001 at its start (the shared
    /// `FaultChecks.pureActions`).
    static func pureActions(_ events: [PointerEvent], fixture: HarmonicArchipelagoInputTests.Fixture) -> Int {
        FaultChecks.pureActions(events, driver: HarmonicArchipelagoInputTests.makePure(fixture),
                                viewport: ArchipelagoShellTest.viewSize, snapshot: fixture.snapshot,
                                state: fixture.state, tick: HarmonicArchipelagoInputTests.tick(fixture),
                                actions: { (output: ArchipelagoInteractionOutput) -> Int in output.actions.count })
    }

    /// Hands `events` to the shell's canvas; the accepted actions it caused (`FaultChecks.pointerActions`).
    static func pointer(_ shell: ArchipelagoShellTest.Shell, _ events: [PointerEvent]) -> Int {
        FaultChecks.pointerActions(shell, events, viewSize: ArchipelagoShellTest.viewSize)
    }

    /// The touch on the first adjustable island of ha-001 whose control a view point picks at the authored camera
    /// (its crown first, else its rock), and the one-pointer drag from it (one action on that island).
    static func controlDrag(_ fixture: HarmonicArchipelagoInputTests.Fixture) throws
        -> (touch: Vec2, events: [PointerEvent]) {
        let camera: OrbitCamera = HarmonicArchipelagoInputTests.makePure(fixture).camera
        let arc: Double = ArchipelagoInputSettings.standard.stepTravel * Self.dragShare
        let kinds: [ArchipelagoControlKind] = [.phase, .mode]
        for kind in kinds {
            for island in fixture.level.adjustableIslands {
                let has: Bool = kind == .phase
                    ? fixture.level.islands[island].hasPhaseControl
                    : fixture.level.islands[island].hasModeControl
                guard has, let hit = HarmonicArchipelagoInputTests.controlTouch(fixture, island: island, kind: kind,
                                                                                camera: camera) else { continue }
                let events: [PointerEvent] = kind == .phase
                    ? ScenePointerScript.twist(from: hit.touch, twist: hit.twist, arc: arc,
                                                              moves: Self.dragMoves).events
                    : ScenePointerScript.drag(from: hit.touch, step: Vec2(arc, 0), moves: Self.dragMoves)
                return (hit.touch, events)
            }
        }
        Issue.record("no view point picks an adjustable island control of \(fixture.level.id)")
        throw HarmonicArchipelagoSceneError.settings("no pickable control on \(fixture.level.id)")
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
        try await FaultChecks.nanPayload(kit) { (shell: ArchipelagoShellTest.Shell) in
            let island: Int = try ArchipelagoShellTest.firstAdjustable(shell)
            return (handle: (control: (control: "island.tunePhase", values: [Double(island), Double.nan]),
                             label: "NaN tune"),
                    port: (control: (control: "island.setMode", values: [Double.nan, 0]), label: "NaN set"))
        }
    }

    // MARK: - F007/F032 end-of-level save

    @Test func endOfLevelSaveF007F032() async throws {
        try await FaultChecks.endOfLevelSave(kit, solvedCode: HarmonicArchipelagoExperienceCore.solvedCode,
                                             win: ArchipelagoShellTest.win)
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
        let shell: ArchipelagoShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let turn: ArchipelagoShellTest.Control = try Self.turn(shell)
        let island: Int = try ArchipelagoShellTest.firstAdjustable(shell)
        let id: Int = try Self.elementID(shell, island: island)
        let made: (view: HarmonicArchipelagoInputView, forwarder: ArchipelagoPortForwarder) =
            try Self.inputView(for: shell)
        let found: UIAccessibilityElement? = SceneAccessibilityProbe.elements(of: made.view)[id]
        let element: UIAccessibilityElement = try #require(found, "control \(id) has an accessibility element")
        element.accessibilityIncrement()
        _ = element.accessibilityActivate()
        #expect(made.forwarder.sent == [ArchipelagoPortForwarder.text(turn)], "sent \(made.forwarder.sent)")
        #expect(made.forwarder.results == [.accepted], "results \(made.forwarder.results)")
        let bare: String = try await kit.bareDigest([turn])
        #expect(try kit.digest(shell) == bare, "the accessibility tune differs from \(turn.control)")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after the tune is blank")
        try kit.close(shell, host, label: "F011")
    }

    // MARK: - F012/F037 corrupt save checksum

    @Test func corruptSaveF012F037() async throws {
        try await FaultChecks.corruptSave(kit, nudge: Self.turn, tamperedPayload: #"{"level":"ha-002"}"#)
    }

    // MARK: - F013/F038 shader variant compile failure

    @Test func shaderVariantFailureF013F038() throws {
        let fixture: HarmonicArchipelagoInputTests.Fixture = try HarmonicArchipelagoInputTests.fixture(Self.inputLevel)
        let look: ArchipelagoLook = try ArchipelagoLookTable.standard.look(tier: 0)
        let drawing: HarmonicArchipelagoLitDrawing = HarmonicArchipelagoLitDrawing(level: fixture.level,
                                                                                   settings: fixture.state.settings,
                                                                                   look: look, reduceFlashing: false)
        drawing.setBeat(0)
        try FaultChecks.shaderFallbackAndRetry(kit, drawing: drawing, gpuParts: { $0.gpuParts },
                                               failSetup: { $0.failSetupForTesting = $1 })
    }

    // MARK: - F014/F039 out of memory warning

    @Test func memoryWarningF014F039() async throws {
        try await FaultChecks.memoryWarning(kit, nudge: Self.turn)
    }

    // MARK: - F015/F040 double tap during drag

    @Test func doubleTapDuringDragF015F040() async throws {
        let fixture: HarmonicArchipelagoInputTests.Fixture = try HarmonicArchipelagoInputTests.fixture(Self.inputLevel)
        let drag: (touch: Vec2, events: [PointerEvent]) = try Self.controlDrag(fixture)
        // A tap of a second pointer while the drag is held, then a full drag and a double tap on the same island:
        // the drag's one action, the taps add none.
        try await FaultChecks.doubleTapDuringDrag(kit, gesture: drag.events, tap: drag.touch,
                                                  pure: { Self.pureActions($0, fixture: fixture) },
                                                  pointer: { Self.pointer($0, $1) },
                                                  name: "drag", unit: "action")
    }

    // MARK: - F018/F043 camera clipping

    @Test func cameraClippingF018F043() async throws {
        try await FaultChecks.cameraClipping(kit, nudge: Self.turn)
    }

    // MARK: - F019/F044 two fingers release simultaneously

    @Test func twoFingerReleaseF019F044() async throws {
        let fixture: HarmonicArchipelagoInputTests.Fixture = try HarmonicArchipelagoInputTests.fixture(Self.inputLevel)
        let drag: (touch: Vec2, events: [PointerEvent]) = try Self.controlDrag(fixture)
        // Pointer 1 drags the island's control while pointer 2 rests; both end on the same timestamp.
        try await FaultChecks.twoFingerRelease(kit, gesture: drag.events,
                                               second: Vec2(drag.touch.x + 40, drag.touch.y + 40),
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
        let shell: ArchipelagoShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let turn: ArchipelagoShellTest.Control = try Self.turn(shell)
        let island: Int = try ArchipelagoShellTest.firstAdjustable(shell)
        let phase: Bool = try Self.tunesPhase(shell, island: island)
        let made: (view: HarmonicArchipelagoInputView, forwarder: ArchipelagoPortForwarder) =
            try Self.inputView(for: shell)
        made.view.accessibilityFocus(id: try Self.elementID(shell, island: island))
        let selected: ArchipelagoSelection? = made.view.interaction?.selection
        #expect(selected == .island(island), "focus selected island \(island): \(String(describing: selected))")
        let wanted: [ArchipelagoKeyCommand] = [phase ? .phaseUp : .modeUp, .apply]
        let table: [UIKeyCommand] = made.view.keyCommands ?? []
        for command in wanted {
            let key: UIKeyCommand? = HarmonicArchipelagoInputTests.key(for: command, in: table)
            let found: UIKeyCommand = try #require(key, "the key table has \(command)")
            let resolved: ArchipelagoKeyCommand = try #require(HarmonicArchipelagoInputView.command(of: found))
            made.view.perform(resolved)
        }
        #expect(made.forwarder.sent == [ArchipelagoPortForwarder.text(turn)], "sent \(made.forwarder.sent)")
        #expect(made.forwarder.results == [.accepted], "results \(made.forwarder.results)")
        let bare: String = try await kit.bareDigest([turn])
        #expect(try kit.digest(shell) == bare, "the key tune differs from \(turn.control)")
        try kit.close(shell, host, label: "F024")
    }

    // MARK: - F025/F050 long procedural scene

    @Test func longProceduralSceneF025F050() async throws {
        try await FaultChecks.longProceduralScene(kit, win: ArchipelagoShellTest.win, openedID: "ha-005")
    }
}
#endif
