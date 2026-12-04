// PrismSymphonyCurriculum — feature R03-G03-03 T-R03G0303-010 (agent C) (FR-R03G0303-001 … 003, 008 … 012;
// SC-R03G0303-004, 005, 007; clarifications 1 … 4; research D4, D5, D7, D8; contracts/curriculum.md). The curriculum of
// Prism Symphony: the teaching ideas, the recipes (authored and generated levels are both built from a recipe by
// `PrismSymphonyCompiler`), the five band shapes, the manifest (id, seed, shapes, 10 authored recipes), the compiled
// catalog of 100 entries, its digest and its stored JSON resource.
//
// Manifest ranges (checked in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64
// characters (`manifest("id")`); exactly 5 shapes (`manifest("shapes")`); exactly 10 authored recipes
// (`manifest("authored")`); per shape, in band order (`shape(band:reason:)`, reason the field name): name 1 … 32
// characters, adjustable 1 … 24, listLengths a non-empty duplicate-free list within 2 … 11, fixed within 0 … 24 with
// adjustable + fixed.upperBound ≤ 24, shared within 0 … adjustable + fixed.lowerBound, junctions within 1 … 6, kinds a
// non-empty list in `ChordKind.allCases` order without repeats, fixedRoots within 0 … junctions.lowerBound, pairs
// within 0 … 32, the largest setting count (largest list length ^ adjustable) at most 65,536 ("settings"), turns
// within 1 … 30, slack 0 … 10, attempts 1 … 10,000; per authored recipe, in order (`recipe(index:reason:)`): the
// level initializer's checks on the recipe's prisms, voices, junctions and pairs with id "ps-key" and budget 50
// ("prisms", "voices", "junctions" or "neighbours" after the refused part), a setting count of at most 65,536
// ("settings"), the target one in-range index per prism with fixed prisms at 0 ("target"), a start that differs from
// the target ("start"), slack 0 … 10, an idea, and a note of 1 … 80 characters. Whether an authored level is fair
// (one solving setting, a contrast, a verifying witness) is the compiler's acceptance check.
//
// Stored form (schema 1): `JSONEncoder` with `.sortedKeys`, no whitespace, plus one LF; keys `digest`, `entries`, `id`,
// `rejections`, `schema`, `seed` (16 lowercase hex digits, so no JSON reader rounds it). An entry holds `band`,
// `contrast` ({delta, prism} and either `junction` (an unsounded chord) or `pair` (a conflicting neighbour pair);
// absent when nil), `fewestSets`, `idea` (absent when nil), `index`, `level` (the level's own canonical JSON object,
// so its fingerprint survives a round trip), `note` (absent when nil), `palette`, `solvingSettings`, `target` (the
// indices), `turnCount`, `turns` ([[prism, delta]]) and `variety` (JSON numbers). The digest is the SHA-256 hex
// (`StableHash`) of "<id>\n" then per entry "<fingerprint> <turnCount> <target indices joined by ",">\n" (spec
// clarification 4). Decode order: unreadable JSON or no schema → `resource`; schema other than 1 → `schema(n)`; a
// missing or mistyped field, a level the level decoder refuses, an unknown idea, a contrast with neither or both
// block fields, a turn count other than the turns' count → `resource`; a stored digest that differs from the
// recomputed one → `digest`. Integers and fixed strings only; no clock, no random source. Modelled on Ripple
// Clockwork's curriculum (R03-G02-03).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum (spec clarification 3), introduced in this order: band 1 `oneChord`,
/// `turnBack`; band 2 `twoChords`, `sharedPrism`; band 3 `neighbours`; band 4 `fixedRoot`; band 5 `newChords`.
///
/// `practice` tags an authored level that repeats its band's idea with a harder start. Stored as the raw value.
public enum PrismIdea: String, Sendable, Codable, CaseIterable {
    /// One chord from the prisms (every level uses it).
    case oneChord
    /// The fewest-turn witness turns a prism backwards (a −1 turn).
    case turnBack
    /// Two or more junctions, or a diminished junction.
    case twoChords
    /// A prism on two or more voices.
    case sharedPrism
    /// A listed neighbour pair.
    case neighbours
    /// A junction with a fixed root, or a suspended junction.
    case fixedRoot
    /// An augmented or quartal junction.
    case newChords
    /// An authored level that practises its band's idea with a harder start.
    case practice
}

/// The recipe of a level: everything but its id and budget, which the compiler sets (research D2).
///
/// Each prism's `start` is the start index; `target` is the hidden solving setting (one index per prism, fixed prisms
/// at 0). Checked by ``PrismCurriculumManifest/init(id:seed:shapes:authored:)`` for authored recipes and by the level
/// initializer when the compiler builds it. Cost: O(1) to create.
public struct PrismRecipe: Sendable, Equatable {
    /// The prisms in level order; each `start` is the start index.
    public let prisms: [SpectralPrism]
    /// The three voices A, B, C.
    public let voices: [SpectralVoice]
    /// The chord junctions in play order (the last at the three path ends).
    public let junctions: [ChordJunction]
    /// The listed neighbour pairs.
    public let neighbours: [NeighbourPair]
    /// The hidden solving setting.
    public let target: PrismSettings
    /// The extra turns of the budget: budget = min(50, fewest turns + slack), slack 0 … 10.
    public let slack: Int
    /// The idea an authored level teaches; nil for generated recipes.
    public let idea: PrismIdea?
    /// The one-line teaching note of an authored level (at most 80 characters); nil for generated recipes.
    public let note: String?

    /// The recipe of the given values, unchecked. Cost: O(1).
    public init(prisms: [SpectralPrism], voices: [SpectralVoice], junctions: [ChordJunction],
                neighbours: [NeighbourPair], target: PrismSettings, slack: Int, idea: PrismIdea?, note: String?) {
        self.prisms = prisms
        self.voices = voices
        self.junctions = junctions
        self.neighbours = neighbours
        self.target = target
        self.slack = slack
        self.idea = idea
        self.note = note
    }
}

/// The shape of a difficulty band: what its generated levels may contain (spec clarification 2, research D2, D3).
///
/// Ranges (checked by the manifest): see the file header. Cost: O(1) to create.
public struct PrismBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The number of adjustable prisms, 1 … 24.
    public let adjustable: Int
    /// The allowed-list lengths an adjustable prism draws from, each 2 … 11, no repeats.
    public let listLengths: [Int]
    /// The number of fixed prisms, within 0 … 24.
    public let fixed: ClosedRange<Int>
    /// The number of prisms on two voices, within 0 … adjustable + fixed.lowerBound.
    public let shared: ClosedRange<Int>
    /// The number of chord junctions, within 1 … 6.
    public let junctions: ClosedRange<Int>
    /// The taught chord kinds, in `ChordKind.allCases` order.
    public let kinds: [ChordKind]
    /// The number of junctions with a fixed root, within 0 … junctions.lowerBound.
    public let fixedRoots: ClosedRange<Int>
    /// The number of listed neighbour pairs, within 0 … 32.
    public let pairs: ClosedRange<Int>
    /// The fewest-turn range of generated levels, within 1 … 30.
    public let turns: ClosedRange<Int>
    /// The extra turns of each level's budget, 0 … 10.
    public let slack: Int
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(1).
    public init(name: String, adjustable: Int, listLengths: [Int], fixed: ClosedRange<Int>, shared: ClosedRange<Int>,
                junctions: ClosedRange<Int>, kinds: [ChordKind], fixedRoots: ClosedRange<Int>,
                pairs: ClosedRange<Int>, turns: ClosedRange<Int>, slack: Int, attempts: Int) {
        self.name = name
        self.adjustable = adjustable
        self.listLengths = listLengths
        self.fixed = fixed
        self.shared = shared
        self.junctions = junctions
        self.kinds = kinds
        self.fixedRoots = fixedRoots
        self.pairs = pairs
        self.turns = turns
        self.slack = slack
        self.attempts = attempts
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g03.curriculum`.
public enum PrismCurriculumError: Error, Sendable, Equatable {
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

    /// The stable reason code: "r3-g03.curriculum". Cost: O(1).
    public var reasonCode: String { "r3-g03.curriculum" }
}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
public struct PrismCurriculumManifest: Sendable, Equatable {
    /// Levels per band: 20.
    public static let perBand: Int = 20
    /// Authored levels at the start of each band: 2.
    public static let authoredPerBand: Int = 2
    /// The number of bands: 5.
    public static let bandCount: Int = 5
    /// The longest teaching note: 80 characters.
    public static let maxNoteLength: Int = 80
    /// The largest setting count of a level: 65,536 (the solver's certificate limit).
    public static let maxSettings: Int = 65_536

    /// The catalog id, a lowercase slug.
    public let id: String
    /// The seed every generated level derives from.
    public let seed: UInt64
    /// The 5 band shapes in band order.
    public let shapes: [PrismBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [PrismRecipe]

    /// A checked manifest (see the file header for the ranges and order).
    ///
    /// Cost: O(shapes + recipes · level checks). Deterministic.
    /// - Throws: the first ``PrismCurriculumError`` (`manifest`, `shape` or `recipe`) in the validation order.
    public init(id: String, seed: UInt64, shapes: [PrismBandShape],
                authored: [PrismRecipe]) throws(PrismCurriculumError) {
        guard Self.isSlug(id) else { throw .manifest("id") }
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

    /// Whether `id` is 1 … 64 characters of [a-z0-9-].
    static func isSlug(_ id: String) -> Bool {
        let scalars: String.UnicodeScalarView = id.unicodeScalars
        guard scalars.count >= 1, scalars.count <= PrismSymphonyLevel.maxIDLength else { return false }
        for scalar in scalars {
            let v: UInt32 = scalar.value
            let lower: Bool = v >= 0x61 && v <= 0x7A
            let digit: Bool = v >= 0x30 && v <= 0x39
            guard lower || digit || v == 0x2D else { return false }
        }
        return true
    }

    /// Whether `range` lies within `bounds`.
    private static func within(_ range: ClosedRange<Int>, _ bounds: ClosedRange<Int>) -> Bool {
        range.lowerBound >= bounds.lowerBound && range.upperBound <= bounds.upperBound
    }

    /// The first out-of-range field of `shape`, or nil.
    private static func shapeProblem(_ shape: PrismBandShape) -> String? {
        if shape.name.isEmpty || shape.name.count > 32 { return "name" }
        if !PrismSymphonyLevel.prismCounts.contains(shape.adjustable) { return "adjustable" }
        if shape.listLengths.isEmpty || Set(shape.listLengths).count != shape.listLengths.count { return "listLengths" }
        for length in shape.listLengths where length < 2 || length > PrismSymphonyLevel.allowedCounts.upperBound {
            return "listLengths"
        }
        if !within(shape.fixed, 0...PrismSymphonyLevel.prismCounts.upperBound)
            || shape.adjustable + shape.fixed.upperBound > PrismSymphonyLevel.prismCounts.upperBound {
            return "fixed"
        }
        if !within(shape.shared, 0...(shape.adjustable + shape.fixed.lowerBound)) { return "shared" }
        if !within(shape.junctions, PrismSymphonyLevel.junctionCounts) { return "junctions" }
        if shape.kinds.isEmpty { return "kinds" }
        var lastOrder: Int = -1
        for kind in shape.kinds {
            guard let order = ChordKind.allCases.firstIndex(of: kind), order > lastOrder else { return "kinds" }
            lastOrder = order
        }
        if !within(shape.fixedRoots, 0...shape.junctions.lowerBound) { return "fixedRoots" }
        if !within(shape.pairs, PrismSymphonyLevel.neighbourCounts) { return "pairs" }
        let largest: Int = shape.listLengths.max() ?? 2
        var settings: Int = 1
        for _ in 0..<shape.adjustable {
            settings *= largest
            if settings > maxSettings { return "settings" }
        }
        if !within(shape.turns, 1...30) { return "turns" }
        if !(0...10).contains(shape.slack) { return "slack" }
        if !(1...10_000).contains(shape.attempts) { return "attempts" }
        return nil
    }

    /// The first refused part of an authored recipe, or nil.
    private static func recipeProblem(_ recipe: PrismRecipe) -> String? {
        do {
            _ = try PrismSymphonyLevel(id: "ps-key", prisms: recipe.prisms, voices: recipe.voices,
                                       junctions: recipe.junctions, neighbours: recipe.neighbours,
                                       budget: PrismSymphonyLevel.budgets.upperBound)
        } catch {
            switch error {
            case .prism: return "prisms"
            case .voice: return "voices"
            case .junction: return "junctions"
            case .neighbour: return "neighbours"
            default: return "level"
            }
        }
        var settings: Int = 1
        for prism in recipe.prisms {
            settings *= prism.allowed.count
            if settings > maxSettings { return "settings" }
        }
        let target: [Int] = recipe.target.indices
        guard target.count == recipe.prisms.count else { return "target" }
        for index in 0..<target.count {
            let prism: SpectralPrism = recipe.prisms[index]
            if target[index] < 0 || target[index] >= prism.allowed.count { return "target" }
            if !prism.isAdjustable && target[index] != 0 { return "target" }
        }
        var starts: [Int] = []
        for prism in recipe.prisms { starts.append(prism.start) }
        if starts == target { return "start" }
        if !(0...10).contains(recipe.slack) { return "slack" }
        if recipe.idea == nil { return "idea" }
        guard let note = recipe.note, !note.isEmpty, note.count <= maxNoteLength else { return "note" }
        return nil
    }
}

// MARK: - The standard manifest

extension PrismCurriculumManifest {
    /// The standard curriculum: id "prism-symphony", seed 0x5052_4953_4D53_594D ("PRISMSYM"), the band table of spec
    /// clarification 2 and the 10 authored teaching recipes of clarification 3 (research D7).
    ///
    /// Built once; a refusal would be a programming error (the manifest tests prove it valid).
    public static let standard: PrismCurriculumManifest = {
        do {
            return try PrismCurriculumManifest(id: "prism-symphony", seed: 0x5052_4953_4D53_594D,
                                               shapes: standardShapes, authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The 5 band shapes of spec clarification 2 (largest setting counts 16, 125, 625, 3,125 and 15,625; band 5
    /// tuned to lists of 5, research §Tuning).
    static let standardShapes: [PrismBandShape] = [
        PrismBandShape(name: "one-chord", adjustable: 2, listLengths: [4], fixed: 0...1, shared: 0...0,
                       junctions: 1...1, kinds: [.major, .minor], fixedRoots: 0...0, pairs: 0...0, turns: 2...4,
                       slack: 4, attempts: 2_000),
        PrismBandShape(name: "two-chords", adjustable: 3, listLengths: [5], fixed: 0...2, shared: 0...1,
                       junctions: 2...2, kinds: [.major, .minor, .diminished], fixedRoots: 0...0, pairs: 0...0,
                       turns: 3...6, slack: 3, attempts: 2_000),
        PrismBandShape(name: "neighbours", adjustable: 4, listLengths: [5], fixed: 1...2, shared: 1...1,
                       junctions: 2...3, kinds: [.major, .minor, .diminished], fixedRoots: 0...0, pairs: 0...2,
                       turns: 4...8, slack: 3, attempts: 2_000),
        PrismBandShape(name: "fixed-root", adjustable: 5, listLengths: [5], fixed: 1...3, shared: 1...2,
                       junctions: 3...3, kinds: [.major, .minor, .diminished, .suspended], fixedRoots: 1...1,
                       pairs: 1...3, turns: 5...10, slack: 2, attempts: 2_000),
        PrismBandShape(name: "new-chords", adjustable: 6, listLengths: [5], fixed: 2...3, shared: 1...2,
                       junctions: 3...4, kinds: [.major, .minor, .diminished, .augmented, .suspended, .quartal],
                       fixedRoots: 1...2, pairs: 2...4, turns: 6...12, slack: 2, attempts: 2_000),
    ]

    /// The 10 authored recipes, 2 per band in band order (spec clarification 3, research D7).
    ///
    /// Designed with a model of the judge that enumerates every setting (the compiler's checks are the proof): each
    /// has exactly one solving setting in the whole space; fewest turns 3, 3 | 4, 5 | 5, 8 | 7, 10 | 9, 12 (setting
    /// counts 16, 16 | 125, 125 | 625, 625 | 3,125, 3,125 | 15,625, 22,500). The first level turns only forwards; every
    /// later witness has a −1 turn. In bands 3–5 the level without its listed pairs has 3, 3, 2, 3, 4 and 3 solving
    /// settings, and in bands 4–5 the level without its fixed roots has 3, 2, 2 and 4, so the taught idea is what makes
    /// the answer unique.
    static let standardAuthored: [PrismRecipe] = [
        // Band 1: one major chord over two prisms (forward turns only); then a minor chord reached by turning back.
        recipe(prisms: [prism([3, 6, 8, 9], 0), prism([3, 6, 9, 10], 2), prism([2], 0)],
               voices: [voice(5, [0]), voice(4, [1]), voice(0, [2])],
               junctions: [junction([1, 1, 1], .major)], target: [1, 0, 0], slack: 4,
               idea: .oneChord, note: "Turn the prisms until the three voices sound one major chord."),
        recipe(prisms: [prism([2, 3, 7, 8], 0), prism([1, 5, 6, 10], 1), prism([1], 0)],
               voices: [voice(4, [0]), voice(7, [2]), voice(2, [1])],
               junctions: [junction([1, 1, 1], .minor)], target: [2, 0, 0], slack: 4,
               idea: .turnBack, note: "A prism turns both ways; going back round its list can be shorter."),
        // Band 2: two chords in a row; then a prism shared by two voices.
        recipe(prisms: [prism([2, 3, 5, 7, 10], 4), prism([3, 6, 8, 10, 11], 4), prism([2, 5, 7, 9, 11], 0),
                        prism([4], 0), prism([10], 0)],
               voices: [voice(2, [0, 3]), voice(3, [1]), voice(9, [2, 4])],
               junctions: [junction([1, 1, 1], .major), junction([2, 1, 2], .minor)], target: [1, 3, 4, 0, 0],
               slack: 3,
               idea: .twoChords, note: "Two chords now: one sounds mid-path, the other at the ends."),
        recipe(prisms: [prism([3, 4, 7, 8, 11], 1), prism([2, 3, 5, 7, 11], 1), prism([3], 0),
                        prism([1, 2, 3, 8, 9], 3), prism([4], 0)],
               voices: [voice(4, [0, 3]), voice(7, [1, 3]), voice(2, [2, 4])],
               junctions: [junction([1, 1, 1], .diminished), junction([2, 2, 2], .major)], target: [2, 3, 0, 1, 0],
               slack: 3,
               idea: .sharedPrism, note: "One prism carries two voices; turning it shifts both at once."),
        // Band 3: a listed neighbour pair cuts the extra answers; then three chords and two pairs.
        recipe(prisms: [prism([1, 5, 8, 9, 10], 3), prism([4, 5, 6, 9, 11], 2), prism([1, 3, 4, 5, 8], 3),
                        prism([1, 2, 8, 10, 11], 4), prism([2], 0)],
               voices: [voice(3, [0, 3]), voice(11, [1, 4]), voice(1, [2, 3])],
               junctions: [junction([1, 1, 1], .minor), junction([2, 2, 2], .major)],
               neighbours: [pair(0, 2, 2, 0)], target: [4, 3, 1, 0, 0], slack: 3,
               idea: .neighbours, note: "Linked neighbours must glow in different hues."),
        recipe(prisms: [prism([1, 3, 5, 6, 9], 1), prism([2, 4, 5, 8, 9], 0), prism([2, 5, 7, 8, 9], 0),
                        prism([1, 2, 5, 9, 11], 3), prism([10], 0), prism([11], 0)],
               voices: [voice(7, [0, 4, 3]), voice(3, [1, 3]), voice(9, [2, 5])],
               junctions: [junction([1, 1, 1], .major), junction([2, 1, 1], .diminished),
                           junction([3, 2, 2], .minor)],
               neighbours: [pair(0, 0, 1, 1), pair(0, 3, 2, 0)], target: [3, 2, 3, 0, 0, 0], slack: 3,
               idea: .practice, note: "Three chords and two neighbour links: work from the sources outward."),
        // Band 4: a chord at a fixed root and a suspended chord; then a longer climb to a rooted chord.
        recipe(prisms: [prism([2, 5, 6, 9, 10], 1), prism([2, 3, 6, 8, 9], 1), prism([2, 3, 7, 8, 10], 2),
                        prism([2, 4, 6, 7, 11], 1), prism([1, 3, 5, 8, 9], 1), prism([7], 0)],
               voices: [voice(5, [0, 3, 5]), voice(4, [1, 4]), voice(0, [2, 4])],
               junctions: [junction([1, 1, 1], .major, root: 7), junction([2, 1, 1], .minor),
                           junction([3, 2, 2], .suspended)],
               neighbours: [pair(1, 2, 2, 0)], target: [2, 1, 0, 4, 3, 0], slack: 2,
               idea: .fixedRoot, note: "A chord with a fixed root must start on the marked hue."),
        recipe(prisms: [prism([1, 3, 4, 9, 10], 2), prism([1, 4, 6, 8, 10], 3), prism([6, 7, 8, 10, 11], 1),
                        prism([1, 3, 7, 10, 11], 0), prism([3, 5, 9, 10, 11], 4), prism([8], 0), prism([10], 0)],
               voices: [voice(2, [0, 3, 5]), voice(6, [1, 3, 6]), voice(7, [2, 4])],
               junctions: [junction([1, 1, 1], .suspended), junction([2, 2, 1], .major),
                           junction([3, 3, 2], .major, root: 2)],
               neighbours: [pair(1, 0, 2, 2), pair(1, 1, 2, 0)], target: [0, 1, 3, 3, 2, 0, 0], slack: 2,
               idea: .practice, note: "A suspended chord, two major ones and a fixed root: ten turns."),
        // Band 5: augmented and quartal chords; then four chords of every kind taught so far.
        recipe(prisms: [prism([2, 3, 5, 7, 11], 0), prism([3, 4, 6, 8, 10], 2), prism([1, 3, 6, 7, 8], 1),
                        prism([1, 3, 5, 9, 10], 2), prism([1, 3, 5, 6, 11], 2), prism([1, 5, 6, 8, 10], 1),
                        prism([3], 0), prism([2], 0)],
               voices: [voice(5, [0, 3, 6]), voice(1, [1, 4, 6]), voice(7, [2, 5, 7])],
               junctions: [junction([1, 1, 1], .augmented), junction([2, 2, 2], .minor),
                           junction([3, 3, 3], .quartal, root: 3)],
               neighbours: [pair(0, 1, 2, 0), pair(1, 3, 2, 2)], target: [3, 0, 0, 4, 0, 1, 0, 0], slack: 2,
               idea: .newChords, note: "Augmented and quartal chords stack equal steps round the wheel."),
        recipe(prisms: [prism([1, 3, 4, 7, 9, 10], 5), prism([1, 2, 3, 4, 8], 0), prism([1, 2, 5, 10, 11], 4),
                        prism([1, 2, 5, 7, 9, 11], 2), prism([1, 2, 6, 9, 11], 3), prism([3, 4, 5, 7, 11], 3),
                        prism([10], 0), prism([11], 0), prism([11], 0)],
               voices: [voice(7, [0, 3, 6]), voice(3, [1, 4, 6, 8]), voice(8, [2, 5, 7])],
               junctions: [junction([1, 1, 1], .quartal), junction([2, 2, 2], .suspended, root: 10),
                           junction([3, 3, 2], .major), junction([3, 4, 3], .augmented)],
               neighbours: [pair(0, 1, 2, 0), pair(1, 1, 2, 3)], target: [2, 2, 2, 5, 3, 1, 0, 0, 0], slack: 2,
               idea: .practice, note: "Four chords of four kinds, and one setting sounds them all."),
    ]

    /// A prism over `allowed` starting at index `start`.
    private static func prism(_ allowed: [Int], _ start: Int) -> SpectralPrism {
        SpectralPrism(allowed: allowed, start: start)
    }

    /// A voice from hue `source` along `path`.
    private static func voice(_ source: Int, _ path: [Int]) -> SpectralVoice {
        SpectralVoice(source: source, path: path)
    }

    /// A junction at `at` sounding `kind` at `root` (nil: any root).
    private static func junction(_ at: [Int], _ kind: ChordKind, root: Int? = nil) -> ChordJunction {
        ChordJunction(at: at, kind: kind, root: root)
    }

    /// The listed pair of position `ka` of voice `va` and position `kb` of voice `vb`.
    private static func pair(_ va: Int, _ ka: Int, _ vb: Int, _ kb: Int) -> NeighbourPair {
        NeighbourPair(a: VoicePosition(voice: va, k: ka), b: VoicePosition(voice: vb, k: kb))
    }

    /// An authored recipe.
    private static func recipe(prisms: [SpectralPrism], voices: [SpectralVoice], junctions: [ChordJunction],
                               neighbours: [NeighbourPair] = [], target: [Int], slack: Int, idea: PrismIdea,
                               note: String) -> PrismRecipe {
        PrismRecipe(prisms: prisms, voices: voices, junctions: junctions, neighbours: neighbours,
                    target: PrismSettings(indices: target), slack: slack, idea: idea, note: note)
    }
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its fewest-turn witness, contrast, teaching tag and variety.
///
/// Invariants of a compiled entry: `turnCount == turns.count`, `solvingSettings == 1`, the witness verifies on
/// `level` and `turnCount ≤ level.budget`. Cost: O(1) to create.
public struct PrismCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the id is "ps-" and index + 1 in three digits).
    public let index: Int
    /// The band, 0 … 4.
    public let band: Int
    /// The checked level.
    public let level: PrismSymphonyLevel
    /// The solving setting.
    public let target: PrismSettings
    /// The ±1 turns from the start to the target (the solver's order).
    public let turns: [PrismMove]
    /// The fewest turns, `turns.count`.
    public let turnCount: Int
    /// The least number of prisms whose index differs from the start over all solving settings.
    public let fewestSets: Int
    /// The number of solving settings in the whole space (1 for every catalog level).
    public let solvingSettings: Int
    /// The puzzle move from the target that breaks the solution and its block.
    public let contrast: PrismContrast?
    /// The idea an authored level teaches; nil for generated levels.
    public let idea: PrismIdea?
    /// The teaching note of an authored level; nil for generated levels.
    public let note: String?
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner`.
    public let variety: [String: Double]

    /// The entry of the given values, unchecked. Cost: O(1).
    public init(index: Int, band: Int, level: PrismSymphonyLevel, target: PrismSettings, turns: [PrismMove],
                turnCount: Int, fewestSets: Int, solvingSettings: Int, contrast: PrismContrast?, idea: PrismIdea?,
                note: String?, palette: String, variety: [String: Double]) {
        self.index = index
        self.band = band
        self.level = level
        self.target = target
        self.turns = turns
        self.turnCount = turnCount
        self.fewestSets = fewestSets
        self.solvingSettings = solvingSettings
        self.contrast = contrast
        self.idea = idea
        self.note = note
        self.palette = palette
        self.variety = variety
    }
}

/// The compiled catalog: id, seed, entries in catalog order and the rejection totals of the compilation.
public struct PrismCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resource name in the module bundle: "PrismSymphonyCurriculum" with extension "json".
    public static let resourceName: String = "PrismSymphonyCurriculum"

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [PrismCurriculumEntry]
    /// The rejected generated candidates by reason, summed over the compilation.
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1).
    public init(id: String, seed: UInt64, entries: [PrismCurriculumEntry], rejections: [String: Int]) {
        self.id = id
        self.seed = seed
        self.entries = entries
        self.rejections = rejections
    }

    /// The lowercase hex SHA-256 (`StableHash`) of "<id>\n" then, per entry in order, "<level fingerprint>
    /// <turnCount> <target indices joined by ",">\n" (spec clarification 4).
    ///
    /// Deterministic on every platform. Cost: O(entries · level size).
    public var digest: String {
        var text: String = id + "\n"
        for entry in entries {
            text += entry.level.fingerprint + " " + String(entry.turnCount) + " "
                + Self.joined(entry.target.indices) + "\n"
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The stored form: JSON with sorted keys and no whitespace, then one LF (see the file header).
    ///
    /// Deterministic and identical on every platform. Cost: O(size).
    public func encoded() -> Data {
        var stored: [StoredEntry] = []
        stored.reserveCapacity(entries.count)
        for entry in entries { stored.append(StoredEntry(entry)) }
        let document: StoredCurriculum = StoredCurriculum(
            schema: Self.schema, id: id, seed: Self.hex(seed), entries: stored, rejections: rejections,
            digest: digest)
        var data: Data
        do {
            data = try PrismSymphonyLevel.encoder.encode(document)
        } catch {
            preconditionFailure("a catalog always encodes: \(error)")
        }
        data.append(0x0A)
        return data
    }

    /// Decodes and checks a stored catalog. Order: unreadable JSON → `resource`; schema → `schema(n)`; malformed
    /// fields or levels → `resource`; digest → `digest`.
    ///
    /// Cost: O(size) plus one level decode per entry. Deterministic.
    /// - Throws: ``PrismCurriculumError/resource``, ``PrismCurriculumError/schema(_:)`` or
    ///   ``PrismCurriculumError/digest``.
    public static func decode(_ data: Data) throws(PrismCurriculumError) -> PrismCurriculum {
        let probe: Probe
        do { probe = try JSONDecoder().decode(Probe.self, from: data) } catch { throw .resource }
        guard probe.schema == schema else { throw .schema(probe.schema) }
        let document: StoredCurriculum
        do { document = try JSONDecoder().decode(StoredCurriculum.self, from: data) } catch { throw .resource }
        guard document.seed.utf8.count == 16, let seed = UInt64(document.seed, radix: 16),
              hex(seed) == document.seed else { throw .resource }
        var entries: [PrismCurriculumEntry] = []
        entries.reserveCapacity(document.entries.count)
        for stored in document.entries { entries.append(try stored.entry()) }
        let catalog: PrismCurriculum = PrismCurriculum(id: document.id, seed: seed, entries: entries,
                                                       rejections: document.rejections)
        guard catalog.digest == document.digest else { throw .digest }
        return catalog
    }

    /// Loads and checks the bundled catalog `PrismSymphonyCurriculum.json` of the module.
    ///
    /// Cost: one file read and ``decode(_:)``.
    /// - Throws: ``PrismCurriculumError/resource`` when the resource is missing or unreadable, else `decode`'s error.
    public static func load() throws(PrismCurriculumError) -> PrismCurriculum {
        try decode(try resourceData())
    }

    /// The raw bytes of the bundled resource (internal: the tests compare them with a canonical re-encoding).
    static func resourceData() throws(PrismCurriculumError) -> Data {
        guard let url = Bundle.module.url(forResource: resourceName, withExtension: "json") else { throw .resource }
        do { return try Data(contentsOf: url) } catch { throw .resource }
    }

    /// `value` as 16 lowercase hex digits.
    static func hex(_ value: UInt64) -> String {
        let digits: String = String(value, radix: 16)
        return String(repeating: "0", count: 16 - digits.count) + digits
    }

    /// `values` in decimal joined by ",".
    static func joined(_ values: [Int]) -> String {
        var text: String = ""
        for index in 0..<values.count {
            if index > 0 { text += "," }
            text += String(values[index])
        }
        return text
    }

    // MARK: Stored form

    /// The schema alone, read first.
    private struct Probe: Decodable {
        let schema: Int
    }

    /// The stored catalog.
    private struct StoredCurriculum: Codable {
        let schema: Int
        let id: String
        let seed: String
        let entries: [StoredEntry]
        let rejections: [String: Int]
        let digest: String
    }

    /// The stored contrast: the move and exactly one of the block's junction or pair (nil keys are omitted).
    private struct StoredContrast: Codable {
        let prism: Int
        let delta: Int
        let junction: Int?
        let pair: NeighbourPair?
    }

    /// The stored entry; `level` is the level's own canonical JSON object.
    private struct StoredEntry: Codable {
        let index: Int
        let band: Int
        let level: StoredJSONValue
        let target: [Int]
        let turns: [[Int]]
        let turnCount: Int
        let fewestSets: Int
        let solvingSettings: Int
        let contrast: StoredContrast?
        let idea: String?
        let note: String?
        let palette: String
        let variety: [String: Double]

        init(_ entry: PrismCurriculumEntry) {
            index = entry.index
            band = entry.band
            do {
                level = try JSONDecoder().decode(StoredJSONValue.self, from: entry.level.encoded())
            } catch {
                preconditionFailure("a level's own JSON always reads back: \(error)")
            }
            target = entry.target.indices
            var pairs: [[Int]] = []
            for move in entry.turns { pairs.append([move.prism, move.delta]) }
            turns = pairs
            turnCount = entry.turnCount
            fewestSets = entry.fewestSets
            solvingSettings = entry.solvingSettings
            if let contrast = entry.contrast {
                switch contrast.block {
                case .unsoundedChord(let junction):
                    self.contrast = StoredContrast(prism: contrast.move.prism, delta: contrast.move.delta,
                                                   junction: junction, pair: nil)
                case .conflict(let pair):
                    self.contrast = StoredContrast(prism: contrast.move.prism, delta: contrast.move.delta,
                                                   junction: nil, pair: pair)
                }
            } else {
                self.contrast = nil
            }
            idea = entry.idea?.rawValue
            note = entry.note
            palette = entry.palette
            variety = entry.variety
        }

        /// The entry, re-checking the level through its own decoder.
        func entry() throws(PrismCurriculumError) -> PrismCurriculumEntry {
            var levelData: Data
            do { levelData = try PrismSymphonyLevel.encoder.encode(level) } catch { throw .resource }
            levelData.append(0x0A)
            let decoded: PrismSymphonyLevel
            do { decoded = try PrismSymphonyLevel.decode(levelData) } catch { throw .resource }
            var moves: [PrismMove] = []
            for pair in turns {
                guard pair.count == 2 else { throw .resource }
                moves.append(PrismMove(prism: pair[0], delta: pair[1]))
            }
            guard turnCount == moves.count else { throw .resource }
            var breaking: PrismContrast? = nil
            if let contrast {
                let move: PrismMove = PrismMove(prism: contrast.prism, delta: contrast.delta)
                switch (contrast.junction, contrast.pair) {
                case (.some(let junction), .none):
                    breaking = PrismContrast(move: move, block: .unsoundedChord(junction: junction))
                case (.none, .some(let pair)):
                    breaking = PrismContrast(move: move, block: .conflict(pair))
                default:
                    throw .resource
                }
            }
            var tag: PrismIdea? = nil
            if let idea {
                guard let known = PrismIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            return PrismCurriculumEntry(index: index, band: band, level: decoded,
                                        target: PrismSettings(indices: target), turns: moves, turnCount: turnCount,
                                        fewestSets: fewestSets, solvingSettings: solvingSettings,
                                        contrast: breaking, idea: tag, note: note, palette: palette,
                                        variety: variety)
        }
    }
}
