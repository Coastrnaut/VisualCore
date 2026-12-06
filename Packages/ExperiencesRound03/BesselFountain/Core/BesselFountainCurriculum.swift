// BesselFountainCurriculum — feature R03-G07-03 T-R03G0703-013 (agent C) (FR-R03G0703-001 … 003, 008 … 012;
// SC-R03G0703-004, 005, 007; clarifications 1 … 5 and the second-pass session; research D4, D5, D7, D8; plan
// amendment A3; contracts/curriculum.md). The curriculum of Bessel Fountain: the teaching ideas, the recipes (authored
// and generated levels are both built from a recipe by `BesselFountainCompiler`), the five band shapes, the manifest
// (id, seed, shapes, 10 authored recipes), the compiled catalog of 100 entries, its digest and its stored JSON
// resource. Tests: T-R03G0703-012 (`BesselFountainCurriculumTests`).
//
// Manifest ranges (checked in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64
// characters (`manifest("id")`); exactly 5 shapes (`manifest("shapes")`); exactly 10 authored recipes
// (`manifest("authored")`); per shape, in band order (`shape(band:reason:)`, reason the field name): name 1 … 32
// characters, rings non-empty with each 8, 12 or 16, slots within 1 … 4, adjustable within 1 … 4, full within 0 … 4,
// modes within 2 … 5 (exactly 1 … 1 when full is 0 … 0), fixed within 0 … 3 with adjustable + fixed able to meet the
// slot bounds (lower bounds summed at most the slots' upper bound, upper bounds summed at least its lower bound;
// "fixed"), limit within 1 … 3, crowns within 1 … 17, halfWidth within 1 … 32 (units of 32 height steps), lids within
// 0 … 8, moves within 1 … 32, slack 0 … 10, attempts 1 … 10,000 (ranges through `CurriculumText.isWithin`); per
// authored recipe, in order (`recipe(index:reason:)`): the level initializer's checks through
// `BesselFountainCompiler.level(from:id:budget:)` with id "bf-key" and budget 60 (reason the refused field's reason
// code, e.g. "r3-g07.crown"; "r3-g07.start" when the start already rises), the target a board of the level
// (`BesselFountainPuzzle.isBoard`) that the judgement raises ("target"), the start other than the target ("start"),
// slack 0 … 10, an idea, and a note of 1 … 80 characters. Whether an authored level is fair (one raising setting, a
// certificate, a contrast, a verifying witness) is the compiler's acceptance check (`compileBand` refuses the whole
// band with `recipe(index:reason:)` and the rejection key).
//
// Stored form (schema 1, research D5): the shared `CurriculumDocument` encoded with `CanonicalJSON.encoder`
// (`.sortedKeys`, no whitespace) plus one LF; keys `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16
// lowercase hex digits). An entry holds `band`, `changedSlots`, `contrast` ({move, reason}: the move as
// `[slot, dial, direction]` with dial "mode" or "level", and the judgement digest's reason text `crown.<ring>` or
// `lid.<lid>.<ring>`, amendment A3; absent when nil), `idea` (absent when nil), `index`, `level` (the level's own
// canonical JSON object as a `StoredJSONValue`, so its fingerprint survives a round trip), `note` (absent when nil),
// `palette`, `raisingSettings`, `steps` (rows `[slot, dial, direction]`, direction ±1), `target` (rows
// `[mode, level]`, one per slot) and `variety` (JSON numbers); the step count is the steps' count. The digest is
// `CurriculumText.catalogDigest` (SHA-256 hex of "<id>\n" then one line per entry) with the lines
// "<fingerprint> <stepCount> <target>", the target as its terms "<mode>.<level>" slot by slot joined by "," (spec
// clarification 4). Decode order: the document (`CurriculumDocument.decoded`: unreadable JSON or no schema →
// `resource`; schema other than 1 → `schema(n)`; a missing or mistyped field or a seed that is not the canonical 16
// hex digits → `resource`); then per entry a level the level decoder refuses, an unknown idea, a step or contrast row
// that is not [slot ≥ 0, "mode" or "level", ±1], a target row that is not [mode, level], or a reason text that does
// not parse → `resource`; a stored digest that differs from the recomputed one → `digest`. Integers and fixed strings
// only; no clock, no random source. Modelled on Gradient Locksmith's curriculum (R03-G06-03).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum (spec "Ideas"), introduced in this order: band 1 `oneCrown`, `lower`; band 2
/// `twoSlots`, `lid`; band 3 `modeDial`, `fixedSlot`; band 4 `pumpBinds`, `trough`; band 5 `wideBasin`.
///
/// `practice` tags an authored level that repeats its band's ideas with a harder start. Stored as the raw value.
/// Cost: O(1). Deterministic.
public enum FountainIdea: String, Sendable, Codable, CaseIterable {
    /// The crest must pass a crown (every level uses it).
    case oneCrown
    /// The witness turns a level dial by −1.
    case lower
    /// Two or more adjustable slots.
    case twoSlots
    /// At least one lid.
    case lid
    /// A full slot (its mode dial turns).
    case modeDial
    /// A fixed slot.
    case fixedSlot
    /// A pump below Σ L over the adjustable slots plus Σ |level| of the fixed slots.
    case pumpBinds
    /// A crown whose high is below 0.
    case trough
    /// 16 rings or 4 slots.
    case wideBasin
    /// An authored level that practises its band's ideas with a harder start.
    case practice
}

/// The recipe of a level: everything but its id and budget, which the compiler sets (research D2, D7).
///
/// One entry per slot in `kinds`, `modes`, `target` and `start`; `modes` strictly increasing in 1 … 5 (one mode for
/// fixed and amplitude slots, 2 … 5 for full slots); `target` is the hidden raising setting and `start` the level's
/// start (a fixed slot's target equals its start); `crowns` are sorted by ring and `lids` by (first, last). Checked by
/// ``FountainCurriculumManifest/init(id:seed:shapes:authored:)`` for authored recipes and by the level initializer
/// when the compiler builds it. Cost: O(1) to create. Deterministic.
public struct FountainRecipe: Sendable, Equatable {
    /// The ring count R: 8, 12 or 16.
    public let rings: Int
    /// The level limit L, 1 … 3.
    public let limit: Int
    /// The pump P, 1 … 12.
    public let pump: Int
    /// The kind of every slot, 1 … 4 slots.
    public let kinds: [SlotKind]
    /// The allowed modes of every slot, strictly increasing in 1 … 5.
    public let modes: [[Int]]
    /// The hidden raising setting: every slot's (mode, level); a fixed slot's equals its start.
    public let target: [DrumTerm]
    /// The start setting: every slot's (mode, level).
    public let start: [DrumTerm]
    /// The crowns, sorted by ring, one per ring.
    public let crowns: [FountainCrown]
    /// The lids, sorted by (first, last).
    public let lids: [FountainLid]
    /// The extra moves of the budget: budget = min(60, steps + slack), slack 0 … 10.
    public let slack: Int
    /// The idea an authored level teaches; nil for generated recipes.
    public let idea: FountainIdea?
    /// The one-line teaching note of an authored level (1 … 80 characters); nil for generated recipes.
    public let note: String?

    /// The recipe of the given values, unchecked. Cost: O(1).
    public init(rings: Int, limit: Int, pump: Int, kinds: [SlotKind], modes: [[Int]], target: [DrumTerm],
                start: [DrumTerm], crowns: [FountainCrown], lids: [FountainLid], slack: Int, idea: FountainIdea?,
                note: String?) {
        self.rings = rings
        self.limit = limit
        self.pump = pump
        self.kinds = kinds
        self.modes = modes
        self.target = target
        self.start = start
        self.crowns = crowns
        self.lids = lids
        self.slack = slack
        self.idea = idea
        self.note = note
    }
}

/// The shape of a difficulty band: what its generated levels may contain (spec "Band shapes", research D2, D6).
///
/// Ranges (checked by the manifest): see the file header. Cost: O(1) to create. Deterministic.
public struct FountainBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The ring counts a level may draw, non-empty, each 8, 12 or 16.
    public let rings: [Int]
    /// The slot count range, within 1 … 4.
    public let slots: ClosedRange<Int>
    /// The adjustable (amplitude and full) slot count range, within 1 … 4.
    public let adjustable: ClosedRange<Int>
    /// The full slot count range, within 0 … 4.
    public let full: ClosedRange<Int>
    /// The mode count range of a full slot, within 2 … 5 (exactly 1 … 1 when `full` is 0 … 0).
    public let modes: ClosedRange<Int>
    /// The fixed slot count range, within 0 … 3.
    public let fixed: ClosedRange<Int>
    /// The level limit range, within 1 … 3.
    public let limit: ClosedRange<Int>
    /// Whether the pump binds (below Σ L over the adjustable slots plus the fixed levels; bands 4–5).
    public let binds: Bool
    /// The crown count range, within 1 … 17.
    public let crowns: ClosedRange<Int>
    /// The crown half-width range in units of 32 height steps, within 1 … 32.
    public let halfWidth: ClosedRange<Int>
    /// The lid count range, within 0 … 8.
    public let lids: ClosedRange<Int>
    /// The step range of generated levels, within 1 … 32.
    public let moves: ClosedRange<Int>
    /// The extra moves of each level's budget, 0 … 10.
    public let slack: Int
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(1).
    public init(name: String, rings: [Int], slots: ClosedRange<Int>, adjustable: ClosedRange<Int>,
                full: ClosedRange<Int>, modes: ClosedRange<Int>, fixed: ClosedRange<Int>, limit: ClosedRange<Int>,
                binds: Bool, crowns: ClosedRange<Int>, halfWidth: ClosedRange<Int>, lids: ClosedRange<Int>,
                moves: ClosedRange<Int>, slack: Int, attempts: Int) {
        self.name = name
        self.rings = rings
        self.slots = slots
        self.adjustable = adjustable
        self.full = full
        self.modes = modes
        self.fixed = fixed
        self.limit = limit
        self.binds = binds
        self.crowns = crowns
        self.halfWidth = halfWidth
        self.lids = lids
        self.moves = moves
        self.slack = slack
        self.attempts = attempts
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g07.curriculum`.
public enum FountainCurriculumError: ReasonCodedError, Sendable, Equatable {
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

    /// The stable reason code of every refusal: "r3-g07.curriculum". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g07.curriculum" }
}

/// The manifest problems of `CurriculumManifestCheck` and the band-fill failures, carried by the existing `manifest`,
/// `shape`, `recipe` and `exhausted` cases.
extension FountainCurriculumError: CurriculumFillFailure {}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
public struct FountainCurriculumManifest: Sendable, Equatable {
    /// Levels per band: 20.
    public static let perBand: Int = 20
    /// Authored levels at the start of each band: 2.
    public static let authoredPerBand: Int = 2
    /// The number of bands: 5.
    public static let bandCount: Int = 5
    /// The longest teaching note: 80 characters.
    public static let maxNoteLength: Int = 80
    /// The id an authored recipe is checked with: "bf-key".
    static let keyID: String = "bf-key"
    /// The budget an authored recipe is checked with: 60.
    static let keyBudget: Int = 60

    /// The catalog id, a lowercase slug.
    public let id: String
    /// The seed every generated level derives from (any 64-bit value).
    public let seed: UInt64
    /// The 5 band shapes in band order.
    public let shapes: [FountainBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [FountainRecipe]

    /// A checked manifest (see the file header for the ranges and order).
    ///
    /// Cost: O(shapes + recipes · level checks), each a level build, one board check and one judgement.
    /// Deterministic.
    /// - Throws: the first ``FountainCurriculumError`` (`manifest`, `shape` or `recipe`) in the validation order.
    public init(id: String, seed: UInt64, shapes: [FountainBandShape],
                authored: [FountainRecipe]) throws(FountainCurriculumError) {
        guard CurriculumText.isSlug(id, maxLength: BesselFountainLevel.maxIDLength) else {
            throw .manifest("id")
        }
        try CurriculumManifestCheck.validate(
            shapes: shapes, authored: authored, bandCount: Self.bandCount, authoredPerBand: Self.authoredPerBand,
            as: FountainCurriculumError.self, shapeProblem: Self.shapeProblem, recipeProblem: Self.recipeProblem)
        self.id = id
        self.seed = seed
        self.shapes = shapes
        self.authored = authored
    }

    // MARK: Validation

    /// The first out-of-range field of `shape`, or nil.
    private static func shapeProblem(_ shape: FountainBandShape) -> String? {
        if shape.name.isEmpty || shape.name.count > 32 { return "name" }
        if shape.rings.isEmpty { return "rings" }
        for rings in shape.rings where !DrumModes.ringCounts.contains(rings) { return "rings" }
        if !CurriculumText.isWithin(shape.slots, BesselFountainLevel.slotRange) { return "slots" }
        if !CurriculumText.isWithin(shape.adjustable, 1...4) { return "adjustable" }
        if !CurriculumText.isWithin(shape.full, 0...4) { return "full" }
        let modeBounds: ClosedRange<Int> = shape.full == 0...0 ? 1...1 : 2...5
        if !CurriculumText.isWithin(shape.modes, modeBounds) { return "modes" }
        if !CurriculumText.isWithin(shape.fixed, 0...3)
            || shape.adjustable.lowerBound + shape.fixed.lowerBound > shape.slots.upperBound
            || shape.adjustable.upperBound + shape.fixed.upperBound < shape.slots.lowerBound {
            return "fixed"
        }
        if !CurriculumText.isWithin(shape.limit, BesselFountainLevel.limitRange) { return "limit" }
        if !CurriculumText.isWithin(shape.crowns, 1...17) { return "crowns" }
        if !CurriculumText.isWithin(shape.halfWidth, 1...32) { return "halfWidth" }
        if !CurriculumText.isWithin(shape.lids, 0...BesselFountainLevel.lidLimit) { return "lids" }
        if !CurriculumText.isWithin(shape.moves, 1...32) { return "moves" }
        if !(0...10).contains(shape.slack) { return "slack" }
        if !(1...10_000).contains(shape.attempts) { return "attempts" }
        return nil
    }

    /// The first refused part of an authored recipe, or nil.
    private static func recipeProblem(_ recipe: FountainRecipe) -> String? {
        let level: BesselFountainLevel
        do throws(BesselFountainError) {
            level = try BesselFountainCompiler.level(from: recipe, id: keyID, budget: keyBudget)
        } catch {
            return error.reasonCode
        }
        let target: FountainSetting = FountainSetting(slots: recipe.target)
        if !BesselFountainPuzzle(level: level).isBoard(target)
            || !BesselFountainBasin.judge(level, setting: target).rises {
            return "target"
        }
        if recipe.start == recipe.target { return "start" }
        if !(0...10).contains(recipe.slack) { return "slack" }
        if recipe.idea == nil { return "idea" }
        guard let note = recipe.note, !note.isEmpty, note.count <= maxNoteLength else { return "note" }
        return nil
    }
}

// MARK: - The standard manifest

extension FountainCurriculumManifest {
    /// The standard curriculum: id "bessel-fountain", seed 0x4245_5353_454C_464E ("BESSELFN"), the band table of spec
    /// clarification 2 (unchanged by the planning probe of research D6; half-widths of the second pass in units of 32)
    /// and the 10 authored teaching recipes of research D7.
    ///
    /// Built once; a refusal would be a programming error (the manifest tests prove it valid). Deterministic.
    public static let standard: FountainCurriculumManifest = {
        do {
            return try FountainCurriculumManifest(id: "bessel-fountain", seed: 0x4245_5353_454C_464E,
                                                  shapes: standardShapes, authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The 5 band shapes of the spec table, 2,000 attempts per generated level (tuned by the lead, T-R03G0703-014).
    static let standardShapes: [FountainBandShape] = [
        FountainBandShape(name: "one-crown", rings: [8], slots: 1...1, adjustable: 1...1, full: 0...0, modes: 1...1,
                          fixed: 0...0, limit: 1...2, binds: false, crowns: 1...2, halfWidth: 4...12, lids: 0...0,
                          moves: 1...3, slack: 4, attempts: 2_000),
        FountainBandShape(name: "two-slots", rings: [8], slots: 2...2, adjustable: 2...2, full: 0...0, modes: 1...1,
                          fixed: 0...0, limit: 2...2, binds: false, crowns: 2...3, halfWidth: 4...12, lids: 0...1,
                          moves: 2...5, slack: 3, attempts: 2_000),
        FountainBandShape(name: "mode-dials", rings: [8, 12], slots: 2...3, adjustable: 2...2, full: 1...1,
                          modes: 2...3, fixed: 0...1, limit: 2...2, binds: false, crowns: 2...4, halfWidth: 3...8,
                          lids: 1...2, moves: 3...7, slack: 3, attempts: 2_000),
        FountainBandShape(name: "binding-pump", rings: [12], slots: 3...3, adjustable: 2...3, full: 1...2,
                          modes: 2...4, fixed: 0...1, limit: 2...3, binds: true, crowns: 3...5, halfWidth: 2...6,
                          lids: 1...3, moves: 4...9, slack: 2, attempts: 2_000),
        FountainBandShape(name: "wide-basins", rings: [12, 16], slots: 3...4, adjustable: 3...3, full: 1...2,
                          modes: 2...5, fixed: 0...1, limit: 2...3, binds: true, crowns: 4...6, halfWidth: 2...6,
                          lids: 2...4, moves: 5...12, slack: 2, attempts: 2_000),
    ]

    /// The 10 authored recipes, 2 per band in band order (spec "Ideas", research D7).
    ///
    /// Rows: `target` and `start` hold `[mode, level]` per slot, `crowns` `[ring, low, high]`, `lids`
    /// `[first, last, ceiling]`. Every crown is centred on the target's height at its ring with a half-width of the
    /// band's range (a multiple of 32); every lid lies over rings 0 … R − 1 with its ceiling above the target's highest
    /// height on its span. Adjustable mode lists are pairwise disjoint and full and fixed target levels nonzero (the
    /// generator's twin rules); bands 1–3 put crowns only where the target height is positive. Each recipe lies within
    /// its band's shape. Steps 1, 2 | 3, 4 | 4, 5 | 7, 7 | 8, 10; slack the band's slack. Each figure (one raising
    /// setting within the pump over the whole adjustable space, the steps, the ideas used) was cross-checked by an
    /// exhaustive enumeration over the drum table while drafting; the compiler's acceptance (solver count 1 and a
    /// certificate re-checked by `BesselFountainReplay.verifyCertificate`) is the proof.
    static let standardAuthored: [FountainRecipe] = [
        // Authored 0 (oneCrown): R 8, one amplitude slot of mode 1, L 1, P 1. One crown over ring 3 at 826 ± 256:
        // level +1 (826) passes it, 0 and −1 do not. One step, +1 (no −1 step: `lower` comes next).
        recipe(rings: 8, limit: 1, pump: 1, kinds: [.amplitude], modes: [[1]],
               target: [[1, 1]], start: [[1, 0]],
               crowns: [[3, 570, 1082]], lids: [], slack: 4, idea: .oneCrown,
               note: "Raise the one emitter a step until the crest passes through the glowing crown."),
        // Authored 1 (lower): R 8, one amplitude slot of mode 2, L 2, P 2. Mode 2 dips below 0 from ring 4 out, so
        // level −1 lifts ring 5 to 382 inside the crown 254 … 510 (−2 gives 764, +1 and +2 sink it). Start +1: two
        // −1 steps through 0.
        recipe(rings: 8, limit: 2, pump: 2, kinds: [.amplitude], modes: [[2]],
               target: [[2, -1]], start: [[2, 1]],
               crowns: [[5, 254, 510]], lids: [], slack: 4, idea: .lower,
               note: "Turn the level below zero: the sunken mode lifts the outer rings into the crown."),
        // Authored 2 (twoSlots): R 8, amplitude slots of modes 1 and 3, L 2, P 4 (free). Crowns over ring 1
        // (2,493 ± 384) and ring 5 (444 ± 384) admit only (1, +1) with (3, +2) of the 25 settings; dropping the ring 5
        // crown leaves 2. From the flat basin: three +1 steps.
        recipe(rings: 8, limit: 2, pump: 4, kinds: [.amplitude, .amplitude], modes: [[1], [3]],
               target: [[1, 1], [3, 2]], start: [[1, 0], [3, 0]],
               crowns: [[1, 2109, 2877], [5, 60, 828]], lids: [], slack: 3, idea: .twoSlots,
               note: "Two emitters add their waves: set both so the crest meets each crown at once."),
        // Authored 3 (lid): the slots of authored 2 at target (1, −1), (3, +2). The start (1, +1), (3, 0) passes both
        // crowns (ring 0 1,024 ± 384, ring 7 356 ± 384) but touches the lid over rings 1 … 2 (ceiling 619, target
        // 491); without the lid 4 settings rise. Steps −1, −1 (slot 0), +1, +1 (slot 1).
        recipe(rings: 8, limit: 2, pump: 4, kinds: [.amplitude, .amplitude], modes: [[1], [3]],
               target: [[1, -1], [3, 2]], start: [[1, 1], [3, 0]],
               crowns: [[0, 640, 1408], [7, -28, 740]], lids: [[1, 2, 619]], slack: 3, idea: .lid,
               note: "A dark lid caps the inner rings: keep the crest below it while the crowns hold."),
        // Authored 4 (modeDial): R 8, an amplitude slot of mode 1 and a full slot of modes 2 and 4, L 2, P 4 (free).
        // Crowns over rings 0 (1,024 ± 256) and 1 (811 ± 256), a lid over ring 2 (ceiling 442, target 250); without
        // the lid 4 settings rise. Steps: slot 0 −1, slot 1 mode 4 → 2, slot 0 −1, slot 1 +1.
        recipe(rings: 8, limit: 2, pump: 4, kinds: [.amplitude, .full], modes: [[1], [2, 4]],
               target: [[1, -1], [2, 2]], start: [[1, 1], [4, 1]],
               crowns: [[0, 768, 1280], [1, 555, 1067]], lids: [[2, 2, 442]], slack: 3, idea: .modeDial,
               note: "The mode dial changes an emitter's ring pattern: pick the mode, then the level."),
        // Authored 5 (fixedSlot): R 12, an amplitude slot of mode 2, a full slot of modes 1 and 4 and a fixed slot at
        // (3, +1); L 2, P 5 (free: 2 + 2 + 1). Crowns over rings 5, 6, 7 (267, 665, 1,079 ± 256), a lid over rings
        // 10 … 11 (ceiling 1,294). Steps: slot 1 mode 4 → 1 and +1, slot 0 −1, −1, slot 1 +1.
        recipe(rings: 12, limit: 2, pump: 5, kinds: [.amplitude, .full, .fixed], modes: [[2], [1, 4], [3]],
               target: [[2, -2], [1, 1], [3, 1]], start: [[2, 0], [4, -1], [3, 1]],
               crowns: [[5, 11, 523], [6, 409, 921], [7, 823, 1335]], lids: [[10, 11, 1294]], slack: 3,
               idea: .fixedSlot,
               note: "One emitter never turns: its wave is always there, so set the others around it."),
        // Authored 6 (pumpBinds): R 12, amplitude slots of modes 1 and 5 around a full slot of modes 2 and 4, L 2,
        // P 4 < 6. Crowns over rings 2, 4, 8 (2,741, 1,866, 270 ± 192), a lid over rings 10 … 11 (ceiling 419). With a
        // pump of 6 the setting (1, +1), (2, +2), (5, −2) would rise too; P 4 leaves only the target. No crown sits
        // below 0 (`trough` comes next). 7 steps.
        recipe(rings: 12, limit: 2, pump: 4, kinds: [.amplitude, .full, .amplitude], modes: [[1], [2, 4], [5]],
               target: [[1, 2], [2, 1], [5, 1]], start: [[1, -1], [4, -1], [5, 2]],
               crowns: [[2, 2549, 2933], [4, 1674, 2058], [8, 78, 462]], lids: [[10, 11, 419]], slack: 2,
               idea: .pumpBinds,
               note: "The pump cannot feed every emitter at once: spend it where the crowns need it."),
        // Authored 7 (trough): R 12, an amplitude slot of mode 4, a full slot of modes 1 and 3 and a fixed slot at
        // (2, −2); L 3, P 5 < 8. Crowns over rings 0 and 1 (1,024 and 654 ± 192) and the trough over ring 3
        // (−746 ± 192, high −554), a lid over rings 9 … 10 (ceiling 1,284); without the trough 3 settings rise.
        // 7 steps.
        recipe(rings: 12, limit: 3, pump: 5, kinds: [.amplitude, .full, .fixed], modes: [[4], [1, 3], [2]],
               target: [[4, 2], [1, 1], [2, -2]], start: [[4, -2], [3, -1], [2, -2]],
               crowns: [[0, 832, 1216], [1, 462, 846], [3, -938, -554]], lids: [[9, 10, 1284]], slack: 2,
               idea: .trough,
               note: "A crown below the water line asks for a trough: sink the crest through it."),
        // Authored 8 (wideBasin): R 16, an amplitude slot of mode 1 and full slots of modes 2, 4 and 3, 5; L 2, P 4
        // < 6. Crowns over rings 6, 11, 12, 13 (1,118, 796, 672, 312 ± 192), lids over ring 5 (ceiling 1,990) and
        // ring 14 (ceiling 245). With a pump of 6 a second setting rises. 8 steps.
        recipe(rings: 16, limit: 2, pump: 4, kinds: [.amplitude, .full, .full], modes: [[1], [2, 4], [3, 5]],
               target: [[1, 1], [4, -1], [5, -2]], start: [[1, -1], [2, 0], [3, 1]],
               crowns: [[6, 926, 1310], [11, 604, 988], [12, 480, 864], [13, 120, 504]],
               lids: [[5, 5, 1990], [14, 14, 245]], slack: 2, idea: .wideBasin,
               note: "Sixteen rings make a wide basin: read the crowns from the jet out to the rim."),
        // Authored 9 (practice, wideBasin): R 12 with 4 slots: amplitude slots of modes 1 and 5, a full slot of modes
        // 2 and 4 and a fixed slot at (3, +2); L 2, P 7 < 8. Crowns over rings 2, 4, 7, 9 (2,624, 2,294, 234, 1,463
        // ± 192), lids over rings 0 … 1 (ceiling 1,636) and ring 5 (ceiling 1,036); without the lids, or with a pump
        // of 8, 2 settings rise. 10 steps.
        recipe(rings: 12, limit: 2, pump: 7, kinds: [.amplitude, .full, .amplitude, .fixed],
               modes: [[1], [2, 4], [5], [3]],
               target: [[1, 2], [4, -2], [5, -1], [3, 2]], start: [[1, -1], [2, 2], [5, 1], [3, 2]],
               crowns: [[2, 2432, 2816], [4, 2102, 2486], [7, 42, 426], [9, 1271, 1655]],
               lids: [[0, 1, 1636], [5, 5, 1036]], slack: 2, idea: .practice,
               note: "Four emitters, one fixed, a tight pump: plan the long way round before turning."),
    ]

    /// An authored recipe; `target` and `start` rows are `[mode, level]`, `crowns` rows `[ring, low, high]` and
    /// `lids` rows `[first, last, ceiling]`.
    private static func recipe(rings: Int, limit: Int, pump: Int, kinds: [SlotKind], modes: [[Int]],
                               target: [[Int]], start: [[Int]], crowns: [[Int]], lids: [[Int]], slack: Int,
                               idea: FountainIdea, note: String) -> FountainRecipe {
        var targetTerms: [DrumTerm] = []
        for row in target {
            precondition(row.count == 2, "an authored term row is [mode, level]")
            targetTerms.append(DrumTerm(mode: row[0], level: row[1]))
        }
        var startTerms: [DrumTerm] = []
        for row in start {
            precondition(row.count == 2, "an authored term row is [mode, level]")
            startTerms.append(DrumTerm(mode: row[0], level: row[1]))
        }
        var crownList: [FountainCrown] = []
        for row in crowns {
            precondition(row.count == 3, "an authored crown row is [ring, low, high]")
            crownList.append(FountainCrown(ring: row[0], low: row[1], high: row[2]))
        }
        var lidList: [FountainLid] = []
        for row in lids {
            precondition(row.count == 3, "an authored lid row is [first, last, ceiling]")
            lidList.append(FountainLid(first: row[0], last: row[1], ceiling: row[2]))
        }
        return FountainRecipe(rings: rings, limit: limit, pump: pump, kinds: kinds, modes: modes,
                              target: targetTerms, start: startTerms, crowns: crownList, lids: lidList, slack: slack,
                              idea: idea, note: note)
    }
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its fewest-step witness, contrast, teaching tag and variety.
///
/// Invariants of a compiled entry: `stepCount == steps.count`, `raisingSettings == 1`, the witness verifies on
/// `level` and `stepCount ≤ level.budget`. Cost: O(1) to create. Deterministic.
public struct FountainCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the id is "bf-" and index + 1 in three digits).
    public let index: Int
    /// The band, 0 … 4.
    public let band: Int
    /// The checked level.
    public let level: BesselFountainLevel
    /// The one raising setting (every slot's term).
    public let target: FountainSetting
    /// The steps from the start to the target in the solver's pump-safe order.
    public let steps: [FountainMove]
    /// The least step count, `steps.count`.
    public let stepCount: Int
    /// The number of adjustable slots whose target term differs from the start.
    public let changedSlots: Int
    /// The number of raising settings within the pump in the whole space (1 for every catalog level).
    public let raisingSettings: Int
    /// The puzzle move from the target after which the fountain does not rise, and the judgement's reason.
    public let contrast: FountainContrast?
    /// The idea an authored level teaches; nil for generated levels.
    public let idea: FountainIdea?
    /// The teaching note of an authored level; nil for generated levels.
    public let note: String?
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner`.
    public let variety: [String: Double]

    /// The entry of the given values, unchecked. Cost: O(1).
    public init(index: Int, band: Int, level: BesselFountainLevel, target: FountainSetting, steps: [FountainMove],
                stepCount: Int, changedSlots: Int, raisingSettings: Int, contrast: FountainContrast?,
                idea: FountainIdea?, note: String?, palette: String, variety: [String: Double]) {
        self.index = index
        self.band = band
        self.level = level
        self.target = target
        self.steps = steps
        self.stepCount = stepCount
        self.changedSlots = changedSlots
        self.raisingSettings = raisingSettings
        self.contrast = contrast
        self.idea = idea
        self.note = note
        self.palette = palette
        self.variety = variety
    }
}

/// The compiled catalog: id, seed, entries in catalog order and the rejection totals of the compilation.
public struct FountainCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resource name in the module bundle: "BesselFountainCurriculum" with extension "json".
    public static let resourceName: String = "BesselFountainCurriculum"

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [FountainCurriculumEntry]
    /// The rejected generated candidates by reason, summed over the compilation.
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1).
    public init(id: String, seed: UInt64, entries: [FountainCurriculumEntry], rejections: [String: Int]) {
        self.id = id
        self.seed = seed
        self.entries = entries
        self.rejections = rejections
    }

    /// `CurriculumText.catalogDigest` of the id and, per entry in order, "<level fingerprint> <stepCount> <target>"
    /// (spec clarification 4; see the file header): 64 lowercase hex characters.
    ///
    /// Deterministic on every platform. Cost: O(entries · level size).
    public var digest: String {
        CurriculumText.catalogDigest(id: id, entries: entries, line: Self.digestLine)
    }

    /// The digest line of `entry` (without its LF).
    static func digestLine(_ entry: FountainCurriculumEntry) -> String {
        entry.level.fingerprint + " " + String(entry.stepCount) + " " + termsText(entry.target)
    }

    /// The target's terms "<mode>.<level>" slot by slot joined by ",", e.g. "2.-1,4.2".
    static func termsText(_ setting: FountainSetting) -> String {
        var parts: [String] = []
        parts.reserveCapacity(setting.slots.count)
        for term in setting.slots { parts.append(String(term.mode) + "." + String(term.level)) }
        return parts.joined(separator: ",")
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
    /// - Throws: ``FountainCurriculumError/resource``, ``FountainCurriculumError/schema(_:)`` or
    ///   ``FountainCurriculumError/digest``.
    public static func decode(_ data: Data) throws(FountainCurriculumError) -> FountainCurriculum {
        let document: CurriculumDocument<StoredEntry>
        switch CurriculumDocument<StoredEntry>.decoded(data, schema: schema) {
        case .success(let value): document = value
        case .failure(.resource): throw .resource
        case .failure(.schema(let found)): throw .schema(found)
        }
        var entries: [FountainCurriculumEntry] = []
        entries.reserveCapacity(document.entries.count)
        for stored in document.entries { entries.append(try stored.entry()) }
        let catalog: FountainCurriculum = FountainCurriculum(id: document.id, seed: document.seedValue,
                                                             entries: entries, rejections: document.rejections)
        guard catalog.digest == document.digest else { throw .digest }
        return catalog
    }

    /// Loads and checks the bundled catalog `BesselFountainCurriculum.json` of the module.
    ///
    /// Cost: one file read (`CurriculumText.resourceData`) and ``decode(_:)``. Deterministic for a given resource.
    /// - Throws: ``FountainCurriculumError/resource`` when the resource is missing or unreadable, else `decode`'s
    ///   error.
    public static func load() throws(FountainCurriculumError) -> FountainCurriculum {
        try decode(try resourceBytes())
    }

    /// The raw bytes of the bundled resource (internal: the tests compare them with a canonical re-encoding).
    static func resourceBytes() throws(FountainCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }

    /// The reason of a stored reason text `crown.<ring>` or `lid.<lid>.<ring>`, or nil when it does not parse (the
    /// inverse of the judgement digest's reason text for a non-nil reason, amendment A3). Canonical decimals only.
    static func reason(text: String) -> FountainReason? {
        let parts: [Substring] = text.split(separator: ".", omittingEmptySubsequences: false)
        if parts.count == 2, parts[0] == "crown", let ring = CurriculumText.canonicalInteger(parts[1]) {
            return .crownUnmet(ring: ring)
        }
        if parts.count == 3, parts[0] == "lid", let lid = CurriculumText.canonicalInteger(parts[1]),
           let ring = CurriculumText.canonicalInteger(parts[2]) {
            return .lidContact(lid: lid, ring: ring)
        }
        return nil
    }

    /// The stored reason text of `reason`: `crown.<ring>` or `lid.<lid>.<ring>`.
    static func reasonText(_ reason: FountainReason) -> String {
        switch reason {
        case .crownUnmet(let ring): return "crown.\(ring)"
        case .lidContact(let lid, let ring): return "lid.\(lid).\(ring)"
        }
    }

    /// The move of a stored row's parts, or nil unless slot ≥ 0, dial "mode" or "level" and direction ±1.
    static func move(slot: Int, dial: String, direction: Int) -> FountainMove? {
        guard slot >= 0, let known = FountainDial(rawValue: dial), direction == 1 || direction == -1 else {
            return nil
        }
        return FountainMove(slot: slot, dial: known, direction: direction)
    }

    // MARK: Stored form

    /// A stored move row `[slot, dial, direction]` (an array of an integer, a string and an integer).
    struct StoredMove: Codable, Sendable, Equatable {
        let slot: Int
        let dial: String
        let direction: Int

        init(_ move: FountainMove) {
            slot = move.slot
            dial = move.dial.rawValue
            direction = move.direction
        }

        init(from decoder: any Decoder) throws {
            var row: any UnkeyedDecodingContainer = try decoder.unkeyedContainer()
            slot = try row.decode(Int.self)
            dial = try row.decode(String.self)
            direction = try row.decode(Int.self)
            guard row.isAtEnd else {
                throw DecodingError.dataCorrupted(
                    DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "a move row has 3 parts"))
            }
        }

        func encode(to encoder: any Encoder) throws {
            var row: any UnkeyedEncodingContainer = encoder.unkeyedContainer()
            try row.encode(slot)
            try row.encode(dial)
            try row.encode(direction)
        }

        /// The checked move, or nil (see ``FountainCurriculum/move(slot:dial:direction:)``).
        var value: FountainMove? {
            FountainCurriculum.move(slot: slot, dial: dial, direction: direction)
        }
    }

    /// The stored contrast: the move row and the judgement digest's reason text.
    private struct StoredContrast: Codable, Sendable {
        let move: StoredMove
        let reason: String
    }

    /// The stored entry; `level` is the level's own canonical JSON object.
    private struct StoredEntry: Codable, Sendable {
        let index: Int
        let band: Int
        let level: StoredJSONValue
        let target: [[Int]]
        let steps: [StoredMove]
        let changedSlots: Int
        let raisingSettings: Int
        let contrast: StoredContrast?
        let idea: String?
        let note: String?
        let palette: String
        let variety: [String: Double]

        init(_ entry: FountainCurriculumEntry) {
            index = entry.index
            band = entry.band
            level = StoredJSONValue(trustedJSON: entry.level.canonicalData())
            var rows: [[Int]] = []
            rows.reserveCapacity(entry.target.slots.count)
            for term in entry.target.slots { rows.append([term.mode, term.level]) }
            target = rows
            var moves: [StoredMove] = []
            moves.reserveCapacity(entry.steps.count)
            for move in entry.steps { moves.append(StoredMove(move)) }
            steps = moves
            changedSlots = entry.changedSlots
            raisingSettings = entry.raisingSettings
            if let contrast = entry.contrast {
                self.contrast = StoredContrast(move: StoredMove(contrast.move),
                                               reason: FountainCurriculum.reasonText(contrast.reason))
            } else {
                self.contrast = nil
            }
            idea = entry.idea?.rawValue
            note = entry.note
            palette = entry.palette
            variety = entry.variety
        }

        /// The entry, re-checking the level through its own decoder (its canonical bytes).
        func entry() throws(FountainCurriculumError) -> FountainCurriculumEntry {
            let levelData: Data
            do { levelData = try CanonicalJSON.data(level) } catch { throw .resource }
            let decoded: BesselFountainLevel
            do { decoded = try BesselFountainLevel.decode(levelData) } catch { throw .resource }
            var terms: [DrumTerm] = []
            terms.reserveCapacity(target.count)
            for row in target {
                guard row.count == 2 else { throw .resource }
                terms.append(DrumTerm(mode: row[0], level: row[1]))
            }
            var list: [FountainMove] = []
            list.reserveCapacity(steps.count)
            for row in steps {
                guard let move = row.value else { throw .resource }
                list.append(move)
            }
            var breaking: FountainContrast? = nil
            if let contrast {
                guard let move = contrast.move.value,
                      let reason = FountainCurriculum.reason(text: contrast.reason) else { throw .resource }
                breaking = FountainContrast(move: move, reason: reason)
            }
            var tag: FountainIdea? = nil
            if let idea {
                guard let known = FountainIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            return FountainCurriculumEntry(
                index: index, band: band, level: decoded, target: FountainSetting(slots: terms), steps: list,
                stepCount: list.count, changedSlots: changedSlots, raisingSettings: raisingSettings,
                contrast: breaking, idea: tag, note: note, palette: palette, variety: variety)
        }
    }
}
