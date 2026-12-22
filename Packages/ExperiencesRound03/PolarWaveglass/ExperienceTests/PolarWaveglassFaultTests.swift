// PolarWaveglassFaultTests — feature R03-G09-10 T-R03G0910-025 (agent F) (FR-R03G0910-005; US1; research R2, the
// Waveglass's analogs of the archived fault table; after PhasePrismFaultTests of R03-G08-10 on the shared
// `FaultChecks`, line for line). The GL and input side of the archived fault cases R03-G09-F001 … F050, one test per
// GL-side fault kind, named by its two case ids (case f has kind (f − 1) mod 25, the numbering of
// `ArchivedScenarioPlan.faultKind` shared by every round-three game; the logic invariants of all 50 cases, each on
// level (f − 1) mod 5 + 1, live in the scenario manifest, `fault-01` … `fault-50`). Every test here opens the shell
// of `PolarWaveglassPresenter` with seed 0 (`PolarShellTest.kit`, in PolarShellTest.swift) on
// pw-001 (the shared bodies open the opening level; pw-002 … pw-005 are locked until won), plays at most a few
// accepted actions and checks the digest kept and the drawing recovered, or a typed failure. The nudge of the shared
// bodies is the scenarios' (Clarifications Q2): f, the open level's first witness move as `polar.petals [i, d]`,
// `polar.amplitude [i, d]` or `polar.twist [i, d]` (pw-001: `polar.twist [0, −1]`, lens 1's twist one step back, the
// first of its two witness moves; the iris is judged only on `play.commit`, so the level stays playing):
//   F001/F026 context recreation      `FaultChecks.contextRecreation`: `recreateContext()` mid-level, frame drawn,
//                                     digest kept
//   F002/F027 rapid pause/resume      `FaultChecks.rapidPauseResume`: 20 suspend/resume pairs with a frame each, no
//                                     catch-up, digest kept
//   F004/F029 NaN payload             `FaultChecks.nanPayload`: `polar.twist [i, .nan]` refused
//                                     `.nonFinite(index: 1)` and `polar.twist [.nan, d]` through the port refused
//                                     `.nonFinite(index: 0)`, digest kept, no revision
//   F007/F032 end-of-level save       `FaultChecks.endOfLevelSave`: pw-001 won, snapshot, a fresh shell restores it
//                                     to the same digest, solved
//   F008/F033 thermal tier switch     `FaultChecks.tierSwitch`: tier 0 → 3 → 0 mid-level with frames, digest kept
//   F009/F034 display rotation        `FaultChecks.rotation`: live surface resized to the swapped size, frame drawn,
//                                     digest kept
//   F010/F035 motion reduction        `FaultChecks.motionReduction`: a reduce-motion shell reaches the same digests
//                                     through the nudge, undo and redo, frames drawn
//   F011/F036 screen reader focus     `FaultChecks.accessibilityTurn` on the adjustable element of f's dial (lens i,
//                                     dial d: id 100 + 10 i + d): increment for d = +1 or decrement for d = −1
//                                     (selects the dial and steps it = the nudge; pw-001's f is a decrement), then
//                                     activate (selects and reads it, sends nothing)
//   F012/F037 corrupt save checksum   `FaultChecks.corruptSave`: a tampered encoded snapshot (payload
//                                     `{"level":"pw-002"}`) → `.checksumMismatch`; an undecodable payload →
//                                     `snapshot.corrupt`; the digest kept
//   F013/F038 shader variant failure  `FaultChecks.shaderFallbackAndRetry`: the lit drawing's setup seam
//                                     (`failSetupForTesting`) → `fallbackReason` and the geometry frame; Retry (a new
//                                     context) draws lit again. The presenter's drawing is private to it, so the seam
//                                     is driven on `PolarWaveglassLitDrawing` itself at pw-001's start setting, tier 0,
//                                     the level's palette and variety (`WaveglassPalette(name:)`,
//                                     `WaveglassVariety(entry:)` of its curriculum entry)
//   F014/F039 memory warning          `FaultChecks.memoryWarning`: `shedCaches()` and the system warning, next frame
//                                     drawn, digest kept
//   F015/F040 double tap during drag  `FaultChecks.doubleTapDuringDrag`: pointer events through `handlePointer`: the
//                                     sweep's move is accepted exactly as the pure controller decides (at most
//                                     once), a double tap on the dial (it selects and reads, sends nothing) adds none
//   F018/F043 camera clipping         `FaultChecks.cameraClipping`: extreme frame sizes (32 × 640, 640 × 32) are
//                                     non-blank
//   F019/F044 two-finger release      `FaultChecks.twoFingerRelease`: two pointers ending together: the pure
//                                     controller's count, at most one action, repeated ends add none
//   F021/F046 lost GL surface         `FaultChecks.lostSurface`: the surface resized to 0 × 0 (no frame), then back,
//                                     frame drawn
//   F022/F047 disk write interruption `FaultChecks.diskWriteInterruption` with the nudge itself: the check sends it
//                                     twice, and a second `polar.twist [0, −1]` on pw-001 is accepted (the twist
//                                     turns on the ring of 24, the budget is 6 and nothing is judged before
//                                     `play.commit`); a truncated snapshot is refused; the previous snapshot restores
//                                     to its digest
//   F023/F048 restarted process       `FaultChecks.restartedProcess`: snapshot, close, a new shell restores it, same
//                                     digest, frame drawn
//   F024/F049 keyboard focus handoff  `FaultChecks.keyboardHandoff`: the accessibility activate of f's dial element
//                                     selects it and sends nothing; then the key command of the input view's table
//                                     for `.step(direction: d)` (← on pw-001) steps the selected dial (= the nudge)
//   F025/F050 long procedural scene   `FaultChecks.longProceduralScene`: pw-001 … pw-004 won by their certified
//                                     witnesses, pw-005 opened, 120 frames at tier 0, digest kept
// The six remaining kinds have no GL side and are the manifest's alone
// (``PolarWaveglassFaultTests/manifestOnlyCases``): F003/F028 invalid zero tick, F005/F030 negative parameter, F006/F031 excess object count, F016/F041 level catalog
// mismatch, F017/F042 unavailable optional feature, F020/F045 multiple undo stacks; `everyFaultCaseIsNamedOnce`
// checks that the two lists together name F001 … F050 exactly once each.
// Activating a dial's element selects it and reads it (`PolarWaveglassInteraction.accessibility`, the shared `read`),
// so the focus handoff of F024 is the element's activate. The input-view cases (F011, F024) drive
// `PolarWaveglassInputView` over the pw-001 fixture of `PolarWaveglassInputTests` with an output handler that forwards
// its play actions to the shell's port (the shared `ExperiencePortForwarder` with the presenter's `control(for:)`), as
// the presenter's panel view does; the view itself is built inside the presenter and is not reachable through the
// shell. The pointer cases (F015, F019) sweep f's dial by 1.5 step travels in f's direction (the input tests' sweep,
// 6 moves of 0.25 step travel, around the lens's hub ring when the dial is a twist and the shared ring is usable,
// else along screen x; one `.step(control:direction:tick:)` on release) from a view point that picks the dial clear
// of the ring centre, both resolved by the input tests' `twist`, `dialPoint` and `sweep` at the authored camera.
// Seed 0 everywhere; small frames; at most 120 frames; no sleep, no clock, no wall-clock assertion. Explicit types,
// plain loops.
#if os(iOS)
import Foundation
import PolarWaveglassCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreUI
@testable import PolarWaveglassExperience
@testable import PolarWaveglassScene

/// The GL and input side of the archived fault cases F001 … F050 for Polar Waveglass, one test per GL-side fault
/// kind, each with seed 0, the digest kept and the drawing recovered or a typed failure (see the file header).
@Suite(.serialized) @MainActor struct PolarWaveglassFaultTests {
    /// Forwards the play actions of an input view's outputs to a port and keeps what was sent (the shared
    /// `ExperiencePortForwarder` with the presenter's `control(for:)` as its map).
    typealias Forwarder = ExperiencePortForwarder<PolarWaveglassAction>
    /// One witness step: a dial and a direction (±1).
    typealias Move = PolarWaveglassPuzzle.Move

    /// The level of the input and pointer cases: the opening level.
    static let inputLevel: String = PolarShellTest.openingID
    /// The view size of the pointer cases, points (the input tests' portrait viewport).
    static let viewSize: Vec2 = PolarShellTest.viewSize
    /// The time of the first event of a sweep, seconds on the event clock.
    static let sweepStart: Double = 1
    /// The offset of the resting second pointer of F019 from the sweep's touch-down, points.
    static let secondOffset: Vec2 = Vec2(40, 40)
    /// The tampered payload of F012: another level's id under the old checksum.
    static let tamperedPayload: String = #"{"level":"pw-002"}"#
    /// The level `level.open [5]` opens after four wins in F025.
    static let longSceneID: String = "pw-005"
    /// The move controls of the play: `polar.<dial>` with the values [lens, direction].
    static let moveControls: [String: PolarDial] = [
        "polar.petals": .petals, "polar.amplitude": .amplitude, "polar.twist": .twist,
    ]

    /// The case ids of this suite's GL-side tests, two per test in file order (each test's name ends in its pair).
    static let testedCases: [String] = [
        "F001", "F026", "F002", "F027", "F004", "F029", "F007", "F032", "F008", "F033", "F009", "F034",
        "F010", "F035", "F011", "F036", "F012", "F037", "F013", "F038", "F014", "F039", "F015", "F040",
        "F018", "F043", "F019", "F044", "F021", "F046", "F022", "F047", "F023", "F048", "F024", "F049",
        "F025", "F050",
    ]
    /// The case ids with no GL side, pinned by the scenario manifest's `fault-NN` alone: invalid zero tick, negative
    /// parameter, excess object count, level catalog mismatch, unavailable optional feature, multiple undo stacks.
    static let manifestOnlyCases: [String] = [
        "F003", "F028", "F005", "F030", "F006", "F031", "F016", "F041", "F017", "F042", "F020", "F045",
    ]

    /// The shell kit.
    let kit: PolarShellTest.Kit = PolarShellTest.kit

    // MARK: - Helpers

    /// The nudge of every shared body: f, the open level's first witness move `polar.<dial> [i, d]`
    /// (Clarifications Q2).
    static func nudge(_ shell: PolarShellTest.Shell) throws -> PolarShellTest.Control {
        try PolarShellTest.nudge(shell)
    }

    /// The dial and direction of a `polar.petals`, `polar.amplitude` or `polar.twist [i, d]` control.
    static func move(_ control: PolarShellTest.Control) throws -> Move {
        let dial: PolarDial? = Self.moveControls[control.control]
        let message: String = "not a move: \(control.control) \(control.values)"
        let found: PolarDial = try #require(control.values.count == 2 ? dial : nil, "\(message)")
        let variable: PolarVariable = PolarVariable(lens: Int(control.values[0]), dial: found)
        return Move(variable: variable, direction: Int(control.values[1]))
    }

    /// The pw-001 fixture of the input tests (entry, start play, tier-0 snapshot, pickables, tick).
    static func fixture() throws -> PolarWaveglassInputTests.Fixture {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        return try PolarWaveglassInputTests.fixture(Self.inputLevel, curriculum: curriculum)
    }

    /// An input view over pw-001 at its start (the input tests' fixture) whose play actions reach `shell`'s port.
    static func inputView(for shell: PolarShellTest.Shell) throws
        -> (view: PolarWaveglassInputView, forwarder: Forwarder) {
        let fixture: PolarWaveglassInputTests.Fixture = try Self.fixture()
        let core: PolarWaveglassExperienceCore = try PolarShellTest.kit.core(shell)
        let message: String = "the shell is at \(core.levelID)"
        #expect(core.levelID == fixture.level.id, "\(message)")
        let view: PolarWaveglassInputView = PolarWaveglassInputView()
        let forwarder: Forwarder = view.layOutForwarding(
            to: shell.port, size: Self.viewSize, map: PolarWaveglassPresenter.control(for:),
            actions: { (output: PolarInteractionOutput) -> [PolarWaveglassAction] in output.actions })
        forwarder.beforeEach = { PolarShellTest.kit.step(shell) }
        view.update(level: core.play.level, snapshot: fixture.snapshot, play: core.play)
        return (view, forwarder)
    }

    /// The accessibility element of `variable`'s dial (lens i, dial d: id 100 + 10 i + d; data-model.md
    /// §Accessibility elements) of `view`.
    static func dialElement(_ view: PolarWaveglassInputView,
                            _ variable: PolarVariable) throws -> UIAccessibilityElement {
        let id: Int = PolarWaveglassInputTests.dialID(variable)
        let found: UIAccessibilityElement? = SceneAccessibilityProbe.elements(of: view)[id]
        let message: String = "\(variable) has an accessibility element (id \(id))"
        return try #require(found, "\(message)")
    }

    /// The number of play actions the pure controller makes for `events` on pw-001 at its start (the shared
    /// `FaultChecks.pureActions`).
    static func pureActions(_ events: [PointerEvent], fixture: PolarWaveglassInputTests.Fixture) -> Int {
        FaultChecks.pureActions(events, driver: PolarWaveglassInputTests.makePure(fixture, view: Self.viewSize),
                                viewport: Self.viewSize, snapshot: fixture.snapshot, state: fixture.viewState,
                                tick: fixture.tick,
                                actions: { (output: PolarInteractionOutput) -> Int in output.actions.count })
    }

    /// Hands `events` to the shell's canvas; the accepted actions it caused (`FaultChecks.pointerActions`).
    static func pointer(_ shell: PolarShellTest.Shell, _ events: [PointerEvent]) -> Int {
        FaultChecks.pointerActions(shell, events, viewSize: Self.viewSize,
                                   beforeEach: { PolarShellTest.kit.step(shell) })
    }

    /// The sweep of f's dial (pw-001's first witness move) at the authored camera: the touch-down point (a view
    /// point that picks the dial, clear of the lens's hub ring centre) and the one-pointer sweep of 1.5 step
    /// travels in f's direction from it (one action on release).
    static func twist(_ fixture: PolarWaveglassInputTests.Fixture) throws -> (touch: Vec2, events: [PointerEvent]) {
        guard let move = fixture.entry.moves.first else {
            Issue.record("\(fixture.level.id) has no witness move for a sweep")
            throw ExperienceShellKitFailure("no sweep on \(fixture.level.id)")
        }
        let camera: OrbitCamera = PolarWaveglassInputTests.makePure(fixture, view: Self.viewSize).camera
        let ring: RingTwist? = PolarWaveglassInputTests.twist(fixture, move.variable, camera: camera,
                                                              view: Self.viewSize)
        let start: Vec2? = PolarWaveglassInputTests.dialPoint(fixture, move.variable, camera: camera,
                                                              view: Self.viewSize, ring: ring)
        let message: String = "a view point picks \(move.variable)"
        let touch: Vec2 = try #require(start, "\(message)")
        let events: [PointerEvent] = PolarWaveglassInputTests.sweep(from: touch, ring: ring,
                                                                    direction: move.direction, t0: Self.sweepStart,
                                                                    release: true)
        return (touch, events)
    }

    // MARK: - Case coverage

    @Test func everyFaultCaseIsNamedOnce() {
        var seen: [String: Int] = [:]
        for id in Self.testedCases { seen[id, default: 0] += 1 }
        for id in Self.manifestOnlyCases { seen[id, default: 0] += 1 }
        for number in 1...50 {
            let id: String = String(format: "F%03d", number)
            let message: String = "\(id) is named \(seen[id] ?? 0) times"
            #expect(seen[id] == 1, "\(message)")
        }
        let message: String = "\(seen.count) distinct case ids"
        #expect(seen.count == 50, "\(message)")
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
        try await FaultChecks.nanPayload(kit) { (shell: PolarShellTest.Shell) in
            let nudge: PolarShellTest.Control = try Self.nudge(shell)
            let index: Double = nudge.values[0]
            let direction: Double = nudge.values[1]
            return (handle: (control: (control: nudge.control, values: [index, Double.nan]), label: "NaN direction"),
                    port: (control: (control: nudge.control, values: [Double.nan, direction]), label: "NaN index"))
        }
    }

    // MARK: - F007/F032 end-of-level save

    @Test func endOfLevelSaveF007F032() async throws {
        try await FaultChecks.endOfLevelSave(kit, solvedCode: PuzzleCoreParts.solvedCode,
                                             win: PolarShellTest.win)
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
        let shell: PolarShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let nudge: PolarShellTest.Control = try Self.nudge(shell)
        let move: Move = try Self.move(nudge)
        let unit: String = "f is a unit step; it is \(nudge.values)"
        try #require(move.direction == 1 || move.direction == -1, "\(unit)")
        let made: (view: PolarWaveglassInputView, forwarder: Forwarder) = try Self.inputView(for: shell)
        let element: UIAccessibilityElement = try Self.dialElement(made.view, move.variable)
        let direction: Int = move.direction
        // Increment (+1) or decrement (−1) selects f's dial and steps it (the nudge; pw-001's is −1); activate then
        // reads it and sends nothing.
        try await FaultChecks.accessibilityTurn(kit, shell: shell, host: host, element: element,
                                                forwarder: made.forwarder, control: nudge, unit: "move",
                                                perform: { (element: UIAccessibilityElement) in
            if direction > 0 {
                element.accessibilityIncrement()
            } else {
                element.accessibilityDecrement()
            }
            _ = element.accessibilityActivate()
        })
    }

    // MARK: - F012/F037 corrupt save checksum

    @Test func corruptSaveF012F037() async throws {
        try await FaultChecks.corruptSave(kit, nudge: Self.nudge, tamperedPayload: Self.tamperedPayload)
    }

    // MARK: - F013/F038 shader variant compile failure

    @Test func shaderVariantFailureF013F038() throws {
        let fixture: PolarWaveglassInputTests.Fixture = try Self.fixture()
        let look: WaveglassLook = try WaveglassLookTable.standard.look(tier: 0)
        let drawing: PolarWaveglassLitDrawing = try PolarWaveglassLitDrawing(
            level: fixture.level, setting: fixture.play.setting, look: look,
            palette: WaveglassPalette(name: fixture.entry.palette), variety: WaveglassVariety(entry: fixture.entry),
            reduceFlashing: false)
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
        let fixture: PolarWaveglassInputTests.Fixture = try Self.fixture()
        let drag: (touch: Vec2, events: [PointerEvent]) = try Self.twist(fixture)
        // A tap of a second pointer on f's dial while the sweep is held, then a full sweep and a double tap on the
        // same point: the sweep's one move; a tap on a dial selects and reads it and sends nothing.
        try await FaultChecks.doubleTapDuringDrag(kit, gesture: drag.events, tap: drag.touch,
                                                  pure: { Self.pureActions($0, fixture: fixture) },
                                                  pointer: { Self.pointer($0, $1) },
                                                  name: "sweep", unit: "move")
    }

    // MARK: - F018/F043 camera clipping

    @Test func cameraClippingF018F043() async throws {
        try await FaultChecks.cameraClipping(kit, nudge: Self.nudge)
    }

    // MARK: - F019/F044 two fingers release simultaneously

    @Test func twoFingerReleaseF019F044() async throws {
        let fixture: PolarWaveglassInputTests.Fixture = try Self.fixture()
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
        // The check sends its nudge twice; a second `polar.twist [0, −1]` on pw-001 is accepted (the twist turns on
        // the ring of 24, the budget is 6 and nothing is judged before `play.commit`), so both saves differ.
        try await FaultChecks.diskWriteInterruption(kit, nudge: Self.nudge)
    }

    // MARK: - F023/F048 restarted process

    @Test func restartedProcessF023F048() async throws {
        try await FaultChecks.restartedProcess(kit, nudge: Self.nudge)
    }

    // MARK: - F024/F049 keyboard focus handoff

    @Test func keyboardFocusF024F049() async throws {
        try await FaultChecks.keyboardHandoff(
            kit, unit: "move",
            resolve: { (key: UIKeyCommand) -> PolarKeyCommand? in PolarWaveglassInputTests.command(of: key) },
            lookup: { (command: PolarKeyCommand, keys: [UIKeyCommand]) -> UIKeyCommand? in
                PolarWaveglassInputTests.key(for: command, in: keys)
            },
            focus: { (shell: PolarShellTest.Shell)
                throws -> KeyboardHandoff<PolarWaveglassAction, PolarKeyCommand> in
                let nudge: PolarShellTest.Control = try Self.nudge(shell)
                let move: Move = try Self.move(nudge)
                let made: (view: PolarWaveglassInputView, forwarder: Forwarder) = try Self.inputView(for: shell)
                let element: UIAccessibilityElement = try Self.dialElement(made.view, move.variable)
                // The handoff: activating the focused dial selects it, reads it and sends nothing.
                _ = element.accessibilityActivate()
                let wanted: PolarSelection = .dial(move.variable)
                let selected: PolarSelection? = made.view.driver?.selection
                let focusMessage: String = "focus selected \(wanted): \(String(describing: selected))"
                #expect(selected == wanted, "\(focusMessage)")
                let sentMessage: String = "the focus sent \(made.forwarder.sent)"
                #expect(made.forwarder.sent.isEmpty, "\(sentMessage)")
                let view: PolarWaveglassInputView = made.view
                return KeyboardHandoff(forwarder: made.forwarder, keys: view.keyCommands ?? [],
                                       commands: [.step(direction: move.direction)], control: nudge,
                                       perform: { (command: PolarKeyCommand) in view.perform(command) })
            })
    }

    // MARK: - F025/F050 long procedural scene

    @Test func longProceduralSceneF025F050() async throws {
        try await FaultChecks.longProceduralScene(kit, win: PolarShellTest.win, openedID: Self.longSceneID)
    }
}
#endif
