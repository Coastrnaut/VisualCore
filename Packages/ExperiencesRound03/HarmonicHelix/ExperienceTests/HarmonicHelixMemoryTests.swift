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
// R03-G04-09 T-R03G0409-010 (agent G): the frame around that loop (the isolation switch, the summary line, the
// not-isolated line and which messages are recorded) is the shared `FootprintCycles.recordRun` of VisualCoreTestSupport
// with the default early stop (`.recordAndReturn`: after an early stop only the cycles' messages, as before). The
// cycle body, the summary lines and every issue text are unchanged.
// R03-G05-09 T-R03G0509-010 (agent M): the cycle body is the shared `PuzzleMemoryCycles.run` of VisualCoreRendering
// (lift M5: the constants, the "cycle <n> lit" / "cycle <n> geometry" labels, open then per drawing make, cycle,
// record each message, check), inside the same `FootprintCycles.recordRun` frame, whose isolated switch is now spelled
// by `FootprintCycles.isolatedKey(game:)` (lift M5); the opening checks, the drawings' reason checks, the summary
// lines, every issue text and every PROBE line are unchanged.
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
    /// The seed of every core (the game is seed-independent).
    static let seed: UInt64 = 0
    /// The game's name in the summary lines and its regression script.
    static let name: String = "harmonic-helix"
    /// The switch under which the footprint bound applies (the suite runs alone): "HARMONIC_HELIX_MEMORY_ISOLATED".
    static let isolatedKey: String = FootprintCycles.isolatedKey(game: name)

    /// The cycles' frame: the shared footprint frame with the game's isolated switch, the default early stop
    /// (`.recordAndReturn`: after an early stop only the cycles' messages) and the process footprint.
    static func frame(_ plan: PuzzleMemoryCycles.Plan,
                      _ body: (Int) async throws -> [String]) async throws -> [String] {
        let run: (messages: [String], readings: [Int]) = try await FootprintCycles.recordRun(
            cycles: plan.cycles, bound: plan.bound, isolatedKey: FootprintCycles.isolatedKey(game: plan.name),
            name: plan.name, earlyStop: .recordAndReturn, footprint: { ProcessMemory.footprint() }, body: body)
        return run.messages
    }

    /// A fresh core at `tier`, checked to open hh-001 there; returns the scene of its play (tick 0, the core's tier).
    static func prepare(cycle: Int, tier: Int) async throws -> HelixSceneSnapshot {
        var core: HarmonicHelixExperienceCore = try await HarmonicHelixExperienceCore.prepare(seed: seed)
        core.setQualityTier(tier)
        #expect(core.levelID == "hh-001", "cycle \(cycle): opened \(core.levelID)")
        #expect(core.qualityTier == tier, "cycle \(cycle): tier \(core.qualityTier)")
        return try HarmonicHelixSceneCompiler.compile(core.play.level, steps: core.playState.steps, spinTick: 0,
                                                      tier: core.qualityTier)
    }

    /// The lit drawing of `snapshot` with `look` and the R03-G01-05 camera, checked after its cycle for its fallback.
    static func lit(_ snapshot: HelixSceneSnapshot, look: HelixLook, cycle: Int) -> PuzzleMemoryDrawing {
        let drawing: HarmonicHelixLitDrawing = HarmonicHelixLitDrawing(snapshot: snapshot, look: look,
                                                                       camera: HelixSceneFraming.camera(snapshot))
        return PuzzleMemoryDrawing(label: "lit", scene: drawing, gpuParts: { drawing.gpuParts }, check: {
            #expect(drawing.fallbackReason == nil, "cycle \(cycle) lit: \(drawing.fallbackReason ?? "")")
        })
    }

    /// The geometry drawing of `snapshot`, checked after its cycle for its failure reason.
    static func geometry(_ snapshot: HelixSceneSnapshot, cycle: Int) -> PuzzleMemoryDrawing {
        let drawing: HarmonicHelixGeometryDrawing = HarmonicHelixGeometryDrawing(snapshot: snapshot)
        return PuzzleMemoryDrawing(label: "geometry", scene: drawing, gpuParts: { drawing.gpuParts }, check: {
            #expect(drawing.failureReason == nil, "cycle \(cycle) geometry: \(drawing.failureReason ?? "")")
        })
    }

    // MARK: - T-R03G0109-014 (US4)

    @Test func twelveCyclesReleaseTheDrawingsAndKeepTheFootprintBounded() async throws {
        let looks: [HelixLook] = HelixLookTable.standard.tiers
        guard PuzzleMemoryCycles.tier < looks.count else {
            Issue.record("the standard look table has no tier \(PuzzleMemoryCycles.tier)")
            return
        }
        let look: HelixLook = looks[PuzzleMemoryCycles.tier]
        let messages: [String] = try await PuzzleMemoryCycles.run(
            name: Self.name,
            messages: .recordEach({ (failures: [String]) in
                for failure in failures {
                    Issue.record(Comment(rawValue: failure))
                }
            }),
            prepare: { (cycle: Int, tier: Int) async throws -> HelixSceneSnapshot in
                try await Self.prepare(cycle: cycle, tier: tier)
            },
            drawings: [
                { (snapshot: HelixSceneSnapshot, cycle: Int) throws -> PuzzleMemoryDrawing in
                    Self.lit(snapshot, look: look, cycle: cycle)
                },
                { (snapshot: HelixSceneSnapshot, cycle: Int) throws -> PuzzleMemoryDrawing in
                    Self.geometry(snapshot, cycle: cycle)
                },
            ],
            frame: { (plan: PuzzleMemoryCycles.Plan, body: (Int) async throws -> [String]) async throws -> [String] in
                try await Self.frame(plan, body)
            })
        // The loop stops early only when a footprint could not be read: its note is recorded. Not isolated, no
        // drift note is returned; isolated, each drift note is recorded.
        for message in messages { Issue.record(Comment(rawValue: message)) }
    }
}
#endif
