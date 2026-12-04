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
    /// The number of open-draw-warn-close cycles.
    static let cycles: Int = 12
    /// The footprint bound of clarification 5: 16 MB.
    static let bound: Int = 16 * 1_048_576
    /// The environment switch that applies the bound (the suite runs alone).
    static let isolatedKey: String = "HARMONIC_ARCHIPELAGO_MEMORY_ISOLATED"
    /// The game's name in the summary lines.
    static let name: String = "harmonic-archipelago"
    /// The seed of every core (the game is seed-independent).
    static let seed: UInt64 = 0
    /// The quality tier of every frame.
    static let tier: Int = 0
    /// The frames before the warning.
    static let framesBeforeWarning: Int = 3
    /// The frame edge in pixels.
    static let size: Int = 128

    /// One drawing's part of a cycle: 3 frames, the memory warning, 1 frame, close. `gpuParts` reads the drawing's
    /// live part renderers. Each failure message of the shared cycle is recorded here (the shared frame returns a
    /// body's messages only when isolated, so the body records its own and returns none, as Helix does).
    static func cycle(_ drawing: RenderScene, gpuParts: () -> Int, label: String) throws {
        let messages: [String] = try RenderMemoryCycle.run(scene: drawing, gpuParts: gpuParts,
                                                           framesBeforeWarning: framesBeforeWarning, size: size,
                                                           label: label)
        for message in messages {
            Issue.record(Comment(rawValue: message))
        }
    }

    // MARK: - T-R03G0409-023 (US4)

    @Test func twelveCyclesReleaseTheDrawingsAndKeepTheFootprintBounded() async throws {
        let look: ArchipelagoLook = try ArchipelagoLookTable.standard.look(tier: Self.tier)
        let run: (messages: [String], readings: [Int]) = try await FootprintCycles.recordRun(
            cycles: Self.cycles, bound: Self.bound, isolatedKey: Self.isolatedKey, name: Self.name,
            footprint: { ProcessMemory.footprint() },
            body: { (cycle: Int) async throws -> [String] in
                var core: HarmonicArchipelagoExperienceCore = try await HarmonicArchipelagoExperienceCore.prepare(
                    seed: Self.seed)
                core.setQualityTier(Self.tier)
                #expect(core.levelID == "ha-001", "cycle \(cycle): opened \(core.levelID)")
                #expect(core.qualityTier == Self.tier, "cycle \(cycle): tier \(core.qualityTier)")
                let level: HarmonicArchipelagoLevel = core.play.level
                let settings: ArchipelagoSettings = core.play.settings

                let lit: HarmonicArchipelagoLitDrawing = HarmonicArchipelagoLitDrawing(level: level, settings: settings,
                                                                                       look: look)
                #expect(lit.sceneReason == nil, "cycle \(cycle) lit: \(lit.sceneReason ?? "")")
                try Self.cycle(lit, gpuParts: { lit.gpuParts }, label: "cycle \(cycle) lit")
                #expect(lit.fallbackReason == nil, "cycle \(cycle) lit: \(lit.fallbackReason ?? "")")

                let snapshot: ArchipelagoSceneSnapshot = try HarmonicArchipelagoSceneCompiler.compile(
                    level, settings: settings, tick: 0, tier: core.qualityTier)
                let geometry: HarmonicArchipelagoGeometryDrawing = HarmonicArchipelagoGeometryDrawing(
                    snapshot: snapshot)
                try Self.cycle(geometry, gpuParts: { geometry.gpuParts }, label: "cycle \(cycle) geometry")
                #expect(geometry.failureReason == nil, "cycle \(cycle) geometry: \(geometry.failureReason ?? "")")
                return []
            })
        // The shared frame logs the summary and, when not isolated, the not-isolated line; it returns the
        // unreadable-footprint note after an early stop and, when isolated, the drift notes.
        for message in run.messages {
            Issue.record(Comment(rawValue: message))
        }
    }
}
#endif
