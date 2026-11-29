// CrystalQuarryCatalog — feature 532 (R02-G24-02) T-R02G2402-003 (FR-R02G2402-005; clarifications Q4, Q5; research
// R7, R8). The 100 catalog levels in manifest order, each generated from the previous one's level (the neighbour rule),
// built once per process and cached; the catalog digest over the level fingerprints through R02-F24's
// `PuzzleCatalog.digest(id:identities:)`; the shared `ProgressionRule.standard` on the witness lengths. Integers only;
// no clock. Modelled on the catalog part of `ErosionPainterGenerator` (feature 522).
import Synchronization
import VisualCoreSimulation

/// The cached Crystal Quarry catalog, its digest and its progression.
public enum CrystalQuarryCatalog {
    /// The catalog id of the digest.
    public static let catalogID = "crystal-quarry"

    /// The catalog, built once per process.
    private static let cache = Mutex<Result<[CrystalQuarryGeneratedLevel], CrystalQuarryError>?>(nil)

    /// The whole catalog in manifest order, built on the first call and cached for the process.
    ///
    /// - Throws: `generation(n)` for the first entry with no qualifying candidate (cached as well).
    public static func levels() throws(CrystalQuarryError) -> [CrystalQuarryGeneratedLevel] {
        let result = cache.withLock { (value: inout Result<[CrystalQuarryGeneratedLevel], CrystalQuarryError>?)
            -> Result<[CrystalQuarryGeneratedLevel], CrystalQuarryError> in
            if let value { return value }
            let built = Result { () throws(CrystalQuarryError) -> [CrystalQuarryGeneratedLevel] in try build() }
            value = built
            return built
        }
        return try result.get()
    }

    /// The whole catalog in manifest order, built now (not cached).
    static func build() throws(CrystalQuarryError) -> [CrystalQuarryGeneratedLevel] {
        var levels: [CrystalQuarryGeneratedLevel] = []
        var previous: CrystalQuarryLevel?
        for entry in CrystalQuarryManifest.entries {
            let generated: CrystalQuarryGeneratedLevel = try CrystalQuarryGenerator.generate(entry, previous: previous)
            levels.append(generated)
            previous = generated.level
        }
        return levels
    }

    /// The catalog digest over the level fingerprints in manifest order (R02-F24).
    public static func digest(_ levels: [CrystalQuarryLevel]) -> String {
        var identities: [String] = []
        for level in levels { identities.append(level.fingerprint) }
        return PuzzleCatalog<CrystalQuarryPuzzle>.digest(id: catalogID, identities: identities)
    }

    /// The certificate difficulties of `levels` in order: the witness length, then the solver's work.
    static func difficulties(_ levels: [CrystalQuarryGeneratedLevel]) -> [PuzzleDifficulty] {
        var result: [PuzzleDifficulty] = []
        for generated in levels {
            result.append(PuzzleDifficulty(shortest: generated.difficulty.witnessLength,
                                           explored: generated.difficulty.work))
        }
        return result
    }

    /// The first breach of the shared progression rule (R02-F24's standard) by `levels`, or nil when they keep it.
    static func progressionBreach(_ levels: [CrystalQuarryGeneratedLevel]) -> (index: Int, isDrop: Bool)? {
        ProgressionRule.standard.breach(difficulties(levels))
    }
}
