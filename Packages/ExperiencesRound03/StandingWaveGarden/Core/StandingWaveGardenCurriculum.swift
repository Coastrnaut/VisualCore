// StandingWaveGardenCurriculum — feature R03-G10-03 T-R03G1003-012, 015, 023 (agent D) (FR-R03G1003-001 … 003, 008 …
// 012; SC-R03G1003-001, 004, 005, 007; clarifications 2 and 4; research D5, D7, D9, D10; data-model.md;
// contracts/curriculum.md and contracts/curriculum-lifts.md). The curriculum of Standing Wave Garden: the teaching
// ideas, the recipes (authored and generated levels are both built from a recipe by `StandingWaveGardenCompiler`), the
// five band shapes, the manifest (id, seed, shapes, 10 authored recipes), the compiled catalog of 100 entries, its
// digest and its stored JSON resource. Tests: T-R03G1003-011, 014, 018, 020, 022 (`StandingWaveGardenCurriculumTests`).
//
// Manifest checks (in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64 characters
// (`manifest("id")`, `CurriculumText.isSlug`); then the shared `CurriculumManifestCheck` with 5 bands and 2 authored
// recipes per band: exactly 5 shapes (`manifest("shapes")`), exactly 10 authored recipes (`manifest("authored")`); per
// shape, in band order (`shape(band:reason:)`, reason the field name): name 1 … 32 characters, walls within 1 … 4,
// widths within 8 … 96, dials within 1 … 9, wallDials 0 … walls.upper, modeDials 0 … walls.upper + 1, wallList within
// 2 … 16, modeList within 2 … 6, maxAmplitude 1 … 4, seeds within 1 … 12, thorns within 0 … 12, halfWidth within
// 0 … 16, ideas without `practice`, moves within 1 … 32, slack 0 … 10, attempts 1 … 10,000 (ranges through
// `CurriculumText.isWithin`); per authored recipe, in order (`recipe(index:reason:)`): the level initializer's checks
// with id "swg-key" and budget 60 (reason the refused field's reason code, for example "r3-g10.window"), the target a
// board of the level (`StandingWaveGardenPuzzle(level:).isBoard(_:)`) that `StandingWaveGardenField.judge` solves
// ("target"), the start (every wall's position and every bed's mode) other than the target ("start"), slack 0 … 10
// ("slack"), an idea ("idea"), and a note of 1 … 80 characters ("note"). Whether an authored level is fair (one solving
// setting, a certificate, a contrast, a verifying witness, its ideas taught) is the compiler's acceptance check
// (`compileBand` refuses the whole band with `recipe(index:reason:)` and the rejection key).
//
// Stored form (schema 1, research D7): the shared `CurriculumDocument` encoded with `CanonicalJSON.encoder`
// (`.sortedKeys`, no whitespace) plus one LF; keys `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16
// lowercase hex digits). An entry holds `authored`, `band`, `changedVariables`, `contrast` ({move, reason}: the move
// as `[control, direction]` with control "bed<j>.mode" or "wall<i>.position", the play's control ids, and the reason as
// the judgement's `canonicalText`; absent when nil), `idea` (absent when nil), `index`, `level` (the level's own
// canonical JSON object as a `StoredJSONValue`, so its fingerprint survives a round trip), `moveCount`, `moves` (rows
// `[control, direction]`, direction ±1), `note` (absent when nil), `palette`, `solutionCount`, `target` ({modes,
// walls}), `tier`, `variety` (JSON numbers), `work` (the solver's visited nodes) and `world`. The digest is
// `CurriculumText.catalogDigest` (SHA-256 hex of "<id>\n" then one line per entry) with the lines "<fingerprint>
// <moveCount> <target line>", the target's `GardenSetting.line` ("w=…;m=…", spec clarification 4). Decode order
// (`CurriculumDocument.decodeCatalog`): the document (unreadable JSON or no schema → `resource`; schema other than 1 →
// `schema(n)`; a missing or mistyped field or a seed that is not the canonical 16 hex digits → `resource`); then per
// entry a level that `StandingWaveGardenLevel.decode` refuses (noncanonical included), an unknown idea, a move or
// contrast row that is not [`GardenDial(controlID:)` text, ±1], a reason text that does not parse as
// `seedOutsideSocket` or `thornSnagged` with canonical integers, a move count other than the rows' count, a world
// other than index / 10 + 1 or a tier other than the world → `resource`; a stored digest that differs from the
// recomputed one → `digest`. Integers and fixed strings only; no clock, no random source. Modelled on Polar
// Waveglass's curriculum (R03-G09-03).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum (spec "Ideas"), introduced in this order (0-based band): `wallDial`, `modeDial`
/// 0; `thorn`, `trough` 1; `restingSeed`, `twoWalls` 2; `bedChange`, `twoModes` 3; `fourWalls` 4.
///
/// `practice` tags an authored level that repeats its band's ideas with a harder start; no level uses it. Stored as
/// the raw value. Cost: O(1). Deterministic.
public enum GardenIdea: String, Sendable, Codable, CaseIterable {
    /// A wall whose position dial moves (more than one allowed position).
    case wallDial
    /// A bed whose mode dial turns (more than one allowed mode).
    case modeDial
    /// At least one thorn.
    case thorn
    /// A seed whose socket lies wholly below the rest line (hi < 0).
    case trough
    /// A seed whose socket holds the rest line (lo ≤ 0 ≤ hi).
    case restingSeed
    /// Two or more walls whose position dials move.
    case twoWalls
    /// A seed inside the span (first … last allowed position) of an adjustable wall, so it changes bed.
    case bedChange
    /// Two or more beds whose mode dials turn.
    case twoModes
    /// Four walls.
    case fourWalls
    /// An authored level that practises its band's ideas with a harder start (a tag only).
    case practice
}

/// The recipe of a level: everything but its id and budget, which the compiler sets (research D2, D4).
///
/// Ranges: `width` 8 … 96, `walls` with their start positions and allowed lists, `beds` with their start modes,
/// allowed lists and amplitudes (the level rules of R03-G10-01), `seeds` with strictly increasing positions and their
/// sockets, `thorns` sorted by (seed, lo, hi), `target` one position per wall and one mode per bed from their lists (a
/// fixed dial's equals its start), `slack` 0 … 10, `note` 1 … 80 characters. Checked by
/// ``GardenCurriculumManifest/init(id:seed:shapes:authored:)`` for authored recipes and by the level initializer when
/// the compiler builds it. Cost: O(1) to create. Deterministic.
public struct GardenRecipe: Sendable, Equatable {
    /// The garden width in cells, 8 … 96.
    public let width: Int
    /// The walls; each wall's `position` is the start value of its dial.
    public let walls: [StandingWaveGardenLevel.Wall]
    /// The beds; each bed's `mode` is the start value of its dial.
    public let beds: [StandingWaveGardenLevel.Bed]
    /// The seeds, positions strictly increasing, each with its socket.
    public let seeds: [StandingWaveGardenLevel.Seed]
    /// The thorns, sorted by (seed, lo, hi).
    public let thorns: [StandingWaveGardenLevel.Thorn]
    /// The hidden solving setting: every wall's target position and every bed's target mode (fixed dials equal their
    /// start).
    public let target: GardenSetting
    /// The extra moves of the budget: budget = moves + slack (at most 60), slack 0 … 10.
    public let slack: Int
    /// The idea an authored level teaches; nil for generated recipes.
    public let idea: GardenIdea?
    /// The one-line teaching note of an authored level (1 … 80 characters); nil for generated recipes.
    public let note: String?

    /// The recipe of the given values, unchecked. Cost: O(1).
    public init(width: Int, walls: [StandingWaveGardenLevel.Wall], beds: [StandingWaveGardenLevel.Bed],
                seeds: [StandingWaveGardenLevel.Seed], thorns: [StandingWaveGardenLevel.Thorn], target: GardenSetting,
                slack: Int, idea: GardenIdea?, note: String?) {
        self.width = width
        self.walls = walls
        self.beds = beds
        self.seeds = seeds
        self.thorns = thorns
        self.target = target
        self.slack = slack
        self.idea = idea
        self.note = note
    }

    /// The start setting: every wall's `position` and every bed's `mode` (the level's `startSetting`).
    ///
    /// Cost: O(walls + beds). Deterministic.
    public var start: GardenSetting {
        var positions: [Int] = []
        positions.reserveCapacity(walls.count)
        for wall in walls { positions.append(wall.position) }
        var modes: [Int] = []
        modes.reserveCapacity(beds.count)
        for bed in beds { modes.append(bed.mode) }
        return GardenSetting(walls: positions, modes: modes)
    }
}

/// The shape of a difficulty band: what its generated levels may contain (spec band table, research D2).
///
/// Ranges (checked by the manifest): see the file header. Cost: O(1) to create. Deterministic.
public struct GardenBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The wall count range, within 1 … 4.
    public let walls: ClosedRange<Int>
    /// The garden width range in cells, within 8 … 96.
    public let widths: ClosedRange<Int>
    /// The adjustable dial count range, within 1 … 9.
    public let dials: ClosedRange<Int>
    /// The most adjustable dials that may be wall dials, 0 … `walls.upperBound`.
    public let wallDials: Int
    /// The most adjustable dials that may be mode dials, 0 … `walls.upperBound` + 1.
    public let modeDials: Int
    /// The allowed-list size range of an adjustable wall, within 2 … 16.
    public let wallList: ClosedRange<Int>
    /// The allowed-list size range of an adjustable mode, within 2 … 6.
    public let modeList: ClosedRange<Int>
    /// The largest bed amplitude, 1 … 4.
    public let maxAmplitude: Int
    /// The seed count range, within 1 … 12.
    public let seeds: ClosedRange<Int>
    /// The thorn count range, within 0 … 12.
    public let thorns: ClosedRange<Int>
    /// The drawn widening of each socket below and above the target's height, within 0 … 16.
    public let halfWidth: ClosedRange<Int>
    /// The ideas the band's generated levels may use (never `practice`).
    public let ideas: Set<GardenIdea>
    /// The move range of generated levels, within 1 … 32.
    public let moves: ClosedRange<Int>
    /// The extra moves of each level's budget, 0 … 10.
    public let slack: Int
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(|ideas|).
    public init(name: String, walls: ClosedRange<Int>, widths: ClosedRange<Int>, dials: ClosedRange<Int>,
                wallDials: Int, modeDials: Int, wallList: ClosedRange<Int>, modeList: ClosedRange<Int>,
                maxAmplitude: Int, seeds: ClosedRange<Int>, thorns: ClosedRange<Int>, halfWidth: ClosedRange<Int>,
                ideas: Set<GardenIdea>, moves: ClosedRange<Int>, slack: Int, attempts: Int) {
        self.name = name
        self.walls = walls
        self.widths = widths
        self.dials = dials
        self.wallDials = wallDials
        self.modeDials = modeDials
        self.wallList = wallList
        self.modeList = modeList
        self.maxAmplitude = maxAmplitude
        self.seeds = seeds
        self.thorns = thorns
        self.halfWidth = halfWidth
        self.ideas = ideas
        self.moves = moves
        self.slack = slack
        self.attempts = attempts
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g10.curriculum`.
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

    /// The stable reason code of every refusal: "r3-g10.curriculum". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g10.curriculum" }
}

/// The manifest problems of `CurriculumManifestCheck` and the band-fill failures, carried by the existing `manifest`,
/// `shape`, `recipe` and `exhausted` cases.
extension GardenCurriculumError: CurriculumFillFailure {}

/// The stored-catalog refusals of `CurriculumDocument.decodeCatalog`, carried by the existing `resource`,
/// `schema(_:)` and `digest` cases.
extension GardenCurriculumError: CurriculumStoreFailure {}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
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
    /// The id an authored recipe is checked with: "swg-key".
    static let keyID: String = "swg-key"
    /// The budget an authored recipe is checked with: 60.
    static let keyBudget: Int = 60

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
    /// level build, one board check and one judgement. Deterministic.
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
        typealias Level = StandingWaveGardenLevel
        if shape.name.isEmpty || shape.name.count > 32 { return "name" }
        if !CurriculumText.isWithin(shape.walls, Level.wallRange) { return "walls" }
        if !CurriculumText.isWithin(shape.widths, Level.widthRange) { return "widths" }
        if !CurriculumText.isWithin(shape.dials, 1...9) { return "dials" }
        if !(0...shape.walls.upperBound).contains(shape.wallDials) { return "wallDials" }
        if !(0...(shape.walls.upperBound + 1)).contains(shape.modeDials) { return "modeDials" }
        if !CurriculumText.isWithin(shape.wallList, 2...16) { return "wallList" }
        if !CurriculumText.isWithin(shape.modeList, 2...Level.modeRange.upperBound) { return "modeList" }
        if !Level.amplitudeRange.contains(shape.maxAmplitude) { return "maxAmplitude" }
        if !CurriculumText.isWithin(shape.seeds, Level.seedRange) { return "seeds" }
        if !CurriculumText.isWithin(shape.thorns, 0...Level.maxThorns) { return "thorns" }
        if !CurriculumText.isWithin(shape.halfWidth, 0...16) { return "halfWidth" }
        if shape.ideas.contains(.practice) { return "ideas" }
        if !CurriculumText.isWithin(shape.moves, 1...32) { return "moves" }
        if !(0...10).contains(shape.slack) { return "slack" }
        if !(1...10_000).contains(shape.attempts) { return "attempts" }
        return nil
    }

    /// The first refused part of an authored recipe in the order of the file header, or nil.
    static func recipeProblem(_ recipe: GardenRecipe) -> String? {
        let level: StandingWaveGardenLevel
        do throws(StandingWaveGardenError) {
            level = try StandingWaveGardenLevel(id: keyID, width: recipe.width, walls: recipe.walls, beds: recipe.beds,
                                                seeds: recipe.seeds, thorns: recipe.thorns, budget: keyBudget)
        } catch {
            return error.reasonCode
        }
        if !StandingWaveGardenPuzzle(level: level).isBoard(recipe.target)
            || StandingWaveGardenField.judge(level, recipe.target) != .solved {
            return "target"
        }
        if level.startSetting == recipe.target { return "start" }
        if !(0...10).contains(recipe.slack) { return "slack" }
        if recipe.idea == nil { return "idea" }
        guard let note = recipe.note, !note.isEmpty, note.count <= maxNoteLength else { return "note" }
        return nil
    }
}

// MARK: - The standard manifest

extension GardenCurriculumManifest {
    // Chosen by research D5 (the first of "SWGARDN1" … "SWGARDN9" whose generated band medians rise strictly:
    // "SWGARDN1" already does) and frozen with the digest pin (T-R03G1003-026/027).
    /// The standard seed: 0x5357_4741_5244_4E31, the ASCII bytes of "SWGARDN1" read big-endian (research D5).
    static let standardSeed: UInt64 = 0x5357_4741_5244_4E31

    /// The seed of an 8-character ASCII text read big-endian (the first character in the high byte), for the
    /// candidates "SWGARDN1" … "SWGARDN9" of research D5; nil unless `text` has exactly 8 ASCII bytes. Cost: O(1).
    static func asciiSeed(_ text: String) -> UInt64? {
        let bytes: [UInt8] = Array(text.utf8)
        guard bytes.count == 8 else { return nil }
        var value: UInt64 = 0
        for byte in bytes {
            guard byte < 0x80 else { return nil }
            value = value << 8 | UInt64(byte)
        }
        return value
    }

    /// The standard curriculum: id "standing-wave-garden", seed ``standardSeed``, the band table of the spec
    /// (data-model.md, 2,000 attempts per generated level) and the 10 authored teaching recipes of research D9
    /// (`standardAuthored`, in `StandingWaveGardenCurriculum+Authored.swift`).
    ///
    /// Built once per process; a refusal would be a programming error (the manifest tests prove it valid).
    /// Cost: the manifest checks once. Deterministic.
    public static let standard: GardenCurriculumManifest = {
        do {
            return try GardenCurriculumManifest(id: "standing-wave-garden", seed: standardSeed,
                                                shapes: standardShapes, authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The ideas of each band, cumulative (data-model.md "ideas" column): band 1 `wallDial`, `modeDial`; band 2 adds
    /// `thorn`, `trough`; band 3 `restingSeed`, `twoWalls`; band 4 `bedChange`, `twoModes`; band 5 `fourWalls`.
    static let standardIdeas: [Set<GardenIdea>] = {
        let added: [[GardenIdea]] = [
            [.wallDial, .modeDial], [.thorn, .trough], [.restingSeed, .twoWalls], [.bedChange, .twoModes], [.fourWalls],
        ]
        var result: [Set<GardenIdea>] = []
        var current: Set<GardenIdea> = []
        for ideas in added {
            for idea in ideas { current.insert(idea) }
            result.append(current)
        }
        return result
    }()

    /// The 5 band shapes of the spec table (data-model.md), amplitudes 1 … 4 in every band, 2,000 attempts per
    /// generated level (tuned by the lead after the first compile if needed, never above 10,000).
    static let standardShapes: [GardenBandShape] = [
        GardenBandShape(name: "first-dial", walls: 1...1, widths: 12...24, dials: 1...1, wallDials: 1, modeDials: 1,
                        wallList: 2...4, modeList: 2...3, maxAmplitude: 4, seeds: 1...2, thorns: 0...0,
                        halfWidth: 0...3, ideas: standardIdeas[0], moves: 1...3, slack: 4, attempts: 2_000),
        GardenBandShape(name: "thorns-and-troughs", walls: 1...2, widths: 16...32, dials: 2...2, wallDials: 1,
                        modeDials: 1, wallList: 3...6, modeList: 2...4, maxAmplitude: 4, seeds: 2...3, thorns: 1...2,
                        halfWidth: 1...4, ideas: standardIdeas[1], moves: 2...5, slack: 3, attempts: 2_000),
        GardenBandShape(name: "two-walls", walls: 2...2, widths: 24...48, dials: 2...3, wallDials: 2, modeDials: 1,
                        wallList: 5...8, modeList: 2...4, maxAmplitude: 4, seeds: 3...5, thorns: 1...3,
                        halfWidth: 1...4, ideas: standardIdeas[2], moves: 3...7, slack: 3, attempts: 2_000),
        GardenBandShape(name: "changing-beds", walls: 2...3, widths: 32...64, dials: 3...3, wallDials: 2, modeDials: 2,
                        wallList: 4...8, modeList: 3...5, maxAmplitude: 4, seeds: 4...6, thorns: 1...3,
                        halfWidth: 1...5, ideas: standardIdeas[3], moves: 4...9, slack: 2, attempts: 2_000),
        GardenBandShape(name: "four-walls", walls: 3...4, widths: 48...96, dials: 3...4, wallDials: 3, modeDials: 2,
                        wallList: 5...8, modeList: 3...6, maxAmplitude: 4, seeds: 5...8, thorns: 2...4,
                        halfWidth: 1...5, ideas: standardIdeas[4], moves: 5...12, slack: 2, attempts: 2_000),
    ]
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its fewest-step witness, contrast, teaching tag and variety.
///
/// Invariants of a compiled entry: `moveCount == moves.count`, `solutionCount == 1`, the witness verifies on `level`,
/// `moveCount ≤ level.budget`, `world == index / 10 + 1` and `tier == world`. Cost: O(1) to create. Deterministic.
public struct GardenCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the id is "swg-" and index + 1 in three digits).
    public let index: Int
    /// The band, 0 … 4.
    public let band: Int
    /// The archive world, 1 … 10: index / 10 + 1.
    public let world: Int
    /// The complexity tier, equal to the world.
    public let tier: Int
    /// Whether the level is one of the band's authored recipes.
    public let authored: Bool
    /// The checked level.
    public let level: StandingWaveGardenLevel
    /// The one solving setting (every wall's position and every bed's mode).
    public let target: GardenSetting
    /// The dial steps from the start to the target in the solver's order.
    public let moves: [StandingWaveGardenPuzzle.Move]
    /// The least step count, `moves.count`.
    public let moveCount: Int
    /// The number of dials whose target value differs from the start.
    public let changedVariables: Int
    /// The number of solving settings in the whole space (1 for every catalog level).
    public let solutionCount: Int
    /// The solver's visited nodes for this level.
    public let work: Int
    /// The puzzle move from the target after which the garden does not solve, and the judgement it earns.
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
    public init(index: Int, band: Int, world: Int, tier: Int, authored: Bool, level: StandingWaveGardenLevel,
                target: GardenSetting, moves: [StandingWaveGardenPuzzle.Move], moveCount: Int, changedVariables: Int,
                solutionCount: Int, work: Int, contrast: GardenContrast?, idea: GardenIdea?, note: String?,
                palette: String, variety: [String: Double]) {
        self.index = index
        self.band = band
        self.world = world
        self.tier = tier
        self.authored = authored
        self.level = level
        self.target = target
        self.moves = moves
        self.moveCount = moveCount
        self.changedVariables = changedVariables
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
public struct StandingWaveGardenCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resource name in the module bundle: "StandingWaveGardenCurriculum" with extension "json".
    public static let resourceName: String = "StandingWaveGardenCurriculum"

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
    /// line>" (spec clarification 4; see the file header): 64 lowercase hex characters.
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

    /// The digest line of `entry` (without its LF), for example "<fingerprint> 3 w=9,17;m=3,1,2".
    static func digestLine(_ entry: GardenCurriculumEntry) -> String {
        entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line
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
    /// levels, a wrong move count, world or tier → `resource`; digest → `digest` (see the file header).
    ///
    /// Range: any bytes. Cost: O(size) plus one level decode per entry. Deterministic.
    /// - Throws: ``GardenCurriculumError/resource``, ``GardenCurriculumError/schema(_:)`` or
    ///   ``GardenCurriculumError/digest``.
    public static func decode(_ data: Data) throws(GardenCurriculumError) -> StandingWaveGardenCurriculum {
        try CurriculumDocument<StoredEntry>.decodeCatalog(
            data, schema: schema, as: GardenCurriculumError.self,
            build: { (document: CurriculumDocument<StoredEntry>) throws(GardenCurriculumError)
                -> StandingWaveGardenCurriculum in
                var entries: [GardenCurriculumEntry] = []
                entries.reserveCapacity(document.entries.count)
                for stored in document.entries { entries.append(try stored.entry()) }
                return StandingWaveGardenCurriculum(id: document.id, seed: document.seedValue, entries: entries,
                                                    rejections: document.rejections)
            },
            digest: { (catalog: StandingWaveGardenCurriculum) -> String in catalog.digest })
    }

    /// Loads and checks the bundled catalog `StandingWaveGardenCurriculum.json` of the module.
    ///
    /// Range: the bundled resource. Cost: one file read (`CurriculumText.resourceData`) and ``decode(_:)``.
    /// Deterministic for a given resource.
    /// - Throws: ``GardenCurriculumError/resource`` when the resource is missing or unreadable, else `decode`'s error.
    public static func load() throws(GardenCurriculumError) -> StandingWaveGardenCurriculum {
        try decode(try resourceBytes())
    }

    /// The raw bytes of the bundled resource (internal: the tests compare them with a canonical re-encoding).
    static func resourceBytes() throws(GardenCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }

    // MARK: Stored text

    /// The move of a stored row's parts, or nil unless the control id parses (`GardenDial(controlID:)`) and the
    /// direction is ±1.
    static func move(control text: String, direction: Int) -> StandingWaveGardenPuzzle.Move? {
        guard let dial = GardenDial(controlID: text), direction == 1 || direction == -1 else { return nil }
        return StandingWaveGardenPuzzle.Move(dial: dial, direction: direction)
    }

    /// The contrast judgement of a stored `canonicalText`: "seedOutsideSocket:<seed>,<height>" or
    /// "thornSnagged:<thorn>,<low>,<high>", the seed and thorn as canonical decimals without sign and the heights as
    /// canonical decimals with an optional "-" (no "+", no leading zero, no "-0"); nil for any other text (a contrast
    /// is never `solved` or `impossible`).
    static func judgement(text: String) -> GardenJudgement? {
        let halves: [Substring] = text.split(separator: ":", omittingEmptySubsequences: false)
        guard halves.count == 2 else { return nil }
        let fields: [Substring] = halves[1].split(separator: ",", omittingEmptySubsequences: false)
        guard let first = fields.first, let index = CurriculumText.canonicalInteger(first) else { return nil }
        var heights: [Int] = []
        heights.reserveCapacity(fields.count)
        for field in fields.dropFirst() {
            guard let value = signedInteger(field) else { return nil }
            heights.append(value)
        }
        switch halves[0] {
        case "seedOutsideSocket" where heights.count == 1:
            return .seedOutsideSocket(seed: index, height: heights[0])
        case "thornSnagged" where heights.count == 2:
            return .thornSnagged(thorn: index, low: heights[0], high: heights[1])
        default:
            return nil
        }
    }

    /// The integer of `part` when it is a canonical signed decimal: `CurriculumText.canonicalInteger`, or "-" and a
    /// canonical positive decimal; nil otherwise ("-0", "+1", "01", "" included).
    static func signedInteger(_ part: Substring) -> Int? {
        guard part.first == "-" else { return CurriculumText.canonicalInteger(part) }
        guard let magnitude = CurriculumText.canonicalInteger(part.dropFirst()), magnitude > 0 else { return nil }
        return -magnitude
    }

    // MARK: Stored form

    /// A stored move row `[control, direction]` (an array of a string and an integer).
    struct StoredMove: Codable, Sendable, Equatable {
        let control: String
        let direction: Int

        init(_ move: StandingWaveGardenPuzzle.Move) {
            control = move.dial.controlID
            direction = move.direction
        }

        init(from decoder: any Decoder) throws {
            var row: any UnkeyedDecodingContainer = try decoder.unkeyedContainer()
            control = try row.decode(String.self)
            direction = try row.decode(Int.self)
            guard row.isAtEnd else {
                throw DecodingError.dataCorrupted(
                    DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "a move row has 2 parts"))
            }
        }

        func encode(to encoder: any Encoder) throws {
            var row: any UnkeyedEncodingContainer = encoder.unkeyedContainer()
            try row.encode(control)
            try row.encode(direction)
        }

        /// The checked move, or nil (see ``StandingWaveGardenCurriculum/move(control:direction:)``).
        var value: StandingWaveGardenPuzzle.Move? {
            StandingWaveGardenCurriculum.move(control: control, direction: direction)
        }
    }

    /// The stored contrast: the move row and the judgement's `canonicalText`.
    private struct StoredContrast: Codable, Sendable {
        let move: StoredMove
        let reason: String
    }

    /// The stored entry; `level` is the level's own canonical JSON object.
    private struct StoredEntry: Codable, Sendable {
        let index: Int
        let band: Int
        let world: Int
        let tier: Int
        let authored: Bool
        let level: StoredJSONValue
        let target: GardenSetting
        let moves: [StoredMove]
        let moveCount: Int
        let changedVariables: Int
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
            target = entry.target
            var rows: [StoredMove] = []
            rows.reserveCapacity(entry.moves.count)
            for move in entry.moves { rows.append(StoredMove(move)) }
            moves = rows
            moveCount = entry.moveCount
            changedVariables = entry.changedVariables
            solutionCount = entry.solutionCount
            work = entry.work
            if let contrast = entry.contrast {
                self.contrast = StoredContrast(move: StoredMove(contrast.move), reason: contrast.reason.canonicalText)
            } else {
                self.contrast = nil
            }
            idea = entry.idea?.rawValue
            note = entry.note
            palette = entry.palette
            variety = entry.variety
        }

        /// The entry, re-checking the level through its own decoder (its canonical bytes), the rows, the contrast
        /// text, the idea, the move count, the world and the tier.
        func entry() throws(GardenCurriculumError) -> GardenCurriculumEntry {
            let levelData: Data
            do { levelData = try CanonicalJSON.data(level) } catch { throw .resource }
            let decoded: StandingWaveGardenLevel
            do { decoded = try StandingWaveGardenLevel.decode(levelData) } catch { throw .resource }
            var list: [StandingWaveGardenPuzzle.Move] = []
            list.reserveCapacity(moves.count)
            for row in moves {
                guard let move = row.value else { throw .resource }
                list.append(move)
            }
            guard moveCount == list.count else { throw .resource }
            var breaking: GardenContrast? = nil
            if let contrast {
                guard let move = contrast.move.value,
                      let reason = StandingWaveGardenCurriculum.judgement(text: contrast.reason) else {
                    throw .resource
                }
                breaking = GardenContrast(move: move, reason: reason)
            }
            var tag: GardenIdea? = nil
            if let idea {
                guard let known = GardenIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            guard world == StandingWaveGardenCurriculum.world(of: index), tier == world else { throw .resource }
            return GardenCurriculumEntry(
                index: index, band: band, world: world, tier: tier, authored: authored, level: decoded,
                target: target, moves: list, moveCount: moveCount, changedVariables: changedVariables,
                solutionCount: solutionCount, work: work, contrast: breaking, idea: tag, note: note,
                palette: palette, variety: variety)
        }
    }
}
