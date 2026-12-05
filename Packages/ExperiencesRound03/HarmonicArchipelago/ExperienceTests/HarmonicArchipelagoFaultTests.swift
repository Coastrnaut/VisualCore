// HarmonicArchipelagoFaultTests — feature R03-G04-10 T-R03G0410-011 (agent L) (FR-R03G0410-005; SC-R03G0410-003;
// US1; research R3a, Archipelago's analogs of the archived fault table; after PrismSymphonyFaultTests of
// R03-G03-10). The GL and input side of the archived fault cases, one test per GL-side fault kind, named by its two
// case ids (case f has kind (f − 1) mod 25, the numbering of `ArchivedScenarioPlan.faultKind` shared by every
// round-three game; the logic invariants of all 50 cases live in the scenario manifest, `fault-01` … `fault-50`).
// Every test opens the shell of `HarmonicArchipelagoPresenter` with seed 0 (`ArchipelagoShellTest`, in
// HarmonicArchipelagoPresenterTests.swift) on ha-001 (one adjustable island, one fixed island, one bridge), plays at
// most a few accepted actions and checks the digest kept and the drawing recovered, or a typed failure. a is ha-001's
// first adjustable island and its tune is `island.tunePhase [a, 1]` when the island has a phase control, otherwise
// `island.tuneMode [a, 1]`:
//   F001/F026 context recreation      `recreateContext()` mid-level (teardown + setup), frame drawn, digest kept
//   F002/F027 rapid pause/resume      20 suspend/resume pairs with a frame each, no catch-up, digest kept
//   F004/F029 NaN payload             `island.tunePhase [a, .nan]` refused `.nonFinite(index: 1)`,
//                                     `island.setMode [.nan, 0]` refused `.nonFinite(index: 0)`, digest kept, no
//                                     revision
//   F007/F032 end-of-level save       ha-001 won, snapshot, a fresh shell restores it to the same digest, solved
//   F008/F033 thermal tier switch     tier 0 → 3 → 0 mid-level with frames, digest kept
//   F009/F034 display rotation        live surface resized to the swapped size, frame drawn, digest kept
//   F010/F035 motion reduction        a reduce-motion shell reaches the same digests, frames drawn
//   F011/F036 screen reader focus     the input view's accessibility increment + activate of island a's tuned
//                                     control (phase element 400 + a, or mode element a) = the tune of a by 1
//   F012/F037 corrupt save checksum   a tampered encoded snapshot → `.checksumMismatch`; an undecodable payload →
//                                     `snapshot.corrupt`; the digest kept
//   F013/F038 shader variant failure  the lit drawing's setup seam (`failSetupForTesting`) → `fallbackReason` and the
//                                     unlit frame; Retry (a new context) draws lit again. The presenter's drawing is
//                                     private to it, so the seam is driven on `HarmonicArchipelagoLitDrawing` itself
//   F014/F039 memory warning          `shedCaches()` and the system warning, next frame drawn, digest kept
//   F015/F040 double tap during drag  pointer events through `handlePointer`: the drag's action is accepted exactly
//                                     as the pure controller decides (at most once), a double tap adds none
//   F018/F043 camera clipping         extreme frame sizes (32 × 640, 640 × 32) are non-blank
//   F019/F044 two-finger release      two pointers ending together: the pure controller's count, at most one action,
//                                     repeated ends add none
//   F021/F046 lost GL surface         the surface resized to 0 × 0 (no frame), then back, frame drawn
//   F022/F047 disk write interruption a truncated snapshot is refused; the previous snapshot restores to its digest
//   F023/F048 restarted process       snapshot, close, a new shell restores it, same digest, frame drawn
//   F024/F049 keyboard focus handoff  accessibility focus onto island a's tuned control, then the key commands → (or
//                                     ↑ for a mode-only island) and Return of the input view's table tune the focused
//                                     island (= the tune of a by 1)
//   F025/F050 long procedural scene   ha-001 … ha-004 won by their certified witnesses, ha-005 opened, 120 frames at
//                                     tier 0, digest kept
// The input-view cases (F011, F024) drive `HarmonicArchipelagoInputView` over the ha-001 fixture of
// `HarmonicArchipelagoInputTests` with an output handler that forwards its play actions to the shell's port, as the
// presenter's controls do; the view itself is built inside `makeControls` and is not reachable through the shell. The
// pointer cases (F015, F019) use the input tests' drags (6 moves of 0.375 step travels, one action): the crown twist
// on the first adjustable island of ha-001 whose phase control a view point picks, else the rock drag on its mode
// control. Seed 0 everywhere; small frames; at most 120 frames; no sleep, no clock, no wall-clock assertion. Explicit
// types, plain loops.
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
@testable import HarmonicArchipelagoExperience

/// Forwards the play actions of an input view's outputs to a port and keeps what was sent (test only).
@MainActor final class ArchipelagoPortForwarder {
    let port: ExperienceActionPort
    private(set) var sent: [String] = []
    private(set) var results: [ActionResult] = []

    init(port: ExperienceActionPort) {
        self.port = port
    }

    /// Sends every action of `output` through the port, in order.
    func deliver(_ output: ArchipelagoInteractionOutput) {
        for action in output.actions {
            let control: ArchipelagoShellTest.Control = Self.control(action)
            sent.append(Self.text(control))
            results.append(port.send(control.control, control.values))
        }
    }

    /// "<control> <values>" of `control`, as `sent` records it.
    static func text(_ control: ArchipelagoShellTest.Control) -> String {
        "\(control.control) \(control.values)"
    }

    /// The control of a play action of the input controller (the tick is the engine's, not the controller's).
    static func control(_ action: HarmonicArchipelagoAction) -> ArchipelagoShellTest.Control {
        switch action {
        case .tuneMode(let island, let by, _):
            return (control: "island.tuneMode", values: [Double(island), Double(by)])
        case .tunePhase(let island, let by, _):
            return (control: "island.tunePhase", values: [Double(island), Double(by)])
        case .setMode(let island, let index, _):
            return (control: "island.setMode", values: [Double(island), Double(index)])
        case .setPhase(let island, let step, _):
            return (control: "island.setPhase", values: [Double(island), Double(step)])
        case .undo:
            return (control: "play.undo", values: [])
        case .redo:
            return (control: "play.redo", values: [])
        case .restart:
            return (control: "play.restart", values: [])
        case .commit:
            return (control: "play.commit", values: [])
        }
    }
}

/// The GL and input side of the archived fault cases F001 … F050 for Harmonic Archipelago, one test per GL-side fault
/// kind, each with seed 0, the digest kept and the drawing recovered or a typed failure (see the file header).
@Suite(.serialized) @MainActor struct HarmonicArchipelagoFaultTests {
    /// The suspend/resume pairs of F002.
    static let pauses: Int = 20
    /// The frames of the long procedural scene (F025).
    static let longFrames: Int = 120
    /// The long scene's frame edge in pixels.
    static let longEdge: Int = 64
    /// The level of the input and pointer cases: the opening level.
    static let inputLevel: String = ArchipelagoShellTest.openingID
    /// The share of a step travel of one drag move, in step travels (the input tests' drag).
    static let dragShare: Double = 0.375
    /// The moves of one drag (2.25 step travels: one action).
    static let dragMoves: Int = 6

    // MARK: - Helpers

    /// The first adjustable island of the shell's open level, or a recorded issue.
    static func firstAdjustable(_ shell: ArchipelagoShellTest.Shell) throws -> Int {
        let level: HarmonicArchipelagoLevel = try ArchipelagoShellTest.core(shell).play.level
        return try #require(level.adjustableIslands.first, "\(level.id) has an adjustable island")
    }

    /// Whether the tune of island `island` of the shell's open level is a phase tune (else a mode tune).
    static func tunesPhase(_ shell: ArchipelagoShellTest.Shell, island: Int) throws -> Bool {
        let level: HarmonicArchipelagoLevel = try ArchipelagoShellTest.core(shell).play.level
        return level.islands[island].hasPhaseControl
    }

    /// The first tune of every case: `island.tunePhase [a, 1]` (or `island.tuneMode [a, 1]` for a mode-only island)
    /// on the shell's first adjustable island a.
    static func turn(_ shell: ArchipelagoShellTest.Shell) throws -> ArchipelagoShellTest.Control {
        let island: Int = try firstAdjustable(shell)
        let phase: Bool = try tunesPhase(shell, island: island)
        return (control: phase ? "island.tunePhase" : "island.tuneMode", values: [Double(island), 1])
    }

    /// The accessibility element id of island `island`'s tuned control: its phase element 400 + i, else its mode
    /// element i (data-model.md §Accessibility elements).
    static func elementID(_ shell: ArchipelagoShellTest.Shell, island: Int) throws -> Int {
        try tunesPhase(shell, island: island) ? HarmonicArchipelagoPicking.phaseElementBase + island : island
    }

    /// The certified witness of level `number` as controls: each catalog tune as `island.tunePhase [i, by]` or
    /// `island.tuneMode [i, by]`, then `play.commit`.
    static func witness(_ number: Int) throws -> [ArchipelagoShellTest.Control] {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let index: Int = number - 1
        try #require(index >= 0 && index < curriculum.entries.count, "no curriculum entry \(number)")
        let entry: ArchipelagoCurriculumEntry = curriculum.entries[index]
        var out: [ArchipelagoShellTest.Control] = []
        for move in entry.tunes {
            let control: String = move.phase ? "island.tunePhase" : "island.tuneMode"
            out.append((control: control, values: [Double(move.island), Double(move.by)]))
        }
        out.append((control: "play.commit", values: []))
        return out
    }

    /// Opens level `number` and plays its witness through the shell; the outcome is `level-solved`.
    static func win(_ shell: ArchipelagoShellTest.Shell, _ number: Int) throws {
        let label: String = "win \(number)"
        ArchipelagoShellTest.send(shell, [(control: "level.open", values: [Double(number)])], label: label)
        ArchipelagoShellTest.send(shell, try witness(number), label: label)
        #expect(shell.engine.outcome?.code == HarmonicArchipelagoExperienceCore.solvedCode,
                "\(label): outcome \(shell.engine.outcome?.code ?? "none")")
    }

    /// An input view over ha-001 at its start (the input tests' fixture) whose play actions reach `shell`'s port.
    static func inputView(for shell: ArchipelagoShellTest.Shell) throws
        -> (view: HarmonicArchipelagoInputView, forwarder: ArchipelagoPortForwarder) {
        let fixture: HarmonicArchipelagoInputTests.Fixture = try HarmonicArchipelagoInputTests.fixture(Self.inputLevel)
        let core: HarmonicArchipelagoExperienceCore = try ArchipelagoShellTest.core(shell)
        #expect(core.levelID == fixture.level.id, "the shell is at \(core.levelID)")
        let forwarder: ArchipelagoPortForwarder = ArchipelagoPortForwarder(port: shell.port)
        let view: HarmonicArchipelagoInputView = HarmonicArchipelagoInputView()
        let size: Vec2 = HarmonicArchipelagoInputTests.viewport
        view.frame = CGRect(x: 0, y: 0, width: size.x, height: size.y)
        view.layoutIfNeeded()
        view.onOutput = { (output: ArchipelagoInteractionOutput) in
            forwarder.deliver(output)
        }
        view.update(level: core.play.level, snapshot: fixture.snapshot, state: core.playState,
                    tick: core.playState.lastTick + 1)
        return (view, forwarder)
    }

    /// The number of play actions the pure controller makes for `events` on ha-001 at its start.
    static func pureActions(_ events: [PointerEvent], fixture: HarmonicArchipelagoInputTests.Fixture) -> Int {
        var pure: HarmonicArchipelagoInteraction = HarmonicArchipelagoInputTests.makePure(fixture)
        var count: Int = 0
        for event in events {
            let output: ArchipelagoInteractionOutput = pure.handle(event, viewport: ArchipelagoShellTest.viewSize,
                                                                   snapshot: fixture.snapshot, state: fixture.state,
                                                                   tick: HarmonicArchipelagoInputTests.tick(fixture))
            count += output.actions.count
        }
        return count
    }

    /// Hands `events` to the shell's canvas; the accepted actions it caused.
    static func pointer(_ shell: ArchipelagoShellTest.Shell, _ events: [PointerEvent]) -> Int {
        let before: Int = shell.engine.acceptedActions
        for event in events { shell.handlePointer(event, viewSize: ArchipelagoShellTest.viewSize) }
        return shell.engine.acceptedActions - before
    }

    /// The touch on the first adjustable island of ha-001 whose control a view point picks at the authored camera
    /// (its crown first, else its rock), and the one-pointer drag from it (one action on that island): the crown
    /// twist, or the rock drag along screen +x.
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
                    ? HarmonicArchipelagoInputTests.twistDrag(from: hit.touch, twist: hit.twist, arc: arc,
                                                              moves: Self.dragMoves)
                    : HarmonicArchipelagoInputTests.drag(from: hit.touch, step: Vec2(arc, 0), moves: Self.dragMoves)
                return (hit.touch, events)
            }
        }
        Issue.record("no view point picks an adjustable island control of \(fixture.level.id)")
        throw HarmonicArchipelagoSceneError.settings("no pickable control on \(fixture.level.id)")
    }

    // MARK: - F001/F026 EGL context recreation

    @Test func contextRecreationF001F026() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
        ArchipelagoShellTest.send(shell, [try Self.turn(shell)], label: "F001")
        _ = try ArchipelagoShellTest.still(host)
        let digest: String = try ArchipelagoShellTest.digest(shell)
        let generation: Int = host.generation
        host.recreateContext()
        #expect(host.generation > generation, "a new context generation")
        #expect(shell.isSetUp, "the presenter was set up again")
        #expect(shell.state == .active, "state \(shell.state)")
        #expect(ArchipelagoShellTest.nonBlank(try ArchipelagoShellTest.still(host)),
                "the frame after recreation is blank")
        #expect(try ArchipelagoShellTest.digest(shell) == digest, "recreation changed the digest")
        #expect(host.resources.stats.leaked == 0, "leaked GL objects after recreation")
        try ArchipelagoShellTest.close(shell, host, label: "F001")
    }

    // MARK: - F002/F027 rapid pause/resume

    @Test func rapidPauseResumeF002F027() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
        ArchipelagoShellTest.send(shell, [try Self.turn(shell)], label: "F002")
        let digest: String = try ArchipelagoShellTest.digest(shell)
        let steps: Int = shell.engine.stepIndex
        for pair in 1...Self.pauses {
            try shell.suspend()
            #expect(shell.state == .suspended, "pair \(pair): \(shell.state)")
            _ = try ArchipelagoShellTest.still(host, width: 32, height: 32)
            try shell.resume()
        }
        #expect(shell.state == .active, "state \(shell.state)")
        #expect(shell.engine.stepIndex == steps, "no catch-up: \(shell.engine.stepIndex) steps, was \(steps)")
        #expect(try ArchipelagoShellTest.digest(shell) == digest, "pausing changed the digest")
        #expect(ArchipelagoShellTest.nonBlank(try ArchipelagoShellTest.still(host)),
                "the frame after resuming is blank")
        try ArchipelagoShellTest.close(shell, host, label: "F002")
    }

    // MARK: - F004/F029 NaN input payload

    @Test func nanPayloadF004F029() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
        let island: Int = try Self.firstAdjustable(shell)
        let digest: String = try ArchipelagoShellTest.digest(shell)
        let revision: Int = shell.port.revision
        let result: ActionResult = shell.handle(control: "island.tunePhase", values: [Double(island), Double.nan])
        #expect(result == .rejected(.nonFinite(index: 1)), "NaN tune: \(result.code)")
        let viaPort: ActionResult = shell.port.send("island.setMode", [Double.nan, 0])
        #expect(viaPort == .rejected(.nonFinite(index: 0)), "NaN set: \(viaPort.code)")
        #expect(try ArchipelagoShellTest.digest(shell) == digest, "a refused NaN changed the digest")
        #expect(shell.port.revision == revision, "a refused action is no revision")
        #expect(ArchipelagoShellTest.nonBlank(try ArchipelagoShellTest.still(host)),
                "the frame after the refusal is blank")
        try ArchipelagoShellTest.close(shell, host, label: "F004")
    }

    // MARK: - F007/F032 end-of-level save

    @Test func endOfLevelSaveF007F032() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
        try Self.win(shell, 1)
        let digest: String = try ArchipelagoShellTest.digest(shell)
        let saved: ExperienceSnapshot = try shell.snapshot()
        try ArchipelagoShellTest.close(shell, host, label: "F007 first")

        let fresh: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let freshHost: RenderHost = try ArchipelagoShellTest.offscreenHost(fresh)
        try fresh.restore(saved)
        #expect(try ArchipelagoShellTest.digest(fresh) == digest, "the restored save has another digest")
        #expect(fresh.engine.outcome?.code == HarmonicArchipelagoExperienceCore.solvedCode,
                "the restored level is solved")
        #expect(ArchipelagoShellTest.nonBlank(try ArchipelagoShellTest.still(freshHost)), "the restored frame is blank")
        try ArchipelagoShellTest.close(fresh, freshHost, label: "F007 restored")
    }

    // MARK: - F008/F033 graphics thermal tier switch

    @Test func tierSwitchF008F033() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
        ArchipelagoShellTest.send(shell, [try Self.turn(shell)], label: "F008")
        let digest: String = try ArchipelagoShellTest.digest(shell)
        let tiers: [Int] = [0, 3, 0]
        for tier in tiers {
            try shell.setQualityTier(tier)
            #expect(ArchipelagoShellTest.nonBlank(try ArchipelagoShellTest.still(host)), "tier \(tier): blank frame")
            #expect(try ArchipelagoShellTest.digest(shell) == digest, "tier \(tier) changed the digest")
        }
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        try ArchipelagoShellTest.close(shell, host, label: "F008")
    }

    // MARK: - F009/F034 display rotation

    @Test func rotationF009F034() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.laidOutHost(shell.scene, width: 120, height: 260)
        ArchipelagoShellTest.send(shell, [try Self.turn(shell)], label: "F009")
        #expect(ArchipelagoShellTest.drawLive(host), "portrait frame drawn")
        let portrait: (width: Int, height: Int) = host.pixelSize
        let digest: String = try ArchipelagoShellTest.digest(shell)
        host.view.frame = CGRect(x: 0, y: 0, width: 260, height: 120)
        host.view.layoutIfNeeded()
        #expect(ArchipelagoShellTest.drawLive(host), "landscape frame drawn")
        let landscape: (width: Int, height: Int) = host.pixelSize
        #expect(landscape.width == portrait.height && landscape.height == portrait.width,
                "swapped size: \(landscape) after \(portrait)")
        let live: (rgba: [UInt8], width: Int, height: Int) = ArchipelagoShellTest.livePixels(host)
        #expect(FrameChecks.isNonBlank(live.rgba, width: live.width, height: live.height), "landscape frame blank")
        #expect(try ArchipelagoShellTest.digest(shell) == digest, "rotation changed the digest")
        try ArchipelagoShellTest.close(shell, host, label: "F009")
    }

    // MARK: - F010/F035 motion reduction

    @Test func motionReductionF010F035() async throws {
        let plain: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let reduced: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open(reduceMotion: true)
        let plainHost: RenderHost = try ArchipelagoShellTest.offscreenHost(plain)
        let reducedHost: RenderHost = try ArchipelagoShellTest.offscreenHost(reduced)
        let plainOpening: String = try ArchipelagoShellTest.digest(plain)
        let reducedOpening: String = try ArchipelagoShellTest.digest(reduced)
        #expect(plainOpening == reducedOpening, "reduce motion changed the opening digest")
        let script: [ArchipelagoShellTest.Control] = [try Self.turn(plain), (control: "play.undo", values: []),
                                                      (control: "play.redo", values: [])]
        for item in script {
            ArchipelagoShellTest.send(plain, [item], label: "F010 plain")
            ArchipelagoShellTest.send(reduced, [item], label: "F010 reduced")
            let a: String = try ArchipelagoShellTest.digest(plain)
            let b: String = try ArchipelagoShellTest.digest(reduced)
            #expect(a == b, "\(item.control): reduce motion changed the digest")
            #expect(ArchipelagoShellTest.nonBlank(try ArchipelagoShellTest.still(reducedHost)),
                    "\(item.control): blank frame")
            _ = try ArchipelagoShellTest.still(plainHost)
        }
        try ArchipelagoShellTest.close(plain, plainHost, label: "F010 plain")
        try ArchipelagoShellTest.close(reduced, reducedHost, label: "F010 reduced")
    }

    // MARK: - F011/F036 screen reader focus

    @Test func screenReaderFocusF011F036() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
        _ = try ArchipelagoShellTest.still(host)
        let turn: ArchipelagoShellTest.Control = try Self.turn(shell)
        let island: Int = try Self.firstAdjustable(shell)
        let id: Int = try Self.elementID(shell, island: island)
        let made: (view: HarmonicArchipelagoInputView, forwarder: ArchipelagoPortForwarder) =
            try Self.inputView(for: shell)
        let found: UIAccessibilityElement? = HarmonicArchipelagoInputTests.elements(made.view)[id]
        let element: UIAccessibilityElement = try #require(found, "control \(id) has an accessibility element")
        element.accessibilityIncrement()
        _ = element.accessibilityActivate()
        #expect(made.forwarder.sent == [ArchipelagoPortForwarder.text(turn)], "sent \(made.forwarder.sent)")
        #expect(made.forwarder.results == [.accepted], "results \(made.forwarder.results)")
        let bare: String = try await ArchipelagoShellTest.bareDigest([turn])
        #expect(try ArchipelagoShellTest.digest(shell) == bare, "the accessibility tune differs from \(turn.control)")
        #expect(ArchipelagoShellTest.nonBlank(try ArchipelagoShellTest.still(host)),
                "the frame after the tune is blank")
        try ArchipelagoShellTest.close(shell, host, label: "F011")
    }

    // MARK: - F012/F037 corrupt save checksum

    @Test func corruptSaveF012F037() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
        ArchipelagoShellTest.send(shell, [try Self.turn(shell)], label: "F012")
        let digest: String = try ArchipelagoShellTest.digest(shell)
        let good: ExperienceSnapshot = try shell.snapshot()

        // A tampered payload under the old checksum: the envelope is refused.
        let encoded: Data = try good.encoded()
        let object: Any = try JSONSerialization.jsonObject(with: encoded)
        var fields: [String: Any] = try #require(object as? [String: Any], "the snapshot is a JSON object")
        fields["payload"] = #"{"level":"ha-002"}"#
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
        let refused: ExperienceError? = ArchipelagoShellTest.refusal { try shell.restore(broken) }
        #expect(refused?.code == "snapshot.corrupt", "undecodable payload: \(String(describing: refused))")
        #expect(try ArchipelagoShellTest.digest(shell) == digest, "a refused restore changed the digest")
        #expect(shell.state == .active, "state \(shell.state)")
        #expect(ArchipelagoShellTest.nonBlank(try ArchipelagoShellTest.still(host)),
                "the frame after the refusal is blank")
        try ArchipelagoShellTest.close(shell, host, label: "F012")
    }

    // MARK: - F013/F038 shader variant compile failure

    @Test func shaderVariantFailureF013F038() throws {
        let fixture: HarmonicArchipelagoInputTests.Fixture = try HarmonicArchipelagoInputTests.fixture(Self.inputLevel)
        let look: ArchipelagoLook = try ArchipelagoLookTable.standard.look(tier: 0)
        let drawing: HarmonicArchipelagoLitDrawing = HarmonicArchipelagoLitDrawing(level: fixture.level,
                                                                                   settings: fixture.state.settings,
                                                                                   look: look, reduceFlashing: false)
        drawing.setBeat(0)
        drawing.failSetupForTesting = true
        let host: RenderHost = try RenderHost(scene: drawing)
        let failed: StillImage = try ArchipelagoShellTest.still(host)
        #expect(drawing.fallbackReason != nil, "a refused program reports a typed reason")
        #expect(drawing.gpuParts == 0, "no lit part survives the failure")
        #expect(ArchipelagoShellTest.nonBlank(failed), "the unlit fallback draws the scene")
        #expect(host.lastError == nil, "the host keeps drawing: \(String(describing: host.lastError))")
        print("PROBE fault-shader reason=\(drawing.fallbackReason ?? "nil")")

        // Retry: a new context is a new attempt at the lit path.
        drawing.failSetupForTesting = false
        host.recreateContext()
        let retried: StillImage = try ArchipelagoShellTest.still(host)
        #expect(drawing.fallbackReason == nil, "retry: \(drawing.fallbackReason ?? "")")
        #expect(drawing.gpuParts > 0, "retry built the lit parts")
        #expect(ArchipelagoShellTest.nonBlank(retried), "the retried frame is blank")
        host.destroy()
        #expect(drawing.gpuParts == 0, "\(drawing.gpuParts) lit parts after close")
        #expect(host.resources.stats.leaked == 0, "leaked GL objects")
    }

    // MARK: - F014/F039 out of memory warning

    @Test func memoryWarningF014F039() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
        ArchipelagoShellTest.send(shell, [try Self.turn(shell)], label: "F014")
        _ = try ArchipelagoShellTest.still(host)
        let digest: String = try ArchipelagoShellTest.digest(shell)
        try shell.shedCaches()
        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        #expect(try ArchipelagoShellTest.digest(shell) == digest, "shedding changed the digest")
        #expect(ArchipelagoShellTest.nonBlank(try ArchipelagoShellTest.still(host)),
                "the frame after the warning is blank")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        #expect(host.resources.stats.leaked == 0, "leaked GL objects after the warning")
        try ArchipelagoShellTest.close(shell, host, label: "F014")
    }

    // MARK: - F015/F040 double tap during drag

    @Test func doubleTapDuringDragF015F040() async throws {
        let fixture: HarmonicArchipelagoInputTests.Fixture = try HarmonicArchipelagoInputTests.fixture(Self.inputLevel)
        let drag: (touch: Vec2, events: [PointerEvent]) = try Self.controlDrag(fixture)
        let events: [PointerEvent] = drag.events
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
        _ = try ArchipelagoShellTest.still(host)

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

        // A full drag, then a double tap on the same island: the drag's one action, the taps add none.
        try shell.reset()
        _ = try ArchipelagoShellTest.still(host)
        let opening: String = try ArchipelagoShellTest.digest(shell)
        let end: Double = events[events.count - 1].timestamp
        var sequence: [PointerEvent] = events
        for tap in 0..<2 {
            let time: Double = end + 0.05 * Double(tap + 1)
            sequence.append(PointerEvent(id: 3 + tap, phase: .began, location: drag.touch, timestamp: time))
            sequence.append(PointerEvent(id: 3 + tap, phase: .ended, location: drag.touch, timestamp: time + 0.01))
        }
        let actions: Int = Self.pointer(shell, sequence)
        #expect(actions == 1, "drag then double tap: \(actions) accepted actions")
        #expect(Self.pureActions(sequence, fixture: fixture) == 1, "the pure controller makes one action")
        #expect(try ArchipelagoShellTest.digest(shell) != opening, "the drag's action changed the digest")
        try ArchipelagoShellTest.close(shell, host, label: "F015")
    }

    // MARK: - F018/F043 camera clipping

    @Test func cameraClippingF018F043() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
        ArchipelagoShellTest.send(shell, [try Self.turn(shell)], label: "F018")
        let digest: String = try ArchipelagoShellTest.digest(shell)
        let sizes: [(width: Int, height: Int)] = [(32, 640), (640, 32)]
        for size in sizes {
            let image: StillImage = try ArchipelagoShellTest.still(host, width: size.width, height: size.height)
            #expect(ArchipelagoShellTest.nonBlank(image), "\(size.width) × \(size.height): blank frame")
        }
        #expect(try ArchipelagoShellTest.digest(shell) == digest, "framing changed the digest")
        try ArchipelagoShellTest.close(shell, host, label: "F018")
    }

    // MARK: - F019/F044 two fingers release simultaneously

    @Test func twoFingerReleaseF019F044() async throws {
        let fixture: HarmonicArchipelagoInputTests.Fixture = try HarmonicArchipelagoInputTests.fixture(Self.inputLevel)
        let drag: (touch: Vec2, events: [PointerEvent]) = try Self.controlDrag(fixture)
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
        _ = try ArchipelagoShellTest.still(host)

        // Pointer 1 drags the island's control while pointer 2 rests; both end on the same timestamp.
        let second: Vec2 = Vec2(drag.touch.x + 40, drag.touch.y + 40)
        let last: PointerEvent = drag.events[drag.events.count - 1]
        var events: [PointerEvent] = [drag.events[0],
                                      PointerEvent(id: 2, phase: .began, location: second, timestamp: 1)]
        for index in 1..<(drag.events.count - 1) { events.append(drag.events[index]) }
        let release: Double = last.timestamp
        events.append(PointerEvent(id: 1, phase: .ended, location: last.location, timestamp: release))
        events.append(PointerEvent(id: 2, phase: .ended, location: second, timestamp: release))
        let expected: Int = Self.pureActions(events, fixture: fixture)
        let accepted: Int = Self.pointer(shell, events)
        #expect(accepted == expected && accepted <= 1, "two-finger release: \(accepted) accepted, pure \(expected)")

        let digest: String = try ArchipelagoShellTest.digest(shell)
        let repeated: [PointerEvent] = [PointerEvent(id: 1, phase: .ended, location: last.location, timestamp: release),
                                        PointerEvent(id: 2, phase: .ended, location: second, timestamp: release)]
        #expect(Self.pointer(shell, repeated) == 0, "repeated ends added an action")
        #expect(try ArchipelagoShellTest.digest(shell) == digest, "repeated ends changed the digest")
        try ArchipelagoShellTest.close(shell, host, label: "F019")
    }

    // MARK: - F021/F046 lost GL surface

    @Test func lostSurfaceF021F046() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.laidOutHost(shell.scene)
        ArchipelagoShellTest.send(shell, [try Self.turn(shell)], label: "F021")
        #expect(ArchipelagoShellTest.drawLive(host), "a frame before the loss")
        let digest: String = try ArchipelagoShellTest.digest(shell)
        host.view.frame = .zero
        host.view.layoutIfNeeded()
        #expect(host.pixelSize.width == 0 && host.pixelSize.height == 0, "surface \(host.pixelSize)")
        #expect(!host.renderOneFrame(present: false), "no frame without a surface")
        let edge: Double = ArchipelagoShellTest.liveEdge
        host.view.frame = CGRect(x: 0, y: 0, width: edge, height: edge)
        host.view.layoutIfNeeded()
        #expect(ArchipelagoShellTest.drawLive(host), "a frame after the surface came back")
        let live: (rgba: [UInt8], width: Int, height: Int) = ArchipelagoShellTest.livePixels(host)
        #expect(FrameChecks.isNonBlank(live.rgba, width: live.width, height: live.height), "the frame is blank")
        #expect(try ArchipelagoShellTest.digest(shell) == digest, "the surface loss changed the digest")
        try ArchipelagoShellTest.close(shell, host, label: "F021")
    }

    // MARK: - F022/F047 disk write interruption

    @Test func diskWriteInterruptionF022F047() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
        let turn: ArchipelagoShellTest.Control = try Self.turn(shell)
        ArchipelagoShellTest.send(shell, [turn], label: "F022")
        let previous: ExperienceSnapshot = try shell.snapshot()
        let previousData: Data = try previous.encoded()
        ArchipelagoShellTest.send(shell, [turn], label: "F022 second")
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
        #expect(try ArchipelagoShellTest.digest(shell) == previous.digest.hex,
                "the previous save restores to its digest")
        #expect(ArchipelagoShellTest.nonBlank(try ArchipelagoShellTest.still(host)), "the restored frame is blank")
        try ArchipelagoShellTest.close(shell, host, label: "F022")
    }

    // MARK: - F023/F048 restarted process

    @Test func restartedProcessF023F048() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
        ArchipelagoShellTest.send(shell, [try Self.turn(shell)], label: "F023")
        let digest: String = try ArchipelagoShellTest.digest(shell)
        let saved: Data = try shell.snapshot().encoded()
        try ArchipelagoShellTest.close(shell, host, label: "F023 before")

        let restarted: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let restartedHost: RenderHost = try ArchipelagoShellTest.offscreenHost(restarted)
        try restarted.restore(try ExperienceSnapshot(data: saved))
        #expect(try ArchipelagoShellTest.digest(restarted) == digest, "the restarted shell has another digest")
        #expect(ArchipelagoShellTest.nonBlank(try ArchipelagoShellTest.still(restartedHost)),
                "the restarted frame is blank")
        try ArchipelagoShellTest.close(restarted, restartedHost, label: "F023 after")
    }

    // MARK: - F024/F049 keyboard focus handoff

    @Test func keyboardFocusF024F049() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
        _ = try ArchipelagoShellTest.still(host)
        let turn: ArchipelagoShellTest.Control = try Self.turn(shell)
        let island: Int = try Self.firstAdjustable(shell)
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
        let bare: String = try await ArchipelagoShellTest.bareDigest([turn])
        #expect(try ArchipelagoShellTest.digest(shell) == bare, "the key tune differs from \(turn.control)")
        try ArchipelagoShellTest.close(shell, host, label: "F024")
    }

    // MARK: - F025/F050 long procedural scene

    @Test func longProceduralSceneF025F050() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
        for number in 1...4 { try Self.win(shell, number) }
        ArchipelagoShellTest.send(shell, [(control: "level.open", values: [5])], label: "F025")
        let opened: String = try ArchipelagoShellTest.core(shell).levelID
        #expect(opened == "ha-005", "opened \(opened)")
        try shell.setQualityTier(0)
        let digest: String = try ArchipelagoShellTest.digest(shell)
        var last: StillImage?
        for _ in 0..<Self.longFrames {
            last = try ArchipelagoShellTest.still(host, width: Self.longEdge, height: Self.longEdge)
        }
        let image: StillImage = try #require(last, "no frame drawn")
        #expect(ArchipelagoShellTest.nonBlank(image), "frame \(Self.longFrames) is blank")
        #expect(try ArchipelagoShellTest.digest(shell) == digest, "\(Self.longFrames) frames changed the digest")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        #expect(host.resources.stats.leaked == 0, "leaked GL objects")
        try ArchipelagoShellTest.close(shell, host, label: "F025")
    }
}
#endif
