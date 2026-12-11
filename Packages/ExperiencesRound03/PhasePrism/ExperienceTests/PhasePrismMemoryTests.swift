// PhasePrismMemoryTests — feature R03-G08-09 T-R03G0809-028 (agent G) (US4; research D8; clarification 5; after
// BesselFountainMemoryTests of R03-G07-09, on the shared lift N1 of R03-G06-09). Opening and closing never grows the
// game (iOS simulator only). 12 cycles through the shared `PuzzleMemoryCycles.run` of VisualCoreRendering inside the
// shared `FootprintCycles.recordMessages` frame of VisualCoreTestSupport; each opens a core
// (`PhasePrismExperienceCore.prepare(seed: 0)`, pp-001 fresh, quality tier 0) and draws its play twice, once with each
// drawing (`PhasePrismLitDrawing` of the play's level at its setting with `PrismLookTable.standard`'s look of the
// core's tier and `PrismPalette(name:)` of pp-001's curriculum entry (the level and the core carry no palette), beat 0
// with the framing camera of the drawn snapshot, `drawing.look.tier == core.qualityTier`; then
// `PhasePrismGeometryDrawing` of the snapshot `PhasePrismSceneCompiler.compile` makes at the core's tier), each on a
// host of its own and made only after the previous drawing's cycle, so a memory warning never releases one drawing's
// objects while the other's context is current. For each drawing (`RenderMemoryCycle.run`, label "cycle <n> lit" /
// "cycle <n> geometry"): 3 frames, `gpuParts` > 0; `UIApplication.didReceiveMemoryWarningNotification` posted,
// `gpuParts` == 0; 1 frame, `gpuParts` > 0 (rebuilt); close (host destroyed), `gpuParts` == 0 and no leaked GPU object;
// each failed check is recorded right after the drawing's cycle (`.recordEach`), then the drawing's own reasons are
// checked (lit: `sceneReason`, `fallbackReason`, `codeReason` nil; geometry: `failureReason` nil). The process
// footprint (`ProcessMemory.footprint()`) is read after each cycle and printed as
// `PROBE memory cycle=<n> footprint=<bytes>`; an unavailable reading stops the cycles and fails with a named reason
// (the frame's default `.recordAndReturn`). Cycles 2 … 12 stay within 16 MB (16 × 1,048,576 bytes) of cycle 1 only
// when `PHASE_PRISM_MEMORY_ISOLATED` (`FootprintCycles.isolatedKey(game: "phase-prism")`) is "1" (the footprint is
// process-wide, so other suites in the same process move it; `scripts/phase_prism_regression.py --only memory` runs
// this suite alone with the switch). Small 128 × 128 frames keep the run short. No sleep, no clock, no wall-clock
// assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import PhasePrismCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreRendering
import VisualCoreTestSupport
@testable import PhasePrismExperience
@testable import PhasePrismScene

@Suite(.serialized) @MainActor struct PhasePrismMemoryTests {
    /// The game's name in the memory lines and its regression script.
    static let name: String = "phase-prism"
    /// The environment switch that applies the bound (the suite runs alone).
    static let isolatedKey: String = FootprintCycles.isolatedKey(game: name)
    /// The seed of every core (the curriculum is shipped; the seed only names the session).
    static let seed: UInt64 = 0
    /// The level every fresh core opens.
    static let firstID: String = "pp-001"

    /// The cycles' frame: the shared memory frame (lift N1 of R03-G06-09) over the plan's name, cycles and bound,
    /// with the process footprint; the run's messages alone after an unreadable footprint (`.recordAndReturn`).
    static func frame(_ plan: PuzzleMemoryCycles.Plan,
                      _ body: (Int) async throws -> [String]) async throws -> [String] {
        try await FootprintCycles.recordMessages(name: plan.name, cycles: plan.cycles, bound: plan.bound,
                                                 footprint: { ProcessMemory.footprint() }, body: body)
    }

    /// The palette of pp-001: `PrismPalette(name:)` of its curriculum entry's palette name (the level and the core
    /// carry no palette). A missing entry is recorded and quartz is used.
    static func firstPalette() throws -> PrismPalette {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        for entry in curriculum.entries where entry.level.id == firstID {
            return PrismPalette(name: entry.palette)
        }
        Issue.record("no curriculum entry \(firstID)")
        return .quartz
    }

    /// A fresh core at `tier`, checked to open pp-001 there.
    static func prepare(cycle: Int, tier: Int) async throws -> PhasePrismExperienceCore {
        var core: PhasePrismExperienceCore = try await PhasePrismExperienceCore.prepare(seed: seed)
        core.setQualityTier(tier)
        #expect(core.levelID == firstID, "cycle \(cycle): opened \(core.levelID)")
        #expect(core.qualityTier == tier, "cycle \(cycle): tier \(core.qualityTier)")
        return core
    }

    /// The lit drawing of the core's play (look of the core's tier, the play's setting, pp-001's palette, beat 0,
    /// framing camera, Reduce Flashing off), checked after its cycle for every fallback reason it exposes.
    static func lit(_ core: PhasePrismExperienceCore, cycle: Int, palette: PrismPalette) throws -> PuzzleMemoryDrawing {
        let look: PrismLook = try PrismLookTable.standard.look(tier: core.qualityTier)
        let play: PhasePrismPlay = core.play
        let drawing: PhasePrismLitDrawing = try PhasePrismLitDrawing(
            level: play.level, setting: play.state.setting, look: look, palette: palette, reduceFlashing: false)
        drawing.camera = nil
        drawing.setBeat(0)
        #expect(drawing.look.tier == core.qualityTier, "cycle \(cycle) lit: tier \(drawing.look.tier)")
        #expect(drawing.sceneReason == nil, "cycle \(cycle) lit: \(drawing.sceneReason ?? "")")
        return PuzzleMemoryDrawing(label: "lit", scene: drawing, gpuParts: { drawing.gpuParts }, check: {
            #expect(drawing.sceneReason == nil, "cycle \(cycle) lit: \(drawing.sceneReason ?? "")")
            #expect(drawing.fallbackReason == nil, "cycle \(cycle) lit: \(drawing.fallbackReason ?? "")")
            #expect(drawing.codeReason == nil, "cycle \(cycle) lit: \(drawing.codeReason ?? "")")
        })
    }

    /// The geometry drawing of the core's play (snapshot of its setting compiled at the core's tier), checked after
    /// its cycle for its failure reason.
    static func geometry(_ core: PhasePrismExperienceCore, cycle: Int) throws -> PuzzleMemoryDrawing {
        let play: PhasePrismPlay = core.play
        let snapshot: PrismSceneSnapshot = try PhasePrismSceneCompiler.compile(
            play.level, setting: play.state.setting, tier: core.qualityTier)
        let drawing: PhasePrismGeometryDrawing = PhasePrismGeometryDrawing(snapshot: snapshot)
        return PuzzleMemoryDrawing(label: "geometry", scene: drawing, gpuParts: { drawing.gpuParts }, check: {
            #expect(drawing.failureReason == nil, "cycle \(cycle) geometry: \(drawing.failureReason ?? "")")
        })
    }

    // MARK: - T-R03G0809-028 (US4)

    /// 12 cycles of both drawings: every warning and close leaves no GPU part and no leak; isolated, the footprint
    /// of cycles 2 … 12 stays within the bound of cycle 1.
    @Test func twelveCyclesReleaseTheDrawingsAndKeepTheFootprintBounded() async throws {
        #expect(Self.isolatedKey == "PHASE_PRISM_MEMORY_ISOLATED", "isolated key \(Self.isolatedKey)")
        let palette: PrismPalette = try Self.firstPalette()
        let messages: [String] = try await PuzzleMemoryCycles.run(
            name: Self.name,
            messages: .recordEach({ (failures: [String]) in
                for failure in failures {
                    Issue.record(Comment(rawValue: failure))
                }
            }),
            prepare: { (cycle: Int, tier: Int) async throws -> PhasePrismExperienceCore in
                try await Self.prepare(cycle: cycle, tier: tier)
            },
            drawings: [
                { (core: PhasePrismExperienceCore, cycle: Int) throws -> PuzzleMemoryDrawing in
                    try Self.lit(core, cycle: cycle, palette: palette)
                },
                { (core: PhasePrismExperienceCore, cycle: Int) throws -> PuzzleMemoryDrawing in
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
