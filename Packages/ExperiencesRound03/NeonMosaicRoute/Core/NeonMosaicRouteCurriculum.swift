// NeonMosaicRouteCurriculum — feature R03-G12-03 T-R03G1203-012, 015, 023 (agent D) (FR-R03G1203-001 … 003, 008 …
// 012; SC-R03G1203-001, 004, 005, 007; clarifications 3, 4 and Q4 of clarify; research D5 … D7; data-model.md;
// contracts/curriculum.md). The curriculum of Neon Mosaic Route: the teaching ideas, the recipes (authored and
// generated levels are both built from a recipe by `NeonMosaicRouteCompiler`), the five band shapes, the manifest (id,
// seed, shapes, 10 authored recipes), the compiled catalog of 100 entries, its digest and its stored JSON resource.
// Tests: T-R03G1203-011, 014, 018, 020, 022 (`NeonMosaicRouteCurriculumTests`).
//
// Manifest checks (in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64 characters
// (`manifest("id")`, `CurriculumText.isSlug`); then the shared `CurriculumManifestCheck` with 5 bands and 2 authored
// recipes per band: exactly 5 shapes (`manifest("shapes")`), exactly 10 authored recipes (`manifest("authored")`); per
// shape, in band order (`shape(band:reason:)`, reason the field name): name 1 … 32 characters, sizes 1 … 4 board sizes
// each of 2 … 6 rows and columns, walls within 0 … 34, deltas 1 … 11 strictly ascending values within 1 … 11, movable
// within 2 … 34, extraPins within 0 … 34, arrangements 1 … 1,000,000, walk within 1 … 60, moves within 1 … 50, slack
// 0 … 10, ideas without `practice`, attempts 1 … 10,000 (ranges through `CurriculumText.isWithin`); per authored
// recipe, in order (`recipe(index:reason:)`): the level initializer's checks on the start through
// `NeonMosaicRouteCompiler.level(from:id:budget:)` with id "nm-key" and budget 60 (reason the refused field's reason
// code, for example "r3-g12.pinned"), the target a board of that level (`NeonMosaicRoutePuzzle.isBoard`: one hue per
// open square, every pinned hue equal to the start's, the movable hues a permutation of the start's) that
// `NeonMosaicRouteWave.physicalJudge` solves ("target"), a start other than the target ("start"), slack 0 … 10
// ("slack"), an idea ("idea") and a note of 1 … 80 characters ("note"). Whether an authored level is fair (one solving
// arrangement, a certificate, a contrast, a verifying witness, its ideas taught, no repeated key) is the compiler's
// acceptance check (`compileBand` refuses the whole band with `recipe(index:reason:)` and the rejection key).
//
// Stored form (schema 1, clarify Q4, research D7): the shared `CurriculumDocument` encoded with `CanonicalJSON.encoder`
// (`.sortedKeys`, no whitespace) plus one LF; keys `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16
// lowercase hex digits). An entry holds `authored`, `band`, `contrast` ({swap, reason}: the swap as the row
// [first id, second id] of square ids "r<row>c<column>" (`NeonMosaicRouteWave.squareID`) and the reason as the
// judgement's `canonicalText`; absent when nil), `idea` and `note` (absent when nil), `index`, `level` (the level's own
// canonical JSON object as a `StoredJSONValue`, so its fingerprint survives a round trip), `palette`, `solutionCount`,
// `states`, `swapCount`, `swaps` (rows [first id, second id], first the smaller square), `target` (the hue list),
// `tier`, `variety` (JSON numbers), `work` (the solver's search nodes) and `world`. The digest is
// `CurriculumText.catalogDigest` (SHA-256 hex of "<id>\n" then one line per entry) with the lines
// "<fingerprint> <swapCount> <target line>", the target's `MosaicArrangement.line`.
//
// Decode order (`CurriculumDocument.decodeCatalog`): the document (unreadable JSON or no schema → `resource`; schema
// other than 1 → `schema(n)`; a missing or mistyped field or a seed that is not the canonical 16 hex digits →
// `resource`); then per entry a level that `NeonMosaicRouteLevel.decode` refuses (noncanonical included), an unknown
// idea, a swap or contrast row that is not two square ids of the level (`NeonMosaicRouteWave.square(_:id:)`) naming
// two orthogonally adjacent unpinned squares, smaller first, a swap count other than the rows' count, a target that is
// not a board of the level, a contrast whose swap the puzzle refuses at the target or whose reason is not the
// `canonicalText` of the failing `physicalJudge` judgement of the swapped target (no parser: the text is matched
// against the judgement the level actually gives), a witness that `NeonMosaicRouteReplay.verify` refuses (which also
// refuses a swap the play does not allow and swaps past the budget), a world other than index / 10 + 1 or a tier
// other than the world → `resource`; a stored digest that differs from the recomputed one → `digest`. Integers and
// fixed strings only; no clock, no random source. Modelled on Sinewave Sculptor's curriculum (R03-G11-03).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum (spec "Ideas", research D6), introduced in this order (0-based band): `swap`,
/// `pin` 0; `wall`, `stride` 1; `echo`, `backward` 2; `bigBoard`, `crowd` 3; `maze` 4.
///
/// `practice` tags an authored level that repeats its band's ideas with a harder start; no level uses it. Stored as
/// the raw value. Cost: O(1). Deterministic.
public enum MosaicIdea: String, Sendable, Codable, CaseIterable {
    /// Swapping two adjacent movable tiles (used by every level).
    case swap
    /// A pinned square other than the source.
    case pin
    /// At least one wall.
    case wall
    /// A transfer δ other than 1 and 11 (the wave strides more than one hue).
    case stride
    /// A hue on two or more open squares.
    case echo
    /// A transfer δ above 6 (the wave steps backwards round the hue wheel).
    case backward
    /// 16 or more open squares.
    case bigBoard
    /// 7 or more movable tiles.
    case crowd
    /// 3 or more walls.
    case maze
    /// An authored level that practises its band's ideas with a harder start (a tag only).
    case practice
}

/// The recipe of a level: everything but its id and budget, which the compiler sets (research D2 … D4).
///
/// Ranges: `rows` and `columns` 2 … 6, `walls` sorted, `delta` 1 … 11, `source` an open square, `target` and `start`
/// one hue 0 … 11 per open square in row-major order (the target solves; the start's pinned hues equal the target's and
/// its movable hues are a permutation of the target's), `pinned` sorted and holding the source, `slack` 0 … 10, `note`
/// 1 … 80 characters. Checked by ``MosaicCurriculumManifest/init(id:seed:shapes:authored:)`` for authored recipes and
/// by the level initializer when the compiler builds it. Cost: O(1) to create. Deterministic.
public struct MosaicRecipe: Sendable, Equatable {
    /// The board's rows, 2 … 6.
    public let rows: Int
    /// The board's columns, 2 … 6.
    public let columns: Int
    /// The wall squares, sorted ascending.
    public let walls: [Int]
    /// The transfer δ of the wave, 1 … 11.
    public let delta: Int
    /// The source square (open, pinned).
    public let source: Int
    /// The hidden solving arrangement: one hue per open square in row-major order of the open squares.
    public let target: MosaicArrangement
    /// The pinned squares, sorted ascending, holding the source.
    public let pinned: [Int]
    /// The level's hues (its start arrangement); pinned hues equal the target's.
    public let start: MosaicArrangement
    /// The extra swaps of the budget: budget = swaps + slack (at most 60), slack 0 … 10.
    public let slack: Int
    /// The idea an authored level teaches; nil for generated recipes.
    public let idea: MosaicIdea?
    /// The one-line teaching note of an authored level (1 … 80 characters); nil for generated recipes.
    public let note: String?

    /// The recipe of the given values, unchecked. Cost: O(1).
    public init(rows: Int, columns: Int, walls: [Int], delta: Int, source: Int, target: MosaicArrangement,
                pinned: [Int], start: MosaicArrangement, slack: Int, idea: MosaicIdea?, note: String?) {
        self.rows = rows
        self.columns = columns
        self.walls = walls
        self.delta = delta
        self.source = source
        self.target = target
        self.pinned = pinned
        self.start = start
        self.slack = slack
        self.idea = idea
        self.note = note
    }
}

/// A board size of a band shape: rows × columns.
///
/// Range (checked by the manifest): rows and columns 2 … 6. Cost: O(1). Deterministic.
public struct MosaicBoardSize: Sendable, Hashable {
    /// The rows, 2 … 6.
    public let rows: Int
    /// The columns, 2 … 6.
    public let columns: Int

    /// The size of the given values, unchecked. Cost: O(1).
    public init(rows: Int, columns: Int) {
        self.rows = rows
        self.columns = columns
    }
}

/// The shape of a difficulty band: what its generated levels may contain (spec "Band shapes", research D2).
///
/// Ranges (checked by the manifest): see the file header. Cost: O(1) to create. Deterministic.
public struct MosaicBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The board sizes a level may draw, 1 … 4 sizes, each of 2 … 6 rows and columns.
    public let sizes: [MosaicBoardSize]
    /// The wall count range, within 0 … 34.
    public let walls: ClosedRange<Int>
    /// The transfer values a level may draw: 1 … 11 values within 1 … 11, strictly ascending.
    public let deltas: [Int]
    /// The movable tile count range, within 2 … 34.
    public let movable: ClosedRange<Int>
    /// The range of pinned squares other than the source, within 0 … 34.
    public let extraPins: ClosedRange<Int>
    /// The largest number of distinct arrangements of the movable tiles, 1 … 1,000,000.
    public let arrangements: Int
    /// The walk length range of the start draw, within 1 … 60.
    public let walk: ClosedRange<Int>
    /// The swap range of generated levels (the solver's fewest swaps), within 1 … 50.
    public let moves: ClosedRange<Int>
    /// The extra swaps of each level's budget, 0 … 10.
    public let slack: Int
    /// The ideas the band's generated levels may use (never `practice`).
    public let ideas: Set<MosaicIdea>
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(|sizes| + |deltas| + |ideas|).
    public init(name: String, sizes: [MosaicBoardSize], walls: ClosedRange<Int>, deltas: [Int],
                movable: ClosedRange<Int>, extraPins: ClosedRange<Int>, arrangements: Int, walk: ClosedRange<Int>,
                moves: ClosedRange<Int>, slack: Int, ideas: Set<MosaicIdea>, attempts: Int) {
        self.name = name
        self.sizes = sizes
        self.walls = walls
        self.deltas = deltas
        self.movable = movable
        self.extraPins = extraPins
        self.arrangements = arrangements
        self.walk = walk
        self.moves = moves
        self.slack = slack
        self.ideas = ideas
        self.attempts = attempts
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g12.curriculum`.
public enum MosaicCurriculumError: ReasonCodedError, Sendable, Equatable {
    /// The manifest itself: "id", "shapes" (not 5) or "authored" (not 10).
    case manifest(String)
    /// A band shape (0-based band) and the field name that is out of range ("band" for a band outside the manifest).
    case shape(band: Int, reason: String)
    /// An authored recipe (0-based index in `authored`) and the field or check that refused it.
    case recipe(index: Int, reason: String)
    /// A generated level (0-based catalog index) found no accepted candidate within its band's attempts; the
    /// rejection counts of that level by reason (`["duplicate": 1]` for a geometry key repeated across bands).
    case exhausted(band: Int, level: Int, rejections: [String: Int])
    /// A stored catalog with another schema (the value found).
    case schema(Int)
    /// A stored catalog whose digest differs from the digest of its entries.
    case digest
    /// A missing, unreadable or malformed stored catalog.
    case resource

    /// The stable reason code of every refusal: "r3-g12.curriculum". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g12.curriculum" }
}

/// The manifest problems of `CurriculumManifestCheck` and the band-fill failures, carried by the existing `manifest`,
/// `shape`, `recipe` and `exhausted` cases.
extension MosaicCurriculumError: CurriculumFillFailure {}

/// The stored-catalog refusals of `CurriculumDocument.decodeCatalog`, carried by the existing `resource`,
/// `schema(_:)` and `digest` cases.
extension MosaicCurriculumError: CurriculumStoreFailure {}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
public struct MosaicCurriculumManifest: Sendable, Equatable {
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
    /// The id an authored recipe is checked with: "nm-key".
    static let keyID: String = "nm-key"
    /// The budget an authored recipe is checked with: 60.
    static let keyBudget: Int = 60
    /// The longest band name: 32 characters.
    static let maxNameLength: Int = 32
    /// The bounds of a band's board sizes count: 1 … 4.
    static let sizeCountBounds: ClosedRange<Int> = 1...4
    /// The bounds of a band's wall count: 0 … 34 (a 6 × 6 board keeps at least 2 open squares).
    static let wallBounds: ClosedRange<Int> = 0...34
    /// The bounds of a band's transfer values: 1 … 11.
    static let deltaBounds: ClosedRange<Int> = 1...11
    /// The bounds of a band's movable tile count: 2 … 34.
    static let movableBounds: ClosedRange<Int> = 2...34
    /// The bounds of a band's extra pin count: 0 … 34.
    static let extraPinBounds: ClosedRange<Int> = 0...34
    /// The bounds of a band's largest arrangement count: 1 … 1,000,000.
    static let arrangementBounds: ClosedRange<Int> = 1...1_000_000
    /// The bounds of a band's walk length: 1 … 60.
    static let walkBounds: ClosedRange<Int> = 1...60
    /// The bounds of a band's swap range: 1 … 50.
    static let moveBounds: ClosedRange<Int> = 1...50
    /// The bounds of a slack: 0 … 10.
    static let slackBounds: ClosedRange<Int> = 0...10
    /// The bounds of a band's attempts per level: 1 … 10,000.
    static let attemptBounds: ClosedRange<Int> = 1...10_000

    /// The catalog id, a lowercase slug of 1 … 64 characters.
    public let id: String
    /// The seed every generated level derives from (any 64-bit value).
    public let seed: UInt64
    /// The 5 band shapes in band order.
    public let shapes: [MosaicBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [MosaicRecipe]

    /// A checked manifest (see the file header for the ranges and order).
    ///
    /// Range: any values; seeds 0 … `UInt64.max` are all valid. Cost: O(shapes + recipes · level checks), each a
    /// level build, one board check and one judgement. Deterministic.
    /// - Throws: the first ``MosaicCurriculumError`` (`manifest`, `shape` or `recipe`) in the validation order.
    public init(id: String, seed: UInt64, shapes: [MosaicBandShape],
                authored: [MosaicRecipe]) throws(MosaicCurriculumError) {
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else { throw .manifest("id") }
        try CurriculumManifestCheck.validate(
            shapes: shapes, authored: authored, bandCount: Self.bandCount, authoredPerBand: Self.authoredPerBand,
            as: MosaicCurriculumError.self, shapeProblem: Self.shapeProblem, recipeProblem: Self.recipeProblem)
        self.id = id
        self.seed = seed
        self.shapes = shapes
        self.authored = authored
    }

    // MARK: Validation

    /// The first out-of-range field of `shape` in the order of the file header, or nil.
    static func shapeProblem(_ shape: MosaicBandShape) -> String? {
        if shape.name.isEmpty || shape.name.count > maxNameLength { return "name" }
        if !sizesFit(shape.sizes) { return "sizes" }
        if !CurriculumText.isWithin(shape.walls, wallBounds) { return "walls" }
        if !deltasFit(shape.deltas) { return "deltas" }
        if !CurriculumText.isWithin(shape.movable, movableBounds) { return "movable" }
        if !CurriculumText.isWithin(shape.extraPins, extraPinBounds) { return "extraPins" }
        if !arrangementBounds.contains(shape.arrangements) { return "arrangements" }
        if !CurriculumText.isWithin(shape.walk, walkBounds) { return "walk" }
        if !CurriculumText.isWithin(shape.moves, moveBounds) { return "moves" }
        if !slackBounds.contains(shape.slack) { return "slack" }
        if shape.ideas.contains(.practice) { return "ideas" }
        if !attemptBounds.contains(shape.attempts) { return "attempts" }
        return nil
    }

    /// Whether `sizes` holds 1 … 4 board sizes, each of 2 … 6 rows and columns.
    static func sizesFit(_ sizes: [MosaicBoardSize]) -> Bool {
        guard sizeCountBounds.contains(sizes.count) else { return false }
        let sides: ClosedRange<Int> = NeonMosaicRouteLevel.minSide...NeonMosaicRouteLevel.maxSide
        for size in sizes where !sides.contains(size.rows) || !sides.contains(size.columns) { return false }
        return true
    }

    /// Whether `deltas` holds 1 … 11 strictly ascending values within 1 … 11.
    static func deltasFit(_ deltas: [Int]) -> Bool {
        guard !deltas.isEmpty, deltas.count <= deltaBounds.count else { return false }
        for index in 0..<deltas.count {
            guard deltaBounds.contains(deltas[index]) else { return false }
            if index > 0 && deltas[index - 1] >= deltas[index] { return false }
        }
        return true
    }

    /// The first refused part of an authored recipe in the order of the file header, or nil.
    static func recipeProblem(_ recipe: MosaicRecipe) -> String? {
        let level: NeonMosaicRouteLevel
        do throws(NeonMosaicRouteError) {
            level = try NeonMosaicRouteCompiler.level(from: recipe, id: keyID, budget: keyBudget)
        } catch {
            return error.reasonCode
        }
        if !NeonMosaicRoutePuzzle(level: level).isBoard(recipe.target)
            || NeonMosaicRouteWave.physicalJudge(level, recipe.target) != .solved {
            return "target"
        }
        if recipe.start == recipe.target { return "start" }
        if !slackBounds.contains(recipe.slack) { return "slack" }
        if recipe.idea == nil { return "idea" }
        guard let note = recipe.note, !note.isEmpty, note.count <= maxNoteLength else { return "note" }
        return nil
    }
}

// MARK: - The standard manifest

extension MosaicCurriculumManifest {
    /// The standard seed: 0x0000_c208_58c7_204b, the archive's first-row seed `c20858c7204b` read as a UInt64 (spec
    /// clarification 6, research D5).
    static let standardSeed: UInt64 = 0x0000_c208_58c7_204b

    /// The standard curriculum: id "neon-mosaic-route", seed ``standardSeed``, the band table of the spec (2,000
    /// attempts per generated level) and the 10 authored teaching recipes (`standardAuthored`, in
    /// `NeonMosaicRouteCurriculum+Authored.swift`).
    ///
    /// Built once per process; a refusal would be a programming error (the manifest tests prove it valid).
    /// Cost: the manifest checks once. Deterministic.
    public static let standard: MosaicCurriculumManifest = {
        do {
            return try MosaicCurriculumManifest(id: "neon-mosaic-route", seed: standardSeed, shapes: standardShapes,
                                                authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The ideas of each band, cumulative (spec "Ideas"): band 1 `swap`, `pin`; band 2 adds `wall`, `stride`; band 3
    /// `echo`, `backward`; band 4 `bigBoard`, `crowd`; band 5 `maze`.
    static let standardIdeas: [Set<MosaicIdea>] = {
        var added: [[MosaicIdea]] = []
        added.append([.swap, .pin])
        added.append([.wall, .stride])
        added.append([.echo, .backward])
        added.append([.bigBoard, .crowd])
        added.append([.maze])
        var result: [Set<MosaicIdea>] = []
        var current: Set<MosaicIdea> = []
        for ideas in added {
            for idea in ideas { current.insert(idea) }
            result.append(current)
        }
        return result
    }()

    /// The transfer values of bands 3 … 5: 1, 4, 5, 7, 8, 11 (hue periods 12 and 3; spec "Band shapes").
    static let wideDeltas: [Int] = [1, 4, 5, 7, 8, 11]

    /// The 5 band shapes of the spec table, 2,000 attempts per generated level (the planning probe may only narrow
    /// them, never above 10,000 attempts).
    static let standardShapes: [MosaicBandShape] = {
        var shapes: [MosaicBandShape] = []
        shapes.append(MosaicBandShape(
            name: "first-light",
            sizes: [MosaicBoardSize(rows: 2, columns: 3), MosaicBoardSize(rows: 3, columns: 3)],
            walls: 0...0, deltas: [1], movable: 3...4, extraPins: 1...5, arrangements: 24, walk: 1...3,
            moves: 1...3, slack: 4, ideas: standardIdeas[0], attempts: 2_000))
        shapes.append(MosaicBandShape(
            name: "walls-and-strides",
            sizes: [MosaicBoardSize(rows: 3, columns: 3), MosaicBoardSize(rows: 3, columns: 4)],
            walls: 0...2, deltas: [1, 5], movable: 4...5, extraPins: 2...6, arrangements: 120, walk: 2...8,
            moves: 2...5, slack: 3, ideas: standardIdeas[1], attempts: 2_000))
        shapes.append(MosaicBandShape(
            name: "echoes",
            sizes: [MosaicBoardSize(rows: 3, columns: 4), MosaicBoardSize(rows: 4, columns: 4)],
            walls: 0...2, deltas: wideDeltas, movable: 5...6, extraPins: 4...9, arrangements: 720, walk: 3...10,
            moves: 4...6, slack: 3, ideas: standardIdeas[2], attempts: 2_000))
        shapes.append(MosaicBandShape(
            name: "big-boards",
            sizes: [MosaicBoardSize(rows: 4, columns: 4), MosaicBoardSize(rows: 4, columns: 5)],
            walls: 0...2, deltas: wideDeltas, movable: 6...7, extraPins: 6...11, arrangements: 5_040, walk: 4...14,
            moves: 5...8, slack: 2, ideas: standardIdeas[3], attempts: 2_000))
        shapes.append(MosaicBandShape(
            name: "mazes",
            sizes: [MosaicBoardSize(rows: 5, columns: 5), MosaicBoardSize(rows: 5, columns: 6)],
            walls: 3...5, deltas: wideDeltas, movable: 7...8, extraPins: 9...18, arrangements: 40_320, walk: 5...20,
            moves: 7...10, slack: 2, ideas: standardIdeas[4], attempts: 2_000))
        return shapes
    }()
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its fewest-swap witness, contrast, teaching tag and variety.
///
/// Invariants of a compiled entry: `swapCount == swaps.count`, `solutionCount == 1`, the witness verifies on `level`,
/// `swapCount ≤ level.budget`, `world == index / 10 + 1` and `tier == world`. Cost: O(1) to create. Deterministic.
public struct MosaicCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the id is "nm-" and index + 1 in three digits).
    public let index: Int
    /// The band, 0 … 4.
    public let band: Int
    /// The archive world, 1 … 10: index / 10 + 1.
    public let world: Int
    /// The complexity tier, equal to the world.
    public let tier: Int
    /// Whether the level is one of the band's authored recipes.
    public let authored: Bool
    /// The checked level (its hues are the start arrangement).
    public let level: NeonMosaicRouteLevel
    /// The one solving arrangement.
    public let target: MosaicArrangement
    /// The swaps from the start to the target in the solver's order (the lexicographically first shortest list).
    public let swaps: [CellPair]
    /// The fewest swap count, `swaps.count`.
    public let swapCount: Int
    /// The number of solving arrangements in the whole space (1 for every catalog level).
    public let solutionCount: Int
    /// The solver's backtracking search nodes for this level.
    public let work: Int
    /// The arrangements the solver's breadth-first step discovered for this level.
    public let states: Int
    /// The swap from the target after which the wave does not solve, and the judgement it earns.
    public let contrast: MosaicContrast?
    /// The idea an authored level teaches; nil for generated levels.
    public let idea: MosaicIdea?
    /// The teaching note of an authored level; nil for generated levels.
    public let note: String?
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner`.
    public let variety: [String: Double]

    /// The entry of the given values, unchecked. Cost: O(1).
    public init(index: Int, band: Int, world: Int, tier: Int, authored: Bool, level: NeonMosaicRouteLevel,
                target: MosaicArrangement, swaps: [CellPair], swapCount: Int, solutionCount: Int, work: Int,
                states: Int, contrast: MosaicContrast?, idea: MosaicIdea?, note: String?, palette: String,
                variety: [String: Double]) {
        self.index = index
        self.band = band
        self.world = world
        self.tier = tier
        self.authored = authored
        self.level = level
        self.target = target
        self.swaps = swaps
        self.swapCount = swapCount
        self.solutionCount = solutionCount
        self.work = work
        self.states = states
        self.contrast = contrast
        self.idea = idea
        self.note = note
        self.palette = palette
        self.variety = variety
    }
}

/// The compiled catalog: id, seed, entries in catalog order and the rejection totals of the compilation.
public struct NeonMosaicRouteCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resource name in the module bundle: "NeonMosaicRouteCurriculum" with extension "json".
    public static let resourceName: String = "NeonMosaicRouteCurriculum"

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [MosaicCurriculumEntry]
    /// The rejected generated candidates by reason, summed over the compilation.
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1).
    public init(id: String, seed: UInt64, entries: [MosaicCurriculumEntry], rejections: [String: Int]) {
        self.id = id
        self.seed = seed
        self.entries = entries
        self.rejections = rejections
    }

    /// `CurriculumText.catalogDigest` of the id and, per entry in order, "<level fingerprint> <swapCount> <target
    /// line>" (clarification 5; see the file header): 64 lowercase hex characters.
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

    /// The digest line of `entry` (without its LF), for example "<fingerprint> 2 0,1,2,3,4,5".
    static func digestLine(_ entry: MosaicCurriculumEntry) -> String {
        entry.level.fingerprint + " " + String(entry.swapCount) + " " + entry.target.line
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

    /// Decodes and checks a stored catalog through `CurriculumDocument.decodeCatalog`. Order: the shared document
    /// (unreadable → `resource`; schema → `schema(n)`; malformed fields or seed → `resource`); malformed entries or
    /// levels, rows that name no allowed swap of the level, a contrast reason other than the judgement the level gives,
    /// a target that is not a board, a witness that does not verify, a wrong swap count, world or tier → `resource`;
    /// digest → `digest` (see the file header).
    ///
    /// Range: any bytes. Cost: O(size) plus, per entry, one level decode, one board check, one judgement and one
    /// witness verification (a replay through the puzzle and the play). Deterministic.
    /// - Throws: ``MosaicCurriculumError/resource``, ``MosaicCurriculumError/schema(_:)`` or
    ///   ``MosaicCurriculumError/digest``.
    public static func decode(_ data: Data) throws(MosaicCurriculumError) -> NeonMosaicRouteCurriculum {
        try CurriculumDocument<StoredEntry>.decodeCatalog(
            data, schema: schema, as: MosaicCurriculumError.self,
            build: { (document: CurriculumDocument<StoredEntry>) throws(MosaicCurriculumError)
                -> NeonMosaicRouteCurriculum in
                var entries: [MosaicCurriculumEntry] = []
                entries.reserveCapacity(document.entries.count)
                for stored in document.entries { entries.append(try stored.entry()) }
                return NeonMosaicRouteCurriculum(id: document.id, seed: document.seedValue, entries: entries,
                                                 rejections: document.rejections)
            },
            digest: { (catalog: NeonMosaicRouteCurriculum) -> String in catalog.digest })
    }

    /// Loads and checks the bundled catalog `NeonMosaicRouteCurriculum.json` of the module.
    ///
    /// Range: the bundled resource. Cost: one file read (`CurriculumText.resourceData`) and ``decode(_:)``.
    /// Deterministic for a given resource.
    /// - Throws: ``MosaicCurriculumError/resource`` when the resource is missing or unreadable, else `decode`'s
    ///   error.
    public static func load() throws(MosaicCurriculumError) -> NeonMosaicRouteCurriculum {
        try decode(try resourceBytes())
    }

    /// The raw bytes of the bundled resource (internal: the tests compare them with a canonical re-encoding).
    static func resourceBytes() throws(MosaicCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }

    // MARK: Stored text

    /// The swap of a stored row's square ids, or nil unless both ids name open squares of `level`
    /// (`NeonMosaicRouteWave.square(_:id:)`), the first is the smaller square, the two are orthogonal neighbours and
    /// neither is pinned. Whether the hues differ depends on the arrangement and is left to the replay.
    static func swap(first: String, second: String, level: NeonMosaicRouteLevel) -> CellPair? {
        guard let a = NeonMosaicRouteWave.square(level, id: first),
              let b = NeonMosaicRouteWave.square(level, id: second),
              a < b, level.grid.neighbours(of: a).contains(b),
              !level.pinned.contains(a), !level.pinned.contains(b) else { return nil }
        return CellPair(first: a, second: b)
    }

    /// The contrast of a stored swap and reason at `target`, or nil unless the puzzle applies the swap at the target
    /// and `reason` is the `canonicalText` of `physicalJudge` of the swapped arrangement, which does not solve.
    static func contrast(swap: CellPair, reason: String, target: MosaicArrangement,
                         level: NeonMosaicRouteLevel) -> MosaicContrast? {
        guard let moved = NeonMosaicRoutePuzzle(level: level).apply(swap, to: target) else { return nil }
        let judgement: MosaicJudgement = NeonMosaicRouteWave.physicalJudge(level, moved)
        guard judgement != .solved, judgement.canonicalText == reason else { return nil }
        return MosaicContrast(swap: swap, judgement: judgement)
    }

    // MARK: Stored form

    /// A stored swap row `[first id, second id]` (an array of two strings).
    struct StoredSwap: Codable, Sendable, Equatable {
        let first: String
        let second: String

        /// The row of `pair` on `level`; a square without an id (never in a compiled entry) is stored as "".
        init(_ pair: CellPair, level: NeonMosaicRouteLevel) {
            first = NeonMosaicRouteWave.squareID(level, square: pair.first) ?? ""
            second = NeonMosaicRouteWave.squareID(level, square: pair.second) ?? ""
        }

        init(from decoder: any Decoder) throws {
            var row: any UnkeyedDecodingContainer = try decoder.unkeyedContainer()
            first = try row.decode(String.self)
            second = try row.decode(String.self)
            guard row.isAtEnd else {
                throw DecodingError.dataCorrupted(
                    DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "a swap row has 2 ids"))
            }
        }

        func encode(to encoder: any Encoder) throws {
            var row: any UnkeyedEncodingContainer = encoder.unkeyedContainer()
            try row.encode(first)
            try row.encode(second)
        }

        /// The checked swap on `level`, or nil (see ``NeonMosaicRouteCurriculum/swap(first:second:level:)``).
        func value(level: NeonMosaicRouteLevel) -> CellPair? {
            NeonMosaicRouteCurriculum.swap(first: first, second: second, level: level)
        }
    }

    /// The stored contrast: the swap row and the judgement's `canonicalText`.
    private struct StoredContrast: Codable, Sendable {
        let swap: StoredSwap
        let reason: String
    }

    /// The stored entry; `level` is the level's own canonical JSON object and `target` the hue list.
    private struct StoredEntry: Codable, Sendable {
        let index: Int
        let band: Int
        let world: Int
        let tier: Int
        let authored: Bool
        let level: StoredJSONValue
        let target: [Int]
        let swaps: [StoredSwap]
        let swapCount: Int
        let solutionCount: Int
        let work: Int
        let states: Int
        let contrast: StoredContrast?
        let idea: String?
        let note: String?
        let palette: String
        let variety: [String: Double]

        init(_ entry: MosaicCurriculumEntry) {
            index = entry.index
            band = entry.band
            world = entry.world
            tier = entry.tier
            authored = entry.authored
            level = StoredJSONValue(trustedJSON: entry.level.canonicalData())
            target = entry.target.hues
            var rows: [StoredSwap] = []
            rows.reserveCapacity(entry.swaps.count)
            for pair in entry.swaps { rows.append(StoredSwap(pair, level: entry.level)) }
            swaps = rows
            swapCount = entry.swapCount
            solutionCount = entry.solutionCount
            work = entry.work
            states = entry.states
            if let contrast = entry.contrast {
                self.contrast = StoredContrast(swap: StoredSwap(contrast.swap, level: entry.level),
                                               reason: contrast.judgement.canonicalText)
            } else {
                self.contrast = nil
            }
            idea = entry.idea?.rawValue
            note = entry.note
            palette = entry.palette
            variety = entry.variety
        }

        /// The entry, re-checking the level through its own decoder (its canonical bytes), the idea, the rows against
        /// the level, the swap count, the target, the contrast, the witness (`NeonMosaicRouteReplay.verify`), the
        /// world and the tier.
        func entry() throws(MosaicCurriculumError) -> MosaicCurriculumEntry {
            let levelData: Data
            do { levelData = try CanonicalJSON.data(level) } catch { throw .resource }
            let decoded: NeonMosaicRouteLevel
            do { decoded = try NeonMosaicRouteLevel.decode(levelData) } catch { throw .resource }
            var tag: MosaicIdea? = nil
            if let idea {
                guard let known = MosaicIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            var list: [CellPair] = []
            list.reserveCapacity(swaps.count)
            for row in swaps {
                guard let pair = row.value(level: decoded) else { throw .resource }
                list.append(pair)
            }
            guard swapCount == list.count else { throw .resource }
            let solution: MosaicArrangement = MosaicArrangement(hues: target)
            guard NeonMosaicRoutePuzzle(level: decoded).isBoard(solution) else { throw .resource }
            var breaking: MosaicContrast? = nil
            if let contrast {
                guard let pair = contrast.swap.value(level: decoded),
                      let found = NeonMosaicRouteCurriculum.contrast(swap: pair, reason: contrast.reason,
                                                                     target: solution, level: decoded) else {
                    throw .resource
                }
                breaking = found
            }
            let witness: MosaicWitness = MosaicWitness(
                target: solution, swaps: list, solutionCount: solutionCount, searchWork: work, states: states,
                contrast: breaking, certificate: nil, contradictsFlag: false)
            guard NeonMosaicRouteReplay.verify(decoded, witness: witness) else { throw .resource }
            guard world == NeonMosaicRouteCurriculum.world(of: index), tier == world else { throw .resource }
            return MosaicCurriculumEntry(
                index: index, band: band, world: world, tier: tier, authored: authored, level: decoded,
                target: solution, swaps: list, swapCount: swapCount, solutionCount: solutionCount, work: work,
                states: states, contrast: breaking, idea: tag, note: note, palette: palette, variety: variety)
        }
    }
}
