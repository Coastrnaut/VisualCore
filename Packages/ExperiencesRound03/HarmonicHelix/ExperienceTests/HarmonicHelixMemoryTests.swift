// HarmonicHelixMemoryTests — feature R03-G01-09 T-R03G0109-014 (agent C) (FR-R03G0109-009; SC-R03G0109-005; US4 AC1;
// clarification 5; research D7; after AuroraLoomRegressionMemoryTests). Opening and closing never grows the game
// (iOS simulator only). 12 cycles; each opens a core (`HarmonicHelixExperienceCore.prepare(seed: 0)`, hh-001 fresh,
// quality tier 0) and draws its play twice, once with each drawing (`HarmonicHelixLitDrawing` at
// `HelixLookTable.standard.tiers[0]` with the R03-G01-05 camera, then `HarmonicHelixGeometryDrawing`), each on a host
// of its own so a memory warning never releases one drawing's objects while the other's context is current. For each
// drawing: 3 frames, `gpuParts` > 0; `UIApplication.didReceiveMemoryWarningNotification` posted, `gpuParts` == 0; 1
// frame, `gpuParts` > 0 (rebuilt); close (host destroyed), `gpuParts` == 0 and no leaked GPU object. The process
// footprint (`ProcessMemory.footprint()`) is read after each cycle and printed as
// `PROBE memory cycle=<n> footprint=<bytes>`; an unavailable reading fails with a named reason. Cycles 2 … 12 stay
// within 16 MB of cycle 1 only when `HARMONIC_HELIX_MEMORY_ISOLATED` is "1" (the footprint is process-wide, so other
// suites in the same process move it; the regression command runs this suite alone with the switch). Small 128 × 128
// frames keep the run short. No sleep, no clock, no wall-clock assertion. Explicit types, plain loops.
// R03-G02-09 T-R03G0209-007: one drawing's cycle is the shared `RenderMemoryCycle.run` of VisualCoreRendering (each
// returned message recorded as an issue), and the readings text and the drift notes are the shared
// `FootprintCycles` of VisualCoreTestSupport; the cycles, the bound, the issue texts and the PROBE lines are
// unchanged.
// R03-G03-09 T-R03G0309-008 (agent E): adopts the shared cycle loop `FootprintCycles.run` of VisualCoreTestSupport
// (the footprint read, the `PROBE memory` line, the unreadable note and, with `HARMONIC_HELIX_MEMORY_ISOLATED`, the
// drift notes); the cycle body, the summary lines and every issue text are unchanged.
#if os(iOS)
import Foundation
import HarmonicHelixCore
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import HarmonicHelixExperience
@testable import HarmonicHelixScene

@Suite(.serialized) @MainActor struct HarmonicHelixMemoryTests {
    /// The number of open-draw-warn-close cycles.
    static let cycles: Int = 12
    /// The footprint bound of clarification 5: 16 MB.
    static let bound: Int = 16 * 1_048_576
    /// The seed of every core (the game is seed-independent).
    static let seed: UInt64 = 0
    /// The quality tier of every frame.
    static let tier: Int = 0
    /// The frames before the warning.
    static let framesBeforeWarning: Int = 3
    /// The frame edge in pixels.
    static let size: Int = 128
    /// Whether the footprint bound applies (the suite runs alone).
    static var isolated: Bool { ProcessInfo.processInfo.environment["HARMONIC_HELIX_MEMORY_ISOLATED"] == "1" }

    /// The readings in MB with two decimals, for the issue messages.
    static func describe(_ readings: [Int]) -> String {
        FootprintCycles.describe(readings)
    }

    /// One drawing's part of a cycle: 3 frames, the memory warning, 1 frame, close. `gpuParts` reads the drawing's
    /// live part renderers.
    static func cycle(_ drawing: RenderScene, gpuParts: () -> Int, label: String) throws {
        let messages: [String] = try RenderMemoryCycle.run(scene: drawing, gpuParts: gpuParts,
                                                           framesBeforeWarning: framesBeforeWarning, size: size,
                                                           label: label)
        for message in messages {
            Issue.record(Comment(rawValue: message))
        }
    }

    // MARK: - T-R03G0109-014 (US4)

    @Test func twelveCyclesReleaseTheDrawingsAndKeepTheFootprintBounded() async throws {
        let looks: [HelixLook] = HelixLookTable.standard.tiers
        guard Self.tier < looks.count else {
            Issue.record("the standard look table has no tier \(Self.tier)")
            return
        }
        let look: HelixLook = looks[Self.tier]
        let isolated: Bool = Self.isolated
        let run: (messages: [String], readings: [Int]) = try await FootprintCycles.run(
            cycles: Self.cycles, bound: Self.bound, isolated: isolated,
            footprint: { ProcessMemory.footprint() }) { (cycle: Int) async throws -> [String] in
            var core: HarmonicHelixExperienceCore = try await HarmonicHelixExperienceCore.prepare(seed: Self.seed)
            core.setQualityTier(Self.tier)
            #expect(core.levelID == "hh-001", "cycle \(cycle): opened \(core.levelID)")
            #expect(core.qualityTier == Self.tier, "cycle \(cycle): tier \(core.qualityTier)")
            let snapshot: HelixSceneSnapshot = try HarmonicHelixSceneCompiler.compile(
                core.play.level, steps: core.playState.steps, spinTick: 0, tier: core.qualityTier)

            let lit: HarmonicHelixLitDrawing = HarmonicHelixLitDrawing(snapshot: snapshot, look: look,
                                                                       camera: HelixSceneFraming.camera(snapshot))
            try Self.cycle(lit, gpuParts: { lit.gpuParts }, label: "cycle \(cycle) lit")
            #expect(lit.fallbackReason == nil, "cycle \(cycle) lit: \(lit.fallbackReason ?? "")")

            let geometry: HarmonicHelixGeometryDrawing = HarmonicHelixGeometryDrawing(snapshot: snapshot)
            try Self.cycle(geometry, gpuParts: { geometry.gpuParts }, label: "cycle \(cycle) geometry")
            #expect(geometry.failureReason == nil, "cycle \(cycle) geometry: \(geometry.failureReason ?? "")")
            return []
        }
        let readings: [Int] = run.readings
        // The loop stops early only when a footprint could not be read: record that note and stop, as before.
        guard readings.count == Self.cycles else {
            for message in run.messages { Issue.record(Comment(rawValue: message)) }
            return
        }
        print("harmonic-helix memory: \(Self.describe(readings))")
        #expect(readings.count == Self.cycles, "\(readings.count) readings: \(Self.describe(readings))")
        guard !readings.isEmpty else { return }
        guard isolated else {
            print("harmonic-helix memory: footprint bound not applied (not isolated; run "
                  + "scripts/harmonic_helix_regression.py --only memory)")
            return
        }
        for note in run.messages {
            Issue.record(Comment(rawValue: note))
        }
    }
}
#endif
