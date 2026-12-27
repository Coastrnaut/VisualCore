// AuroraGeodeCurriculum — feature R03-G23-03 T-R03G2303-008, 021 and 030 (agent A) (FR-R03G2303-001, -003, -009,
// -010, -011, -012; spec §Input schema, §Stored catalog refusals; data-model.md; contract
// specs/r03-g23-03-procedural-level-compiler-and-autho/contracts/catalog-resource.md). The curriculum of Aurora Geode:
// the teaching ideas, the band shapes, the authored recipes, the checked manifest, the compiled catalog of 100
// entries, its digest and its stored JSON resource. `AuroraGeodeCompiler` builds every level; the standard manifest is
// in `AuroraGeodeCurriculum+Authored.swift`. Text, manifest order, document and digest are the shared `Curriculum*`
// helpers of VisualCoreSimulation, never copies.
//
// Manifest checks (in this order; the first bad value throws): the id, a slug of 1 … 64 characters (`manifest("id")`);
// then `CurriculumManifestCheck`: 5 shapes (`manifest("shapes")`), 10 recipes (`manifest("authored")`); per shape in
// band order (`shape(band:reason:)`, reason the field name): name 1 … 32 characters; sides within 4 … 10; mostCut 0 …
// sides.lowerBound − 2; sources within 1 … 4; prelocked within 0 … sources.lowerBound − 1 and sources.upperBound −
// prelocked.lowerBound ≤ 2 (at most two free sources, so the solver decides every level); mostLocked
// prelocked.upperBound … sources.lowerBound − 1; walk within 1 … 40; moves within 1 … 40; slack 0 … 10 and
// moves.upperBound + slack ≤ 40; attempts 1 … 10,000; ideas not empty; per recipe in order (`recipe(index:reason:)`):
// band = index / 2; position = index mod 2; note 1 … 80 characters; search 0 … 9,999. Whether a recipe's level exists
// and teaches its idea is the compiler's check.
//
// Stored form (schema 1): a `CurriculumDocument` encoded with `CanonicalJSON.encoder` (sorted keys, no whitespace)
// plus one LF; the entry keys are those of `StoredEntry`. No certificate is stored. Digest:
// `CurriculumText.catalogDigest` of the catalog id and one line per entry "<fingerprint> <moveCount> <target line>",
// the fingerprint that of the stored level (id ag-NNN, budget moves + slack).
//
// Decode order (`checked(_:)`, the only decoder; the first refusal is thrown, no partial value): S0 unreadable bytes, a
// missing or mistyped field, a seed that is not canonical; S1 the schema; S2 the catalog id; S3 the entry count; S4
// each entry's band = position / 20; S5 each entry's index = position and level id ag-NNN; then entry by entry S6 the
// level decodes from its canonical bytes; S7 it is not flagged; S8 it has at most two free sources; S9 the target line
// parses strictly, is a board and lights the target aurora; S10 the edits replay to the target; S11 the move count;
// S12 the budget holds the moves; S13 the idea tag is known; S14 authored exactly when index mod 20 < 2, idea and note
// present exactly then; S15 the contrast is the solver's own; after all entries S16 no two share a geometry key (equal
// "ag-key" fingerprints imply equal keys); S17 the digest. S1 gives `schema(n)`, S17 `digest`, every other step
// `resource`. Not checked at load, proven by tests: uniqueness, that the witness is a shortest one, ideas used, the
// order of moves, goals, world, tier, variety, attempt, repairs, work, solution count and rejections. No solve is made.
// Integers and fixed strings only; no clock, no random source, no file input but the bundled resource in `load()`.

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum, introduced two per band in this order (band index 0 … 4): `turn`, `spill`;
/// `twin`, `anchor`; `bevel`, `prism`; `trio`, `overlap`; `wide`, `trek`.
///
/// Range: the ten cases. Stored as the raw value (the case name). Cost: O(1). Deterministic.
public enum AuroraGeodeIdea: String, Sendable, Codable, CaseIterable {
    /// The witness turns some source.
    case turn
    /// Some band of the target setting meets two facets at once, at a corner.
    case spill
    /// Two or more sources are free.
    case twin
    /// The level has a locked source.
    case anchor
    /// Some corner is cut.
    case bevel
    /// All four corners are cut: eight facets.
    case prism
    /// The level has three or more sources.
    case trio
    /// In the target setting two sources light the same band of the same facet.
    case overlap
    /// The width or the height is 8 or more.
    case wide
    /// The witness steps one source four or more times.
    case trek
}

/// The shape of a difficulty band: what its generated levels draw and what the band accepts.
///
/// Ranges: see the members; the manifest checks them in member order (see the file header), the initializer does not.
/// Cost: O(1) to create. Deterministic.
public struct AuroraGeodeBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The drawn range of the width and of the height, within 4 … 10.
    public let sides: ClosedRange<Int>
    /// The largest corner cut, 0 … sides.lowerBound − 2 (a drawn cut also stays at most min(width, height) − 2).
    public let mostCut: Int
    /// The drawn range of the source count, within 1 … 4.
    public let sources: ClosedRange<Int>
    /// The drawn range of the sources locked before the repair, within 0 … sources.lowerBound − 1;
    /// sources.upperBound − prelocked.lowerBound is at most 2.
    public let prelocked: ClosedRange<Int>
    /// The most locked sources after the lock repair, prelocked.upperBound … sources.lowerBound − 1.
    public let mostLocked: Int
    /// The drawn range of the walk from the hidden setting to the start, within 1 … 40 edits.
    public let walk: ClosedRange<Int>
    /// The accepted move counts (the witness's edits), within 1 … 40.
    public let moves: ClosedRange<Int>
    /// The extra edits of each level's budget (budget = moves + slack), 0 … 10; moves.upperBound + slack ≤ 40.
    public let slack: Int
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int
    /// The ideas a level of the band may use, not empty: the band's label, which decides nothing by itself.
    public let ideas: Set<AuroraGeodeIdea>

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(1). Deterministic.
    public init(name: String, sides: ClosedRange<Int>, mostCut: Int, sources: ClosedRange<Int>,
                prelocked: ClosedRange<Int>, mostLocked: Int, walk: ClosedRange<Int>, moves: ClosedRange<Int>,
                slack: Int, attempts: Int, ideas: Set<AuroraGeodeIdea>) {
        self.name = name
        self.sides = sides
        self.mostCut = mostCut
        self.sources = sources
        self.prelocked = prelocked
        self.mostLocked = mostLocked
        self.walk = walk
        self.moves = moves
        self.slack = slack
        self.attempts = attempts
        self.ideas = ideas
    }
}

/// An authored teaching level: its place, the idea it teaches, its note and the search index k of the attempt seed
/// `derive(derive(seed, 1000 + 2 · band + position), k)` that finds it. A recipe carries no level; the compiler builds
/// it.
///
/// Ranges: see the members; the manifest checks them, the initializer does not. Cost: O(1). Deterministic.
public struct AuroraGeodeRecipe: Sendable, Equatable {
    /// The band index, 0 … 4: the recipe's index / 2.
    public let band: Int
    /// The position in the band, 0 or 1: the recipe's index mod 2.
    public let position: Int
    /// The idea the level teaches; a position-0 level must also lack the idea of its band's position-1 recipe.
    public let idea: AuroraGeodeIdea
    /// The one-line teaching note, 1 … 80 characters.
    public let note: String
    /// The search index k of the level's attempt seed, 0 … 9,999.
    public let search: Int

    /// The recipe of the given values, unchecked (the manifest checks it). Cost: O(1). Deterministic.
    public init(band: Int, position: Int, idea: AuroraGeodeIdea, note: String, search: Int) {
        self.band = band
        self.position = position
        self.idea = idea
        self.note = note
        self.search = search
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g23.curriculum`.
///
/// Range: the seven cases. Cost: O(1). Deterministic.
public enum AuroraGeodeCurriculumError: ReasonCodedError, Sendable, Equatable {
    /// The manifest itself: "id" (no slug of 1 … 64 characters), "shapes" (not 5) or "authored" (not 10).
    case manifest(String)
    /// A band shape (band index) and its first field out of range; from the compiler also "band" for a band outside
    /// the manifest, "position" for a slot or an index outside the band and "level" for an accepted level that its
    /// final id and budget would make invalid (cannot fire).
    case shape(band: Int, reason: String)
    /// An authored recipe (0-based index) and its first bad field: "band", "position", "note" or "search"; from the
    /// compiler "idea" or the rejection reason of the recipe's level, for example "ambiguous".
    case recipe(index: Int, reason: String)
    /// A generated level (0-based catalog index) without an accepted attempt, and its rejection counts by reason. No
    /// partial catalog is returned.
    case exhausted(band: Int, level: Int, rejections: [String: Int])
    /// A stored catalog of another schema (the value found).
    case schema(Int)
    /// A stored catalog whose digest differs from the digest of its entries.
    case digest
    /// Every other refusal of stored bytes, a missing resource included.
    case resource

    /// The stable reason code of every case: "r3-g23.curriculum". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g23.curriculum" }
}

/// Carries the problems of `CurriculumManifestCheck` and the failures of the band fill in the existing cases.
extension AuroraGeodeCurriculumError: CurriculumFillFailure {}

/// Carries the refusals of a stored catalog in the existing cases.
extension AuroraGeodeCurriculumError: CurriculumStoreFailure {}

/// The checked input of a compilation: id, seed, five band shapes and ten authored recipes, two per band.
///
/// Range: only checked values (see the file header). Cost: O(1) to read. Deterministic.
public struct AuroraGeodeCurriculumManifest: Sendable, Equatable {
    /// The levels of a band: 20.
    public static let perBand: Int = 20
    /// The authored levels at the start of a band: 2.
    public static let authoredPerBand: Int = 2
    /// The number of bands: 5.
    public static let bandCount: Int = 5
    /// The longest teaching note: 80 characters.
    public static let maxNoteLength: Int = 80
    /// The longest manifest id: 64 characters.
    public static let maxIDLength: Int = 64
    /// The id at which keys and duplicate fingerprints are taken: "ag-key".
    static let keyID: String = "ag-key"
    /// The budget at which keys and duplicate fingerprints are taken: 40 (`AuroraGeodeLevel.maxBudget`).
    static let keyBudget: Int = AuroraGeodeLevel.maxBudget
    /// The longest band name: 32 characters.
    static let maxNameLength: Int = 32
    /// The most free sources of a level: 2, the solver's proven bound at its default budget.
    static let maxFreeSources: Int = 2
    /// The bounds of a side: 4 … 10.
    static let sideBounds: ClosedRange<Int> = AuroraGeodeLevel.minSide...AuroraGeodeLevel.maxSide
    /// The bounds of a source count: 1 … 4.
    static let sourceBounds: ClosedRange<Int> = 1...AuroraGeodeLevel.maxSources
    /// The bounds of a walk length and of a move count: 1 … 40.
    static let editBounds: ClosedRange<Int> = 1...AuroraGeodeLevel.maxBudget
    /// The bounds of a slack: 0 … 10.
    static let slackBounds: ClosedRange<Int> = 0...10
    /// The bounds of the attempts per generated level: 1 … 10,000.
    static let attemptBounds: ClosedRange<Int> = 1...10_000
    /// The bounds of a search index: 0 … 9,999.
    static let searchBounds: ClosedRange<Int> = 0...9_999

    /// The catalog id, a slug of 1 … 64 characters ("aurora-geode" for the standard manifest).
    public let id: String
    /// The seed every level and attempt seed derives from (any 64-bit value).
    public let seed: UInt64
    /// The five band shapes in band order.
    public let shapes: [AuroraGeodeBandShape]
    /// The ten authored recipes: those at 2b and 2b + 1 open band b.
    public let authored: [AuroraGeodeRecipe]

    /// A checked manifest (ranges and order in the file header). No level is built.
    ///
    /// Range: any values. Cost: O(shapes + recipes). Deterministic.
    /// - Throws: the first problem as ``AuroraGeodeCurriculumError/manifest(_:)``,
    ///   ``AuroraGeodeCurriculumError/shape(band:reason:)`` or ``AuroraGeodeCurriculumError/recipe(index:reason:)``.
    public init(id: String, seed: UInt64, shapes: [AuroraGeodeBandShape],
                authored: [AuroraGeodeRecipe]) throws(AuroraGeodeCurriculumError) {
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else { throw .manifest("id") }
        // The shared check visits the recipes in index order and stops at the first problem, so a counter gives each
        // recipe its index.
        var next: Int = 0
        try CurriculumManifestCheck.validate(
            shapes: shapes, authored: authored, bandCount: Self.bandCount, authoredPerBand: Self.authoredPerBand,
            as: AuroraGeodeCurriculumError.self, shapeProblem: Self.shapeProblem,
            recipeProblem: { (recipe: AuroraGeodeRecipe) -> String? in
                let index: Int = next
                next += 1
                return Self.recipeProblem(recipe, index: index)
            })
        self.id = id
        self.seed = seed
        self.shapes = shapes
        self.authored = authored
    }

    /// The first field of `shape` out of its range, in the order of the file header, or nil. A bound that reads
    /// another field reads one already checked. Cost: O(name length). Deterministic; never traps.
    static func shapeProblem(_ shape: AuroraGeodeBandShape) -> String? {
        if shape.name.isEmpty || shape.name.count > maxNameLength { return "name" }
        if !CurriculumText.isWithin(shape.sides, sideBounds) { return "sides" }
        if shape.mostCut < 0 || shape.mostCut > shape.sides.lowerBound - 2 { return "mostCut" }
        if !CurriculumText.isWithin(shape.sources, sourceBounds) { return "sources" }
        let mostLocks: Int = shape.sources.lowerBound - 1
        if !CurriculumText.isWithin(shape.prelocked, 0...mostLocks) { return "prelocked" }
        if shape.sources.upperBound - shape.prelocked.lowerBound > maxFreeSources { return "prelocked" }
        if shape.mostLocked < shape.prelocked.upperBound || shape.mostLocked > mostLocks { return "mostLocked" }
        if !CurriculumText.isWithin(shape.walk, editBounds) { return "walk" }
        if !CurriculumText.isWithin(shape.moves, editBounds) { return "moves" }
        if !slackBounds.contains(shape.slack) { return "slack" }
        if shape.moves.upperBound + shape.slack > AuroraGeodeLevel.maxBudget { return "slack" }
        if !attemptBounds.contains(shape.attempts) { return "attempts" }
        if shape.ideas.isEmpty { return "ideas" }
        return nil
    }

    /// The first bad field of the recipe at `index` of the authored list: "band" (other than index / 2), "position"
    /// (other than index mod 2), "note" (not 1 … 80 characters), "search" (outside 0 … 9,999), or nil.
    /// Cost: O(note length). Deterministic.
    static func recipeProblem(_ recipe: AuroraGeodeRecipe, index: Int) -> String? {
        if recipe.band != index / authoredPerBand { return "band" }
        if recipe.position != index % authoredPerBand { return "position" }
        if recipe.note.isEmpty || recipe.note.count > maxNoteLength { return "note" }
        if !searchBounds.contains(recipe.search) { return "search" }
        return nil
    }
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, the witness that proves it, its contrast, teaching tag and
/// variety.
///
/// Invariants of a compiled entry: band = index / 20; world = tier = index / 10 + 1; `moveCount` = `moves.count` ≤ the
/// level's budget; `solutionCount` = f! for its f free sources (one placement); `idea` and `note` present exactly when
/// `authored`. Cost: O(1) to create. Deterministic.
public struct AuroraGeodeCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99; the level's id is "ag-" and index + 1 in three digits.
    public let index: Int
    /// The band index, 0 … 4: index / 20.
    public let band: Int
    /// The world, 1 … 10: index / 10 + 1.
    public let world: Int
    /// The complexity tier, 1 … 10, equal to the world.
    public let tier: Int
    /// The generation position in the band: 0 or 1 authored, the filler position 2 … 19 generated, whatever the
    /// level's place in band order.
    public let slot: Int
    /// The accepted 0-based attempt of a generated level, or the recipe's search index of an authored one.
    public let attempt: Int
    /// Whether the level is one of its band's two authored levels: index mod 20 < 2.
    public let authored: Bool
    /// The stored level: id ag-NNN, the walked start, budget moves + slack.
    public let level: AuroraGeodeLevel
    /// The witness's target: the hidden placement, its free sources possibly in each other's place.
    public let target: AuroraGeodeSetting
    /// The witness's edits from the start to the target, a shortest list.
    public let moves: [AuroraGeodeEdit]
    /// The number of edits, 1 … 40.
    public let moveCount: Int
    /// The solving settings of the whole space: f! for f free sources, so 1 or 2.
    public let solutionCount: Int
    /// The solver's work for this level.
    public let work: Int
    /// The locks the repair added to the pre-locked ones, 0 … 3.
    public let repairs: Int
    /// The solver's contrast: the first legal edit that breaks the target and the judgement after it.
    public let contrast: AuroraGeodeContrast
    /// The idea an authored level teaches; nil for a generated level.
    public let idea: AuroraGeodeIdea?
    /// The teaching note of an authored level, 1 … 80 characters; nil for a generated level.
    public let note: String?
    /// The palette id of the variety plan.
    public let palette: String
    /// The variety values by name: `causticGlow`, `facetSheen`, `shimmerPace` (renderer hints outside the digest).
    public let variety: [String: Double]

    /// The entry of the given values, unchecked (the compiler and the decoder build checked ones). Cost: O(1).
    /// Deterministic.
    public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
                level: AuroraGeodeLevel, target: AuroraGeodeSetting, moves: [AuroraGeodeEdit], moveCount: Int,
                solutionCount: Int, work: Int, repairs: Int, contrast: AuroraGeodeContrast, idea: AuroraGeodeIdea?,
                note: String?, palette: String, variety: [String: Double]) {
        self.index = index
        self.band = band
        self.world = world
        self.tier = tier
        self.slot = slot
        self.attempt = attempt
        self.authored = authored
        self.level = level
        self.target = target
        self.moves = moves
        self.moveCount = moveCount
        self.solutionCount = solutionCount
        self.work = work
        self.repairs = repairs
        self.contrast = contrast
        self.idea = idea
        self.note = note
        self.palette = palette
        self.variety = variety
    }
}

/// The compiled catalog of 100 crystals: id, seed, entries in catalog order and the summed rejections of the
/// compilation, with its digest and its stored form.
///
/// Range: any values; ``decode(_:)`` and the compiler give checked ones. Cost: O(1) to create. Deterministic.
public struct AuroraGeodeCurriculum: Sendable, Equatable {
    /// The schema of the stored form: 1.
    public static let schema: Int = 1
    /// The name of the bundled resource, without its extension "json": "AuroraGeodeCurriculum".
    public static let resourceName: String = "AuroraGeodeCurriculum"
    /// The prefix of the level ids ag-001 … ag-100.
    static let idPrefix: String = "ag"
    /// The entries of a catalog: 5 · 20 = 100.
    static let entryCount: Int = AuroraGeodeCurriculumManifest.bandCount * AuroraGeodeCurriculumManifest.perBand

    /// The catalog id, the manifest's id.
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in band order; within a band the authored ones first, then the generated ones by move count.
    public let entries: [AuroraGeodeCurriculumEntry]
    /// The rejected attempts of the generated levels by reason, summed over the bands.
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1). Deterministic.
    public init(id: String, seed: UInt64, entries: [AuroraGeodeCurriculumEntry], rejections: [String: Int]) {
        self.id = id
        self.seed = seed
        self.entries = entries
        self.rejections = rejections
    }

    /// The digest: `CurriculumText.catalogDigest` of the id and, per entry in order, "<level fingerprint> <moveCount>
    /// <target line>"; 64 lowercase hexadecimal characters. Notes and variety are outside it.
    ///
    /// Range: any catalog. Cost: O(entries · level size), one encoding and one SHA-256 per entry. Deterministic and
    /// identical on every platform.
    public var digest: String {
        CurriculumText.catalogDigest(id: id, entries: entries, line: Self.digestLine)
    }

    /// The digest line of `entry` without its LF. Cost: O(level size). Deterministic.
    static func digestLine(_ entry: AuroraGeodeCurriculumEntry) -> String {
        entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line
    }

    /// The band index of catalog index `index`: index / 20. Cost: O(1).
    static func band(of index: Int) -> Int {
        index / AuroraGeodeCurriculumManifest.perBand
    }

    /// The world, and the tier, of catalog index `index`: index / 10 + 1. Cost: O(1).
    static func world(of index: Int) -> Int {
        index / 10 + 1
    }

    /// The witness an entry stores: target, edits, solution count and contrast. The entry keeps the sum of the
    /// solver's two work figures only, so `searchWork` carries the whole work and `states` is 0; there is no
    /// certificate and no contradicted flag. Cost: O(1). Deterministic.
    static func witness(_ entry: AuroraGeodeCurriculumEntry) -> AuroraGeodeWitness {
        AuroraGeodeWitness(target: entry.target, moves: entry.moves, solutionCount: entry.solutionCount,
                           searchWork: entry.work, states: 0, contrast: entry.contrast, certificate: nil,
                           contradictsFlag: false)
    }

    /// The stored form (schema 1): canonical JSON with sorted keys and no whitespace, then one LF.
    ///
    /// Range: any catalog. Cost: O(size) and one ``digest``. Deterministic and identical on every platform.
    public func encoded() -> Data {
        var stored: [StoredEntry] = []
        stored.reserveCapacity(entries.count)
        for entry in entries { stored.append(StoredEntry(entry)) }
        let document: CurriculumDocument<StoredEntry> = CurriculumDocument<StoredEntry>(
            schema: Self.schema, id: id, seed: seed, entries: stored, rejections: rejections, digest: digest)
        return document.encoded(using: CanonicalJSON.encoder)
    }

    /// The catalog of stored bytes, checked in the order S0 … S17 of the file header; the first refusal is thrown and
    /// no partial catalog is returned.
    ///
    /// Range: any bytes. Cost: O(size); per entry one level check, one replay, one contrast and one geometry key (at
    /// most 48 images, almost all of the time); no solve. Deterministic.
    /// - Throws: ``AuroraGeodeCurriculumError/schema(_:)`` for another schema, ``AuroraGeodeCurriculumError/digest``
    ///   for a wrong digest, ``AuroraGeodeCurriculumError/resource`` for every other refusal.
    public static func decode(_ data: Data) throws(AuroraGeodeCurriculumError) -> AuroraGeodeCurriculum {
        do throws(Refusal) {
            return try checked(data)
        } catch {
            throw error.error
        }
    }

    /// The bundled catalog, read and checked by ``decode(_:)``.
    ///
    /// Range: the module's resource. Cost: one file read and one decode; nothing is cached. Deterministic for a given
    /// resource.
    /// - Throws: ``AuroraGeodeCurriculumError/resource`` for a missing or unreadable resource, else the error of
    ///   ``decode(_:)``.
    public static func load() throws(AuroraGeodeCurriculumError) -> AuroraGeodeCurriculum {
        try decode(try resourceBytes())
    }

    /// The bytes of the bundled resource (the only reader of the module's bundle).
    /// - Throws: ``AuroraGeodeCurriculumError/resource`` when the resource is missing or unreadable.
    static func resourceBytes() throws(AuroraGeodeCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }

    // MARK: Decoding

    /// One refusal of the checks S0 … S17: the step and the public error it gives.
    struct Refusal: CurriculumStoreFailure, Sendable, Equatable {
        /// The step, 0 … 17.
        let step: Int
        /// The error ``AuroraGeodeCurriculum/decode(_:)`` throws for it.
        let error: AuroraGeodeCurriculumError

        /// The step's name, "S0" … "S17". Cost: O(1).
        var name: String { "S" + String(step) }

        /// The refusal of step `step` with the error `resource`. Cost: O(1).
        static func step(_ step: Int) -> Refusal {
            Refusal(step: step, error: .resource)
        }

        /// S0, for bytes that are no catalog document (called by the shared document code). Cost: O(1).
        static var resource: Refusal { .step(0) }

        /// S1, for a document of schema `found` (called by the shared document code). Cost: O(1).
        static func schema(_ found: Int) -> Refusal {
            Refusal(step: 1, error: .schema(found))
        }

        /// S17, for a digest that differs from the recomputed one (called by the shared document code). Cost: O(1).
        static var digest: Refusal { Refusal(step: 17, error: .digest) }
    }

    /// The only decoder: the checks S0 … S17 in order over the shared `CurriculumDocument.decodeCatalog`.
    ///
    /// Range: any bytes. Cost: as ``decode(_:)``. Deterministic.
    /// - Throws: the first ``Refusal``.
    static func checked(_ data: Data) throws(Refusal) -> AuroraGeodeCurriculum {
        try CurriculumDocument<StoredEntry>.decodeCatalog(
            data, schema: schema, as: Refusal.self,
            build: { (document: CurriculumDocument<StoredEntry>) throws(Refusal) -> AuroraGeodeCurriculum in
                try checkPlaces(document)
                var entries: [AuroraGeodeCurriculumEntry] = []
                entries.reserveCapacity(document.entries.count)
                for position in 0..<document.entries.count {
                    entries.append(try document.entries[position].entry(at: position))
                }
                guard hasDistinctKeys(entries) else { throw .step(16) }
                return AuroraGeodeCurriculum(id: document.id, seed: document.seedValue, entries: entries,
                                             rejections: document.rejections)
            },
            digest: { (catalog: AuroraGeodeCurriculum) -> String in catalog.digest })
    }

    /// The checks S2 … S5 on the stored rows, each over every entry before the next one starts, before any level is
    /// decoded: the catalog id, 100 entries, each band = position / 20, each index = position with level id ag-NNN.
    /// Cost: O(entries). Deterministic.
    private static func checkPlaces(_ document: CurriculumDocument<StoredEntry>) throws(Refusal) {
        guard document.id == AuroraGeodeCurriculumManifest.standardID else { throw .step(2) }
        guard document.entries.count == entryCount else { throw .step(3) }
        for position in 0..<entryCount where document.entries[position].band != band(of: position) { throw .step(4) }
        for position in 0..<entryCount {
            let stored: StoredEntry = document.entries[position]
            guard stored.index == position, case .object(let fields) = stored.level,
                  case .string(let id) = fields["id"],
                  id == CurriculumText.levelID(prefix: idPrefix, index: position) else { throw .step(5) }
        }
    }

    /// The name of the step that refuses `data`, "S0" … "S17", or nil when the bytes are accepted. The step of the
    /// error ``decode(_:)`` throws, from the same decoder. Cost: as ``decode(_:)``. Deterministic.
    static func refusal(of data: Data) -> String? {
        do throws(Refusal) {
            _ = try checked(data)
            return nil
        } catch {
            return error.name
        }
    }

    /// Whether no two of `entries` share a geometry key (S16). True for none. Cost: one key per entry, at most 48
    /// images each; stops at the first repeat. Deterministic.
    static func hasDistinctKeys(_ entries: [AuroraGeodeCurriculumEntry]) -> Bool {
        var seen: Set<String> = []
        for entry in entries {
            guard seen.insert(AuroraGeodeCompiler.geometryKey(entry.level)).inserted else { return false }
        }
        return true
    }

    /// The setting of a stored target line: sources "<x>.<y>/<aim>" joined by ",", every number canonical (digits
    /// only, no sign, no leading zero), so that the setting's `line` equals `text`; else nil. Whether it is a board of
    /// a level is not checked. Cost: O(length). Deterministic.
    static func setting(line text: String) -> AuroraGeodeSetting? {
        var sources: [AuroraGeodeSource] = []
        for part in text.split(separator: ",", omittingEmptySubsequences: false) {
            let halves: [Substring] = part.split(separator: "/", omittingEmptySubsequences: false)
            guard halves.count == 2 else { return nil }
            let point: [Substring] = halves[0].split(separator: ".", omittingEmptySubsequences: false)
            guard point.count == 2, let x = CurriculumText.canonicalInteger(point[0]),
                  let y = CurriculumText.canonicalInteger(point[1]),
                  let aim = CurriculumText.canonicalInteger(halves[1]) else { return nil }
            sources.append(AuroraGeodeSource(x: x, y: y, aim: aim))
        }
        let setting: AuroraGeodeSetting = AuroraGeodeSetting(sources: sources)
        return setting.line == text ? setting : nil
    }

    // MARK: Stored form

    /// The stored contrast: the edit from the target and the judgement's `canonicalText` after it, for example
    /// "dark:2.0".
    struct StoredContrast: Codable, Sendable, Equatable {
        /// The edit from the target.
        let move: AuroraGeodeEdit
        /// The judgement's text after the edit.
        let reason: String
    }

    /// The stored form of an entry: `level` the level's own canonical JSON object, `target` its line, `idea` the raw
    /// text of the tag; `idea` and `note` are absent when nil. The canonical encoder sorts the keys.
    struct StoredEntry: Codable, Sendable {
        /// The accepted attempt, or the search index.
        let attempt: Int
        /// Whether the level is authored.
        let authored: Bool
        /// The band index.
        let band: Int
        /// The contrast.
        let contrast: StoredContrast
        /// The idea tag as text.
        let idea: String?
        /// The catalog index.
        let index: Int
        /// The level's canonical object.
        let level: StoredJSONValue
        /// The number of edits.
        let moveCount: Int
        /// The witness edits.
        let moves: [AuroraGeodeEdit]
        /// The teaching note.
        let note: String?
        /// The palette id.
        let palette: String
        /// The locks added by the repair.
        let repairs: Int
        /// The generation position.
        let slot: Int
        /// The solving settings of the whole space.
        let solutionCount: Int
        /// The witness target's line.
        let target: String
        /// The complexity tier.
        let tier: Int
        /// The variety values by name.
        let variety: [String: Double]
        /// The solver's work.
        let work: Int
        /// The world.
        let world: Int

        /// The stored form of `entry`. Cost: O(level size). Deterministic.
        init(_ entry: AuroraGeodeCurriculumEntry) {
            attempt = entry.attempt
            authored = entry.authored
            band = entry.band
            contrast = StoredContrast(move: entry.contrast.move, reason: entry.contrast.reason.canonicalText)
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

        /// The checked entry at catalog position `position`: S6 … S15 in order (see the file header).
        ///
        /// Cost: one level decode, one replay and at most 60 judgements for the contrast; no solve. Deterministic.
        /// - Throws: the first ``AuroraGeodeCurriculum/Refusal`` of S6 … S15.
        func entry(at position: Int) throws(Refusal) -> AuroraGeodeCurriculumEntry {
            // S6
            let decoded: AuroraGeodeLevel
            do {
                decoded = try AuroraGeodeLevel.decode(try CanonicalJSON.data(level))
            } catch {
                throw .step(6)
            }
            // S7, S8
            guard !decoded.certifiedImpossible else { throw .step(7) }
            guard decoded.freeSources.count <= AuroraGeodeCurriculumManifest.maxFreeSources else { throw .step(8) }
            // S9
            let puzzle: AuroraGeodePuzzle = AuroraGeodePuzzle(level: decoded)
            guard let setting = AuroraGeodeCurriculum.setting(line: target), puzzle.isBoard(setting),
                  puzzle.isSolved(setting) else { throw .step(9) }
            // S10 … S12
            guard PuzzleReplay.replayed(puzzle, moves: moves, from: decoded.startSetting) == setting else {
                throw .step(10)
            }
            guard moveCount == moves.count else { throw .step(11) }
            guard decoded.budget >= moveCount else { throw .step(12) }
            // S13, S14
            let tag: AuroraGeodeIdea? = idea.flatMap { (text: String) -> AuroraGeodeIdea? in
                AuroraGeodeIdea(rawValue: text)
            }
            guard (tag == nil) == (idea == nil) else { throw .step(13) }
            let expected: Bool = position % AuroraGeodeCurriculumManifest.perBand
                < AuroraGeodeCurriculumManifest.authoredPerBand
            guard authored == expected, (tag != nil) == expected, (note != nil) == expected else { throw .step(14) }
            // S15
            guard let own = AuroraGeodeSolver.contrast(decoded, target: setting), own.move == contrast.move,
                  own.reason.canonicalText == contrast.reason else { throw .step(15) }
            return AuroraGeodeCurriculumEntry(
                index: index, band: band, world: world, tier: tier, slot: slot, attempt: attempt, authored: authored,
                level: decoded, target: setting, moves: moves, moveCount: moveCount, solutionCount: solutionCount,
                work: work, repairs: repairs, contrast: own, idea: tag, note: note, palette: palette,
                variety: variety)
        }
    }
}
