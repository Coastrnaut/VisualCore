// GradientLocksmithCurriculum — feature R03-G06-03 T-R03G0603-013 (agent C) (FR-R03G0603-001 … 003, 008 … 012;
// SC-R03G0603-004, 005, 007; clarifications 1 … 4 and second-pass clarifications 1 … 4; research D4, D5, D7, D8;
// plan amendments A1, A5; contracts/curriculum.md). The curriculum of Gradient Locksmith: the teaching ideas, the
// recipes (authored and generated levels are both built from a recipe by `GradientLocksmithCompiler`), the five band
// shapes, the manifest (id, seed, shapes, 10 authored recipes), the compiled catalog of 100 entries, its digest and
// its stored JSON resource. Tests: T-R03G0603-012 (`GradientLocksmithCurriculumTests`).
//
// Manifest ranges (checked in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64
// characters (`manifest("id")`); exactly 5 shapes (`manifest("shapes")`); exactly 10 authored recipes
// (`manifest("authored")`); per shape, in band order (`shape(band:reason:)`, reason the field name): name 1 … 32
// characters, sectors within 3 … 12, wheels 2 … 6, free within 1 … 4, geared within 0 … 4, chain 0 … 4 and 0
// exactly when the geared upper bound is 0, fixedRings within 0 … 4 with the lower bounds of free + geared +
// fixedRings at most wheels − 1 and their upper bounds at least wheels − 1 ("fixedRings"), pins within 1 … 60, moves
// within 1 … 30, slack 0 … 10, attempts 1 … 10,000 (ranges through `CurriculumText.isWithin`); per authored recipe,
// in order (`recipe(index:reason:)`): the level initializer's checks through
// `GradientLocksmithCompiler.level(from:id:budget:)` with id "gl-key" and budget 60 (reason the refused field's
// reason code, e.g. "r3-g06.pin"; "r3-g06.start" when the start already opens), the target a board of the level
// (`GradientLocksmithPuzzle.isBoard`) that the judgement opens ("target"), the start equal to the level's start
// offsets and other than the target ("start"), slack 0 … 10, an idea, and a note of 1 … 80 characters. Whether an
// authored level is fair (one opening setting, a certificate, a contrast, a verifying witness) is the compiler's
// acceptance check (`compileBand` refuses the whole band with `recipe(index:reason:)` and the rejection key).
//
// Stored form (schema 1, research D5): the shared `CurriculumDocument` encoded with `CanonicalJSON.encoder`
// (`.sortedKeys`, no whitespace) plus one LF; keys `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16
// lowercase hex digits, so no JSON reader rounds it). An entry holds `band`, `changedWheels`, `contrast` ({move,
// reason}: the move as `[wheel, direction]` and the judgement digest's reason text `pin.<seam>.<spoke>` or
// `conflict.<seam>.<spoke>`, amendment A1; absent when nil), `idea` (absent when nil), `index`, `level` (the level's
// own canonical JSON object as a `StoredJSONValue`, so its fingerprint survives a round trip, amendment A5), `note`
// (absent when nil), `openingSettings`, `palette`, `target` (every wheel's offset), `turnCount`, `turns` (rows
// `[wheel, direction]`, direction ±1) and `variety` (JSON numbers). The digest is `CurriculumText.catalogDigest`
// (SHA-256 hex of "<id>\n" then one line per entry) with the lines "<fingerprint> <turnCount> <target>", the target
// as its offsets wheel by wheel joined by "," (`CurriculumText.joined`; spec clarification 4). Decode order: the
// document (`CurriculumDocument.decoded`: unreadable JSON or no schema → `resource`; schema other than 1 →
// `schema(n)`; a missing or mistyped field or a seed that is not the canonical 16 hex digits → `resource`); then per
// entry a level the level decoder refuses, an unknown idea, a turn or contrast row that is not [wheel, ±1], a reason
// text that does not parse, or a turn count other than the turns' count → `resource`; a stored digest that differs
// from the recomputed one → `digest`. Integers and fixed strings only; no clock, no random source. Modelled on Color
// Alchemy Spires' curriculum (R03-G05-03).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum (spec "Ideas"), introduced in this order: band 1 `onePin`, `turnBack`; band 2
/// `twoWheels`, `outerSeam`; band 3 `gearWith`, `gearAgainst`; band 4 `fixedRing`, `chain`; band 5 `bigLock`.
///
/// `practice` tags an authored level that repeats its band's ideas with a harder start. Stored as the raw value.
/// Cost: O(1). Deterministic.
public enum LockIdea: String, Sendable, Codable, CaseIterable {
    /// A pin reads the colour step between two wheels (every level uses it).
    case onePin
    /// The witness turns a wheel by −1 (the shorter way is backward).
    case turnBack
    /// Two or more free wheels.
    case twoWheels
    /// A pin on a seam other than seam 0 (between two outer wheels).
    case outerSeam
    /// A geared wheel of sign +1 (turns with its driver).
    case gearWith
    /// A geared wheel of sign −1 (turns against its driver).
    case gearAgainst
    /// A fixed wheel other than the core.
    case fixedRing
    /// A geared wheel whose driver is geared.
    case chain
    /// Six wheels, or 11 or 12 sectors.
    case bigLock
    /// An authored level that practises its band's ideas with a harder start.
    case practice
}

/// The recipe of a level: everything but its id and budget, which the compiler sets (research D2, D7).
///
/// `paintings` holds one painting per wheel (S hues 0 … 11, sector 0 first); `kinds[0]` is `.fixed`; `drivers` and
/// `signs` are non-nil exactly for geared wheels; `target` is the hidden opening setting (every wheel's offset
/// 0 … S − 1, 0 for fixed wheels); `pins` are sorted by (seam, spoke) with δ = outer − inner at the target; `start` is
/// the level's start (geared wheels in step with their roots). Checked by
/// ``LockCurriculumManifest/init(id:seed:shapes:authored:)`` for authored recipes and by the level initializer when
/// the compiler builds it. Cost: O(1) to create. Deterministic.
public struct LockRecipe: Sendable, Equatable {
    /// The sector count S, 3 … 12.
    public let sectors: Int
    /// The painting of every wheel, innermost first: S hues 0 … 11 each.
    public let paintings: [[Int]]
    /// The kind of every wheel; wheel 0 (the core) `.fixed`.
    public let kinds: [WheelKind]
    /// The driver of every geared wheel (a smaller, non-fixed wheel index); nil for fixed and free wheels.
    public let drivers: [Int?]
    /// The sign ±1 of every geared wheel; nil for fixed and free wheels.
    public let signs: [Int?]
    /// The hidden opening setting: every wheel's offset 0 … S − 1 (0 for fixed wheels).
    public let target: [Int]
    /// The pins, 1 … 60, sorted by (seam, spoke).
    public let pins: [LockPin]
    /// The start setting: every wheel's offset; geared wheels in step with their roots.
    public let start: [Int]
    /// The extra moves of the budget: budget = min(60, turns + slack), slack 0 … 10.
    public let slack: Int
    /// The idea an authored level teaches; nil for generated recipes.
    public let idea: LockIdea?
    /// The one-line teaching note of an authored level (1 … 80 characters); nil for generated recipes.
    public let note: String?

    /// The recipe of the given values, unchecked. Cost: O(1).
    public init(sectors: Int, paintings: [[Int]], kinds: [WheelKind], drivers: [Int?], signs: [Int?], target: [Int],
                pins: [LockPin], start: [Int], slack: Int, idea: LockIdea?, note: String?) {
        self.sectors = sectors
        self.paintings = paintings
        self.kinds = kinds
        self.drivers = drivers
        self.signs = signs
        self.target = target
        self.pins = pins
        self.start = start
        self.slack = slack
        self.idea = idea
        self.note = note
    }
}

/// The shape of a difficulty band: what its generated levels may contain (spec "Band shapes", research D2, D6).
///
/// Ranges (checked by the manifest): see the file header. Cost: O(1) to create. Deterministic.
public struct LockBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The sector count range, within 3 … 12.
    public let sectors: ClosedRange<Int>
    /// The wheel count of every level (the core included), 2 … 6.
    public let wheels: Int
    /// The free wheel count range, within 1 … 4.
    public let free: ClosedRange<Int>
    /// The geared wheel count range, within 0 … 4.
    public let geared: ClosedRange<Int>
    /// The longest gear chain in links, 0 … 4 (0 exactly when `geared.upperBound` is 0).
    public let chain: Int
    /// The fixed wheel count besides the core, within 0 … 4.
    public let fixedRings: ClosedRange<Int>
    /// The pin count range, within 1 … 60.
    public let pins: ClosedRange<Int>
    /// The turn range of generated levels, within 1 … 30.
    public let moves: ClosedRange<Int>
    /// The extra moves of each level's budget, 0 … 10.
    public let slack: Int
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(1).
    public init(name: String, sectors: ClosedRange<Int>, wheels: Int, free: ClosedRange<Int>,
                geared: ClosedRange<Int>, chain: Int, fixedRings: ClosedRange<Int>, pins: ClosedRange<Int>,
                moves: ClosedRange<Int>, slack: Int, attempts: Int) {
        self.name = name
        self.sectors = sectors
        self.wheels = wheels
        self.free = free
        self.geared = geared
        self.chain = chain
        self.fixedRings = fixedRings
        self.pins = pins
        self.moves = moves
        self.slack = slack
        self.attempts = attempts
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g06.curriculum`.
public enum LockCurriculumError: ReasonCodedError, Sendable, Equatable {
    /// The manifest itself: "id", "shapes" (not 5) or "authored" (not 10).
    case manifest(String)
    /// A band shape (0-based band) and the field name that is out of range.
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

    /// The stable reason code of every refusal: "r3-g06.curriculum". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g06.curriculum" }
}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
public struct LockCurriculumManifest: Sendable, Equatable {
    /// Levels per band: 20.
    public static let perBand: Int = 20
    /// Authored levels at the start of each band: 2.
    public static let authoredPerBand: Int = 2
    /// The number of bands: 5.
    public static let bandCount: Int = 5
    /// The longest teaching note: 80 characters.
    public static let maxNoteLength: Int = 80
    /// The id an authored recipe is checked with: "gl-key".
    static let keyID: String = "gl-key"
    /// The budget an authored recipe is checked with: 60.
    static let keyBudget: Int = 60

    /// The catalog id, a lowercase slug.
    public let id: String
    /// The seed every generated level derives from (any 64-bit value).
    public let seed: UInt64
    /// The 5 band shapes in band order.
    public let shapes: [LockBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [LockRecipe]

    /// A checked manifest (see the file header for the ranges and order).
    ///
    /// Cost: O(shapes + recipes · level checks), each a level build, one board check and one judgement.
    /// Deterministic.
    /// - Throws: the first ``LockCurriculumError`` (`manifest`, `shape` or `recipe`) in the validation order.
    public init(id: String, seed: UInt64, shapes: [LockBandShape],
                authored: [LockRecipe]) throws(LockCurriculumError) {
        guard CurriculumText.isSlug(id, maxLength: GradientLocksmithLevel.maxIDLength) else {
            throw .manifest("id")
        }
        guard shapes.count == Self.bandCount else { throw .manifest("shapes") }
        guard authored.count == Self.bandCount * Self.authoredPerBand else { throw .manifest("authored") }
        for band in 0..<shapes.count {
            if let reason = Self.shapeProblem(shapes[band]) { throw .shape(band: band, reason: reason) }
        }
        for index in 0..<authored.count {
            if let reason = Self.recipeProblem(authored[index]) { throw .recipe(index: index, reason: reason) }
        }
        self.id = id
        self.seed = seed
        self.shapes = shapes
        self.authored = authored
    }

    // MARK: Validation

    /// The first out-of-range field of `shape`, or nil.
    private static func shapeProblem(_ shape: LockBandShape) -> String? {
        if shape.name.isEmpty || shape.name.count > 32 { return "name" }
        if !CurriculumText.isWithin(shape.sectors, GradientLocksmithLevel.sectorRange) { return "sectors" }
        if !GradientLocksmithLevel.wheelRange.contains(shape.wheels) { return "wheels" }
        if !CurriculumText.isWithin(shape.free, 1...4) { return "free" }
        if !CurriculumText.isWithin(shape.geared, 0...4) { return "geared" }
        if !(0...GradientLocksmithLevel.maxChain).contains(shape.chain)
            || (shape.chain == 0) != (shape.geared.upperBound == 0) {
            return "chain"
        }
        let rings: Int = shape.wheels - 1
        if !CurriculumText.isWithin(shape.fixedRings, 0...4)
            || shape.free.lowerBound + shape.geared.lowerBound + shape.fixedRings.lowerBound > rings
            || shape.free.upperBound + shape.geared.upperBound + shape.fixedRings.upperBound < rings {
            return "fixedRings"
        }
        if !CurriculumText.isWithin(shape.pins, GradientLocksmithLevel.pinRange) { return "pins" }
        if !CurriculumText.isWithin(shape.moves, 1...30) { return "moves" }
        if !(0...10).contains(shape.slack) { return "slack" }
        if !(1...10_000).contains(shape.attempts) { return "attempts" }
        return nil
    }

    /// The first refused part of an authored recipe, or nil.
    private static func recipeProblem(_ recipe: LockRecipe) -> String? {
        let level: GradientLocksmithLevel
        do throws(GradientLocksmithError) {
            level = try GradientLocksmithCompiler.level(from: recipe, id: keyID, budget: keyBudget)
        } catch {
            return error.reasonCode
        }
        let target: LockOffsets = LockOffsets(wheels: recipe.target)
        if !GradientLocksmithPuzzle(level: level).isBoard(target)
            || !GradientLocksmithLock.judge(level, offsets: target).isOpen {
            return "target"
        }
        if recipe.start != level.startOffsets.wheels || recipe.start == recipe.target { return "start" }
        if !(0...10).contains(recipe.slack) { return "slack" }
        if recipe.idea == nil { return "idea" }
        guard let note = recipe.note, !note.isEmpty, note.count <= maxNoteLength else { return "note" }
        return nil
    }
}

// MARK: - The standard manifest

extension LockCurriculumManifest {
    /// The standard curriculum: id "gradient-locksmith", seed 0x4752_4144_4C4F_434B ("GRADLOCK"), the band table of
    /// spec clarification 2 (unchanged by the planning probe of research D6) and the 10 authored teaching recipes of
    /// research D7.
    ///
    /// Built once; a refusal would be a programming error (the manifest tests prove it valid). Deterministic.
    public static let standard: LockCurriculumManifest = {
        do {
            return try LockCurriculumManifest(id: "gradient-locksmith", seed: 0x4752_4144_4C4F_434B,
                                              shapes: standardShapes, authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The 5 band shapes of the spec table, 2,000 attempts per generated level (tuned by the lead, T-R03G0603-014).
    static let standardShapes: [LockBandShape] = [
        LockBandShape(name: "one-wheel", sectors: 4...6, wheels: 2, free: 1...1, geared: 0...0, chain: 0,
                      fixedRings: 0...0, pins: 1...2, moves: 1...3, slack: 4, attempts: 2_000),
        LockBandShape(name: "two-wheels", sectors: 5...7, wheels: 3, free: 2...2, geared: 0...0, chain: 0,
                      fixedRings: 0...0, pins: 2...4, moves: 2...5, slack: 3, attempts: 2_000),
        LockBandShape(name: "gears", sectors: 6...8, wheels: 4, free: 2...2, geared: 1...1, chain: 1,
                      fixedRings: 0...0, pins: 3...6, moves: 3...7, slack: 3, attempts: 2_000),
        LockBandShape(name: "rings-and-chains", sectors: 7...10, wheels: 5, free: 2...3, geared: 1...2, chain: 2,
                      fixedRings: 0...1, pins: 4...8, moves: 4...9, slack: 2, attempts: 2_000),
        LockBandShape(name: "big-locks", sectors: 9...12, wheels: 6, free: 3...4, geared: 1...2, chain: 3,
                      fixedRings: 0...1, pins: 5...10, moves: 5...12, slack: 2, attempts: 2_000),
    ]

    /// The 10 authored recipes, 2 per band in band order (spec "Ideas", research D7).
    ///
    /// Paintings are stored sector by sector; the arguments below read the hues each wheel shows at the target (shown
    /// hue of wheel w at spoke p = painting[(p − t_w) mod S]). Every turning wheel but wheel 2 of authored 2 shows S
    /// different hues, so once its inner neighbour is set, one pin on its inner seam admits exactly one of its S
    /// offsets (any other offset brings another hue under the pin); geared wheels follow their roots. Every seam
    /// place shows two different hues at the target. Turns 1, 2 | 3, 4 | 4, 5 | 5, 6 | 7, 12; slack the band's slack;
    /// each recipe also lies within its band's shape (sectors, wheels, kinds, chain, pins). Each argument was
    /// cross-checked by an exhaustive enumeration of the free settings while drafting; the compiler's acceptance
    /// (solver count 1 and a certificate re-checked by `GradientLocksmithReplay.verifyCertificate`) is the proof.
    static let standardAuthored: [LockRecipe] = [
        // Authored 0 (onePin): S 4; wheel 1 shows 7 1 3 11 at offset 1 over the core's 0 3 6 9; the pin (0, 0)
        // needs 0 + 7: only offset 1 puts hue 7 there. Start 0: one turn +1 (no −1 turn: turnBack comes next).
        recipe(sectors: 4,
               paintings: [[0, 3, 6, 9],
                           [1, 3, 11, 7]],
               kinds: [.fixed, .free], drivers: [nil, nil], signs: [nil, nil],
               target: [0, 1], start: [0, 0], pins: [[0, 0, 7]], slack: 4, idea: .onePin,
               note: "Turn the wheel until the lit pin sees its colour step; one turn opens it."),
        // Authored 1 (turnBack): S 5; wheel 1 shows 3 9 1 5 10 at offset 2; pins (0, 0) +3 and (0, 2) +5. Start 4:
        // forward would take 3 turns, backward 2, so the witness is −1, −1.
        recipe(sectors: 5,
               paintings: [[0, 4, 8, 2, 6],
                           [1, 5, 10, 3, 9]],
               kinds: [.fixed, .free], drivers: [nil, nil], signs: [nil, nil],
               target: [0, 2], start: [0, 4], pins: [[0, 0, 3], [0, 2, 5]], slack: 4, idea: .turnBack,
               note: "Turning back is shorter here: two turns the other way beat three forward."),
        // Authored 2 (twoWheels, pins on seam 0 only): S 5; wheel 1 shows 5 9 2 7 11 at offset 3 (pins (0, 1) +3,
        // (0, 3) +9 fix it); wheel 2 shows 9 7 5 2 5 at offset 1, no pin: its shift by k ≠ 0 puts one of wheel 1's
        // hues beside itself (k = 1 at spokes 0 and 1, k = 2 at spoke 3, k = 3 at spoke 0, k = 4 at spoke 2), so
        // only offset 1 avoids every equal pair. Turns +1, +1 (wheel 1), −1 (wheel 2).
        recipe(sectors: 5,
               paintings: [[1, 6, 3, 10, 8],
                           [7, 11, 5, 9, 2],
                           [7, 5, 2, 5, 9]],
               kinds: [.fixed, .free, .free], drivers: [nil, nil, nil], signs: [nil, nil, nil],
               target: [0, 3, 1], start: [0, 1, 2], pins: [[0, 1, 3], [0, 3, 9]], slack: 3, idea: .twoWheels,
               note: "Two wheels turn; set the inner by its pins, then let no colour touch its twin."),
        // Authored 3 (outerSeam): S 6; wheel 1 shows 4 2 7 11 6 9 at offset 4 (pin (0, 2) +9); wheel 2 shows
        // 8 6 11 4 1 5 at offset 2 (pins (1, 0) +4 and (1, 4) +7 on the outer seam). Without the outer pins wheel 2
        // would open at 4 offsets. Turns −1, −1 (wheel 1), +1, +1 (wheel 2).
        recipe(sectors: 6,
               paintings: [[0, 5, 10, 3, 8, 1],
                           [6, 9, 4, 2, 7, 11],
                           [11, 4, 1, 5, 8, 6]],
               kinds: [.fixed, .free, .free], drivers: [nil, nil, nil], signs: [nil, nil, nil],
               target: [0, 4, 2], start: [0, 0, 0], pins: [[0, 2, 9], [1, 0, 4], [1, 4, 7]], slack: 3,
               idea: .outerSeam,
               note: "Pins sit between outer wheels too: read each seam from the core outward."),
        // Authored 4 (gearWith): S 7; wheel 2 geared on wheel 1 with sign +1. Wheel 1 shows 6 9 1 4 11 0 3 at
        // offset 2 (pin (0, 1) +6), wheel 2 follows to offset 5 (pin (1, 4) +8 holds there), wheel 3 shows
        // 11 0 4 2 9 6 7 at offset 6 (pin (2, 2) +6). Turns +1 × 3 (wheel 1 drags wheel 2 from 2 to 5), −1 (wheel 3).
        recipe(sectors: 7,
               paintings: [[0, 3, 7, 10, 2, 5, 8],
                           [1, 4, 11, 0, 3, 6, 9],
                           [4, 1, 2, 5, 10, 8, 7],
                           [7, 11, 0, 4, 2, 9, 6]],
               kinds: [.fixed, .free, .geared, .free], drivers: [nil, nil, 1, nil], signs: [nil, nil, 1, nil],
               target: [0, 2, 5, 6], start: [0, 6, 2, 0], pins: [[0, 1, 6], [1, 4, 8], [2, 2, 6]], slack: 3,
               idea: .gearWith,
               note: "A geared wheel follows its driver step for step, and turns with it."),
        // Authored 5 (gearAgainst): S 8; wheel 3 geared on wheel 1 with sign −1. Wheel 1 shows 3 6 8 1 4 10 7 0 at
        // offset 3 (pin (0, 3) +6), wheel 2 shows 9 11 2 5 0 7 3 10 at offset 1 (pin (1, 5) +9), wheel 3 follows
        // against wheel 1 from 1 to 6 (pin (2, 6) +8). Turns +1 × 3 (wheel 1), −1 × 2 (wheel 2).
        recipe(sectors: 8,
               paintings: [[0, 2, 5, 7, 9, 11, 1, 4],
                           [1, 4, 10, 7, 0, 3, 6, 8],
                           [11, 2, 5, 0, 7, 3, 10, 9],
                           [11, 2, 6, 1, 10, 0, 8, 4]],
               kinds: [.fixed, .free, .free, .geared], drivers: [nil, nil, nil, 1], signs: [nil, nil, nil, -1],
               target: [0, 3, 1, 6], start: [0, 0, 3, 1], pins: [[0, 3, 6], [1, 5, 9], [2, 6, 8]], slack: 3,
               idea: .gearAgainst,
               note: "This gear turns against its driver: one step forward drives it one back."),
        // Authored 6 (fixedRing): S 9; wheel 2 a fixed ring, wheel 4 geared on wheel 3 with sign +1 (no chain).
        // Wheel 1 shows 5 9 2 8 6 0 11 4 1 at offset 4 (pin (0, 6) +5; pin (1, 2) +4 against the ring), wheel 3
        // shows 7 5 0 9 4 2 8 1 3 at offset 7 (pin (2, 4) +5 against the ring), wheel 4 follows to 2 (pin (3, 7) +2).
        // Turns −1 × 3 (wheel 1), +1 × 2 (wheel 3).
        recipe(sectors: 9,
               paintings: [[0, 4, 7, 1, 10, 3, 6, 11, 8],
                           [6, 0, 11, 4, 1, 5, 9, 2, 8],
                           [10, 1, 6, 3, 11, 7, 2, 9, 0],
                           [1, 3, 7, 5, 0, 9, 4, 2, 8],
                           [8, 6, 1, 10, 5, 3, 9, 2, 11]],
               kinds: [.fixed, .free, .fixed, .free, .geared], drivers: [nil, nil, nil, nil, 3],
               signs: [nil, nil, nil, nil, 1],
               target: [0, 4, 0, 7, 2], start: [0, 7, 0, 5, 0], pins: [[0, 6, 5], [1, 2, 4], [2, 4, 5], [3, 7, 2]],
               slack: 2, idea: .fixedRing,
               note: "A fixed ring never turns: set the wheels on both sides against it."),
        // Authored 7 (chain): S 10; wheel 2 geared on wheel 1 against it, wheel 3 geared on wheel 2 against it (a
        // chain of 2 links, so wheel 3 turns with wheel 1). Wheel 1 shows 4 9 7 1 6 10 0 3 11 2 at offset 6 (pin
        // (0, 3) +5), wheels 2 and 3 follow to 3 and 8 (pins (1, 5) +9, (2, 1) +5 hold there), wheel 4 shows
        // 10 4 11 1 7 5 3 0 9 6 at offset 1 (pin (3, 6) +7). Turns +1 × 4 (wheel 1), −1 × 2 (wheel 4).
        recipe(sectors: 10,
               paintings: [[0, 5, 2, 8, 11, 3, 9, 6, 1, 7],
                           [0, 3, 11, 2, 4, 9, 7, 1, 6, 10],
                           [5, 10, 7, 11, 2, 6, 0, 8, 1, 3],
                           [3, 10, 2, 6, 0, 9, 4, 1, 8, 11],
                           [4, 11, 1, 7, 5, 3, 0, 9, 6, 10]],
               kinds: [.fixed, .free, .geared, .geared, .free], drivers: [nil, nil, 1, 2, nil],
               signs: [nil, nil, -1, -1, nil],
               target: [0, 6, 3, 8, 1], start: [0, 2, 7, 4, 3], pins: [[0, 3, 5], [1, 5, 9], [2, 1, 5], [3, 6, 7]],
               slack: 2, idea: .chain,
               note: "Gears drive gears: one handle turns a whole chain, each against the last."),
        // Authored 8 (bigLock): 6 wheels of S 9; wheel 2 geared on wheel 1 (+1), wheel 5 geared on wheel 4 (−1).
        // Wheel 1 at offset 3 (pin (0, 2) +5) drags wheel 2 to 7 (pin (1, 6) +4); wheel 3 at 5 (pin (2, 7) +5 against
        // wheel 2); wheel 4 at 1 (pin (3, 5) +3) drags wheel 5 to 6 (pin (4, 8) +7). Turns +1 × 2, −1 × 3, +1 × 2.
        recipe(sectors: 9,
               paintings: [[0, 6, 3, 9, 1, 7, 4, 10, 2],
                           [2, 4, 0, 9, 1, 7, 5, 11, 8],
                           [11, 4, 10, 3, 0, 6, 8, 5, 1],
                           [3, 6, 4, 8, 2, 7, 9, 11, 0],
                           [1, 5, 4, 10, 6, 11, 8, 3, 9],
                           [7, 3, 10, 6, 4, 11, 0, 2, 9]],
               kinds: [.fixed, .free, .geared, .free, .free, .geared], drivers: [nil, nil, 1, nil, nil, 4],
               signs: [nil, nil, 1, nil, nil, -1],
               target: [0, 3, 7, 5, 1, 6], start: [0, 1, 5, 8, 8, 8],
               pins: [[0, 2, 5], [1, 6, 4], [2, 7, 5], [3, 5, 3], [4, 8, 7]], slack: 2, idea: .bigLock,
               note: "Six wheels, two gear trains: settle the seams one by one from the core."),
        // Authored 9 (practice, bigLock): 6 wheels of S 12, every wheel painted with all 12 hues; wheel 3 geared on
        // wheel 2 (−1), wheel 4 a fixed ring. Wheel 1 at 9 (pins (0, 4) +4, (0, 11) +2), wheel 2 at 2 (pin (1, 6)
        // +10) drags wheel 3 to 10 (pins (2, 2) +6, (3, 7) +9 against the ring), wheel 5 at 5 (pin (4, 10) +7 against
        // the ring). Turns +1 × 5, −1 × 4, +1 × 3: 12, the band's longest.
        recipe(sectors: 12,
               paintings: [[0, 7, 2, 9, 4, 11, 6, 1, 8, 3, 10, 5],
                           [9, 4, 7, 5, 1, 10, 3, 8, 0, 11, 6, 2],
                           [0, 6, 11, 2, 9, 3, 7, 1, 5, 10, 8, 4],
                           [8, 3, 1, 9, 6, 11, 2, 7, 4, 10, 0, 5],
                           [11, 2, 8, 0, 5, 10, 1, 7, 3, 6, 9, 4],
                           [1, 8, 2, 5, 11, 4, 7, 6, 0, 3, 10, 9]],
               kinds: [.fixed, .free, .free, .geared, .fixed, .free], drivers: [nil, nil, nil, 2, nil, nil],
               signs: [nil, nil, nil, -1, nil, nil],
               target: [0, 9, 2, 10, 0, 5], start: [0, 4, 6, 6, 0, 2],
               pins: [[0, 4, 4], [0, 11, 2], [1, 6, 10], [2, 2, 6], [3, 7, 9], [4, 10, 7]], slack: 2,
               idea: .practice,
               note: "Twelve sectors and long turns: plan each wheel's shorter way before turning."),
    ]

    /// An authored recipe; `pins` rows are `[seam, spoke, delta]`.
    private static func recipe(sectors: Int, paintings: [[Int]], kinds: [WheelKind], drivers: [Int?],
                               signs: [Int?], target: [Int], start: [Int], pins: [[Int]], slack: Int,
                               idea: LockIdea, note: String) -> LockRecipe {
        var list: [LockPin] = []
        for row in pins {
            precondition(row.count == 3, "an authored pin row is [seam, spoke, delta]")
            list.append(LockPin(seam: row[0], spoke: row[1], delta: row[2]))
        }
        return LockRecipe(sectors: sectors, paintings: paintings, kinds: kinds, drivers: drivers, signs: signs,
                          target: target, pins: list, start: start, slack: slack, idea: idea, note: note)
    }
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its fewest-turn witness, contrast, teaching tag and variety.
///
/// Invariants of a compiled entry: `turnCount == turns.count`, `openingSettings == 1`, the witness verifies on
/// `level` and `turnCount ≤ level.budget`. Cost: O(1) to create. Deterministic.
public struct LockCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the id is "gl-" and index + 1 in three digits).
    public let index: Int
    /// The band, 0 … 4.
    public let band: Int
    /// The checked level.
    public let level: GradientLocksmithLevel
    /// The one opening setting (every wheel's offset).
    public let target: LockOffsets
    /// The turns from the start to the target (free wheel by free wheel in wheel order, the shorter way).
    public let turns: [LockMove]
    /// The least turn count, `turns.count`.
    public let turnCount: Int
    /// The number of free wheels whose target offset differs from the start.
    public let changedWheels: Int
    /// The number of opening settings in the whole space (1 for every catalog level).
    public let openingSettings: Int
    /// The puzzle move from the target that closes the lock and the judgement's reason.
    public let contrast: LockContrast?
    /// The idea an authored level teaches; nil for generated levels.
    public let idea: LockIdea?
    /// The teaching note of an authored level; nil for generated levels.
    public let note: String?
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner`.
    public let variety: [String: Double]

    /// The entry of the given values, unchecked. Cost: O(1).
    public init(index: Int, band: Int, level: GradientLocksmithLevel, target: LockOffsets, turns: [LockMove],
                turnCount: Int, changedWheels: Int, openingSettings: Int, contrast: LockContrast?, idea: LockIdea?,
                note: String?, palette: String, variety: [String: Double]) {
        self.index = index
        self.band = band
        self.level = level
        self.target = target
        self.turns = turns
        self.turnCount = turnCount
        self.changedWheels = changedWheels
        self.openingSettings = openingSettings
        self.contrast = contrast
        self.idea = idea
        self.note = note
        self.palette = palette
        self.variety = variety
    }
}

/// The compiled catalog: id, seed, entries in catalog order and the rejection totals of the compilation.
public struct LockCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resource name in the module bundle: "GradientLocksmithCurriculum" with extension "json".
    public static let resourceName: String = "GradientLocksmithCurriculum"

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [LockCurriculumEntry]
    /// The rejected generated candidates by reason, summed over the compilation.
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1).
    public init(id: String, seed: UInt64, entries: [LockCurriculumEntry], rejections: [String: Int]) {
        self.id = id
        self.seed = seed
        self.entries = entries
        self.rejections = rejections
    }

    /// `CurriculumText.catalogDigest` of the id and, per entry in order, "<level fingerprint> <turnCount> <target>"
    /// (spec clarification 4; see the file header): 64 lowercase hex characters.
    ///
    /// Deterministic on every platform. Cost: O(entries · level size).
    public var digest: String {
        var lines: [String] = []
        lines.reserveCapacity(entries.count)
        for entry in entries { lines.append(Self.digestLine(entry)) }
        return CurriculumText.catalogDigest(id: id, lines: lines)
    }

    /// The digest line of `entry` (without its LF).
    static func digestLine(_ entry: LockCurriculumEntry) -> String {
        entry.level.fingerprint + " " + String(entry.turnCount) + " " + CurriculumText.joined(entry.target.wheels)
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

    /// Decodes and checks a stored catalog. Order: the shared document (unreadable → `resource`; schema →
    /// `schema(n)`; malformed fields or seed → `resource`); malformed entries or levels → `resource`; digest →
    /// `digest` (see the file header).
    ///
    /// Cost: O(size) plus one level decode per entry. Deterministic.
    /// - Throws: ``LockCurriculumError/resource``, ``LockCurriculumError/schema(_:)`` or
    ///   ``LockCurriculumError/digest``.
    public static func decode(_ data: Data) throws(LockCurriculumError) -> LockCurriculum {
        let document: CurriculumDocument<StoredEntry>
        switch CurriculumDocument<StoredEntry>.decoded(data, schema: schema) {
        case .success(let value): document = value
        case .failure(.resource): throw .resource
        case .failure(.schema(let found)): throw .schema(found)
        }
        var entries: [LockCurriculumEntry] = []
        entries.reserveCapacity(document.entries.count)
        for stored in document.entries { entries.append(try stored.entry()) }
        let catalog: LockCurriculum = LockCurriculum(id: document.id, seed: document.seedValue, entries: entries,
                                                     rejections: document.rejections)
        guard catalog.digest == document.digest else { throw .digest }
        return catalog
    }

    /// Loads and checks the bundled catalog `GradientLocksmithCurriculum.json` of the module.
    ///
    /// Cost: one file read (`CurriculumText.resourceData`) and ``decode(_:)``. Deterministic for a given resource.
    /// - Throws: ``LockCurriculumError/resource`` when the resource is missing or unreadable, else `decode`'s error.
    public static func load() throws(LockCurriculumError) -> LockCurriculum {
        try decode(try resourceBytes())
    }

    /// The raw bytes of the bundled resource (internal: the tests compare them with a canonical re-encoding).
    static func resourceBytes() throws(LockCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }

    /// The reason of a stored reason text `pin.<seam>.<spoke>` or `conflict.<seam>.<spoke>`, or nil when it does not
    /// parse (the inverse of the judgement digest's reason text for a non-nil reason). Canonical decimals only.
    static func reason(text: String) -> LockReason? {
        let parts: [Substring] = text.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3, let seam = CurriculumText.canonicalInteger(parts[1]),
              let spoke = CurriculumText.canonicalInteger(parts[2]) else { return nil }
        if parts[0] == "pin" { return .pinUnmet(seam: seam, spoke: spoke) }
        if parts[0] == "conflict" { return .conflict(seam: seam, spoke: spoke) }
        return nil
    }

    /// The stored reason text of `reason`: `pin.<seam>.<spoke>` or `conflict.<seam>.<spoke>`.
    static func reasonText(_ reason: LockReason) -> String {
        switch reason {
        case .pinUnmet(let seam, let spoke): return "pin.\(seam).\(spoke)"
        case .conflict(let seam, let spoke): return "conflict.\(seam).\(spoke)"
        }
    }

    /// The stored row of a move: `[wheel, direction]`.
    static func moveRow(_ move: LockMove) -> [Int] {
        [move.wheel, move.direction]
    }

    /// The move of a stored row, or nil when it is not `[wheel, direction]` with wheel ≥ 0 and direction ±1.
    static func move(row: [Int]) -> LockMove? {
        guard row.count == 2, row[0] >= 0, row[1] == 1 || row[1] == -1 else { return nil }
        return LockMove(wheel: row[0], direction: row[1])
    }

    // MARK: Stored form

    /// The stored contrast: the move row and the judgement digest's reason text.
    private struct StoredContrast: Codable, Sendable {
        let move: [Int]
        let reason: String
    }

    /// The stored entry; `level` is the level's own canonical JSON object.
    private struct StoredEntry: Codable, Sendable {
        let index: Int
        let band: Int
        let level: StoredJSONValue
        let target: [Int]
        let turns: [[Int]]
        let turnCount: Int
        let changedWheels: Int
        let openingSettings: Int
        let contrast: StoredContrast?
        let idea: String?
        let note: String?
        let palette: String
        let variety: [String: Double]

        init(_ entry: LockCurriculumEntry) {
            index = entry.index
            band = entry.band
            do {
                level = try JSONDecoder().decode(StoredJSONValue.self, from: entry.level.canonicalData())
            } catch {
                preconditionFailure("a level's own JSON always reads back: \(error)")
            }
            target = entry.target.wheels
            var rows: [[Int]] = []
            rows.reserveCapacity(entry.turns.count)
            for move in entry.turns { rows.append(LockCurriculum.moveRow(move)) }
            turns = rows
            turnCount = entry.turnCount
            changedWheels = entry.changedWheels
            openingSettings = entry.openingSettings
            if let contrast = entry.contrast {
                self.contrast = StoredContrast(move: LockCurriculum.moveRow(contrast.move),
                                               reason: LockCurriculum.reasonText(contrast.reason))
            } else {
                self.contrast = nil
            }
            idea = entry.idea?.rawValue
            note = entry.note
            palette = entry.palette
            variety = entry.variety
        }

        /// The entry, re-checking the level through its own decoder (its canonical bytes, amendment A5).
        func entry() throws(LockCurriculumError) -> LockCurriculumEntry {
            let levelData: Data
            do { levelData = try CanonicalJSON.data(level) } catch { throw .resource }
            let decoded: GradientLocksmithLevel
            do { decoded = try GradientLocksmithLevel.decode(levelData) } catch { throw .resource }
            var list: [LockMove] = []
            list.reserveCapacity(turns.count)
            for row in turns {
                guard let move = LockCurriculum.move(row: row) else { throw .resource }
                list.append(move)
            }
            guard turnCount == list.count else { throw .resource }
            var breaking: LockContrast? = nil
            if let contrast {
                guard let move = LockCurriculum.move(row: contrast.move),
                      let reason = LockCurriculum.reason(text: contrast.reason) else { throw .resource }
                breaking = LockContrast(move: move, reason: reason)
            }
            var tag: LockIdea? = nil
            if let idea {
                guard let known = LockIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            return LockCurriculumEntry(
                index: index, band: band, level: decoded, target: LockOffsets(wheels: target), turns: list,
                turnCount: turnCount, changedWheels: changedWheels, openingSettings: openingSettings,
                contrast: breaking, idea: tag, note: note, palette: palette, variety: variety)
        }
    }
}
