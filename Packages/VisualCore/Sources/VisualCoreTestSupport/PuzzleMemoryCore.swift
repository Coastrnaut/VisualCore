// PuzzleMemoryCore.swift — feature R03-G16-09 T-R03G1609-006 (agent A) (FR-R03G1609-012; research D9; contract
// specs/r03-g16-09-unit-integration-simulator-and-shad/contracts/regression.md §7). The freshly prepared core of one
// memory cycle of a round-three level puzzle, lifted from Polar Waveglass's memory suite so Color Vaults does not
// write it again: prepare from a seed, take the cycle's quality tier, and check that the wanted level is open at that
// tier. It is the `prepare` step of `PuzzleMemoryCycles.run` in VisualCoreRendering. Test-only (rule R5). No Testing
// import: every difference goes to `record`. Platform-neutral. No clock, no random source, no file access.
import VisualCoreExperience

/// The freshly prepared core of one memory cycle (see the file header). Main-actor static functions; deterministic
/// for a deterministic core.
@MainActor
public enum PuzzleMemoryCore {
    /// A core of `seed` at `tier`, checked to open `levelID` there.
    ///
    /// Range: `cycle` only names the cycle in the texts; `tier` is 0 ..< `Core.qualityTiers` (a core that clamps or
    /// ignores another value is reported by the second check). `qualityTier` reads the core's tier, because
    /// `ExperienceCore` declares the setter only. Records, in this order: "cycle <cycle>: opened <id>" when the core
    /// opened another level, and "cycle <cycle>: tier <t>" when `qualityTier` reads another tier than `tier`. The
    /// core is returned in either case. Cost: one `Core.prepare(seed:)`, one tier change and one tier read.
    /// Deterministic for a deterministic core.
    /// - Throws: what `Core.prepare(seed:)` throws; nothing is recorded then.
    public static func open<Core: PuzzleExperienceCore>(
        cycle: Int, tier: Int, seed: UInt64, levelID: String, qualityTier: (Core) -> Int, record: (String) -> Void
    ) async throws -> Core {
        var core: Core = try await Core.prepare(seed: seed)
        core.setQualityTier(tier)
        if core.levelID != levelID { record("cycle \(cycle): opened \(core.levelID)") }
        let opened: Int = qualityTier(core)
        if opened != tier { record("cycle \(cycle): tier \(opened)") }
        return core
    }
}
