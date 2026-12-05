// ColorAlchemySpiresFaultTests — feature R03-G05-10 T-R03G0510-011 (agent I) (FR-R03G0510-005; US1; research R2,
// lift P3, and R3a, Spires' analogs of the archived fault table; after HarmonicArchipelagoFaultTests of R03-G04-10
// as adopted onto the shared `FaultChecks`). The GL and input side of the archived fault cases, one test per GL-side
// fault kind, named by its two case ids (case f has kind (f − 1) mod 25, the numbering of
// `ArchivedScenarioPlan.faultKind` shared by every round-three game; the logic invariants of all 50 cases live in the
// scenario manifest, `fault-01` … `fault-50`, "nudge, idle steps" for every kind below). Every test opens the shell
// of `ColorAlchemySpiresPresenter` with seed 0 (`SpiresShellTest.kit`, in ColorAlchemySpiresPresenterTests.swift) on
// cas-001, plays at most a few accepted actions and checks the digest kept and the drawing recovered, or a typed
// failure. The nudge of the shared bodies is the scenarios' (research R3a): `spire.place [c, k]` with c the open
// level's first open plinth (not a rock, not fixed, with room on its stack) and k the first kind its tray holds; on a
// level with no open plinth `spire.lift [c]` on its first plinth with a disc (cas-001 has an open plinth: c 1, k 0):
//   F001/F026 context recreation      `FaultChecks.contextRecreation`: `recreateContext()` mid-level, frame drawn,
//                                     digest kept
//   F002/F027 rapid pause/resume      `FaultChecks.rapidPauseResume`: 20 suspend/resume pairs with a frame each, no
//                                     catch-up, digest kept
//   F004/F029 NaN payload             `FaultChecks.nanPayload`: `spire.place [c, .nan]` refused
//                                     `.nonFinite(index: 1)` and `spire.lift [.nan]` through the port refused
//                                     `.nonFinite(index: 0)`, digest kept, no revision
//   F007/F032 end-of-level save       `FaultChecks.endOfLevelSave`: cas-001 won, snapshot, a fresh shell restores it
//                                     to the same digest, solved
//   F008/F033 thermal tier switch     `FaultChecks.tierSwitch`: tier 0 → 3 → 0 mid-level with frames, digest kept
//   F009/F034 display rotation        `FaultChecks.rotation`: live surface resized to the swapped size, frame drawn,
//                                     digest kept
//   F010/F035 motion reduction        `FaultChecks.motionReduction`: a reduce-motion shell reaches the same digests
//                                     through the nudge, undo and redo, frames drawn
//   F011/F036 screen reader focus     the input view's accessibility increment of plinth c's element (arms the first
//                                     kind with discs left, k) then activate (places it) = the nudge
//   F012/F037 corrupt save checksum   `FaultChecks.corruptSave`: a tampered encoded snapshot (payload
//                                     `{"level":"cas-002"}`) → `.checksumMismatch`; an undecodable payload →
//                                     `snapshot.corrupt`; the digest kept
//   F013/F038 shader variant failure  the lit drawing's setup seam (`failSetupForTesting`) → `fallbackReason` and the
//                                     Lambert frame; Retry (a new context) draws lit again. The presenter's drawing
//                                     is private to it, so the seam is driven on `ColorAlchemySpiresLitDrawing` itself
//   F014/F039 memory warning          `FaultChecks.memoryWarning`: `shedCaches()` and the system warning, next frame
//                                     drawn, digest kept
//   F015/F040 double tap during drag  pointer events through `handlePointer`: the carry's place is accepted exactly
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
//   F024/F049 keyboard focus handoff  the accessibility activate of plinth c's element (with nothing armed: selects
//                                     c), then the key commands of the input view's table — digit k + 1 (arm k) and
//                                     Return (place) — act on the focused plinth (= the nudge)
//   F025/F050 long procedural scene   `FaultChecks.longProceduralScene`: cas-001 … cas-004 won by their certified
//                                     witnesses, cas-005 opened, 120 frames at tier 0, digest kept
// Moving VoiceOver focus selects nothing in Spires (R03-G05-06 research D7), so the focus handoff of F024 is the
// element's activate, which selects the plinth. The input-view cases (F011, F024) drive `ColorAlchemySpiresInputView`
// over the cas-001 fixture of `ColorAlchemySpiresInputTests` with an output handler that forwards its play actions to
// the shell's port (`Forwarder`, the shared `ExperiencePortForwarder` with the presenter's
// `control(for:)`), as the presenter's panel view does; the view itself is built inside the presenter and is not
// reachable through the shell. The pointer cases (F015, F019) carry a disc of kind k from its tray slot to plinth c
// (the input tests' one-pointer drag, 8 moves; one `.place` on release), both points resolved by the input tests'
// `partPoint` at the authored camera. Seed 0 everywhere; small frames; at most 120 frames; no sleep, no clock, no
// wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import ColorAlchemySpiresCore
import Foundation
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
@testable import ColorAlchemySpiresExperience
@testable import ColorAlchemySpiresScene

/// The GL and input side of the archived fault cases F001 … F050 for Color Alchemy Spires, one test per GL-side fault
/// kind, each with seed 0, the digest kept and the drawing recovered or a typed failure (see the file header).
@Suite(.serialized) @MainActor struct ColorAlchemySpiresFaultTests {
    /// Forwards the play actions of an input view's outputs to a port and keeps what was sent (the shared
    /// `ExperiencePortForwarder` with the presenter's `control(for:)` as its map).
    typealias Forwarder = ExperiencePortForwarder<ColorAlchemySpiresAction>
    /// The first move of the open level: plinth `cell` and the kind placed on it, or nil for a lift of `cell`.
    typealias Move = (cell: Int, kind: Int?)

    /// The level of the input and pointer cases: the opening level.
    static let inputLevel: String = ColorAlchemySpiresExperienceCore.firstLevelID
    /// The view size of the pointer cases, points (the input tests' landscape viewport).
    static let viewSize: Vec2 = ColorAlchemySpiresInputTests.viewport
    /// The moves of one carry (the input tests' drag).
    static let dragMoves: Int = ColorAlchemySpiresInputTests.dragMoves
    /// The time of the first event of a carry, seconds on the event clock.
    static let dragStart: Double = 1
    /// The tampered payload of F012: another level's id under the old checksum.
    static let tamperedPayload: String = #"{"level":"cas-002"}"#
    /// The level `level.open [5]` opens after four wins in F025.
    static let longSceneID: String = "cas-005"

    /// The shell kit.
    let kit: SpiresShellTest.Kit = SpiresShellTest.kit

    // MARK: - Helpers

    /// The first move of `level` at `state` (research R3a): the first open plinth (a plinth whose stack has room) with
    /// the first kind the tray still holds; else a lift of the first plinth with a disc; nil when there is neither.
    static func firstMove(_ level: ColorAlchemySpiresLevel, state: ColorAlchemySpiresState) -> Move? {
        let stacks: [[Int]] = state.stacks.cells
        let cells: Int = min(level.cells.count, stacks.count)
        for cell in 0..<cells where level.isBuildable(cell) && stacks[cell].count < level.heights {
            for kind in 0..<state.trayLeft.count where state.trayLeft[kind] > 0 {
                return (cell: cell, kind: kind)
            }
        }
        for cell in 0..<cells where level.isBuildable(cell) && !stacks[cell].isEmpty {
            return (cell: cell, kind: nil)
        }
        return nil
    }

    /// The first move of the shell's open level at its current state; throws when the level has none.
    static func move(_ shell: SpiresShellTest.Shell) throws -> Move {
        let core: ColorAlchemySpiresExperienceCore = try SpiresShellTest.kit.core(shell)
        guard let found = firstMove(core.play.level, state: core.playState) else {
            throw ExperienceShellKitFailure("no move on \(core.play.level.id)")
        }
        return found
    }

    /// The control of a move: `spire.place [cell, kind]` or `spire.lift [cell]`.
    static func control(_ move: Move) -> SpiresShellTest.Control {
        guard let kind = move.kind else { return (control: "spire.lift", values: [Double(move.cell)]) }
        return (control: "spire.place", values: [Double(move.cell), Double(kind)])
    }

    /// The nudge of every shared body: the control of the shell's first move (`spire.place [c, k]`).
    static func nudge(_ shell: SpiresShellTest.Shell) throws -> SpiresShellTest.Control {
        control(try move(shell))
    }

    /// The cas-001 fixture of the input tests (start state, tier-0 snapshot, pickables).
    static func fixture() throws -> ColorAlchemySpiresInputTests.Fixture {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        return try ColorAlchemySpiresInputTests.fixture(Self.inputLevel, curriculum: curriculum)
    }

    /// An input view over cas-001 at its start (the input tests' fixture) whose play actions reach `shell`'s port.
    static func inputView(for shell: SpiresShellTest.Shell) throws
        -> (view: ColorAlchemySpiresInputView, forwarder: Forwarder) {
        let fixture: ColorAlchemySpiresInputTests.Fixture = try Self.fixture()
        let core: ColorAlchemySpiresExperienceCore = try SpiresShellTest.kit.core(shell)
        #expect(core.play.level.id == fixture.level.id, "the shell is at \(core.play.level.id)")
        let forwarder: Forwarder = Forwarder(port: shell.port, map: ColorAlchemySpiresPresenter.control(for:))
        let view: ColorAlchemySpiresInputView = ColorAlchemySpiresInputView()
        view.frame = CGRect(x: 0, y: 0, width: Self.viewSize.x, height: Self.viewSize.y)
        view.layoutIfNeeded()
        view.onOutput = { (output: SpireInteractionOutput) in
            forwarder.deliver(output.actions)
        }
        view.update(level: core.play.level, snapshot: fixture.snapshot, state: core.playState)
        return (view, forwarder)
    }

    /// The number of play actions the pure controller makes for `events` on cas-001 at its start.
    static func pureActions(_ events: [PointerEvent], fixture: ColorAlchemySpiresInputTests.Fixture) -> Int {
        var pure: ColorAlchemySpiresInteraction = ColorAlchemySpiresInputTests.makePure(fixture, view: Self.viewSize)
        var count: Int = 0
        for event in events {
            let output: SpireInteractionOutput = pure.handle(event, viewport: Self.viewSize,
                                                             snapshot: fixture.snapshot, state: fixture.state,
                                                             tick: fixture.state.lastTick)
            count += output.actions.count
        }
        return count
    }

    /// Hands `events` to the shell's canvas; the accepted actions it caused.
    static func pointer(_ shell: SpiresShellTest.Shell, _ events: [PointerEvent]) -> Int {
        let before: Int = shell.engine.acceptedActions
        for event in events { shell.handlePointer(event, viewSize: Self.viewSize) }
        return shell.engine.acceptedActions - before
    }

    /// The carry of the first move of cas-001 at the authored camera: the view points of tray slot k and plinth c,
    /// and the one-pointer drag between them (one `.place(cell: c, kind: k)` on release).
    static func carry(_ fixture: ColorAlchemySpiresInputTests.Fixture) throws
        -> (slot: Vec2, plinth: Vec2, events: [PointerEvent]) {
        guard let first = firstMove(fixture.level, state: fixture.state), let kind = first.kind else {
            Issue.record("\(fixture.level.id) has no open plinth for a carry")
            throw ExperienceShellKitFailure("no carry on \(fixture.level.id)")
        }
        let camera: OrbitCamera = ColorAlchemySpiresInputTests.makePure(fixture, view: Self.viewSize).camera
        let slot: Vec2? = ColorAlchemySpiresInputTests.partPoint(fixture, .slot(kind), camera: camera,
                                                                 view: Self.viewSize)
        let plinth: Vec2? = ColorAlchemySpiresInputTests.partPoint(fixture, .cell(first.cell), camera: camera,
                                                                   view: Self.viewSize)
        let from: Vec2 = try #require(slot, "a view point picks tray slot \(kind)")
        let to: Vec2 = try #require(plinth, "a view point picks plinth \(first.cell)")
        let events: [PointerEvent] = ColorAlchemySpiresInputTests.drag(from: from, to: to, moves: Self.dragMoves,
                                                                       t0: Self.dragStart)
        return (from, to, events)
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
        try await FaultChecks.nanPayload(kit) { (shell: SpiresShellTest.Shell) in
            let cell: Int = try Self.move(shell).cell
            return (handle: (control: (control: "spire.place", values: [Double(cell), Double.nan]),
                             label: "NaN place"),
                    port: (control: (control: "spire.lift", values: [Double.nan]), label: "NaN lift"))
        }
    }

    // MARK: - F007/F032 end-of-level save

    @Test func endOfLevelSaveF007F032() async throws {
        try await FaultChecks.endOfLevelSave(kit, solvedCode: PuzzleCoreParts.solvedCode, win: SpiresShellTest.win)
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
        let shell: SpiresShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let first: Move = try Self.move(shell)
        let nudge: SpiresShellTest.Control = Self.control(first)
        let made: (view: ColorAlchemySpiresInputView, forwarder: Forwarder) = try Self.inputView(for: shell)
        let found: UIAccessibilityElement? = ColorAlchemySpiresInputTests.elements(made.view)[first.cell]
        let element: UIAccessibilityElement = try #require(found, "plinth \(first.cell) has an accessibility element")
        if first.kind != nil {
            // Increment arms the first kind with discs left (k); activate places it on the plinth.
            element.accessibilityIncrement()
            #expect(made.view.interaction?.armed == first.kind, "increment armed \(String(describing: first.kind))")
            _ = element.accessibilityActivate()
        } else {
            let ran: Bool = ColorAlchemySpiresInputTests.runAction(ColorAlchemySpiresInputMap.liftAction, of: element)
            #expect(ran, "plinth \(first.cell) has the action \(ColorAlchemySpiresInputMap.liftAction)")
        }
        #expect(made.forwarder.sent == [Forwarder.text(nudge)], "sent \(made.forwarder.sent)")
        #expect(made.forwarder.results == [.accepted], "results \(made.forwarder.results)")
        let bare: String = try await kit.bareDigest([nudge])
        #expect(try kit.digest(shell) == bare, "the accessibility move differs from \(nudge.control)")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after the move is blank")
        try kit.close(shell, host, label: "F011")
    }

    // MARK: - F012/F037 corrupt save checksum

    @Test func corruptSaveF012F037() async throws {
        try await FaultChecks.corruptSave(kit, nudge: Self.nudge, tamperedPayload: Self.tamperedPayload)
    }

    // MARK: - F013/F038 shader variant compile failure

    @Test func shaderVariantFailureF013F038() throws {
        let fixture: ColorAlchemySpiresInputTests.Fixture = try Self.fixture()
        let look: SpireLook = try SpireLookTable.standard.look(tier: 0)
        let drawing: ColorAlchemySpiresLitDrawing = ColorAlchemySpiresLitDrawing(level: fixture.level,
                                                                                 stacks: fixture.state.stacks,
                                                                                 look: look, reduceFlashing: false)
        drawing.setBeat(0)
        drawing.failSetupForTesting = true
        let host: RenderHost = try RenderHost(scene: drawing)
        let failed: StillImage = try kit.still(host)
        #expect(drawing.fallbackReason != nil, "a refused program reports a typed reason")
        #expect(drawing.gpuParts == 0, "no lit part survives the failure")
        #expect(kit.nonBlank(failed), "the Lambert fallback draws the scene")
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
        try await FaultChecks.memoryWarning(kit, nudge: Self.nudge)
    }

    // MARK: - F015/F040 double tap during drag

    @Test func doubleTapDuringDragF015F040() async throws {
        let fixture: ColorAlchemySpiresInputTests.Fixture = try Self.fixture()
        let drag: (slot: Vec2, plinth: Vec2, events: [PointerEvent]) = try Self.carry(fixture)
        let events: [PointerEvent] = drag.events
        let shell: SpiresShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)

        // A tap of a second pointer while the carry is held: exactly what the pure controller decides, never twice.
        let held: Int = events.count - 1
        var during: [PointerEvent] = Array(events[0..<held])
        let tapTime: Double = events[held - 1].timestamp
        during.append(PointerEvent(id: 2, phase: .began, location: drag.plinth, timestamp: tapTime))
        during.append(PointerEvent(id: 2, phase: .ended, location: drag.plinth, timestamp: tapTime))
        during.append(events[held])
        let expected: Int = Self.pureActions(during, fixture: fixture)
        let accepted: Int = Self.pointer(shell, during)
        #expect(accepted == expected && accepted <= 1, "carry + tap: \(accepted) accepted, pure \(expected)")

        // A full carry, then a double tap on the same plinth: the carry's one place, the taps add none.
        try shell.reset()
        _ = try kit.still(host)
        let opening: String = try kit.digest(shell)
        let end: Double = events[events.count - 1].timestamp
        var sequence: [PointerEvent] = events
        for tap in 0..<2 {
            let time: Double = end + 0.05 * Double(tap + 1)
            sequence.append(PointerEvent(id: 3 + tap, phase: .began, location: drag.plinth, timestamp: time))
            sequence.append(PointerEvent(id: 3 + tap, phase: .ended, location: drag.plinth, timestamp: time + 0.01))
        }
        let actions: Int = Self.pointer(shell, sequence)
        #expect(actions == 1, "carry then double tap: \(actions) accepted actions")
        // The pure controller keeps the opening state, so a tap on the plinth it just filled proposes a second action;
        // the shell's core refuses it (the stack is full), so exactly one is accepted.
        let pureCount: Int = Self.pureActions(sequence, fixture: fixture)
        #expect(pureCount >= actions, "the pure controller proposes at least the accepted action, made \(pureCount)")
        #expect(try kit.digest(shell) != opening, "the carry's place changed the digest")
        try kit.close(shell, host, label: "F015")
    }

    // MARK: - F018/F043 camera clipping

    @Test func cameraClippingF018F043() async throws {
        try await FaultChecks.cameraClipping(kit, nudge: Self.nudge)
    }

    // MARK: - F019/F044 two fingers release simultaneously

    @Test func twoFingerReleaseF019F044() async throws {
        let fixture: ColorAlchemySpiresInputTests.Fixture = try Self.fixture()
        let drag: (slot: Vec2, plinth: Vec2, events: [PointerEvent]) = try Self.carry(fixture)
        let shell: SpiresShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)

        // Pointer 1 carries kind k to plinth c while pointer 2 rests; both end on the same timestamp.
        let second: Vec2 = Vec2(drag.slot.x + 40, drag.slot.y - 40)
        let last: PointerEvent = drag.events[drag.events.count - 1]
        let begin: Double = drag.events[0].timestamp
        var events: [PointerEvent] = [drag.events[0],
                                      PointerEvent(id: 2, phase: .began, location: second, timestamp: begin)]
        for index in 1..<(drag.events.count - 1) { events.append(drag.events[index]) }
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
        try await FaultChecks.lostSurface(kit, nudge: Self.nudge)
    }

    // MARK: - F022/F047 disk write interruption

    @Test func diskWriteInterruptionF022F047() async throws {
        // The check sends its nudge twice; a second place on cas-001's plinth c is refused (`stackFull`, height 1),
        // so the two saves come from two hint steps, which the core accepts twice and keeps in the snapshot.
        try await FaultChecks.diskWriteInterruption(kit, nudge: { _ in (control: "hint.next", values: []) })
    }

    // MARK: - F023/F048 restarted process

    @Test func restartedProcessF023F048() async throws {
        try await FaultChecks.restartedProcess(kit, nudge: Self.nudge)
    }

    // MARK: - F024/F049 keyboard focus handoff

    @Test func keyboardFocusF024F049() async throws {
        let shell: SpiresShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let first: Move = try Self.move(shell)
        let nudge: SpiresShellTest.Control = Self.control(first)
        let made: (view: ColorAlchemySpiresInputView, forwarder: Forwarder) = try Self.inputView(for: shell)
        let found: UIAccessibilityElement? = ColorAlchemySpiresInputTests.elements(made.view)[first.cell]
        let element: UIAccessibilityElement = try #require(found, "plinth \(first.cell) has an accessibility element")
        // The handoff: activating the focused plinth with nothing armed selects it and sends nothing.
        _ = element.accessibilityActivate()
        let selected: SpireSelection? = made.view.interaction?.selection
        #expect(selected == .cell(first.cell), "focus selected plinth \(first.cell): \(String(describing: selected))")
        #expect(made.forwarder.sent.isEmpty, "the focus sent \(made.forwarder.sent)")
        var wanted: [SpireKeyCommand] = [.lift]
        if let kind = first.kind { wanted = [.arm(kind + 1), .place] }
        let table: [UIKeyCommand] = made.view.keyCommands ?? []
        for command in wanted {
            let key: UIKeyCommand? = ColorAlchemySpiresInputTests.key(for: command, in: table)
            let resolved: UIKeyCommand = try #require(key, "the key table has \(command)")
            let routed: SpireKeyCommand = try #require(ColorAlchemySpiresInputView.command(of: resolved))
            made.view.perform(routed)
        }
        #expect(made.forwarder.sent == [Forwarder.text(nudge)], "sent \(made.forwarder.sent)")
        #expect(made.forwarder.results == [.accepted], "results \(made.forwarder.results)")
        let bare: String = try await kit.bareDigest([nudge])
        #expect(try kit.digest(shell) == bare, "the key move differs from \(nudge.control)")
        try kit.close(shell, host, label: "F024")
    }

    // MARK: - F025/F050 long procedural scene

    @Test func longProceduralSceneF025F050() async throws {
        try await FaultChecks.longProceduralScene(kit, win: SpiresShellTest.win, openedID: Self.longSceneID)
    }
}
#endif
