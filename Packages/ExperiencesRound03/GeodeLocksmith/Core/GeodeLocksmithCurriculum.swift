// GeodeLocksmithCurriculum — feature R03-G25-03 T-R03G2503-016, 032, 043 (agent A) (FR-R03G2503-001, -002, -003, -008,
// -010, -011, -012; contracts compiler.md and catalog-resource.md of
// specs/r03-g25-03-procedural-level-compiler-and-autho/contracts). The curriculum of Geode Locksmith: the teaching
// ideas, the band shapes, the authored recipes (band, position, idea, note and the search index that finds the level;
// `GeodeLocksmithCompiler` builds every level), the checked manifest with its standard value, the compiled catalog of
// 100 entries, its digest and its stored JSON resource.
//
// Manifest checks (in this order; the first bad value throws): id a lowercase slug of 1 … 64 characters
// (`manifest("id")`); then the shared `CurriculumManifestCheck` with 5 bands and 2 recipes per band: 5 shapes
// (`manifest("shapes")`), 10 recipes (`manifest("authored")`); per shape in band order (`shape(band:reason:)`, reason
// the field name): name 1 … 32 characters; rings R 2 … 3; crystals one range per ring index i, each within
// 1 … 6 · (i + 1); offset within −R … R − 1 (at offset R every crystal is on the cut's side, so no draft is unique);
// prelocked within 0 … R − 1; mostLocked from prelocked's upper bound to R − 1; halfNormal 0 … 3; halfOffset 0 … R;
// halfTurn 0 … 3; moves within 1 … 40; slack 0 … 10; attempts 1 … 10,000; ideas not empty. Per recipe in order
// (`recipe(index:reason:)`): band = index / 2, position = index mod 2, note 1 … 80 characters, search 0 … 9,999.
// Whether a recipe's level exists and teaches its idea is the compiler's authored check.
//
// Stored form (schema 1): the shared `CurriculumDocument` encoded with `CanonicalJSON.encoder` (sorted keys, no
// whitespace) plus one LF. An entry holds `attempt`, `authored`, `band`, `contrast` ({move, reason: the judgement's
// `canonicalText`}), `idea` and `note` (absent when nil), `index`, `level` (the level's own canonical JSON object as a
// `StoredJSONValue`, so its fingerprint survives a round trip), `moveCount`, `moves` ([{kind, ring, step}]), `palette`,
// `repairs`, `slot`, `solutionCount`, `target` (the state line), `tier`, `variety`, `work` and `world`. No certificate
// and no key are stored. The digest is `CurriculumText.catalogDigest` over one line per entry: "<stored level
// fingerprint> <moveCount> <target line>".
//
// Decode order (`CurriculumDocument.decodeCatalog`; the first failure wins; every refusal is `resource` unless named):
// bytes that are no catalog document; S1 another schema (`schema(n)`); a mistyped field or a seed text that is not
// canonical; S2 another catalog id; S3 not 100 entries; S4 an entry outside the band of its position; S5 an index other
// than the position or a level id other than gl-NNN of it; then per entry S6 a level its own decoder refuses, S7 a
// flagged level, S8 a target that is no board or does not open the level, S9 an edit row that is no edit or edits whose
// replay misses the target, S10 a wrong move count, S11 a budget below the moves, an unknown idea, a contrast that is
// not the target's first breaking edit with its judgement; then for all entries a wrong authored flag or an idea or
// note out of place; then `isProven(_:)`: a witness the replay refuses, S12 a geometry key or "gl-key" fingerprint
// shared by two entries; last S13 another digest (`digest`). Uniqueness, taught ideas, band shapes, order, world, tier,
// variety and the construction fields are proven by the host tests, not at load. Sets serve membership only; no clock,
// no random source, no file input but the bundled resource.

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum, introduced two per band in this order (band index 0 … 4): `turn`, `shift` 0;
/// `tilt`, `lock` 1; `pair`, `thin` 2; `shell`, `crowd` 3; `halfturn`, `hollow` 4.
///
/// Range: the ten cases. Stored as the raw value (the case name). Cost: O(1). Deterministic.
public enum GeodeLocksmithIdea: String, Sendable, Codable, CaseIterable {
    /// The witness turns a ring.
    case turn
    /// The witness slides the cut's offset.
    case shift
    /// The witness turns the cut's normal.
    case tilt
    /// The level has a locked ring.
    case lock
    /// The witness turns two different rings.
    case pair
    /// The target state's offset is below 0.
    case thin
    /// The level has 3 rings.
    case shell
    /// The level has 12 or more crystals.
    case crowd
    /// The witness turns some free ring three sixth-turns.
    case halfturn
    /// Some free ring has no crystal on the cut's side at the target state.
    case hollow
}

/// The shape of a difficulty band: what its generated levels draw and what the band accepts.
///
/// Ranges (checked by the manifest in this order; R = `rings`): name 1 … 32 characters, rings 2 … 3, crystals one range
/// per ring index i within 1 … 6 · (i + 1), offset within −R … R − 1, prelocked within 0 … R − 1, mostLocked
/// prelocked's upper bound … R − 1, halfNormal 0 … 3, halfOffset 0 … R, halfTurn 0 … 3, moves within 1 … 40, slack
/// 0 … 10, attempts 1 … 10,000, ideas not empty. Cost: O(1) to create. Deterministic.
public struct GeodeLocksmithBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The ring count R, 2 or 3.
    public let rings: Int
    /// The drawn crystal count range per ring index, inner ring first, each within 1 … 6 · (index + 1).
    public let crystals: [ClosedRange<Int>]
    /// The drawn range of the hidden cut offset, within −R … R − 1.
    public let offset: ClosedRange<Int>
    /// The drawn number of rings locked before the counter, within 0 … R − 1.
    public let prelocked: ClosedRange<Int>
    /// The most locked rings after the lock repair, `prelocked.upperBound` … R − 1.
    public let mostLocked: Int
    /// The largest start shift of the cut's normal, 0 … 3 sixth-turns.
    public let halfNormal: Int
    /// The largest start shift of the cut's offset, 0 … R steps.
    public let halfOffset: Int
    /// The largest start shift of each free ring, 0 … 3 sixth-turns.
    public let halfTurn: Int
    /// The accepted fewest-edit counts, within 1 … 40.
    public let moves: ClosedRange<Int>
    /// The extra edits of each level's budget (budget = moves + slack), 0 … 10.
    public let slack: Int
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int
    /// Every idea taught through the band, its own two included; a label (not empty), not a gate.
    public let ideas: Set<GeodeLocksmithIdea>

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(1). Deterministic.
    public init(name: String, rings: Int, crystals: [ClosedRange<Int>], offset: ClosedRange<Int>,
                prelocked: ClosedRange<Int>, mostLocked: Int, halfNormal: Int, halfOffset: Int, halfTurn: Int,
                moves: ClosedRange<Int>, slack: Int, attempts: Int, ideas: Set<GeodeLocksmithIdea>) {
        self.name = name
        self.rings = rings
        self.crystals = crystals
        self.offset = offset
        self.prelocked = prelocked
        self.mostLocked = mostLocked
        self.halfNormal = halfNormal
        self.halfOffset = halfOffset
        self.halfTurn = halfTurn
        self.moves = moves
        self.slack = slack
        self.attempts = attempts
        self.ideas = ideas
    }
}

/// An authored teaching level: its band and position, the idea it teaches, its note and the search index k of the
/// attempt seed `derive(derive(seed, 1000 + 2 · band + position), k)` that finds it. The level itself is not stored:
/// ``GeodeLocksmithCompiler`` builds it from the search index.
///
/// Ranges (checked by the manifest): band 0 … 4 and position 0 … 1 in band order (recipe i has band i / 2 and position
/// i mod 2), note 1 … 80 characters, search 0 … 9,999. Cost: O(1) to create. Deterministic.
public struct GeodeLocksmithRecipe: Sendable, Equatable {
    /// The band index, 0 … 4.
    public let band: Int
    /// The position in the band, 0 or 1.
    public let position: Int
    /// The idea the level teaches (position 0 the band's first idea, position 1 its second).
    public let idea: GeodeLocksmithIdea
    /// The one-line teaching note, 1 … 80 characters.
    public let note: String
    /// The search index k of the level's attempt seed, 0 … 9,999.
    public let search: Int

    /// The recipe of the given values, unchecked (the manifest checks it). Cost: O(1). Deterministic.
    public init(band: Int, position: Int, idea: GeodeLocksmithIdea, note: String, search: Int) {
        self.band = band
        self.position = position
        self.idea = idea
        self.note = note
        self.search = search
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g25.curriculum`.
///
/// Range: the seven cases; they carry the failures of the shared manifest check, band filler and catalog decoder.
/// Cost: O(1). Deterministic.
public enum GeodeLocksmithCurriculumError: ReasonCodedError, Sendable, Equatable {
    /// The manifest itself: "id" (not a slug of 1 … 64 characters), "shapes" (not 5) or "authored" (not 10).
    case manifest(String)
    /// A band shape (band index 0 … 4) and its first field out of range; from the compiler "band" for a band outside
    /// the manifest, "position" for a slot or index outside a band, "invalidLevel" or "noContrast".
    case shape(band: Int, reason: String)
    /// An authored recipe (0-based index) and the field or check that refused it: "band", "position", "note",
    /// "search", or from the compiler a rejection reason such as "ambiguous", or "idea".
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

    /// The stable reason code of every refusal: "r3-g25.curriculum". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g25.curriculum" }
}

/// The compiler's refusals are carried by the shared manifest check and band filler.
extension GeodeLocksmithCurriculumError: CurriculumFillFailure {}

/// The decoder's refusals are carried by the shared catalog decoder.
extension GeodeLocksmithCurriculumError: CurriculumStoreFailure {}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
///
/// Range: only checked values (see the file header), so an invalid manifest never exists. Cost: O(1) to read.
/// Deterministic.
public struct GeodeLocksmithCurriculumManifest: Sendable, Equatable {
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

    /// The longest band name: 32 characters.
    static let maxNameLength: Int = 32
    /// The bounds of the ring count: 2 … 3.
    static let ringBounds: ClosedRange<Int> = GeodeLocksmithLevel.minRings...GeodeLocksmithLevel.maxRings
    /// The bounds of a start shift on a ring of six (the normal or a free ring): 0 … 3.
    static let halfBounds: ClosedRange<Int> = 0...(GeodeLocksmithLevel.turnCount / 2)
    /// The bounds of a fewest-edit count: 1 … 40.
    static let moveBounds: ClosedRange<Int> = 1...GeodeLocksmithLevel.maxBudget
    /// The bounds of a slack: 0 … 10.
    static let slackBounds: ClosedRange<Int> = 0...10
    /// The bounds of the attempts per generated level: 1 … 10,000.
    static let attemptBounds: ClosedRange<Int> = 1...10_000
    /// The bounds of a search index: 0 … 9,999.
    static let searchBounds: ClosedRange<Int> = 0...9_999

    /// The catalog id, a lowercase slug of 1 … 64 characters ("geode-locksmith" for the standard manifest).
    public let id: String
    /// The seed every level and attempt seed derives from (any 64-bit value).
    public let seed: UInt64
    /// The 5 band shapes in band order.
    public let shapes: [GeodeLocksmithBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [GeodeLocksmithRecipe]

    /// A checked manifest (see the file header for the ranges and their order).
    ///
    /// Range: any values; every seed is valid. Cost: O(shapes + recipes), no level is built. Deterministic.
    /// - Throws: the first ``GeodeLocksmithCurriculumError`` (`manifest`, `shape` or `recipe`) in that order.
    public init(id: String, seed: UInt64, shapes: [GeodeLocksmithBandShape],
                authored: [GeodeLocksmithRecipe]) throws(GeodeLocksmithCurriculumError) {
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else { throw .manifest("id") }
        // The shared check visits the recipes in order and stops at the first problem, so a counter indexes them.
        var next: Int = 0
        try CurriculumManifestCheck.validate(
            shapes: shapes, authored: authored, bandCount: Self.bandCount, authoredPerBand: Self.authoredPerBand,
            as: GeodeLocksmithCurriculumError.self, shapeProblem: Self.shapeProblem,
            recipeProblem: { (recipe: GeodeLocksmithRecipe) -> String? in
                let index: Int = next
                next += 1
                return Self.recipeProblem(recipe, index: index)
            })
        self.id = id
        self.seed = seed
        self.shapes = shapes
        self.authored = authored
    }

    /// The first out-of-range field of `shape` in the order of the file header, or nil. Cost: O(rings).
    /// Deterministic.
    static func shapeProblem(_ shape: GeodeLocksmithBandShape) -> String? {
        let rings: Int = shape.rings
        if shape.name.isEmpty || shape.name.count > maxNameLength { return "name" }
        if !ringBounds.contains(rings) { return "rings" }
        if shape.crystals.count != rings { return "crystals" }
        for ring in 0..<rings {
            let cells: ClosedRange<Int> = 1...(6 * (ring + 1))
            if !CurriculumText.isWithin(shape.crystals[ring], cells) { return "crystals" }
        }
        if !CurriculumText.isWithin(shape.offset, (-rings)...(rings - 1)) { return "offset" }
        if !CurriculumText.isWithin(shape.prelocked, 0...(rings - 1)) { return "prelocked" }
        if shape.mostLocked < shape.prelocked.upperBound || shape.mostLocked > rings - 1 { return "mostLocked" }
        if !halfBounds.contains(shape.halfNormal) { return "halfNormal" }
        if shape.halfOffset < 0 || shape.halfOffset > rings { return "halfOffset" }
        if !halfBounds.contains(shape.halfTurn) { return "halfTurn" }
        if !CurriculumText.isWithin(shape.moves, moveBounds) { return "moves" }
        if !slackBounds.contains(shape.slack) { return "slack" }
        if !attemptBounds.contains(shape.attempts) { return "attempts" }
        if shape.ideas.isEmpty { return "ideas" }
        return nil
    }

    /// The first refused field of the recipe at `index` of `authored`: "band" (other than index / 2), "position"
    /// (other than index mod 2), "note" (not 1 … 80 characters), "search" (outside 0 … 9,999), or nil.
    /// Cost: O(note length). Deterministic.
    static func recipeProblem(_ recipe: GeodeLocksmithRecipe, index: Int) -> String? {
        if recipe.band != index / authoredPerBand { return "band" }
        if recipe.position != index % authoredPerBand { return "position" }
        if recipe.note.isEmpty || recipe.note.count > maxNoteLength { return "note" }
        if !searchBounds.contains(recipe.search) { return "search" }
        return nil
    }
}

// MARK: - Standard manifest

extension GeodeLocksmithCurriculumManifest {
    /// The standard catalog id: "geode-locksmith" (the only id the decoder accepts).
    static let standardID: String = "geode-locksmith"
    /// The id of the level every duplicate fingerprint is taken at: "gl-key".
    static let keyID: String = "gl-key"
    /// The budget of the "gl-key" level and the largest budget of a catalog level: 40.
    static let keyBudget: Int = GeodeLocksmithLevel.maxBudget
    /// The standard seed: the archived manifest's first-row seed 8d2ea7afd36b read as a UInt64 (round3.md, first row of
    /// R03-G25). Never changed after the digest pin.
    static let standardSeed: UInt64 = 0x0000_8d2e_a7af_d36b

    /// The standard curriculum: id "geode-locksmith", seed 0x0000_8d2e_a7af_d36b, the five band shapes and the ten
    /// authored recipes.
    ///
    /// Range: one fixed value, built once per process. Cost: the manifest checks once, O(shapes + recipes).
    /// Deterministic.
    public static let standard: GeodeLocksmithCurriculumManifest = {
        do {
            return try GeodeLocksmithCurriculumManifest(id: standardID, seed: standardSeed, shapes: standardShapes,
                                                        authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The five band shapes in band order: first-cut, tilted-cut, two-turns, third-shell, deep-geode; `ideas` is the
    /// cumulative set taught through the band. Cost: built once. Deterministic.
    static let standardShapes: [GeodeLocksmithBandShape] = {
        let first: Set<GeodeLocksmithIdea> = [.turn, .shift]
        let second: Set<GeodeLocksmithIdea> = first.union([.tilt, .lock])
        let third: Set<GeodeLocksmithIdea> = second.union([.pair, .thin])
        let fourth: Set<GeodeLocksmithIdea> = third.union([.shell, .crowd])
        let fifth: Set<GeodeLocksmithIdea> = fourth.union([.halfturn, .hollow])
        var shapes: [GeodeLocksmithBandShape] = []
        shapes.append(GeodeLocksmithBandShape(
            name: "first-cut", rings: 2, crystals: [2...3, 3...5], offset: 0...1, prelocked: 0...0, mostLocked: 0,
            halfNormal: 0, halfOffset: 1, halfTurn: 1, moves: 1...2, slack: 4, attempts: 2_000, ideas: first))
        shapes.append(GeodeLocksmithBandShape(
            name: "tilted-cut", rings: 2, crystals: [2...3, 3...6], offset: 0...1, prelocked: 0...0, mostLocked: 1,
            halfNormal: 1, halfOffset: 1, halfTurn: 2, moves: 2...3, slack: 4, attempts: 2_000, ideas: second))
        shapes.append(GeodeLocksmithBandShape(
            name: "two-turns", rings: 2, crystals: [2...4, 4...7], offset: -2...1, prelocked: 0...0, mostLocked: 1,
            halfNormal: 2, halfOffset: 2, halfTurn: 2, moves: 3...4, slack: 3, attempts: 4_000, ideas: third))
        shapes.append(GeodeLocksmithBandShape(
            name: "third-shell", rings: 3, crystals: [2...3, 3...5, 4...7], offset: -2...2, prelocked: 0...0,
            mostLocked: 1, halfNormal: 2, halfOffset: 2, halfTurn: 2, moves: 4...5, slack: 3, attempts: 6_000,
            ideas: fourth))
        shapes.append(GeodeLocksmithBandShape(
            name: "deep-geode", rings: 3, crystals: [2...4, 4...7, 5...9], offset: -2...2, prelocked: 0...0,
            mostLocked: 2, halfNormal: 3, halfOffset: 2, halfTurn: 3, moves: 5...6, slack: 2, attempts: 10_000,
            ideas: fifth))
        return shapes
    }()
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its hidden target state, fewest-edit witness, contrast, teaching
/// tag and variety.
///
/// Invariants of a compiled entry: the level's id is gl-NNN of `index` and its budget moves + slack; `band` is
/// index / 20, `world` index / 10 + 1 and `tier` the world; `moveCount` is `moves.count`; `solutionCount` is 1; `idea`
/// and `note` are present exactly when `authored`. The initializer checks nothing. Cost: O(1) to create. Deterministic.
public struct GeodeLocksmithCurriculumEntry: Sendable, Equatable {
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
    /// The stored level (id gl-NNN, the drawn start, budget moves + slack).
    public let level: GeodeLocksmithLevel
    /// The hidden state: the one state that opens the level.
    public let target: GeodeLocksmithState
    /// The witness edits from the start to the target: the normal's, the offset's, then each free ring's inside out.
    public let moves: [GeodeLocksmithEdit]
    /// The fewest edit count, 1 … 6 in the standard catalog.
    public let moveCount: Int
    /// The number of opening states over the free coordinates: 1 for every catalog level.
    public let solutionCount: Int
    /// The solver's visited search nodes, 1 … 10,885.
    public let work: Int
    /// The lock repair rounds of the level's construction, 0 … 3.
    public let repairs: Int
    /// The target's first listed edit after which the lock no longer opens, with its judgement.
    public let contrast: GeodeLocksmithContrast
    /// The idea an authored level teaches; nil for a generated level.
    public let idea: GeodeLocksmithIdea?
    /// The teaching note of an authored level, 1 … 80 characters; nil for a generated level.
    public let note: String?
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner` (kept out of the digest).
    public let variety: [String: Double]

    /// The entry of the given values, unchecked (the compiler and the decoder build checked ones). Cost: O(1).
    /// Deterministic.
    public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
                level: GeodeLocksmithLevel, target: GeodeLocksmithState, moves: [GeodeLocksmithEdit],
                moveCount: Int, solutionCount: Int, work: Int, repairs: Int, contrast: GeodeLocksmithContrast,
                idea: GeodeLocksmithIdea?, note: String?, palette: String, variety: [String: Double]) {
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

/// The compiled catalog of 100 geodes: id, seed, entries in catalog order and the rejection totals of the compilation;
/// its digest and its stored form.
///
/// Range: any values (``decode(_:)`` and the compiler produce checked ones). Cost: O(1) to create. Deterministic.
public struct GeodeLocksmithCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1. Cost: O(1). Deterministic.
    public static let schema: Int = 1
    /// The resource name in the module bundle, extension "json". Cost: O(1). Deterministic.
    public static let resourceName: String = "GeodeLocksmithCurriculum"
    /// The level id prefix: "gl" (ids gl-001 … gl-100).
    static let idPrefix: String = "gl"

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [GeodeLocksmithCurriculumEntry]
    /// The rejected generated attempts by reason, summed over the compilation.
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1). Deterministic.
    public init(id: String, seed: UInt64, entries: [GeodeLocksmithCurriculumEntry], rejections: [String: Int]) {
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

    /// The digest line of `entry` without its LF, for example "<fingerprint> 1 20/5/0". Cost: O(level size).
    /// Deterministic.
    static func digestLine(_ entry: GeodeLocksmithCurriculumEntry) -> String {
        entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line
    }

    /// The stored witness of `entry` as `GeodeLocksmithReplay.verify` takes it: no certificate (the stored form keeps
    /// none), `changedEntries` the variables its edits name and `contradictsFlag` the level's flag.
    /// Cost: O(moves). Deterministic.
    static func witness(_ entry: GeodeLocksmithCurriculumEntry) -> GeodeLocksmithWitness {
        var changed: Set<Int> = []
        for move in entry.moves {
            switch move {
            case .turnCut: changed.insert(0)
            case .shiftCut: changed.insert(1)
            case let .turnRing(ring, _): changed.insert(2 + ring)
            }
        }
        return GeodeLocksmithWitness(target: entry.target, moves: entry.moves, changedEntries: changed.count,
                                     solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast,
                                     certificate: nil, contradictsFlag: entry.level.certifiedImpossible)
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

    /// Decodes and checks a stored catalog in the order of the file header; the first failure wins.
    ///
    /// Range: any bytes. Cost: two JSON parses and, per entry, one level decode, two witness replays, one contrast scan
    /// of at most 10 judgements and one geometry key of 12 images; no solve. Deterministic.
    /// - Throws: ``GeodeLocksmithCurriculumError/resource``, ``GeodeLocksmithCurriculumError/schema(_:)`` or
    ///   ``GeodeLocksmithCurriculumError/digest``.
    public static func decode(_ data: Data) throws(GeodeLocksmithCurriculumError) -> GeodeLocksmithCurriculum {
        try CurriculumDocument<StoredEntry>.decodeCatalog(
            data, schema: schema, as: GeodeLocksmithCurriculumError.self,
            build: { (document: CurriculumDocument<StoredEntry>) throws(GeodeLocksmithCurriculumError)
                -> GeodeLocksmithCurriculum in
                try GeodeLocksmithCurriculum.built(document)
            },
            digest: { (catalog: GeodeLocksmithCurriculum) -> String in catalog.digest })
    }

    /// Loads and checks the bundled catalog of the module.
    ///
    /// Range: the bundled resource. Cost: one file read and ``decode(_:)`` (at most 1.0 s in a debug host build).
    /// Deterministic for a given resource.
    /// - Throws: ``GeodeLocksmithCurriculumError/resource`` when the resource is missing or unreadable, else the error
    ///   of ``decode(_:)``.
    public static func load() throws(GeodeLocksmithCurriculumError) -> GeodeLocksmithCurriculum {
        try decode(try resourceBytes())
    }

    /// The bytes of the bundled resource, unchecked. Cost: one file read. Deterministic for a given resource.
    /// - Throws: ``GeodeLocksmithCurriculumError/resource`` when the resource is missing or unreadable.
    static func resourceBytes() throws(GeodeLocksmithCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }
}

// MARK: - Decode steps

extension GeodeLocksmithCurriculum {
    /// The catalog of a decoded document: steps S2 … S12 of the file header. Every refusal is `resource`.
    private static func built(_ document: CurriculumDocument<StoredEntry>) throws(GeodeLocksmithCurriculumError)
        -> GeodeLocksmithCurriculum {
        // S2
        guard document.id == GeodeLocksmithCurriculumManifest.standardID else { throw .resource }
        // S3 … S5, before any level is decoded
        try checkPlaces(document.entries)
        // S6 … S11, the idea and the contrast
        var entries: [GeodeLocksmithCurriculumEntry] = []
        entries.reserveCapacity(document.entries.count)
        for stored in document.entries { entries.append(try stored.entry()) }
        // The authored flag, and an idea and a note exactly on the authored entries
        for entry in entries {
            let authored: Bool = isAuthored(entry.index)
            guard entry.authored == authored, (entry.idea != nil) == authored, (entry.note != nil) == authored else {
                throw .resource
            }
        }
        // The replayed witnesses and S12
        guard isProven(entries) else { throw .resource }
        return GeodeLocksmithCurriculum(id: document.id, seed: document.seedValue, entries: entries,
                                        rejections: document.rejections)
    }

    /// S3 (100 entries), S4 (each entry in the band of its position, so 20 per band) and S5 (index and level id of the
    /// position). Cost: O(entries). Deterministic.
    /// - Throws: ``GeodeLocksmithCurriculumError/resource`` for the first of them that fails.
    static func checkPlaces(_ stored: [StoredEntry]) throws(GeodeLocksmithCurriculumError) {
        let perBand: Int = GeodeLocksmithCurriculumManifest.perBand
        guard stored.count == GeodeLocksmithCurriculumManifest.bandCount * perBand else { throw .resource }
        for position in 0..<stored.count where stored[position].band != position / perBand { throw .resource }
        for position in 0..<stored.count {
            guard stored[position].index == position,
                  storedID(stored[position].level) == CurriculumText.levelID(prefix: idPrefix, index: position) else {
                throw .resource
            }
        }
    }

    /// Whether every witness of `entries` passes `GeodeLocksmithReplay.verify` on its stored level, and then (S12) no
    /// geometry key and no "gl-key" fingerprint (`GeodeLocksmithCompiler.seenKeys(of:)`) is shared by two entries.
    /// Cost: one replay, one geometry key and one fingerprint per entry. Deterministic.
    static func isProven(_ entries: [GeodeLocksmithCurriculumEntry]) -> Bool {
        for entry in entries where !GeodeLocksmithReplay.verify(entry.level, witness: witness(entry)) { return false }
        var seen: Set<String> = []
        for entry in entries {
            for key in GeodeLocksmithCompiler.seenKeys(of: entry) where !seen.insert(key).inserted { return false }
        }
        return true
    }

    /// The state of a stored target line of `level`, read strictly: one digit 0 … 5 per ring, "/", one digit, "/", the
    /// offset; nil unless the state read prints `line` again (so "+1" and "-0" are refused). Whether the state is a
    /// board and opens the level is checked by the caller. Cost: O(line). Deterministic.
    static func target(_ line: String, level: GeodeLocksmithLevel) -> GeodeLocksmithState? {
        let parts: [Substring] = line.split(separator: "/", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0].utf8.count == level.rings, parts[1].utf8.count == 1 else { return nil }
        var turns: [Int] = []
        for byte in parts[0].utf8 {
            guard byte >= 0x30, byte < 0x30 + UInt8(GeodeLocksmithLevel.turnCount) else { return nil }
            turns.append(Int(byte) - 0x30)
        }
        guard let normal = Int(parts[1]), let offset = Int(parts[2]) else { return nil }
        let state: GeodeLocksmithState = GeodeLocksmithState(turns: turns, cutNormal: normal, cutOffset: offset)
        return state.line == line ? state : nil
    }

    /// The `id` string of a stored level object, or nil. Cost: O(1).
    private static func storedID(_ level: StoredJSONValue) -> String? {
        guard case .object(let fields) = level, let value = fields["id"], case .string(let id) = value else {
            return nil
        }
        return id
    }

    /// Whether catalog index `index` holds an authored level: index mod 20 < 2. Cost: O(1).
    private static func isAuthored(_ index: Int) -> Bool {
        index % GeodeLocksmithCurriculumManifest.perBand < GeodeLocksmithCurriculumManifest.authoredPerBand
    }
}

// MARK: - Stored form

extension GeodeLocksmithCurriculum {
    /// The stored edit: `kind` "ring", "cut" or "shift", `ring` the ring index (−1 for the cut) and `step` 1 or −1.
    struct StoredEdit: Codable, Sendable, Equatable {
        /// "ring" for a ring turn, "cut" for a turn of the normal, "shift" for a shift of the offset.
        let kind: String
        /// The ring index 0 … 2 of a ring turn, −1 for the cut.
        let ring: Int
        /// The step, 1 or −1.
        let step: Int

        /// The stored form of `edit`. Cost: O(1).
        init(_ edit: GeodeLocksmithEdit) {
            switch edit {
            case let .turnRing(ring, step):
                kind = "ring"
                self.ring = ring
                self.step = step
            case let .turnCut(step):
                kind = "cut"
                ring = -1
                self.step = step
            case let .shiftCut(step):
                kind = "shift"
                ring = -1
                self.step = step
            }
        }

        /// The edit of this row; nil for an unknown kind, a step other than 1 or −1, a negative ring of a ring turn or
        /// a ring other than −1 of a cut edit. Cost: O(1). Deterministic.
        var edit: GeodeLocksmithEdit? {
            guard step == 1 || step == -1 else { return nil }
            switch kind {
            case "ring": return ring >= 0 ? .turnRing(ring: ring, step: step) : nil
            case "cut": return ring == -1 ? .turnCut(step: step) : nil
            case "shift": return ring == -1 ? .shiftCut(step: step) : nil
            default: return nil
            }
        }
    }

    /// The stored contrast: the edit from the target and the `canonicalText` of the judgement after it.
    struct StoredContrast: Codable, Sendable, Equatable {
        /// The edit from the target.
        let move: StoredEdit
        /// The judgement's canonical text, for example "missing:1.0".
        let reason: String
    }

    /// The stored entry (the keys of the file header; `idea` and `note` absent when nil).
    struct StoredEntry: Codable, Sendable {
        let index: Int
        let band: Int
        let world: Int
        let tier: Int
        let slot: Int
        let attempt: Int
        let moveCount: Int
        let solutionCount: Int
        let work: Int
        let repairs: Int
        let authored: Bool
        let level: StoredJSONValue
        let target: String
        let palette: String
        let moves: [StoredEdit]
        let contrast: StoredContrast
        let idea: String?
        let note: String?
        let variety: [String: Double]

        /// The stored form of `entry`. Cost: O(level size).
        init(_ entry: GeodeLocksmithCurriculumEntry) {
            index = entry.index
            band = entry.band
            world = entry.world
            tier = entry.tier
            slot = entry.slot
            attempt = entry.attempt
            moveCount = entry.moveCount
            solutionCount = entry.solutionCount
            work = entry.work
            repairs = entry.repairs
            authored = entry.authored
            level = StoredJSONValue(trustedJSON: entry.level.canonicalData())
            target = entry.target.line
            palette = entry.palette
            var rows: [StoredEdit] = []
            rows.reserveCapacity(entry.moves.count)
            for move in entry.moves { rows.append(StoredEdit(move)) }
            moves = rows
            contrast = StoredContrast(move: StoredEdit(entry.contrast.move),
                                      reason: entry.contrast.reason.canonicalText)
            idea = entry.idea?.rawValue
            note = entry.note
            variety = entry.variety
        }

        /// The entry after steps S6 … S11, the idea and the contrast of the file header. Every refusal is `resource`.
        /// Cost: one level decode, one replay and at most 11 judgements. Deterministic.
        func entry() throws(GeodeLocksmithCurriculumError) -> GeodeLocksmithCurriculumEntry {
            // S6
            let decoded: GeodeLocksmithLevel
            do {
                decoded = try GeodeLocksmithLevel.decode(CanonicalJSON.data(level))
            } catch {
                throw .resource
            }
            // S7
            guard !decoded.certifiedImpossible else { throw .resource }
            // S8
            let puzzle: GeodeLocksmithPuzzle = GeodeLocksmithPuzzle(level: decoded)
            guard let opened = GeodeLocksmithCurriculum.target(target, level: decoded), puzzle.isBoard(opened),
                  puzzle.isSolved(opened) else { throw .resource }
            // S9
            var edits: [GeodeLocksmithEdit] = []
            edits.reserveCapacity(moves.count)
            for row in moves {
                guard let edit = row.edit else { throw .resource }
                edits.append(edit)
            }
            guard let reached = PuzzleReplay.replayed(puzzle, moves: edits, from: decoded.startState),
                  reached == opened else { throw .resource }
            // S10
            guard moveCount == edits.count else { throw .resource }
            // S11
            guard decoded.budget >= moveCount else { throw .resource }
            // The idea and the contrast
            var tag: GeodeLocksmithIdea? = nil
            if let idea {
                guard let known = GeodeLocksmithIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            guard let breaking = GeodeLocksmithSolver.contrast(decoded, target: opened),
                  contrast == StoredContrast(move: StoredEdit(breaking.move),
                                             reason: breaking.reason.canonicalText) else { throw .resource }
            return GeodeLocksmithCurriculumEntry(
                index: index, band: band, world: world, tier: tier, slot: slot, attempt: attempt, authored: authored,
                level: decoded, target: opened, moves: edits, moveCount: moveCount, solutionCount: solutionCount,
                work: work, repairs: repairs, contrast: breaking, idea: tag, note: note, palette: palette,
                variety: variety)
        }
    }
}
