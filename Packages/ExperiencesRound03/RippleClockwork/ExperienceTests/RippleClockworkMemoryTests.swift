// RippleClockworkMemoryTests — feature R03-G02-09 T-R03G0209-019 (agent J) (US4; after HarmonicHelixMemoryTests).
// Opening and closing never grows the game (iOS simulator only). 12 cycles; each opens a core
// (`RippleClockworkExperienceCore.prepare(seed: 0)`, rc-001 fresh, quality tier 0) and draws its play twice through
// the shared `RenderMemoryCycle.run`, once with each drawing (`RippleClockworkLitDrawing` with the ripple sheet at
// `ClockLookTable.standard.tier(0)` and the stills' framing camera, then `RippleClockworkGeometryDrawing`), each on a
// host of its own so a memory warning never releases one drawing's objects while the other's context is current. For
// each drawing: 3 frames, `gpuParts` > 0; `UIApplication.didReceiveMemoryWarningNotification` posted, `gpuParts` == 0;
// 1 frame, `gpuParts` > 0 (rebuilt); close (host destroyed), `gpuParts` == 0 and no leaked GPU object. Every message
// the cycle returns is recorded as an issue. The process footprint (`ProcessMemory.footprint()`) is read after each
// cycle and printed as `PROBE memory cycle=<n> footprint=<bytes>`; an unavailable reading fails with a named reason.
// Cycles 2 … 12 stay within 16 MB of cycle 1 (`FootprintCycles.drifts`) only when `RIPPLE_CLOCKWORK_MEMORY_ISOLATED`
// is "1" (the footprint is process-wide, so other suites in the same process move it; the regression command runs
// this suite alone with the switch). Small 128 × 128 frames keep the run short. No sleep, no clock, no wall-clock
// assertion. Explicit types, plain loops.
// R03-G03-09 T-R03G0309-007 (agent D): adopts the shared cycle loop `FootprintCycles.run` (VisualCoreTestSupport):
// the footprint read, the `PROBE memory` line, the unreadable note and the isolated drift notes are the shared ones;
// each cycle's body (core, both drawings, `RenderMemoryCycle.run`) stays here and records its issues as it runs.
#if os(iOS)
import Foundation
import RippleClockworkCore
import RippleClockworkScene
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import RippleClockworkExperience

@Suite(.serialized) @MainActor struct RippleClockworkMemoryTests {
    /// The number of open-draw-warn-close cycles.
    static let cycles: Int = 12
    /// The footprint bound: 16 MB.
    static let bound: Int = 16 * 1_048_576
    /// The seed of every core (the game is seed-independent).
    static let seed: UInt64 = 0
    /// The quality tier of every frame.
    static let tier: Int = 0
    /// The tick of every frame.
    static let tick: Int = 0
    /// The frames before the warning.
    static let framesBeforeWarning: Int = 3
    /// The frame edge in pixels.
    static let size: Int = 128
    /// Whether the footprint bound applies (the suite runs alone).
    static var isolated: Bool { ProcessInfo.processInfo.environment["RIPPLE_CLOCKWORK_MEMORY_ISOLATED"] == "1" }

    /// Records every message of one shared memory cycle as an issue.
    static func record(_ messages: [String]) {
        for message in messages {
            Issue.record(Comment(rawValue: message))
        }
    }

    // MARK: - T-R03G0209-019 (US4)

    @Test func twelveCyclesReleaseTheDrawingsAndKeepTheFootprintBounded() async throws {
        let look: ClockLook = try ClockLookTable.standard.tier(Self.tier)
        let isolated: Bool = Self.isolated
        let run: (messages: [String], readings: [Int]) = try await FootprintCycles.run(
            cycles: Self.cycles, bound: Self.bound, isolated: isolated,
            footprint: { () -> Int? in ProcessMemory.footprint() },
            body: { (cycle: Int) async throws -> [String] in
                try await Self.cycle(cycle, look: look)
                return []
            })
        let readings: [Int] = run.readings
        guard readings.count == Self.cycles else {
            // The footprint could not be read: the shared loop stopped with its note, as the cycle loop returned.
            Self.record(run.messages)
            return
        }
        print("ripple-clockwork memory: \(FootprintCycles.describe(readings))")
        #expect(readings.count == Self.cycles, "\(readings.count) readings: \(FootprintCycles.describe(readings))")
        guard isolated else {
            print("ripple-clockwork memory: footprint bound not applied (not isolated; run "
                  + "scripts/ripple_clockwork_regression.py --only memory)")
            return
        }
        Self.record(run.messages)
    }

    /// One open-draw-warn-close cycle numbered `cycle`: a fresh core at rc-001, tier 0, then the lit and the
    /// geometry drawing each through `RenderMemoryCycle.run` on a host of its own; every message is recorded here.
    static func cycle(_ cycle: Int, look: ClockLook) async throws {
        var core: RippleClockworkExperienceCore = try await RippleClockworkExperienceCore.prepare(seed: Self.seed)
        core.setQualityTier(Self.tier)
        #expect(core.levelID == "rc-001", "cycle \(cycle): opened \(core.levelID)")
        #expect(core.qualityTier == Self.tier, "cycle \(cycle): tier \(core.qualityTier)")
        let level: RippleClockworkLevel = core.play.level
        let settings: ClockSettings = core.playState.settings
        let snapshot: ClockSceneSnapshot = try RippleClockworkSceneCompiler.compile(
            level, settings: settings, tick: Self.tick, tier: core.qualityTier)
        let sheet: ClockRippleSheet = try ClockRippleSheet.build(level: level, settings: settings,
                                                                 tick: snapshot.tick, look: look,
                                                                 snapshot: snapshot)

        let lit: RippleClockworkLitDrawing = RippleClockworkLitDrawing(snapshot: snapshot, sheet: sheet,
                                                                       look: look, reduceFlashing: false)
        Self.record(try RenderMemoryCycle.run(scene: lit, gpuParts: { lit.gpuParts },
                                              framesBeforeWarning: Self.framesBeforeWarning, size: Self.size,
                                              label: "cycle \(cycle) lit"))
        #expect(lit.fallbackReason == nil, "cycle \(cycle) lit: \(lit.fallbackReason ?? "")")

        let geometry: RippleClockworkGeometryDrawing = RippleClockworkGeometryDrawing(snapshot: snapshot)
        Self.record(try RenderMemoryCycle.run(scene: geometry, gpuParts: { geometry.gpuParts },
                                              framesBeforeWarning: Self.framesBeforeWarning, size: Self.size,
                                              label: "cycle \(cycle) geometry"))
        #expect(geometry.failureReason == nil, "cycle \(cycle) geometry: \(geometry.failureReason ?? "")")
    }
}
#endif
