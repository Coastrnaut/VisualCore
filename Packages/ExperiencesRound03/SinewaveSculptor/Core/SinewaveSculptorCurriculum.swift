// SinewaveSculptorCurriculum — feature R03-G11-03 T-R03G1103-011, 014, 022 (agent D) (FR-R03G1103-001 … 003, 008 …
// 012; SC-R03G1103-001, 004, 005, 007; clarifications 2 and 4; research D5, D7, D9, D10; data-model.md;
// contracts/curriculum.md and contracts/curriculum-ideas.md). The curriculum of Sinewave Sculptor: the teaching ideas,
// the recipes (authored and generated levels are both built from a recipe by `SinewaveSculptorCompiler`), the five
// band shapes, the manifest (id, seed, shapes, 10 authored recipes), the compiled catalog of 100 entries, its digest
// and its stored JSON resource. Tests: T-R03G1103-010, 013, 017, 019, 021 (`SinewaveSculptorCurriculumTests`).
//
// Manifest checks (in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64 characters
// (`manifest("id")`, `CurriculumText.isSlug`); then the shared `CurriculumManifestCheck` with 5 bands and 2 authored
// recipes per band: exactly 5 shapes (`manifest("shapes")`), exactly 10 authored recipes (`manifest("authored")`); per
// shape, in band order (`shape(band:reason:)`, reason the field name): name 1 … 32 characters, harmonics within
// 2 … 6, dials within 1 … 12, amplitudeList within 2 … 9, phaseList within 2 … 8, windows within 1 … 8, voids within
// 0 … 8, halfWidth within 0 … 64, ideas without `practice`, moves within 1 … 32, slack 0 … 10, attempts 1 … 10,000
// (ranges through `CurriculumText.isWithin`); per authored recipe, in order (`recipe(index:reason:)`): the level
// initializer's checks through `SinewaveSculptorCompiler.level(from:id:budget:)` with id "ss-key" and budget 60
// (reason the refused field's reason code, for example "r3-g11.reach"), the target a board of the level
// (`SinewaveSculptorPuzzle(level:).isBoard(_:)`: one amplitude and one phase per harmonic from the allowed lists, fixed
// dials at their start) that `SinewaveSculptorLoop.judge` solves ("target"), the start (every harmonic's amplitude and
// phase) other than the target ("start"), slack 0 … 10 ("slack"), an idea ("idea"), and a note of 1 … 80 characters
// ("note"). Whether an authored level is fair (one solving setting, a certificate, a contrast, a verifying witness,
// its ideas taught) is the compiler's acceptance check (`compileBand` refuses the whole band with
// `recipe(index:reason:)` and the rejection key).
//
// Stored form (schema 1, spec clarification 4, research D7): the shared `CurriculumDocument` encoded with
// `CanonicalJSON.encoder` (`.sortedKeys`, no whitespace) plus one LF; keys `digest`, `entries`, `id`, `rejections`,
// `schema`, `seed` (16 lowercase hex digits). An entry holds `authored`, `band`, `changedVariables`, `contrast`
// ({move, reason}: the move as `[control, direction]` with control "harmonic<i>.amplitude" or "harmonic<i>.phase", the
// play's control ids, and the reason as the judgement's `canonicalText`; absent when nil), `idea` (absent when nil),
// `index`, `level` (the level's own canonical JSON object as a `StoredJSONValue`, so its fingerprint survives a round
// trip), `moveCount`, `moves` (rows `[control, direction]`, direction ±1), `note` (absent when nil), `palette`,
// `solutionCount`, `target` ({amplitudes, phases}), `tier`, `variety` (JSON numbers), `work` (the solver's visited
// nodes) and `world`. The digest is `CurriculumText.catalogDigest` (SHA-256 hex of "<id>\n" then one line per entry)
// with the lines "<fingerprint> <moveCount> <target line>", the target's `LoopSetting.line` ("a=…;p=…", spec
// clarification 4). Decode order (`CurriculumDocument.decodeCatalog`): the document (unreadable JSON or no schema →
// `resource`; schema other than 1 → `schema(n)`; a missing or mistyped field or a seed that is not the canonical 16
// hex digits → `resource`); then per entry a level that `SinewaveSculptorLevel.decode` refuses (noncanonical
// included), an unknown idea, a move or contrast row that is not [a `LoopDial(controlID:)` text naming a dial of
// `SinewaveSculptorLoop.variables(level)`, ±1], a reason text that does not parse as `missedWindow` or `voidTouched`
// with canonical integers, a move count other than the rows' count, a witness that `SinewaveSculptorReplay.verify`
// refuses, a world other than index / 10 + 1 or a tier other than the world → `resource`; a stored digest that differs
// from the recomputed one → `digest`. Integers and fixed strings only; no clock, no random source. Modelled on
// Standing Wave Garden's curriculum (R03-G10-03).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum (spec "Ideas"), introduced in this order (0-based band): `amplitudeDial`,
/// `phaseDial` 0; `void`, `twoDials` 1; `counterRotation`, `silence` 2; `threeDials`, `windowChain` 3;
/// `fourHarmonics` 4.
///
/// `practice` tags an authored level that repeats its band's ideas with a harder start; no level uses it. Stored as
/// the raw value. Cost: O(1). Deterministic.
public enum SculptorIdea: String, Sendable, Codable, CaseIterable {
    /// A harmonic whose amplitude dial moves (more than one allowed amplitude).
    case amplitudeDial
    /// A harmonic whose phase dial turns (more than one allowed phase).
    case phaseDial
    /// At least one void.
    case void
    /// Two or more adjustable dials.
    case twoDials
    /// A harmonic of negative frequency (it turns against the others).
    case counterRotation
    /// A harmonic whose allowed amplitudes hold 0 (it can fall silent).
    case silence
    /// Three or more adjustable dials.
    case threeDials
    /// Five or more windows.
    case windowChain
    /// Four or more harmonics.
    case fourHarmonics
    /// An authored level that practises its band's ideas with a harder start (a tag only).
    case practice
}

/// The recipe of a level: everything but its id and budget, which the compiler sets (research D2, D3, D4).
///
/// Ranges: `harmonics` with their frequencies, start amplitudes and phases and allowed lists (the level rules of
/// R03-G11-01), `windows` in order, `voids` sorted by (xLo, xHi, yLo, yHi), `target` one amplitude and one phase per
/// harmonic from their lists (a fixed dial's equals its start), `slack` 0 … 10, `note` 1 … 80 characters. Checked by
/// ``SculptorCurriculumManifest/init(id:seed:shapes:authored:)`` for authored recipes and by the level initializer
/// when the compiler builds it. Cost: O(1) to create. Deterministic.
public struct SculptorRecipe: Sendable, Equatable {
    /// The harmonics; each harmonic's `amplitude` and `phase` are the start values of its dials.
    public let harmonics: [SinewaveSculptorLevel.Harmonic]
    /// The windows the loop must pass through, in order.
    public let windows: [SinewaveSculptorLevel.Box]
    /// The voids no edge may touch, sorted by (xLo, xHi, yLo, yHi).
    public let voids: [SinewaveSculptorLevel.Box]
    /// The hidden solving setting: every harmonic's target amplitude and phase (fixed dials equal their start).
    public let target: LoopSetting
    /// The extra moves of the budget: budget = moves + slack (at most 60), slack 0 … 10.
    public let slack: Int
    /// The idea an authored level teaches; nil for generated recipes.
    public let idea: SculptorIdea?
    /// The one-line teaching note of an authored level (1 … 80 characters); nil for generated recipes.
    public let note: String?

    /// The recipe of the given values, unchecked. Cost: O(1).
    public init(harmonics: [SinewaveSculptorLevel.Harmonic], windows: [SinewaveSculptorLevel.Box],
                voids: [SinewaveSculptorLevel.Box], target: LoopSetting, slack: Int, idea: SculptorIdea?,
                note: String?) {
        self.harmonics = harmonics
        self.windows = windows
        self.voids = voids
        self.target = target
        self.slack = slack
        self.idea = idea
        self.note = note
    }

    /// The start setting: every harmonic's `amplitude` and `phase` (the level's `startSetting`).
    ///
    /// Cost: O(harmonics). Deterministic.
    public var start: LoopSetting {
        var amplitudes: [Int] = []
        amplitudes.reserveCapacity(harmonics.count)
        var phases: [Int] = []
        phases.reserveCapacity(harmonics.count)
        for harmonic in harmonics {
            amplitudes.append(harmonic.amplitude)
            phases.append(harmonic.phase)
        }
        return LoopSetting(amplitudes: amplitudes, phases: phases)
    }
}

/// The shape of a difficulty band: what its generated levels may contain (spec band table, research D2, D3).
///
/// Ranges (checked by the manifest): see the file header. Cost: O(1) to create. Deterministic.
public struct SculptorBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The harmonic count range, within 2 … 6.
    public let harmonics: ClosedRange<Int>
    /// Whether harmonics other than harmonic 0 may have negative frequencies.
    public let negative: Bool
    /// Whether an adjustable amplitude list may hold 0.
    public let silence: Bool
    /// The adjustable dial count range, within 1 … 12.
    public let dials: ClosedRange<Int>
    /// The allowed-list size range of an adjustable amplitude, within 2 … 9.
    public let amplitudeList: ClosedRange<Int>
    /// The allowed-list size range of an adjustable phase, within 2 … 8.
    public let phaseList: ClosedRange<Int>
    /// The window count range, within 1 … 8.
    public let windows: ClosedRange<Int>
    /// The drawn void count range, within 0 … 8 (the repair may add point voids up to 8 where the upper bound is
    /// above 0).
    public let voids: ClosedRange<Int>
    /// The drawn half width of each window around its target sample, within 0 … 64.
    public let halfWidth: ClosedRange<Int>
    /// The ideas the band's generated levels may use (never `practice`).
    public let ideas: Set<SculptorIdea>
    /// The move range of generated levels, within 1 … 32.
    public let moves: ClosedRange<Int>
    /// The extra moves of each level's budget, 0 … 10.
    public let slack: Int
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(|ideas|).
    public init(name: String, harmonics: ClosedRange<Int>, negative: Bool, silence: Bool, dials: ClosedRange<Int>,
                amplitudeList: ClosedRange<Int>, phaseList: ClosedRange<Int>, windows: ClosedRange<Int>,
                voids: ClosedRange<Int>, halfWidth: ClosedRange<Int>, ideas: Set<SculptorIdea>,
                moves: ClosedRange<Int>, slack: Int, attempts: Int) {
        self.name = name
        self.harmonics = harmonics
        self.negative = negative
        self.silence = silence
        self.dials = dials
        self.amplitudeList = amplitudeList
        self.phaseList = phaseList
        self.windows = windows
        self.voids = voids
        self.halfWidth = halfWidth
        self.ideas = ideas
        self.moves = moves
        self.slack = slack
        self.attempts = attempts
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g11.curriculum`.
public enum SculptorCurriculumError: ReasonCodedError, Sendable, Equatable {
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

    /// The stable reason code of every refusal: "r3-g11.curriculum". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g11.curriculum" }
}

/// The manifest problems of `CurriculumManifestCheck` and the band-fill failures, carried by the existing `manifest`,
/// `shape`, `recipe` and `exhausted` cases.
extension SculptorCurriculumError: CurriculumFillFailure {}

/// The stored-catalog refusals of `CurriculumDocument.decodeCatalog`, carried by the existing `resource`,
/// `schema(_:)` and `digest` cases.
extension SculptorCurriculumError: CurriculumStoreFailure {}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
public struct SculptorCurriculumManifest: Sendable, Equatable {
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

    /// The catalog id, a lowercase slug of 1 … 64 characters.
    public let id: String
    /// The seed every generated level derives from (any 64-bit value).
    public let seed: UInt64
    /// The 5 band shapes in band order.
    public let shapes: [SculptorBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [SculptorRecipe]

    /// A checked manifest (see the file header for the ranges and order).
    ///
    /// Range: any values; seeds 0 … `UInt64.max` are all valid. Cost: O(shapes + recipes · level checks), each a
    /// level build, one board check and one judgement. Deterministic.
    /// - Throws: the first ``SculptorCurriculumError`` (`manifest`, `shape` or `recipe`) in the validation order.
    public init(id: String, seed: UInt64, shapes: [SculptorBandShape],
                authored: [SculptorRecipe]) throws(SculptorCurriculumError) {
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else { throw .manifest("id") }
        try CurriculumManifestCheck.validate(
            shapes: shapes, authored: authored, bandCount: Self.bandCount, authoredPerBand: Self.authoredPerBand,
            as: SculptorCurriculumError.self, shapeProblem: Self.shapeProblem, recipeProblem: Self.recipeProblem)
        self.id = id
        self.seed = seed
        self.shapes = shapes
        self.authored = authored
    }

    // MARK: Validation

    /// The first out-of-range field of `shape` in the order of the file header, or nil.
    static func shapeProblem(_ shape: SculptorBandShape) -> String? {
        typealias Level = SinewaveSculptorLevel
        if shape.name.isEmpty || shape.name.count > 32 { return "name" }
        if !CurriculumText.isWithin(shape.harmonics, 2...Level.harmonicRange.upperBound) { return "harmonics" }
        if !CurriculumText.isWithin(shape.dials, 1...(2 * Level.harmonicRange.upperBound)) { return "dials" }
        if !CurriculumText.isWithin(shape.amplitudeList, 2...Level.amplitudeRange.count) { return "amplitudeList" }
        if !CurriculumText.isWithin(shape.phaseList, 2...8) { return "phaseList" }
        if !CurriculumText.isWithin(shape.windows, Level.windowRange) { return "windows" }
        if !CurriculumText.isWithin(shape.voids, 0...Level.maxVoids) { return "voids" }
        if !CurriculumText.isWithin(shape.halfWidth, 0...64) { return "halfWidth" }
        if shape.ideas.contains(.practice) { return "ideas" }
        if !CurriculumText.isWithin(shape.moves, 1...32) { return "moves" }
        if !(0...10).contains(shape.slack) { return "slack" }
        if !(1...10_000).contains(shape.attempts) { return "attempts" }
        return nil
    }

    /// The first refused part of an authored recipe in the order of the file header, or nil.
    static func recipeProblem(_ recipe: SculptorRecipe) -> String? {
        let level: SinewaveSculptorLevel
        do throws(SinewaveSculptorError) {
            level = try SinewaveSculptorCompiler.level(from: recipe, id: keyID, budget: keyBudget)
        } catch {
            return error.reasonCode
        }
        if !SinewaveSculptorPuzzle(level: level).isBoard(recipe.target)
            || SinewaveSculptorLoop.judge(level, recipe.target) != .solved {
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

extension SculptorCurriculumManifest {
    // The archive's first-row seed "621364d4137a" read as a UInt64 (spec clarification 3, research D5); should its
    // generated band medians not rise strictly, the next of 0x0000621364d4137b … (at most 8 tries) is taken and
    // recorded in research §Tuning, frozen with the digest pin (T-R03G1103-025/027).
    /// The standard seed: 0x0000_6213_64d4_137a, the archive's first-row seed `621364d4137a` (research D5).
    static let standardSeed: UInt64 = 0x0000_6213_64d4_137a

    /// The standard curriculum: id "sinewave-sculptor", seed ``standardSeed``, the band table of the spec
    /// (data-model.md, 2,000 attempts per generated level) and the 10 authored teaching recipes of research D9
    /// (`standardAuthored`, in `SinewaveSculptorCurriculum+Authored.swift`).
    ///
    /// Built once per process; a refusal would be a programming error (the manifest tests prove it valid).
    /// Cost: the manifest checks once. Deterministic.
    public static let standard: SculptorCurriculumManifest = {
        do {
            return try SculptorCurriculumManifest(id: "sinewave-sculptor", seed: standardSeed,
                                                  shapes: standardShapes, authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The ideas of each band, cumulative (data-model.md "ideas" column): band 1 `amplitudeDial`, `phaseDial`; band 2
    /// adds `void`, `twoDials`; band 3 `counterRotation`, `silence`; band 4 `threeDials`, `windowChain`; band 5
    /// `fourHarmonics`.
    static let standardIdeas: [Set<SculptorIdea>] = {
        let added: [[SculptorIdea]] = [
            [.amplitudeDial, .phaseDial], [.void, .twoDials], [.counterRotation, .silence],
            [.threeDials, .windowChain], [.fourHarmonics],
        ]
        var result: [Set<SculptorIdea>] = []
        var current: Set<SculptorIdea> = []
        for ideas in added {
            for idea in ideas { current.insert(idea) }
            result.append(current)
        }
        return result
    }()

    /// The 5 band shapes of the spec table (data-model.md), 2,000 attempts per generated level (tuned by the lead
    /// after the first compile if needed, never above 10,000).
    static let standardShapes: [SculptorBandShape] = [
        SculptorBandShape(name: "first-dial", harmonics: 2...2, negative: false, silence: false, dials: 1...1,
                          amplitudeList: 2...4, phaseList: 3...6, windows: 2...3, voids: 0...0, halfWidth: 6...16,
                          ideas: standardIdeas[0], moves: 1...3, slack: 4, attempts: 2_000),
        SculptorBandShape(name: "voids", harmonics: 2...3, negative: false, silence: false, dials: 2...2,
                          amplitudeList: 2...4, phaseList: 3...6, windows: 2...4, voids: 0...2, halfWidth: 10...28,
                          ideas: standardIdeas[1], moves: 2...5, slack: 3, attempts: 2_000),
        SculptorBandShape(name: "counter-rotation", harmonics: 3...3, negative: true, silence: true, dials: 2...2,
                          amplitudeList: 2...4, phaseList: 3...8, windows: 3...4, voids: 0...3, halfWidth: 10...28,
                          ideas: standardIdeas[2], moves: 3...7, slack: 3, attempts: 2_000),
        SculptorBandShape(name: "window-chains", harmonics: 3...3, negative: true, silence: true, dials: 3...3,
                          amplitudeList: 3...5, phaseList: 4...8, windows: 3...6, voids: 0...3, halfWidth: 8...24,
                          ideas: standardIdeas[3], moves: 4...9, slack: 2, attempts: 2_000),
        SculptorBandShape(name: "five-harmonics", harmonics: 4...5, negative: true, silence: true, dials: 3...4,
                          amplitudeList: 3...5, phaseList: 4...8, windows: 4...8, voids: 0...4, halfWidth: 8...24,
                          ideas: standardIdeas[4], moves: 6...12, slack: 2, attempts: 2_000),
    ]
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its fewest-step witness, contrast, teaching tag and variety.
///
/// Invariants of a compiled entry: `moveCount == moves.count`, `solutionCount == 1`, the witness verifies on `level`,
/// `moveCount ≤ level.budget`, `world == index / 10 + 1` and `tier == world`. Cost: O(1) to create. Deterministic.
public struct SculptorCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the id is "ss-" and index + 1 in three digits).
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
    public let level: SinewaveSculptorLevel
    /// The one solving setting (every harmonic's amplitude and phase).
    public let target: LoopSetting
    /// The dial steps from the start to the target in the solver's order.
    public let moves: [SinewaveSculptorPuzzle.Move]
    /// The least step count, `moves.count`.
    public let moveCount: Int
    /// The number of dials whose target value differs from the start.
    public let changedVariables: Int
    /// The number of solving settings in the whole space (1 for every catalog level).
    public let solutionCount: Int
    /// The solver's visited nodes for this level.
    public let work: Int
    /// The puzzle move from the target after which the loop does not solve, and the judgement it earns.
    public let contrast: SculptorContrast?
    /// The idea an authored level teaches; nil for generated levels.
    public let idea: SculptorIdea?
    /// The teaching note of an authored level; nil for generated levels.
    public let note: String?
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner`.
    public let variety: [String: Double]

    /// The entry of the given values, unchecked. Cost: O(1).
    public init(index: Int, band: Int, world: Int, tier: Int, authored: Bool, level: SinewaveSculptorLevel,
                target: LoopSetting, moves: [SinewaveSculptorPuzzle.Move], moveCount: Int, changedVariables: Int,
                solutionCount: Int, work: Int, contrast: SculptorContrast?, idea: SculptorIdea?, note: String?,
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
public struct SinewaveSculptorCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resource name in the module bundle: "SinewaveSculptorCurriculum" with extension "json".
    public static let resourceName: String = "SinewaveSculptorCurriculum"

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [SculptorCurriculumEntry]
    /// The rejected generated candidates by reason, summed over the compilation.
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1).
    public init(id: String, seed: UInt64, entries: [SculptorCurriculumEntry], rejections: [String: Int]) {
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

    /// The digest line of `entry` (without its LF), for example "<fingerprint> 3 a=6,1;p=0,4".
    static func digestLine(_ entry: SculptorCurriculumEntry) -> String {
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
    /// levels, rows that name no dial of the level, a witness that does not verify, a wrong move count, world or tier
    /// → `resource`; digest → `digest` (see the file header).
    ///
    /// Range: any bytes. Cost: O(size) plus, per entry, one level decode and one witness verification (a replay
    /// through the puzzle and the play). Deterministic.
    /// - Throws: ``SculptorCurriculumError/resource``, ``SculptorCurriculumError/schema(_:)`` or
    ///   ``SculptorCurriculumError/digest``.
    public static func decode(_ data: Data) throws(SculptorCurriculumError) -> SinewaveSculptorCurriculum {
        try CurriculumDocument<StoredEntry>.decodeCatalog(
            data, schema: schema, as: SculptorCurriculumError.self,
            build: { (document: CurriculumDocument<StoredEntry>) throws(SculptorCurriculumError)
                -> SinewaveSculptorCurriculum in
                var entries: [SculptorCurriculumEntry] = []
                entries.reserveCapacity(document.entries.count)
                for stored in document.entries { entries.append(try stored.entry()) }
                return SinewaveSculptorCurriculum(id: document.id, seed: document.seedValue, entries: entries,
                                                  rejections: document.rejections)
            },
            digest: { (catalog: SinewaveSculptorCurriculum) -> String in catalog.digest })
    }

    /// Loads and checks the bundled catalog `SinewaveSculptorCurriculum.json` of the module.
    ///
    /// Range: the bundled resource. Cost: one file read (`CurriculumText.resourceData`) and ``decode(_:)``.
    /// Deterministic for a given resource.
    /// - Throws: ``SculptorCurriculumError/resource`` when the resource is missing or unreadable, else `decode`'s
    ///   error.
    public static func load() throws(SculptorCurriculumError) -> SinewaveSculptorCurriculum {
        try decode(try resourceBytes())
    }

    /// The raw bytes of the bundled resource (internal: the tests compare them with a canonical re-encoding).
    static func resourceBytes() throws(SculptorCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }

    // MARK: Stored text

    /// The move of a stored row's parts, or nil unless the control id parses (`LoopDial(controlID:)`) to one of
    /// `dials` (the level's `SinewaveSculptorLoop.variables`) and the direction is ±1.
    static func move(control text: String, direction: Int, dials: [LoopDial]) -> SinewaveSculptorPuzzle.Move? {
        guard let dial = LoopDial(controlID: text), dials.contains(dial), direction == 1 || direction == -1 else {
            return nil
        }
        return SinewaveSculptorPuzzle.Move(dial: dial, direction: direction)
    }

    /// The contrast judgement of a stored `canonicalText`: "missedWindow:<window>" or "voidTouched:<void>,<edge>",
    /// every number a canonical decimal without sign (no "+", no "-", no leading zero); nil for any other text (a
    /// contrast is never `solved` or `impossible`).
    static func judgement(text: String) -> LoopJudgement? {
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
        case "missedWindow" where values.count == 1:
            return .missedWindow(window: values[0])
        case "voidTouched" where values.count == 2:
            return .voidTouched(void: values[0], edge: values[1])
        default:
            return nil
        }
    }

    // MARK: Stored form

    /// A stored move row `[control, direction]` (an array of a string and an integer).
    struct StoredMove: Codable, Sendable, Equatable {
        let control: String
        let direction: Int

        init(_ move: SinewaveSculptorPuzzle.Move) {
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

        /// The checked move against the level's dials, or nil (see
        /// ``SinewaveSculptorCurriculum/move(control:direction:dials:)``).
        func value(dials: [LoopDial]) -> SinewaveSculptorPuzzle.Move? {
            SinewaveSculptorCurriculum.move(control: control, direction: direction, dials: dials)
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
        let target: LoopSetting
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

        init(_ entry: SculptorCurriculumEntry) {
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

        /// The entry, re-checking the level through its own decoder (its canonical bytes), the idea, the rows against
        /// the level's dials, the contrast text, the move count, the witness (`SinewaveSculptorReplay.verify`), the
        /// world and the tier.
        func entry() throws(SculptorCurriculumError) -> SculptorCurriculumEntry {
            let levelData: Data
            do { levelData = try CanonicalJSON.data(level) } catch { throw .resource }
            let decoded: SinewaveSculptorLevel
            do { decoded = try SinewaveSculptorLevel.decode(levelData) } catch { throw .resource }
            var tag: SculptorIdea? = nil
            if let idea {
                guard let known = SculptorIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            let dials: [LoopDial] = SinewaveSculptorLoop.variables(decoded)
            var list: [SinewaveSculptorPuzzle.Move] = []
            list.reserveCapacity(moves.count)
            for row in moves {
                guard let move = row.value(dials: dials) else { throw .resource }
                list.append(move)
            }
            var breaking: SculptorContrast? = nil
            if let contrast {
                guard let move = contrast.move.value(dials: dials),
                      let reason = SinewaveSculptorCurriculum.judgement(text: contrast.reason) else {
                    throw .resource
                }
                breaking = SculptorContrast(move: move, reason: reason)
            }
            guard moveCount == list.count else { throw .resource }
            let witness: SculptorWitness = SculptorWitness(
                target: target, moves: list, changedVariables: changedVariables, solutionCount: solutionCount,
                work: work, contrast: breaking, certificate: nil, contradictsFlag: false)
            guard SinewaveSculptorReplay.verify(decoded, witness: witness) else { throw .resource }
            guard world == SinewaveSculptorCurriculum.world(of: index), tier == world else { throw .resource }
            return SculptorCurriculumEntry(
                index: index, band: band, world: world, tier: tier, authored: authored, level: decoded,
                target: target, moves: list, moveCount: moveCount, changedVariables: changedVariables,
                solutionCount: solutionCount, work: work, contrast: breaking, idea: tag, note: note,
                palette: palette, variety: variety)
        }
    }
}
