// PrismSymphonyMemoryTests — feature R03-G03-09 T-R03G0309-021 (agent J) (US4; FR-R03G0309-009; SC-R03G0309-005;
// spec clarification 5; research D8; after RippleClockworkMemoryTests). Opening and closing never grows the game (iOS
// simulator only). 12 cycles through the shared `FootprintCycles.run`; each opens a core
// (`PrismSymphonyExperienceCore.prepare(seed: 0)`, ps-001 fresh, quality tier 0) and draws its play twice through the
// shared `RenderMemoryCycle.run`, once with each drawing (`PrismSymphonyLitDrawing` with
// `PrismLookTable.standard.tier(0)`, the framing camera, beat 0, no highlight and clues off, then
// `PrismSymphonyGeometryDrawing`), each on a host of its own so a memory warning never releases one drawing's objects
// while the other's context is current. For each drawing: 3 frames, `gpuParts` > 0;
// `UIApplication.didReceiveMemoryWarningNotification` posted, `gpuParts` == 0; 1 frame, `gpuParts` > 0 (rebuilt);
// close (host destroyed), `gpuParts` == 0 and no leaked GPU object. Every message the cycles return is recorded as an
// issue. The process footprint (`ProcessMemory.footprint()`) is read after each cycle and printed as
// `PROBE memory cycle=<n> footprint=<bytes>`; an unavailable reading fails with a named reason. Cycles 2 … 12 stay
// within 16 MB of cycle 1 (`FootprintCycles.drifts`) only when `PRISM_SYMPHONY_MEMORY_ISOLATED` is "1" (the footprint
// is process-wide, so other suites in the same process move it; the regression command runs this suite alone with the
// switch); the GPU object checks always apply. Small 128 × 128 frames keep the run short. No sleep, no clock, no
// wall-clock assertion. Explicit types, plain loops.
// R03-G04-09 T-R03G0409-008 (agent E) (research D9, lift L8): the frame around the cycles is the shared
// `FootprintCycles.recordRun` (early stop `.summarize`: the summary line, the readings-count note and the
// not-isolated line as before).
// R03-G05-09 T-R03G0509-008 (agent K) (research D9, lift M5): the cycles are the shared `PuzzleMemoryCycles.run`
// (constants, the "cycle <n> <drawing>" labels and the open, make, cycle, check order) inside the same
// `FootprintCycles.recordRun` frame (`.returnToFrame`, early stop `.summarize`); the isolated switch is
// `FootprintCycles.isolatedKey(game: "prism-symphony")`. The PROBE lines, the memory lines and the recorded messages
// and their order are unchanged.
#if os(iOS)
import Foundation
import PrismSymphonyCore
import PrismSymphonyScene
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import PrismSymphonyExperience

@Suite(.serialized) @MainActor struct PrismSymphonyMemoryTests {
    /// The seed of every core (the game is seed-independent).
    static let seed: UInt64 = 0
    /// The level a fresh core opens.
    static let levelID: String = "ps-001"
    /// The name in the printed memory lines and the regression script.
    static let name: String = "prism-symphony"
    /// The switch that applies the footprint bound when "1" (the suite runs alone):
    /// "PRISM_SYMPHONY_MEMORY_ISOLATED".
    static let isolatedKey: String = FootprintCycles.isolatedKey(game: name)

    /// The cycles' frame: the shared footprint frame with the game's isolated switch, the summarizing early stop
    /// (the summary line, the readings-count note and the not-isolated line) and the process footprint; returns
    /// the messages to record.
    static func frame(_ plan: PuzzleMemoryCycles.Plan,
                      _ body: (Int) async throws -> [String]) async throws -> [String] {
        let run: (messages: [String], readings: [Int]) = try await FootprintCycles.recordRun(
            cycles: plan.cycles, bound: plan.bound, isolatedKey: FootprintCycles.isolatedKey(game: plan.name),
            name: plan.name, earlyStop: .summarize, footprint: { ProcessMemory.footprint() }, body: body)
        return run.messages
    }

    /// A fresh core at `tier`, checked to open ps-001 there; its level, settings and the snapshot compiled at the
    /// core's tier.
    static func prepare(cycle: Int, tier: Int) async throws
        -> (level: PrismSymphonyLevel, settings: PrismSettings, snapshot: PrismSceneSnapshot) {
        var core: PrismSymphonyExperienceCore = try await PrismSymphonyExperienceCore.prepare(seed: seed)
        core.setQualityTier(tier)
        #expect(core.levelID == levelID, "cycle \(cycle): opened \(core.levelID)")
        #expect(core.qualityTier == tier, "cycle \(cycle): tier \(core.qualityTier)")
        let level: PrismSymphonyLevel = core.play.level
        let settings: PrismSettings = core.playState.settings
        let snapshot: PrismSceneSnapshot = try PrismSymphonySceneCompiler.compile(level, settings: settings,
                                                                                  tier: core.qualityTier)
        return (level, settings, snapshot)
    }

    /// The lit drawing of the play (`look`, the framing camera, beat 0, no highlight, clues off), checked after its
    /// cycle for its fallback and colouring reasons.
    static func lit(_ prepared: (level: PrismSymphonyLevel, settings: PrismSettings, snapshot: PrismSceneSnapshot),
                    look: PrismLook, cycle: Int) -> PuzzleMemoryDrawing {
        let lit: PrismSymphonyLitDrawing = PrismSymphonyLitDrawing(snapshot: prepared.snapshot, level: prepared.level,
                                                                   settings: prepared.settings, look: look,
                                                                   reduceFlashing: false)
        lit.camera = PrismSymphonySceneCompiler.camera(prepared.snapshot)
        lit.setBeat(0)
        lit.setHighlight(nil, gain: 0)
        lit.setClues(false, roots: [:])
        return PuzzleMemoryDrawing(label: "lit", scene: lit, gpuParts: { lit.gpuParts }, check: {
            #expect(lit.fallbackReason == nil, "cycle \(cycle) lit: \(lit.fallbackReason ?? "")")
            #expect(lit.coloringReason == nil, "cycle \(cycle) lit: \(lit.coloringReason ?? "")")
        })
    }

    /// The geometry drawing of the snapshot, checked after its cycle for its failure reason.
    static func geometry(_ prepared: (level: PrismSymphonyLevel, settings: PrismSettings,
                                      snapshot: PrismSceneSnapshot),
                         cycle: Int) -> PuzzleMemoryDrawing {
        let geometry: PrismSymphonyGeometryDrawing = PrismSymphonyGeometryDrawing(snapshot: prepared.snapshot)
        return PuzzleMemoryDrawing(label: "geometry", scene: geometry, gpuParts: { geometry.gpuParts }, check: {
            #expect(geometry.failureReason == nil, "cycle \(cycle) geometry: \(geometry.failureReason ?? "")")
        })
    }

    // MARK: - T-R03G0309-021 (US4)

    @Test func twelveCyclesReleaseTheDrawingsAndKeepTheFootprintBounded() async throws {
        let look: PrismLook = try PrismLookTable.standard.tier(PuzzleMemoryCycles.tier)
        typealias Prepared = (level: PrismSymphonyLevel, settings: PrismSettings, snapshot: PrismSceneSnapshot)
        let messages: [String] = try await PuzzleMemoryCycles.run(
            name: Self.name,
            messages: .returnToFrame,
            prepare: { (cycle: Int, tier: Int) async throws -> Prepared in
                try await Self.prepare(cycle: cycle, tier: tier)
            },
            drawings: [
                { (prepared: Prepared, cycle: Int) throws -> PuzzleMemoryDrawing in
                    Self.lit(prepared, look: look, cycle: cycle)
                },
                { (prepared: Prepared, cycle: Int) throws -> PuzzleMemoryDrawing in
                    Self.geometry(prepared, cycle: cycle)
                },
            ],
            frame: { (plan: PuzzleMemoryCycles.Plan, body: (Int) async throws -> [String]) async throws -> [String] in
                try await Self.frame(plan, body)
            })
        // The cycles' messages come back through the frame, after its summary lines, as before.
        for message in messages {
            Issue.record(Comment(rawValue: message))
        }
    }
}
#endif
