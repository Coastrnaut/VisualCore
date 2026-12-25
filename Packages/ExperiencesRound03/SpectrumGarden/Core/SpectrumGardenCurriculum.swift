// SpectrumGardenCurriculum — feature R03-G13-03 T-R03G1303-012, 015, 023 (agent D) (FR-R03G1303-001 … 003, 008 …
// 012; SC-R03G1303-001, 004, 005, 007; spec clarifications 2, 3, 5, 6 and clarify Q4, Q5; research D2, D5, D6;
// data-model.md; contracts/curriculum.md). The curriculum of Spectrum Garden: the teaching ideas, the recipes
// (authored and generated levels are both built from a recipe by `SpectrumGardenCompiler`), the five band shapes, the
// manifest (id, seed, shapes, 10 authored recipes), the compiled catalog of 100 entries, its digest and its stored
// JSON resource. Tests: T-R03G1303-011, 014, 018, 020, 022 (`SpectrumGardenCurriculumTests`).
//
// Manifest checks (in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64 characters
// (`manifest("id")`, `CurriculumText.isSlug`); then the shared `CurriculumManifestCheck` with 5 bands and 2 authored
// recipes per band: exactly 5 shapes (`manifest("shapes")`), exactly 10 authored recipes (`manifest("authored")`); per
// shape, in band order (`shape(band:reason:)`, reason the field name): name 1 … 32 characters, sizes 1 … 4 board sizes
// each of 2 … 6 rows and columns, turnable within 1 … 5, pinned within 0 … 30, flowers within 1 … 30, marked within
// 1 … 30, moves within 1 … 56, slack 0 … 10, attempts 1 … 10,000 (ranges through `CurriculumText.isWithin`); per
// authored recipe, in order (`recipe(index:reason:)`): the level initializer's checks through
// `SpectrumGardenCompiler.level(from:id:budget:)` with id "sg-key" and budget 60 (reason the refused field's reason
// code, for example "r3-g13.isolated"); a target of one hue 0 … 11 per lamp that `SpectrumGardenLight.physicalJudge`
// solves on that level ("target"); every pinned lamp's start hue equal to its target hue ("pinned"); one unmarked
// bloom per unmarked flower, each other than the flower's target mix ("bloom"); a start other than the target
// ("start"); slack 0 … 10 ("slack"); an idea ("idea"); a note of 1 … 80 characters ("note"). Because the marked blooms
// are the target mixes, an unmarked bloom equal to its target mix already fails "target" (the flower strays at the
// target), and a start equal to the target already fails the level's own `startSolved` rule; the "bloom" and "start"
// checks stay as the contract's guards. Whether an authored level is fair (one solving setting after its repair
// rounds, a certificate, a contrast, a verifying witness, its ideas taught, no repeated key) is the compiler's
// authored check (`compileBand` refuses the whole band with `recipe(index:reason:)`).
//
// Stored form (schema 1, clarify Q4): the shared `CurriculumDocument` encoded with `CanonicalJSON.encoder`
// (`.sortedKeys`, no whitespace) plus one LF; keys `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16
// lowercase hex digits). An entry holds `authored`, `band`, `contrast` ({reason, turn}: the turn as the row
// [lamp id, direction] with the lamp's bed id "r<row>c<column>" (`SpectrumGardenLight.bedID`) and direction +1 or −1,
// the reason as the judgement's `canonicalText`; absent when nil), `idea` and `note` (absent when nil), `index`,
// `level` (the level's own canonical JSON object as a `StoredJSONValue`, so its fingerprint survives a round trip),
// `moveCount`, `palette`, `solutionCount`, `target` (the hue list), `tier`, `turns` (rows [lamp id, direction]),
// `variety` (JSON numbers), `work` (the solver's visited nodes) and `world`. The digest is
// `CurriculumText.catalogDigest` (SHA-256 hex of "<id>\n" then one line per entry) with the lines
// "<fingerprint> <moveCount> <target line>", the target's `GardenSetting.line`.
//
// Decode order (`CurriculumDocument.decodeCatalog`): the document (unreadable JSON or no schema → `resource`; schema
// other than 1 → `schema(n)`; a missing or mistyped field or a seed that is not the canonical 16 hex digits →
// `resource`); then per entry a level that `SpectrumGardenLevel.decode` refuses (noncanonical included), an unknown
// idea, a turn or contrast row that does not name a turnable lamp of the level (`SpectrumGardenLight.bed(_:id:)`, not
// pinned) with direction +1 or −1, a move count other than the rows' count, a target that is not a setting of the
// level (`SpectrumGardenPuzzle.isBoard`), a contrast whose reason is not the `canonicalText` of the failing
// `physicalJudge` judgement of the turned target (no parser: the text is matched against the judgement the level
// actually gives), a witness that `SpectrumGardenReplay.verify` refuses (which also refuses turns past the budget), a
// world other than index / 10 + 1 or a tier other than the world → `resource`; a stored digest that differs from the
// recomputed one → `digest`. Integers and fixed strings only; no clock, no random source. Modelled on Neon Mosaic
// Route's curriculum (R03-G12-03).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum (spec "Ideas"), introduced in this order (0-based band): `bloom`, `wrap` 0;
/// `shared`, `stray` 1; `pane`, `pinned` 2; `triple`, `hub` 3; `aimed`, `crowd` 4.
///
/// Range: the ten cases. Stored as the raw value. Cost: O(1). Deterministic.
public enum GardenIdea: String, Sendable, Codable, CaseIterable {
    /// Turning lamps until the marked flowers bloom (used by every level).
    case bloom
    /// A witness turn that crosses hue 0 on the ring (11 + 1 → 0 or 0 − 1 → 11).
    case wrap
    /// A marked flower lit by 2 or more turnable lamps.
    case shared
    /// An unmarked flower lit by a turnable lamp (it must stay closed).
    case stray
    /// A pane transfer other than 0.
    case pane
    /// A pinned lamp.
    case pinned
    /// A flower lit by 3 or more turnable lamps.
    case triple
    /// A pinned lamp with 3 or more panes.
    case hub
    /// A level whose construction used a repair round (authored level 9 only).
    case aimed
    /// 5 turnable lamps.
    case crowd
}

/// The recipe of a level: everything but its id and budget, which the compiler sets (research D2, D6).
///
/// Ranges: `rows` and `columns` 2 … 6; `lamps`, `flowers` and `pinned` sorted beds (pinned lamps among the lamps);
/// `panes` one transfer 0 … 11 per pane in `CellGrid.pairs` order; `target` and `start` one hue 0 … 11 per lamp in
/// `lamps` order (the target solves; pinned lamps hold equal hues in both); `unmarkedBlooms` one hue 0 … 11 per
/// unmarked flower in flower order, each other than that flower's target mix; `pattern` the marked flowers, sorted;
/// `slack` 0 … 10; `note` 1 … 80 characters. Checked by ``GardenCurriculumManifest/init(id:seed:shapes:authored:)``
/// for authored recipes and by the level initializer when the compiler builds it. Cost: O(1) to create.
/// Deterministic.
public struct GardenRecipe: Sendable, Equatable {
    /// The garden's rows, 2 … 6.
    public let rows: Int
    /// The garden's columns, 2 … 6.
    public let columns: Int
    /// The lamp beds, sorted ascending.
    public let lamps: [Int]
    /// The flower beds, sorted ascending.
    public let flowers: [Int]
    /// The pinned lamps, sorted ascending.
    public let pinned: [Int]
    /// One transfer 0 … 11 per pane, in `CellGrid.pairs(between: lamps, and: flowers)` order.
    public let panes: [Int]
    /// The hidden solving setting: one hue 0 … 11 per lamp, pinned lamps equal to the start.
    public let target: GardenSetting
    /// The bloom of every unmarked flower, in flower order, each other than its target mix.
    public let unmarkedBlooms: [Int]
    /// The marked flowers (must bloom), sorted ascending.
    public let pattern: [Int]
    /// The level's lamp hues (its start setting); pinned lamps equal to the target.
    public let start: GardenSetting
    /// The extra turns of the budget: budget = turns + slack (at most 60), slack 0 … 10.
    public let slack: Int
    /// The idea an authored level teaches; nil for generated recipes.
    public let idea: GardenIdea?
    /// The one-line teaching note of an authored level (1 … 80 characters); nil for generated recipes.
    public let note: String?

    /// The recipe of the given values, unchecked. Cost: O(1).
    public init(rows: Int, columns: Int, lamps: [Int], flowers: [Int], pinned: [Int], panes: [Int],
                target: GardenSetting, unmarkedBlooms: [Int], pattern: [Int], start: GardenSetting, slack: Int,
                idea: GardenIdea?, note: String?) {
        self.rows = rows
        self.columns = columns
        self.lamps = lamps
        self.flowers = flowers
        self.pinned = pinned
        self.panes = panes
        self.target = target
        self.unmarkedBlooms = unmarkedBlooms
        self.pattern = pattern
        self.start = start
        self.slack = slack
        self.idea = idea
        self.note = note
    }

    /// The bloom of every flower in flower order: a marked flower's target mix (the sum on the ring of lamp hue +
    /// transfer over its panes, at `target`), an unmarked flower's stored bloom in order. Unmarked blooms beyond the
    /// unmarked flowers are appended and missing ones left out, so a recipe with the wrong count yields a bloom list
    /// the level initializer refuses ("r3-g13.bloom").
    ///
    /// Range: any recipe (a board size outside the grid gives mixes of 0; a missing target hue or transfer counts as
    /// 0); values 0 … 11 for the marked flowers. Cost: O(beds + panes · lamps). Deterministic.
    public func blooms() -> [Int] {
        let mixes: [Int] = targetMixes()
        var result: [Int] = []
        result.reserveCapacity(max(flowers.count, unmarkedBlooms.count))
        var cursor: Int = 0
        for index in 0..<flowers.count {
            if pattern.contains(flowers[index]) {
                result.append(mixes[index])
            } else if cursor < unmarkedBlooms.count {
                result.append(unmarkedBlooms[cursor])
                cursor += 1
            }
        }
        while cursor < unmarkedBlooms.count {
            result.append(unmarkedBlooms[cursor])
            cursor += 1
        }
        return result
    }

    /// The mix of every flower at `target` in flower order, 0 … 11 (see ``blooms()``).
    func targetMixes() -> [Int] {
        let ring: Int = SpectrumGardenLight.domainSize
        var sums: [Int] = Array(repeating: 0, count: flowers.count)
        guard let grid = CellGrid(rows: rows, columns: columns) else { return sums }
        let lampSet: Set<Int> = Set(lamps)
        let pairs: [CellPair] = grid.pairs(between: lampSet, and: Set(flowers))
        for paneIndex in 0..<pairs.count {
            let pair: CellPair = pairs[paneIndex]
            let lamp: Int = lampSet.contains(pair.first) ? pair.first : pair.second
            let flower: Int = lamp == pair.first ? pair.second : pair.first
            guard let lampIndex = lamps.firstIndex(of: lamp),
                  let flowerIndex = flowers.firstIndex(of: flower) else { continue }
            let hue: Int = lampIndex < target.hues.count ? target.hues[lampIndex] : 0
            let transfer: Int = paneIndex < panes.count ? panes[paneIndex] : 0
            sums[flowerIndex] += hue + transfer
        }
        var result: [Int] = []
        result.reserveCapacity(sums.count)
        for sum in sums { result.append((sum % ring + ring) % ring) }
        return result
    }
}

/// A board size of a band shape: rows × columns.
///
/// Range (checked by the manifest): rows and columns 2 … 6. Cost: O(1). Deterministic.
public struct GardenBoardSize: Sendable, Hashable {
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
public struct GardenBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The board sizes a level may draw, 1 … 4 sizes, each of 2 … 6 rows and columns.
    public let sizes: [GardenBoardSize]
    /// The turnable lamp count range, within 1 … 5.
    public let turnable: ClosedRange<Int>
    /// The pinned lamp count range, within 0 … 30.
    public let pinned: ClosedRange<Int>
    /// The flower count range, within 1 … 30.
    public let flowers: ClosedRange<Int>
    /// The drawn marked flower count range, within 1 … 30 (the spine raises it to at least the turnable count).
    public let marked: ClosedRange<Int>
    /// Whether pane transfers are drawn 0 … 11 (false: every transfer is 0).
    public let drawsTransfers: Bool
    /// The turn range of generated levels (the solver's fewest turns), within 1 … 56.
    public let moves: ClosedRange<Int>
    /// The extra turns of each level's budget, 0 … 10.
    public let slack: Int
    /// The ideas the band's generated levels may use.
    public let ideas: Set<GardenIdea>
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(|sizes| + |ideas|).
    public init(name: String, sizes: [GardenBoardSize], turnable: ClosedRange<Int>, pinned: ClosedRange<Int>,
                flowers: ClosedRange<Int>, marked: ClosedRange<Int>, drawsTransfers: Bool, moves: ClosedRange<Int>,
                slack: Int, ideas: Set<GardenIdea>, attempts: Int) {
        self.name = name
        self.sizes = sizes
        self.turnable = turnable
        self.pinned = pinned
        self.flowers = flowers
        self.marked = marked
        self.drawsTransfers = drawsTransfers
        self.moves = moves
        self.slack = slack
        self.ideas = ideas
        self.attempts = attempts
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g13.curriculum`.
///
/// Range: the seven cases. Cost: O(1). Deterministic.
public enum GardenCurriculumError: ReasonCodedError, Sendable, Equatable {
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

    /// The stable reason code of every refusal: "r3-g13.curriculum". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g13.curriculum" }
}

/// The manifest problems of `CurriculumManifestCheck` and the band-fill failures, carried by the existing `manifest`,
/// `shape`, `recipe` and `exhausted` cases.
extension GardenCurriculumError: CurriculumFillFailure {}

/// The stored-catalog refusals of `CurriculumDocument.decodeCatalog`, carried by the existing `resource`,
/// `schema(_:)` and `digest` cases.
extension GardenCurriculumError: CurriculumStoreFailure {}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
///
/// Range: only checked values (see the file header). Cost: O(1) to read. Deterministic.
public struct GardenCurriculumManifest: Sendable, Equatable {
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
    /// The id an authored recipe is checked with: "sg-key".
    static let keyID: String = "sg-key"
    /// The budget an authored recipe is checked with: 60.
    static let keyBudget: Int = 60
    /// The longest band name: 32 characters.
    static let maxNameLength: Int = 32
    /// The bounds of a band's board size count: 1 … 4.
    static let sizeCountBounds: ClosedRange<Int> = 1...4
    /// The bounds of a band's turnable lamp count: 1 … 5 (`SpectrumGardenLevel.maxTurnable`).
    static let turnableBounds: ClosedRange<Int> = 1...SpectrumGardenLevel.maxTurnable
    /// The bounds of a band's pinned lamp count: 0 … 30.
    static let pinnedBounds: ClosedRange<Int> = 0...30
    /// The bounds of a band's flower count: 1 … 30.
    static let flowerBounds: ClosedRange<Int> = 1...30
    /// The bounds of a band's marked flower count: 1 … 30.
    static let markedBounds: ClosedRange<Int> = 1...30
    /// The bounds of a band's turn range: 1 … 56.
    static let moveBounds: ClosedRange<Int> = 1...56
    /// The bounds of a slack: 0 … 10.
    static let slackBounds: ClosedRange<Int> = 0...10
    /// The bounds of a band's attempts per level: 1 … 10,000.
    static let attemptBounds: ClosedRange<Int> = 1...10_000

    /// The catalog id, a lowercase slug of 1 … 64 characters.
    public let id: String
    /// The seed every generated level derives from (any 64-bit value).
    public let seed: UInt64
    /// The 5 band shapes in band order.
    public let shapes: [GardenBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [GardenRecipe]

    /// A checked manifest (see the file header for the ranges and order).
    ///
    /// Range: any values; seeds 0 … `UInt64.max` are all valid. Cost: O(shapes + recipes · level checks), each a
    /// level build and a few judgements. Deterministic.
    /// - Throws: the first ``GardenCurriculumError`` (`manifest`, `shape` or `recipe`) in the validation order.
    public init(id: String, seed: UInt64, shapes: [GardenBandShape],
                authored: [GardenRecipe]) throws(GardenCurriculumError) {
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else { throw .manifest("id") }
        try CurriculumManifestCheck.validate(
            shapes: shapes, authored: authored, bandCount: Self.bandCount, authoredPerBand: Self.authoredPerBand,
            as: GardenCurriculumError.self, shapeProblem: Self.shapeProblem, recipeProblem: Self.recipeProblem)
        self.id = id
        self.seed = seed
        self.shapes = shapes
        self.authored = authored
    }

    // MARK: Validation

    /// The first out-of-range field of `shape` in the order of the file header, or nil.
    static func shapeProblem(_ shape: GardenBandShape) -> String? {
        if shape.name.isEmpty || shape.name.count > maxNameLength { return "name" }
        if !sizesFit(shape.sizes) { return "sizes" }
        if !CurriculumText.isWithin(shape.turnable, turnableBounds) { return "turnable" }
        if !CurriculumText.isWithin(shape.pinned, pinnedBounds) { return "pinned" }
        if !CurriculumText.isWithin(shape.flowers, flowerBounds) { return "flowers" }
        if !CurriculumText.isWithin(shape.marked, markedBounds) { return "marked" }
        if !CurriculumText.isWithin(shape.moves, moveBounds) { return "moves" }
        if !slackBounds.contains(shape.slack) { return "slack" }
        if !attemptBounds.contains(shape.attempts) { return "attempts" }
        return nil
    }

    /// Whether `sizes` holds 1 … 4 board sizes, each of 2 … 6 rows and columns.
    static func sizesFit(_ sizes: [GardenBoardSize]) -> Bool {
        guard sizeCountBounds.contains(sizes.count) else { return false }
        let sides: ClosedRange<Int> = SpectrumGardenLevel.minSide...SpectrumGardenLevel.maxSide
        for size in sizes where !sides.contains(size.rows) || !sides.contains(size.columns) { return false }
        return true
    }

    /// The first refused part of an authored recipe in the order of the file header, or nil.
    static func recipeProblem(_ recipe: GardenRecipe) -> String? {
        let level: SpectrumGardenLevel
        do throws(SpectrumGardenError) {
            level = try SpectrumGardenCompiler.level(from: recipe, id: keyID, budget: keyBudget)
        } catch {
            return error.reasonCode
        }
        let target: GardenSetting = recipe.target
        guard target.hues.count == level.lamps.count else { return "target" }
        for hue in target.hues where !SpectrumGardenLevel.hueRange.contains(hue) { return "target" }
        if SpectrumGardenLight.physicalJudge(level, target) != .solved { return "target" }
        for pin in level.pinned {
            guard let position = level.lamps.firstIndex(of: pin),
                  level.lampHues[position] == target.hues[position] else { return "pinned" }
        }
        var unmarked: Int = 0
        for index in 0..<level.flowers.count where !level.pattern.contains(level.flowers[index]) {
            unmarked += 1
            let mix: Int? = SpectrumGardenLight.mix(level, target, flower: level.flowers[index])
            if mix == level.blooms[index] { return "bloom" }
        }
        if recipe.unmarkedBlooms.count != unmarked { return "bloom" }
        if recipe.start == target { return "start" }
        if !slackBounds.contains(recipe.slack) { return "slack" }
        if recipe.idea == nil { return "idea" }
        guard let note = recipe.note, !note.isEmpty, note.count <= maxNoteLength else { return "note" }
        return nil
    }
}

// MARK: - The standard manifest

extension GardenCurriculumManifest {
    /// The standard seed: 0x0000_0d20_d4ea_c3c6, the archive's first-row seed `0d20d4eac3c6` read as a UInt64 (spec
    /// clarification 6, research D5).
    static let standardSeed: UInt64 = 0x0000_0d20_d4ea_c3c6

    /// The standard curriculum: id "spectrum-garden", seed ``standardSeed``, the band table of the spec (2,000
    /// attempts per generated level) and the 10 authored teaching recipes (`standardAuthored`, in
    /// `SpectrumGardenCurriculum+Authored.swift`).
    ///
    /// Range: one fixed value. Built once per process; a refusal would be a programming error (the manifest tests
    /// prove it valid). Cost: the manifest checks once. Deterministic.
    public static let standard: GardenCurriculumManifest = {
        do {
            return try GardenCurriculumManifest(id: "spectrum-garden", seed: standardSeed, shapes: standardShapes,
                                                authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The ideas each band's generated levels may use, cumulative (spec band table, column "Allowed"): band 1
    /// `bloom`, `wrap`; band 2 adds `shared`, `stray`; band 3 `pane`, `pinned`; band 4 `triple`, `hub`; band 5
    /// `crowd`. `aimed` (a repair round) is taught by authored level 9 alone and allowed to no generated level.
    static let standardIdeas: [Set<GardenIdea>] = {
        var added: [[GardenIdea]] = []
        added.append([.bloom, .wrap])
        added.append([.shared, .stray])
        added.append([.pane, .pinned])
        added.append([.triple, .hub])
        added.append([.crowd])
        var result: [Set<GardenIdea>] = []
        var current: Set<GardenIdea> = []
        for ideas in added {
            for idea in ideas { current.insert(idea) }
            result.append(current)
        }
        return result
    }()

    /// The 5 band shapes of the spec table, 2,000 attempts per generated level (the planning probe may only narrow
    /// them, never above 10,000 attempts).
    static let standardShapes: [GardenBandShape] = {
        var shapes: [GardenBandShape] = []
        shapes.append(GardenBandShape(
            name: "first-light", sizes: [GardenBoardSize(rows: 3, columns: 3)],
            turnable: 1...2, pinned: 0...0, flowers: 2...2, marked: 2...2, drawsTransfers: false,
            moves: 2...4, slack: 4, ideas: standardIdeas[0], attempts: 2_000))
        shapes.append(GardenBandShape(
            name: "shared-light", sizes: [GardenBoardSize(rows: 3, columns: 4)],
            turnable: 2...3, pinned: 0...0, flowers: 3...4, marked: 2...3, drawsTransfers: false,
            moves: 4...8, slack: 4, ideas: standardIdeas[1], attempts: 2_000))
        shapes.append(GardenBandShape(
            name: "glass-and-pins", sizes: [GardenBoardSize(rows: 4, columns: 4)],
            turnable: 3...3, pinned: 1...2, flowers: 4...5, marked: 3...3, drawsTransfers: true,
            moves: 7...11, slack: 3, ideas: standardIdeas[2], attempts: 2_000))
        shapes.append(GardenBandShape(
            name: "crowded-beds",
            sizes: [GardenBoardSize(rows: 4, columns: 5), GardenBoardSize(rows: 5, columns: 5)],
            turnable: 4...4, pinned: 1...3, flowers: 5...6, marked: 4...4, drawsTransfers: true,
            moves: 10...15, slack: 3, ideas: standardIdeas[3], attempts: 2_000))
        shapes.append(GardenBandShape(
            name: "full-garden",
            sizes: [GardenBoardSize(rows: 5, columns: 5), GardenBoardSize(rows: 5, columns: 6),
                    GardenBoardSize(rows: 6, columns: 6)],
            turnable: 5...5, pinned: 2...4, flowers: 6...8, marked: 5...5, drawsTransfers: true,
            moves: 13...20, slack: 2, ideas: standardIdeas[4], attempts: 2_000))
        return shapes
    }()
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its fewest-turn witness, contrast, teaching tag and variety.
///
/// Invariants of a compiled entry: `moveCount == turns.count`, `solutionCount == 1`, the witness verifies on `level`,
/// `moveCount ≤ level.budget`, `world == index / 10 + 1` and `tier == world`. Cost: O(1) to create. Deterministic.
public struct GardenCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the id is "sg-" and index + 1 in three digits).
    public let index: Int
    /// The band, 0 … 4.
    public let band: Int
    /// The archive world, 1 … 10: index / 10 + 1.
    public let world: Int
    /// The complexity tier, equal to the world.
    public let tier: Int
    /// Whether the level is one of the band's authored recipes.
    public let authored: Bool
    /// The checked level (its lamp hues are the start setting).
    public let level: SpectrumGardenLevel
    /// The one solving setting (one hue per lamp).
    public let target: GardenSetting
    /// The turns from the start to the target in the solver's order.
    public let turns: [DialTurn]
    /// The fewest turn count, `turns.count`.
    public let moveCount: Int
    /// The number of solving settings in the whole space (1 for every catalog level).
    public let solutionCount: Int
    /// The solver's visited search nodes for this level.
    public let work: Int
    /// The turn from the target after which the garden does not solve, and the judgement it earns.
    public let contrast: GardenContrast?
    /// The idea an authored level teaches; nil for generated levels.
    public let idea: GardenIdea?
    /// The teaching note of an authored level; nil for generated levels.
    public let note: String?
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner`.
    public let variety: [String: Double]

    /// The entry of the given values, unchecked. Cost: O(1).
    public init(index: Int, band: Int, world: Int, tier: Int, authored: Bool, level: SpectrumGardenLevel,
                target: GardenSetting, turns: [DialTurn], moveCount: Int, solutionCount: Int, work: Int,
                contrast: GardenContrast?, idea: GardenIdea?, note: String?, palette: String,
                variety: [String: Double]) {
        self.index = index
        self.band = band
        self.world = world
        self.tier = tier
        self.authored = authored
        self.level = level
        self.target = target
        self.turns = turns
        self.moveCount = moveCount
        self.solutionCount = solutionCount
        self.work = work
        self.contrast = contrast
        self.idea = idea
        self.note = note
        self.palette = palette
        self.variety = variety
    }
}

/// The compiled catalog: id, seed, entries in catalog order and the rejection totals of the compilation.
///
/// Range: any values (``decode(_:)`` and the compiler produce checked ones). Cost: O(1) to create. Deterministic.
public struct SpectrumGardenCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resource name in the module bundle: "SpectrumGardenCurriculum" with extension "json".
    public static let resourceName: String = "SpectrumGardenCurriculum"

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [GardenCurriculumEntry]
    /// The rejected generated candidates by reason, summed over the compilation.
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1).
    public init(id: String, seed: UInt64, entries: [GardenCurriculumEntry], rejections: [String: Int]) {
        self.id = id
        self.seed = seed
        self.entries = entries
        self.rejections = rejections
    }

    /// `CurriculumText.catalogDigest` of the id and, per entry in order, "<level fingerprint> <moveCount> <target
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

    /// The digest line of `entry` (without its LF), for example "<fingerprint> 3 5,2".
    static func digestLine(_ entry: GardenCurriculumEntry) -> String {
        entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line
    }

    /// The number of turnable lamps of `level` whose hue at `target` differs from the start (the witness's
    /// `changedVariables`); a lamp missing from `target` counts as changed.
    static func changedLamps(_ level: SpectrumGardenLevel, target: GardenSetting) -> Int {
        var changed: Int = 0
        for lamp in level.turnableLamps {
            guard let position = level.lamps.firstIndex(of: lamp) else { continue }
            if position >= target.hues.count || target.hues[position] != level.lampHues[position] { changed += 1 }
        }
        return changed
    }

    /// The witness stored in `entry`, as `SpectrumGardenReplay.verify` takes it: target, turns, changed lamps,
    /// solution count, work and contrast; no certificate (the stored form keeps none).
    static func witness(_ entry: GardenCurriculumEntry) -> GardenWitness {
        GardenWitness(target: entry.target, moves: entry.turns,
                      changedVariables: changedLamps(entry.level, target: entry.target),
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

    /// Decodes and checks a stored catalog through `CurriculumDocument.decodeCatalog`. Order: the shared document
    /// (unreadable → `resource`; schema → `schema(n)`; malformed fields or seed → `resource`); malformed entries or
    /// levels, rows that name no turnable lamp of the level, a wrong move count, a target that is not a setting of the
    /// level, a contrast reason other than the judgement the level gives, a witness that does not verify, a wrong
    /// world or tier → `resource`; digest → `digest` (see the file header).
    ///
    /// Range: any bytes. Cost: O(size) plus, per entry, one level decode, one board check, one judgement and one
    /// witness verification (a replay through the puzzle and the play). Deterministic.
    /// - Throws: ``GardenCurriculumError/resource``, ``GardenCurriculumError/schema(_:)`` or
    ///   ``GardenCurriculumError/digest``.
    public static func decode(_ data: Data) throws(GardenCurriculumError) -> SpectrumGardenCurriculum {
        try CurriculumDocument<StoredEntry>.decodeCatalog(
            data, schema: schema, as: GardenCurriculumError.self,
            build: { (document: CurriculumDocument<StoredEntry>) throws(GardenCurriculumError)
                -> SpectrumGardenCurriculum in
                var entries: [GardenCurriculumEntry] = []
                entries.reserveCapacity(document.entries.count)
                for stored in document.entries { entries.append(try stored.entry()) }
                return SpectrumGardenCurriculum(id: document.id, seed: document.seedValue, entries: entries,
                                                rejections: document.rejections)
            },
            digest: { (catalog: SpectrumGardenCurriculum) -> String in catalog.digest })
    }

    /// Loads and checks the bundled catalog `SpectrumGardenCurriculum.json` of the module.
    ///
    /// Range: the bundled resource. Cost: one file read (`CurriculumText.resourceData`) and ``decode(_:)``.
    /// Deterministic for a given resource.
    /// - Throws: ``GardenCurriculumError/resource`` when the resource is missing or unreadable, else `decode`'s
    ///   error.
    public static func load() throws(GardenCurriculumError) -> SpectrumGardenCurriculum {
        try decode(try resourceBytes())
    }

    /// The raw bytes of the bundled resource (internal: the tests compare them with a canonical re-encoding).
    static func resourceBytes() throws(GardenCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }

    // MARK: Stored text

    /// The turn of a stored row, or nil unless `id` names a lamp of `level` (`SpectrumGardenLight.bed(_:id:)`, the
    /// exact inverse of `bedID`) that is not pinned, and `direction` is +1 or −1.
    static func turn(id: String, direction: Int, level: SpectrumGardenLevel) -> DialTurn? {
        guard let bed = SpectrumGardenLight.bed(level, id: id), level.lamps.contains(bed),
              !level.pinned.contains(bed) else { return nil }
        return DialTurn(control: bed, direction: direction)
    }

    /// The contrast of a stored turn and reason at `target`, or nil unless the light turns the lamp at the target and
    /// `reason` is the `canonicalText` of `physicalJudge` of the turned setting, which does not solve.
    static func contrast(turn: DialTurn, reason: String, target: GardenSetting,
                         level: SpectrumGardenLevel) -> GardenContrast? {
        guard let moved = SpectrumGardenLight.turned(level, target, turn) else { return nil }
        let judgement: GardenJudgement = SpectrumGardenLight.physicalJudge(level, moved)
        guard judgement != .solved, judgement.canonicalText == reason else { return nil }
        return GardenContrast(move: turn, reason: judgement)
    }

    // MARK: Stored form

    /// A stored turn row `[lamp id, direction]` (a string and an integer).
    struct StoredTurn: Codable, Sendable, Equatable {
        let lamp: String
        let direction: Int

        /// The row of `turn` on `level`; a bed without an id (never in a compiled entry) is stored as "".
        init(_ turn: DialTurn, level: SpectrumGardenLevel) {
            lamp = SpectrumGardenLight.bedID(level, bed: turn.control) ?? ""
            direction = turn.direction
        }

        init(from decoder: any Decoder) throws {
            var row: any UnkeyedDecodingContainer = try decoder.unkeyedContainer()
            lamp = try row.decode(String.self)
            direction = try row.decode(Int.self)
            guard row.isAtEnd else {
                throw DecodingError.dataCorrupted(
                    DecodingError.Context(codingPath: decoder.codingPath,
                                          debugDescription: "a turn row has a lamp id and a direction"))
            }
        }

        func encode(to encoder: any Encoder) throws {
            var row: any UnkeyedEncodingContainer = encoder.unkeyedContainer()
            try row.encode(lamp)
            try row.encode(direction)
        }

        /// The checked turn on `level`, or nil (see ``SpectrumGardenCurriculum/turn(id:direction:level:)``).
        func value(level: SpectrumGardenLevel) -> DialTurn? {
            SpectrumGardenCurriculum.turn(id: lamp, direction: direction, level: level)
        }
    }

    /// The stored contrast: the turn row and the judgement's `canonicalText`.
    private struct StoredContrast: Codable, Sendable {
        let turn: StoredTurn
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
        let turns: [StoredTurn]
        let moveCount: Int
        let solutionCount: Int
        let work: Int
        let contrast: StoredContrast?
        let idea: String?
        let note: String?
        let palette: String
        let variety: [String: Double]

        init(_ entry: GardenCurriculumEntry) {
            index = entry.index
            band = entry.band
            world = entry.world
            tier = entry.tier
            authored = entry.authored
            level = StoredJSONValue(trustedJSON: entry.level.canonicalData())
            target = entry.target.hues
            var rows: [StoredTurn] = []
            rows.reserveCapacity(entry.turns.count)
            for turn in entry.turns { rows.append(StoredTurn(turn, level: entry.level)) }
            turns = rows
            moveCount = entry.moveCount
            solutionCount = entry.solutionCount
            work = entry.work
            if let contrast = entry.contrast {
                self.contrast = StoredContrast(turn: StoredTurn(contrast.move, level: entry.level),
                                               reason: contrast.reason.canonicalText)
            } else {
                self.contrast = nil
            }
            idea = entry.idea?.rawValue
            note = entry.note
            palette = entry.palette
            variety = entry.variety
        }

        /// The entry, re-checking the level through its own decoder (its canonical bytes), the idea, the rows against
        /// the level, the move count, the target, the contrast, the witness (`SpectrumGardenReplay.verify`), the world
        /// and the tier.
        func entry() throws(GardenCurriculumError) -> GardenCurriculumEntry {
            let levelData: Data
            do { levelData = try CanonicalJSON.data(level) } catch { throw .resource }
            let decoded: SpectrumGardenLevel
            do { decoded = try SpectrumGardenLevel.decode(levelData) } catch { throw .resource }
            var tag: GardenIdea? = nil
            if let idea {
                guard let known = GardenIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            var list: [DialTurn] = []
            list.reserveCapacity(turns.count)
            for row in turns {
                guard let turn = row.value(level: decoded) else { throw .resource }
                list.append(turn)
            }
            guard moveCount == list.count else { throw .resource }
            let solution: GardenSetting = GardenSetting(hues: target)
            guard SpectrumGardenPuzzle(level: decoded).isBoard(solution) else { throw .resource }
            var breaking: GardenContrast? = nil
            if let contrast {
                guard let turn = contrast.turn.value(level: decoded),
                      let found = SpectrumGardenCurriculum.contrast(turn: turn, reason: contrast.reason,
                                                                    target: solution, level: decoded) else {
                    throw .resource
                }
                breaking = found
            }
            let entry: GardenCurriculumEntry = GardenCurriculumEntry(
                index: index, band: band, world: world, tier: tier, authored: authored, level: decoded,
                target: solution, turns: list, moveCount: moveCount, solutionCount: solutionCount, work: work,
                contrast: breaking, idea: tag, note: note, palette: palette, variety: variety)
            guard SpectrumGardenReplay.verify(decoded, witness: SpectrumGardenCurriculum.witness(entry)) else {
                throw .resource
            }
            guard world == SpectrumGardenCurriculum.world(of: index), tier == world else { throw .resource }
            return entry
        }
    }
}
