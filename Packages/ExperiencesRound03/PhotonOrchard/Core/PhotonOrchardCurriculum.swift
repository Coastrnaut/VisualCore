// PhotonOrchardCurriculum — feature R03-G17-03 T-R03G1703-011, 014, 023 (agent B) (FR-R03G1703-001 … 003, 008 … 012;
// SC-R03G1703-001, 004, 005, 007; spec Q1 … Q9 and the clarify session; research; data-model.md;
// contracts/curriculum.md). The curriculum of Photon Orchard: the teaching ideas, the recipes (authored and generated
// levels are both built from a recipe by `PhotonOrchardCompiler`), the five band shapes, the manifest (id, seed,
// shapes, 10 authored recipes), the compiled catalog of 100 entries, its digest and its stored JSON resource. Tests:
// T-R03G1703-010, 013, 017, 018, 022 (`PhotonOrchardCurriculumTests`). Modelled on Color Vaults' curriculum
// (R03-G16-03) and Interference Orchard's (R03-G15-03).
//
// Manifest checks (in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64 characters
// (`manifest("id")`, `CurriculumText.isSlug`); then the shared `CurriculumManifestCheck` with 5 bands and 2 authored
// recipes per band: exactly 5 shapes (`manifest("shapes")`), exactly 10 authored recipes (`manifest("authored")`); per
// shape, in band order (`shape(band:reason:)`, reason the field name): name 1 … 32 characters; sizes non-empty, each 3
// sides 1 … 5 holding 2 … 64 cells; emitters within 1 … 4; bends within 1 … 8; decoys within 0 … 7 with
// emitters.upper · bends.upper + decoys.upper ≤ 8 (no draft exceeds the level's 8 prisms); foliage within 0 … 16;
// turnable 1 … 4; mostLeaves foliage.upper … 16; moves within 1 … 12; slack 0 … 10; attempts 1 … 10,000 (ranges
// through `CurriculumText.isWithin`; `shifts` and `ideas` take any value). Per authored recipe, in order
// (`recipe(index:reason:)`): a start equal to the target ("start"; checked before the build, which would otherwise
// refuse it first as `startSolved`, R03-G16-03 analyze A1); the level at the start through
// `PhotonOrchardCompiler.level(from:id:budget:)` with id "po-key" and budget 60 (reason the refused field's reason
// code, for example "r3-g17.cells" or "r3-g17.startSolved"); a target with a direction count other than the level's
// prism count or a direction outside 0 … 5, or one that `PhotonOrchardField.physicalJudge` does not solve on that level
// ("target"; deliberately not `PhotonOrchardPuzzle.isBoard`, which would refuse a pinned mismatch as "target" and leave
// "pinned" unreachable, R03-G16-03 analyze A2); a pinned prism whose level direction (the start's) differs from its
// target direction ("pinned"); slack 0 … 10 ("slack"); an idea ("idea", before the note, R03-G16-03 analyze A9); a
// note of 1 … 80 characters ("note"). Whether an authored level is fair (no twin, one solving setting as written, a
// certificate, a contrast, a verifying witness, its ideas taught, no repeated key) is the compiler's authored check
// (`compileBand` refuses the whole band with `recipe(index:reason:)`).
//
// Stored form (schema 1, spec Q8): the shared `CurriculumDocument` encoded with `CanonicalJSON.encoder`
// (`.sortedKeys`, no whitespace) plus one LF; keys `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16
// lowercase hex digits). An entry holds `attempt`, `authored`, `band`, `contrast` ({reason, turn}: the turn as the
// row [prism id, direction] with the prism id of `PhotonOrchardField.prismID` ("p<k>") and direction +1 or −1, the
// reason as the judgement's `canonicalText`; absent when nil), `idea` and `note` (absent when nil), `index`, `level`
// (the level's own canonical JSON object as a `StoredJSONValue`, so its fingerprint survives a round trip),
// `moveCount`, `palette`, `repairs`, `slot`, `solutionCount`, `target` ({"directions": […]}), `tier`, `turns` (rows
// [prism id, direction]), `variety` (JSON numbers), `work` (the solver's visited nodes) and `world`. No certificate is
// stored; the changed entries are recomputed. The digest (spec Q9) is `CurriculumText.catalogDigest` (SHA-256 hex of
// "<id>\n" then one line per entry) with the lines "<fingerprint> <moveCount> <target line>", the fingerprint of the
// stored level (id po-NNN, the drawn start, budget moves + slack) and the target's `PhotonSetting.line` (every prism's
// direction, pinned ones included, joined by ",").
//
// Decode order (`CurriculumDocument.decodeCatalog`; spec clarify "decoder refusals"): the document (unreadable bytes
// or no schema → `resource`; schema other than 1 → `schema(n)`; a missing or mistyped field or a seed that is not the
// canonical 16 hex digits → `resource`); then per entry, in order: (1) a level that `PhotonOrchardLevel.decode`
// refuses (noncanonical included), or a level id other than `CurriculumText.levelID(prefix: "po", index:)` of the
// entry's index; (2) an unknown idea; (3) a turn row that does not name a prism (`PhotonOrchardField.control(_:id:)`,
// the exact inverse of `prismID`) with direction +1 or −1, or names a pinned prism (`level.pinned`); (4) a move count
// other than the rows' count, a target that is not a board of the level (`PhotonOrchardPuzzle(level:).isBoard(_:)`);
// (5) a turnable prism whose cell no beam's `path` enters in `PhotonOrchardField.readout(level, target)`; (6) a
// contrast whose row fails check 3 or whose reason is not the `canonicalText` of the failing `physicalJudge` of the
// turned target; (7) a slot outside 0 ..< 20, a negative attempt or repair count, a solution count other than 1; (8) a
// witness that `PhotonOrchardReplay.verify` refuses (which also refuses turns past the budget and a level marked
// `certifiedImpossible`); (9) a world other than index / 10 + 1 or a tier other than the world → `resource`. Then over
// the catalog: an entry count other than 100, an entry whose index is not its position or whose band is not
// index / 20, an entry whose `authored` is not (index mod 20 < 2), or whose idea and note are not present exactly when
// authored → `resource`; last, a stored digest that differs from the recomputed one → `digest`. Integers and fixed
// strings only; no clock, no random source.

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum (spec "Ideas"), introduced in this order (band index 0 … 4): `aim`, `wrap` 0;
/// `tint`, `pinned` 1; `pair`, `leaf` 2; `lift`, `bruise` 3; `trio`, `grove` 4.
///
/// Range: the ten cases. Stored as the raw value. Cost: O(1). Deterministic.
public enum PhotonIdea: String, Sendable, Codable, CaseIterable {
    /// Turning prisms until every beam lands on its fruit (used by every level).
    case aim
    /// A witness turn that crosses the ring's seam, from direction 5 (−z) by +1 or from 0 (+x) by −1.
    case wrap
    /// A beam that reaches its fruit, at the hidden target, with a hue other than its emitter's.
    case tint
    /// A pinned prism.
    case pinned
    /// 2 or more turnable prisms.
    case pair
    /// A leaf.
    case leaf
    /// A beam whose cells at the hidden target (its emitter's cell included) change layer (z).
    case lift
    /// A contrast whose judgement lists a bruised fruit.
    case bruise
    /// 3 turnable prisms.
    case trio
    /// 3 or more emitters.
    case grove
}

/// The recipe of a level: everything but its id and budget, which the compiler sets (spec Q2, clarify Q2).
///
/// Ranges: `size` 3 sides 1 … 5 holding 2 … 64 cells; cells as [x, y, z] inside the lattice; emitter directions
/// 0 … 5 (0 +x, 1 +y, 2 +z, 3 −x, 4 −y, 5 −z) and hues 0 … 11; prism shifts 0 … 11; `pinned` sorted prism indices
/// whose start equals their target; fruit hues 0 … 11; `target` the hidden solving setting, one direction 0 … 5 per
/// prism; `start` the level's prism directions; `slack` 0 … 10; `note` 1 … 80 characters. Checked by
/// ``PhotonCurriculumManifest/init(id:seed:shapes:authored:)`` for authored recipes and by the level initializer when
/// the compiler builds it. Cost: O(1) to create. Deterministic.
public struct PhotonRecipe: Sendable, Equatable {
    /// The lattice sides [x, y, z], each 1 … 5, 2 … 64 cells.
    public let size: [Int]
    /// The emitter cells [x, y, z], in emitter order.
    public let emitterCells: [[Int]]
    /// The emitter directions (raw `LatticeAxis` values 0 … 5), one per emitter.
    public let emitterDirections: [Int]
    /// The emitter hues 0 … 11, one per emitter.
    public let emitterHues: [Int]
    /// The prism cells [x, y, z], in prism order.
    public let prismCells: [[Int]]
    /// The prism hue shifts 0 … 11, one per prism.
    public let prismShifts: [Int]
    /// The pinned prisms, sorted ascending; their start equals their target.
    public let pinned: [Int]
    /// The fruit cells [x, y, z], in fruit order.
    public let fruitCells: [[Int]]
    /// The fruit target hues 0 … 11, one per fruit.
    public let fruitHues: [Int]
    /// The leaf cells [x, y, z].
    public let leafCells: [[Int]]
    /// The hidden target: one direction 0 … 5 per prism.
    public let target: PhotonSetting
    /// The level's start setting (its prism directions); pinned prisms equal to the target.
    public let start: PhotonSetting
    /// The extra turns of the budget: budget = turns + slack (at most 60), slack 0 … 10.
    public let slack: Int
    /// The idea an authored level teaches; nil for generated recipes.
    public let idea: PhotonIdea?
    /// The one-line teaching note of an authored level (1 … 80 characters); nil for generated recipes.
    public let note: String?

    /// The recipe of the given values, unchecked. Cost: O(1). Deterministic.
    public init(size: [Int], emitterCells: [[Int]], emitterDirections: [Int], emitterHues: [Int],
                prismCells: [[Int]], prismShifts: [Int], pinned: [Int], fruitCells: [[Int]], fruitHues: [Int],
                leafCells: [[Int]], target: PhotonSetting, start: PhotonSetting, slack: Int, idea: PhotonIdea? = nil,
                note: String? = nil) {
        self.size = size
        self.emitterCells = emitterCells
        self.emitterDirections = emitterDirections
        self.emitterHues = emitterHues
        self.prismCells = prismCells
        self.prismShifts = prismShifts
        self.pinned = pinned
        self.fruitCells = fruitCells
        self.fruitHues = fruitHues
        self.leafCells = leafCells
        self.target = target
        self.start = start
        self.slack = slack
        self.idea = idea
        self.note = note
    }
}

/// The shape of a difficulty band: what its generated levels may contain (spec "Band shapes", Q2).
///
/// Ranges (checked by the manifest): see the file header. Cost: O(1) to create. Deterministic.
public struct PhotonBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The lattice sizes a draft draws from: non-empty, each 3 sides 1 … 5 holding 2 … 64 cells.
    public let sizes: [[Int]]
    /// The emitter count range, within 1 … 4.
    public let emitters: ClosedRange<Int>
    /// The prisms drawn on each beam, within 1 … 8.
    public let bends: ClosedRange<Int>
    /// The pinned prisms drawn off every beam, within 0 … 7; emitters.upper · bends.upper + decoys.upper ≤ 8.
    public let decoys: ClosedRange<Int>
    /// The leaves the generator draws, within 0 … 16.
    public let foliage: ClosedRange<Int>
    /// The turnable prism count, 1 … 4 (the other prisms are pinned).
    public let turnable: Int
    /// Whether prisms draw a hue shift (otherwise every shift is 0 and nothing is drawn).
    public let shifts: Bool
    /// The most leaves after the repair, `foliage.upperBound` … 16.
    public let mostLeaves: Int
    /// The turn range of generated levels (the solver's fewest turns), within 1 … 12.
    public let moves: ClosedRange<Int>
    /// The extra turns of each level's budget, 0 … 10.
    public let slack: Int
    /// The ideas the band's generated levels may use.
    public let ideas: Set<PhotonIdea>
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(|ideas| + |sizes|).
    /// Deterministic.
    public init(name: String, sizes: [[Int]], emitters: ClosedRange<Int>, bends: ClosedRange<Int>,
                decoys: ClosedRange<Int>, foliage: ClosedRange<Int>, turnable: Int, shifts: Bool, mostLeaves: Int,
                moves: ClosedRange<Int>, slack: Int, ideas: Set<PhotonIdea>, attempts: Int) {
        self.name = name
        self.sizes = sizes
        self.emitters = emitters
        self.bends = bends
        self.decoys = decoys
        self.foliage = foliage
        self.turnable = turnable
        self.shifts = shifts
        self.mostLeaves = mostLeaves
        self.moves = moves
        self.slack = slack
        self.ideas = ideas
        self.attempts = attempts
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g17.curriculum`.
///
/// Range: the seven cases. Cost: O(1). Deterministic.
public enum PhotonCurriculumError: ReasonCodedError, Sendable, Equatable {
    /// The manifest itself: "id", "shapes" (not 5) or "authored" (not 10).
    case manifest(String)
    /// A band shape (band index 0 … 4) and the field name that is out of range ("band" for a band outside the
    /// manifest, "position" for a slot outside a band).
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

    /// The stable reason code of every refusal: "r3-g17.curriculum". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g17.curriculum" }
}

/// The manifest problems of `CurriculumManifestCheck` and the band-fill failures, carried by the existing `manifest`,
/// `shape`, `recipe` and `exhausted` cases.
extension PhotonCurriculumError: CurriculumFillFailure {}

/// The stored-catalog refusals of `CurriculumDocument.decodeCatalog`, carried by the existing `resource`,
/// `schema(_:)` and `digest` cases.
extension PhotonCurriculumError: CurriculumStoreFailure {}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
///
/// Range: only checked values (see the file header). Cost: O(1) to read. Deterministic.
public struct PhotonCurriculumManifest: Sendable, Equatable {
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
    /// The id an authored recipe is checked with and every duplicate fingerprint is taken at: "po-key".
    static let keyID: String = "po-key"
    /// The budget an authored recipe is checked with: 60 (`PhotonOrchardLevel.maxBudget`).
    static let keyBudget: Int = PhotonOrchardLevel.maxBudget
    /// The longest band name: 32 characters.
    static let maxNameLength: Int = 32
    /// The bounds of a lattice side: 1 … 5 (`PhotonOrchardLevel.maxSide`).
    static let sideBounds: ClosedRange<Int> = 1...PhotonOrchardLevel.maxSide
    /// The bounds of a lattice's cell count: 2 … 64 (`PhotonOrchardLevel.minCells` … `maxCells`).
    static let cellBounds: ClosedRange<Int> = PhotonOrchardLevel.minCells...PhotonOrchardLevel.maxCells
    /// The bounds of a band's emitter count: 1 … 4 (`PhotonOrchardLevel.maxEmitters`).
    static let emitterBounds: ClosedRange<Int> = 1...PhotonOrchardLevel.maxEmitters
    /// The bounds of a band's bends per beam: 1 … 8 (`PhotonOrchardLevel.maxPrisms`).
    static let bendBounds: ClosedRange<Int> = 1...PhotonOrchardLevel.maxPrisms
    /// The bounds of a band's decoys: 0 … 7 (one prism below `PhotonOrchardLevel.maxPrisms`).
    static let decoyBounds: ClosedRange<Int> = 0...(PhotonOrchardLevel.maxPrisms - 1)
    /// The most prisms a draft may hold: 8 (`PhotonOrchardLevel.maxPrisms`).
    static let mostPrisms: Int = PhotonOrchardLevel.maxPrisms
    /// The bounds of a band's foliage and repair leaves: 0 … 16 (`PhotonOrchardLevel.maxLeaves`).
    static let leafBounds: ClosedRange<Int> = 0...PhotonOrchardLevel.maxLeaves
    /// The bounds of a band's turnable count: 1 … 4 (`PhotonOrchardLevel.maxTurnable`).
    static let turnableBounds: ClosedRange<Int> = 1...PhotonOrchardLevel.maxTurnable
    /// The bounds of a band's turn range: 1 … 12.
    static let moveBounds: ClosedRange<Int> = 1...12
    /// The bounds of a slack: 0 … 10.
    static let slackBounds: ClosedRange<Int> = 0...10
    /// The bounds of a band's attempts per level: 1 … 10,000.
    static let attemptBounds: ClosedRange<Int> = 1...10_000
    /// The directions of a prism: 0 … 5.
    static let directionRange: ClosedRange<Int> = 0...(PhotonOrchardField.domainSize - 1)

    /// The catalog id, a lowercase slug of 1 … 64 characters.
    public let id: String
    /// The seed every generated level derives from (any 64-bit value).
    public let seed: UInt64
    /// The 5 band shapes in band order.
    public let shapes: [PhotonBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [PhotonRecipe]

    /// A checked manifest (see the file header for the ranges and order).
    ///
    /// Range: any values; seeds 0 … `UInt64.max` are all valid. Cost: O(shapes + recipes · level checks), each a
    /// level build and one judgement. Deterministic.
    /// - Throws: the first ``PhotonCurriculumError`` (`manifest`, `shape` or `recipe`) in the validation order.
    public init(id: String, seed: UInt64, shapes: [PhotonBandShape],
                authored: [PhotonRecipe]) throws(PhotonCurriculumError) {
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else { throw .manifest("id") }
        try CurriculumManifestCheck.validate(
            shapes: shapes, authored: authored, bandCount: Self.bandCount, authoredPerBand: Self.authoredPerBand,
            as: PhotonCurriculumError.self, shapeProblem: Self.shapeProblem, recipeProblem: Self.recipeProblem)
        self.id = id
        self.seed = seed
        self.shapes = shapes
        self.authored = authored
    }

    // MARK: Validation

    /// Whether `size` is a level size: 3 sides 1 … 5 holding 2 … 64 cells.
    static func isLevelSize(_ size: [Int]) -> Bool {
        guard size.count == 3 else { return false }
        var cells: Int = 1
        for side in size {
            guard sideBounds.contains(side) else { return false }
            cells *= side
        }
        return cellBounds.contains(cells)
    }

    /// The first out-of-range field of `shape` in the order of the file header, or nil. Each test reads one field
    /// (the decoy test also reads the already checked emitter and bend bounds), so a shape that is valid but for one
    /// field reports that field.
    static func shapeProblem(_ shape: PhotonBandShape) -> String? {
        if shape.name.isEmpty || shape.name.count > maxNameLength { return "name" }
        if shape.sizes.isEmpty { return "sizes" }
        for size in shape.sizes where !isLevelSize(size) { return "sizes" }
        if !CurriculumText.isWithin(shape.emitters, emitterBounds) { return "emitters" }
        if !CurriculumText.isWithin(shape.bends, bendBounds) { return "bends" }
        if !CurriculumText.isWithin(shape.decoys, decoyBounds) { return "decoys" }
        if shape.emitters.upperBound * shape.bends.upperBound + shape.decoys.upperBound > mostPrisms {
            return "decoys"
        }
        if !CurriculumText.isWithin(shape.foliage, leafBounds) { return "foliage" }
        if !turnableBounds.contains(shape.turnable) { return "turnable" }
        if shape.mostLeaves < shape.foliage.upperBound || shape.mostLeaves > leafBounds.upperBound {
            return "mostLeaves"
        }
        if !CurriculumText.isWithin(shape.moves, moveBounds) { return "moves" }
        if !slackBounds.contains(shape.slack) { return "slack" }
        if !attemptBounds.contains(shape.attempts) { return "attempts" }
        return nil
    }

    /// The first refused part of an authored recipe in the order of the file header, or nil.
    static func recipeProblem(_ recipe: PhotonRecipe) -> String? {
        let target: PhotonSetting = recipe.target
        if recipe.start.directions == target.directions { return "start" }
        let level: PhotonOrchardLevel
        do throws(PhotonOrchardError) {
            level = try PhotonOrchardCompiler.level(from: recipe, id: keyID, budget: keyBudget)
        } catch {
            return error.reasonCode
        }
        guard target.directions.count == level.prismCells.count else { return "target" }
        for direction in target.directions where !directionRange.contains(direction) { return "target" }
        if PhotonOrchardField.physicalJudge(level, target) != .solved { return "target" }
        for prism in level.pinned {
            guard prism >= 0, prism < level.prismDirections.count,
                  level.prismDirections[prism] == target.directions[prism] else {
                return "pinned"
            }
        }
        if !slackBounds.contains(recipe.slack) { return "slack" }
        if recipe.idea == nil { return "idea" }
        guard let note = recipe.note, !note.isEmpty, note.count <= maxNoteLength else { return "note" }
        return nil
    }
}

// MARK: - The standard manifest

extension PhotonCurriculumManifest {
    /// The standard seed: 0x0000_35b0_6521_2463, the archive's first-row seed `35b065212463` read as a UInt64 (spec
    /// Q6).
    static let standardSeed: UInt64 = 0x0000_35b0_6521_2463

    /// The standard curriculum: id "photon-orchard", seed ``standardSeed``, the band table of the spec (2,000
    /// attempts per generated level) and the 10 authored teaching recipes (`standardAuthored`, in
    /// `PhotonOrchardCurriculum+Authored.swift`).
    ///
    /// Range: one fixed value. Built once per process; a refusal would be a programming error (the manifest tests
    /// prove it valid). Cost: the manifest checks once. Deterministic.
    public static let standard: PhotonCurriculumManifest = {
        do {
            return try PhotonCurriculumManifest(id: "photon-orchard", seed: standardSeed, shapes: standardShapes,
                                                authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The ideas each band's generated levels may use, cumulative (spec band table, column "Allowed"): band index 0
    /// `aim`, `wrap`; 1 adds `tint`, `pinned`; 2 `pair`, `leaf`; 3 `lift`, `bruise`; 4 `trio`, `grove`.
    static let standardIdeas: [Set<PhotonIdea>] = {
        var added: [[PhotonIdea]] = []
        added.append([.aim, .wrap])
        added.append([.tint, .pinned])
        added.append([.pair, .leaf])
        added.append([.lift, .bruise])
        added.append([.trio, .grove])
        var result: [Set<PhotonIdea>] = []
        var current: Set<PhotonIdea> = []
        for ideas in added {
            for idea in ideas { current.insert(idea) }
            result.append(current)
        }
        return result
    }()

    /// The 5 band shapes of the spec table, 2,000 attempts per generated level (the planning probe may only narrow
    /// them, never above 10,000 attempts).
    static let standardShapes: [PhotonBandShape] = {
        var shapes: [PhotonBandShape] = []
        let firstSizes: [[Int]] = [[3, 3, 1], [4, 3, 1], [4, 4, 1]]
        shapes.append(PhotonBandShape(
            name: "first-beam", sizes: firstSizes, emitters: 1...1, bends: 1...1, decoys: 0...0, foliage: 0...0,
            turnable: 1, shifts: false, mostLeaves: 0, moves: 1...2, slack: 4, ideas: standardIdeas[0],
            attempts: 2_000))
        let tintedSizes: [[Int]] = [[4, 3, 1], [4, 4, 1], [5, 4, 1]]
        shapes.append(PhotonBandShape(
            name: "tinted-glass", sizes: tintedSizes, emitters: 1...1, bends: 2...3, decoys: 0...1, foliage: 0...0,
            turnable: 1, shifts: true, mostLeaves: 0, moves: 2...3, slack: 4, ideas: standardIdeas[1],
            attempts: 2_000))
        let hedgeSizes: [[Int]] = [[4, 4, 1], [5, 4, 1], [5, 5, 1]]
        shapes.append(PhotonBandShape(
            name: "hedgerow", sizes: hedgeSizes, emitters: 1...2, bends: 1...2, decoys: 0...1, foliage: 0...2,
            turnable: 2, shifts: true, mostLeaves: 3, moves: 3...5, slack: 3, ideas: standardIdeas[2],
            attempts: 2_000))
        let canopySizes: [[Int]] = [[3, 3, 2], [4, 3, 2], [4, 4, 2], [3, 3, 3]]
        shapes.append(PhotonBandShape(
            name: "canopy", sizes: canopySizes, emitters: 2...2, bends: 1...2, decoys: 1...2, foliage: 1...3,
            turnable: 2, shifts: true, mostLeaves: 5, moves: 4...6, slack: 3, ideas: standardIdeas[3],
            attempts: 2_000))
        let fullSizes: [[Int]] = [[4, 4, 2], [4, 4, 3], [5, 4, 3]]
        shapes.append(PhotonBandShape(
            name: "full-orchard", sizes: fullSizes, emitters: 2...3, bends: 1...2, decoys: 0...2, foliage: 1...4,
            turnable: 3, shifts: true, mostLeaves: 8, moves: 6...9, slack: 2, ideas: standardIdeas[4],
            attempts: 2_000))
        return shapes
    }()
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its fewest-turn witness, contrast, teaching tag and variety.
///
/// Invariants of a compiled entry: `moveCount == turns.count`, `solutionCount == 1`, the witness verifies on `level`,
/// `moveCount ≤ level.budget`, `band == index / 20`, `world == index / 10 + 1` and `tier == world`; a generated
/// entry's `slot` is its filler position 2 … 19 in its band and `attempt` its accepted attempt; an authored entry's
/// `slot` is its position 0 or 1 and `attempt` 0. Cost: O(1) to create. Deterministic.
public struct PhotonCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the id is "po-" and index + 1 in three digits).
    public let index: Int
    /// The band index, 0 … 4.
    public let band: Int
    /// The archive world, 1 … 10: index / 10 + 1.
    public let world: Int
    /// The complexity tier, equal to the world.
    public let tier: Int
    /// The generation position in the band, 0 … 19 (authored: its position 0 or 1).
    public let slot: Int
    /// The 0-based accepted attempt of the slot, 0 … attempts − 1 (authored: 0); equals the slot's rejections.
    public let attempt: Int
    /// Whether the level is one of the band's authored recipes.
    public let authored: Bool
    /// The checked level (its prism directions are the start setting).
    public let level: PhotonOrchardLevel
    /// The one solving setting (one direction per prism).
    public let target: PhotonSetting
    /// The turns from the start to the target in the solver's order.
    public let turns: [DialTurn]
    /// The fewest turn count, `turns.count`.
    public let moveCount: Int
    /// The number of solving settings in the whole space (1 for every catalog level).
    public let solutionCount: Int
    /// The solver's visited search nodes for this level.
    public let work: Int
    /// The repair rounds the level's construction made, 0 … 8 (0 for authored levels).
    public let repairs: Int
    /// The turn from the target after which the orchard does not solve, and the judgement it earns.
    public let contrast: PhotonContrast?
    /// The idea an authored level teaches; nil for generated levels.
    public let idea: PhotonIdea?
    /// The teaching note of an authored level; nil for generated levels.
    public let note: String?
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner`.
    public let variety: [String: Double]

    /// The entry of the given values, unchecked. Cost: O(1). Deterministic.
    public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
                level: PhotonOrchardLevel, target: PhotonSetting, turns: [DialTurn], moveCount: Int,
                solutionCount: Int, work: Int, repairs: Int, contrast: PhotonContrast?, idea: PhotonIdea?,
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
        self.turns = turns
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

/// The compiled catalog: id, seed, entries in catalog order and the rejection totals of the compilation.
///
/// Range: any values (``decode(_:)`` and the compiler produce checked ones). Cost: O(1) to create. Deterministic.
public struct PhotonOrchardCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resource name in the module bundle: "PhotonOrchardCurriculum" with extension "json".
    public static let resourceName: String = "PhotonOrchardCurriculum"
    /// The level id prefix: "po" (ids po-001 … po-100).
    static let idPrefix: String = "po"

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [PhotonCurriculumEntry]
    /// The rejected generated candidates by reason, summed over the compilation.
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1). Deterministic.
    public init(id: String, seed: UInt64, entries: [PhotonCurriculumEntry], rejections: [String: Int]) {
        self.id = id
        self.seed = seed
        self.entries = entries
        self.rejections = rejections
    }

    /// `CurriculumText.catalogDigest` of the id and, per entry in order, "<level fingerprint> <moveCount> <target
    /// line>" (spec Q9; see the file header): 64 lowercase hex characters.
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
        index / PhotonCurriculumManifest.perBand
    }

    /// Whether catalog index `index` holds an authored level: index mod 20 < 2. Cost: O(1).
    static func isAuthored(_ index: Int) -> Bool {
        index % PhotonCurriculumManifest.perBand < PhotonCurriculumManifest.authoredPerBand
    }

    /// The digest line of `entry` (without its LF), for example "<fingerprint> 1 3".
    static func digestLine(_ entry: PhotonCurriculumEntry) -> String {
        entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line
    }

    /// The number of turnable prisms of `level` whose direction at `target` differs from the start (the witness's
    /// `changedEntries`); a prism missing from `target` counts as changed.
    static func changedEntries(_ level: PhotonOrchardLevel, target: PhotonSetting) -> Int {
        var changed: Int = 0
        for prism in level.turnablePrisms {
            if prism >= target.directions.count || target.directions[prism] != level.prismDirections[prism] {
                changed += 1
            }
        }
        return changed
    }

    /// The witness stored in `entry`, as `PhotonOrchardReplay.verify` takes it: target, turns, changed entries,
    /// solution count, work and contrast; no certificate (the stored form keeps none).
    static func witness(_ entry: PhotonCurriculumEntry) -> PhotonWitness {
        PhotonWitness(target: entry.target, moves: entry.turns,
                      changedEntries: changedEntries(entry.level, target: entry.target),
                      solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast,
                      certificate: nil, contradictsFlag: false)
    }

    /// Whether every turnable prism of `level` lies on a beam at `target`: its cell is entered by the `path` of some
    /// beam of `PhotonOrchardField.readout(level, target)` (decode check 5; a turnable prism off every beam is a twin).
    static func turnablePrismsOnBeams(_ level: PhotonOrchardLevel, target: PhotonSetting) -> Bool {
        let readout: PhotonReadout = PhotonOrchardField.readout(level, target)
        var entered: Set<GridPoint> = []
        for beam in readout.beams {
            for cell in beam.path { entered.insert(cell) }
        }
        for prism in level.turnablePrisms {
            let cell: [Int] = level.prismCells[prism]
            guard cell.count == 3 else { return false }
            if !entered.contains(GridPoint(x: cell[0], y: cell[1], z: cell[2])) { return false }
        }
        return true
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
    /// (unreadable → `resource`; schema → `schema(n)`; malformed fields or seed → `resource`); per entry a refused
    /// level or a level id other than po-NNN, an unknown idea, rows that name no turnable prism, a wrong move count or
    /// a target that is not a board, a turnable prism off every beam, a contrast reason other than the judgement the
    /// level gives, a slot, attempt or repair count out of range or a solution count other than 1, a witness that
    /// does not verify, a wrong world or tier → `resource`; an entry count other than 100, an index other than the
    /// position, a band other than index / 20, an `authored` flag other than index mod 20 < 2 or idea and note not
    /// present exactly when authored → `resource`; digest → `digest` (see the file header).
    ///
    /// Range: any bytes. Cost: O(size) plus, per entry, one level decode, one readout, one board check, one judgement
    /// and one witness verification (a replay through the puzzle and the play). Deterministic.
    /// - Throws: ``PhotonCurriculumError/resource``, ``PhotonCurriculumError/schema(_:)`` or
    ///   ``PhotonCurriculumError/digest``.
    public static func decode(_ data: Data) throws(PhotonCurriculumError) -> PhotonOrchardCurriculum {
        try CurriculumDocument<StoredEntry>.decodeCatalog(
            data, schema: schema, as: PhotonCurriculumError.self,
            build: { (document: CurriculumDocument<StoredEntry>) throws(PhotonCurriculumError)
                -> PhotonOrchardCurriculum in
                var entries: [PhotonCurriculumEntry] = []
                entries.reserveCapacity(document.entries.count)
                for stored in document.entries { entries.append(try stored.entry()) }
                try PhotonOrchardCurriculum.checkPositions(entries)
                return PhotonOrchardCurriculum(id: document.id, seed: document.seedValue, entries: entries,
                                               rejections: document.rejections)
            },
            digest: { (catalog: PhotonOrchardCurriculum) -> String in catalog.digest })
    }

    /// Loads and checks the bundled catalog `PhotonOrchardCurriculum.json` of the module.
    ///
    /// Range: the bundled resource. Cost: one file read (`CurriculumText.resourceData`) and ``decode(_:)``.
    /// Deterministic for a given resource.
    /// - Throws: ``PhotonCurriculumError/resource`` when the resource is missing or unreadable, else `decode`'s
    ///   error.
    public static func load() throws(PhotonCurriculumError) -> PhotonOrchardCurriculum {
        try decode(try resourceBytes())
    }

    /// The raw bytes of the bundled resource (internal: the tests compare them with a canonical re-encoding).
    static func resourceBytes() throws(PhotonCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }

    /// The catalog-level checks after the entries: exactly 5 × 20 entries, each at its own index, in band
    /// index / 20, authored exactly at index mod 20 < 2, with an idea and a note exactly when authored; else
    /// `resource`.
    static func checkPositions(_ entries: [PhotonCurriculumEntry]) throws(PhotonCurriculumError) {
        let expected: Int = PhotonCurriculumManifest.bandCount * PhotonCurriculumManifest.perBand
        guard entries.count == expected else { throw .resource }
        for position in 0..<entries.count {
            let entry: PhotonCurriculumEntry = entries[position]
            guard entry.index == position, entry.band == band(of: position) else { throw .resource }
            let authored: Bool = isAuthored(position)
            guard entry.authored == authored else { throw .resource }
            guard (entry.idea != nil) == authored, (entry.note != nil) == authored else { throw .resource }
        }
    }

    // MARK: Stored text

    /// The turn of a stored row, or nil unless `id` names a prism of `level` (`PhotonOrchardField.control(_:id:)`, the
    /// exact inverse of `prismID`) that is not pinned, and `direction` is +1 or −1.
    static func turn(id: String, direction: Int, level: PhotonOrchardLevel) -> DialTurn? {
        guard let control = PhotonOrchardField.control(level, id: id), !level.pinned.contains(control) else {
            return nil
        }
        return DialTurn(control: control, direction: direction)
    }

    /// The contrast of a stored turn and reason at `target`, or nil unless the field turns the prism at the target
    /// and `reason` is the `canonicalText` of `physicalJudge` of the turned setting, which does not solve.
    static func contrast(turn: DialTurn, reason: String, target: PhotonSetting,
                         level: PhotonOrchardLevel) -> PhotonContrast? {
        guard let moved = PhotonOrchardField.turned(level, target, turn) else { return nil }
        let judgement: PhotonJudgement = PhotonOrchardField.physicalJudge(level, moved)
        guard judgement != .solved, judgement.canonicalText == reason else { return nil }
        return PhotonContrast(move: turn, reason: judgement)
    }

    // MARK: Stored form

    /// A stored turn row `[prism id, direction]` (a string and an integer).
    struct StoredTurn: Codable, Sendable, Equatable {
        let prism: String
        let direction: Int

        /// The row of `turn` on `level`; a control without a prism id (never in a compiled entry) is stored as "".
        init(_ turn: DialTurn, level: PhotonOrchardLevel) {
            prism = PhotonOrchardField.prismID(level, control: turn.control) ?? ""
            direction = turn.direction
        }

        init(from decoder: any Decoder) throws {
            var row: any UnkeyedDecodingContainer = try decoder.unkeyedContainer()
            prism = try row.decode(String.self)
            direction = try row.decode(Int.self)
            guard row.isAtEnd else {
                throw DecodingError.dataCorrupted(
                    DecodingError.Context(codingPath: decoder.codingPath,
                                          debugDescription: "a turn row has a prism id and a direction"))
            }
        }

        func encode(to encoder: any Encoder) throws {
            var row: any UnkeyedEncodingContainer = encoder.unkeyedContainer()
            try row.encode(prism)
            try row.encode(direction)
        }

        /// The checked turn on `level`, or nil (see ``PhotonOrchardCurriculum/turn(id:direction:level:)``).
        func value(level: PhotonOrchardLevel) -> DialTurn? {
            PhotonOrchardCurriculum.turn(id: prism, direction: direction, level: level)
        }
    }

    /// The stored contrast: the turn row and the judgement's `canonicalText`.
    private struct StoredContrast: Codable, Sendable {
        let turn: StoredTurn
        let reason: String
    }

    /// The stored entry; `level` is the level's own canonical JSON object and `target` the setting object.
    private struct StoredEntry: Codable, Sendable {
        let index: Int
        let band: Int
        let world: Int
        let tier: Int
        let slot: Int
        let attempt: Int
        let authored: Bool
        let level: StoredJSONValue
        let target: PhotonSetting
        let turns: [StoredTurn]
        let moveCount: Int
        let solutionCount: Int
        let work: Int
        let repairs: Int
        let contrast: StoredContrast?
        let idea: String?
        let note: String?
        let palette: String
        let variety: [String: Double]

        init(_ entry: PhotonCurriculumEntry) {
            index = entry.index
            band = entry.band
            world = entry.world
            tier = entry.tier
            slot = entry.slot
            attempt = entry.attempt
            authored = entry.authored
            level = StoredJSONValue(trustedJSON: entry.level.canonicalData())
            target = entry.target
            var rows: [StoredTurn] = []
            rows.reserveCapacity(entry.turns.count)
            for turn in entry.turns { rows.append(StoredTurn(turn, level: entry.level)) }
            turns = rows
            moveCount = entry.moveCount
            solutionCount = entry.solutionCount
            work = entry.work
            repairs = entry.repairs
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

        /// The entry, re-checking in the decode order of the file header: (1) the level through its own decoder (its
        /// canonical bytes) and its id; (2) the idea; (3) the rows against the level; (4) the move count and the
        /// target; (5) every turnable prism on a beam at the target; (6) the contrast; (7) the slot, attempt, repair
        /// and solution counts; (8) the witness (`PhotonOrchardReplay.verify`); (9) the world and the tier.
        func entry() throws(PhotonCurriculumError) -> PhotonCurriculumEntry {
            let levelData: Data
            do { levelData = try CanonicalJSON.data(level) } catch { throw .resource }
            let decoded: PhotonOrchardLevel
            do { decoded = try PhotonOrchardLevel.decode(levelData) } catch { throw .resource }
            guard decoded.id == CurriculumText.levelID(prefix: PhotonOrchardCurriculum.idPrefix, index: index) else {
                throw .resource
            }
            var tag: PhotonIdea? = nil
            if let idea {
                guard let known = PhotonIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            var list: [DialTurn] = []
            list.reserveCapacity(turns.count)
            for row in turns {
                guard let turn = row.value(level: decoded) else { throw .resource }
                list.append(turn)
            }
            guard moveCount == list.count else { throw .resource }
            guard PhotonOrchardPuzzle(level: decoded).isBoard(target) else { throw .resource }
            guard PhotonOrchardCurriculum.turnablePrismsOnBeams(decoded, target: target) else { throw .resource }
            var breaking: PhotonContrast? = nil
            if let contrast {
                guard let turn = contrast.turn.value(level: decoded),
                      let found = PhotonOrchardCurriculum.contrast(turn: turn, reason: contrast.reason,
                                                                   target: target, level: decoded) else {
                    throw .resource
                }
                breaking = found
            }
            guard slot >= 0, slot < PhotonCurriculumManifest.perBand, attempt >= 0, repairs >= 0 else {
                throw .resource
            }
            guard solutionCount == 1 else { throw .resource }
            let entry: PhotonCurriculumEntry = PhotonCurriculumEntry(
                index: index, band: band, world: world, tier: tier, slot: slot, attempt: attempt,
                authored: authored, level: decoded, target: target, turns: list, moveCount: moveCount,
                solutionCount: solutionCount, work: work, repairs: repairs, contrast: breaking, idea: tag,
                note: note, palette: palette, variety: variety)
            guard PhotonOrchardReplay.verify(decoded, witness: PhotonOrchardCurriculum.witness(entry)) else {
                throw .resource
            }
            guard world == PhotonOrchardCurriculum.world(of: index), tier == world else { throw .resource }
            return entry
        }
    }
}
