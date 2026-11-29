// StarlightSurveyorsCatalog — feature 542 (R02-G25-02) T-R02G2502-003 (FR-R02G2502-005, 007; clarifications Q4, Q5;
// research R8, R9). The 100 catalog levels in manifest order, each generated against the previous one's level (the
// neighbour rule), built once per process and cached behind a `Mutex`; the catalog digest over the level fingerprints
// through R02-F24's `PuzzleCatalog.digest(id:identities:)` with the id "starlight-surveyors"; the shared
// `ProgressionRule.standard` on the witness lengths. Integers only; no clock. Modelled on `CrystalQuarryCatalog`
// (feature 532).
import Synchronization
import VisualCoreSimulation

/// The cached Starlight Surveyors catalog, its digest and its progression.
public enum StarlightSurveyorsCatalog {
    /// The catalog id of the digest.
    public static let catalogID: String = "starlight-surveyors"

    /// The catalog, built once per process.
    private static let cache = Mutex<Result<[StarlightSurveyorsGeneratedLevel], StarlightSurveyorsError>?>(nil)

    /// The whole catalog in manifest order, built on the first call and cached for the process.
    ///
    /// - Throws: `generation(n)` for the first entry with no qualifying candidate (cached as well).
    public static func levels() throws(StarlightSurveyorsError) -> [StarlightSurveyorsGeneratedLevel] {
        let result: Result<[StarlightSurveyorsGeneratedLevel], StarlightSurveyorsError> = cache.withLock {
            (value: inout Result<[StarlightSurveyorsGeneratedLevel], StarlightSurveyorsError>?)
                -> Result<[StarlightSurveyorsGeneratedLevel], StarlightSurveyorsError> in
            if let value { return value }
            let built: Result<[StarlightSurveyorsGeneratedLevel], StarlightSurveyorsError> = buildResult()
            value = built
            return built
        }
        return try result.get()
    }

    /// The whole catalog in manifest order, built now (not cached).
    static func build() throws(StarlightSurveyorsError) -> [StarlightSurveyorsGeneratedLevel] {
        var levels: [StarlightSurveyorsGeneratedLevel] = []
        var previous: StarlightSurveyorsLevel?
        for entry in StarlightSurveyorsManifest.entries {
            let generated: StarlightSurveyorsGeneratedLevel =
                try StarlightSurveyorsGenerator.generate(entry, previous: previous)
            levels.append(generated)
            previous = generated.level
        }
        return levels
    }

    /// `build()` as a result value.
    static func buildResult() -> Result<[StarlightSurveyorsGeneratedLevel], StarlightSurveyorsError> {
        do {
            return .success(try build())
        } catch {
            return .failure(error)
        }
    }

    /// The catalog digest over the level fingerprints in manifest order (R02-F24).
    public static func digest(_ levels: [StarlightSurveyorsLevel]) -> String {
        var identities: [String] = []
        for level in levels { identities.append(level.fingerprint) }
        return PuzzleCatalog<StarlightSurveyorsPuzzle>.digest(id: catalogID, identities: identities)
    }

    /// The certificate difficulties of `levels` in order: the witness length, then the solver's work.
    static func difficulties(_ levels: [StarlightSurveyorsGeneratedLevel]) -> [PuzzleDifficulty] {
        var result: [PuzzleDifficulty] = []
        for generated in levels {
            result.append(PuzzleDifficulty(shortest: generated.difficulty.witnessLength,
                                           explored: generated.difficulty.work))
        }
        return result
    }

    /// The first breach of the shared progression rule (R02-F24's standard) by `levels`, or nil when they keep it.
    static func progressionBreach(_ levels: [StarlightSurveyorsGeneratedLevel]) -> (index: Int, isDrop: Bool)? {
        ProgressionRule.standard.breach(difficulties(levels))
    }
}
