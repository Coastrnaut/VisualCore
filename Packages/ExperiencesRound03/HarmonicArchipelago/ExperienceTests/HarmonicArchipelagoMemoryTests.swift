// HarmonicArchipelagoMemoryTests — feature R03-G04-09 T-R03G0409-023 (agent L) (US4; clarification 5; after
// HarmonicHelixMemoryTests). Opening and closing never grows the game (iOS simulator only). 12 cycles through the
// shared `FootprintCycles.recordRun` frame of VisualCoreTestSupport; each opens a core
// (`HarmonicArchipelagoExperienceCore.prepare(seed: 0)`, ha-001 fresh, quality tier 0) and draws its play twice, once
// with each drawing (`HarmonicArchipelagoLitDrawing` at `ArchipelagoLookTable.standard` tier 0, its stored setting and
// beat 0 with the framing camera of the drawn snapshot, then `HarmonicArchipelagoGeometryDrawing` of the tick-0
// snapshot), each on a host of its own through the shared `RenderMemoryCycle.run` of VisualCoreRendering, so a memory
// warning never releases one drawing's objects while the other's context is current. For each drawing: 3 frames,
// `gpuParts` > 0; `UIApplication.didReceiveMemoryWarningNotification` posted, `gpuParts` == 0; 1 frame, `gpuParts` > 0
// (rebuilt); close (host destroyed), `gpuParts` == 0 and no leaked GPU object. The process footprint
// (`ProcessMemory.footprint()`) is read after each cycle and printed as `PROBE memory cycle=<n> footprint=<bytes>`; an
// unavailable reading fails with a named reason. Cycles 2 … 12 stay within 16 MB of cycle 1 only when
// `HARMONIC_ARCHIPELAGO_MEMORY_ISOLATED` is "1" (the footprint is process-wide, so other suites in the same process
// move it; `scripts/harmonic_archipelago_regression.py --only memory` runs this suite alone with the switch). Small
// 128 × 128 frames keep the run short. No sleep, no clock, no wall-clock assertion. Explicit types, plain loops.
//
// R03-G05-09 T-R03G0509-007 (agent J): on the shared lift M5. The cycles run through `PuzzleMemoryCycles.run` of
// VisualCoreRendering (its constants: 12 cycles, 16 MB, tier 0, 3 frames before the warning, 128 × 128; its labels
// "cycle <n> lit" / "cycle <n> geometry"; each drawing made after the previous one's cycle, its messages recorded
// right after its cycle with `.recordEach`, then its checks) inside the same `FootprintCycles.recordRun` frame
// (`.recordAndReturn`), and the isolated switch is `FootprintCycles.isolatedKey(game:)`; the local constants and the
// `cycle(_:gpuParts:label:)` wrapper are gone. Every PROBE line, label, issue text and their order are unchanged.
#if os(iOS)
import Foundation
import HarmonicArchipelagoCore
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import HarmonicArchipelagoExperience
@testable import HarmonicArchipelagoScene

@Suite(.serialized) @MainActor struct HarmonicArchipelagoMemoryTests {
    /// The game's name in the summary lines.
    static let name: String = "harmonic-archipelago"
    /// The environment switch that applies the bound (the suite runs alone): "HARMONIC_ARCHIPELAGO_MEMORY_ISOLATED".
    static let isolatedKey: String = FootprintCycles.isolatedKey(game: name)
    /// The seed of every core (the game is seed-independent).
    static let seed: UInt64 = 0

    /// The cycles' frame: the shared footprint frame with the game's isolated switch, the early stop that returns
    /// the run messages alone after an unreadable footprint, and the process footprint.
    static func frame(_ plan: PuzzleMemoryCycles.Plan,
                      _ body: (Int) async throws -> [String]) async throws -> [String] {
        let run: (messages: [String], readings: [Int]) = try await FootprintCycles.recordRun(
            cycles: plan.cycles, bound: plan.bound, isolatedKey: FootprintCycles.isolatedKey(game: plan.name),
            name: plan.name, earlyStop: .recordAndReturn, footprint: { ProcessMemory.footprint() }, body: body)
        return run.messages
    }

    /// A fresh core at `tier`, checked to open ha-001 there.
    static func prepare(cycle: Int, tier: Int) async throws -> HarmonicArchipelagoExperienceCore {
        var core: HarmonicArchipelagoExperienceCore = try await HarmonicArchipelagoExperienceCore.prepare(seed: seed)
        core.setQualityTier(tier)
        #expect(core.levelID == "ha-001", "cycle \(cycle): opened \(core.levelID)")
        #expect(core.qualityTier == tier, "cycle \(cycle): tier \(core.qualityTier)")
        return core
    }

    /// The lit drawing of the core's play at `look` (its stored setting), checked before its cycle for its scene
    /// reason and after it for its fallback reason.
    static func lit(_ core: HarmonicArchipelagoExperienceCore, cycle: Int,
                    look: ArchipelagoLook) -> PuzzleMemoryDrawing {
        let lit: HarmonicArchipelagoLitDrawing = HarmonicArchipelagoLitDrawing(level: core.play.level,
                                                                               settings: core.play.settings,
                                                                               look: look)
        #expect(lit.sceneReason == nil, "cycle \(cycle) lit: \(lit.sceneReason ?? "")")
        return PuzzleMemoryDrawing(label: "lit", scene: lit, gpuParts: { lit.gpuParts }, check: {
            #expect(lit.fallbackReason == nil, "cycle \(cycle) lit: \(lit.fallbackReason ?? "")")
        })
    }

    /// The geometry drawing of the core's play at tick 0 (snapshot compiled at the core's tier), checked after its
    /// cycle for its failure reason.
    static func geometry(_ core: HarmonicArchipelagoExperienceCore, cycle: Int) throws -> PuzzleMemoryDrawing {
        let snapshot: ArchipelagoSceneSnapshot = try HarmonicArchipelagoSceneCompiler.compile(
            core.play.level, settings: core.play.settings, tick: 0, tier: core.qualityTier)
        let geometry: HarmonicArchipelagoGeometryDrawing = HarmonicArchipelagoGeometryDrawing(snapshot: snapshot)
        return PuzzleMemoryDrawing(label: "geometry", scene: geometry, gpuParts: { geometry.gpuParts }, check: {
            #expect(geometry.failureReason == nil, "cycle \(cycle) geometry: \(geometry.failureReason ?? "")")
        })
    }

    // MARK: - T-R03G0409-023 (US4)

    @Test func twelveCyclesReleaseTheDrawingsAndKeepTheFootprintBounded() async throws {
        let look: ArchipelagoLook = try ArchipelagoLookTable.standard.look(tier: PuzzleMemoryCycles.tier)
        let messages: [String] = try await PuzzleMemoryCycles.run(
            name: Self.name,
            messages: .recordEach({ (failures: [String]) in
                for failure in failures {
                    Issue.record(Comment(rawValue: failure))
                }
            }),
            prepare: { (cycle: Int, tier: Int) async throws -> HarmonicArchipelagoExperienceCore in
                try await Self.prepare(cycle: cycle, tier: tier)
            },
            drawings: [
                { (core: HarmonicArchipelagoExperienceCore, cycle: Int) throws -> PuzzleMemoryDrawing in
                    Self.lit(core, cycle: cycle, look: look)
                },
                { (core: HarmonicArchipelagoExperienceCore, cycle: Int) throws -> PuzzleMemoryDrawing in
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
