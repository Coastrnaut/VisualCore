// InterferenceOrchardCurriculum — feature R03-G15-03 T-R03G1503-007, 010, 018 (agent D) (FR-R03G1503-001 … 003,
// 008 … 012; SC-R03G1503-001, 004, 005, 007; spec clarifications 2, 5, 6 and clarify Q2, Q4, Q5; research D5, D6;
// data-model.md; contracts/curriculum.md). The curriculum of Interference Orchard: the teaching ideas, the recipes
// (authored and generated levels are both built from a recipe by `InterferenceOrchardCompiler`), the five band
// shapes, the manifest (id, seed, shapes, 10 authored recipes), the compiled catalog of 100 entries, its digest and
// its stored JSON resource. Tests: T-R03G1503-006, 009, 013, 015, 017 (`InterferenceOrchardCurriculumTests`).
//
// Manifest checks (in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64 characters
// (`manifest("id")`, `CurriculumText.isSlug`); then the shared `CurriculumManifestCheck` with 5 bands and 2 authored
// recipes per band: exactly 5 shapes (`manifest("shapes")`), exactly 10 authored recipes (`manifest("authored")`); per
// shape, in band order (`shape(band:reason:)`, reason the field name): name 1 … 32 characters, sides within 1 … 8,
// emitters within 1 … 4, turnable 1 … 3 and at most the smallest emitter count, waveNumbers within 1 … 6, spots
// 1 … 12, mostSpots spots … 12, powerShift 0 … 3, moves within 1 … 27, slack 0 … 10, attempts 1 … 10,000 (ranges
// through `CurriculumText.isWithin`; `dormant` and `ideas` take any value); per authored recipe, in order
// (`recipe(index:reason:)`): a turnable emitter (one not in `pinned`) whose target power is 0 ("silent",
// counterexample 1, before anything is built); the level initializer's checks through
// `InterferenceOrchardCompiler.level(from:id:budget:)` with id "io-key" and budget 60 (reason the refused field's
// reason code, for example "r3-g15.grid"); a target of one power 0 … 3 and one phase 0 … 11 per emitter that
// `InterferenceOrchardField.physicalJudge` solves on that level ("target"); every pinned emitter's start power and
// phase equal to its target's ("pinned"); a start other than the target ("start"); slack 0 … 10 ("slack"); an idea
// ("idea"); a note of 1 … 80 characters ("note"). A start equal to the target already fails the level's own
// `startSolved` rule (the target solves), so the "start" check stays as the contract's guard. Whether an authored
// level is fair (one solving setting as written, a certificate, a contrast, a verifying witness, its ideas taught, no
// repeated key) is the compiler's authored check (`compileBand` refuses the whole band with `recipe(index:reason:)`).
//
// Stored form (schema 1, clarify Q4, research D5): the shared `CurriculumDocument` encoded with `CanonicalJSON.encoder`
// (`.sortedKeys`, no whitespace) plus one LF; keys `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16
// lowercase hex digits). An entry holds `attempt`, `authored`, `band`, `contrast` ({reason, turn}: the turn as the
// row [dial id, direction] with the dial id of `InterferenceOrchardField.dialID` ("a<k>" or "p<k>") and direction +1
// or −1, the reason as the judgement's `canonicalText`; absent when nil), `idea` and `note` (absent when nil),
// `index`, `level` (the level's own canonical JSON object as a `StoredJSONValue`, so its fingerprint survives a round
// trip), `moveCount`, `palette`, `repairs`, `slot`, `solutionCount`, `target` ({phases, powers}), `tier`, `turns`
// (rows [dial id, direction]), `variety` (JSON numbers), `work` (the solver's visited nodes) and `world`. The digest
// is `CurriculumText.catalogDigest` (SHA-256 hex of "<id>\n" then one line per entry) with the lines
// "<fingerprint> <moveCount> <target line>", the target's `OrchardSetting.line`.
//
// Decode order (`CurriculumDocument.decodeCatalog`): the document (unreadable JSON or no schema → `resource`; schema
// other than 1 → `schema(n)`; a missing or mistyped field or a seed that is not the canonical 16 hex digits →
// `resource`); then per entry a level that `InterferenceOrchardLevel.decode` refuses (noncanonical included), an
// unknown idea, a turn or contrast row that does not name a dial of a turnable emitter of the level
// (`InterferenceOrchardField.control(_:id:)`, the exact inverse of `dialID`, on an emitter that is not pinned) with
// direction +1 or −1, a move count other than the rows' count, a target that is not a setting of the level
// (`InterferenceOrchardPuzzle.isBoard`), a contrast whose reason is not the `canonicalText` of the failing
// `physicalJudge` judgement of the turned target, a witness that `InterferenceOrchardReplay.verify` refuses (which
// also refuses turns past the budget), a slot outside 0 ..< 20, a negative attempt or repair count, a world other
// than index / 10 + 1 or a tier other than the world → `resource`; a stored digest that differs from the recomputed
// one → `digest`. Integers and fixed strings only; no clock, no random source. Modelled on Surface Sonata's
// curriculum (R03-G14-03).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum (spec "Ideas"), introduced in this order (0-based band): `light`, `wrap` 0;
/// `power`, `pinned` 1; `pair`, `dormant` 2; `scorch`, `wake` 3; `trio`, `crowd` 4.
///
/// Range: the ten cases. Stored as the raw value. Cost: O(1). Deterministic.
public enum OrchardIdea: String, Sendable, Codable, CaseIterable {
    /// Turning dials until every growth spot lights (used by every level).
    case light
    /// A witness phase turn that crosses phase 0 on the ring (11 + 1 → 0 or 0 − 1 → 11).
    case wrap
    /// A witness that turns a power dial (which stops at 0 and 3).
    case power
    /// A pinned emitter.
    case pinned
    /// 2 or more turnable emitters.
    case pair
    /// A dormant spot.
    case dormant
    /// A contrast whose judgement lists a scorched spot.
    case scorch
    /// A contrast whose judgement lists a woken dormant spot.
    case wake
    /// 3 turnable emitters.
    case trio
    /// 6 or more spots.
    case crowd
}

/// The recipe of a level: everything but its id and budget, which the compiler sets (spec clarification 2, research
/// D6).
///
/// Ranges: `width` and `height` 1 … 8; `waveNumber` 1 … 6; 1 ≤ `lightThreshold` ≤ `scorchCap` ≤ 192; `emitterCells`
/// 1 … 4 distinct [x, y]; `pinned` sorted emitter indices whose start equals their target; `target` and `start` one
/// power 0 … 3 and one phase 0 … 11 per emitter (the target solves; turnable target powers 1 … 3); `spotCells`
/// 1 … 12 distinct [x, y] off the emitters, in row order (y, then x); `growth` one flag per spot, at least one true;
/// `slack` 0 … 10; `note` 1 … 80 characters. Checked by ``OrchardCurriculumManifest/init(id:seed:shapes:authored:)``
/// for authored recipes and by the level initializer when the compiler builds it. Cost: O(1) to create.
/// Deterministic.
public struct OrchardRecipe: Sendable, Equatable {
    /// The number of columns, 1 … 8.
    public let width: Int
    /// The number of rows, 1 … 8.
    public let height: Int
    /// The wave number k, 1 … 6.
    public let waveNumber: Int
    /// The light threshold T, 1 … `scorchCap`.
    public let lightThreshold: Int
    /// The scorch cap S, `lightThreshold` … 192.
    public let scorchCap: Int
    /// The cell [x, y] of every emitter, 1 … 4 distinct cells inside the grid.
    public let emitterCells: [[Int]]
    /// The pinned emitters, sorted ascending; their start equals their target.
    public let pinned: [Int]
    /// The hidden solving setting: one power and one phase per emitter.
    public let target: OrchardSetting
    /// The cell [x, y] of every spot, 1 … 12 distinct cells off the emitters, in row order.
    public let spotCells: [[Int]]
    /// Whether each spot is a growth spot (true) or a dormant spot (false); at least one growth spot.
    public let growth: [Bool]
    /// The level's start setting (its powers and phases); pinned emitters equal to the target.
    public let start: OrchardSetting
    /// The extra turns of the budget: budget = turns + slack (at most 60), slack 0 … 10.
    public let slack: Int
    /// The idea an authored level teaches; nil for generated recipes.
    public let idea: OrchardIdea?
    /// The one-line teaching note of an authored level (1 … 80 characters); nil for generated recipes.
    public let note: String?

    /// The recipe of the given values, unchecked. Cost: O(1). Deterministic.
    public init(width: Int, height: Int, waveNumber: Int, lightThreshold: Int, scorchCap: Int,
                emitterCells: [[Int]], pinned: [Int], target: OrchardSetting, spotCells: [[Int]], growth: [Bool],
                start: OrchardSetting, slack: Int, idea: OrchardIdea? = nil, note: String? = nil) {
        self.width = width
        self.height = height
        self.waveNumber = waveNumber
        self.lightThreshold = lightThreshold
        self.scorchCap = scorchCap
        self.emitterCells = emitterCells
        self.pinned = pinned
        self.target = target
        self.spotCells = spotCells
        self.growth = growth
        self.start = start
        self.slack = slack
        self.idea = idea
        self.note = note
    }
}

/// The shape of a difficulty band: what its generated levels may contain (spec "Band shapes", clarification 2).
///
/// Ranges (checked by the manifest): see the file header. Cost: O(1) to create. Deterministic.
public struct OrchardBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The side range, within 1 … 8 (width and height are drawn separately from it).
    public let sides: ClosedRange<Int>
    /// The emitter count range, within 1 … 4.
    public let emitters: ClosedRange<Int>
    /// The turnable emitter count, 1 … 3 and at most `emitters.lowerBound` (emitters 0 ..< turnable are turnable).
    public let turnable: Int
    /// The wave number range, within 1 … 6.
    public let waveNumbers: ClosedRange<Int>
    /// The drawn spot count, 1 … 12.
    public let spots: Int
    /// The most spots after the repair, `spots` … 12.
    public let mostSpots: Int
    /// Whether dormant spots may be drawn or added by the repair.
    public let dormant: Bool
    /// The start draw's power index half width, 0 … 3.
    public let powerShift: Int
    /// The turn range of generated levels (the solver's fewest turns), within 1 … 27.
    public let moves: ClosedRange<Int>
    /// The extra turns of each level's budget, 0 … 10.
    public let slack: Int
    /// The ideas the band's generated levels may use.
    public let ideas: Set<OrchardIdea>
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(|ideas|). Deterministic.
    public init(name: String, sides: ClosedRange<Int>, emitters: ClosedRange<Int>, turnable: Int,
                waveNumbers: ClosedRange<Int>, spots: Int, mostSpots: Int, dormant: Bool, powerShift: Int,
                moves: ClosedRange<Int>, slack: Int, ideas: Set<OrchardIdea>, attempts: Int) {
        self.name = name
        self.sides = sides
        self.emitters = emitters
        self.turnable = turnable
        self.waveNumbers = waveNumbers
        self.spots = spots
        self.mostSpots = mostSpots
        self.dormant = dormant
        self.powerShift = powerShift
        self.moves = moves
        self.slack = slack
        self.ideas = ideas
        self.attempts = attempts
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g15.curriculum`.
///
/// Range: the seven cases. Cost: O(1). Deterministic.
public enum OrchardCurriculumError: ReasonCodedError, Sendable, Equatable {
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

    /// The stable reason code of every refusal: "r3-g15.curriculum". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g15.curriculum" }
}

/// The manifest problems of `CurriculumManifestCheck` and the band-fill failures, carried by the existing `manifest`,
/// `shape`, `recipe` and `exhausted` cases.
extension OrchardCurriculumError: CurriculumFillFailure {}

/// The stored-catalog refusals of `CurriculumDocument.decodeCatalog`, carried by the existing `resource`,
/// `schema(_:)` and `digest` cases.
extension OrchardCurriculumError: CurriculumStoreFailure {}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
///
/// Range: only checked values (see the file header). Cost: O(1) to read. Deterministic.
public struct OrchardCurriculumManifest: Sendable, Equatable {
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
    /// The id an authored recipe is checked with: "io-key".
    static let keyID: String = "io-key"
    /// The budget an authored recipe is checked with: 60.
    static let keyBudget: Int = 60
    /// The longest band name: 32 characters.
    static let maxNameLength: Int = 32
    /// The bounds of a band's sides: 1 … 8 (`InterferenceOrchardLevel.maxSide`).
    static let sideBounds: ClosedRange<Int> = 1...InterferenceOrchardLevel.maxSide
    /// The bounds of a band's emitter count: 1 … 4 (`InterferenceOrchardLevel.maxEmitters`).
    static let emitterBounds: ClosedRange<Int> = 1...InterferenceOrchardLevel.maxEmitters
    /// The bounds of a band's turnable count: 1 … 3 (`InterferenceOrchardLevel.maxTurnable`).
    static let turnableBounds: ClosedRange<Int> = 1...InterferenceOrchardLevel.maxTurnable
    /// The bounds of a band's wave numbers: 1 … 6 (`InterferenceOrchardLevel.maxWaveNumber`).
    static let waveBounds: ClosedRange<Int> = 1...InterferenceOrchardLevel.maxWaveNumber
    /// The bounds of a band's spot counts: 1 … 12 (`InterferenceOrchardLevel.maxSpots`).
    static let spotBounds: ClosedRange<Int> = 1...InterferenceOrchardLevel.maxSpots
    /// The bounds of a band's power shift: 0 … 3.
    static let shiftBounds: ClosedRange<Int> = 0...3
    /// The bounds of a band's turn range: 1 … 27 (at most 9 turns per turnable emitter).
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
    public let shapes: [OrchardBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [OrchardRecipe]

    /// A checked manifest (see the file header for the ranges and order).
    ///
    /// Range: any values; seeds 0 … `UInt64.max` are all valid. Cost: O(shapes + recipes · level checks), each a
    /// level build and one judgement. Deterministic.
    /// - Throws: the first ``OrchardCurriculumError`` (`manifest`, `shape` or `recipe`) in the validation order.
    public init(id: String, seed: UInt64, shapes: [OrchardBandShape],
                authored: [OrchardRecipe]) throws(OrchardCurriculumError) {
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else { throw .manifest("id") }
        try CurriculumManifestCheck.validate(
            shapes: shapes, authored: authored, bandCount: Self.bandCount, authoredPerBand: Self.authoredPerBand,
            as: OrchardCurriculumError.self, shapeProblem: Self.shapeProblem, recipeProblem: Self.recipeProblem)
        self.id = id
        self.seed = seed
        self.shapes = shapes
        self.authored = authored
    }

    // MARK: Validation

    /// The first out-of-range field of `shape` in the order of the file header, or nil.
    static func shapeProblem(_ shape: OrchardBandShape) -> String? {
        if shape.name.isEmpty || shape.name.count > maxNameLength { return "name" }
        if !CurriculumText.isWithin(shape.sides, sideBounds) { return "sides" }
        if !CurriculumText.isWithin(shape.emitters, emitterBounds) { return "emitters" }
        if !turnableBounds.contains(shape.turnable) || shape.turnable > shape.emitters.lowerBound {
            return "turnable"
        }
        if !CurriculumText.isWithin(shape.waveNumbers, waveBounds) { return "waveNumbers" }
        if !spotBounds.contains(shape.spots) { return "spots" }
        if shape.mostSpots < shape.spots || shape.mostSpots > spotBounds.upperBound { return "mostSpots" }
        if !shiftBounds.contains(shape.powerShift) { return "powerShift" }
        if !CurriculumText.isWithin(shape.moves, moveBounds) { return "moves" }
        if !slackBounds.contains(shape.slack) { return "slack" }
        if !attemptBounds.contains(shape.attempts) { return "attempts" }
        return nil
    }

    /// Whether `recipe` has a turnable emitter (an emitter index not in `pinned`) whose target power is 0: such an
    /// emitter contributes nothing whatever its phase, so 12 settings solve alike (counterexample 1). Entries past
    /// the target's power list are left to the "target" check.
    static func isSilent(_ recipe: OrchardRecipe) -> Bool {
        let count: Int = min(recipe.emitterCells.count, recipe.target.powers.count)
        for emitter in 0..<count where !recipe.pinned.contains(emitter) {
            if recipe.target.powers[emitter] == 0 { return true }
        }
        return false
    }

    /// The first refused part of an authored recipe in the order of the file header, or nil.
    static func recipeProblem(_ recipe: OrchardRecipe) -> String? {
        if isSilent(recipe) { return "silent" }
        let level: InterferenceOrchardLevel
        do throws(InterferenceOrchardError) {
            level = try InterferenceOrchardCompiler.level(from: recipe, id: keyID, budget: keyBudget)
        } catch {
            return error.reasonCode
        }
        let target: OrchardSetting = recipe.target
        let count: Int = level.emitterCells.count
        guard target.powers.count == count, target.phases.count == count else { return "target" }
        for power in target.powers where !InterferenceOrchardLevel.powerRange.contains(power) { return "target" }
        for phase in target.phases where !InterferenceOrchardLevel.phaseRange.contains(phase) { return "target" }
        if InterferenceOrchardField.physicalJudge(level, target) != .solved { return "target" }
        for emitter in level.pinned {
            guard emitter >= 0, emitter < count, level.powers[emitter] == target.powers[emitter],
                  level.phases[emitter] == target.phases[emitter] else { return "pinned" }
        }
        if recipe.start == target { return "start" }
        if !slackBounds.contains(recipe.slack) { return "slack" }
        if recipe.idea == nil { return "idea" }
        guard let note = recipe.note, !note.isEmpty, note.count <= maxNoteLength else { return "note" }
        return nil
    }
}

// MARK: - The standard manifest

extension OrchardCurriculumManifest {
    /// The standard seed: 0x0000_3e65_6154_76de, the archive's first-row seed `3e65615476de` read as a UInt64 (spec
    /// clarification 6).
    static let standardSeed: UInt64 = 0x0000_3e65_6154_76de

    /// The standard curriculum: id "interference-orchard", seed ``standardSeed``, the band table of the spec (2,000
    /// attempts per generated level) and the 10 authored teaching recipes (`standardAuthored`, in
    /// `InterferenceOrchardCurriculum+Authored.swift`).
    ///
    /// Range: one fixed value. Built once per process; a refusal would be a programming error (the manifest tests
    /// prove it valid). Cost: the manifest checks once. Deterministic.
    public static let standard: OrchardCurriculumManifest = {
        do {
            return try OrchardCurriculumManifest(id: "interference-orchard", seed: standardSeed,
                                                 shapes: standardShapes, authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The ideas each band's generated levels may use, cumulative (spec band table, column "Allowed"): band 1
    /// `light`, `wrap`; band 2 adds `power`, `pinned`; band 3 `pair`, `dormant`; band 4 `scorch`, `wake`; band 5
    /// `trio`, `crowd`.
    static let standardIdeas: [Set<OrchardIdea>] = {
        var added: [[OrchardIdea]] = []
        added.append([.light, .wrap])
        added.append([.power, .pinned])
        added.append([.pair, .dormant])
        added.append([.scorch, .wake])
        added.append([.trio, .crowd])
        var result: [Set<OrchardIdea>] = []
        var current: Set<OrchardIdea> = []
        for ideas in added {
            for idea in ideas { current.insert(idea) }
            result.append(current)
        }
        return result
    }()

    /// The 5 band shapes of the spec table, 2,000 attempts per generated level (the planning probe may only narrow
    /// them, never above 10,000 attempts).
    static let standardShapes: [OrchardBandShape] = {
        var shapes: [OrchardBandShape] = []
        shapes.append(OrchardBandShape(
            name: "first-light", sides: 2...4, emitters: 1...1, turnable: 1, waveNumbers: 1...3, spots: 1,
            mostSpots: 3, dormant: false, powerShift: 0, moves: 2...4, slack: 4, ideas: standardIdeas[0],
            attempts: 2_000))
        shapes.append(OrchardBandShape(
            name: "pinned-grove", sides: 3...5, emitters: 2...2, turnable: 1, waveNumbers: 1...4, spots: 2,
            mostSpots: 4, dormant: false, powerShift: 3, moves: 3...6, slack: 4, ideas: standardIdeas[1],
            attempts: 2_000))
        shapes.append(OrchardBandShape(
            name: "duet-grove", sides: 4...6, emitters: 2...3, turnable: 2, waveNumbers: 1...5, spots: 2,
            mostSpots: 5, dormant: true, powerShift: 3, moves: 5...9, slack: 3, ideas: standardIdeas[2],
            attempts: 2_000))
        shapes.append(OrchardBandShape(
            name: "scorch-grove", sides: 5...7, emitters: 3...3, turnable: 2, waveNumbers: 1...6, spots: 3,
            mostSpots: 5, dormant: true, powerShift: 3, moves: 7...12, slack: 3, ideas: standardIdeas[3],
            attempts: 2_000))
        shapes.append(OrchardBandShape(
            name: "full-orchard", sides: 6...8, emitters: 3...4, turnable: 3, waveNumbers: 1...6, spots: 4,
            mostSpots: 10, dormant: true, powerShift: 3, moves: 10...16, slack: 2, ideas: standardIdeas[4],
            attempts: 2_000))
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
public struct OrchardCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the id is "io-" and index + 1 in three digits).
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
    /// The checked level (its powers and phases are the start setting).
    public let level: InterferenceOrchardLevel
    /// The one solving setting (one power and one phase per emitter).
    public let target: OrchardSetting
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
    public let contrast: OrchardContrast?
    /// The idea an authored level teaches; nil for generated levels.
    public let idea: OrchardIdea?
    /// The teaching note of an authored level; nil for generated levels.
    public let note: String?
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner`.
    public let variety: [String: Double]

    /// The entry of the given values, unchecked. Cost: O(1). Deterministic.
    public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
                level: InterferenceOrchardLevel, target: OrchardSetting, turns: [DialTurn], moveCount: Int,
                solutionCount: Int, work: Int, repairs: Int, contrast: OrchardContrast?, idea: OrchardIdea?,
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
public struct InterferenceOrchardCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resource name in the module bundle: "InterferenceOrchardCurriculum" with extension "json".
    public static let resourceName: String = "InterferenceOrchardCurriculum"

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [OrchardCurriculumEntry]
    /// The rejected generated candidates by reason, summed over the compilation.
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1). Deterministic.
    public init(id: String, seed: UInt64, entries: [OrchardCurriculumEntry], rejections: [String: Int]) {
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

    /// The digest line of `entry` (without its LF), for example "<fingerprint> 4 a0=3,p0=11".
    static func digestLine(_ entry: OrchardCurriculumEntry) -> String {
        entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line
    }

    /// The number of solver entries (the power and the phase dial of each turnable emitter) of `level` whose value at
    /// `target` differs from the start (the witness's `changedEntries`); an emitter missing from `target` counts both
    /// its entries as changed.
    static func changedEntries(_ level: InterferenceOrchardLevel, target: OrchardSetting) -> Int {
        var changed: Int = 0
        for emitter in level.turnableEmitters {
            if emitter >= target.powers.count || target.powers[emitter] != level.powers[emitter] { changed += 1 }
            if emitter >= target.phases.count || target.phases[emitter] != level.phases[emitter] { changed += 1 }
        }
        return changed
    }

    /// The witness stored in `entry`, as `InterferenceOrchardReplay.verify` takes it: target, turns, changed entries,
    /// solution count, work and contrast; no certificate (the stored form keeps none).
    static func witness(_ entry: OrchardCurriculumEntry) -> OrchardWitness {
        OrchardWitness(target: entry.target, moves: entry.turns,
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
    /// levels, rows that name no dial of a turnable emitter, a wrong move count, a target that is not a setting of
    /// the level, a contrast reason other than the judgement the level gives, a witness that does not verify, a slot,
    /// attempt or repair count out of range, a wrong world or tier → `resource`; digest → `digest` (see the file
    /// header).
    ///
    /// Range: any bytes. Cost: O(size) plus, per entry, one level decode, one board check, one judgement and one
    /// witness verification (a replay through the puzzle and the play). Deterministic.
    /// - Throws: ``OrchardCurriculumError/resource``, ``OrchardCurriculumError/schema(_:)`` or
    ///   ``OrchardCurriculumError/digest``.
    public static func decode(_ data: Data) throws(OrchardCurriculumError) -> InterferenceOrchardCurriculum {
        try CurriculumDocument<StoredEntry>.decodeCatalog(
            data, schema: schema, as: OrchardCurriculumError.self,
            build: { (document: CurriculumDocument<StoredEntry>) throws(OrchardCurriculumError)
                -> InterferenceOrchardCurriculum in
                var entries: [OrchardCurriculumEntry] = []
                entries.reserveCapacity(document.entries.count)
                for stored in document.entries { entries.append(try stored.entry()) }
                return InterferenceOrchardCurriculum(id: document.id, seed: document.seedValue, entries: entries,
                                                     rejections: document.rejections)
            },
            digest: { (catalog: InterferenceOrchardCurriculum) -> String in catalog.digest })
    }

    /// Loads and checks the bundled catalog `InterferenceOrchardCurriculum.json` of the module.
    ///
    /// Range: the bundled resource. Cost: one file read (`CurriculumText.resourceData`) and ``decode(_:)``.
    /// Deterministic for a given resource.
    /// - Throws: ``OrchardCurriculumError/resource`` when the resource is missing or unreadable, else `decode`'s
    ///   error.
    public static func load() throws(OrchardCurriculumError) -> InterferenceOrchardCurriculum {
        try decode(try resourceBytes())
    }

    /// The raw bytes of the bundled resource (internal: the tests compare them with a canonical re-encoding).
    static func resourceBytes() throws(OrchardCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }

    // MARK: Stored text

    /// The turn of a stored row, or nil unless `id` names a dial of `level` (`InterferenceOrchardField.control(_:id:)`,
    /// the exact inverse of `dialID`) whose emitter is not pinned, and `direction` is +1 or −1.
    static func turn(id: String, direction: Int, level: InterferenceOrchardLevel) -> DialTurn? {
        guard let control = InterferenceOrchardField.control(level, id: id),
              !level.pinned.contains(control / 2) else { return nil }
        return DialTurn(control: control, direction: direction)
    }

    /// The contrast of a stored turn and reason at `target`, or nil unless the field turns the dial at the target
    /// and `reason` is the `canonicalText` of `physicalJudge` of the turned setting, which does not solve.
    static func contrast(turn: DialTurn, reason: String, target: OrchardSetting,
                         level: InterferenceOrchardLevel) -> OrchardContrast? {
        guard let moved = InterferenceOrchardField.turned(level, target, turn) else { return nil }
        let judgement: OrchardJudgement = InterferenceOrchardField.physicalJudge(level, moved)
        guard judgement != .solved, judgement.canonicalText == reason else { return nil }
        return OrchardContrast(move: turn, reason: judgement)
    }

    // MARK: Stored form

    /// A stored turn row `[dial id, direction]` (a string and an integer).
    struct StoredTurn: Codable, Sendable, Equatable {
        let dial: String
        let direction: Int

        /// The row of `turn` on `level`; a control without a dial id (never in a compiled entry) is stored as "".
        init(_ turn: DialTurn, level: InterferenceOrchardLevel) {
            dial = InterferenceOrchardField.dialID(level, control: turn.control) ?? ""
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

        /// The checked turn on `level`, or nil (see ``InterferenceOrchardCurriculum/turn(id:direction:level:)``).
        func value(level: InterferenceOrchardLevel) -> DialTurn? {
            InterferenceOrchardCurriculum.turn(id: dial, direction: direction, level: level)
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
        let target: OrchardSetting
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

        init(_ entry: OrchardCurriculumEntry) {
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
        /// the level, the move count, the target, the contrast, the witness (`InterferenceOrchardReplay.verify`), the
        /// slot, attempt and repair ranges, the world and the tier.
        func entry() throws(OrchardCurriculumError) -> OrchardCurriculumEntry {
            let levelData: Data
            do { levelData = try CanonicalJSON.data(level) } catch { throw .resource }
            let decoded: InterferenceOrchardLevel
            do { decoded = try InterferenceOrchardLevel.decode(levelData) } catch { throw .resource }
            var tag: OrchardIdea? = nil
            if let idea {
                guard let known = OrchardIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            var list: [DialTurn] = []
            list.reserveCapacity(turns.count)
            for row in turns {
                guard let turn = row.value(level: decoded) else { throw .resource }
                list.append(turn)
            }
            guard moveCount == list.count else { throw .resource }
            guard InterferenceOrchardPuzzle(level: decoded).isBoard(target) else { throw .resource }
            var breaking: OrchardContrast? = nil
            if let contrast {
                guard let turn = contrast.turn.value(level: decoded),
                      let found = InterferenceOrchardCurriculum.contrast(turn: turn, reason: contrast.reason,
                                                                         target: target, level: decoded) else {
                    throw .resource
                }
                breaking = found
            }
            guard slot >= 0, slot < OrchardCurriculumManifest.perBand, attempt >= 0, repairs >= 0 else {
                throw .resource
            }
            let entry: OrchardCurriculumEntry = OrchardCurriculumEntry(
                index: index, band: band, world: world, tier: tier, slot: slot, attempt: attempt,
                authored: authored, level: decoded, target: target, turns: list, moveCount: moveCount,
                solutionCount: solutionCount, work: work, repairs: repairs, contrast: breaking, idea: tag,
                note: note, palette: palette, variety: variety)
            let stored: OrchardWitness = InterferenceOrchardCurriculum.witness(entry)
            guard InterferenceOrchardReplay.verify(decoded, witness: stored) else { throw .resource }
            guard world == InterferenceOrchardCurriculum.world(of: index), tier == world else { throw .resource }
            return entry
        }
    }
}
