// PolarWaveglassCurriculum — feature R03-G09-03 T-R03G0903-012, 015, 023 (agent C) (FR-R03G0903-001 … 003, 008 …
// 012; SC-R03G0903-004, 005, 007; clarifications 1 … 4 of the specify and clarify sessions; research D4, D6, D9;
// data-model.md; contracts/curriculum.md). The curriculum of Polar Waveglass: the teaching ideas, the recipes
// (authored and generated levels are both built from a recipe by `PolarWaveglassCompiler`), the five band shapes, the
// manifest (id, seed, shapes, 10 authored recipes), the compiled catalog of 100 entries, its digest and its stored
// JSON resource. Tests: T-R03G0903-011, 014, 018, 020, 022 (`PolarWaveglassCurriculumTests`).
//
// Manifest checks (in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64 characters
// (`manifest("id")`); then the shared `CurriculumManifestCheck`: exactly 5 shapes (`manifest("shapes")`), exactly 10
// authored recipes (`manifest("authored")`); per shape, in band order (`shape(band:reason:)`, reason the field name):
// name 1 … 32 characters, lenses within 1 … 4, dials within 1 … 12 with dials.upper ≤ 3 · lenses.upper ("dials"),
// twistDials 0 … lenses.upper, kinds non-empty, distinct and in `PolarDial` order, listSizes within 2 … 6,
// maxAmplitude 1 … 4, shards within 0 … 24, halfWidth within 0 … 16, moves within 1 … 32, slack 0 … 10, attempts
// 1 … 10,000 (ranges through `CurriculumText.isWithin`); per authored recipe, in order (`recipe(index:reason:)`): the
// level initializer's checks with id "pw-key" and budget 60 (reason the refused field's reason code, e.g.
// "r3-g09.window"), the target a board of the level (`PolarWaveglassPuzzle.isBoard`) that `PolarWaveglassRim.judge`
// solves ("target"), the start (every lens's petals, amplitude and twist) other than the target ("start"), slack
// 0 … 10 ("slack"), an idea ("idea"), and a note of 1 … 80 characters ("note"). Whether an authored level is fair (one
// solving setting, a certificate, a contrast, a verifying witness, its ideas taught) is the compiler's acceptance
// check (`compileBand` refuses the whole band with `recipe(index:reason:)` and the rejection key).
//
// Stored form (schema 1, research D6): the shared `CurriculumDocument` encoded with `CanonicalJSON.encoder`
// (`.sortedKeys`, no whitespace) plus one LF; keys `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16
// lowercase hex digits). An entry holds `authored`, `band`, `changedVariables`, `contrast` ({move, reason}: the move
// as `[control, direction]` with control "lens<i>.petals|amplitude|twist", the play's control ids, and the reason as
// the judgement's `canonicalText`; absent when nil), `idea` (absent when nil), `index`, `level` (the level's own
// canonical JSON object as a `StoredJSONValue`, so its fingerprint survives a round trip), `moveCount`, `moves` (rows
// `[control, direction]`, direction ±1), `note` (absent when nil), `palette`, `solutionCount`, `target` ({amplitudes,
// petals, twists}), `tier`, `variety` (JSON numbers), `work` (the solver's visited nodes) and `world`. The digest is
// `CurriculumText.catalogDigest` (SHA-256 hex of "<id>\n" then one line per entry) with the lines "<fingerprint>
// <moveCount> <target line>", the target's `PolarSetting.line` ("p=…;a=…;t=…", spec clarification 4). Decode order:
// the document (`CurriculumDocument.decoded`: unreadable JSON or no schema → `resource`; schema other than 1 →
// `schema(n)`; a missing or mistyped field or a seed that is not the canonical 16 hex digits → `resource`); then per
// entry a level that `PolarWaveglassLevel.decode` refuses (noncanonical included), an unknown idea, a move or contrast
// row that is not [`PolarVariable(controlID:)` text, ±1], a reason text that does not parse as `gateMissed`,
// `crestOutsideWindow`, `strayCrest` or `shardCrossed` with canonical integers, a move count other than the rows'
// count, a world other than index / 10 + 1 or a tier other than the world → `resource`; a stored digest that differs
// from the recomputed one → `digest`. Integers and fixed strings only; no clock, no random source. Modelled on Phase
// Prism's curriculum (R03-G08-03).
//
// R03-G10-03 T-R03G1003-007 (research D1; contracts/curriculum-lifts.md "Polar Waveglass adoption"): `decode` is the
// shared `CurriculumDocument.decodeCatalog` (document, then the entries below, then the digest last) and
// `PolarCurriculumError` carries its refusals as a `CurriculumStoreFailure`; the order of the checks is unchanged.

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum (spec "Ideas"), introduced in this order (0-based band): `twistDial`,
/// `amplitudeDial` 0; `petalDial`, `shard` 1; `twoModes`, `fixedLens` 2; `twinTwists`, `threeModes` 3; `fourModes` 4.
///
/// `practice` tags an authored level that repeats its band's ideas with a harder start; no level uses it. Stored as
/// the raw value. Cost: O(1). Deterministic.
public enum PolarIdea: String, Sendable, Codable, CaseIterable {
    /// A lens whose twist dial turns.
    case twistDial
    /// A lens whose amplitude dial turns (more than one allowed amplitude).
    case amplitudeDial
    /// A lens whose petal dial turns (more than one allowed petal count).
    case petalDial
    /// At least one shard.
    case shard
    /// Two or more lenses.
    case twoModes
    /// A lens with no adjustable dial.
    case fixedLens
    /// Two or more lenses whose twist dials turn.
    case twinTwists
    /// Three or more lenses.
    case threeModes
    /// Four lenses.
    case fourModes
    /// An authored level that practises its band's ideas with a harder start (a tag only).
    case practice
}

/// The recipe of a level: everything but its id and budget, which the compiler sets (research D2, D4).
///
/// Ranges: `base` 1 … 255, `lenses` with their start petals, amplitude and twist (the level rules of R03-G09-01),
/// `gates` with strictly increasing spokes, `shards` sorted by (sector, lo, hi), `target` one value per lens in each
/// list (a fixed dial's equals its start), `slack` 0 … 10, `note` 1 … 80 characters. Checked by
/// ``PolarCurriculumManifest/init(id:seed:shapes:authored:)`` for authored recipes and by the level initializer when
/// the compiler builds it. Cost: O(1) to create. Deterministic.
public struct PolarRecipe: Sendable, Equatable {
    /// The base radius, 1 … 255.
    public let base: Int
    /// The lenses; each lens's petals, amplitude and twist are the start values of its dials.
    public let lenses: [PolarWaveglassLevel.Lens]
    /// The gates, spokes strictly increasing.
    public let gates: [PolarWaveglassLevel.Gate]
    /// The shards, sorted by (sector, lo, hi).
    public let shards: [PolarWaveglassLevel.Shard]
    /// The hidden solving setting: every lens's target petals, amplitude and twist (fixed dials equal their start).
    public let target: PolarSetting
    /// The extra moves of the budget: budget = moves + slack (at most 60), slack 0 … 10.
    public let slack: Int
    /// The idea an authored level teaches; nil for generated recipes.
    public let idea: PolarIdea?
    /// The one-line teaching note of an authored level (1 … 80 characters); nil for generated recipes.
    public let note: String?

    /// The recipe of the given values, unchecked. Cost: O(1).
    public init(base: Int, lenses: [PolarWaveglassLevel.Lens], gates: [PolarWaveglassLevel.Gate],
                shards: [PolarWaveglassLevel.Shard], target: PolarSetting, slack: Int, idea: PolarIdea?,
                note: String?) {
        self.base = base
        self.lenses = lenses
        self.gates = gates
        self.shards = shards
        self.target = target
        self.slack = slack
        self.idea = idea
        self.note = note
    }

    /// The start setting: every lens's `petals`, `amplitude` and `twist`. Cost: O(lenses). Deterministic.
    public var start: PolarSetting {
        var petals: [Int] = []
        var amplitudes: [Int] = []
        var twists: [Int] = []
        petals.reserveCapacity(lenses.count)
        amplitudes.reserveCapacity(lenses.count)
        twists.reserveCapacity(lenses.count)
        for lens in lenses {
            petals.append(lens.petals)
            amplitudes.append(lens.amplitude)
            twists.append(lens.twist)
        }
        return PolarSetting(petals: petals, amplitudes: amplitudes, twists: twists)
    }
}

/// The shape of a difficulty band: what its generated levels may contain (spec "Band shapes", research D2).
///
/// Ranges (checked by the manifest): see the file header. Cost: O(1) to create. Deterministic.
public struct PolarBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The lens count range, within 1 … 4.
    public let lenses: ClosedRange<Int>
    /// The adjustable dial count range, within 1 … 12, its upper bound at most 3 · `lenses.upperBound`.
    public let dials: ClosedRange<Int>
    /// The most adjustable dials that may be twist dials, 0 … `lenses.upperBound`.
    public let twistDials: Int
    /// The dial kinds the generator may make adjustable: non-empty, distinct, in `PolarDial` order.
    public let kinds: [PolarDial]
    /// The allowed-list size range of a petal or amplitude dial, within 2 … 6.
    public let listSizes: ClosedRange<Int>
    /// The largest allowed amplitude of any lens, 1 … 4.
    public let maxAmplitude: Int
    /// The shard count range, within 0 … 24.
    public let shards: ClosedRange<Int>
    /// The drawn widening of each gate window below and above the target's crest radius, within 0 … 16.
    public let halfWidth: ClosedRange<Int>
    /// The move range of generated levels, within 1 … 32.
    public let moves: ClosedRange<Int>
    /// The extra moves of each level's budget, 0 … 10.
    public let slack: Int
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(1).
    public init(name: String, lenses: ClosedRange<Int>, dials: ClosedRange<Int>, twistDials: Int, kinds: [PolarDial],
                listSizes: ClosedRange<Int>, maxAmplitude: Int, shards: ClosedRange<Int>,
                halfWidth: ClosedRange<Int>, moves: ClosedRange<Int>, slack: Int, attempts: Int) {
        self.name = name
        self.lenses = lenses
        self.dials = dials
        self.twistDials = twistDials
        self.kinds = kinds
        self.listSizes = listSizes
        self.maxAmplitude = maxAmplitude
        self.shards = shards
        self.halfWidth = halfWidth
        self.moves = moves
        self.slack = slack
        self.attempts = attempts
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g09.curriculum`.
public enum PolarCurriculumError: ReasonCodedError, Sendable, Equatable {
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

    /// The stable reason code of every refusal: "r3-g09.curriculum". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g09.curriculum" }
}

/// The manifest problems of `CurriculumManifestCheck` and the band-fill failures, carried by the existing `manifest`,
/// `shape`, `recipe` and `exhausted` cases.
extension PolarCurriculumError: CurriculumFillFailure {}

/// The stored-catalog refusals of `CurriculumDocument.decodeCatalog` (R03-G10-03), carried by the existing `resource`,
/// `schema` and `digest` cases.
extension PolarCurriculumError: CurriculumStoreFailure {}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
public struct PolarCurriculumManifest: Sendable, Equatable {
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
    /// The id an authored recipe is checked with: "pw-key".
    static let keyID: String = "pw-key"
    /// The budget an authored recipe is checked with: 60.
    static let keyBudget: Int = 60

    /// The catalog id, a lowercase slug of 1 … 64 characters.
    public let id: String
    /// The seed every generated level derives from (any 64-bit value).
    public let seed: UInt64
    /// The 5 band shapes in band order.
    public let shapes: [PolarBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [PolarRecipe]

    /// A checked manifest (see the file header for the ranges and order).
    ///
    /// Cost: O(shapes + recipes · level checks), each a level build, one board check and one judgement.
    /// Deterministic.
    /// - Throws: the first ``PolarCurriculumError`` (`manifest`, `shape` or `recipe`) in the validation order.
    public init(id: String, seed: UInt64, shapes: [PolarBandShape],
                authored: [PolarRecipe]) throws(PolarCurriculumError) {
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else { throw .manifest("id") }
        try CurriculumManifestCheck.validate(
            shapes: shapes, authored: authored, bandCount: Self.bandCount, authoredPerBand: Self.authoredPerBand,
            as: PolarCurriculumError.self, shapeProblem: Self.shapeProblem, recipeProblem: Self.recipeProblem)
        self.id = id
        self.seed = seed
        self.shapes = shapes
        self.authored = authored
    }

    // MARK: Validation

    /// The first out-of-range field of `shape`, or nil.
    static func shapeProblem(_ shape: PolarBandShape) -> String? {
        if shape.name.isEmpty || shape.name.count > 32 { return "name" }
        if !CurriculumText.isWithin(shape.lenses, PolarWaveglassLevel.lensRange) { return "lenses" }
        if !CurriculumText.isWithin(shape.dials, 1...12)
            || shape.dials.upperBound > 3 * shape.lenses.upperBound {
            return "dials"
        }
        if !(0...shape.lenses.upperBound).contains(shape.twistDials) { return "twistDials" }
        if !kindsAreOrdered(shape.kinds) { return "kinds" }
        if !CurriculumText.isWithin(shape.listSizes, 2...6) { return "listSizes" }
        if !PolarWaveglassLevel.amplitudeRange.contains(shape.maxAmplitude) { return "maxAmplitude" }
        if !CurriculumText.isWithin(shape.shards, 0...PolarWaveglassLevel.maxShards) { return "shards" }
        if !CurriculumText.isWithin(shape.halfWidth, 0...16) { return "halfWidth" }
        if !CurriculumText.isWithin(shape.moves, 1...32) { return "moves" }
        if !(0...10).contains(shape.slack) { return "slack" }
        if !(1...10_000).contains(shape.attempts) { return "attempts" }
        return nil
    }

    /// Whether `kinds` is non-empty and strictly increasing in `PolarDial.allCases` order (so also distinct).
    static func kindsAreOrdered(_ kinds: [PolarDial]) -> Bool {
        guard !kinds.isEmpty else { return false }
        let order: [PolarDial] = PolarDial.allCases
        var previous: Int = -1
        for kind in kinds {
            guard let position = order.firstIndex(of: kind), position > previous else { return false }
            previous = position
        }
        return true
    }

    /// The first refused part of an authored recipe, or nil.
    static func recipeProblem(_ recipe: PolarRecipe) -> String? {
        let level: PolarWaveglassLevel
        do throws(PolarWaveglassError) {
            level = try PolarWaveglassLevel(id: keyID, base: recipe.base, lenses: recipe.lenses, gates: recipe.gates,
                                            shards: recipe.shards, budget: keyBudget)
        } catch {
            return error.reasonCode
        }
        if !PolarWaveglassPuzzle(level: level).isBoard(recipe.target)
            || PolarWaveglassRim.judge(level, recipe.target) != .solved {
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

extension PolarCurriculumManifest {
    /// The standard seed: 0x5057_474C_4153_5332, the ASCII bytes of "PWGLASS2" (chosen at T-R03G0903-015 and frozen
    /// when the digest is pinned).
    static let standardSeed: UInt64 = 0x5057_474C_4153_5332

    /// The standard curriculum: id "polar-waveglass", seed ``standardSeed``, the band table of the spec
    /// (data-model.md, 2,000 attempts per generated level) and the 10 authored teaching recipes of research D9
    /// (`standardAuthored`, in `PolarWaveglassCurriculum+Authored.swift`).
    ///
    /// Built once; a refusal would be a programming error (the manifest tests prove it valid). Deterministic.
    public static let standard: PolarCurriculumManifest = {
        do {
            return try PolarCurriculumManifest(id: "polar-waveglass", seed: standardSeed, shapes: standardShapes,
                                               authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The 5 band shapes of the spec table, 2,000 attempts per generated level (tuned after the first compile if
    /// needed, never above 10,000). Band 1 draws only amplitude and twist dials (`petalDial` is introduced in band 2).
    static let standardShapes: [PolarBandShape] = [
        PolarBandShape(name: "first-twist", lenses: 1...1, dials: 1...1, twistDials: 1, kinds: [.amplitude, .twist],
                       listSizes: 2...4, maxAmplitude: 4, shards: 0...0, halfWidth: 0...3, moves: 1...3, slack: 4,
                       attempts: 2_000),
        PolarBandShape(name: "petals-and-shards", lenses: 1...1, dials: 2...2, twistDials: 1,
                       kinds: [.petals, .amplitude, .twist], listSizes: 2...3, maxAmplitude: 4, shards: 1...3,
                       halfWidth: 0...3, moves: 2...5, slack: 3, attempts: 2_000),
        PolarBandShape(name: "two-lenses", lenses: 2...2, dials: 2...3, twistDials: 1,
                       kinds: [.petals, .amplitude, .twist], listSizes: 2...3, maxAmplitude: 4, shards: 1...4,
                       halfWidth: 0...3, moves: 3...7, slack: 3, attempts: 2_000),
        PolarBandShape(name: "twin-twists", lenses: 2...3, dials: 3...3, twistDials: 2,
                       kinds: [.petals, .amplitude, .twist], listSizes: 2...3, maxAmplitude: 4, shards: 2...6,
                       halfWidth: 0...3, moves: 4...9, slack: 2, attempts: 2_000),
        PolarBandShape(name: "four-lenses", lenses: 3...4, dials: 3...4, twistDials: 2,
                       kinds: [.petals, .amplitude, .twist], listSizes: 2...3, maxAmplitude: 3, shards: 2...8,
                       halfWidth: 0...3, moves: 5...12, slack: 2, attempts: 2_000),
    ]
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its fewest-step witness, contrast, teaching tag and variety.
///
/// Invariants of a compiled entry: `moveCount == moves.count`, `solutionCount == 1`, the witness verifies on `level`,
/// `moveCount ≤ level.budget`, `world == index / 10 + 1` and `tier == world`. Cost: O(1) to create. Deterministic.
public struct PolarCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the id is "pw-" and index + 1 in three digits).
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
    public let level: PolarWaveglassLevel
    /// The one solving setting (every lens's petals, amplitude and twist).
    public let target: PolarSetting
    /// The dial steps from the start to the target in the solver's order.
    public let moves: [PolarWaveglassPuzzle.Move]
    /// The least step count, `moves.count`.
    public let moveCount: Int
    /// The number of dials whose target value differs from the start.
    public let changedVariables: Int
    /// The number of solving settings in the whole space (1 for every catalog level).
    public let solutionCount: Int
    /// The solver's visited nodes for this level.
    public let work: Int
    /// The puzzle move from the target after which the disk does not solve, and the judgement it earns.
    public let contrast: PolarContrast?
    /// The idea an authored level teaches; nil for generated levels.
    public let idea: PolarIdea?
    /// The teaching note of an authored level; nil for generated levels.
    public let note: String?
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner`.
    public let variety: [String: Double]

    /// The entry of the given values, unchecked. Cost: O(1).
    public init(index: Int, band: Int, world: Int, tier: Int, authored: Bool, level: PolarWaveglassLevel,
                target: PolarSetting, moves: [PolarWaveglassPuzzle.Move], moveCount: Int, changedVariables: Int,
                solutionCount: Int, work: Int, contrast: PolarContrast?, idea: PolarIdea?, note: String?,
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
public struct PolarCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resource name in the module bundle: "PolarWaveglassCurriculum" with extension "json".
    public static let resourceName: String = "PolarWaveglassCurriculum"

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [PolarCurriculumEntry]
    /// The rejected generated candidates by reason, summed over the compilation.
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1).
    public init(id: String, seed: UInt64, entries: [PolarCurriculumEntry], rejections: [String: Int]) {
        self.id = id
        self.seed = seed
        self.entries = entries
        self.rejections = rejections
    }

    /// `CurriculumText.catalogDigest` of the id and, per entry in order, "<level fingerprint> <moveCount> <target
    /// line>" (spec clarification 4; see the file header): 64 lowercase hex characters.
    ///
    /// Deterministic on every platform. Cost: O(entries · level size).
    public var digest: String {
        CurriculumText.catalogDigest(id: id, entries: entries, line: Self.digestLine)
    }

    /// The world of catalog index `index`: index / 10 + 1. Cost: O(1).
    static func world(of index: Int) -> Int {
        index / 10 + 1
    }

    /// The digest line of `entry` (without its LF), for example "<fingerprint> 3 p=3;a=2;t=5".
    static func digestLine(_ entry: PolarCurriculumEntry) -> String {
        entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line
    }

    /// The stored form: a `CurriculumDocument` of schema 1 encoded by `CanonicalJSON.encoder` (sorted keys, no
    /// whitespace), then one LF (see the file header).
    ///
    /// Deterministic and identical on every platform. Cost: O(size).
    public func encoded() -> Data {
        var stored: [StoredEntry] = []
        stored.reserveCapacity(entries.count)
        for entry in entries { stored.append(StoredEntry(entry)) }
        let document: CurriculumDocument<StoredEntry> = CurriculumDocument<StoredEntry>(
            schema: Self.schema, id: id, seed: seed, entries: stored, rejections: rejections, digest: digest)
        return document.encoded(using: CanonicalJSON.encoder)
    }

    /// Decodes and checks a stored catalog through the shared `CurriculumDocument.decodeCatalog`. Order: the shared
    /// document (unreadable → `resource`; schema → `schema(n)`; malformed fields or seed → `resource`); malformed
    /// entries or levels, a wrong world or tier → `resource`; digest → `digest` (see the file header).
    ///
    /// Cost: O(size) plus one level decode per entry. Deterministic.
    /// - Throws: ``PolarCurriculumError/resource``, ``PolarCurriculumError/schema(_:)`` or
    ///   ``PolarCurriculumError/digest``.
    public static func decode(_ data: Data) throws(PolarCurriculumError) -> PolarCurriculum {
        try CurriculumDocument<StoredEntry>.decodeCatalog(
            data, schema: schema, as: PolarCurriculumError.self,
            build: { (document: CurriculumDocument<StoredEntry>) throws(PolarCurriculumError) -> PolarCurriculum in
                var entries: [PolarCurriculumEntry] = []
                entries.reserveCapacity(document.entries.count)
                for stored in document.entries { entries.append(try stored.entry()) }
                return PolarCurriculum(id: document.id, seed: document.seedValue, entries: entries,
                                       rejections: document.rejections)
            },
            digest: { (catalog: PolarCurriculum) -> String in catalog.digest })
    }

    /// Loads and checks the bundled catalog `PolarWaveglassCurriculum.json` of the module.
    ///
    /// Cost: one file read (`CurriculumText.resourceData`) and ``decode(_:)``. Deterministic for a given resource.
    /// - Throws: ``PolarCurriculumError/resource`` when the resource is missing or unreadable, else `decode`'s error.
    public static func load() throws(PolarCurriculumError) -> PolarCurriculum {
        try decode(try resourceBytes())
    }

    /// The raw bytes of the bundled resource (internal: the tests compare them with a canonical re-encoding).
    static func resourceBytes() throws(PolarCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }

    // MARK: Stored text

    /// The move of a stored row's parts, or nil unless the control id parses (`PolarVariable(controlID:)`) and the
    /// direction is ±1.
    static func move(control text: String, direction: Int) -> PolarWaveglassPuzzle.Move? {
        guard let variable = PolarVariable(controlID: text), direction == 1 || direction == -1 else { return nil }
        return PolarWaveglassPuzzle.Move(variable: variable, direction: direction)
    }

    /// The contrast judgement of a stored `canonicalText`: "gateMissed:<gate>", "crestOutsideWindow:<gate>,<radius>",
    /// "strayCrest:<spoke>,<radius>" or "shardCrossed:<shard>,<low>,<high>" with canonical decimals; nil for any other
    /// text (a contrast is never `solved` or `impossible`).
    static func judgement(text: String) -> PolarJudgement? {
        let halves: [Substring] = text.split(separator: ":", omittingEmptySubsequences: false)
        guard halves.count == 2 else { return nil }
        let fields: [Substring] = halves[1].split(separator: ",", omittingEmptySubsequences: false)
        var values: [Int] = []
        values.reserveCapacity(fields.count)
        for field in fields {
            guard let value = CurriculumText.canonicalInteger(field) else { return nil }
            values.append(value)
        }
        switch halves[0] {
        case "gateMissed" where values.count == 1:
            return .gateMissed(gate: values[0])
        case "crestOutsideWindow" where values.count == 2:
            return .crestOutsideWindow(gate: values[0], radius: values[1])
        case "strayCrest" where values.count == 2:
            return .strayCrest(spoke: values[0], radius: values[1])
        case "shardCrossed" where values.count == 3:
            return .shardCrossed(shard: values[0], low: values[1], high: values[2])
        default:
            return nil
        }
    }

    // MARK: Stored form

    /// A stored move row `[control, direction]` (an array of a string and an integer).
    struct StoredMove: Codable, Sendable, Equatable {
        let control: String
        let direction: Int

        init(_ move: PolarWaveglassPuzzle.Move) {
            control = move.variable.controlID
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

        /// The checked move, or nil (see ``PolarCurriculum/move(control:direction:)``).
        var value: PolarWaveglassPuzzle.Move? {
            PolarCurriculum.move(control: control, direction: direction)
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
        let target: PolarSetting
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

        init(_ entry: PolarCurriculumEntry) {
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
        func entry() throws(PolarCurriculumError) -> PolarCurriculumEntry {
            let levelData: Data
            do { levelData = try CanonicalJSON.data(level) } catch { throw .resource }
            let decoded: PolarWaveglassLevel
            do { decoded = try PolarWaveglassLevel.decode(levelData) } catch { throw .resource }
            var list: [PolarWaveglassPuzzle.Move] = []
            list.reserveCapacity(moves.count)
            for row in moves {
                guard let move = row.value else { throw .resource }
                list.append(move)
            }
            guard moveCount == list.count else { throw .resource }
            var breaking: PolarContrast? = nil
            if let contrast {
                guard let move = contrast.move.value,
                      let reason = PolarCurriculum.judgement(text: contrast.reason) else { throw .resource }
                breaking = PolarContrast(move: move, reason: reason)
            }
            var tag: PolarIdea? = nil
            if let idea {
                guard let known = PolarIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            guard world == PolarCurriculum.world(of: index), tier == world else { throw .resource }
            return PolarCurriculumEntry(
                index: index, band: band, world: world, tier: tier, authored: authored, level: decoded,
                target: target, moves: list, moveCount: moveCount, changedVariables: changedVariables,
                solutionCount: solutionCount, work: work, contrast: breaking, idea: tag, note: note,
                palette: palette, variety: variety)
        }
    }
}
