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
// R03-G04-09 T-R03G0409-009 (agent F): the frame around the loop (isolated switch, summary line, not-isolated line,
// which messages are recorded after an early stop) is the shared `FootprintCycles.recordRun` (default
// `.recordAndReturn`); the printed lines and recorded texts are unchanged.
// R03-G05-09 T-R03G0509-009 (agent L): the cycles are the shared `PuzzleMemoryCycles.run` (VisualCoreRendering, lift
// M5: constants, labels "cycle <n> lit" / "cycle <n> geometry", order prepare, then per drawing make, cycle, record,
// check) inside the same `FootprintCycles.recordRun` frame, and the isolated switch is
// `FootprintCycles.isolatedKey(game: memoryName)`; the printed lines and recorded texts are unchanged.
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
    /// The seed of every core (the game is seed-independent).
    static let seed: UInt64 = 0
    /// The tick of every frame.
    static let tick: Int = 0
    /// The game name of the memory lines ("ripple-clockwork memory: …").
    static let memoryName: String = "ripple-clockwork"
    /// The environment switch that applies the footprint bound (the suite runs alone) when it is "1":
    /// "RIPPLE_CLOCKWORK_MEMORY_ISOLATED".
    static let isolatedKey: String = FootprintCycles.isolatedKey(game: memoryName)

    /// The cycles' frame: the shared footprint frame with the game's isolated switch, the early stop
    /// `.recordAndReturn` and the process footprint. An early stop (no footprint) returns the loop's note alone; not
    /// isolated returns nothing after the not-isolated line; isolated returns the drift notes.
    static func frame(_ plan: PuzzleMemoryCycles.Plan,
                      _ body: (Int) async throws -> [String]) async throws -> [String] {
        let run: (messages: [String], readings: [Int]) = try await FootprintCycles.recordRun(
            cycles: plan.cycles, bound: plan.bound, isolatedKey: FootprintCycles.isolatedKey(game: plan.name),
            name: plan.name, earlyStop: .recordAndReturn,
            footprint: { () -> Int? in ProcessMemory.footprint() }, body: body)
        return run.messages
    }

    /// A fresh core at rc-001 and `tier`, then the tick-0 snapshot at the core's tier and its ripple sheet at
    /// `look`, built in that order.
    static func prepare(cycle: Int, tier: Int,
                        look: ClockLook) async throws -> (snapshot: ClockSceneSnapshot, sheet: ClockRippleSheet) {
        var core: RippleClockworkExperienceCore = try await RippleClockworkExperienceCore.prepare(seed: Self.seed)
        core.setQualityTier(tier)
        #expect(core.levelID == "rc-001", "cycle \(cycle): opened \(core.levelID)")
        #expect(core.qualityTier == tier, "cycle \(cycle): tier \(core.qualityTier)")
        let level: RippleClockworkLevel = core.play.level
        let settings: ClockSettings = core.playState.settings
        let snapshot: ClockSceneSnapshot = try RippleClockworkSceneCompiler.compile(
            level, settings: settings, tick: Self.tick, tier: core.qualityTier)
        let sheet: ClockRippleSheet = try ClockRippleSheet.build(level: level, settings: settings,
                                                                 tick: snapshot.tick, look: look,
                                                                 snapshot: snapshot)
        return (snapshot, sheet)
    }

    /// The lit drawing of the prepared snapshot and sheet, checked after its cycle for its fallback reason.
    static func lit(_ prepared: (snapshot: ClockSceneSnapshot, sheet: ClockRippleSheet), look: ClockLook,
                    cycle: Int) -> PuzzleMemoryDrawing {
        let drawing: RippleClockworkLitDrawing = RippleClockworkLitDrawing(snapshot: prepared.snapshot,
                                                                           sheet: prepared.sheet, look: look,
                                                                           reduceFlashing: false)
        return PuzzleMemoryDrawing(label: "lit", scene: drawing, gpuParts: { drawing.gpuParts }, check: {
            #expect(drawing.fallbackReason == nil, "cycle \(cycle) lit: \(drawing.fallbackReason ?? "")")
        })
    }

    /// The geometry drawing of the prepared snapshot, checked after its cycle for its failure reason.
    static func geometry(_ prepared: (snapshot: ClockSceneSnapshot, sheet: ClockRippleSheet),
                         cycle: Int) -> PuzzleMemoryDrawing {
        let drawing: RippleClockworkGeometryDrawing = RippleClockworkGeometryDrawing(snapshot: prepared.snapshot)
        return PuzzleMemoryDrawing(label: "geometry", scene: drawing, gpuParts: { drawing.gpuParts }, check: {
            #expect(drawing.failureReason == nil, "cycle \(cycle) geometry: \(drawing.failureReason ?? "")")
        })
    }

    // MARK: - T-R03G0209-019 (US4)

    @Test func twelveCyclesReleaseTheDrawingsAndKeepTheFootprintBounded() async throws {
        let look: ClockLook = try ClockLookTable.standard.tier(PuzzleMemoryCycles.tier)
        let messages: [String] = try await PuzzleMemoryCycles.run(
            name: Self.memoryName,
            messages: .recordEach({ (failures: [String]) in
                for failure in failures {
                    Issue.record(Comment(rawValue: failure))
                }
            }),
            prepare: { (cycle: Int, tier: Int) async throws -> (snapshot: ClockSceneSnapshot, sheet: ClockRippleSheet)
                in
                try await Self.prepare(cycle: cycle, tier: tier, look: look)
            },
            drawings: [
                { (prepared: (snapshot: ClockSceneSnapshot, sheet: ClockRippleSheet), cycle: Int) throws
                    -> PuzzleMemoryDrawing in
                    Self.lit(prepared, look: look, cycle: cycle)
                },
                { (prepared: (snapshot: ClockSceneSnapshot, sheet: ClockRippleSheet), cycle: Int) throws
                    -> PuzzleMemoryDrawing in
                    Self.geometry(prepared, cycle: cycle)
                },
            ],
            frame: { (plan: PuzzleMemoryCycles.Plan, body: (Int) async throws -> [String]) async throws -> [String] in
                try await Self.frame(plan, body)
            })
        for message in messages {
            Issue.record(Comment(rawValue: message))
        }
    }
}
#endif
