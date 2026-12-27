// MoireObservatoryCurriculum — feature R03-G22-03 T-R03G2203-007, -024 and -032 (agent A) (FR-R03G2203-001, -003, -010,
// -012; SC-R03G2203-009; spec "Band shapes", "Ideas"; data-model.md; contracts/compiler.md and catalog-resource.md of
// specs/r03-g22-03-procedural-level-compiler-and-autho). The curriculum of Moire Observatory: the teaching ideas, the
// band shapes, the authored recipes (band, position, idea, note and the search index that finds the level;
// `MoireObservatoryCompiler` builds every level), the checked manifest, the compiled catalog of 100 entries, its digest
// and its stored JSON resource. Modelled on Phase Garden's curriculum (R03-G21-03).
//
// Manifest checks (in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64 characters
// (`manifest("id")`); then the shared `CurriculumManifestCheck` with 5 bands and 2 authored recipes per band: exactly 5
// shapes (`manifest("shapes")`), exactly 10 recipes (`manifest("authored")`); per shape, in band order
// (`shape(band:reason:)`, reason the field name): name 1 … 32 characters; layers 2 … 4; prelocked max(0, layers − 3) …
// layers − 1 (at most three free layers); mostLocked prelocked … layers − 1; sides within 4 … 12; periods within 3 … 6
// (period 2 has no unaliased rotation); targets within 1 … 8; mostAllowance 0 … 8; mostForbidden 0 … 8; moves within
// 1 … 40; slack 0 … 10 and moves.upperBound + slack ≤ 40; attempts 1 … 10,000; ideas non-empty. Each test reads one
// field (prelocked and mostLocked also the already checked layers and prelocked, slack the already checked moves), so a
// shape valid but for one field reports that field. Per recipe, in order (`recipe(index:reason:)`): band = index / 2
// ("band"); position = index mod 2 ("position"); note 1 … 80 characters ("note"); search 0 … 9,999 ("search"). Whether
// the recipe's level exists and teaches its idea is the compiler's `checkAuthored`.
//
// Stored form (schema 1, contracts/catalog-resource.md): the shared `CurriculumDocument` encoded with
// `CanonicalJSON.encoder` (sorted keys, no whitespace) plus one LF. An entry holds `attempt`, `authored`, `band`,
// `contrast` ({move {dial, layer, value}, reason}: the edit and the judgement's `canonicalText`), `idea` and `note`
// (absent when nil), `index`, `level` (the level's own canonical JSON object as a `StoredJSONValue`, so its fingerprint
// survives a round trip), `moveCount`, `moves` (the witness edits in order), `palette`, `repairs`, `slot`,
// `solutionCount`, `target` (the hidden setting's `MoireSetting.line`), `tier`, `variety` (JSON numbers), `work` and
// `world`. No certificate and no geometry key are stored. The digest is `CurriculumText.catalogDigest` with one line
// "<stored level fingerprint> <moveCount> <target line>" per entry; the variety is outside it.
//
// Decode order (`CurriculumDocument.decodeCatalog`; data-model.md §Decoder): bytes that are not a catalog document →
// `resource`; (S1) a schema other than 1 → `schema(n)`; then, every refusal `resource`: (S2) a catalog id other than
// "moire-observatory"; (S3) an entry count other than 100; (S4) a band with other than 20 entries, or an entry whose
// band is not its position / 20; (S5) an index out of place or a level id other than mo-NNN of its position; then per
// entry: (S6) a level that `MoireObservatoryLevel.decode` refuses; (S7) a level marked `certifiedImpossible`; (S8) a
// target that is no board of the level or does not reveal; (S9) edits whose replay from the start (`PuzzleReplay
// .replayed`, which refuses an illegal edit) does not reach the target; (S10) a `moveCount` other than the number of
// edits; (S11) a budget below the moves; an unknown idea; a contrast other than the target's first breaking edit and
// its judgement; a witness that `MoireObservatoryReplay.verify` refuses, its changed entries recomputed as the number
// of dials in which target and start differ, so a padded witness is refused; an `authored` flag other than (index mod
// 20 < 2) or an idea and note not present exactly when authored; then over the catalog (S12) a geometry key or "mo-key"
// fingerprint (`MoireObservatoryCompiler.seenKeys(of:)`) shared by two entries; last (S13) a stored digest that differs
// from the recomputed one → `digest`. No solve runs. Not re-checked at load: uniqueness, ideas, tags, notes, band
// order, world, tier, variety, attempts, repairs and rejections (the host tests prove them). Integers and fixed strings
// only; no clock, no random source, no file input but the bundled resource; sets serve membership only.

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum (spec "Ideas"), introduced two per band in this order: `turn`, `slide` | `trio`,
/// `veil` | `lock`, `stray` | `wide`, `fine` | `quartet`, `cluster`.
///
/// Range: the ten cases. Stored as the raw value (the case name). Cost: O(1). Deterministic.
public enum MoireObservatoryIdea: String, Sendable, Codable, CaseIterable {
    /// The witness edits a rotation.
    case turn
    /// The witness edits an offset.
    case slide
    /// The level has 3 or more layers.
    case trio
    /// The level has a forbidden point.
    case veil
    /// The level has a locked layer.
    case lock
    /// The level allows 1 or more strays.
    case stray
    /// The sky's width or height is 9 or more.
    case wide
    /// Some period is 5 or more.
    case fine
    /// The level has 4 layers.
    case quartet
    /// The level has 5 or more targets.
    case cluster

    /// The 0-based band that introduces the idea.
    ///
    /// Range: 0 … 4 (`turn`, `slide` 0; `trio`, `veil` 1; `lock`, `stray` 2; `wide`, `fine` 3; `quartet`, `cluster`
    /// 4). Cost: O(1). Deterministic.
    public var band: Int {
        switch self {
        case .turn, .slide: return 0
        case .trio, .veil: return 1
        case .lock, .stray: return 2
        case .wide, .fine: return 3
        case .quartet, .cluster: return 4
        }
    }
}

/// The shape of a difficulty band: what its generated levels draw and what the band accepts (spec "Band shapes").
///
/// Ranges: checked by the manifest in the order of the file header, not by the initializer. Cost: O(1) to create.
/// Deterministic.
public struct MoireObservatoryBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The layer count of every level of the band, 2 … 4.
    public let layers: Int
    /// The layers locked by the draft, max(0, layers − 3) … layers − 1 (at most three free layers).
    public let prelocked: Int
    /// The most locked layers after the repair, prelocked … layers − 1.
    public let mostLocked: Int
    /// The drawn range of the width and of the height, within 4 … 12 points.
    public let sides: ClosedRange<Int>
    /// The drawn period range of every layer, within 3 … 6.
    public let periods: ClosedRange<Int>
    /// The target count range, within 1 … 8.
    public let targets: ClosedRange<Int>
    /// The most hidden stars that may stay strays, 0 … 8.
    public let mostAllowance: Int
    /// The most forbidden points after the repair, 0 … 8.
    public let mostForbidden: Int
    /// The accepted move range of the band's levels, within 1 … 40.
    public let moves: ClosedRange<Int>
    /// The extra edits of each level's budget (budget = moves + slack), 0 … 10; moves.upperBound + slack ≤ 40.
    public let slack: Int
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int
    /// The band's two ideas, non-empty; stated data: the idea gate reads ``MoireObservatoryIdea/band``, never this
    /// list.
    public let ideas: [MoireObservatoryIdea]

    /// The shape of the given values, unchecked (the manifest checks it). Range: any values. Cost: O(1).
    /// Deterministic.
    public init(name: String, layers: Int, prelocked: Int, mostLocked: Int, sides: ClosedRange<Int>,
                periods: ClosedRange<Int>, targets: ClosedRange<Int>, mostAllowance: Int, mostForbidden: Int,
                moves: ClosedRange<Int>, slack: Int, attempts: Int, ideas: [MoireObservatoryIdea]) {
        self.name = name
        self.layers = layers
        self.prelocked = prelocked
        self.mostLocked = mostLocked
        self.sides = sides
        self.periods = periods
        self.targets = targets
        self.mostAllowance = mostAllowance
        self.mostForbidden = mostForbidden
        self.moves = moves
        self.slack = slack
        self.attempts = attempts
        self.ideas = ideas
    }
}

/// An authored teaching level: its band and position, the idea it teaches, its note and the search index k of the
/// attempt seed `derive(derive(seed, 1000 + 2 · band + position), k)` that finds it. The level itself is not stored.
///
/// Ranges (checked by the manifest): band 0 … 4 and position 0 … 1 in band order, note 1 … 80 characters, search 0 …
/// 9,999. Cost: O(1) to create. Deterministic.
public struct MoireObservatoryRecipe: Sendable, Equatable {
    /// The band index, 0 … 4.
    public let band: Int
    /// The position in the band, 0 or 1.
    public let position: Int
    /// The idea the level teaches (position 0 the band's first idea, position 1 its second).
    public let idea: MoireObservatoryIdea
    /// The one-line teaching note, 1 … 80 characters.
    public let note: String
    /// The search index k of the level's attempt seed, 0 … 9,999.
    public let search: Int

    /// The recipe of the given values, unchecked (the manifest checks it). Range: any values. Cost: O(1).
    /// Deterministic.
    public init(band: Int, position: Int, idea: MoireObservatoryIdea, note: String, search: Int) {
        self.band = band
        self.position = position
        self.idea = idea
        self.note = note
        self.search = search
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g22.curriculum`.
///
/// Range: the seven cases. Cost: O(1). Deterministic.
public enum MoireObservatoryCurriculumError: ReasonCodedError, Sendable, Equatable {
    /// The manifest itself: "id" (not a slug of 1 … 64 characters), "shapes" (not 5) or "authored" (not 10).
    case manifest(String)
    /// A band shape (band index 0 … 4) and the first field that is out of range (the compiler also uses "band" for a
    /// band outside the manifest and "position" for a slot outside a band's generated slots).
    case shape(band: Int, reason: String)
    /// An authored recipe (0-based index in `authored`) and what refused it: "band", "position", "note" or "search";
    /// from the compiler "idea" or the candidate's own rejection reason, such as "strays".
    case recipe(index: Int, reason: String)
    /// A generated level (0-based catalog index) found no accepted candidate within its band's attempts; the rejection
    /// counts of that level by reason. No partial catalog is returned.
    case exhausted(band: Int, level: Int, rejections: [String: Int])
    /// A stored catalog with another schema (the value found).
    case schema(Int)
    /// A stored catalog whose digest differs from the digest of its entries.
    case digest
    /// A missing, unreadable or malformed stored catalog (every refusal S2 … S12 of the file header).
    case resource

    /// The stable reason code of every refusal: "r3-g22.curriculum". Range: one fixed value. Cost: O(1).
    /// Deterministic.
    public var reasonCode: String { "r3-g22.curriculum" }
}

/// The manifest problems of `CurriculumManifestCheck` and the band-fill failures, carried by the existing `manifest`,
/// `shape`, `recipe` and `exhausted` cases.
extension MoireObservatoryCurriculumError: CurriculumFillFailure {}

/// The stored-catalog refusals of `CurriculumDocument.decodeCatalog`, carried by the existing `resource`,
/// `schema(_:)` and `digest` cases.
extension MoireObservatoryCurriculumError: CurriculumStoreFailure {}

// MARK: - Manifest

/// The curriculum manifest, the compile input: id, seed, 5 band shapes and the 10 authored recipes in band order.
///
/// Range: only checked values (see the file header). Cost: O(1) to read. Deterministic.
public struct MoireObservatoryCurriculumManifest: Sendable, Equatable {
    /// The number of bands. Range: always 5. Cost: O(1). Deterministic.
    public static let bandCount: Int = 5
    /// Levels per band. Range: always 20. Cost: O(1). Deterministic.
    public static let perBand: Int = 20
    /// Authored levels at the start of each band. Range: always 2. Cost: O(1). Deterministic.
    public static let authoredPerBand: Int = 2
    /// The longest teaching note in characters. Range: always 80. Cost: O(1). Deterministic.
    public static let maxNoteLength: Int = 80
    /// The longest manifest id in characters. Range: always 64. Cost: O(1). Deterministic.
    public static let maxIDLength: Int = 64

    /// The catalog id, a lowercase slug of 1 … 64 characters ("moire-observatory" for the standard manifest).
    public let id: String
    /// The seed every level and attempt seed derives from (any 64-bit value).
    public let seed: UInt64
    /// The 5 band shapes in band order.
    public let shapes: [MoireObservatoryBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [MoireObservatoryRecipe]

    /// A checked manifest (see the file header for the ranges and order).
    ///
    /// Range: any values; every seed 0 … `UInt64.max` is valid. Cost: O(shapes + recipes), no level is built.
    /// Deterministic.
    /// - Throws: the first ``MoireObservatoryCurriculumError`` (`manifest`, `shape` or `recipe`) in that order.
    public init(id: String, seed: UInt64, shapes: [MoireObservatoryBandShape],
                authored: [MoireObservatoryRecipe]) throws(MoireObservatoryCurriculumError) {
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else { throw .manifest("id") }
        // The shared check visits the recipes in index order and stops at the first problem, so a counter gives each
        // recipe its index for the band-order test.
        var next: Int = 0
        try CurriculumManifestCheck.validate(
            shapes: shapes, authored: authored, bandCount: Self.bandCount, authoredPerBand: Self.authoredPerBand,
            as: MoireObservatoryCurriculumError.self, shapeProblem: Self.shapeProblem,
            recipeProblem: { (recipe: MoireObservatoryRecipe) -> String? in
                let index: Int = next
                next += 1
                return Self.recipeProblem(recipe, index: index)
            })
        self.id = id
        self.seed = seed
        self.shapes = shapes
        self.authored = authored
    }
}

extension MoireObservatoryCurriculumManifest {
    /// The id every duplicate fingerprint is taken at: "mo-key".
    static let keyID: String = "mo-key"
    /// The budget of the key level and the largest level budget: 40 (`MoireObservatoryLevel.maxBudget`).
    static let keyBudget: Int = MoireObservatoryLevel.maxBudget
    /// The longest band name: 32 characters.
    static let maxNameLength: Int = 32
    /// The most free layers of a draft: 3 (at most 8³ = 512 revealing products).
    static let maxFreeLayers: Int = 3
    /// The bounds of a side: 4 … 12 points.
    static let sideBounds: ClosedRange<Int> = 4...MoireObservatoryLevel.maxSide
    /// The bounds of a period: 3 … 6 (every rotation of period 2 is aliased).
    static let periodBounds: ClosedRange<Int> = 3...MoireObservatoryLevel.maxPeriod
    /// The bounds of a slack: 0 … 10.
    static let slackBounds: ClosedRange<Int> = 0...10
    /// The most attempts per generated level: 10,000 (a search index is at most 9,999).
    static let maxAttempts: Int = 10_000

    /// The first out-of-range field of `shape` in the order of the file header, or nil: "name", "layers",
    /// "prelocked", "mostLocked", "sides", "periods", "targets", "mostAllowance", "mostForbidden", "moves", "slack",
    /// "attempts" or "ideas".
    ///
    /// Range: any shape. Cost: O(name length). Deterministic.
    static func shapeProblem(_ shape: MoireObservatoryBandShape) -> String? {
        let layerBounds: ClosedRange<Int> = MoireObservatoryLevel.minLayers...MoireObservatoryLevel.maxLayers
        let moveBounds: ClosedRange<Int> = 1...keyBudget
        if shape.name.isEmpty || shape.name.count > maxNameLength { return "name" }
        if !layerBounds.contains(shape.layers) { return "layers" }
        if shape.prelocked < max(0, shape.layers - maxFreeLayers) || shape.prelocked > shape.layers - 1 {
            return "prelocked"
        }
        if shape.mostLocked < shape.prelocked || shape.mostLocked > shape.layers - 1 { return "mostLocked" }
        if !CurriculumText.isWithin(shape.sides, sideBounds) { return "sides" }
        if !CurriculumText.isWithin(shape.periods, periodBounds) { return "periods" }
        if !CurriculumText.isWithin(shape.targets, 1...MoireObservatoryLevel.maxTargets) { return "targets" }
        if shape.mostAllowance < 0 || shape.mostAllowance > MoireObservatoryLevel.maxAllowance {
            return "mostAllowance"
        }
        if shape.mostForbidden < 0 || shape.mostForbidden > MoireObservatoryLevel.maxForbidden {
            return "mostForbidden"
        }
        if !CurriculumText.isWithin(shape.moves, moveBounds) { return "moves" }
        if !slackBounds.contains(shape.slack) || shape.moves.upperBound + shape.slack > keyBudget { return "slack" }
        if shape.attempts < 1 || shape.attempts > maxAttempts { return "attempts" }
        if shape.ideas.isEmpty { return "ideas" }
        return nil
    }

    /// The first refused field of the recipe at `index` of `authored`: "band" (other than index / 2), "position"
    /// (other than index mod 2), "note" (not 1 … 80 characters), "search" (outside 0 … 9,999), or nil.
    ///
    /// Range: any recipe; `index` 0 … 9. Cost: O(note length). Deterministic.
    static func recipeProblem(_ recipe: MoireObservatoryRecipe, index: Int) -> String? {
        if recipe.band != index / authoredPerBand { return "band" }
        if recipe.position != index % authoredPerBand { return "position" }
        if recipe.note.isEmpty || recipe.note.count > maxNoteLength { return "note" }
        if recipe.search < 0 || recipe.search >= maxAttempts { return "search" }
        return nil
    }
}

// MARK: - Catalog

/// One stored level of the catalog: its place, the checked level, its hidden setting, fewest-edit witness, contrast,
/// teaching tag and variety.
///
/// Range (a compiled entry): `moveCount == moves.count` (the number of dials in which target and start differ),
/// `solutionCount == 1`, the witness verifies on `level`, `band == index / 20`, `world == index / 10 + 1`, `tier ==
/// world`. The ideas a level uses are not stored: `MoireObservatoryCompiler.ideas(entry.level, witness: entry.moves)`
/// computes them. Cost: O(1) to create. Deterministic.
public struct MoireObservatoryCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the level id is "mo-" and index + 1 in three digits).
    public let index: Int
    /// The band index, 0 … 4: index / 20.
    public let band: Int
    /// The archive world, 1 … 10: index / 10 + 1.
    public let world: Int
    /// The complexity tier, equal to the world.
    public let tier: Int
    /// The generation position: 0 or 1 authored, the filler position 2 … 19 generated (whatever its place after the
    /// band's sort).
    public let slot: Int
    /// The accepted 0-based attempt of a generated level, or the authored recipe's search index k.
    public let attempt: Int
    /// Whether the level is one of its band's two authored levels.
    public let authored: Bool
    /// The idea an authored level teaches; nil for a generated level.
    public let idea: MoireObservatoryIdea?
    /// The teaching note of an authored level (1 … 80 characters); nil for a generated level.
    public let note: String?
    /// The stored level (id mo-NNN, the drawn start, budget moves + slack).
    public let level: MoireObservatoryLevel
    /// The hidden setting: the one revealing setting of the level.
    public let target: MoireSetting
    /// The witness edits from the start to the target, free layer ascending, rotation before offset.
    public let moves: [MoireDialEdit]
    /// The fewest edit count, `moves.count`.
    public let moveCount: Int
    /// The number of revealing settings in the whole space (1 for every catalog level).
    public let solutionCount: Int
    /// The solver's visited search nodes for this level.
    public let work: Int
    /// The repair rounds the level's construction made, 0 … 16 (`MoireObservatoryCompiler.maxRepairs`).
    public let repairs: Int
    /// The target's first listed edit after which the sky no longer reveals, and the judgement it earns.
    public let contrast: MoireContrast
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner` (kept out of the digest).
    public let variety: [String: Double]

    /// The entry of the given values, unchecked (the compiler and the decoder build checked ones). Range: any values.
    /// Cost: O(1). Deterministic.
    public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
                level: MoireObservatoryLevel, target: MoireSetting, moves: [MoireDialEdit], moveCount: Int,
                solutionCount: Int, work: Int, repairs: Int, contrast: MoireContrast, idea: MoireObservatoryIdea?,
                note: String?, palette: String, variety: [String: Double]) {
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
        self.moveCount = moveCount
        self.solutionCount = solutionCount
        self.work = work
        self.repairs = repairs
        self.contrast = contrast
        self.palette = palette
        self.variety = variety
    }
}

/// The compiled catalog of 100 skies: id, seed, entries in catalog order and the rejection totals of the compilation;
/// its digest and its stored form.
///
/// Range: any values (``decode(_:)`` and the compiler produce checked ones). Cost: O(1) to create. Deterministic.
public struct MoireObservatoryCurriculum: Sendable, Equatable {
    /// The stored-form schema. Range: always 1. Cost: O(1). Deterministic.
    public static let schema: Int = 1
    /// The resource name in the module bundle, extension "json". Range: always "MoireObservatoryCurriculum".
    /// Cost: O(1). Deterministic.
    public static let resourceName: String = "MoireObservatoryCurriculum"

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [MoireObservatoryCurriculumEntry]
    /// The rejected generated candidates by reason, summed over the compilation (stored with sorted keys).
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Range: any values. Cost: O(1). Deterministic.
    public init(id: String, seed: UInt64, entries: [MoireObservatoryCurriculumEntry], rejections: [String: Int]) {
        self.id = id
        self.seed = seed
        self.entries = entries
        self.rejections = rejections
    }

    /// `CurriculumText.catalogDigest` of the id and, per entry in order, "<level fingerprint> <moveCount> <target
    /// line>": 64 lowercase hex characters. The variety is outside the digest.
    ///
    /// Range: any catalog (an empty one hashes its id alone). Deterministic on every platform. Cost: O(entries ·
    /// level size).
    public var digest: String {
        CurriculumText.catalogDigest(id: id, entries: entries, line: Self.digestLine)
    }

    /// The stored form: a `CurriculumDocument` of schema 1 encoded by `CanonicalJSON.encoder` (sorted keys, no
    /// whitespace), then one LF.
    ///
    /// Range: any catalog. Deterministic and identical on every platform. Cost: O(size) plus the digest.
    public func encoded() -> Data {
        var stored: [StoredEntry] = []
        stored.reserveCapacity(entries.count)
        for entry in entries { stored.append(StoredEntry(entry)) }
        let document: CurriculumDocument<StoredEntry> = CurriculumDocument<StoredEntry>(
            schema: Self.schema, id: id, seed: seed, entries: stored, rejections: rejections, digest: digest)
        return document.encoded(using: CanonicalJSON.encoder)
    }

    /// Decodes and checks a stored catalog in the order S1 … S13 of the file header; the first failure throws. A
    /// stored target line is read back only when its setting's `MoireSetting.line` equals it.
    ///
    /// Range: any bytes. Cost: O(size) plus, per entry, one level decode, one puzzle replay, one judgement of the
    /// target, at most 48 for the contrast, one witness verification and one geometry key of 8 images; no solve.
    /// Deterministic.
    /// - Throws: ``MoireObservatoryCurriculumError/resource``, ``MoireObservatoryCurriculumError/schema(_:)`` or
    ///   ``MoireObservatoryCurriculumError/digest``.
    public static func decode(_ data: Data) throws(MoireObservatoryCurriculumError) -> MoireObservatoryCurriculum {
        try CurriculumDocument<StoredEntry>.decodeCatalog(
            data, schema: schema, as: MoireObservatoryCurriculumError.self,
            build: { (document: CurriculumDocument<StoredEntry>) throws(MoireObservatoryCurriculumError)
                -> MoireObservatoryCurriculum in
                // S2
                guard document.id == MoireObservatoryCurriculumManifest.standardID else { throw .resource }
                // S3 … S5 on the stored rows, before any level is decoded
                try MoireObservatoryCurriculum.checkPlaces(document.entries)
                // S6 … S11, the idea, the contrast, the witness and the authored tag, per entry
                var entries: [MoireObservatoryCurriculumEntry] = []
                entries.reserveCapacity(document.entries.count)
                for stored in document.entries { entries.append(try stored.entry()) }
                // S12: each entry's keys are computed once
                var seen: Set<String> = []
                for entry in entries {
                    for key in MoireObservatoryCompiler.seenKeys(of: entry) {
                        guard seen.insert(key).inserted else { throw .resource }
                    }
                }
                return MoireObservatoryCurriculum(id: document.id, seed: document.seedValue, entries: entries,
                                                  rejections: document.rejections)
            },
            digest: { (catalog: MoireObservatoryCurriculum) -> String in catalog.digest })
    }

    /// Loads and checks the bundled catalog `MoireObservatoryCurriculum.json` of the module.
    ///
    /// Range: the bundled resource. Cost: one file read and ``decode(_:)``; at most 1.0 s on the host in a debug
    /// build; no solve. Deterministic for a given resource.
    /// - Throws: ``MoireObservatoryCurriculumError/resource`` when the resource is missing or unreadable, else
    ///   ``decode(_:)``'s error.
    public static func load() throws(MoireObservatoryCurriculumError) -> MoireObservatoryCurriculum {
        try decode(try resourceBytes())
    }
}

// MARK: - Parts

extension MoireObservatoryCurriculum {
    /// The level id prefix: "mo" (ids mo-001 … mo-100).
    static let idPrefix: String = "mo"

    /// The world of catalog index `index`: index / 10 + 1. Range: 1 … 10 for 0 … 99. Cost: O(1). Deterministic.
    static func world(of index: Int) -> Int {
        index / 10 + 1
    }

    /// The digest line of `entry` (without its LF): the stored level's fingerprint, the move count and the target's
    /// line, for example "<fingerprint> 1 6/2,0/0". Range: any entry. Cost: O(level size). Deterministic.
    static func digestLine(_ entry: MoireObservatoryCurriculumEntry) -> String {
        entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line
    }

    /// The raw bytes of the bundled resource, the only use of the module bundle (the tests compare these bytes).
    ///
    /// Range: the bundled resource. Cost: one file read. Deterministic for a given resource.
    /// - Throws: ``MoireObservatoryCurriculumError/resource`` when the resource is missing or unreadable.
    static func resourceBytes() throws(MoireObservatoryCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }

    /// The setting of a stored target line on `level`: "<rotation>/<offset>" per layer joined by ",", every number a
    /// canonical decimal; nil unless the setting's `MoireSetting.line` equals the text and it is a board of the level
    /// (`MoireObservatoryPuzzle.isBoard`).
    ///
    /// Range: any text. Cost: O(length). Deterministic.
    static func target(_ line: String, level: MoireObservatoryLevel) -> MoireSetting? {
        var rotations: [Int] = []
        var offsets: [Int] = []
        for pair in line.split(separator: ",", omittingEmptySubsequences: false) {
            let parts: [Substring] = pair.split(separator: "/", omittingEmptySubsequences: false)
            guard parts.count == 2, let rotation = CurriculumText.canonicalInteger(parts[0]),
                  let offset = CurriculumText.canonicalInteger(parts[1]) else { return nil }
            rotations.append(rotation)
            offsets.append(offset)
        }
        let setting: MoireSetting = MoireSetting(rotations: rotations, offsets: offsets)
        guard setting.line == line, MoireObservatoryPuzzle(level: level).isBoard(setting) else { return nil }
        return setting
    }

    /// The witness stored in `entry`, as `MoireObservatoryReplay.verify` takes it: no certificate (the stored form
    /// keeps none), `contradictsFlag` false and `changedEntries` the number of dials in which target and start differ,
    /// so a witness padded with edits that cancel does not verify.
    ///
    /// Range: any entry. Cost: O(layers). Deterministic.
    static func witness(_ entry: MoireObservatoryCurriculumEntry) -> MoireWitness {
        let changed: Int = MoireObservatoryCompiler.changedDials(entry.level.startSetting, entry.target)
        return MoireWitness(target: entry.target, moves: entry.moves, changedEntries: changed,
                            solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast,
                            certificate: nil, contradictsFlag: false)
    }

    /// S3 … S5 over the stored rows in catalog order: (S3) exactly 100; (S4) exactly 20 in each band 0 … 4 and each
    /// row's band its position / 20; (S5) each index its position and each stored level id mo-NNN of its position.
    ///
    /// Range: any rows. Cost: O(rows). Deterministic.
    /// - Throws: ``MoireObservatoryCurriculumError/resource`` at the first failed check.
    static func checkPlaces(_ rows: [StoredEntry]) throws(MoireObservatoryCurriculumError) {
        let bands: Int = MoireObservatoryCurriculumManifest.bandCount
        let perBand: Int = MoireObservatoryCurriculumManifest.perBand
        // S3
        guard rows.count == bands * perBand else { throw .resource }
        // S4: with 100 rows, "every row's band is its position / 20" implies 20 rows per band
        for position in 0..<rows.count where rows[position].band != position / perBand { throw .resource }
        // S5
        for position in 0..<rows.count {
            guard rows[position].index == position,
                  rows[position].levelID == CurriculumText.levelID(prefix: idPrefix, index: position) else {
                throw .resource
            }
        }
    }

    // MARK: Stored form

    /// The stored contrast: the edit and the judgement's `canonicalText` after it.
    struct StoredContrast: Codable, Sendable, Equatable {
        /// The edit from the target.
        let move: MoireDialEdit
        /// `MoireJudgement.canonicalText` of the edited setting, for example "missing:5.2".
        let reason: String
    }

    /// The stored entry, the keys of catalog-resource.md; `level` is the level's own canonical JSON object, `target`
    /// the hidden setting's line, `idea` text so that an unknown tag is refused after S11, `idea` and `note` absent
    /// when nil (synthesized `Codable`; the canonical encoder sorts the keys).
    struct StoredEntry: Codable, Sendable {
        let attempt: Int
        let authored: Bool
        let band: Int
        let contrast: StoredContrast
        let idea: String?
        let index: Int
        let level: StoredJSONValue
        let moveCount: Int
        let moves: [MoireDialEdit]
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
    }
}

extension MoireObservatoryCurriculum.StoredEntry {
    /// The stored form of `entry`. Range: any entry. Cost: O(entry size). Deterministic.
    init(_ entry: MoireObservatoryCurriculumEntry) {
        attempt = entry.attempt
        authored = entry.authored
        band = entry.band
        contrast = MoireObservatoryCurriculum.StoredContrast(move: entry.contrast.move,
                                                             reason: entry.contrast.reason.canonicalText)
        idea = entry.idea?.rawValue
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

    /// The `id` string of the stored level object, or nil when the value is no object or holds no string id.
    /// Cost: O(1). Deterministic.
    var levelID: String? {
        guard case .object(let fields) = level, let value = fields["id"], case .string(let id) = value else {
            return nil
        }
        return id
    }

    /// The entry, checked in the decode order of the file header from S6 to the authored tag; the row stands at its
    /// own index (S5 passed).
    ///
    /// Range: any row. Cost: one level decode, one replay, at most 49 judgements and one verification. Deterministic.
    /// - Throws: ``MoireObservatoryCurriculumError/resource`` at the first failed check.
    func entry() throws(MoireObservatoryCurriculumError) -> MoireObservatoryCurriculumEntry {
        // S6
        let decoded: MoireObservatoryLevel
        do {
            decoded = try MoireObservatoryLevel.decode(try CanonicalJSON.data(level))
        } catch {
            throw .resource
        }
        // S7
        guard !decoded.certifiedImpossible else { throw .resource }
        // S8
        let puzzle: MoireObservatoryPuzzle = MoireObservatoryPuzzle(level: decoded)
        guard let hidden = MoireObservatoryCurriculum.target(target, level: decoded),
              puzzle.isSolved(hidden) else { throw .resource }
        // S9
        guard PuzzleReplay.replayed(puzzle, moves: moves, from: decoded.startSetting) == hidden else {
            throw .resource
        }
        // S10
        guard moveCount == moves.count else { throw .resource }
        // S11
        guard decoded.budget >= moveCount else { throw .resource }
        // The idea, the contrast, the whole witness and the authored tag.
        var tag: MoireObservatoryIdea? = nil
        if let idea {
            guard let known = MoireObservatoryIdea(rawValue: idea) else { throw .resource }
            tag = known
        }
        guard let breaking = MoireObservatorySolver.contrast(decoded, target: hidden), breaking.move == contrast.move,
              breaking.reason.canonicalText == contrast.reason else { throw .resource }
        let entry: MoireObservatoryCurriculumEntry = MoireObservatoryCurriculumEntry(
            index: index, band: band, world: world, tier: tier, slot: slot, attempt: attempt, authored: authored,
            level: decoded, target: hidden, moves: moves, moveCount: moveCount, solutionCount: solutionCount,
            work: work, repairs: repairs, contrast: breaking, idea: tag, note: note, palette: palette,
            variety: variety)
        guard MoireObservatoryReplay.verify(decoded, witness: MoireObservatoryCurriculum.witness(entry)) else {
            throw .resource
        }
        let position: Int = index % MoireObservatoryCurriculumManifest.perBand
        let expected: Bool = position < MoireObservatoryCurriculumManifest.authoredPerBand
        guard authored == expected, (tag != nil) == expected, (note != nil) == expected else { throw .resource }
        return entry
    }
}
