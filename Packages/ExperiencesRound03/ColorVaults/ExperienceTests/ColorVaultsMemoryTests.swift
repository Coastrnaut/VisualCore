// ColorVaultsMemoryTests — feature R03-G16-09 T-R03G1609-025 (agent H) (US5; FR-R03G1609-010; SC-R03G1609-006;
// research D7, D9; data-model.md §8; contracts/regression.md §6). Opening and closing never grows the game (iOS
// simulator only). 12 cycles through the shared `PuzzleMemoryCycles.run` of VisualCoreRendering inside the shared
// `FootprintCycles.recordMessages` frame of VisualCoreTestSupport. The shared cycles always hand tier 0 to `prepare`;
// this suite ignores that value and opens cycle n at tier (n − 1) mod 4, so each tier is opened three times and the
// richest look, tier 0, sets the reference of cycle 1. Each cycle opens a core (`PuzzleMemoryCore.open`, seed 0,
// cv-001) and draws its play twice, each drawing on a host of its own and made after the previous one's cycle:
//   - lit: `ColorVaultsLitDrawing` with the look of the core's tier, cv-001's palette and variety, beat 0 and the
//     framing camera; its look must have the core's tier and it must not fall back;
//   - geometry: `ColorVaultsGeometryDrawing` of the snapshot compiled at the core's tier.
// Per drawing (`RenderMemoryCycle.run`, 128 × 128): 3 frames, parts built; the memory warning, 0 GPU parts; 1 frame,
// parts built again; close, 0 GPU parts and no leaked GPU object. That the picture after a warning is the same is
// tested by `ColorVaultsLitStillTests.testLifecycleRedrawsTheFirstFrame`. The process footprint is read after each
// cycle and printed as `PROBE memory cycle=<n> footprint=<bytes>`; an unreadable one stops the cycles and fails with a
// named reason. Cycles 2 … 12 must stay within 16 × 1,048,576 bytes of cycle 1 only when
// `COLOR_VAULTS_MEMORY_ISOLATED` is "1", because other suites of the same process move the footprint
// (`scripts/color_vaults_regression.py --only memory` runs this suite alone with the switch). No sleep, no clock, no
// wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import ColorVaultsCore
import Foundation
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreRendering
import VisualCoreTestSupport
@testable import ColorVaultsExperience
@testable import ColorVaultsScene

@Suite(.serialized) @MainActor struct ColorVaultsMemoryTests {
    /// The game's name in the memory lines and its regression script.
    static let name: String = "color-vaults"
    /// The environment switch that applies the bound (the suite runs alone).
    static let isolatedKey: String = FootprintCycles.isolatedKey(game: name)
    /// The seed of every core (the curriculum is shipped; the seed only names the session).
    static let seed: UInt64 = 0
    /// The level every fresh core opens.
    static let firstID: String = "cv-001"
    /// The tiers of cycles 1 … 12.
    static let wantedTiers: [Int] = [0, 1, 2, 3, 0, 1, 2, 3, 0, 1, 2, 3]

    /// The tier of cycle 1 … 12: 0, 1, 2, 3, 0, …
    static func tier(cycle: Int) -> Int {
        (cycle - 1) % ColorVaultsExperienceCore.qualityTiers
    }

    /// The cycles' frame: the shared memory frame over the plan's name, cycles and bound, with the process footprint;
    /// the run's messages alone after an unreadable footprint.
    static func frame(_ plan: PuzzleMemoryCycles.Plan,
                      _ body: (Int) async throws -> [String]) async throws -> [String] {
        try await FootprintCycles.recordMessages(name: plan.name, cycles: plan.cycles, bound: plan.bound,
                                                 footprint: { ProcessMemory.footprint() }, body: body)
    }

    /// The lit drawing of the core's play: the look of the core's tier, `entry`'s palette and variety, beat 0 and the
    /// framing camera. Its look must have the core's tier; after its cycle it must report no refused scene, no
    /// fallback and no uncoded part.
    static func lit(_ core: ColorVaultsExperienceCore, cycle: Int, entry: VaultCurriculumEntry) throws
        -> PuzzleMemoryDrawing {
        let look: VaultLook = try ColorVaultsLitStillTests.look(core.qualityTier)
        let play: ColorVaultsPlay = core.play
        #expect(entry.level == play.level, "cycle \(cycle) lit: the entry \(entry.level.id) is not the open level")
        let drawing: ColorVaultsLitDrawing = try ColorVaultsLitDrawing(
            level: play.level, setting: play.setting, look: look, palette: ColorVaultsLitStillTests.palette(entry),
            variety: ColorVaultsLitStillTests.variety(entry), reduceFlashing: false)
        drawing.camera = nil
        drawing.setBeat(0)
        #expect(drawing.look.tier == core.qualityTier, "cycle \(cycle) lit: tier \(drawing.look.tier)")
        #expect(drawing.sceneReason == nil, "cycle \(cycle) lit: \(drawing.sceneReason ?? "")")
        return PuzzleMemoryDrawing(label: "lit", scene: drawing, gpuParts: { drawing.gpuParts }, check: {
            #expect(drawing.look.tier == Self.tier(cycle: cycle), "cycle \(cycle) lit: tier \(drawing.look.tier)")
            #expect(drawing.sceneReason == nil, "cycle \(cycle) lit: \(drawing.sceneReason ?? "")")
            #expect(drawing.fallbackReason == nil, "cycle \(cycle) lit: \(drawing.fallbackReason ?? "")")
            #expect(drawing.codeReason == nil, "cycle \(cycle) lit: \(drawing.codeReason ?? "")")
        })
    }

    /// The geometry drawing of the core's play (its setting compiled at the core's tier), checked after its cycle for
    /// its failure reason.
    static func geometry(_ core: ColorVaultsExperienceCore, cycle: Int) throws -> PuzzleMemoryDrawing {
        let play: ColorVaultsPlay = core.play
        let snapshot: VaultSceneSnapshot = try ColorVaultsSceneCompiler.compile(play.level, setting: play.setting,
                                                                                tier: core.qualityTier)
        let drawing: ColorVaultsGeometryDrawing = ColorVaultsGeometryDrawing(snapshot: snapshot)
        return PuzzleMemoryDrawing(label: "geometry", scene: drawing, gpuParts: { drawing.gpuParts }, check: {
            #expect(drawing.failureReason == nil, "cycle \(cycle) geometry: \(drawing.failureReason ?? "")")
        })
    }

    // MARK: - T-R03G1609-025 (US5)

    /// 12 cycles of both drawings, three at each tier: every warning and close leaves no GPU part and no leak;
    /// isolated, the footprint of cycles 2 … 12 stays within the bound of cycle 1.
    @Test func twelveCyclesReleaseTheDrawingsAndKeepTheFootprintBounded() async throws {
        #expect(Self.isolatedKey == "COLOR_VAULTS_MEMORY_ISOLATED", "isolated key \(Self.isolatedKey)")
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try ColorVaultsLitStillTests.entry(Self.firstID, in: curriculum)
        var openedTiers: [Int] = []
        let messages: [String] = try await PuzzleMemoryCycles.run(
            name: Self.name,
            messages: .recordEach({ (failures: [String]) in
                for failure in failures {
                    Issue.record(Comment(rawValue: failure))
                }
            }),
            prepare: { (cycle: Int, _: Int) async throws -> ColorVaultsExperienceCore in
                let core: ColorVaultsExperienceCore = try await PuzzleMemoryCore.open(
                    cycle: cycle, tier: Self.tier(cycle: cycle), seed: Self.seed, levelID: Self.firstID,
                    qualityTier: { (core: ColorVaultsExperienceCore) -> Int in core.qualityTier },
                    record: { (text: String) -> Void in Issue.record(Comment(rawValue: text)) })
                openedTiers.append(core.qualityTier)
                return core
            },
            drawings: [
                { (core: ColorVaultsExperienceCore, cycle: Int) throws -> PuzzleMemoryDrawing in
                    try Self.lit(core, cycle: cycle, entry: entry)
                },
                { (core: ColorVaultsExperienceCore, cycle: Int) throws -> PuzzleMemoryDrawing in
                    try Self.geometry(core, cycle: cycle)
                },
            ],
            frame: { (plan: PuzzleMemoryCycles.Plan, body: (Int) async throws -> [String]) async throws -> [String] in
                try await Self.frame(plan, body)
            })
        // The shared frame returns the unreadable-footprint note after an early stop and, when isolated, the drift
        // notes.
        for message in messages {
            Issue.record(Comment(rawValue: message))
        }
        #expect(openedTiers == Self.wantedTiers, "the cycles opened at tiers \(openedTiers)")
    }
}
#endif
