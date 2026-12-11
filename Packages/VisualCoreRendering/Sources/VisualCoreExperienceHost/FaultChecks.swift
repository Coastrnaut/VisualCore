// FaultChecks — feature R03-G05-10 T-R03G0510-002 (agent A) (FR-R03G0510-012; research R2, lift P3;
// contracts/api.md). The GL-side fault bodies of the archived fault table that the four round-three games
// (Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago) repeated with only the nudge, the win and
// a few per-game values changed: F001 context recreation, F002 rapid pause/resume, F004 NaN payload, F007
// end-of-level save, F008 tier switch, F009 rotation, F010 motion reduction, F012 corrupt save, F014 memory warning,
// F018 camera clipping, F021 lost surface, F022 disk write interruption, F023 restarted process and F025 long
// procedural scene (case f has kind (f − 1) mod 25, so each body also covers case f + 25). The input-view and pointer
// cases (F011, F013, F015, F019, F024) stay per game. Also `ExperiencePortForwarder`, the input-view-to-port
// forwarder each fault suite declared. Over `ExperienceShellKit` (lift P1); issues go to the kit's `record` with
// the games' texts; no test framework is imported. No sleep, no clock, no random source.
import Foundation
import UIKit
import VisualCoreExperience
import VisualCoreRendering
// Test support: compiled only in debug and automation builds (FrameChecks is), never in Release.
#if DEBUG || VISUALCORE_AUTOMATION

/// The shared GL-side fault bodies of the round-three games (test support; lift P3).
///
/// Every check opens a shell with the kit's seed, plays at most a few accepted actions and checks that the digest is
/// kept and the drawing recovered, or that a failure is typed. Cost: one or two shells and a few small frames per
/// check (120 frames of 64 × 64 for F025). Deterministic.
@MainActor
public enum FaultChecks {
    /// The suspend/resume pairs of F002.
    nonisolated public static let pauses: Int = 20
    /// The frames of the long procedural scene (F025).
    nonisolated public static let longFrames: Int = 120
    /// The long scene's frame edge in pixels (F025).
    nonisolated public static let longEdge: Int = 64

    // MARK: - F001/F026 EGL context recreation

    /// F001/F026: `recreateContext()` after the nudge sets the presenter up again in a new generation; the next
    /// frame is non-blank, the digest kept, nothing leaked. Cost: two frames and one context.
    public static func contextRecreation<P>(_ kit: ExperienceShellKit<P>,
                                            nudge: ExperienceShellKit<P>.Nudge) async throws {
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        kit.send(shell, [try nudge(shell)], label: "F001")
        _ = try kit.still(host)
        let digest: String = try kit.digest(shell)
        let generation: Int = host.generation
        host.recreateContext()
        kit.expect(host.generation > generation, "a new context generation")
        kit.expect(shell.isSetUp, "the presenter was set up again")
        kit.expect(shell.state == .active, "state \(shell.state)")
        kit.expect(kit.nonBlank(try kit.still(host)), "the frame after recreation is blank")
        kit.expect(try kit.digest(shell) == digest, "recreation changed the digest")
        kit.expect(host.resources.stats.leaked == 0, "leaked GL objects after recreation")
        try kit.close(shell, host, label: "F001")
    }

    // MARK: - F002/F027 rapid pause/resume

    /// F002/F027: `pairs` suspend/resume pairs with a 32 × 32 frame each: active again, no catch-up steps, the
    /// digest kept, the next frame non-blank. Cost: `pairs` small frames.
    public static func rapidPauseResume<P>(_ kit: ExperienceShellKit<P>, nudge: ExperienceShellKit<P>.Nudge,
                                           pairs: Int = pauses) async throws {
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        kit.send(shell, [try nudge(shell)], label: "F002")
        let digest: String = try kit.digest(shell)
        let steps: Int = shell.engine.stepIndex
        for pair in 1...pairs {
            try shell.suspend()
            kit.expect(shell.state == .suspended, "pair \(pair): \(shell.state)")
            _ = try kit.still(host, width: 32, height: 32)
            try shell.resume()
        }
        kit.expect(shell.state == .active, "state \(shell.state)")
        kit.expect(shell.engine.stepIndex == steps, "no catch-up: \(shell.engine.stepIndex) steps, was \(steps)")
        kit.expect(try kit.digest(shell) == digest, "pausing changed the digest")
        kit.expect(kit.nonBlank(try kit.still(host)), "the frame after resuming is blank")
        try kit.close(shell, host, label: "F002")
    }

    // MARK: - F004/F029 NaN input payload

    /// One NaN payload of F004: the control with a non-finite value and the label of its issue ("NaN turn", …).
    public typealias NaNCase = (control: (control: String, values: [Double]), label: String)

    /// F004/F029: the first case through `handle(control:values:)` and the second through the port are refused
    /// with `.nonFinite(index:)` at the first non-finite value; the digest and the port's revision are kept; the next
    /// frame is non-blank. `cases` may read the shell (the first adjustable island, …). Cost: one frame.
    public static func nanPayload<P>(_ kit: ExperienceShellKit<P>,
                                     cases: @MainActor (ExperienceShell<P>) throws
                                         -> (handle: NaNCase, port: NaNCase)) async throws {
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        let made: (handle: NaNCase, port: NaNCase) = try cases(shell)
        let digest: String = try kit.digest(shell)
        let revision: Int = shell.port.revision
        let handle: (control: String, values: [Double]) = made.handle.control
        let result: ActionResult = shell.handle(control: handle.control, values: handle.values)
        let handleIndex: Int = firstNonFinite(handle.values)
        kit.expect(result == .rejected(.nonFinite(index: handleIndex)), "\(made.handle.label): \(result.code)")
        let port: (control: String, values: [Double]) = made.port.control
        let viaPort: ActionResult = shell.port.send(port.control, port.values)
        let portIndex: Int = firstNonFinite(port.values)
        kit.expect(viaPort == .rejected(.nonFinite(index: portIndex)), "\(made.port.label): \(viaPort.code)")
        kit.expect(try kit.digest(shell) == digest, "a refused NaN changed the digest")
        kit.expect(shell.port.revision == revision, "a refused action is no revision")
        kit.expect(kit.nonBlank(try kit.still(host)), "the frame after the refusal is blank")
        try kit.close(shell, host, label: "F004")
    }

    /// The index of the first value of `values` that is not finite; 0 when every value is finite. Cost: O(n).
    public static func firstNonFinite(_ values: [Double]) -> Int {
        values.firstIndex { !$0.isFinite } ?? 0
    }

    // MARK: - F007/F032 end-of-level save

    /// F007/F032: level 1 won through `win`, a snapshot, and a fresh shell restores it to the same digest and the
    /// outcome `solvedCode`; the restored frame is non-blank. Cost: two shells, one witness.
    public static func endOfLevelSave<P>(_ kit: ExperienceShellKit<P>, solvedCode: String,
                                         win: ExperienceShellKit<P>.Win) async throws {
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        try win(shell, 1)
        let digest: String = try kit.digest(shell)
        let saved: ExperienceSnapshot = try shell.snapshot()
        try kit.close(shell, host, label: "F007 first")

        let fresh: ExperienceShell<P> = try await kit.open()
        let freshHost: RenderHost = try kit.offscreenHost(fresh)
        try fresh.restore(saved)
        kit.expect(try kit.digest(fresh) == digest, "the restored save has another digest")
        kit.expect(fresh.engine.outcome?.code == solvedCode, "the restored level is solved")
        kit.expect(kit.nonBlank(try kit.still(freshHost)), "the restored frame is blank")
        try kit.close(fresh, freshHost, label: "F007 restored")
    }

    // MARK: - F008/F033 graphics thermal tier switch

    /// F008/F033: after the nudge, the tiers `tiers` in order (0 → 3 → 0 in the games) each draw a non-blank frame
    /// and keep the digest; the host reports no error. Cost: one frame per entry.
    public static func tierSwitch<P>(_ kit: ExperienceShellKit<P>, nudge: ExperienceShellKit<P>.Nudge,
                                     tiers: [Int] = [0, 3, 0]) async throws {
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        kit.send(shell, [try nudge(shell)], label: "F008")
        let digest: String = try kit.digest(shell)
        for tier in tiers {
            try shell.setQualityTier(tier)
            kit.expect(kit.nonBlank(try kit.still(host)), "tier \(tier): blank frame")
            kit.expect(try kit.digest(shell) == digest, "tier \(tier) changed the digest")
        }
        kit.expect(host.lastError == nil, "\(String(describing: host.lastError))")
        try kit.close(shell, host, label: "F008")
    }

    // MARK: - F009/F034 display rotation

    /// F009/F034: a live surface of 120 × 260 points resized to 260 × 120 draws at the swapped pixel size, the
    /// frame is non-blank and the digest kept. Cost: two live frames.
    public static func rotation<P>(_ kit: ExperienceShellKit<P>, nudge: ExperienceShellKit<P>.Nudge) async throws {
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.laidOutHost(shell.scene, width: 120, height: 260)
        kit.send(shell, [try nudge(shell)], label: "F009")
        kit.expect(kit.drawLive(host), "portrait frame drawn")
        let portrait: (width: Int, height: Int) = host.pixelSize
        let digest: String = try kit.digest(shell)
        host.view.frame = CGRect(x: 0, y: 0, width: 260, height: 120)
        host.view.layoutIfNeeded()
        kit.expect(kit.drawLive(host), "landscape frame drawn")
        let landscape: (width: Int, height: Int) = host.pixelSize
        kit.expect(landscape.width == portrait.height && landscape.height == portrait.width,
                   "swapped size: \(landscape) after \(portrait)")
        let live: ExperienceShellKit<P>.LivePixels = kit.livePixels(host)
        kit.expect(FrameChecks.isNonBlank(live.rgba, width: live.width, height: live.height),
                   "landscape frame blank")
        kit.expect(try kit.digest(shell) == digest, "rotation changed the digest")
        try kit.close(shell, host, label: "F009")
    }

    // MARK: - F010/F035 motion reduction

    /// The controls F010 plays after the nudge in the games: `play.undo`, then `play.redo`.
    nonisolated public static let undoRedo: [(control: String, values: [Double])] = [
        (control: "play.undo", values: []), (control: "play.redo", values: []),
    ]

    /// F010/F035: a plain and a reduce-motion shell open to the same digest and stay equal through the nudge (read
    /// on the plain shell) and `then`, each step drawing a non-blank reduced frame. Cost: two shells, two frames per
    /// step.
    public static func motionReduction<P>(_ kit: ExperienceShellKit<P>, nudge: ExperienceShellKit<P>.Nudge,
                                          then: [(control: String, values: [Double])] = undoRedo) async throws {
        let plain: ExperienceShell<P> = try await kit.open()
        let reduced: ExperienceShell<P> = try await kit.open(reduceMotion: true)
        let plainHost: RenderHost = try kit.offscreenHost(plain)
        let reducedHost: RenderHost = try kit.offscreenHost(reduced)
        let plainOpening: String = try kit.digest(plain)
        let reducedOpening: String = try kit.digest(reduced)
        kit.expect(plainOpening == reducedOpening, "reduce motion changed the opening digest")
        let script: [(control: String, values: [Double])] = [try nudge(plain)] + then
        for item in script {
            kit.send(plain, [item], label: "F010 plain")
            kit.send(reduced, [item], label: "F010 reduced")
            let a: String = try kit.digest(plain)
            let b: String = try kit.digest(reduced)
            kit.expect(a == b, "\(item.control): reduce motion changed the digest")
            kit.expect(kit.nonBlank(try kit.still(reducedHost)), "\(item.control): blank frame")
            _ = try kit.still(plainHost)
        }
        try kit.close(plain, plainHost, label: "F010 plain")
        try kit.close(reduced, reducedHost, label: "F010 reduced")
    }

    // MARK: - F012/F037 corrupt save checksum

    /// F012/F037: after the nudge, the encoded snapshot with its payload replaced by `tamperedPayload` under the old
    /// checksum is refused with `.checksumMismatch`; a well-formed envelope whose payload is not a save
    /// (`{"level":"broken","schema":2}`) is refused with `snapshot.corrupt`; the digest and the active state are kept
    /// and the next frame is non-blank. Throws "the snapshot is a JSON object" when the encoded snapshot is not one.
    /// Cost: one snapshot, two decodes, one frame.
    public static func corruptSave<P>(_ kit: ExperienceShellKit<P>, nudge: ExperienceShellKit<P>.Nudge,
                                      tamperedPayload: String) async throws {
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        kit.send(shell, [try nudge(shell)], label: "F012")
        let digest: String = try kit.digest(shell)
        let good: ExperienceSnapshot = try shell.snapshot()

        // A tampered payload under the old checksum: the envelope is refused.
        let encoded: Data = try good.encoded()
        let object: Any = try JSONSerialization.jsonObject(with: encoded)
        guard var fields: [String: Any] = object as? [String: Any] else {
            throw ExperienceShellKitFailure("the snapshot is a JSON object")
        }
        fields["payload"] = tamperedPayload
        let tampered: Data = try JSONSerialization.data(withJSONObject: fields, options: [.sortedKeys])
        var envelopeError: SnapshotError?
        do throws(SnapshotError) {
            _ = try ExperienceSnapshot(data: tampered)
        } catch {
            envelopeError = error
        }
        kit.expect(envelopeError == .checksumMismatch, "tampered: \(String(describing: envelopeError))")

        // A well-formed envelope whose payload is not a save: the restore is refused with a typed failure.
        let broken: ExperienceSnapshot = try ExperienceSnapshot(
            experience: good.experience, schemaVersion: good.schemaVersion, seed: good.seed, stepIndex: 0,
            digest: good.digest, payload: Data(#"{"level":"broken","schema":2}"#.utf8))
        let refused: ExperienceError? = kit.refusal { try shell.restore(broken) }
        kit.expect(refused?.code == "snapshot.corrupt", "undecodable payload: \(String(describing: refused))")
        kit.expect(try kit.digest(shell) == digest, "a refused restore changed the digest")
        kit.expect(shell.state == .active, "state \(shell.state)")
        kit.expect(kit.nonBlank(try kit.still(host)), "the frame after the refusal is blank")
        try kit.close(shell, host, label: "F012")
    }

    // MARK: - F014/F039 out of memory warning

    /// F014/F039: after the nudge and a frame, `shedCaches()` and the system memory warning keep the digest, the
    /// next frame is non-blank, the host reports no error and nothing leaks. Cost: two frames.
    public static func memoryWarning<P>(_ kit: ExperienceShellKit<P>,
                                        nudge: ExperienceShellKit<P>.Nudge) async throws {
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        kit.send(shell, [try nudge(shell)], label: "F014")
        _ = try kit.still(host)
        let digest: String = try kit.digest(shell)
        try shell.shedCaches()
        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        kit.expect(try kit.digest(shell) == digest, "shedding changed the digest")
        kit.expect(kit.nonBlank(try kit.still(host)), "the frame after the warning is blank")
        kit.expect(host.lastError == nil, "\(String(describing: host.lastError))")
        kit.expect(host.resources.stats.leaked == 0, "leaked GL objects after the warning")
        try kit.close(shell, host, label: "F014")
    }

    // MARK: - F018/F043 camera clipping

    /// F018/F043: after the nudge, the extreme frames 32 × 640 and 640 × 32 are non-blank and the digest is kept.
    /// Cost: two frames.
    public static func cameraClipping<P>(_ kit: ExperienceShellKit<P>,
                                         nudge: ExperienceShellKit<P>.Nudge) async throws {
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        kit.send(shell, [try nudge(shell)], label: "F018")
        let digest: String = try kit.digest(shell)
        let sizes: [(width: Int, height: Int)] = [(32, 640), (640, 32)]
        for size in sizes {
            let image: StillImage = try kit.still(host, width: size.width, height: size.height)
            kit.expect(kit.nonBlank(image), "\(size.width) × \(size.height): blank frame")
        }
        kit.expect(try kit.digest(shell) == digest, "framing changed the digest")
        try kit.close(shell, host, label: "F018")
    }

    // MARK: - F021/F046 lost GL surface

    /// F021/F046: after the nudge and a live frame, the surface resized to 0 × 0 draws no frame; back at the live
    /// edge the frame is non-blank and the digest kept. Cost: two live frames.
    public static func lostSurface<P>(_ kit: ExperienceShellKit<P>,
                                      nudge: ExperienceShellKit<P>.Nudge) async throws {
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.laidOutHost(shell.scene)
        kit.send(shell, [try nudge(shell)], label: "F021")
        kit.expect(kit.drawLive(host), "a frame before the loss")
        let digest: String = try kit.digest(shell)
        host.view.frame = .zero
        host.view.layoutIfNeeded()
        kit.expect(host.pixelSize.width == 0 && host.pixelSize.height == 0, "surface \(host.pixelSize)")
        kit.expect(!host.renderOneFrame(present: false), "no frame without a surface")
        let edge: Double = kit.liveEdge
        host.view.frame = CGRect(x: 0, y: 0, width: edge, height: edge)
        host.view.layoutIfNeeded()
        kit.expect(kit.drawLive(host), "a frame after the surface came back")
        let live: ExperienceShellKit<P>.LivePixels = kit.livePixels(host)
        kit.expect(FrameChecks.isNonBlank(live.rgba, width: live.width, height: live.height), "the frame is blank")
        kit.expect(try kit.digest(shell) == digest, "the surface loss changed the digest")
        try kit.close(shell, host, label: "F021")
    }

    // MARK: - F022/F047 disk write interruption

    /// F022/F047: the nudge, a snapshot, the nudge again, and the half-written second snapshot is refused with
    /// `snapshot.corrupt`; the first one restores to its digest and the frame is non-blank. Cost: two snapshots.
    public static func diskWriteInterruption<P>(_ kit: ExperienceShellKit<P>,
                                                nudge: ExperienceShellKit<P>.Nudge) async throws {
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        let turn: ExperienceShellKit<P>.Control = try nudge(shell)
        kit.send(shell, [turn], label: "F022")
        let previous: ExperienceSnapshot = try shell.snapshot()
        let previousData: Data = try previous.encoded()
        kit.send(shell, [turn], label: "F022 second")
        let next: Data = try shell.snapshot().encoded()
        let interrupted: Data = next.prefix(next.count / 2)
        var readError: SnapshotError?
        do throws(SnapshotError) {
            _ = try ExperienceSnapshot(data: interrupted)
        } catch {
            readError = error
        }
        kit.expect(readError?.code == "snapshot.corrupt", "the half-written save: \(String(describing: readError))")
        let reread: ExperienceSnapshot = try ExperienceSnapshot(data: previousData)
        try shell.restore(reread)
        kit.expect(try kit.digest(shell) == previous.digest.hex, "the previous save restores to its digest")
        kit.expect(kit.nonBlank(try kit.still(host)), "the restored frame is blank")
        try kit.close(shell, host, label: "F022")
    }

    // MARK: - F023/F048 restarted process

    /// F023/F048: after the nudge, the encoded snapshot outlives the shell; a new shell restores it to the same
    /// digest and draws a non-blank frame. Cost: two shells.
    public static func restartedProcess<P>(_ kit: ExperienceShellKit<P>,
                                           nudge: ExperienceShellKit<P>.Nudge) async throws {
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        kit.send(shell, [try nudge(shell)], label: "F023")
        let digest: String = try kit.digest(shell)
        let saved: Data = try shell.snapshot().encoded()
        try kit.close(shell, host, label: "F023 before")

        let restarted: ExperienceShell<P> = try await kit.open()
        let restartedHost: RenderHost = try kit.offscreenHost(restarted)
        try restarted.restore(try ExperienceSnapshot(data: saved))
        kit.expect(try kit.digest(restarted) == digest, "the restarted shell has another digest")
        kit.expect(kit.nonBlank(try kit.still(restartedHost)), "the restarted frame is blank")
        try kit.close(restarted, restartedHost, label: "F023 after")
    }

    // MARK: - F025/F050 long procedural scene

    /// F025/F050: levels 1 … `wins` won through `win`, then `open` (`level.open [5]` in the games) opens
    /// `openedID`; at tier 0, `frames` frames of `edge` × `edge` keep the digest, the last is non-blank, the host
    /// reports no error and nothing leaks. Cost: `wins` witnesses and `frames` small frames.
    public static func longProceduralScene<P>(_ kit: ExperienceShellKit<P>, win: ExperienceShellKit<P>.Win,
                                              wins: Int = 4,
                                              open: (control: String, values: [Double]) = (control: "level.open",
                                                                                           values: [5]),
                                              openedID: String, frames: Int = longFrames,
                                              edge: Int = longEdge) async throws {
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        for number in 1...wins { try win(shell, number) }
        kit.send(shell, [open], label: "F025")
        let opened: String = try kit.levelID(shell)
        kit.expect(opened == openedID, "opened \(opened)")
        try shell.setQualityTier(0)
        let digest: String = try kit.digest(shell)
        var last: StillImage?
        for _ in 0..<frames {
            last = try kit.still(host, width: edge, height: edge)
        }
        guard let image: StillImage = last else { throw ExperienceShellKitFailure("no frame drawn") }
        kit.expect(kit.nonBlank(image), "frame \(frames) is blank")
        kit.expect(try kit.digest(shell) == digest, "\(frames) frames changed the digest")
        kit.expect(host.lastError == nil, "\(String(describing: host.lastError))")
        kit.expect(host.resources.stats.leaked == 0, "leaked GL objects")
        try kit.close(shell, host, label: "F025")
    }
}

/// Forwards the play actions of an input view's outputs to a port and keeps what was sent (test support; lift P3):
/// the `<Game>PortForwarder` of each fault suite, with the game's action-to-control mapping as `map`.
///
/// Cost: O(1) per action plus the port's send. Deterministic.
@MainActor
public final class ExperiencePortForwarder<Action> {
    /// One control and its values.
    public typealias Control = (control: String, values: [Double])

    /// The port the actions go through (the shell's port).
    public let port: ExperienceActionPort
    /// "<control> <values>" of every action sent, in order (``text(_:)``).
    public private(set) var sent: [String] = []
    /// The port's answer to every action sent, in order.
    public private(set) var results: [ActionResult] = []

    private let map: @MainActor (Action) -> Control
    /// Run before each action is sent (nil: nothing): a game whose play takes one action per tick passes its kit's
    /// `step` of the shell (R03-G08-10 lift C6).
    public var beforeEach: (@MainActor () -> Void)?

    /// A forwarder to `port` that turns each action into a control with `map`. Cost: O(1).
    public init(port: ExperienceActionPort, map: @escaping @MainActor (Action) -> Control) {
        self.port = port
        self.map = map
    }

    /// Sends every action of `actions` through the port, in order (`output.actions` of an interaction output).
    /// Cost: O(n) sends.
    public func deliver<S: Sequence>(_ actions: S) where S.Element == Action {
        for action in actions {
            let control: Control = map(action)
            sent.append(Self.text(control))
            beforeEach?()
            results.append(port.send(control.control, control.values))
        }
    }

    /// "<control> <values>" of `control`, as ``sent`` records it, for example "dial.turn [0.0, 1.0]". Cost: O(n).
    public static func text(_ control: Control) -> String {
        "\(control.control) \(control.values)"
    }
}
#endif
