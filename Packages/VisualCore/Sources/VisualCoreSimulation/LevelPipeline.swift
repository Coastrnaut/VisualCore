// LevelPipeline — R03-F07 T-R03F07-004 (FR-R03F07-001, 002; SC-R03F07-001; research D2; contract
// level-pipeline-api.md). Generates a puzzle catalog from a manifest of ordered bands: level i uses the seed
// derive(manifest.seed, index: i), attempt k draws from SeededRandom(seed: derive(seed_i, index: k)), the maker sees
// the previously accepted level (the pattern every Round 2 game uses), and every rejected attempt is counted by reason.

/// A refusal of a level pipeline request, each with a stable reason code `r3-f07.*`.
public enum LevelPipelineError: Error, Sendable, Equatable {
    /// The manifest breaks a rule; the payload names it (`id`, `bands`, `bandName`, `levelCount`).
    case manifest(String)
    /// A band breaks a rule; the payload names it (`name`, `count`, `attempts`).
    case band(String)
    /// Level `index` (0-based, global) found no accepted candidate in `attempts` attempts; `rejections` counts that
    /// level's rejected attempts by reason and sums to `attempts`.
    case exhausted(index: Int, attempts: Int, rejections: [String: Int])
    /// The finished levels could not form a ``PuzzleCatalog``; the payload is the catalog's refusal.
    case catalog(ContentError)

    /// The stable reason code: `r3-f07.manifest`, `r3-f07.band`, `r3-f07.exhausted` or `r3-f07.catalog`.
    /// Constant time; the same case always gives the same code.
    public var reasonCode: String {
        switch self {
        case .manifest: "r3-f07.manifest"
        case .band: "r3-f07.band"
        case .exhausted: "r3-f07.exhausted"
        case .catalog: "r3-f07.catalog"
        }
    }
}

/// One band of a manifest: a run of levels that share a fairness budget, a uniqueness promise and an attempt limit.
public struct LevelBand: Sendable, Equatable {
    /// The band's name, non-empty and unique within its manifest.
    public let name: String
    /// The number of levels in the band, at least 1.
    public let count: Int
    /// The attempts allowed per level, 1 … ``LevelPipeline/maxAttempts`` (10,000).
    public let attempts: Int
    /// The fairness budget every level of the band is certified against.
    public let budget: FairnessBudget
    /// The uniqueness promise every level of the band makes.
    public let uniqueness: PuzzleUniqueness

    /// A band of the given values. Constant time and pure.
    ///
    /// - Throws: `.band("name")` for an empty name; `.band("count")` unless count ≥ 1; `.band("attempts")` unless
    ///   1 ≤ attempts ≤ ``LevelPipeline/maxAttempts`` (10,000).
    public init(name: String, count: Int, attempts: Int = 100, budget: FairnessBudget,
                uniqueness: PuzzleUniqueness = .none) throws(LevelPipelineError) {
        guard !name.isEmpty else { throw .band("name") }
        guard count >= 1 else { throw .band("count") }
        guard attempts >= 1, attempts <= LevelPipeline.maxAttempts else { throw .band("attempts") }
        self.name = name
        self.count = count
        self.attempts = attempts
        self.budget = budget
        self.uniqueness = uniqueness
    }
}

/// What a catalog is generated from: an id, a root seed and ordered bands.
public struct LevelManifest: Sendable, Equatable {
    /// The manifest id, non-empty; it becomes the catalog id, which must also be a lowercase slug.
    public let id: String
    /// The root seed every level seed is derived from.
    public let seed: UInt64
    /// The bands in play order, at least one, with unique names.
    public let bands: [LevelBand]

    /// A manifest of the given values. Linear in the number of bands and pure.
    ///
    /// - Throws: `.manifest("id")` for an empty id; `.manifest("bands")` for no bands; `.manifest("bandName")` when two
    ///   bands share a name; `.manifest("levelCount")` when the counts sum above ``LevelPipeline/maxLevels`` (1,000).
    public init(id: String, seed: UInt64, bands: [LevelBand]) throws(LevelPipelineError) {
        guard !id.isEmpty else { throw .manifest("id") }
        guard !bands.isEmpty else { throw .manifest("bands") }
        var names: Set<String> = []
        var total: Int = 0
        for band in bands {
            guard names.insert(band.name).inserted else { throw .manifest("bandName") }
            // Compared before adding so a huge count cannot overflow.
            guard band.count <= LevelPipeline.maxLevels - total else { throw .manifest("levelCount") }
            total += band.count
        }
        self.id = id
        self.seed = seed
        self.bands = bands
    }

    /// The total number of levels, the sum of the band counts (1 … 1,000). Linear in the number of bands.
    public var levelCount: Int {
        var total: Int = 0
        for band in bands { total += band.count }
        return total
    }

    /// The seed of level `index`: `SeedDerivation.derive(seed, index: UInt64(index))`. Constant time and pure.
    ///
    /// - Precondition: index ≥ 0 (levels are numbered 0 ..< ``levelCount``; larger indices still give a seed).
    public func levelSeed(_ index: Int) -> UInt64 {
        precondition(index >= 0, "LevelManifest.levelSeed: negative index \(index)")
        return SeedDerivation.derive(seed, index: UInt64(index))
    }

    /// The band (0-based, manifest order) that level `index` belongs to. Linear in the number of bands and pure.
    /// Indices below 0 give 0 and indices at or past ``levelCount`` give the last band.
    public func bandIndex(ofLevel index: Int) -> Int {
        var end: Int = 0
        for (b, band) in bands.enumerated() {
            end += band.count
            if index < end { return b }
        }
        return bands.count - 1
    }
}

/// A maker's proposal for one level: a start and an explicit solution.
public struct LevelCandidate<Rules: PuzzleRules>: Sendable {
    /// The starting position.
    public let start: Rules.State
    /// The solution the maker claims; the validator judges it.
    public let solution: [Rules.Move]

    /// A candidate of the given values; nothing is checked here. Constant time.
    public init(start: Rules.State, solution: [Rules.Move]) {
        self.start = start
        self.solution = solution
    }
}

/// One accepted level of a generation.
public struct GeneratedLevel<Rules: PuzzleRules>: Sendable, Equatable {
    /// The level; its seed is ``LevelManifest/levelSeed(_:)`` of ``index``.
    public let level: PuzzleLevel<Rules>
    /// Its certificate, always valid.
    public let certificate: PuzzleCertificate
    /// The band it belongs to (0-based, manifest order).
    public let band: Int
    /// Its global position (0 ..< the manifest's level count).
    public let index: Int
    /// The attempts made for it, the accepted one included (1 … the band's attempts).
    public let attempts: Int
}

/// The result of a generation: the accepted levels in order, the rejection totals and the catalog.
public struct LevelGeneration<Rules: PuzzleRules>: Sendable, Equatable {
    /// The manifest the levels were generated from.
    public let manifest: LevelManifest
    /// The accepted levels in generation order; their count is the manifest's level count.
    public let levels: [GeneratedLevel<Rules>]
    /// The rejected attempts of all levels by reason; the counts sum to Σ (attempts − 1).
    public let rejections: [String: Int]
    /// The catalog of the levels in generation order, with id ``LevelManifest/id``.
    public let catalog: PuzzleCatalog<Rules>
}

/// Generates puzzle catalogs from level manifests.
public enum LevelPipeline {
    /// The most levels one manifest may hold (the catalog limit).
    public static let maxLevels = 1_000
    /// The most attempts one band may allow per level.
    public static let maxAttempts = 10_000

    /// Generates every level of `manifest` deterministically and builds its catalog.
    ///
    /// For each level i (0-based, band by band in manifest order), attempt k = 0, 1, … up to the band's attempts gives
    /// `make` a `SeededRandom` seeded with `SeedDerivation.derive(manifest.levelSeed(i), index: UInt64(k))`, the band
    /// and level indices and the previously accepted level (nil for level 0). An attempt is rejected, and counted, as
    /// `noCandidate` when `make` returns nil; `invalidLevel` when `PuzzleLevel` refuses the candidate (made with
    /// `rules.rulesID`, the band's uniqueness and budget and seed `levelSeed(i)`); `duplicate` when an accepted level
    /// already has the same content (its identity without the seed, since every level's seed differs); otherwise the
    /// verdict name (``PuzzleVerdict/name``) of ``PuzzleValidator/certify(_:rules:)`` unless it is valid, in which
    /// case the candidate is accepted. The maker must draw only from the generator it is given.
    ///
    /// Cost: at most Σ attempts maker calls and certifications; each certification is bounded by the band's node
    /// budget. The same manifest, rules and maker always give the same generation.
    ///
    /// - Throws: `.exhausted(index:attempts:rejections:)` for the first level with no accepted attempt;
    ///   `.catalog(error)` when the catalog refuses the levels (for example a manifest id that is not a lowercase
    ///   slug).
    public static func generate<R: PuzzleRules>(
        _ manifest: LevelManifest, rules: R,
        make: (inout SeededRandom, _ band: Int, _ index: Int, _ previous: PuzzleLevel<R>?) -> LevelCandidate<R>?
    ) throws(LevelPipelineError) -> LevelGeneration<R> {
        var levels: [GeneratedLevel<R>] = []
        levels.reserveCapacity(manifest.levelCount)
        var totals: [String: Int] = [:]
        var seen: Set<String> = []
        var previous: PuzzleLevel<R>? = nil
        var index: Int = 0
        for (b, band) in manifest.bands.enumerated() {
            for _ in 0..<band.count {
                let levelSeed: UInt64 = manifest.levelSeed(index)
                var rejections: [String: Int] = [:]
                var accepted: GeneratedLevel<R>? = nil
                for k in 0..<band.attempts {
                    var rng: SeededRandom = SeededRandom(seed: SeedDerivation.derive(levelSeed, index: UInt64(k)))
                    guard let candidate = make(&rng, b, index, previous) else {
                        rejections["noCandidate", default: 0] += 1
                        continue
                    }
                    let level: PuzzleLevel<R>
                    do {
                        level = try PuzzleLevel<R>(rulesID: rules.rulesID, start: candidate.start,
                                                   solution: candidate.solution, uniqueness: band.uniqueness,
                                                   budget: band.budget, seed: levelSeed)
                    } catch {
                        rejections["invalidLevel", default: 0] += 1
                        continue
                    }
                    let key: String = level.contentKey
                    if seen.contains(key) {
                        rejections["duplicate", default: 0] += 1
                        continue
                    }
                    let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: rules)
                    guard certificate.isValid else {
                        rejections[certificate.verdict.name, default: 0] += 1
                        continue
                    }
                    seen.insert(key)
                    accepted = GeneratedLevel(level: level, certificate: certificate, band: b, index: index,
                                              attempts: k + 1)
                    break
                }
                guard let generated = accepted else {
                    throw .exhausted(index: index, attempts: band.attempts, rejections: rejections)
                }
                for (reason, count) in rejections { totals[reason, default: 0] += count }
                levels.append(generated)
                previous = generated.level
                index += 1
            }
        }
        var entries: [PuzzleCatalogEntry<R>] = []
        entries.reserveCapacity(levels.count)
        for generated in levels {
            guard let difficulty = PuzzleDifficulty(certificate: generated.certificate) else {
                // Unreachable: a valid certificate always has a shortest length; refused rather than trusted.
                throw .catalog(.plan("difficulty"))
            }
            entries.append(PuzzleCatalogEntry(level: generated.level, difficulty: difficulty))
        }
        let catalog: PuzzleCatalog<R>
        do {
            catalog = try PuzzleCatalog(id: manifest.id, entries: entries)
        } catch {
            throw .catalog(error)
        }
        return LevelGeneration(manifest: manifest, levels: levels, rejections: totals, catalog: catalog)
    }
}
