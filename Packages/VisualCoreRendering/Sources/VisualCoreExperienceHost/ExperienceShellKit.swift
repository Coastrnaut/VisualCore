// ExperienceShellKit — feature R03-G05-10 T-R03G0510-002 (agent A) (FR-R03G0510-012; research R2, lift P1;
// contracts/api.md). The helpers every round-three presenter and fault suite repeated as `<Game>ShellTest`
// (Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago): the shell from the game's factory,
// seed 0, the core, the digests, sending controls, refusals, hosts, stills, the non-blank check, the probe
// mismatches and classes, and the close that proves nothing is live or leaked. Test support shipped in the host
// module, so it imports no test framework: an issue is handed to the kit's `record` closure with the text the
// games' `#expect` calls used, and a failed precondition (`#require` in the games) throws an
// `ExperienceShellKitFailure` with the games' text. No clock, no random source.
// Feature R03-G08-10 (lift C6, analysis A20): `actionGap`, the engine steps run before each action the kit sends
// (`send`, `bareDigest`, `step`), 0 by default, so every earlier game sends as before; Phase Prism's play takes one
// action per tick, a tick after its last (`staleTick` otherwise, R03-G08-01), and passes 1, as the app's frames do.
import Foundation
import UIKit
import VisualCoreExperience
import VisualCoreRendering
// Test support: compiled only in debug and automation builds (FrameChecks is), never in Release.
#if DEBUG || VISUALCORE_AUTOMATION

/// A precondition of a shell-kit helper that did not hold (the games' `#require`): the text says which.
///
/// Cost: O(1). Deterministic.
public struct ExperienceShellKitFailure: Error, Equatable, Sendable, CustomStringConvertible {
    /// What did not hold, for example "the shell has no core".
    public let text: String

    /// A failure with `text`. Cost: O(1).
    public init(_ text: String) {
        self.text = text
    }

    /// The text. Cost: O(1).
    public var description: String { text }
}

/// The shell helpers of one experience's presenter and fault tests (test support; lift P1).
///
/// The kit makes shells with the game's own factory (the internal `make` that returns the typed shell), prepares
/// them with ``seed`` and activates them, and reports every failed check to ``record`` with the games' texts.
/// Cost: each helper costs what the shell, engine or render host call it wraps costs. Deterministic for a given
/// factory and seed.
@MainActor
public struct ExperienceShellKit<P: ExperiencePresenter> {
    /// The shell of the presenter.
    public typealias Shell = ExperienceShell<P>
    /// The bare engine of the presenter's core, for digests without a presenter.
    public typealias Bare = ExperienceEngine<P.Core>
    /// One control and its values, the games' `Control`.
    public typealias Control = (control: String, values: [Double])
    /// A live window surface, rows bottom-up, with its size.
    public typealias LivePixels = (rgba: [UInt8], width: Int, height: Int)
    /// The action a check plays first on a fresh shell (the game's nudge: a dial turn, a tune of the first
    /// adjustable island, …); it may read the shell's core.
    public typealias Nudge = @MainActor (Shell) throws -> Control
    /// Opens level `number` of the shell and plays its certified witness (the game's `win`).
    public typealias Win = @MainActor (Shell, Int) throws -> Void
    /// The game's factory: the shell registered as the id, with reduce motion and reduce flashing.
    public typealias Factory = @MainActor (ExperienceID, Bool, Bool) -> Shell

    /// The seed of every shell and bare engine (0 in every game).
    public let seed: UInt64
    /// The off-screen frame edge in pixels (96 in every game).
    public let edge: Int
    /// The live host's edge in points (128 in every game).
    public let liveEdge: Double
    /// The most live frames tried before a host counts as not drawing (8 in every game; the runner tries 120).
    public let frameAttempts: Int
    /// Where issues go: callers pass `{ Issue.record(Comment(rawValue: $0)) }` or `{ XCTFail($0) }`.
    public let record: (String) -> Void
    /// The engine steps run before each action the kit sends (0 in every game before Phase Prism; 1 there, whose
    /// play refuses a second action at the same tick). Range: 0 … 1,000.
    public let actionGap: Int

    private let catalogID: ExperienceID?
    private let name: String
    private let factory: Factory
    private let level: (P.Core) -> String

    /// A kit for the experience `id` (nil only when the game's id text were malformed) named `name` in the
    /// "<name>.id is nil" failure, with `levelID` reading the open level of a core, `record` receiving issues and
    /// `make` the game's factory; `actionGap` steps run before each action the kit sends (clamped to 0 … 1,000).
    /// Cost: O(1).
    public init(id: ExperienceID?, name: String, seed: UInt64 = 0, edge: Int = 96, liveEdge: Double = 128,
                frameAttempts: Int = 8, actionGap: Int = 0, levelID: @escaping (P.Core) -> String,
                record: @escaping (String) -> Void, make: @escaping Factory) {
        self.catalogID = id
        self.name = name
        self.seed = seed
        self.edge = edge
        self.liveEdge = liveEdge
        self.frameAttempts = frameAttempts
        self.actionGap = min(max(actionGap, 0), 1_000)
        self.level = levelID
        self.record = record
        self.factory = make
    }

    // MARK: Shells

    /// The catalog id; throws "<name>.id is nil" without one. Cost: O(1).
    public func id() throws -> ExperienceID {
        guard let catalogID else { throw ExperienceShellKitFailure("\(name).id is nil") }
        return catalogID
    }

    /// A shell in the state registered, from the game's factory. Cost: the factory's.
    public func make(reduceMotion: Bool = false, reduceFlashing: Bool = false) throws -> Shell {
        factory(try id(), reduceMotion, reduceFlashing)
    }

    /// A shell prepared with ``seed`` and activated. Cost: the core's preparation.
    public func open(reduceMotion: Bool = false) async throws -> Shell {
        let shell: Shell = try make(reduceMotion: reduceMotion)
        try await shell.prepare(seed: seed)
        try shell.activate()
        return shell
    }

    /// The shell's core; throws "the shell has no core" without one. Cost: one copy of the core.
    public func core(_ shell: Shell) throws -> P.Core {
        guard let core: P.Core = shell.engine.core else { throw ExperienceShellKitFailure("the shell has no core") }
        return core
    }

    /// The id of the shell's open level (the `levelID` closure on its core). Cost: one copy of the core.
    public func levelID(_ shell: Shell) throws -> String {
        level(try core(shell))
    }

    /// The engine digest of `shell` (hex). Cost: one digest of the core.
    public func digest(_ shell: Shell) throws -> String {
        try shell.engine.digest().hex
    }

    /// The digest of a bare engine (``seed``, active) after `controls`; a control that is not accepted records
    /// "bare <control> <values>: <code>". Cost: one preparation, the actions and one digest.
    public func bareDigest(_ controls: [Control]) async throws -> String {
        var engine: Bare = Bare(id: try id())
        try await engine.prepare(seed: seed)
        try engine.activate()
        for item in controls {
            if actionGap > 0 { try engine.run(steps: actionGap) }
            let result: ActionResult = engine.handle(control: item.control, values: item.values)
            if result != .accepted { record("bare \(item.control) \(item.values): \(result.code)") }
        }
        return try engine.digest().hex
    }

    /// Sends `controls` through the shell; a control that is not accepted records "<label>: <control> <values>
    /// gave <code>". Cost: the actions.
    public func send(_ shell: Shell, _ controls: [Control], label: String) {
        for item in controls {
            step(shell)
            let result: ActionResult = shell.handle(control: item.control, values: item.values)
            if result != .accepted { record("\(label): \(item.control) \(item.values) gave \(result.code)") }
        }
    }

    /// Runs ``actionGap`` engine steps on `shell` (`ExperienceShell.run(steps:)`, no new port revision); nothing when
    /// the gap is 0 or the shell is not active. Call it before an action sent past the kit (the port, a panel
    /// button). Cost: the steps.
    public func step(_ shell: Shell) {
        guard actionGap > 0, shell.state == .active else { return }
        try? shell.run(steps: actionGap)
    }

    /// The `ExperienceError` that `body` throws; nil when it throws nothing or something else. Cost: `body`'s.
    public func refusal(_ body: () throws -> Void) -> ExperienceError? {
        do {
            try body()
            return nil
        } catch {
            return error as? ExperienceError
        }
    }

    // MARK: Hosts and frames

    /// A render host of the shell's scene with no window surface: frames are drawn with `renderOffscreen`.
    /// Cost: one GL context.
    public func offscreenHost(_ shell: Shell) throws -> RenderHost {
        try RenderHost(scene: shell.scene)
    }

    /// A render host of `scene` laid out off screen at `width` × `height` points (``liveEdge`` when nil; the
    /// pattern of RenderHostTests). Cost: one GL context and one window surface.
    public func laidOutHost(_ scene: any RenderScene, width: Double? = nil,
                            height: Double? = nil) throws -> RenderHost {
        let host: RenderHost = try RenderHost(scene: scene)
        host.view.frame = CGRect(x: 0, y: 0, width: width ?? liveEdge, height: height ?? liveEdge)
        host.view.layoutIfNeeded()
        return host
    }

    /// Draws one live frame (up to ``frameAttempts`` tries); whether a frame was drawn. Cost: at most
    /// ``frameAttempts`` frames.
    public func drawLive(_ host: RenderHost) -> Bool {
        for _ in 0..<frameAttempts where host.renderOneFrame(present: false) { return true }
        return false
    }

    /// The live window surface, rows bottom-up, with its size. Cost: one read-back.
    public func livePixels(_ host: RenderHost) -> LivePixels {
        (host.readPixels(), host.pixelSize.width, host.pixelSize.height)
    }

    /// An off-screen frame at `width` × `height` pixels (``edge`` when nil), frame time 0. Cost: one frame and one
    /// read-back.
    public func still(_ host: RenderHost, width: Int? = nil, height: Int? = nil) throws -> StillImage {
        try host.renderOffscreen(width: width ?? edge, height: height ?? edge, time: 0)
    }

    /// Whether `image` shows something (`FrameChecks.isNonBlank`; the row order does not matter). Cost: O(pixels).
    public func nonBlank(_ image: StillImage) -> Bool {
        FrameChecks.isNonBlank(image.rgba, width: image.width, height: image.height)
    }

    /// The probes whose drawn class differs from the declared one, as "name: declared X, drawn Y". Cost: O(probes).
    public func probeMismatches(_ probes: [FrameProbe], rgba: [UInt8], width: Int, height: Int) -> [String] {
        var out: [String] = []
        for probe in probes {
            let found: String = FrameChecks.probe(probe, rgba: rgba, width: width, height: height)?.rawValue ?? "none"
            if found != probe.expected { out.append("\(probe.name): declared \(probe.expected), drawn \(found)") }
        }
        return out
    }

    /// The probes as name → declared class. Cost: O(probes).
    public func probeClasses(_ probes: [FrameProbe]) -> [String: String] {
        var out: [String: String] = [:]
        for probe in probes { out[probe.name] = probe.expected }
        return out
    }

    /// Leaves the experience: begin, destroy the host, finish; then records "<label>: …" for a state other than
    /// inactive, a presenter still set up, live or leaked GL objects, or non-zero diagnostics. Cost: one teardown.
    public func close(_ shell: Shell, _ host: RenderHost, label: String) throws {
        try shell.beginDeactivation()
        host.destroy()
        try shell.finishDeactivation()
        if shell.state != .inactive { record("\(label): state \(shell.state)") }
        if shell.isSetUp { record("\(label): the presenter is still set up") }
        let live: Int = host.resources.stats.liveTotal
        let leaked: Int = host.resources.stats.leaked
        if live != 0 { record("\(label): \(live) live GL objects") }
        if leaked != 0 { record("\(label): \(leaked) leaked GL objects") }
        let zero: GPUResourceCounts = GPUResourceCounts(objects: 0, bytes: 0, leaked: 0)
        if shell.diagnostics.gpu != zero {
            record("\(label): diagnostics \(String(describing: shell.diagnostics.gpu))")
        }
    }

    /// Records `text` unless `condition` holds (the games' `#expect(condition, text)`). Cost: O(1) plus `text`.
    public func expect(_ condition: Bool, _ text: @autoclosure () -> String) {
        if !condition { record(text()) }
    }
}
#endif
