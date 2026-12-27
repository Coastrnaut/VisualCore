// SnowflakeFoundryCurriculum — feature R03-G24-03 T-R03G2403-016, 032, 042 (agent B) (FR-R03G2403-001, -003, -009,
// -010, -011, -012; contracts compiler.md and catalog-resource.md of
// specs/r03-g24-03-procedural-level-compiler-and-autho/contracts). The curriculum of Snowflake Foundry: the teaching
// ideas, the band shapes, the authored recipes (band, position, idea, note and the search index that finds the level;
// `SnowflakeFoundryCompiler` builds every level), the checked manifest, the compiled catalog of 100 entries, its digest
// and its stored JSON resource. Modelled on Phase Garden's curriculum (R03-G21-03).
//
// Manifest checks (in this order; the first bad value throws): id a lowercase slug of 1 … 64 characters
// (`manifest("id")`); then the shared `CurriculumManifestCheck` with 5 bands and 2 recipes per band: 5 shapes
// (`manifest("shapes")`), 10 recipes (`manifest("authored")`); per shape in band order (`shape(band:reason:)`, reason
// the field name): name 1 … 32 characters; bounds within 1 … 6; seeds within 1 … 3; ticks within 1 … 8; growth 0 … 126;
// prelocked sorted, distinct, within 0 … 5, at most 5; mostLocked within prelocked.count … 5; walk within 1 … 12; moves
// within 1 … 6; slack 0 … 10; attempts 1 … 10,000; ideas non-empty. Per recipe in order (`recipe(index:reason:)`): band
// = index / 2, position = index mod 2, note 1 … 80 characters, search 0 … 9,999. A budget is moves + slack, at most 16,
// so it needs no check against the level's 40. Whether a recipe's level exists and teaches its idea is the compiler's
// authored check.
//
// Stored form (schema 1): the shared `CurriculumDocument` encoded with `CanonicalJSON.encoder` (sorted keys, no
// whitespace) plus one LF. An entry holds `attempt`, `authored`, `band`, `contrast` ({move {dial, value}, reason: the
// judgement's `canonicalText`}), `idea` and `note` (absent when nil), `ideas` (sorted raw values), `index`, `level`
// (the level's own canonical JSON object as a `StoredJSONValue`, so its fingerprint survives a round trip),
// `moveCount`, `moves` ([{dial, value}]), `palette`, `repairs`, `slot`, `solutionCount`, `target` (six digits), `tier`,
// `variety`, `work` and `world`. No certificate and no key are stored. The digest is `CurriculumText.catalogDigest`
// over one line per entry: "<stored level fingerprint> <moveCount> <target line>".
//
// Decode order (`CurriculumDocument.decodeCatalog`; the first failure wins; every refusal is `resource` unless named):
// S0 bytes that are no catalog document; S1 another schema (`schema(n)`); S2 another catalog id; S3 not 100 entries; S4
// a band without exactly 20 entries or an entry outside the band of its position; S5 an index other than the position
// or a level id other than sf-NNN of it; then per entry S6 a level its own decoder refuses, S7 a flagged level, S8 a
// target that is no board, S9 a target that does not grow the form, S10 edits whose replay misses the target, S11 a
// wrong move count, S12 a budget below the moves, S13 an unknown idea, a contrast that is not the target's first
// breaking edit with its judgement, a witness the replay refuses, a wrong authored flag, or an idea or note out of
// place; then S14 a geometry key or "sf-key" fingerprint shared by two entries; last S15 another digest (`digest`).
// Uniqueness, taught ideas, band shapes, order, world, tier, variety and the construction fields are proven by the host
// tests, not at load. Sets serve membership only; no clock, no random source, no file input but the bundled resource.

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum, introduced two per band in this order (band index 0 … 4): `lock`, `freeze` 0;
/// `twin`, `thaw` 1; `facet`, `crowd` 2; `long`, `trio` 3; `wide`, `hexad` 4.
///
/// Range: the ten cases. Stored as the raw value (the case name). Cost: O(1). Deterministic.
public enum SnowflakeFoundryIdea: String, Sendable, Codable, CaseIterable {
    /// The level has a locked dial.
    case lock
    /// The witness sets some dial to 1 (freeze).
    case freeze
    /// The level has 2 or more seeds.
    case twin
    /// A non-seed ice cell thaws in the target run.
    case thaw
    /// The mould is irregular: not all six bounds are equal.
    case facet
    /// Dial 3 or 4 (four or five ice neighbours) is free.
    case crowd
    /// The growth has 6 or more ticks.
    case long
    /// The level has 3 seeds.
    case trio
    /// Some bound is 5 or more.
    case wide
    /// Dial 5 (six ice neighbours) is free.
    case hexad
}

/// The shape of a difficulty band: what its generated levels draw and what the band accepts.
///
/// Ranges (checked by the manifest in this order; see the file header): name 1 … 32 characters, bounds within 1 … 6,
/// seeds within 1 … 3, ticks within 1 … 8, growth 0 … 126, prelocked sorted and distinct within 0 … 5 (at most 5),
/// mostLocked prelocked.count … 5, walk within 1 … 12, moves within 1 … 6, slack 0 … 10, attempts 1 … 10,000, ideas
/// non-empty. Cost: O(1) to create. Deterministic.
public struct SnowflakeFoundryBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The drawn range of the facet bounds, within 1 … 6.
    public let bounds: ClosedRange<Int>
    /// Whether one drawn bound serves all six facets (true) or every facet draws its own (false).
    public let regular: Bool
    /// The drawn seed count range, within 1 … 3.
    public let seeds: ClosedRange<Int>
    /// The drawn tick range, within 1 … 8.
    public let ticks: ClosedRange<Int>
    /// The growth floor: the least number of target cells beyond the seeds, 0 … 126.
    public let growth: Int
    /// The dials locked at their hidden values before the counter, sorted and distinct, each 0 … 5, at most 5.
    public let prelocked: [Int]
    /// The most locked dials after the lock repair, prelocked.count … 5.
    public let mostLocked: Int
    /// The walk length range of the start, within 1 … 12 edits.
    public let walk: ClosedRange<Int>
    /// The accepted fewest-edit counts, within 1 … 6.
    public let moves: ClosedRange<Int>
    /// The extra edits of each level's budget (budget = moves + slack), 0 … 10.
    public let slack: Int
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int
    /// The ideas the band introduces, first the one of authored position 0; a label (non-empty), not a gate.
    public let ideas: [SnowflakeFoundryIdea]

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(1). Deterministic.
    public init(name: String, bounds: ClosedRange<Int>, regular: Bool, seeds: ClosedRange<Int>,
                ticks: ClosedRange<Int>, growth: Int, prelocked: [Int], mostLocked: Int, walk: ClosedRange<Int>,
                moves: ClosedRange<Int>, slack: Int, attempts: Int, ideas: [SnowflakeFoundryIdea]) {
        self.name = name
        self.bounds = bounds
        self.regular = regular
        self.seeds = seeds
        self.ticks = ticks
        self.growth = growth
        self.prelocked = prelocked
        self.mostLocked = mostLocked
        self.walk = walk
        self.moves = moves
        self.slack = slack
        self.attempts = attempts
        self.ideas = ideas
    }
}

/// An authored teaching level: its band and position, the idea it teaches, its note and the search index k of the
/// attempt seed `derive(derive(seed, 1000 + 2 · band + position), k)` that finds it. The level itself is not stored:
/// ``SnowflakeFoundryCompiler`` builds it from the search index.
///
/// Ranges (checked by the manifest): band 0 … 4 and position 0 … 1 in band order (recipe i has band i / 2 and position
/// i mod 2), note 1 … 80 characters, search 0 … 9,999. Cost: O(1) to create. Deterministic.
public struct SnowflakeFoundryRecipe: Sendable, Equatable {
    /// The band index, 0 … 4.
    public let band: Int
    /// The position in the band, 0 or 1.
    public let position: Int
    /// The idea the level teaches (position 0 the band's first idea, position 1 its second).
    public let idea: SnowflakeFoundryIdea
    /// The one-line teaching note, 1 … 80 characters.
    public let note: String
    /// The search index k of the level's attempt seed, 0 … 9,999.
    public let search: Int

    /// The recipe of the given values, unchecked (the manifest checks it). Cost: O(1). Deterministic.
    public init(band: Int, position: Int, idea: SnowflakeFoundryIdea, note: String, search: Int) {
        self.band = band
        self.position = position
        self.idea = idea
        self.note = note
        self.search = search
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g24.curriculum`.
///
/// Range: the seven cases; they carry the failures of the shared manifest check, band filler and catalog decoder.
/// Cost: O(1). Deterministic.
public enum SnowflakeFoundryCurriculumError: ReasonCodedError, Sendable, Equatable, CurriculumFillFailure,
                                             CurriculumStoreFailure {
    /// The manifest itself: "id" (not a slug of 1 … 64 characters), "shapes" (not 5) or "authored" (not 10); from the
    /// compiler "variety" for a catalog index outside the plan.
    case manifest(String)
    /// A band shape (band index 0 … 4) and its first field out of range; from the compiler "band" for a band outside
    /// the manifest and "position" for a slot or index outside a band.
    case shape(band: Int, reason: String)
    /// An authored recipe (0-based index) and the field or check that refused it: "band", "position", "note",
    /// "search", or from the compiler a rejection reason such as "bare", or "idea".
    case recipe(index: Int, reason: String)
    /// A generated level (0-based catalog index) without an accepted attempt, with that level's rejection counts by
    /// reason. No partial catalog is returned.
    case exhausted(band: Int, level: Int, rejections: [String: Int])
    /// A stored catalog with another schema (the value found).
    case schema(Int)
    /// A stored catalog whose digest differs from the digest of its entries.
    case digest
    /// A missing, unreadable or malformed stored catalog (every other refusal of the file header).
    case resource

    /// The stable reason code of every refusal: "r3-g24.curriculum". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g24.curriculum" }
}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
///
/// Range: only checked values (see the file header). Cost: O(1) to read. Deterministic.
public struct SnowflakeFoundryCurriculumManifest: Sendable, Equatable {
    /// Levels per band: 20. Cost: O(1). Deterministic.
    public static let perBand: Int = 20
    /// Authored levels at the start of each band: 2. Cost: O(1). Deterministic.
    public static let authoredPerBand: Int = 2
    /// The number of bands: 5. Cost: O(1). Deterministic.
    public static let bandCount: Int = 5
    /// The longest teaching note: 80 characters. Cost: O(1). Deterministic.
    public static let maxNoteLength: Int = 80
    /// The longest manifest id: 64 characters. Cost: O(1). Deterministic.
    public static let maxIDLength: Int = 64
    /// The most lock repair rounds per candidate: 5. Cost: O(1). Deterministic.
    public static let maxRepairs: Int = 5
    /// The id of the level every duplicate fingerprint is taken at: "sf-key". Cost: O(1). Deterministic.
    public static let keyID: String = "sf-key"
    /// The id of the carrier level the start is walked on: "sf-walk". Cost: O(1). Deterministic.
    public static let walkID: String = "sf-walk"

    /// The budget of the "sf-key" and "sf-walk" levels: 40 (`SnowflakeFoundryLevel.maxBudget`).
    static let keyBudget: Int = SnowflakeFoundryLevel.maxBudget
    /// The longest band name: 32 characters.
    static let maxNameLength: Int = 32
    /// The bounds of a facet bound: 1 … 6.
    static let boundBounds: ClosedRange<Int> = 1...SnowflakeFoundryLevel.maxBound
    /// The bounds of a seed count: 1 … 3.
    static let seedBounds: ClosedRange<Int> = 1...SnowflakeFoundryLevel.maxSeeds
    /// The bounds of a tick count: 1 … 8.
    static let tickBounds: ClosedRange<Int> = 1...SnowflakeFoundryLevel.maxTicks
    /// The bounds of a growth floor: 0 … 126 (the largest mould without its one seed).
    static let growthBounds: ClosedRange<Int> = 0...(SnowflakeFoundryLevel.maxCells - 1)
    /// The most locked dials: 5 (one dial stays free).
    static let maxLocked: Int = SnowflakeFoundryLevel.maxLocked
    /// The bounds of a walk length: 1 … 12.
    static let walkBounds: ClosedRange<Int> = 1...12
    /// The bounds of a fewest-edit count: 1 … 6 (one edit per dial).
    static let moveBounds: ClosedRange<Int> = 1...SnowflakeFoundryLevel.dialCount
    /// The bounds of a slack: 0 … 10.
    static let slackBounds: ClosedRange<Int> = 0...10
    /// The bounds of the attempts per generated level: 1 … 10,000.
    static let attemptBounds: ClosedRange<Int> = 1...10_000
    /// The bounds of a search index: 0 … 9,999.
    static let searchBounds: ClosedRange<Int> = 0...9_999

    /// The catalog id, a lowercase slug of 1 … 64 characters ("snowflake-foundry" for the standard manifest).
    public let id: String
    /// The seed every level and attempt seed derives from (any 64-bit value).
    public let seed: UInt64
    /// The 5 band shapes in band order.
    public let shapes: [SnowflakeFoundryBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [SnowflakeFoundryRecipe]

    /// A checked manifest (see the file header for the ranges and their order).
    ///
    /// Range: any values; every seed is valid. Cost: O(shapes + recipes), no level is built. Deterministic.
    /// - Throws: the first ``SnowflakeFoundryCurriculumError`` (`manifest`, `shape` or `recipe`) in that order.
    public init(id: String, seed: UInt64, shapes: [SnowflakeFoundryBandShape],
                authored: [SnowflakeFoundryRecipe]) throws(SnowflakeFoundryCurriculumError) {
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else { throw .manifest("id") }
        // The shared check visits the recipes in order and stops at the first problem, so a counter indexes them.
        var next: Int = 0
        try CurriculumManifestCheck.validate(
            shapes: shapes, authored: authored, bandCount: Self.bandCount, authoredPerBand: Self.authoredPerBand,
            as: SnowflakeFoundryCurriculumError.self, shapeProblem: Self.shapeProblem,
            recipeProblem: { (recipe: SnowflakeFoundryRecipe) -> String? in
                let index: Int = next
                next += 1
                return Self.recipeProblem(recipe, index: index)
            })
        self.id = id
        self.seed = seed
        self.shapes = shapes
        self.authored = authored
    }

    /// The first out-of-range field of `shape` in the order of the file header, or nil. Cost: O(1). Deterministic.
    static func shapeProblem(_ shape: SnowflakeFoundryBandShape) -> String? {
        if shape.name.isEmpty || shape.name.count > maxNameLength { return "name" }
        if !CurriculumText.isWithin(shape.bounds, boundBounds) { return "bounds" }
        if !CurriculumText.isWithin(shape.seeds, seedBounds) { return "seeds" }
        if !CurriculumText.isWithin(shape.ticks, tickBounds) { return "ticks" }
        if !growthBounds.contains(shape.growth) { return "growth" }
        if !isLockList(shape.prelocked) { return "prelocked" }
        if shape.mostLocked < shape.prelocked.count || shape.mostLocked > maxLocked { return "mostLocked" }
        if !CurriculumText.isWithin(shape.walk, walkBounds) { return "walk" }
        if !CurriculumText.isWithin(shape.moves, moveBounds) { return "moves" }
        if !slackBounds.contains(shape.slack) { return "slack" }
        if !attemptBounds.contains(shape.attempts) { return "attempts" }
        if shape.ideas.isEmpty { return "ideas" }
        return nil
    }

    /// Whether `dials` is a lock list: strictly ascending, each 0 … 5, at most 5 entries. Cost: O(dials).
    private static func isLockList(_ dials: [Int]) -> Bool {
        guard dials.count <= maxLocked else { return false }
        var last: Int = -1
        for dial in dials {
            guard dial > last, dial < SnowflakeFoundryLevel.dialCount else { return false }
            last = dial
        }
        return true
    }

    /// The first refused field of the recipe at `index` of `authored`: "band" (other than index / 2), "position"
    /// (other than index mod 2), "note" (not 1 … 80 characters), "search" (outside 0 … 9,999), or nil.
    /// Cost: O(note length). Deterministic.
    static func recipeProblem(_ recipe: SnowflakeFoundryRecipe, index: Int) -> String? {
        if recipe.band != index / authoredPerBand { return "band" }
        if recipe.position != index % authoredPerBand { return "position" }
        if recipe.note.isEmpty || recipe.note.count > maxNoteLength { return "note" }
        if !searchBounds.contains(recipe.search) { return "search" }
        return nil
    }
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its hidden rule, fewest-edit witness, ideas, contrast, teaching tag
/// and variety.
///
/// Invariants of a compiled entry: the level's id is sf-NNN of `index` and its budget moves + slack; `band` is
/// index / 20, `world` index / 10 + 1 and `tier` the world; `solutionCount` is 1; `idea` and `note` are present exactly
/// when `authored`. The initializer checks nothing. Cost: O(1) to create. Deterministic.
public struct SnowflakeFoundryCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99.
    public let index: Int
    /// The band index, 0 … 4.
    public let band: Int
    /// The archived world, 1 … 10: index / 10 + 1.
    public let world: Int
    /// The complexity tier, equal to the world.
    public let tier: Int
    /// The generation position: 0 or 1 authored, the filler position 2 … 19 generated, whatever the place in the band.
    public let slot: Int
    /// The accepted 0-based attempt of a generated level, or the authored recipe's search index k.
    public let attempt: Int
    /// Whether the level is one of its band's two authored levels.
    public let authored: Bool
    /// The idea an authored level teaches; nil for a generated level.
    public let idea: SnowflakeFoundryIdea?
    /// The teaching note of an authored level, 1 … 80 characters; nil for a generated level.
    public let note: String?
    /// The stored level (id sf-NNN, the walked start, budget moves + slack).
    public let level: SnowflakeFoundryLevel
    /// The hidden rule: the one solving rule of the level.
    public let target: SnowflakeFoundryRule
    /// The witness edits from the start to the target, dial ascending, 1 … 6.
    public let moves: [SnowflakeFoundryEdit]
    /// The ideas the level uses with its witness (membership only).
    public let ideas: Set<SnowflakeFoundryIdea>
    /// The target's first listed edit after which the form is no longer grown, with its judgement.
    public let contrast: SnowflakeFoundryContrast
    /// The lock repair rounds of the level's construction, 0 … 5.
    public let repairs: Int
    /// The number of solving rules of the free dials: 1 for every catalog level.
    public let solutionCount: Int
    /// The solver's visited search nodes, 1 … 1,093.
    public let work: Int
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner` (kept out of the digest).
    public let variety: [String: Double]

    /// The entry of the given values, unchecked (the compiler and the decoder build checked ones). Cost: O(1).
    /// Deterministic.
    public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
                idea: SnowflakeFoundryIdea?, note: String?, level: SnowflakeFoundryLevel,
                target: SnowflakeFoundryRule, moves: [SnowflakeFoundryEdit], ideas: Set<SnowflakeFoundryIdea>,
                contrast: SnowflakeFoundryContrast, repairs: Int, solutionCount: Int, work: Int, palette: String,
                variety: [String: Double]) {
        self.index = index
        self.band = band
        self.world = world
        self.tier = tier
        self.slot = slot
        self.attempt = attempt
        self.authored = authored
        self.idea = idea
        self.note = note
        self.level = level
        self.target = target
        self.moves = moves
        self.ideas = ideas
        self.contrast = contrast
        self.repairs = repairs
        self.solutionCount = solutionCount
        self.work = work
        self.palette = palette
        self.variety = variety
    }

    /// The fewest edit count, `moves.count`, 1 … 6. Cost: O(1). Deterministic.
    public var moveCount: Int { moves.count }

    /// The stored witness as `SnowflakeFoundryReplay.verify` takes it: no certificate (the stored form keeps none) and
    /// `contradictsFlag` the level's flag. Cost: O(1). Deterministic.
    var witness: SnowflakeFoundryWitness {
        SnowflakeFoundryWitness(target: target, moves: moves, changedEntries: moves.count,
                                solutionCount: solutionCount, work: work, contrast: contrast, certificate: nil,
                                contradictsFlag: level.certifiedImpossible)
    }
}

/// The compiled catalog of 100 moulds: id, seed, entries in catalog order and the rejection totals of the compilation;
/// its digest and its stored form.
///
/// Range: any values (``decode(_:)`` and the compiler produce checked ones). Cost: O(1) to create. Deterministic.
public struct SnowflakeFoundryCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1. Cost: O(1). Deterministic.
    public static let schema: Int = 1
    /// The resource name in the module bundle, extension "json". Cost: O(1). Deterministic.
    public static let resourceName: String = "SnowflakeFoundryCurriculum"
    /// The level id prefix: "sf" (ids sf-001 … sf-100).
    static let idPrefix: String = "sf"

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [SnowflakeFoundryCurriculumEntry]
    /// The rejected generated attempts by reason, summed over the compilation.
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1). Deterministic.
    public init(id: String, seed: UInt64, entries: [SnowflakeFoundryCurriculumEntry], rejections: [String: Int]) {
        self.id = id
        self.seed = seed
        self.entries = entries
        self.rejections = rejections
    }

    /// `CurriculumText.catalogDigest` of the id and, per entry in order, "<level fingerprint> <moveCount> <target
    /// line>": 64 lowercase hex characters. Notes, tags, variety and construction fields are outside the digest.
    ///
    /// Range: any catalog (an empty one hashes its id alone). Cost: O(entries · level size). Deterministic.
    public var digest: String {
        CurriculumText.catalogDigest(id: id, entries: entries, line: Self.digestLine)
    }

    /// The digest line of `entry` without its LF, for example "<fingerprint> 1 101002". Cost: O(level size).
    static func digestLine(_ entry: SnowflakeFoundryCurriculumEntry) -> String {
        entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line
    }

    /// The world of catalog index `index`: index / 10 + 1. Cost: O(1).
    static func world(of index: Int) -> Int {
        index / 10 + 1
    }

    /// Whether catalog index `index` holds an authored level: index mod 20 < 2. Cost: O(1).
    static func isAuthored(_ index: Int) -> Bool {
        index % SnowflakeFoundryCurriculumManifest.perBand < SnowflakeFoundryCurriculumManifest.authoredPerBand
    }

    /// The stored form: a `CurriculumDocument` of schema 1 encoded by `CanonicalJSON.encoder`, then one LF.
    ///
    /// Range: any catalog. Cost: O(size). Deterministic and identical on every platform.
    public func encoded() -> Data {
        var stored: [StoredEntry] = []
        stored.reserveCapacity(entries.count)
        for entry in entries { stored.append(StoredEntry(entry)) }
        let document: CurriculumDocument<StoredEntry> = CurriculumDocument<StoredEntry>(
            schema: Self.schema, id: id, seed: seed, entries: stored, rejections: rejections, digest: digest)
        return document.encoded(using: CanonicalJSON.encoder)
    }

    /// Decodes and checks a stored catalog in the order S0 … S15 of the file header; the first failure wins.
    ///
    /// Range: any bytes. Cost: two JSON parses and, per entry, one level decode, one witness replay, one contrast scan
    /// of at most 12 judgements and one geometry key of 12 images; no solve. Deterministic.
    /// - Throws: ``SnowflakeFoundryCurriculumError/resource``, ``SnowflakeFoundryCurriculumError/schema(_:)`` or
    ///   ``SnowflakeFoundryCurriculumError/digest``.
    public static func decode(_ data: Data) throws(SnowflakeFoundryCurriculumError) -> SnowflakeFoundryCurriculum {
        try CurriculumDocument<StoredEntry>.decodeCatalog(
            data, schema: schema, as: SnowflakeFoundryCurriculumError.self,
            build: { (document: CurriculumDocument<StoredEntry>) throws(SnowflakeFoundryCurriculumError)
                -> SnowflakeFoundryCurriculum in
                try SnowflakeFoundryCurriculum.built(document)
            },
            digest: { (catalog: SnowflakeFoundryCurriculum) -> String in catalog.digest })
    }

    /// Loads and checks the bundled catalog of the module.
    ///
    /// Range: the bundled resource. Cost: one file read and ``decode(_:)`` (at most 1.0 s in a debug host build).
    /// Deterministic for a given resource.
    /// - Throws: ``SnowflakeFoundryCurriculumError/resource`` when the resource is missing or unreadable, else the
    ///   error of ``decode(_:)``.
    public static func load() throws(SnowflakeFoundryCurriculumError) -> SnowflakeFoundryCurriculum {
        try decode(try resourceBytes())
    }

    /// The bytes of the bundled resource, unchecked. Cost: one file read.
    /// - Throws: ``SnowflakeFoundryCurriculumError/resource`` when the resource is missing or unreadable.
    static func resourceBytes() throws(SnowflakeFoundryCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }

    /// Whether no geometry key and no "sf-key" fingerprint (`SnowflakeFoundryCompiler.seenKeys(of:)`) is shared by two
    /// of `entries` (step S14). Cost: one geometry key and one fingerprint per entry. Deterministic.
    static func hasDistinctKeys(_ entries: [SnowflakeFoundryCurriculumEntry]) -> Bool {
        var keys: Set<String> = []
        var fingerprints: Set<String> = []
        for entry in entries {
            let seen: (key: String, fingerprint: String) = SnowflakeFoundryCompiler.seenKeys(of: entry.level)
            guard keys.insert(seen.key).inserted, fingerprints.insert(seen.fingerprint).inserted else { return false }
        }
        return true
    }

    // MARK: Decode steps

    /// The catalog of a decoded document: steps S2 … S14 of the file header. Every refusal is `resource`.
    private static func built(_ document: CurriculumDocument<StoredEntry>) throws(SnowflakeFoundryCurriculumError)
        -> SnowflakeFoundryCurriculum {
        // S2
        guard document.id == SnowflakeFoundryCurriculumManifest.standardID else { throw .resource }
        // S3 … S5, before any level is decoded
        try checkPlaces(document.entries)
        // S6 … S13
        var entries: [SnowflakeFoundryCurriculumEntry] = []
        entries.reserveCapacity(document.entries.count)
        for stored in document.entries { entries.append(try stored.entry()) }
        // S14
        guard hasDistinctKeys(entries) else { throw .resource }
        return SnowflakeFoundryCurriculum(id: document.id, seed: document.seedValue, entries: entries,
                                          rejections: document.rejections)
    }

    /// S3 (100 entries), S4 (20 per band, each entry in the band of its position) and S5 (index and level id of the
    /// position). Cost: O(entries). Deterministic.
    private static func checkPlaces(_ stored: [StoredEntry]) throws(SnowflakeFoundryCurriculumError) {
        let perBand: Int = SnowflakeFoundryCurriculumManifest.perBand
        guard stored.count == SnowflakeFoundryCurriculumManifest.bandCount * perBand else { throw .resource }
        // With 100 entries in place, each in band position / 20, every band holds exactly 20.
        for position in 0..<stored.count where stored[position].band != position / perBand { throw .resource }
        for position in 0..<stored.count {
            guard stored[position].index == position,
                  storedID(stored[position].level) == CurriculumText.levelID(prefix: idPrefix, index: position) else {
                throw .resource
            }
        }
    }

    /// The `id` string of a stored level object, or nil. Cost: O(1).
    private static func storedID(_ level: StoredJSONValue) -> String? {
        guard case .object(let fields) = level, let value = fields["id"], case .string(let id) = value else {
            return nil
        }
        return id
    }

    /// The rule of a stored target line: one ASCII decimal digit per dial, exactly six; else nil. Cost: O(line).
    private static func rule(line: String) -> SnowflakeFoundryRule? {
        guard line.utf8.count == SnowflakeFoundryLevel.dialCount else { return nil }
        var dials: [Int] = []
        for byte in line.utf8 {
            guard byte >= 0x30, byte <= 0x39 else { return nil }
            dials.append(Int(byte) - 0x30)
        }
        return SnowflakeFoundryRule(dials: dials)
    }

    // MARK: Stored form

    /// The stored contrast: the edit from the target and the `canonicalText` of the judgement after it.
    struct StoredContrast: Codable, Sendable, Equatable {
        /// The edit from the target.
        let move: SnowflakeFoundryEdit
        /// The judgement's canonical text, for example "missing:1.-2".
        let reason: String
    }

    /// The stored entry (the keys of the file header; `idea` and `note` absent when nil).
    struct StoredEntry: Codable, Sendable {
        let attempt: Int
        let authored: Bool
        let band: Int
        let contrast: StoredContrast
        let idea: String?
        let ideas: [String]
        let index: Int
        let level: StoredJSONValue
        let moveCount: Int
        let moves: [SnowflakeFoundryEdit]
        let note: String?
        let palette: String
        let repairs: Int
        let slot: Int
        let solutionCount: Int
        let target: String
        let tier: Int
        let variety: [String: Double]
        let work: Int
        let world: Int

        /// The stored form of `entry`.
        init(_ entry: SnowflakeFoundryCurriculumEntry) {
            attempt = entry.attempt
            authored = entry.authored
            band = entry.band
            contrast = StoredContrast(move: entry.contrast.move, reason: entry.contrast.reason.canonicalText)
            idea = entry.idea?.rawValue
            var names: [String] = []
            for used in entry.ideas { names.append(used.rawValue) }
            ideas = names.sorted()
            index = entry.index
            level = StoredJSONValue(trustedJSON: entry.level.canonicalData())
            moveCount = entry.moveCount
            moves = entry.moves
            note = entry.note
            palette = entry.palette
            repairs = entry.repairs
            slot = entry.slot
            solutionCount = entry.solutionCount
            target = entry.target.line
            tier = entry.tier
            variety = entry.variety
            work = entry.work
            world = entry.world
        }

        /// The entry after steps S6 … S13 of the file header. Every refusal is `resource`. Cost: one level decode, one
        /// replay and at most 14 judgements. Deterministic.
        func entry() throws(SnowflakeFoundryCurriculumError) -> SnowflakeFoundryCurriculumEntry {
            // S6
            let decoded: SnowflakeFoundryLevel
            do {
                decoded = try SnowflakeFoundryLevel.decode(CanonicalJSON.data(level))
            } catch {
                throw .resource
            }
            // S7
            guard !decoded.certifiedImpossible else { throw .resource }
            // S8
            let puzzle: SnowflakeFoundryPuzzle = SnowflakeFoundryPuzzle(level: decoded)
            guard let rule = SnowflakeFoundryCurriculum.rule(line: target), puzzle.isBoard(rule) else {
                throw .resource
            }
            // S9
            guard puzzle.isSolved(rule) else { throw .resource }
            // S10
            guard let reached = PuzzleReplay.replayed(puzzle, moves: moves, from: decoded.startRule),
                  reached == rule else { throw .resource }
            // S11
            guard moveCount == moves.count else { throw .resource }
            // S12
            guard decoded.budget >= moveCount else { throw .resource }
            // S13
            var used: Set<SnowflakeFoundryIdea> = []
            for name in ideas {
                guard let known = SnowflakeFoundryIdea(rawValue: name) else { throw .resource }
                used.insert(known)
            }
            var tag: SnowflakeFoundryIdea? = nil
            if let idea {
                guard let known = SnowflakeFoundryIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            guard let breaking = SnowflakeFoundrySolver.contrast(decoded, target: rule),
                  breaking.move == contrast.move,
                  breaking.reason.canonicalText == contrast.reason else { throw .resource }
            let entry: SnowflakeFoundryCurriculumEntry = SnowflakeFoundryCurriculumEntry(
                index: index, band: band, world: world, tier: tier, slot: slot, attempt: attempt, authored: authored,
                idea: tag, note: note, level: decoded, target: rule, moves: moves, ideas: used, contrast: breaking,
                repairs: repairs, solutionCount: solutionCount, work: work, palette: palette, variety: variety)
            guard SnowflakeFoundryReplay.verify(decoded, witness: entry.witness) else { throw .resource }
            guard authored == SnowflakeFoundryCurriculum.isAuthored(index), (tag != nil) == authored,
                  (note != nil) == authored else { throw .resource }
            return entry
        }
    }
}
