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
    /// The number of open-draw-warn-close cycles.
    static let cycles: Int = 12
    /// The footprint bound: 16 MB.
    static let bound: Int = 16 * 1_048_576
    /// The seed of every core (the game is seed-independent).
    static let seed: UInt64 = 0
    /// The level a fresh core opens.
    static let levelID: String = "ps-001"
    /// The quality tier of every frame.
    static let tier: Int = 0
    /// The frames before the warning.
    static let framesBeforeWarning: Int = 3
    /// The frame edge in pixels.
    static let size: Int = 128
    /// Whether the footprint bound applies (the suite runs alone).
    static var isolated: Bool { ProcessInfo.processInfo.environment["PRISM_SYMPHONY_MEMORY_ISOLATED"] == "1" }

    /// Records every message of the shared memory cycles as an issue.
    static func record(_ messages: [String]) {
        for message in messages {
            Issue.record(Comment(rawValue: message))
        }
    }

    /// One cycle: opens a fresh core and runs the lit and geometry drawings of its play through
    /// `RenderMemoryCycle.run`, each on a host of its own; returns the cycles' messages in order.
    static func cycle(_ cycle: Int, look: PrismLook) async throws -> [String] {
        var core: PrismSymphonyExperienceCore = try await PrismSymphonyExperienceCore.prepare(seed: seed)
        core.setQualityTier(tier)
        #expect(core.levelID == levelID, "cycle \(cycle): opened \(core.levelID)")
        #expect(core.qualityTier == tier, "cycle \(cycle): tier \(core.qualityTier)")
        let level: PrismSymphonyLevel = core.play.level
        let settings: PrismSettings = core.playState.settings
        let snapshot: PrismSceneSnapshot = try PrismSymphonySceneCompiler.compile(level, settings: settings,
                                                                                  tier: core.qualityTier)
        var messages: [String] = []

        let lit: PrismSymphonyLitDrawing = PrismSymphonyLitDrawing(snapshot: snapshot, level: level,
                                                                   settings: settings, look: look,
                                                                   reduceFlashing: false)
        lit.camera = PrismSymphonySceneCompiler.camera(snapshot)
        lit.setBeat(0)
        lit.setHighlight(nil, gain: 0)
        lit.setClues(false, roots: [:])
        messages.append(contentsOf: try RenderMemoryCycle.run(scene: lit, gpuParts: { lit.gpuParts },
                                                              framesBeforeWarning: framesBeforeWarning, size: size,
                                                              label: "cycle \(cycle) lit"))
        #expect(lit.fallbackReason == nil, "cycle \(cycle) lit: \(lit.fallbackReason ?? "")")
        #expect(lit.coloringReason == nil, "cycle \(cycle) lit: \(lit.coloringReason ?? "")")

        let geometry: PrismSymphonyGeometryDrawing = PrismSymphonyGeometryDrawing(snapshot: snapshot)
        messages.append(contentsOf: try RenderMemoryCycle.run(scene: geometry, gpuParts: { geometry.gpuParts },
                                                              framesBeforeWarning: framesBeforeWarning, size: size,
                                                              label: "cycle \(cycle) geometry"))
        #expect(geometry.failureReason == nil, "cycle \(cycle) geometry: \(geometry.failureReason ?? "")")
        return messages
    }

    // MARK: - T-R03G0309-021 (US4)

    @Test func twelveCyclesReleaseTheDrawingsAndKeepTheFootprintBounded() async throws {
        let look: PrismLook = try PrismLookTable.standard.tier(Self.tier)
        let result: (messages: [String], readings: [Int]) = try await FootprintCycles.run(
            cycles: Self.cycles, bound: Self.bound, isolated: Self.isolated,
            footprint: { ProcessMemory.footprint() },
            body: { (cycle: Int) async throws -> [String] in try await Self.cycle(cycle, look: look) })
        Self.record(result.messages)
        print("prism-symphony memory: \(FootprintCycles.describe(result.readings))")
        #expect(result.readings.count == Self.cycles,
                "\(result.readings.count) readings: \(FootprintCycles.describe(result.readings))")
        if !Self.isolated {
            print("prism-symphony memory: footprint bound not applied (not isolated; run "
                  + "scripts/prism_symphony_regression.py --only memory)")
        }
    }
}
#endif
