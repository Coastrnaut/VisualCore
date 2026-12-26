// PhaseGardenCurriculum — feature R03-G21-03 T-R03G2103-015, 018, 030 (agent B) (FR-R03G2103-001, -003, -008, -009,
// -010, -011, -012; SC-R03G2103-001, -004, -007; spec "Band shapes", "Ideas", "Input schema", "Stored catalog
// refusals"; data-model.md; contracts/curriculum.md with analyze A1, A3, A6, A7, A17). The curriculum of Phase Garden:
// the teaching ideas, the five band shapes, the authored recipes (band, position, idea, note and the search index that
// finds the level; `PhaseGardenCompiler` builds every level), the manifest (id, seed, shapes, 10 authored recipes),
// the compiled catalog of 100 entries, its digest and its stored JSON resource. Tests: T-R03G2103-014, 017, 029
// (`PhaseGardenCurriculumTests`). Modelled on Time-Lock Labyrinth's curriculum (R03-G20-03).
//
// Manifest checks (in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64 characters
// (`manifest("id")`, `CurriculumText.isSlug`); then the shared `CurriculumManifestCheck` with 5 bands and 2 authored
// recipes per band: exactly 5 shapes (`manifest("shapes")`), exactly 10 authored recipes (`manifest("authored")`); per
// shape, in band order (`shape(band:reason:)`, reason the field name): name 1 … 32 characters; flowers 2 … 3; loop
// 2 … 8; periods within 3 … 12; mostStamina 0 … 6; links within 0 … 12 and at most n · (n − 1) (the ordered pairs a
// draft draws from); hold within 0 … 6; sync within loop … 120; cap 1 … 120; prelocked within 0 … loop − 1;
// mostLocked within prelocked.upperBound … loop − 1 (a level never locks every slot); walk within 1 … 40; moves within
// 1 … 40; slack 0 … 10; attempts 1 … 10,000; ideas non-empty. Each test reads one field (links also reads the checked
// flowers, sync, prelocked and mostLocked the checked loop, mostLocked the checked prelocked), so a shape valid but
// for one field reports that field. Per authored recipe, in order (`recipe(index:reason:)`): band 0 … 4 and equal to
// index / 2 ("band"); position 0 … 1 and equal to index mod 2 ("position"; recipes stand in band order); note 1 … 80
// characters ("note"); search 0 … 9,999 ("search"). Whether the recipe's level exists, teaches its idea and, at
// position 0, lacks the band's second idea is the compiler's authored check (`checkAuthored`, which refuses the whole
// compilation with `recipe(index:reason:)`, for example "idea" or "blocked").
//
// Stored form (schema 1, data-model.md §Stored resource): the shared `CurriculumDocument` encoded with
// `CanonicalJSON.encoder` (`.sortedKeys`, no whitespace) plus one LF; keys `digest`, `entries`, `id`, `rejections`,
// `schema`, `seed` (16 lowercase hex digits). An entry holds `attempt`, `authored`, `band`, `contrast` ({move {slot,
// value}, reason}: the edit and the judgement's `canonicalText`), `idea` and `note` (absent when nil), `index`, `level`
// (the level's own canonical JSON object as a `StoredJSONValue`, so its fingerprint survives a round trip),
// `moveCount`, `moves` ([{slot, value}], the witness edits in order), `palette`, `repairs`, `slot` (the generation
// position: 0 or 1 authored, the filler position 2 … 19 generated; analyze A1), `solutionCount`, `target` (the hidden
// loop's `GustLoop.line`, one decimal digit per slot), `tier`, `variety` (JSON numbers), `work` and `world`. No
// certificate is stored. The digest is `CurriculumText.catalogDigest` (SHA-256 hex of "phase-garden\n" then one line
// per entry) with the lines "<fingerprint> <moveCount> <target line>": the fingerprint of the stored level (id pg-NNN,
// the walked start, budget moves + slack) and the hidden loop's line.
//
// Decode order (`CurriculumDocument.decodeCatalog`; data-model.md S1 … S13): bytes that are not a catalog document
// (unreadable, a missing or mistyped field, a noncanonical seed) → `resource`; (S1) a schema other than 1 →
// `schema(n)`; then, every refusal `resource`: (S2) a catalog id other than "phase-garden"; (S3) an entry count other
// than 100; (S4) a band with other than 20 entries, or an entry whose band is not its position / 20; (S5) an entry
// whose index is not its position or whose level id is not `CurriculumText.levelID(prefix: "pg", index:)` (read from
// the stored level object before it is decoded); then per entry: (S6) a level that `PhaseGardenLevel.decode` refuses
// after the stored object is re-encoded with `CanonicalJSON` (any R03-G21-01 refusal, noncanonical bytes included);
// (S7) a level marked `certifiedImpossible`; (S8) a target that is not a board of the level (one digit per slot, each 0
// … n, locked slots equal to the level's); (S9) witness edits whose replay through `PhaseGardenPuzzle` from the start
// (`PuzzleReplay.replayed`, no budget) does not reach the target, or a target that does not sync; (S10) a `moveCount`
// other than the number of edits; (S11) a level budget below the moves; then, still per entry, an unknown idea, a
// contrast that is not the target's first listed edit that breaks the sync with its judgement, and a witness that
// `PhaseGardenReplay.verify` refuses; then over the catalog (`checkPositions`): S3 … S5 again on the decoded entries,
// an `authored` flag other than (index mod 20 < 2) or an idea and note not present exactly when authored, and (S12) a
// geometry key or "pg-key" fingerprint (`PhaseGardenCompiler.seenKeys(of:)`) shared by two entries; last (S13) a stored
// digest that differs from the recomputed one → `digest`. Not re-checked at load (spec "Stored catalog refusals"):
// uniqueness, ideas and band move order, world, tier, variety, attempt, repairs, solution count and rejections (the
// curriculum, oracle and recompile tests prove them). Integers and fixed strings only; no clock, no random source, no
// file input but the bundled resource in `load()`; sets serve membership only.

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum (spec "Ideas"), introduced in this order (band index 0 … 4): `gust`, `lock` 0;
/// `trio`, `stamina` 1; `pollen`, `cascade` 2; `hold`, `endurance` 3; `octave`, `swarm` 4.
///
/// Range: the ten cases. Stored as the raw value (the case name). Cost: O(1). Deterministic.
public enum PhaseGardenIdea: String, Sendable, Codable, CaseIterable {
    /// The witness sets some slot to a gust (a value of 1 or more).
    case gust
    /// The level has a locked slot.
    case lock
    /// The level has 3 or more flowers.
    case trio
    /// Some flower blooms alone in the target run.
    case stamina
    /// The level has a pollen link.
    case pollen
    /// A cascade bloom happens in the target run.
    case cascade
    /// The hold is 2 ticks or more.
    case hold
    /// Some flower's stamina is 2 or more.
    case endurance
    /// The loop has 8 or more slots.
    case octave
    /// The level has 3 or more pollen links.
    case swarm
}

/// The shape of a difficulty band: what its generated levels draw and what the band accepts (spec "Band shapes").
///
/// Ranges (checked by the manifest in this order; see the file header): name 1 … 32 characters, flowers 2 … 3, loop
/// 2 … 8, periods within 3 … 12, mostStamina 0 … 6, links within 0 … min(12, n · (n − 1)), hold within 0 … 6, sync
/// within loop … 120, cap 1 … 120, prelocked within 0 … loop − 1, mostLocked within prelocked.upperBound … loop − 1,
/// walk and moves within 1 … 40, slack 0 … 10, attempts 1 … 10,000, ideas non-empty. Cost: O(1) to create (the ideas
/// set is stored as given). Deterministic.
public struct PhaseGardenBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The flower count n of every level of the band, 2 … 3.
    public let flowers: Int
    /// The loop length of every level of the band, 2 … 8 slots.
    public let loop: Int
    /// The drawn period range of every flower, within 3 … 12 ticks.
    public let periods: ClosedRange<Int>
    /// The most lone blooms a flower may have in the draft (the stamina cap of the draft), 0 … 6.
    public let mostStamina: Int
    /// The drawn pollen link count range, within 0 … min(12, n · (n − 1)).
    public let links: ClosedRange<Int>
    /// The drawn hold range, within 0 … 6 ticks.
    public let hold: ClosedRange<Int>
    /// The drawn sync tick range, within loop … 120.
    public let sync: ClosedRange<Int>
    /// The draft loop's horizon (the cap of the draft's run), 1 … 120 ticks.
    public let cap: Int
    /// The drawn count range of slots locked before the counter, within 0 … loop − 1.
    public let prelocked: ClosedRange<Int>
    /// The most locked slots after the lock repair, prelocked.upperBound … loop − 1.
    public let mostLocked: Int
    /// The walk length range of the start, within 1 … 40 edits.
    public let walk: ClosedRange<Int>
    /// The move range of the band's generated levels (the witness's edit count), within 1 … 40.
    public let moves: ClosedRange<Int>
    /// The extra edits of each level's budget (budget = moves + slack), 0 … 10.
    public let slack: Int
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int
    /// The ideas the band's levels may use (membership only), non-empty.
    public let ideas: Set<PhaseGardenIdea>

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(1). Deterministic.
    public init(name: String, flowers: Int, loop: Int, periods: ClosedRange<Int>, mostStamina: Int,
                links: ClosedRange<Int>, hold: ClosedRange<Int>, sync: ClosedRange<Int>, cap: Int,
                prelocked: ClosedRange<Int>, mostLocked: Int, walk: ClosedRange<Int>, moves: ClosedRange<Int>,
                slack: Int, attempts: Int, ideas: Set<PhaseGardenIdea>) {
        self.name = name
        self.flowers = flowers
        self.loop = loop
        self.periods = periods
        self.mostStamina = mostStamina
        self.links = links
        self.hold = hold
        self.sync = sync
        self.cap = cap
        self.prelocked = prelocked
        self.mostLocked = mostLocked
        self.walk = walk
        self.moves = moves
        self.slack = slack
        self.attempts = attempts
        self.ideas = ideas
    }
}

/// An authored teaching level (spec "Authored levels"): its band and position, the idea it teaches, its note and the
/// search index k of the attempt seed `derive(derive(seed, 1000 + 2 · band + position), k)` that finds it. The level
/// itself is not stored: `PhaseGardenCompiler` builds it from the search index.
///
/// Ranges (checked by the manifest): band 0 … 4, position 0 … 1 (band order: recipe i has band i / 2 and position
/// i mod 2), note 1 … 80 characters, search 0 … 9,999. Cost: O(1) to create. Deterministic.
public struct PhaseGardenRecipe: Sendable, Equatable {
    /// The band index, 0 … 4.
    public let band: Int
    /// The position in the band, 0 or 1.
    public let position: Int
    /// The idea the level teaches (position 0 the band's first idea, position 1 its second).
    public let idea: PhaseGardenIdea
    /// The one-line teaching note, 1 … 80 characters.
    public let note: String
    /// The search index k of the level's attempt seed, 0 … 9,999.
    public let search: Int

    /// The recipe of the given values, unchecked (the manifest checks it). Cost: O(1). Deterministic.
    public init(band: Int, position: Int, idea: PhaseGardenIdea, note: String, search: Int) {
        self.band = band
        self.position = position
        self.idea = idea
        self.note = note
        self.search = search
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g21.curriculum`.
///
/// Range: the seven cases. Cost: O(1). Deterministic.
public enum PhaseGardenCurriculumError: ReasonCodedError, Sendable, Equatable {
    /// The manifest itself: "id" (not a slug of 1 … 64 characters), "shapes" (not 5) or "authored" (not 10).
    case manifest(String)
    /// A band shape (band index 0 … 4) and the first field that is out of range (the compiler also uses "band" for a
    /// band outside the manifest and "position" for a slot outside a band's generated slots).
    case shape(band: Int, reason: String)
    /// An authored recipe (0-based index in `authored`) and the field or check that refused it ("band", "position",
    /// "note", "search"; from the compiler a rejection reason such as "blocked", or "idea").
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

    /// The stable reason code of every refusal: "r3-g21.curriculum". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g21.curriculum" }
}

/// The manifest problems of `CurriculumManifestCheck` and the band-fill failures, carried by the existing `manifest`,
/// `shape`, `recipe` and `exhausted` cases.
extension PhaseGardenCurriculumError: CurriculumFillFailure {}

/// The stored-catalog refusals of `CurriculumDocument.decodeCatalog`, carried by the existing `resource`,
/// `schema(_:)` and `digest` cases.
extension PhaseGardenCurriculumError: CurriculumStoreFailure {}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
///
/// Range: only checked values (see the file header). Cost: O(1) to read. Deterministic.
public struct PhaseGardenCurriculumManifest: Sendable, Equatable {
    /// Levels per band: 20.
    public static let perBand: Int = 20
    /// Authored levels at the start of each band: 2.
    public static let authoredPerBand: Int = 2
    /// The number of bands: 5.
    public static let bandCount: Int = 5
    /// The longest teaching note: 80 characters.
    public static let maxNoteLength: Int = 80
    /// The longest manifest id: 64 characters.
    public static let maxIDLength: Int = 64
    /// The id every duplicate fingerprint is taken at: "pg-key".
    static let keyID: String = "pg-key"
    /// The budget of the key level: 40 (`PhaseGardenLevel.maxBudget`).
    static let keyBudget: Int = PhaseGardenLevel.maxBudget
    /// The longest band name: 32 characters.
    static let maxNameLength: Int = 32
    /// The attempts per generated level: 1 … 10,000 (an authored search index lies in 0 … 9,999).
    static let attemptBounds: ClosedRange<Int> = 1...10_000
    /// The bounds of a band's flower count: 2 … 3 (spec clarify: at most 3 flowers in every band).
    static let flowerBounds: ClosedRange<Int> = PhaseGardenLevel.minFlowers...3
    /// The bounds of a loop: 2 … 8 (`PhaseGardenLevel.minLoop` … `maxLoop`).
    static let loopBounds: ClosedRange<Int> = PhaseGardenLevel.minLoop...PhaseGardenLevel.maxLoop
    /// The bounds of a period: 3 … 12 (`PhaseGardenLevel.minPeriod` … `maxPeriod`).
    static let periodBounds: ClosedRange<Int> = PhaseGardenLevel.minPeriod...PhaseGardenLevel.maxPeriod
    /// The bounds of a stamina: 0 … 6 (`PhaseGardenLevel.maxStamina`).
    static let staminaBounds: ClosedRange<Int> = 0...PhaseGardenLevel.maxStamina
    /// The bounds of a link count: 0 … 12 (`PhaseGardenLevel.maxLinks`).
    static let linkBounds: ClosedRange<Int> = 0...PhaseGardenLevel.maxLinks
    /// The bounds of a hold: 0 … 6 (`PhaseGardenLevel.maxHold`).
    static let holdBounds: ClosedRange<Int> = 0...PhaseGardenLevel.maxHold
    /// The bounds of a tick (sync tick, cap): 1 … 120 (`PhaseGardenLevel.maxHorizon`).
    static let tickBounds: ClosedRange<Int> = 1...PhaseGardenLevel.maxHorizon
    /// The bounds of a walk length and of a move count: 1 … 40 (`PhaseGardenLevel.maxBudget`).
    static let editBounds: ClosedRange<Int> = 1...PhaseGardenLevel.maxBudget
    /// The bounds of a slack: 0 … 10.
    static let slackBounds: ClosedRange<Int> = 0...10
    /// The bounds of a search index: 0 … 9,999 (one below the most attempts).
    static let searchBounds: ClosedRange<Int> = 0...(10_000 - 1)

    /// The catalog id, a lowercase slug of 1 … 64 characters ("phase-garden" for the standard manifest).
    public let id: String
    /// The seed every level and attempt seed derives from (any 64-bit value).
    public let seed: UInt64
    /// The 5 band shapes in band order.
    public let shapes: [PhaseGardenBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [PhaseGardenRecipe]

    /// A checked manifest (see the file header for the ranges and order).
    ///
    /// Range: any values; seeds 0 … `UInt64.max` are all valid. Cost: O(shapes + recipes), no level is built.
    /// Deterministic.
    /// - Throws: the first ``PhaseGardenCurriculumError`` (`manifest`, `shape` or `recipe`) in the validation order.
    public init(id: String, seed: UInt64, shapes: [PhaseGardenBandShape],
                authored: [PhaseGardenRecipe]) throws(PhaseGardenCurriculumError) {
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else { throw .manifest("id") }
        // The shared check visits the recipes in index order and stops at the first problem, so a counter gives each
        // recipe its index for the band-order test.
        var next: Int = 0
        try CurriculumManifestCheck.validate(
            shapes: shapes, authored: authored, bandCount: Self.bandCount, authoredPerBand: Self.authoredPerBand,
            as: PhaseGardenCurriculumError.self, shapeProblem: Self.shapeProblem,
            recipeProblem: { (recipe: PhaseGardenRecipe) -> String? in
                let index: Int = next
                next += 1
                return Self.recipeProblem(recipe, index: index)
            })
        self.id = id
        self.seed = seed
        self.shapes = shapes
        self.authored = authored
    }

    // MARK: Validation

    /// The first out-of-range field of `shape` in the order of the file header, or nil. Each test reads one field
    /// (links also reads the already checked flowers; sync, prelocked and mostLocked the already checked loop;
    /// mostLocked the already checked prelocked), so a shape that is valid but for one field reports that field.
    /// Cost: O(1). Deterministic.
    static func shapeProblem(_ shape: PhaseGardenBandShape) -> String? {
        if shape.name.isEmpty || shape.name.count > maxNameLength { return "name" }
        if !flowerBounds.contains(shape.flowers) { return "flowers" }
        if !loopBounds.contains(shape.loop) { return "loop" }
        if !CurriculumText.isWithin(shape.periods, periodBounds) { return "periods" }
        if !staminaBounds.contains(shape.mostStamina) { return "mostStamina" }
        let pairs: Int = min(linkBounds.upperBound, shape.flowers * (shape.flowers - 1))
        if !CurriculumText.isWithin(shape.links, linkBounds) || shape.links.upperBound > pairs { return "links" }
        if !CurriculumText.isWithin(shape.hold, holdBounds) { return "hold" }
        if !CurriculumText.isWithin(shape.sync, shape.loop...tickBounds.upperBound) { return "sync" }
        if !tickBounds.contains(shape.cap) { return "cap" }
        if !CurriculumText.isWithin(shape.prelocked, 0...(shape.loop - 1)) { return "prelocked" }
        if shape.mostLocked < shape.prelocked.upperBound || shape.mostLocked > shape.loop - 1 { return "mostLocked" }
        if !CurriculumText.isWithin(shape.walk, editBounds) { return "walk" }
        if !CurriculumText.isWithin(shape.moves, editBounds) { return "moves" }
        if !slackBounds.contains(shape.slack) { return "slack" }
        if !attemptBounds.contains(shape.attempts) { return "attempts" }
        if shape.ideas.isEmpty { return "ideas" }
        return nil
    }

    /// The first refused field of `recipe` as if it stood at its own place in band order (index 2 · band +
    /// position): "band" (outside 0 … 4), "position" (outside 0 … 1), "note" (not 1 … 80 characters), "search"
    /// (outside 0 … 9,999), or nil. Cost: O(note length). Deterministic.
    static func recipeProblem(_ recipe: PhaseGardenRecipe) -> String? {
        recipeProblem(recipe, index: authoredPerBand * recipe.band + recipe.position)
    }

    /// The first refused field of the recipe at `index` of `authored`, in the order of the file header: "band"
    /// (outside 0 … 4 or other than index / 2), "position" (outside 0 … 1 or other than index mod 2), "note" (not
    /// 1 … 80 characters), "search" (outside 0 … 9,999), or nil. Cost: O(note length). Deterministic.
    static func recipeProblem(_ recipe: PhaseGardenRecipe, index: Int) -> String? {
        if recipe.band < 0 || recipe.band >= bandCount || recipe.band != index / authoredPerBand { return "band" }
        if recipe.position < 0 || recipe.position >= authoredPerBand || recipe.position != index % authoredPerBand {
            return "position"
        }
        if recipe.note.isEmpty || recipe.note.count > maxNoteLength { return "note" }
        if !searchBounds.contains(recipe.search) { return "search" }
        return nil
    }
}

// MARK: - The standard manifest

extension PhaseGardenCurriculumManifest {
    /// The standard catalog id: "phase-garden" (the only id the decoder accepts).
    fileprivate static let standardID: String = "phase-garden"

    /// The standard seed: 0x0000_d30d_11b5_683c, the archived manifest's first-row seed d30d11b5683c read as a
    /// UInt64 (round3.md row 23223). Never changed after the digest pin.
    static let standardSeed: UInt64 = 0x0000_d30d_11b5_683c

    /// The standard curriculum: id "phase-garden", seed ``standardSeed``, the band table of the spec
    /// (`standardShapes`) and the 10 authored teaching recipes (`standardAuthored`, in
    /// `PhaseGardenCurriculum+Authored.swift`).
    ///
    /// Range: one fixed value. Built once per process; a refusal would be a programming error (the manifest tests
    /// prove it valid). Cost: the manifest checks once, O(shapes + recipes). Deterministic.
    public static let standard: PhaseGardenCurriculumManifest = {
        do {
            return try PhaseGardenCurriculumManifest(id: standardID, seed: standardSeed, shapes: standardShapes,
                                                     authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The ideas each band may use, cumulative (spec band table, column "Ideas"): band index 0 `gust`, `lock`; 1 adds
    /// `trio`, `stamina`; 2 `pollen`, `cascade`; 3 `hold`, `endurance`; 4 `octave`, `swarm`. Cost: O(ideas).
    private static let standardIdeas: [Set<PhaseGardenIdea>] = {
        var added: [[PhaseGardenIdea]] = []
        added.append([.gust, .lock])
        added.append([.trio, .stamina])
        added.append([.pollen, .cascade])
        added.append([.hold, .endurance])
        added.append([.octave, .swarm])
        var result: [Set<PhaseGardenIdea>] = []
        var current: Set<PhaseGardenIdea> = []
        for ideas in added {
            for idea in ideas { current.insert(idea) }
            result.append(current)
        }
        return result
    }()

    /// The 5 band shapes of spec §Band shapes (the lead may narrow a range after the `probe-full` check, never widen
    /// it; attempts never above 10,000): first-bloom, three-flowers, pollen-links, long-hold, full-loop.
    static let standardShapes: [PhaseGardenBandShape] = {
        var shapes: [PhaseGardenBandShape] = []
        shapes.append(PhaseGardenBandShape(
            name: "first-bloom", flowers: 2, loop: 3, periods: 3...7, mostStamina: 0, links: 0...0, hold: 0...1,
            sync: 3...6, cap: 24, prelocked: 0...0, mostLocked: 1, walk: 1...2, moves: 1...2, slack: 4,
            attempts: 2_000, ideas: standardIdeas[0]))
        shapes.append(PhaseGardenBandShape(
            name: "three-flowers", flowers: 3, loop: 4, periods: 4...7, mostStamina: 1, links: 0...0, hold: 0...1,
            sync: 4...9, cap: 30, prelocked: 0...0, mostLocked: 2, walk: 2...3, moves: 2...3, slack: 4,
            attempts: 2_000, ideas: standardIdeas[1]))
        shapes.append(PhaseGardenBandShape(
            name: "pollen-links", flowers: 3, loop: 5, periods: 6...10, mostStamina: 1, links: 1...2, hold: 0...1,
            sync: 6...14, cap: 30, prelocked: 0...0, mostLocked: 2, walk: 3...4, moves: 3...4, slack: 3,
            attempts: 4_000, ideas: standardIdeas[2]))
        shapes.append(PhaseGardenBandShape(
            name: "long-hold", flowers: 3, loop: 7, periods: 8...12, mostStamina: 2, links: 1...2, hold: 0...3,
            sync: 8...20, cap: 36, prelocked: 1...1, mostLocked: 3, walk: 4...5, moves: 4...5, slack: 3,
            attempts: 6_000, ideas: standardIdeas[3]))
        shapes.append(PhaseGardenBandShape(
            name: "full-loop", flowers: 3, loop: 8, periods: 8...12, mostStamina: 2, links: 1...3, hold: 1...3,
            sync: 8...24, cap: 40, prelocked: 2...2, mostLocked: 3, walk: 5...6, moves: 5...6, slack: 2,
            attempts: 10_000, ideas: standardIdeas[4]))
        return shapes
    }()
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its hidden loop, fewest-edit witness, contrast, teaching tag and
/// variety.
///
/// Invariants of a compiled entry: `moveCount == moves.count` (the Hamming distance from the start to the target),
/// `solutionCount == 1`, the witness verifies on `level`, `moveCount ≤ level.budget`, `band == index / 20`,
/// `world == index / 10 + 1` and `tier == world`; `slot` is the generation position (0 or 1 for an authored entry,
/// the filler position 2 … 19 for a generated one, whatever its place in band order; analyze A1) and `attempt` the
/// accepted attempt of a generated entry or the recipe's search index of an authored one (analyze A17).
/// Cost: O(1) to create. Deterministic.
public struct PhaseGardenCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the id is "pg-" and index + 1 in three digits).
    public let index: Int
    /// The band index, 0 … 4: index / 20.
    public let band: Int
    /// The archive world, 1 … 10: index / 10 + 1.
    public let world: Int
    /// The complexity tier, equal to the world.
    public let tier: Int
    /// The generation position: 0 or 1 authored, the filler position 2 … 19 generated (level seed
    /// derive(seed, 20 · band + slot)).
    public let slot: Int
    /// The accepted 0-based attempt of a generated level, or the authored recipe's search index k.
    public let attempt: Int
    /// Whether the level is one of its band's two authored levels.
    public let authored: Bool
    /// The stored level (id pg-NNN, the walked start, budget moves + slack).
    public let level: PhaseGardenLevel
    /// The hidden loop: the one syncing loop of the level.
    public let target: GustLoop
    /// The witness edits from the start to the target, free slot ascending.
    public let moves: [GustEdit]
    /// The fewest edit count, `moves.count`.
    public let moveCount: Int
    /// The number of syncing loops in the whole space (1 for every catalog level).
    public let solutionCount: Int
    /// The solver's visited search nodes for this level.
    public let work: Int
    /// The lock repair rounds the level's construction made, 0 … 8 (`PhaseGardenCompiler.maxRepairs`).
    public let repairs: Int
    /// The target's first listed edit after which the garden no longer syncs, and the judgement it earns.
    public let contrast: BloomContrast
    /// The idea an authored level teaches; nil for a generated level.
    public let idea: PhaseGardenIdea?
    /// The teaching note of an authored level (1 … 80 characters); nil for a generated level.
    public let note: String?
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner` (kept out of the digest).
    public let variety: [String: Double]

    /// The entry of the given values, unchecked (the compiler and the decoder build checked ones). Cost: O(1).
    /// Deterministic.
    public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
                level: PhaseGardenLevel, target: GustLoop, moves: [GustEdit], moveCount: Int, solutionCount: Int,
                work: Int, repairs: Int, contrast: BloomContrast, idea: PhaseGardenIdea?, note: String?,
                palette: String, variety: [String: Double]) {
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

/// The compiled catalog of 100 gardens: id, seed, entries in catalog order and the rejection totals of the
/// compilation; its digest and its stored form.
///
/// Range: any values (``decode(_:)`` and the compiler produce checked ones). Cost: O(1) to create. Deterministic.
public struct PhaseGardenCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resource name in the module bundle: "PhaseGardenCurriculum" with extension "json".
    public static let resourceName: String = "PhaseGardenCurriculum"
    /// The level id prefix: "pg" (ids pg-001 … pg-100).
    static let idPrefix: String = "pg"

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [PhaseGardenCurriculumEntry]
    /// The rejected generated candidates by reason, summed over the compilation (stored with sorted keys).
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1). Deterministic.
    public init(id: String, seed: UInt64, entries: [PhaseGardenCurriculumEntry], rejections: [String: Int]) {
        self.id = id
        self.seed = seed
        self.entries = entries
        self.rejections = rejections
    }

    /// `CurriculumText.catalogDigest` of the id and, per entry in order, "<level fingerprint> <moveCount> <target
    /// line>" (see the file header): 64 lowercase hex characters. The variety is outside the digest.
    ///
    /// Range: any catalog (an empty one hashes its id alone). Deterministic on every platform.
    /// Cost: O(entries · level size).
    public var digest: String {
        CurriculumText.catalogDigest(id: id, entries: entries, line: Self.digestLine)
    }

    /// The world of catalog index `index`: index / 10 + 1. Cost: O(1).
    static func world(of index: Int) -> Int {
        index / 10 + 1
    }

    /// The band index of catalog index `index`: index / 20. Cost: O(1).
    static func band(of index: Int) -> Int {
        index / PhaseGardenCurriculumManifest.perBand
    }

    /// Whether catalog index `index` holds an authored level: index mod 20 < 2. Cost: O(1).
    static func isAuthored(_ index: Int) -> Bool {
        index % PhaseGardenCurriculumManifest.perBand < PhaseGardenCurriculumManifest.authoredPerBand
    }

    /// The digest line of `entry` (without its LF): the stored level's fingerprint, the move count and the target's
    /// line, for example "<fingerprint> 1 222". Cost: O(level size).
    static func digestLine(_ entry: PhaseGardenCurriculumEntry) -> String {
        entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line
    }

    /// The witness stored in `entry`, as `PhaseGardenReplay.verify` takes it: target, moves, `changedEntries` the move
    /// count, solution count, work, the contrast; no certificate (the stored form keeps none) and `contradictsFlag`
    /// false. Cost: O(1). Deterministic.
    static func witness(_ entry: PhaseGardenCurriculumEntry) -> BloomWitness {
        BloomWitness(target: entry.target, moves: entry.moves, changedEntries: entry.moveCount,
                     solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast,
                     certificate: nil, contradictsFlag: false)
    }

    /// The stored form: a `CurriculumDocument` of schema 1 encoded by `CanonicalJSON.encoder` (sorted keys, no
    /// whitespace), then one LF (see the file header).
    ///
    /// Range: any catalog. Deterministic and identical on every platform. Cost: O(size).
    public func encoded() -> Data {
        var stored: [StoredEntry] = []
        stored.reserveCapacity(entries.count)
        for entry in entries { stored.append(StoredEntry(entry)) }
        let document: CurriculumDocument<StoredEntry> = CurriculumDocument<StoredEntry>(
            schema: Self.schema, id: id, seed: seed, entries: stored, rejections: rejections, digest: digest)
        return document.encoded(using: CanonicalJSON.encoder)
    }

    /// Decodes and checks a stored catalog through `CurriculumDocument.decodeCatalog`, in the order S1 … S13 of the
    /// file header: bytes that are not a catalog document → `resource`; S1 schema → `schema(n)`; S2 the catalog id,
    /// S3 the entry count, S4 the bands, S5 the indices and level ids, S6 a level that does not decode, S7 a flagged
    /// level, S8 a target that is no board of the level, S9 a witness whose replay misses the target, S10 a wrong move
    /// count, S11 a budget below the moves, then an unknown idea, a wrong contrast or a witness that does not verify,
    /// the authored positions and S12 a repeated key or fingerprint → `resource`; S13 digest → `digest`.
    ///
    /// Range: any bytes. Cost: O(size) plus, per entry, one level decode, a puzzle replay, at most 33 runs (target,
    /// contrast scan), one witness verification and one geometry key (at most 6 relabelings and one rebuilt level);
    /// no solve. Deterministic.
    /// - Throws: ``PhaseGardenCurriculumError/resource``, ``PhaseGardenCurriculumError/schema(_:)`` or
    ///   ``PhaseGardenCurriculumError/digest``.
    public static func decode(_ data: Data) throws(PhaseGardenCurriculumError) -> PhaseGardenCurriculum {
        try CurriculumDocument<StoredEntry>.decodeCatalog(
            data, schema: schema, as: PhaseGardenCurriculumError.self,
            build: { (document: CurriculumDocument<StoredEntry>) throws(PhaseGardenCurriculumError)
                -> PhaseGardenCurriculum in
                // S2
                guard document.id == PhaseGardenCurriculumManifest.standardID else { throw .resource }
                // S3 … S5 on the stored rows, before any level is decoded
                var places: [PhaseGardenCurriculum.Place] = []
                places.reserveCapacity(document.entries.count)
                for stored in document.entries {
                    places.append(PhaseGardenCurriculum.Place(index: stored.index, band: stored.band,
                                                              id: PhaseGardenCurriculum.storedID(stored.level)))
                }
                try PhaseGardenCurriculum.checkPlaces(places)
                // S6 … S11 per entry
                var entries: [PhaseGardenCurriculumEntry] = []
                entries.reserveCapacity(document.entries.count)
                for stored in document.entries { entries.append(try stored.entry()) }
                // S3 … S5 again, the authored positions and S12
                try PhaseGardenCurriculum.checkPositions(entries)
                return PhaseGardenCurriculum(id: document.id, seed: document.seedValue, entries: entries,
                                             rejections: document.rejections)
            },
            digest: { (catalog: PhaseGardenCurriculum) -> String in catalog.digest })
    }

    /// Loads and checks the bundled catalog `PhaseGardenCurriculum.json` of the module.
    ///
    /// Range: the bundled resource. Cost: one file read (`CurriculumText.resourceData`) and ``decode(_:)``.
    /// Deterministic for a given resource.
    /// - Throws: ``PhaseGardenCurriculumError/resource`` when the resource is missing or unreadable (the `{}`
    ///   bootstrap included), else `decode`'s error.
    public static func load() throws(PhaseGardenCurriculumError) -> PhaseGardenCurriculum {
        try decode(try resourceBytes())
    }

    /// The raw bytes of the bundled resource (internal: the tests compare them with a canonical re-encoding).
    /// - Throws: ``PhaseGardenCurriculumError/resource`` when the resource is missing or unreadable.
    static func resourceBytes() throws(PhaseGardenCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }

    /// The catalog-level checks after the entries: S3 … S5 on the decoded entries (exactly 5 × 20 entries, 20 per
    /// band, each at its own index, in band index / 20, with level id pg-NNN of its index), an `authored` flag equal
    /// to (index mod 20 < 2) with an idea and a note present exactly when authored, and (S12) no geometry key or
    /// "pg-key" fingerprint (`PhaseGardenCompiler.seenKeys(of:)`) shared by two entries; else `resource`.
    /// Cost: O(entries) plus one key per entry. Deterministic.
    static func checkPositions(_ entries: [PhaseGardenCurriculumEntry]) throws(PhaseGardenCurriculumError) {
        var places: [Place] = []
        places.reserveCapacity(entries.count)
        for entry in entries { places.append(Place(index: entry.index, band: entry.band, id: entry.level.id)) }
        try checkPlaces(places)
        for position in 0..<entries.count {
            let entry: PhaseGardenCurriculumEntry = entries[position]
            let authored: Bool = isAuthored(position)
            guard entry.authored == authored else { throw .resource }
            guard (entry.idea != nil) == authored, (entry.note != nil) == authored else { throw .resource }
        }
        // S12
        var seen: Set<String> = []
        for entry in entries {
            for key in PhaseGardenCompiler.seenKeys(of: entry) {
                guard seen.insert(key).inserted else { throw .resource }
            }
        }
    }

    // MARK: Places (S3 … S5)

    /// The place of one entry as stored: its index, band and level id (nil when the stored level has no string id).
    struct Place: Sendable, Equatable {
        /// The stored catalog index.
        let index: Int
        /// The stored band index.
        let band: Int
        /// The stored level's id, or nil.
        let id: String?
    }

    /// S3 … S5 over the places in catalog order: (S3) exactly 100; (S4) exactly 20 in each band 0 … 4 and each
    /// place's band its position / 20; (S5) each index its position and each id `CurriculumText.levelID(prefix: "pg",
    /// index: position)`; else `resource`. Cost: O(places). Deterministic.
    static func checkPlaces(_ places: [Place]) throws(PhaseGardenCurriculumError) {
        let bands: Int = PhaseGardenCurriculumManifest.bandCount
        let perBand: Int = PhaseGardenCurriculumManifest.perBand
        // S3
        guard places.count == bands * perBand else { throw .resource }
        // S4
        var counts: [Int] = Array(repeating: 0, count: bands)
        for place in places where place.band >= 0 && place.band < bands { counts[place.band] += 1 }
        for count in counts where count != perBand { throw .resource }
        for position in 0..<places.count where places[position].band != band(of: position) { throw .resource }
        // S5
        for position in 0..<places.count {
            let place: Place = places[position]
            guard place.index == position,
                  place.id == CurriculumText.levelID(prefix: idPrefix, index: position) else { throw .resource }
        }
    }

    /// The `id` string of a stored level object, or nil when the value is no object or holds no string id.
    /// Cost: O(1) lookup. Deterministic.
    static func storedID(_ level: StoredJSONValue) -> String? {
        guard case .object(let fields) = level, let value = fields["id"], case .string(let id) = value else {
            return nil
        }
        return id
    }

    // MARK: Stored text

    /// The loop of a stored target line on `level` (S8): one decimal digit per slot, exactly `loop` of them, the loop a
    /// board of the level (`PhaseGardenPuzzle.isBoard`: each value 0 … n, locked slots equal to the level's); else
    /// nil. Cost: O(loop). Deterministic.
    static func target(_ line: String, level: PhaseGardenLevel) -> GustLoop? {
        var values: [Int] = []
        for character in line {
            guard let digit = character.wholeNumberValue, character.isASCII else { return nil }
            values.append(digit)
        }
        let loop: GustLoop = GustLoop(values: values)
        guard PhaseGardenPuzzle(level: level).isBoard(loop) else { return nil }
        return loop
    }

    /// The contrast of a stored edit and reason at `target`: the edit must be the first of
    /// `PhaseGardenPuzzle.moves(in: target)` whose loop does not sync (`physicalJudge`), and `reason` that
    /// judgement's `canonicalText`; else nil. Cost: at most one run per listed edit (at most 32). Deterministic.
    static func contrast(move: GustEdit, reason: String, target: GustLoop,
                         level: PhaseGardenLevel) -> BloomContrast? {
        let puzzle: PhaseGardenPuzzle = PhaseGardenPuzzle(level: level)
        for edit in puzzle.moves(in: target) {
            guard let moved = puzzle.apply(edit, to: target) else { return nil }
            let judgement: BloomJudgement = PhaseGardenRun.physicalJudge(level, moved)
            if case .synced = judgement { continue }
            guard edit == move, judgement.canonicalText == reason else { return nil }
            return BloomContrast(move: edit, reason: judgement)
        }
        return nil
    }

    // MARK: Stored form

    /// A stored witness or contrast edit: {slot, value} (the values are checked against the level at decode).
    struct StoredEdit: Codable, Sendable, Equatable {
        /// The loop slot.
        let slot: Int
        /// The new gust value: 0 calm, k a gust on flower k − 1.
        let value: Int

        /// The row of the given parts, unchecked.
        init(slot: Int, value: Int) {
            self.slot = slot
            self.value = value
        }

        /// The row of `edit`.
        init(_ edit: GustEdit) {
            slot = edit.slot
            value = edit.value
        }

        /// The edit of the row, unchecked.
        var edit: GustEdit {
            GustEdit(slot: slot, value: value)
        }
    }

    /// The stored contrast: the edit and the judgement's `canonicalText` after it.
    struct StoredContrast: Codable, Sendable, Equatable {
        /// The edit from the target.
        let move: StoredEdit
        /// `BloomJudgement.canonicalText` of the edited loop, for example "wilted:3:0" or "unsynced".
        let reason: String
    }

    /// The stored entry; `level` is the level's own canonical JSON object, `target` the hidden loop's line, `idea`
    /// and `note` absent when nil (synthesized `Codable`; the canonical encoder sorts the keys).
    struct StoredEntry: Codable, Sendable {
        let attempt: Int
        let authored: Bool
        let band: Int
        let contrast: StoredContrast
        let idea: String?
        let index: Int
        let level: StoredJSONValue
        let moveCount: Int
        let moves: [StoredEdit]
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
        init(_ entry: PhaseGardenCurriculumEntry) {
            attempt = entry.attempt
            authored = entry.authored
            band = entry.band
            contrast = StoredContrast(move: StoredEdit(entry.contrast.move),
                                      reason: entry.contrast.reason.canonicalText)
            idea = entry.idea?.rawValue
            index = entry.index
            level = StoredJSONValue(trustedJSON: entry.level.canonicalData())
            moveCount = entry.moveCount
            var rows: [StoredEdit] = []
            rows.reserveCapacity(entry.moves.count)
            for move in entry.moves { rows.append(StoredEdit(move)) }
            moves = rows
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

        /// The entry, re-checking in the decode order of the file header: (S6) the level through its own decoder
        /// (its canonical bytes); (S7) the flag; (S8) the target a board of the level; (S9) the edits' replay reaches
        /// the target, which syncs; (S10) the move count; (S11) the budget; then the idea, the contrast and the
        /// witness (`PhaseGardenReplay.verify`). Every refusal is `resource`.
        func entry() throws(PhaseGardenCurriculumError) -> PhaseGardenCurriculumEntry {
            // S6
            let levelData: Data
            do { levelData = try CanonicalJSON.data(level) } catch { throw .resource }
            let decoded: PhaseGardenLevel
            do { decoded = try PhaseGardenLevel.decode(levelData) } catch { throw .resource }
            // S7
            guard !decoded.certifiedImpossible else { throw .resource }
            // S8
            guard let loop = PhaseGardenCurriculum.target(target, level: decoded) else { throw .resource }
            // S9
            var edits: [GustEdit] = []
            edits.reserveCapacity(moves.count)
            for row in moves { edits.append(row.edit) }
            let puzzle: PhaseGardenPuzzle = PhaseGardenPuzzle(level: decoded)
            guard let reached = PuzzleReplay.replayed(puzzle, moves: edits, from: decoded.startGusts),
                  reached == loop, puzzle.isSolved(loop) else { throw .resource }
            // S10
            guard moveCount == edits.count else { throw .resource }
            // S11
            guard decoded.budget >= moveCount else { throw .resource }
            // The idea, the contrast and the whole witness.
            var tag: PhaseGardenIdea? = nil
            if let idea {
                guard let known = PhaseGardenIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            guard let breaking = PhaseGardenCurriculum.contrast(move: contrast.move.edit, reason: contrast.reason,
                                                                target: loop, level: decoded) else {
                throw .resource
            }
            let entry: PhaseGardenCurriculumEntry = PhaseGardenCurriculumEntry(
                index: index, band: band, world: world, tier: tier, slot: slot, attempt: attempt,
                authored: authored, level: decoded, target: loop, moves: edits, moveCount: moveCount,
                solutionCount: solutionCount, work: work, repairs: repairs, contrast: breaking, idea: tag,
                note: note, palette: palette, variety: variety)
            guard PhaseGardenReplay.verify(decoded, witness: PhaseGardenCurriculum.witness(entry)) else {
                throw .resource
            }
            return entry
        }
    }
}
