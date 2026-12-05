// ColorAlchemySpiresMemoryTests — feature R03-G05-09 T-R03G0509-023 (agent F) (US4; clarification 5; research D8;
// after HarmonicArchipelagoMemoryTests, on the shared lift M5). Opening and closing never grows the game (iOS
// simulator only). 12 cycles through the shared `PuzzleMemoryCycles.run` of VisualCoreRendering inside the shared
// `FootprintCycles.recordRun` frame of VisualCoreTestSupport; each opens a core
// (`ColorAlchemySpiresExperienceCore.prepare(seed: 0)`, cas-001 fresh, quality tier 0) and draws its play twice,
// once with each drawing (`ColorAlchemySpiresLitDrawing` at `SpireLookTable.standard` tier 0, the play's stacks,
// beat 0 with the framing camera of the drawn snapshot, then `ColorAlchemySpiresGeometryDrawing` of the tick-0
// snapshot compiled at the core's tier), each on a host of its own and made only after the previous drawing's cycle,
// so a memory warning never releases one drawing's objects while the other's context is current. For each drawing
// (`RenderMemoryCycle.run`, label "cycle <n> lit" / "cycle <n> geometry"): 3 frames, `gpuParts` > 0;
// `UIApplication.didReceiveMemoryWarningNotification` posted, `gpuParts` == 0; 1 frame, `gpuParts` > 0 (rebuilt);
// close (host destroyed), `gpuParts` == 0 and no leaked GPU object; each failed check is recorded right after the
// drawing's cycle (`.recordEach`), then the drawing's own reasons are checked (lit: `sceneReason`, `fallbackReason`,
// `codeReason` nil; geometry: `failureReason` nil). The process footprint (`ProcessMemory.footprint()`) is read after
// each cycle and printed as `PROBE memory cycle=<n> footprint=<bytes>`; an unavailable reading stops the cycles and
// fails with a named reason (`.recordAndReturn`). Cycles 2 … 12 stay within 16 MB of cycle 1 only when
// `COLOR_ALCHEMY_SPIRES_MEMORY_ISOLATED` (`FootprintCycles.isolatedKey(game: "color-alchemy-spires")`) is "1" (the
// footprint is process-wide, so other suites in the same process move it;
// `scripts/color_alchemy_spires_regression.py --only memory` runs this suite alone with the switch). Small
// 128 × 128 frames keep the run short. No sleep, no clock, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import ColorAlchemySpiresCore
import Foundation
import Testing
import UIKit
import VisualCoreRendering
import VisualCoreTestSupport
@testable import ColorAlchemySpiresExperience
@testable import ColorAlchemySpiresScene

@Suite(.serialized) @MainActor struct ColorAlchemySpiresMemoryTests {
    /// The game's name in the memory lines and its regression script.
    static let name: String = "color-alchemy-spires"
    /// The environment switch that applies the bound (the suite runs alone).
    static let isolatedKey: String = FootprintCycles.isolatedKey(game: name)
    /// The seed of every core (the curriculum is shipped; the seed only names the session).
    static let seed: UInt64 = 0
    /// The level every fresh core opens.
    static let firstID: String = "cas-001"

    /// The cycles' frame: the shared footprint frame with the game's isolated switch, Helix's and Archipelago's
    /// early stop (the run messages alone after an unreadable footprint) and the process footprint.
    static func frame(_ plan: PuzzleMemoryCycles.Plan,
                      _ body: (Int) async throws -> [String]) async throws -> [String] {
        let run: (messages: [String], readings: [Int]) = try await FootprintCycles.recordRun(
            cycles: plan.cycles, bound: plan.bound, isolatedKey: FootprintCycles.isolatedKey(game: plan.name),
            name: plan.name, earlyStop: .recordAndReturn, footprint: { ProcessMemory.footprint() }, body: body)
        return run.messages
    }

    /// A fresh core at `tier`, checked to open cas-001 there.
    static func prepare(cycle: Int, tier: Int) async throws -> ColorAlchemySpiresExperienceCore {
        var core: ColorAlchemySpiresExperienceCore = try await ColorAlchemySpiresExperienceCore.prepare(seed: seed)
        core.setQualityTier(tier)
        #expect(core.levelID == firstID, "cycle \(cycle): opened \(core.levelID)")
        #expect(core.qualityTier == tier, "cycle \(cycle): tier \(core.qualityTier)")
        return core
    }

    /// The lit drawing of the core's play (look tier = the core's tier, beat 0, framing camera, no highlight,
    /// clues off), checked after its cycle for every fallback reason it exposes.
    static func lit(_ core: ColorAlchemySpiresExperienceCore, cycle: Int) throws -> PuzzleMemoryDrawing {
        let look: SpireLook = try SpireLookTable.standard.look(tier: core.qualityTier)
        let play: ColorAlchemySpiresPlay = core.play
        let drawing: ColorAlchemySpiresLitDrawing = ColorAlchemySpiresLitDrawing(
            level: play.level, stacks: play.state.stacks, look: look, reduceFlashing: false)
        drawing.camera = nil
        drawing.setBeat(0)
        #expect(drawing.sceneReason == nil, "cycle \(cycle) lit: \(drawing.sceneReason ?? "")")
        return PuzzleMemoryDrawing(label: "lit", scene: drawing, gpuParts: { drawing.gpuParts }, check: {
            #expect(drawing.sceneReason == nil, "cycle \(cycle) lit: \(drawing.sceneReason ?? "")")
            #expect(drawing.fallbackReason == nil, "cycle \(cycle) lit: \(drawing.fallbackReason ?? "")")
            #expect(drawing.codeReason == nil, "cycle \(cycle) lit: \(drawing.codeReason ?? "")")
        })
    }

    /// The geometry drawing of the core's play at tick 0 (snapshot compiled at the core's tier), checked after its
    /// cycle for its failure reason.
    static func geometry(_ core: ColorAlchemySpiresExperienceCore, cycle: Int) throws -> PuzzleMemoryDrawing {
        let play: ColorAlchemySpiresPlay = core.play
        let snapshot: SpireSceneSnapshot = try ColorAlchemySpiresSceneCompiler.compile(
            play.level, stacks: play.state.stacks, tier: core.qualityTier)
        let drawing: ColorAlchemySpiresGeometryDrawing = ColorAlchemySpiresGeometryDrawing(snapshot: snapshot)
        return PuzzleMemoryDrawing(label: "geometry", scene: drawing, gpuParts: { drawing.gpuParts }, check: {
            #expect(drawing.failureReason == nil, "cycle \(cycle) geometry: \(drawing.failureReason ?? "")")
        })
    }

    // MARK: - T-R03G0509-023 (US4)

    @Test func twelveCyclesReleaseTheDrawingsAndKeepTheFootprintBounded() async throws {
        #expect(Self.isolatedKey == "COLOR_ALCHEMY_SPIRES_MEMORY_ISOLATED", "isolated key \(Self.isolatedKey)")
        let messages: [String] = try await PuzzleMemoryCycles.run(
            name: Self.name,
            messages: .recordEach({ (failures: [String]) in
                for failure in failures {
                    Issue.record(Comment(rawValue: failure))
                }
            }),
            prepare: { (cycle: Int, tier: Int) async throws -> ColorAlchemySpiresExperienceCore in
                try await Self.prepare(cycle: cycle, tier: tier)
            },
            drawings: [
                { (core: ColorAlchemySpiresExperienceCore, cycle: Int) throws -> PuzzleMemoryDrawing in
                    try Self.lit(core, cycle: cycle)
                },
                { (core: ColorAlchemySpiresExperienceCore, cycle: Int) throws -> PuzzleMemoryDrawing in
                    try Self.geometry(core, cycle: cycle)
                },
            ],
            frame: { (plan: PuzzleMemoryCycles.Plan, body: (Int) async throws -> [String]) async throws -> [String] in
                try await Self.frame(plan, body)
            })
        // The shared frame logs the summary and, when not isolated, the not-isolated line; it returns the
        // unreadable-footprint note after an early stop and, when isolated, the drift notes.
        for message in messages {
            Issue.record(Comment(rawValue: message))
        }
    }
}
#endif
