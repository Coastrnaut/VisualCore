// PuzzleMemoryCycles — feature R03-G05-09 (research D9, lift M5). The memory-test body that Harmonic Helix
// (R03-G01-09), Ripple Clockwork (R03-G02-09), Prism Symphony (R03-G03-09) and Harmonic Archipelago (R03-G04-09) each
// carried in `<Game>MemoryTests`: the constants (12 cycles, the 16 MB bound, tier 0, 3 frames before the warning,
// 128 × 128 frames), the per-drawing `cycle(_:gpuParts:label:)` wrapper around `RenderMemoryCycle.run` with the
// label "cycle <n> <drawing>", and the order open (prepare at the tier), then per drawing make, cycle, check.
// VisualCoreRendering is a shipped library and must not depend on VisualCoreTestSupport (rule R5), so the frame
// around the cycles (`FootprintCycles.recordRun`: the footprint read, the PROBE lines, the isolated switch from
// `FootprintCycles.isolatedKey(game:)`, the summary and drift notes) is the caller's `frame` closure, and recording
// an issue is the caller's `record` closure (this module does not import Testing). No clock, no random source, no
// sleep.
import Foundation

/// One drawing of a puzzle game's memory cycle: the scene a host of its own draws, how its live GPU parts are read,
/// and the game's checks that run after its cycle (R03-G05-09 M5).
@MainActor
public struct PuzzleMemoryDrawing {
    /// The drawing's name in the cycle label "cycle <n> <label>" (for example "lit" or "geometry").
    public let label: String
    /// The scene drawn on a host of its own; it must release its GPU parts on the memory warning and in `teardown`.
    public let scene: RenderScene
    /// Reads the scene's live GPU parts (called once per check of `RenderMemoryCycle.run`).
    public let gpuParts: () -> Int
    /// The game's checks after the cycle (for example `#expect(drawing.fallbackReason == nil, …)`); not called when
    /// the cycle throws.
    public let check: () -> Void

    /// A drawing named `label` over `scene`, its parts read by `gpuParts`, checked afterwards by `check`.
    public init(label: String, scene: RenderScene, gpuParts: @escaping () -> Int, check: @escaping () -> Void = {}) {
        self.label = label
        self.scene = scene
        self.gpuParts = gpuParts
        self.check = check
    }
}

/// The open-draw-warn-close cycles of a puzzle game's memory regression (R03-G05-09 M5), shared by the round-three
/// games so their memory suites keep the same constants, labels and step order.
@MainActor
public enum PuzzleMemoryCycles {
    /// The number of open-draw-warn-close cycles: 12.
    public static let cycles: Int = 12
    /// The footprint bound of clarification 5: 16 MB (16 × 1,048,576 bytes), applied only when isolated.
    public static let bound: Int = 16 * 1_048_576
    /// The quality tier every cycle opens at and draws with: 0.
    public static let tier: Int = 0
    /// The frames drawn before the memory warning: 3.
    public static let framesBeforeWarning: Int = 3
    /// The frame edge in pixels: 128 (small frames keep the run short).
    public static let size: Int = 128

    /// What the frame needs to run the cycles: the game's name ("harmonic-helix") and the shared constants.
    public struct Plan: Sendable, Equatable {
        /// The game's name in the memory lines and its regression script ("<name> memory: …").
        public let name: String
        /// The number of cycles (`PuzzleMemoryCycles.cycles`).
        public let cycles: Int
        /// The footprint bound in bytes (`PuzzleMemoryCycles.bound`).
        public let bound: Int

        /// A plan for `name` with `cycles` cycles and a bound of `bound` bytes.
        public init(name: String, cycles: Int, bound: Int) {
            self.name = name
            self.cycles = cycles
            self.bound = bound
        }
    }

    /// Where each drawing's failed-check messages go.
    public enum Messages {
        /// Right after each drawing's cycle, before its `check`, the messages are passed to the closure (which
        /// records each as an issue) and the cycle body returns none: Helix, Ripple and Archipelago.
        case recordEach(([String]) -> Void)
        /// The cycle body returns its drawings' messages in drawing order, for the frame to keep: Prism (with
        /// `FootprintCycles.EarlyStop.summarize`).
        case returnToFrame
    }

    /// The frame around the cycles: runs `body(cycle)` for cycles 1 … `plan.cycles` and returns the messages the
    /// caller records. A game passes `FootprintCycles.recordRun(…).messages` with its early-stop choice, the
    /// isolated key `FootprintCycles.isolatedKey(game: plan.name)` and `ProcessMemory.footprint()`.
    public typealias Frame = @MainActor (_ plan: Plan, _ body: (Int) async throws -> [String]) async throws -> [String]

    /// Runs the memory cycles of the game `name` through `frame`.
    ///
    /// Each cycle `n` (as `frame` calls the body): `prepare(n, tier)` opens a fresh core at `tier` (the game sets
    /// the tier and checks the opened level there); then, for each factory of `drawings` in order, the drawing is
    /// made from the prepared value, run once by `RenderMemoryCycle.run` (3 frames, the memory warning, 1 frame,
    /// close, at 128 × 128, label "cycle <n> <drawing.label>"), its messages delivered as `messages` says, then
    /// `check()` runs. Drawings are made lazily, one after the other's cycle, as the games make them, so a memory
    /// warning never releases one drawing's objects while another's context is current.
    ///
    /// Returns what `frame` returns (the messages the caller records). Rethrows the first error of `prepare`, a
    /// factory, `RenderMemoryCycle.run` or `frame`. Cost: `cycles × drawings.count` host cycles of 4 offscreen
    /// frames each, main thread. Deterministic for deterministic drawings.
    public static func run<Prepared>(name: String, messages: Messages,
                                     prepare: @MainActor (_ cycle: Int, _ tier: Int) async throws -> Prepared,
                                     drawings: [@MainActor (_ prepared: Prepared, _ cycle: Int) throws
                                         -> PuzzleMemoryDrawing],
                                     frame: Frame) async throws -> [String] {
        let plan: Plan = Plan(name: name, cycles: cycles, bound: bound)
        // `frame` runs its body only during the call, so `prepare` never outlives it.
        return try await withoutActuallyEscaping(prepare) { prepare in
            try await frame(plan) { (cycle: Int) async throws -> [String] in
                let prepared: Prepared = try await prepare(cycle, tier)
                var returned: [String] = []
                for make in drawings {
                    let drawing: PuzzleMemoryDrawing = try make(prepared, cycle)
                    let failures: [String] = try RenderMemoryCycle.run(
                        scene: drawing.scene, gpuParts: drawing.gpuParts, framesBeforeWarning: framesBeforeWarning,
                        size: size, label: label(cycle: cycle, drawing: drawing.label))
                    switch messages {
                    case .recordEach(let record):
                        record(failures)
                    case .returnToFrame:
                        returned.append(contentsOf: failures)
                    }
                    drawing.check()
                }
                return returned
            }
        }
    }

    /// The label of one drawing's cycle: "cycle <cycle> <drawing>" ("cycle 3 lit"). Cost: O(n).
    public nonisolated static func label(cycle: Int, drawing: String) -> String {
        "cycle \(cycle) \(drawing)"
    }
}
