// SurfaceSonataCurriculum — feature R03-G14-03 T-R03G1403-012, 015, 023 (agent D) (FR-R03G1403-001 … 003, 008 …
// 012; SC-R03G1403-001, 004, 005, 007; spec clarifications 2, 5, 6 and clarify Q2, Q4, Q5; research D2, D5, D6;
// data-model.md; contracts/curriculum.md). The curriculum of Surface Sonata: the teaching ideas, the recipes (authored
// and generated levels are both built from a recipe by `SurfaceSonataCompiler`), the five band shapes, the manifest
// (id, seed, shapes, 10 authored recipes), the compiled catalog of 100 entries, its digest and its stored JSON
// resource. Tests: T-R03G1403-011, 014, 018, 020, 022 (`SurfaceSonataCurriculumTests`).
//
// Manifest checks (in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64 characters
// (`manifest("id")`, `CurriculumText.isSlug`); then the shared `CurriculumManifestCheck` with 5 bands and 2 authored
// recipes per band: exactly 5 shapes (`manifest("shapes")`), exactly 10 authored recipes (`manifest("authored")`); per
// shape, in band order (`shape(band:reason:)`, reason the field name): name 1 … 32 characters, patches within 1 … 4,
// turnable 1 … 3 and at most the smallest patch count, beads 1 … 4, mostBeads beads … 4, cradleLengths within 1 … 6,
// frequencyShift 0 … 3, moves within 1 … 27, slack 0 … 10, attempts 1 … 10,000 (ranges through
// `CurriculumText.isWithin`); per authored recipe, in order (`recipe(index:reason:)`): the level initializer's checks
// through `SurfaceSonataCompiler.level(from:id:budget:)` with id "ss-key" and budget 60 (reason the refused field's
// reason code, for example "r3-g14.amplitude"); a target of one frequency 1 … 4 and one phase 0 … 11 per patch that
// `SurfaceSonataMembrane.physicalJudge` solves on that level ("target"); every pinned patch's start frequency and
// phase equal to its target's ("pinned"); turnable amplitudes pairwise distinct ("twin", counterexample 1); a start
// other than the target ("start"); slack 0 … 10 ("slack"); an idea ("idea"); a note of 1 … 80 characters ("note").
// A start equal to the target already fails the level's own `startSolved` rule (the target solves), so the "start"
// check stays as the contract's guard. Whether an authored level is fair (one solving setting as written, a
// certificate, a contrast, a verifying witness, its ideas taught, no repeated key) is the compiler's authored check
// (`compileBand` refuses the whole band with `recipe(index:reason:)`).
//
// Stored form (schema 1, clarify Q4, research D5): the shared `CurriculumDocument` encoded with `CanonicalJSON.encoder`
// (`.sortedKeys`, no whitespace) plus one LF; keys `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16
// lowercase hex digits). An entry holds `attempt`, `authored`, `band`, `contrast` ({reason, turn}: the turn as the
// row [dial id, direction] with the dial id of `SurfaceSonataMembrane.dialID` ("f<k>" or "p<k>") and direction +1 or
// −1, the reason as the judgement's `canonicalText`; absent when nil), `idea` and `note` (absent when nil), `index`,
// `level` (the level's own canonical JSON object as a `StoredJSONValue`, so its fingerprint survives a round trip),
// `moveCount`, `palette`, `repairs`, `slot`, `solutionCount`, `target` ({frequencies, phases}), `tier`, `turns` (rows
// [dial id, direction]), `variety` (JSON numbers), `work` (the solver's visited nodes) and `world`. The digest is
// `CurriculumText.catalogDigest` (SHA-256 hex of "<id>\n" then one line per entry) with the lines
// "<fingerprint> <moveCount> <target line>", the target's `SonataSetting.line`.
//
// Decode order (`CurriculumDocument.decodeCatalog`): the document (unreadable JSON or no schema → `resource`; schema
// other than 1 → `schema(n)`; a missing or mistyped field or a seed that is not the canonical 16 hex digits →
// `resource`); then per entry a level that `SurfaceSonataLevel.decode` refuses (noncanonical included), an unknown
// idea, a turn or contrast row that does not name a dial of a turnable patch of the level
// (`SurfaceSonataMembrane.control(_:id:)`, the exact inverse of `dialID`, on a patch that is not pinned) with
// direction +1 or −1, a move count other than the rows' count, a target that is not a setting of the level
// (`SurfaceSonataPuzzle.isBoard`), a contrast whose reason is not the `canonicalText` of the failing `physicalJudge`
// judgement of the turned target, a witness that `SurfaceSonataReplay.verify` refuses (which also refuses turns past
// the budget), a slot outside 0 ..< 20, a negative attempt or repair count, a world other than index / 10 + 1 or a
// tier other than the world → `resource`; a stored digest that differs from the recomputed one → `digest`. Integers
// and fixed strings only; no clock, no random source. Modelled on Spectrum Garden's curriculum (R03-G13-03).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum (spec "Ideas"), introduced in this order (0-based band): `settle`, `wrap` 0;
/// `stop`, `pinned` 1; `pair`, `chorus` 2; `wide`, `teeter` 3; `trio`, `clash` 4.
///
/// Range: the ten cases. Stored as the raw value. Cost: O(1). Deterministic.
public enum SonataIdea: String, Sendable, Codable, CaseIterable {
    /// Turning dials until every bead settles in its cradle (used by every level).
    case settle
    /// A witness phase turn that crosses phase 0 on the ring (11 + 1 → 0 or 0 − 1 → 11).
    case wrap
    /// A witness that turns a frequency dial (which stops at 1 and 4).
    case stop
    /// A pinned patch.
    case pinned
    /// 2 or more turnable patches.
    case pair
    /// 3 or more beads.
    case chorus
    /// A cradle of length 2 or more.
    case wide
    /// A contrast whose judgement lists a teetering bead.
    case teeter
    /// 3 turnable patches.
    case trio
    /// A contrast whose judgement lists colliding beads.
    case clash
}

/// The recipe of a level: everything but its id and budget, which the compiler sets (research D2, D6).
///
/// Ranges: `amplitudes` 1 … 4 patches, each 1 … 4; `pinned` sorted patch indices whose start equals their target;
/// `target` and `start` one frequency 1 … 4 and one phase 0 … 11 per patch (the target solves); `beads` ascending
/// samples 0 … 23; `cradleStarts` one per bead, 0 … 23; `cradleLengths` one per bead, 1 … 6; `slack` 0 … 10; `note`
/// 1 … 80 characters. Checked by ``SonataCurriculumManifest/init(id:seed:shapes:authored:)`` for authored recipes and
/// by the level initializer when the compiler builds it. Cost: O(1) to create. Deterministic.
public struct SonataRecipe: Sendable, Equatable {
    /// One amplitude 1 … 4 per patch, 1 … 4 patches.
    public let amplitudes: [Int]
    /// The pinned patches, sorted ascending; their start equals their target.
    public let pinned: [Int]
    /// The hidden solving setting: one frequency 1 … 4 and one phase 0 … 11 per patch.
    public let target: SonataSetting
    /// The bead samples, ascending, each 0 … 23.
    public let beads: [Int]
    /// The first sample of each bead's cradle, 0 … 23 (a cradle may wrap past sample 23).
    public let cradleStarts: [Int]
    /// The length of each bead's cradle, 1 … 6.
    public let cradleLengths: [Int]
    /// The level's start setting (its frequencies and phases); pinned patches equal to the target.
    public let start: SonataSetting
    /// The extra turns of the budget: budget = turns + slack (at most 60), slack 0 … 10.
    public let slack: Int
    /// The idea an authored level teaches; nil for generated recipes.
    public let idea: SonataIdea?
    /// The one-line teaching note of an authored level (1 … 80 characters); nil for generated recipes.
    public let note: String?

    /// The recipe of the given values, unchecked. Cost: O(1).
    public init(amplitudes: [Int], pinned: [Int], target: SonataSetting, beads: [Int], cradleStarts: [Int],
                cradleLengths: [Int], start: SonataSetting, slack: Int, idea: SonataIdea?, note: String?) {
        self.amplitudes = amplitudes
        self.pinned = pinned
        self.target = target
        self.beads = beads
        self.cradleStarts = cradleStarts
        self.cradleLengths = cradleLengths
        self.start = start
        self.slack = slack
        self.idea = idea
        self.note = note
    }
}

/// The shape of a difficulty band: what its generated levels may contain (spec "Band shapes", clarification 2).
///
/// Ranges (checked by the manifest): see the file header. Cost: O(1) to create. Deterministic.
public struct SonataBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The patch count range, within 1 … 4.
    public let patches: ClosedRange<Int>
    /// The turnable patch count, 1 … 3 and at most `patches.lowerBound` (patches 0 ..< turnable are turnable).
    public let turnable: Int
    /// The drawn bead count, 1 … 4.
    public let beads: Int
    /// The most beads after the repair, `beads` … 4.
    public let mostBeads: Int
    /// The drawn cradle length range, within 1 … 6.
    public let cradleLengths: ClosedRange<Int>
    /// The start draw's frequency index half width, 0 … 3.
    public let frequencyShift: Int
    /// The turn range of generated levels (the solver's fewest turns), within 1 … 27.
    public let moves: ClosedRange<Int>
    /// The extra turns of each level's budget, 0 … 10.
    public let slack: Int
    /// The ideas the band's generated levels may use.
    public let ideas: Set<SonataIdea>
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(|ideas|).
    public init(name: String, patches: ClosedRange<Int>, turnable: Int, beads: Int, mostBeads: Int,
                cradleLengths: ClosedRange<Int>, frequencyShift: Int, moves: ClosedRange<Int>, slack: Int,
                ideas: Set<SonataIdea>, attempts: Int) {
        self.name = name
        self.patches = patches
        self.turnable = turnable
        self.beads = beads
        self.mostBeads = mostBeads
        self.cradleLengths = cradleLengths
        self.frequencyShift = frequencyShift
        self.moves = moves
        self.slack = slack
        self.ideas = ideas
        self.attempts = attempts
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g14.curriculum`.
///
/// Range: the seven cases. Cost: O(1). Deterministic.
public enum SonataCurriculumError: ReasonCodedError, Sendable, Equatable {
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

    /// The stable reason code of every refusal: "r3-g14.curriculum". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g14.curriculum" }
}

/// The manifest problems of `CurriculumManifestCheck` and the band-fill failures, carried by the existing `manifest`,
/// `shape`, `recipe` and `exhausted` cases.
extension SonataCurriculumError: CurriculumFillFailure {}

/// The stored-catalog refusals of `CurriculumDocument.decodeCatalog`, carried by the existing `resource`,
/// `schema(_:)` and `digest` cases.
extension SonataCurriculumError: CurriculumStoreFailure {}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
///
/// Range: only checked values (see the file header). Cost: O(1) to read. Deterministic.
public struct SonataCurriculumManifest: Sendable, Equatable {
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
    /// The id an authored recipe is checked with: "ss-key".
    static let keyID: String = "ss-key"
    /// The budget an authored recipe is checked with: 60.
    static let keyBudget: Int = 60
    /// The longest band name: 32 characters.
    static let maxNameLength: Int = 32
    /// The bounds of a band's patch count: 1 … 4 (`SurfaceSonataLevel.maxPatches`).
    static let patchBounds: ClosedRange<Int> = 1...SurfaceSonataLevel.maxPatches
    /// The bounds of a band's turnable count: 1 … 3 (`SurfaceSonataLevel.maxTurnable`).
    static let turnableBounds: ClosedRange<Int> = 1...SurfaceSonataLevel.maxTurnable
    /// The bounds of a band's bead counts: 1 … 4 (`SurfaceSonataLevel.maxBeads`).
    static let beadBounds: ClosedRange<Int> = 1...SurfaceSonataLevel.maxBeads
    /// The bounds of a band's cradle lengths: 1 … 6 (`SurfaceSonataLevel.cradleLengthRange`).
    static let cradleBounds: ClosedRange<Int> = SurfaceSonataLevel.cradleLengthRange
    /// The bounds of a band's frequency shift: 0 … 3.
    static let shiftBounds: ClosedRange<Int> = 0...3
    /// The bounds of a band's turn range: 1 … 27 (at most 9 turns per turnable patch).
    static let moveBounds: ClosedRange<Int> = 1...27
    /// The bounds of a slack: 0 … 10.
    static let slackBounds: ClosedRange<Int> = 0...10
    /// The bounds of a band's attempts per level: 1 … 10,000.
    static let attemptBounds: ClosedRange<Int> = 1...10_000

    /// The catalog id, a lowercase slug of 1 … 64 characters.
    public let id: String
    /// The seed every generated level derives from (any 64-bit value).
    public let seed: UInt64
    /// The 5 band shapes in band order.
    public let shapes: [SonataBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [SonataRecipe]

    /// A checked manifest (see the file header for the ranges and order).
    ///
    /// Range: any values; seeds 0 … `UInt64.max` are all valid. Cost: O(shapes + recipes · level checks), each a
    /// level build and one judgement. Deterministic.
    /// - Throws: the first ``SonataCurriculumError`` (`manifest`, `shape` or `recipe`) in the validation order.
    public init(id: String, seed: UInt64, shapes: [SonataBandShape],
                authored: [SonataRecipe]) throws(SonataCurriculumError) {
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else { throw .manifest("id") }
        try CurriculumManifestCheck.validate(
            shapes: shapes, authored: authored, bandCount: Self.bandCount, authoredPerBand: Self.authoredPerBand,
            as: SonataCurriculumError.self, shapeProblem: Self.shapeProblem, recipeProblem: Self.recipeProblem)
        self.id = id
        self.seed = seed
        self.shapes = shapes
        self.authored = authored
    }

    // MARK: Validation

    /// The first out-of-range field of `shape` in the order of the file header, or nil.
    static func shapeProblem(_ shape: SonataBandShape) -> String? {
        if shape.name.isEmpty || shape.name.count > maxNameLength { return "name" }
        if !CurriculumText.isWithin(shape.patches, patchBounds) { return "patches" }
        if !turnableBounds.contains(shape.turnable) || shape.turnable > shape.patches.lowerBound { return "turnable" }
        if !beadBounds.contains(shape.beads) { return "beads" }
        if shape.mostBeads < shape.beads || shape.mostBeads > beadBounds.upperBound { return "mostBeads" }
        if !CurriculumText.isWithin(shape.cradleLengths, cradleBounds) { return "cradleLengths" }
        if !shiftBounds.contains(shape.frequencyShift) { return "frequencyShift" }
        if !CurriculumText.isWithin(shape.moves, moveBounds) { return "moves" }
        if !slackBounds.contains(shape.slack) { return "slack" }
        if !attemptBounds.contains(shape.attempts) { return "attempts" }
        return nil
    }

    /// The first refused part of an authored recipe in the order of the file header, or nil.
    static func recipeProblem(_ recipe: SonataRecipe) -> String? {
        let level: SurfaceSonataLevel
        do throws(SurfaceSonataError) {
            level = try SurfaceSonataCompiler.level(from: recipe, id: keyID, budget: keyBudget)
        } catch {
            return error.reasonCode
        }
        let target: SonataSetting = recipe.target
        let count: Int = level.amplitudes.count
        guard target.frequencies.count == count, target.phases.count == count else { return "target" }
        for frequency in target.frequencies where !SurfaceSonataLevel.frequencyRange.contains(frequency) {
            return "target"
        }
        for phase in target.phases where !SurfaceSonataLevel.phaseRange.contains(phase) { return "target" }
        if SurfaceSonataMembrane.physicalJudge(level, target) != .solved { return "target" }
        for patch in level.pinned {
            guard patch >= 0, patch < count, level.frequencies[patch] == target.frequencies[patch],
                  level.phases[patch] == target.phases[patch] else { return "pinned" }
        }
        var amplitudes: Set<Int> = []
        for patch in level.turnablePatches {
            guard amplitudes.insert(level.amplitudes[patch]).inserted else { return "twin" }
        }
        if recipe.start == target { return "start" }
        if !slackBounds.contains(recipe.slack) { return "slack" }
        if recipe.idea == nil { return "idea" }
        guard let note = recipe.note, !note.isEmpty, note.count <= maxNoteLength else { return "note" }
        return nil
    }
}

// MARK: - The standard manifest

extension SonataCurriculumManifest {
    /// The standard seed: 0x0000_ee33_5072_47b6, the archive's first-row seed `ee33507247b6` read as a UInt64 (spec
    /// clarification 6).
    static let standardSeed: UInt64 = 0x0000_ee33_5072_47b6

    /// The standard curriculum: id "surface-sonata", seed ``standardSeed``, the band table of the spec (2,000 attempts
    /// per generated level) and the 10 authored teaching recipes (`standardAuthored`, in
    /// `SurfaceSonataCurriculum+Authored.swift`).
    ///
    /// Range: one fixed value. Built once per process; a refusal would be a programming error (the manifest tests
    /// prove it valid). Cost: the manifest checks once. Deterministic.
    public static let standard: SonataCurriculumManifest = {
        do {
            return try SonataCurriculumManifest(id: "surface-sonata", seed: standardSeed, shapes: standardShapes,
                                                authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The ideas each band's generated levels may use, cumulative (spec band table, column "Allowed"): band 1
    /// `settle`, `wrap`; band 2 adds `stop`, `pinned`; band 3 `pair`, `chorus`; band 4 `wide`, `teeter`; band 5
    /// `trio`, `clash`.
    static let standardIdeas: [Set<SonataIdea>] = {
        var added: [[SonataIdea]] = []
        added.append([.settle, .wrap])
        added.append([.stop, .pinned])
        added.append([.pair, .chorus])
        added.append([.wide, .teeter])
        added.append([.trio, .clash])
        var result: [Set<SonataIdea>] = []
        var current: Set<SonataIdea> = []
        for ideas in added {
            for idea in ideas { current.insert(idea) }
            result.append(current)
        }
        return result
    }()

    /// The 5 band shapes of the spec table, 2,000 attempts per generated level (the planning probe may only narrow
    /// them, never above 10,000 attempts).
    static let standardShapes: [SonataBandShape] = {
        var shapes: [SonataBandShape] = []
        shapes.append(SonataBandShape(
            name: "single-voice", patches: 1...1, turnable: 1, beads: 1, mostBeads: 2, cradleLengths: 1...1,
            frequencyShift: 0, moves: 2...4, slack: 4, ideas: standardIdeas[0], attempts: 2_000))
        shapes.append(SonataBandShape(
            name: "held-note", patches: 2...2, turnable: 1, beads: 2, mostBeads: 2, cradleLengths: 1...1,
            frequencyShift: 3, moves: 3...6, slack: 4, ideas: standardIdeas[1], attempts: 2_000))
        shapes.append(SonataBandShape(
            name: "duet", patches: 2...3, turnable: 2, beads: 2, mostBeads: 4, cradleLengths: 1...1,
            frequencyShift: 3, moves: 5...9, slack: 3, ideas: standardIdeas[2], attempts: 2_000))
        shapes.append(SonataBandShape(
            name: "wide-chord", patches: 3...3, turnable: 2, beads: 3, mostBeads: 4, cradleLengths: 1...2,
            frequencyShift: 3, moves: 7...12, slack: 3, ideas: standardIdeas[3], attempts: 2_000))
        shapes.append(SonataBandShape(
            name: "full-sonata", patches: 3...4, turnable: 3, beads: 3, mostBeads: 4, cradleLengths: 1...1,
            frequencyShift: 3, moves: 10...16, slack: 2, ideas: standardIdeas[4], attempts: 2_000))
        return shapes
    }()
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its fewest-turn witness, contrast, teaching tag and variety.
///
/// Invariants of a compiled entry: `moveCount == turns.count`, `solutionCount == 1`, the witness verifies on `level`,
/// `moveCount ≤ level.budget`, `world == index / 10 + 1` and `tier == world`; a generated entry's `slot` is its
/// filler position 2 … 19 in its band and `attempt` its accepted attempt; an authored entry's `slot` is its position
/// 0 or 1 and `attempt` 0. Cost: O(1) to create. Deterministic.
public struct SonataCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the id is "ss-" and index + 1 in three digits).
    public let index: Int
    /// The band, 0 … 4.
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
    /// The checked level (its frequencies and phases are the start setting).
    public let level: SurfaceSonataLevel
    /// The one solving setting (one frequency and one phase per patch).
    public let target: SonataSetting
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
    /// The turn from the target after which the membrane does not solve, and the judgement it earns.
    public let contrast: SonataContrast?
    /// The idea an authored level teaches; nil for generated levels.
    public let idea: SonataIdea?
    /// The teaching note of an authored level; nil for generated levels.
    public let note: String?
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner`.
    public let variety: [String: Double]

    /// The entry of the given values, unchecked. Cost: O(1).
    public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
                level: SurfaceSonataLevel, target: SonataSetting, turns: [DialTurn], moveCount: Int,
                solutionCount: Int, work: Int, repairs: Int, contrast: SonataContrast?, idea: SonataIdea?,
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
public struct SurfaceSonataCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resource name in the module bundle: "SurfaceSonataCurriculum" with extension "json".
    public static let resourceName: String = "SurfaceSonataCurriculum"

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [SonataCurriculumEntry]
    /// The rejected generated candidates by reason, summed over the compilation.
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1).
    public init(id: String, seed: UInt64, entries: [SonataCurriculumEntry], rejections: [String: Int]) {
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

    /// The digest line of `entry` (without its LF), for example "<fingerprint> 2 f0=1,p0=8".
    static func digestLine(_ entry: SonataCurriculumEntry) -> String {
        entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line
    }

    /// The number of solver entries (the frequency and the phase dial of each turnable patch) of `level` whose value
    /// at `target` differs from the start (the witness's `changedEntries`); a patch missing from `target` counts both
    /// its entries as changed.
    static func changedEntries(_ level: SurfaceSonataLevel, target: SonataSetting) -> Int {
        var changed: Int = 0
        for patch in level.turnablePatches {
            if patch >= target.frequencies.count || target.frequencies[patch] != level.frequencies[patch] {
                changed += 1
            }
            if patch >= target.phases.count || target.phases[patch] != level.phases[patch] { changed += 1 }
        }
        return changed
    }

    /// The witness stored in `entry`, as `SurfaceSonataReplay.verify` takes it: target, turns, changed entries,
    /// solution count, work and contrast; no certificate (the stored form keeps none).
    static func witness(_ entry: SonataCurriculumEntry) -> SonataWitness {
        SonataWitness(target: entry.target, moves: entry.turns,
                      changedEntries: changedEntries(entry.level, target: entry.target),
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
    /// levels, rows that name no dial of a turnable patch, a wrong move count, a target that is not a setting of the
    /// level, a contrast reason other than the judgement the level gives, a witness that does not verify, a slot,
    /// attempt or repair count out of range, a wrong world or tier → `resource`; digest → `digest` (see the file
    /// header).
    ///
    /// Range: any bytes. Cost: O(size) plus, per entry, one level decode, one board check, one judgement and one
    /// witness verification (a replay through the puzzle and the play). Deterministic.
    /// - Throws: ``SonataCurriculumError/resource``, ``SonataCurriculumError/schema(_:)`` or
    ///   ``SonataCurriculumError/digest``.
    public static func decode(_ data: Data) throws(SonataCurriculumError) -> SurfaceSonataCurriculum {
        try CurriculumDocument<StoredEntry>.decodeCatalog(
            data, schema: schema, as: SonataCurriculumError.self,
            build: { (document: CurriculumDocument<StoredEntry>) throws(SonataCurriculumError)
                -> SurfaceSonataCurriculum in
                var entries: [SonataCurriculumEntry] = []
                entries.reserveCapacity(document.entries.count)
                for stored in document.entries { entries.append(try stored.entry()) }
                return SurfaceSonataCurriculum(id: document.id, seed: document.seedValue, entries: entries,
                                               rejections: document.rejections)
            },
            digest: { (catalog: SurfaceSonataCurriculum) -> String in catalog.digest })
    }

    /// Loads and checks the bundled catalog `SurfaceSonataCurriculum.json` of the module.
    ///
    /// Range: the bundled resource. Cost: one file read (`CurriculumText.resourceData`) and ``decode(_:)``.
    /// Deterministic for a given resource.
    /// - Throws: ``SonataCurriculumError/resource`` when the resource is missing or unreadable, else `decode`'s
    ///   error.
    public static func load() throws(SonataCurriculumError) -> SurfaceSonataCurriculum {
        try decode(try resourceBytes())
    }

    /// The raw bytes of the bundled resource (internal: the tests compare them with a canonical re-encoding).
    static func resourceBytes() throws(SonataCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }

    // MARK: Stored text

    /// The turn of a stored row, or nil unless `id` names a dial of `level` (`SurfaceSonataMembrane.control(_:id:)`,
    /// the exact inverse of `dialID`) whose patch is not pinned, and `direction` is +1 or −1.
    static func turn(id: String, direction: Int, level: SurfaceSonataLevel) -> DialTurn? {
        guard let control = SurfaceSonataMembrane.control(level, id: id),
              !level.pinned.contains(control / 2) else { return nil }
        return DialTurn(control: control, direction: direction)
    }

    /// The contrast of a stored turn and reason at `target`, or nil unless the membrane turns the dial at the target
    /// and `reason` is the `canonicalText` of `physicalJudge` of the turned setting, which does not solve.
    static func contrast(turn: DialTurn, reason: String, target: SonataSetting,
                         level: SurfaceSonataLevel) -> SonataContrast? {
        guard let moved = SurfaceSonataMembrane.turned(level, target, turn) else { return nil }
        let judgement: SonataJudgement = SurfaceSonataMembrane.physicalJudge(level, moved)
        guard judgement != .solved, judgement.canonicalText == reason else { return nil }
        return SonataContrast(move: turn, reason: judgement)
    }

    // MARK: Stored form

    /// A stored turn row `[dial id, direction]` (a string and an integer).
    struct StoredTurn: Codable, Sendable, Equatable {
        let dial: String
        let direction: Int

        /// The row of `turn` on `level`; a control without a dial id (never in a compiled entry) is stored as "".
        init(_ turn: DialTurn, level: SurfaceSonataLevel) {
            dial = SurfaceSonataMembrane.dialID(level, control: turn.control) ?? ""
            direction = turn.direction
        }

        init(from decoder: any Decoder) throws {
            var row: any UnkeyedDecodingContainer = try decoder.unkeyedContainer()
            dial = try row.decode(String.self)
            direction = try row.decode(Int.self)
            guard row.isAtEnd else {
                throw DecodingError.dataCorrupted(
                    DecodingError.Context(codingPath: decoder.codingPath,
                                          debugDescription: "a turn row has a dial id and a direction"))
            }
        }

        func encode(to encoder: any Encoder) throws {
            var row: any UnkeyedEncodingContainer = encoder.unkeyedContainer()
            try row.encode(dial)
            try row.encode(direction)
        }

        /// The checked turn on `level`, or nil (see ``SurfaceSonataCurriculum/turn(id:direction:level:)``).
        func value(level: SurfaceSonataLevel) -> DialTurn? {
            SurfaceSonataCurriculum.turn(id: dial, direction: direction, level: level)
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
        let target: SonataSetting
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

        init(_ entry: SonataCurriculumEntry) {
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

        /// The entry, re-checking the level through its own decoder (its canonical bytes), the idea, the rows against
        /// the level, the move count, the target, the contrast, the witness (`SurfaceSonataReplay.verify`), the slot,
        /// attempt and repair ranges, the world and the tier.
        func entry() throws(SonataCurriculumError) -> SonataCurriculumEntry {
            let levelData: Data
            do { levelData = try CanonicalJSON.data(level) } catch { throw .resource }
            let decoded: SurfaceSonataLevel
            do { decoded = try SurfaceSonataLevel.decode(levelData) } catch { throw .resource }
            var tag: SonataIdea? = nil
            if let idea {
                guard let known = SonataIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            var list: [DialTurn] = []
            list.reserveCapacity(turns.count)
            for row in turns {
                guard let turn = row.value(level: decoded) else { throw .resource }
                list.append(turn)
            }
            guard moveCount == list.count else { throw .resource }
            guard SurfaceSonataPuzzle(level: decoded).isBoard(target) else { throw .resource }
            var breaking: SonataContrast? = nil
            if let contrast {
                guard let turn = contrast.turn.value(level: decoded),
                      let found = SurfaceSonataCurriculum.contrast(turn: turn, reason: contrast.reason,
                                                                   target: target, level: decoded) else {
                    throw .resource
                }
                breaking = found
            }
            guard slot >= 0, slot < SonataCurriculumManifest.perBand, attempt >= 0, repairs >= 0 else {
                throw .resource
            }
            let entry: SonataCurriculumEntry = SonataCurriculumEntry(
                index: index, band: band, world: world, tier: tier, slot: slot, attempt: attempt,
                authored: authored, level: decoded, target: target, turns: list, moveCount: moveCount,
                solutionCount: solutionCount, work: work, repairs: repairs, contrast: breaking, idea: tag,
                note: note, palette: palette, variety: variety)
            guard SurfaceSonataReplay.verify(decoded, witness: SurfaceSonataCurriculum.witness(entry)) else {
                throw .resource
            }
            guard world == SurfaceSonataCurriculum.world(of: index), tier == world else { throw .resource }
            return entry
        }
    }
}
