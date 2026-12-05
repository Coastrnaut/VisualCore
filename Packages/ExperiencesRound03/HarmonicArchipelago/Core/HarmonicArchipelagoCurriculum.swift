// HarmonicArchipelagoCurriculum — feature R03-G04-03 T-R03G0403-011 (agent C) (FR-R03G0403-001 … 003, 008 … 012;
// SC-R03G0403-004, 005, 007; clarifications 1 … 5; research D4, D5, D7, D8; contracts/curriculum.md). The curriculum
// of Harmonic Archipelago: the teaching ideas, the recipes (authored and generated levels are both built from a recipe
// by `HarmonicArchipelagoCompiler`), the five band shapes, the manifest (id, seed, shapes, 10 authored recipes), the
// compiled catalog of 100 entries, its digest and its stored JSON resource.
//
// Manifest ranges (checked in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64
// characters (`manifest("id")`); exactly 5 shapes (`manifest("shapes")`); exactly 10 authored recipes
// (`manifest("authored")`); per shape, in band order (`shape(band:reason:)`, reason the field name): name 1 … 32
// characters, islands 2 … 8, tuned within 1 … islands, modeCount 1 … 6, stepCount 1, 4, 8 or 16 (and modeCount ·
// stepCount at least 2, so a tuned island has a control; reason "stepCount"), stonesPerBridge within 0 … 6, volumes
// within 0 … 16, overtones within 0 … islands − 1, drift within 0 … 512, segments 8, 16 or 32, the largest setting
// count (modeCount · stepCount) ^ tuned.upperBound at most 65,536 ("settings"), tunes within 1 … 30, slack 0 … 10,
// attempts 1 … 10,000; per authored recipe, in order (`recipe(index:reason:)`): the level initializer's checks on the
// recipe's islands, bridges, stones, volumes, clearance and drift with id "ha-key" and budget 50 (reason the refused
// field, e.g. "island.anchor"), a setting count of at most 65,536 ("settings"), the target one in-range mode index and
// phase step per island with fixed controls at 0 ("target"), a start that differs from the target ("start"), slack
// 0 … 10, an idea, and a note of 1 … 80 characters. Whether an authored level is fair (one solving setting, a contrast,
// a verifying witness) is the compiler's acceptance check.
//
// Stored form (schema 1, research D5): `JSONEncoder` with `.sortedKeys`, no whitespace, plus one LF; keys `digest`,
// `entries`, `id`, `rejections`, `schema`, `seed` (16 lowercase hex digits, so no JSON reader rounds it). An entry
// holds `band`, `contrast` ({by, island, phase, reason}: the puzzle move with `phase` a boolean, and the judge's reason
// text `stone.<bridge>.<stone>`, `volume.<bridge>.<volume>` or `crossing.<first>.<second>`; absent when nil),
// `fewestMoves`, `idea` (absent when nil), `index`, `level` (the level's own canonical JSON object, so its fingerprint
// survives a round trip), `note` (absent when nil), `palette`, `solvingSettings`, `target` ({modes, steps}),
// `tuneCount`, `tunes` ([[island, phase 0 or 1, by]]) and `variety` (JSON numbers). The digest is
// `CurriculumText.catalogDigest` (SHA-256 hex of "<id>\n" then one line per entry) with the lines
// "<fingerprint> <tuneCount> <target mode indices joined by ",">|<target phase steps joined by ",">" (spec
// clarification 4). Decode order: unreadable JSON or no schema → `resource`; schema other than 1 → `schema(n)`; a
// missing or mistyped field, a seed that is not the canonical 16 hex digits, a level the level decoder refuses, an
// unknown idea, a tune that is not [island, 0 or 1, by], a reason text that does not parse, a tune count other than
// the tunes' count → `resource`; a stored digest that differs from the recomputed one → `digest`. Integers and fixed
// strings only; no clock, no random source. Modelled on Prism Symphony's curriculum (R03-G03-03).
// R03-G05-03 (T-R03G0503-007): the private curriculum helpers now forward to the shared VisualCoreSimulation ones.

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum (spec clarification 3), introduced in this order: band 1 `oneBridge`,
/// `tuneBack`; band 2 `sharedIsland`, `storm`; band 3 `clearance`; band 4 `overtone`; band 5 `drift`.
///
/// `practice` tags an authored level that repeats its band's idea with a harder start. Stored as the raw value.
public enum ArchipelagoIdea: String, Sendable, Codable, CaseIterable {
    /// One bridge of membrane between islands (every level uses it).
    case oneBridge
    /// The fewest-tune witness tunes a control backwards (a −1 tune).
    case tuneBack
    /// An island on two or more bridges.
    case sharedIsland
    /// A storm volume.
    case storm
    /// A bridge clearance above 0.
    case clearance
    /// A bridge with fixed modes of its own (an overtone).
    case overtone
    /// A drift above 0: the membranes move between ticks.
    case drift
    /// An authored level that practises its band's idea with a harder start.
    case practice
}

/// The recipe of a level: everything but its id and budget, which the compiler sets (research D2).
///
/// Each island's `startMode` and `startStep` are the level's start; `target` is the hidden solving setting (one mode
/// index and one phase step per island, fixed controls at 0). Checked by
/// ``ArchipelagoCurriculumManifest/init(id:seed:shapes:authored:)`` for authored recipes and by the level initializer
/// when the compiler builds it. Cost: O(1) to create.
public struct ArchipelagoRecipe: Sendable, Equatable {
    /// The islands in level order; `startMode` and `startStep` are the start.
    public let islands: [ArchipelagoIsland]
    /// The bridges in level order.
    public let bridges: [ArchipelagoBridge]
    /// The stepping stones (orders 0 … count − 1 per bridge).
    public let stones: [ArchipelagoStone]
    /// The storm volumes.
    public let volumes: [ArchipelagoVolume]
    /// The bridge clearance in grid units, 0 … 100,000 (0: bridges may meet).
    public let clearance: Int
    /// The drift Ω in phase units per membrane tick, 0 … 512.
    public let drift: Int
    /// The hidden solving setting.
    public let target: ArchipelagoSettings
    /// The extra tunes of the budget: budget = min(50, fewest tunes + slack), slack 0 … 10.
    public let slack: Int
    /// The idea an authored level teaches; nil for generated recipes.
    public let idea: ArchipelagoIdea?
    /// The one-line teaching note of an authored level (1 … 80 characters); nil for generated recipes.
    public let note: String?

    /// The recipe of the given values, unchecked. Cost: O(1).
    public init(islands: [ArchipelagoIsland], bridges: [ArchipelagoBridge], stones: [ArchipelagoStone],
                volumes: [ArchipelagoVolume], clearance: Int, drift: Int, target: ArchipelagoSettings, slack: Int,
                idea: ArchipelagoIdea?, note: String?) {
        self.islands = islands
        self.bridges = bridges
        self.stones = stones
        self.volumes = volumes
        self.clearance = clearance
        self.drift = drift
        self.target = target
        self.slack = slack
        self.idea = idea
        self.note = note
    }
}

/// The shape of a difficulty band: what its generated levels may contain (spec clarification 2, research D2, D3).
///
/// Ranges (checked by the manifest): see the file header. Bridges are islands − 1 (a spanning tree). Cost: O(1) to
/// create.
public struct ArchipelagoBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The number of islands, 2 … 8.
    public let islands: Int
    /// The number of tuned (adjustable) islands, within 1 … islands.
    public let tuned: ClosedRange<Int>
    /// The mode-list length of every tuned island, 1 … 6.
    public let modeCount: Int
    /// The phase step count of every tuned island: 1, 4, 8 or 16.
    public let stepCount: Int
    /// The stepping stones per bridge, within 0 … 6.
    public let stonesPerBridge: ClosedRange<Int>
    /// The storm volumes, within 0 … 16.
    public let volumes: ClosedRange<Int>
    /// Whether the bridges keep a clearance of u/8 (2,048 grid units).
    public let clearance: Bool
    /// The bridges with one fixed mode, within 0 … islands − 1.
    public let overtones: ClosedRange<Int>
    /// The drift range, within 0 … 512.
    public let drift: ClosedRange<Int>
    /// The segments of every bridge: 8, 16 or 32.
    public let segments: Int
    /// The fewest-tune range of generated levels, within 1 … 30.
    public let tunes: ClosedRange<Int>
    /// The extra tunes of each level's budget, 0 … 10.
    public let slack: Int
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(1).
    public init(name: String, islands: Int, tuned: ClosedRange<Int>, modeCount: Int, stepCount: Int,
                stonesPerBridge: ClosedRange<Int>, volumes: ClosedRange<Int>, clearance: Bool,
                overtones: ClosedRange<Int>, drift: ClosedRange<Int>, segments: Int, tunes: ClosedRange<Int>,
                slack: Int, attempts: Int) {
        self.name = name
        self.islands = islands
        self.tuned = tuned
        self.modeCount = modeCount
        self.stepCount = stepCount
        self.stonesPerBridge = stonesPerBridge
        self.volumes = volumes
        self.clearance = clearance
        self.overtones = overtones
        self.drift = drift
        self.segments = segments
        self.tunes = tunes
        self.slack = slack
        self.attempts = attempts
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g04.curriculum`.
public enum ArchipelagoCurriculumError: ReasonCodedError, Sendable, Equatable {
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

    /// The stable reason code: "r3-g04.curriculum". Cost: O(1).
    public var reasonCode: String { "r3-g04.curriculum" }
}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
public struct ArchipelagoCurriculumManifest: Sendable, Equatable {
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
    /// The id and budget an authored recipe is checked with: "ha-key" and 50.
    static let keyID: String = "ha-key"

    /// The catalog id, a lowercase slug.
    public let id: String
    /// The seed every generated level derives from (any 64-bit value).
    public let seed: UInt64
    /// The 5 band shapes in band order.
    public let shapes: [ArchipelagoBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [ArchipelagoRecipe]

    /// A checked manifest (see the file header for the ranges and order).
    ///
    /// Cost: O(shapes + recipes · level checks). Deterministic.
    /// - Throws: the first ``ArchipelagoCurriculumError`` (`manifest`, `shape` or `recipe`) in the validation order.
    public init(id: String, seed: UInt64, shapes: [ArchipelagoBandShape],
                authored: [ArchipelagoRecipe]) throws(ArchipelagoCurriculumError) {
        guard CurriculumText.isSlug(id, maxLength: HarmonicArchipelagoLevel.maxIDLength) else {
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

    /// Whether `range` lies within `bounds`.
    private static func within(_ range: ClosedRange<Int>, _ bounds: ClosedRange<Int>) -> Bool {
        CurriculumText.isWithin(range, bounds)
    }

    /// The first out-of-range field of `shape`, or nil.
    private static func shapeProblem(_ shape: ArchipelagoBandShape) -> String? {
        if shape.name.isEmpty || shape.name.count > 32 { return "name" }
        if !HarmonicArchipelagoLevel.islandCounts.contains(shape.islands) { return "islands" }
        if !within(shape.tuned, 1...shape.islands) { return "tuned" }
        if !(1...6).contains(shape.modeCount) { return "modeCount" }
        if !HarmonicArchipelagoLevel.stepCounts.contains(shape.stepCount) || shape.modeCount * shape.stepCount < 2 {
            return "stepCount"
        }
        if !within(shape.stonesPerBridge, 0...HarmonicArchipelagoLevel.maxStonesPerBridge) { return "stonesPerBridge" }
        if !within(shape.volumes, 0...HarmonicArchipelagoLevel.maxVolumes) { return "volumes" }
        if !within(shape.overtones, 0...(shape.islands - 1)) { return "overtones" }
        if !within(shape.drift, HarmonicArchipelagoLevel.drifts) { return "drift" }
        if !HarmonicArchipelagoLevel.segmentCounts.contains(shape.segments) { return "segments" }
        let perIsland: Int = shape.modeCount * shape.stepCount
        var settings: Int = 1
        for _ in 0..<shape.tuned.upperBound {
            settings *= perIsland
            if settings > maxSettings { return "settings" }
        }
        if !within(shape.tunes, 1...30) { return "tunes" }
        if !(0...10).contains(shape.slack) { return "slack" }
        if !(1...10_000).contains(shape.attempts) { return "attempts" }
        return nil
    }

    /// The first refused part of an authored recipe, or nil.
    private static func recipeProblem(_ recipe: ArchipelagoRecipe) -> String? {
        do throws(HarmonicArchipelagoError) {
            _ = try HarmonicArchipelagoLevel(id: keyID, islands: recipe.islands, bridges: recipe.bridges,
                                             stones: recipe.stones, volumes: recipe.volumes,
                                             clearance: recipe.clearance, drift: recipe.drift,
                                             budget: HarmonicArchipelagoLevel.budgets.upperBound)
        } catch {
            return error.field
        }
        var settings: Int = 1
        for island in recipe.islands {
            settings *= island.modes.count * island.steps
            if settings > maxSettings { return "settings" }
        }
        let target: ArchipelagoSettings = recipe.target
        let count: Int = recipe.islands.count
        guard target.modes.count == count, target.steps.count == count else { return "target" }
        var starts: ArchipelagoSettings = ArchipelagoSettings(modes: [], steps: [])
        for index in 0..<count {
            let island: ArchipelagoIsland = recipe.islands[index]
            if target.modes[index] < 0 || target.modes[index] >= island.modes.count { return "target" }
            if target.steps[index] < 0 || target.steps[index] >= island.steps { return "target" }
            if !island.hasModeControl && target.modes[index] != 0 { return "target" }
            if !island.hasPhaseControl && target.steps[index] != 0 { return "target" }
            starts.modes.append(island.startMode)
            starts.steps.append(island.startStep)
        }
        if starts == target { return "start" }
        if !(0...10).contains(recipe.slack) { return "slack" }
        if recipe.idea == nil { return "idea" }
        guard let note = recipe.note, !note.isEmpty, note.count <= maxNoteLength else { return "note" }
        return nil
    }
}

// MARK: - The standard manifest

extension ArchipelagoCurriculumManifest {
    /// The standard curriculum: id "harmonic-archipelago", seed 0x4841_524D_4152_4348 ("HARMARCH"), the band table of
    /// spec clarification 2 and the 10 authored teaching recipes of clarification 3 (research D7).
    ///
    /// Built once; a refusal would be a programming error (the manifest tests prove it valid).
    public static let standard: ArchipelagoCurriculumManifest = {
        do {
            return try ArchipelagoCurriculumManifest(id: "harmonic-archipelago", seed: 0x4841_524D_4152_4348,
                                                     shapes: standardShapes, authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The 5 band shapes of spec clarification 2 (largest setting counts 12, 144, 1,728, 4,096 and 20,736; band 5
    /// with 8 segments per bridge after the probe of T-R03G0403-002, research D6).
    static let standardShapes: [ArchipelagoBandShape] = [
        ArchipelagoBandShape(name: "one-bridge", islands: 2, tuned: 1...1, modeCount: 3, stepCount: 4,
                             stonesPerBridge: 2...3, volumes: 0...0, clearance: false, overtones: 0...0,
                             drift: 0...0, segments: 16, tunes: 1...3, slack: 4, attempts: 400),
        ArchipelagoBandShape(name: "shared-island", islands: 3, tuned: 2...2, modeCount: 3, stepCount: 4,
                             stonesPerBridge: 2...3, volumes: 1...2, clearance: false, overtones: 0...0,
                             drift: 0...0, segments: 16, tunes: 2...5, slack: 3, attempts: 400),
        ArchipelagoBandShape(name: "clearance", islands: 4, tuned: 2...3, modeCount: 3, stepCount: 4,
                             stonesPerBridge: 2...3, volumes: 1...3, clearance: true, overtones: 0...0,
                             drift: 0...0, segments: 16, tunes: 3...7, slack: 3, attempts: 400),
        ArchipelagoBandShape(name: "overtone", islands: 5, tuned: 3...3, modeCount: 4, stepCount: 4,
                             stonesPerBridge: 2...3, volumes: 2...4, clearance: true, overtones: 1...2,
                             drift: 0...0, segments: 16, tunes: 4...9, slack: 2, attempts: 400),
        ArchipelagoBandShape(name: "drift", islands: 6, tuned: 4...4, modeCount: 3, stepCount: 4,
                             stonesPerBridge: 2...3, volumes: 2...4, clearance: true, overtones: 1...2,
                             drift: 8...32, segments: 8, tunes: 5...11, slack: 2, attempts: 400),
    ]

    /// The grid unit u of the authored recipes: 16,384 (research D2; anchors on the 4u lattice, heights in u).
    private static let unit: Int = 16_384

    /// The 10 authored recipes, 2 per band in band order (spec clarification 3, research D7).
    ///
    /// Designed with a floating-point model of `HarmonicArchipelagoField.samples` and `judge` that enumerates every
    /// setting (the compiler's checks with the integer field are the proof), with every stone, volume and clearance
    /// decision of every setting at least 64 grid units from its threshold: each has exactly one solving setting in
    /// the whole space; fewest tunes 3, 2 | 4, 6 | 6, 9 | 10, 12 | 8, 12 (setting counts 12, 12 | 144, 144 | 144,
    /// 1,728 | 4,096, 4,096 | 20,736, 20,736). Stones sit on raised samples of the target's walkway (centre the mean
    /// of the 7 ticks' positions, radius u/8 plus the largest distance to them). The first level tunes only forwards;
    /// the second needs two −1 tunes. In band 2 the storm level without its volume has 2 solving settings, and in
    /// band 3 both levels without their clearance have 2 (two of their bridges cross), so the taught idea is what
    /// makes the answer unique. Bands 1–4 use 16 segments, band 5 uses 8.
    static let standardAuthored: [ArchipelagoRecipe] = [
        // Authored 0 (oneBridge): 3 tunes, 0 of them -1.
        recipe(
            islands: [
                island(0, 0, 3, amplitude: 16_384, modes: [1, 2, 3], steps: 4, phase: 3_072, start: (0, 0)),
                island(1, 0, 4, amplitude: 4_096, modes: [2], steps: 1, phase: 20_000, start: (0, 0)),
            ],
            bridges: [
                bridge(0, 1, segments: 16),
            ],
            stones: [
                stone(0, 0, point(20_480, 0, 41_073), radius: 2_048),
                stone(0, 1, point(45_056, 0, 73_615), radius: 2_048),
            ],
            target: (modes: [1, 0], steps: [2, 0]), slack: 4, idea: .oneBridge,
            note: "Tune the island until its bridge passes both stepping stones in order."),
        // Authored 1 (tuneBack): 2 tunes, 2 of them -1.
        recipe(
            islands: [
                island(0, 0, 2, amplitude: 16_384, modes: [2, 3, 5], steps: 4, phase: 13_312, start: (0, 1)),
                island(0, 1, 5, amplitude: 8_192, modes: [1], steps: 1, phase: 41_000, start: (0, 0)),
            ],
            bridges: [
                bridge(0, 1, segments: 16),
            ],
            stones: [
                stone(0, 0, point(0, 16_384, 37_613), radius: 2_048),
                stone(0, 1, point(0, 40_960, 56_337), radius: 2_048),
            ],
            target: (modes: [2, 0], steps: [0, 0]), slack: 4, idea: .tuneBack,
            note: "Tunes wrap round: one step back can be shorter than three forward."),
        // Authored 2 (sharedIsland): 4 tunes, 3 of them -1.
        recipe(
            islands: [
                island(0, 0, 3, amplitude: 16_384, modes: [1, 2, 4], steps: 4, phase: 46_080, start: (0, 0)),
                island(1, 0, 4, amplitude: 16_384, modes: [1, 3, 4], steps: 4, phase: 19_456, start: (1, 0)),
                island(1, 1, 2, amplitude: 4_096, modes: [3], steps: 1, phase: 30_000, start: (0, 0)),
            ],
            bridges: [
                bridge(0, 1, segments: 16),
                bridge(1, 2, segments: 16),
            ],
            stones: [
                stone(0, 0, point(8_192, 0, 29_522), radius: 2_048),
                stone(0, 1, point(32_768, 0, 41_665), radius: 2_048),
                stone(1, 0, point(65_536, 8_192, 51_788), radius: 2_048),
                stone(1, 1, point(65_536, 24_576, 40_276), radius: 2_048),
            ],
            target: (modes: [2, 0, 0], steps: [3, 1, 0]), slack: 3, idea: .sharedIsland,
            note: "The middle island drives both bridges; tuning it moves the two at once."),
        // Authored 3 (storm): 6 tunes, 2 of them -1.
        recipe(
            islands: [
                island(0, 0, 4, amplitude: 8_192, modes: [3], steps: 1, phase: 12_000, start: (0, 0)),
                island(0, 1, 2, amplitude: 16_384, modes: [2, 3, 5], steps: 4, phase: 63_488, start: (1, 2)),
                island(-1, 1, 5, amplitude: 16_384, modes: [1, 2, 3], steps: 4, phase: 60_416, start: (0, 3)),
            ],
            bridges: [
                bridge(0, 1, segments: 16),
                bridge(1, 2, segments: 16),
            ],
            stones: [
                stone(0, 0, point(0, 8_192, 53_166), radius: 2_048),
                stone(0, 1, point(0, 24_576, 40_606), radius: 2_048),
                stone(1, 0, point(-8_192, 65_536, 57_410), radius: 2_048),
                stone(1, 1, point(-24_576, 65_536, 59_607), radius: 2_048),
            ],
            volumes: [
                storm(point(-32_768, 65_536, 42_895), radius: 2_048),
            ],
            target: (modes: [0, 0, 2], steps: [0, 0, 1]), slack: 3, idea: .storm,
            note: "Storm clouds break any bridge that touches them; steer the wave around."),
        // Authored 4 (clearance): 6 tunes, 1 of them -1.
        recipe(
            islands: [
                island(0, 0, 3, amplitude: 16_384, modes: [1, 3, 5], steps: 4, phase: 30_720, start: (0, 0)),
                island(1, 1, 3, amplitude: 4_096, modes: [1], steps: 1, phase: 16_000, start: (0, 0)),
                island(1, 0, 3, amplitude: 16_384, modes: [1, 3, 5], steps: 4, phase: 11_264, start: (0, 1)),
                island(0, 1, 3, amplitude: 4_096, modes: [3], steps: 1, phase: 50_000, start: (0, 0)),
            ],
            bridges: [
                bridge(0, 1, segments: 16),
                bridge(0, 2, segments: 16),
                bridge(2, 3, segments: 16),
            ],
            stones: [
                stone(0, 0, point(8_192, 8_192, 64_056), radius: 2_048),
                stone(0, 1, point(16_384, 16_384, 60_621), radius: 2_048),
                stone(1, 0, point(8_192, 0, 77_347), radius: 2_048),
                stone(2, 0, point(57_344, 8_192, 62_809), radius: 2_048),
            ],
            clearance: unit / 8,
            target: (modes: [1, 0, 2, 0], steps: [2, 0, 3, 0]), slack: 3, idea: .clearance,
            note: "Two bridges cross; keep their membranes apart where they pass."),
        // Authored 5 (practice): 9 tunes, 2 of them -1.
        recipe(
            islands: [
                island(0, 0, 4, amplitude: 16_384, modes: [1, 3, 5], steps: 4, phase: 52_224, start: (2, 0)),
                island(-1, 1, 4, amplitude: 4_096, modes: [3], steps: 1, phase: 7_000, start: (0, 0)),
                island(-1, 0, 4, amplitude: 16_384, modes: [1, 2, 3], steps: 4, phase: 6_144, start: (0, 3)),
                island(0, 1, 4, amplitude: 16_384, modes: [1, 3, 4], steps: 4, phase: 29_696, start: (1, 0)),
            ],
            bridges: [
                bridge(0, 1, segments: 16),
                bridge(0, 2, segments: 16),
                bridge(2, 3, segments: 16),
            ],
            stones: [
                stone(0, 0, point(-24_576, 24_576, 59_914), radius: 2_048),
                stone(1, 0, point(-8_192, 0, 55_306), radius: 2_048),
                stone(1, 1, point(-20_480, 0, 59_806), radius: 2_048),
                stone(2, 0, point(-49_152, 16_384, 70_186), radius: 2_048),
            ],
            volumes: [
                storm(point(-16_384, 0, 48_550), radius: 2_048),
            ],
            clearance: unit / 8,
            target: (modes: [0, 0, 2, 0], steps: [2, 0, 1, 2]), slack: 3, idea: .practice,
            note: "Three tuned islands, two crossing bridges and a storm to steer around."),
        // Authored 6 (overtone): 10 tunes, 0 of them -1.
        recipe(
            islands: [
                island(0, 0, 4, amplitude: 16_384, modes: [1, 2, 3, 5], steps: 4, phase: 46_080, start: (0, 0)),
                island(1, 0, 3, amplitude: 16_384, modes: [1, 3, 4, 6], steps: 4, phase: 19_456, start: (3, 1)),
                island(1, 1, 5, amplitude: 8_192, modes: [2], steps: 1, phase: 9_000, start: (0, 0)),
                island(0, 1, 3, amplitude: 16_384, modes: [1, 2, 3, 5], steps: 4, phase: 52_224, start: (1, 2)),
                island(-1, 0, 4, amplitude: 4_096, modes: [3], steps: 1, phase: 40_000, start: (0, 0)),
            ],
            bridges: [
                bridge(0, 1, segments: 16),
                bridge(1, 3, segments: 16),
                bridge(0, 2, segments: 16, fixed: [overtone(5, amplitude: 3_000, phase: 12_000)]),
                bridge(0, 4, segments: 16),
            ],
            stones: [
                stone(0, 0, point(8_192, 0, 83_973), radius: 2_048),
                stone(0, 1, point(16_384, 0, 83_613), radius: 2_048),
                stone(1, 0, point(57_344, 8_192, 59_546), radius: 2_048),
                stone(1, 1, point(49_152, 16_384, 56_875), radius: 2_048),
                stone(2, 0, point(8_192, 8_192, 79_433), radius: 2_048),
                stone(3, 0, point(-8_192, 0, 77_111), radius: 2_048),
            ],
            volumes: [
                storm(point(53_248, 12_288, 66_573), radius: 2_048),
            ],
            clearance: unit / 8,
            target: (modes: [2, 0, 0, 3, 0], steps: [1, 3, 0, 0, 0]), slack: 2, idea: .overtone,
            note: "A bridge with its own overtone adds a fixed ripple to the islands' waves."),
        // Authored 7 (practice): 12 tunes, 0 of them -1.
        recipe(
            islands: [
                island(0, 0, 5, amplitude: 16_384, modes: [1, 3, 4, 5], steps: 4, phase: 6_144, start: (3, 3)),
                island(0, -1, 4, amplitude: 8_192, modes: [1], steps: 1, phase: 33_000, start: (0, 0)),
                island(1, -1, 4, amplitude: 16_384, modes: [2, 3, 5, 6], steps: 4, phase: 13_312, start: (0, 0)),
                island(1, 0, 3, amplitude: 4_096, modes: [4], steps: 1, phase: 61_000, start: (0, 0)),
                island(0, 1, 4, amplitude: 16_384, modes: [1, 2, 4, 5], steps: 4, phase: 10_240, start: (2, 1)),
            ],
            bridges: [
                bridge(0, 1, segments: 16, fixed: [overtone(3, amplitude: 4_096, phase: 5_000)]),
                bridge(1, 2, segments: 16),
                bridge(0, 3, segments: 16),
                bridge(0, 4, segments: 16, fixed: [overtone(6, amplitude: 2_048, phase: 47_000)]),
            ],
            stones: [
                stone(0, 0, point(0, -8_192, 71_686), radius: 2_048),
                stone(1, 0, point(8_192, -65_536, 58_008), radius: 2_048),
                stone(1, 1, point(36_864, -65_536, 54_861), radius: 2_048),
                stone(2, 0, point(8_192, 0, 65_700), radius: 2_048),
                stone(3, 0, point(0, 20_480, 86_512), radius: 2_048),
                stone(3, 1, point(0, 28_672, 95_294), radius: 2_048),
            ],
            volumes: [
                storm(point(16_384, -65_536, 54_989), radius: 2_048),
                storm(point(0, 32_768, 82_830), radius: 2_048),
            ],
            clearance: unit / 8,
            target: (modes: [1, 0, 2, 0, 0], steps: [1, 0, 2, 0, 3]), slack: 2, idea: .practice,
            note: "Two overtone bridges and two storms: read each bridge's ripple first."),
        // Authored 8 (drift): 8 tunes, 5 of them -1.
        recipe(
            islands: [
                island(0, 0, 4, amplitude: 16_384, modes: [1, 2, 3], steps: 4, phase: 43_008, start: (0, 0)),
                island(1, 0, 3, amplitude: 16_384, modes: [1, 2, 4], steps: 4, phase: 54_272, start: (0, 0)),
                island(1, 1, 5, amplitude: 4_096, modes: [2], steps: 1, phase: 9_000, start: (0, 0)),
                island(-1, 0, 3, amplitude: 16_384, modes: [2, 3, 5], steps: 4, phase: 26_624, start: (1, 1)),
                island(0, -1, 5, amplitude: 16_384, modes: [1, 3, 4], steps: 4, phase: 19_456, start: (2, 0)),
                island(-1, -1, 4, amplitude: 8_192, modes: [1], steps: 1, phase: 23_000, start: (0, 0)),
            ],
            bridges: [
                bridge(0, 1, segments: 8),
                bridge(1, 2, segments: 8),
                bridge(0, 3, segments: 8, fixed: [overtone(4, amplitude: 3_000, phase: 52_000)]),
                bridge(0, 4, segments: 8),
                bridge(4, 5, segments: 8),
            ],
            stones: [
                stone(0, 0, point(16_384, 0, 75_146), radius: 2_131),
                stone(1, 0, point(65_536, 24_576, 73_881), radius: 2_176),
                stone(2, 0, point(-16_384, 0, 88_852), radius: 2_214),
                stone(3, 0, point(0, -16_384, 94_408), radius: 2_115),
                stone(4, 0, point(-16_384, -65_536, 85_441), radius: 2_086),
            ],
            volumes: [
                storm(point(0, -24_576, 75_313), radius: 2_048),
            ],
            clearance: unit / 8,
            drift: 16,
            target: (modes: [1, 2, 0, 0, 0, 0], steps: [1, 3, 0, 0, 3, 0]), slack: 2, idea: .drift,
            note: "Now the membranes drift: the bridge must hold at every tick as it moves."),
        // Authored 9 (practice): 12 tunes, 2 of them -1.
        recipe(
            islands: [
                island(0, 0, 3, amplitude: 16_384, modes: [1, 3, 4], steps: 4, phase: 6_144, start: (2, 2)),
                island(0, 1, 5, amplitude: 8_192, modes: [3], steps: 1, phase: 14_000, start: (0, 0)),
                island(1, 1, 4, amplitude: 16_384, modes: [1, 2, 5], steps: 4, phase: 52_224, start: (0, 3)),
                island(1, 0, 4, amplitude: 16_384, modes: [2, 3, 4], steps: 4, phase: 6_144, start: (1, 0)),
                island(-1, 0, 2, amplitude: 4_096, modes: [2], steps: 1, phase: 51_000, start: (0, 0)),
                island(-1, -1, 3, amplitude: 16_384, modes: [1, 2, 3], steps: 4, phase: 26_624, start: (2, 1)),
            ],
            bridges: [
                bridge(0, 1, segments: 8, fixed: [overtone(5, amplitude: 2_048, phase: 8_000)]),
                bridge(1, 2, segments: 8),
                bridge(0, 3, segments: 8),
                bridge(0, 4, segments: 8, fixed: [overtone(3, amplitude: 4_096, phase: 30_000)]),
                bridge(4, 5, segments: 8),
            ],
            stones: [
                stone(0, 0, point(0, 16_384, 67_120), radius: 2_175),
                stone(0, 1, point(0, 32_768, 78_829), radius: 2_100),
                stone(1, 0, point(16_384, 65_536, 68_058), radius: 2_064),
                stone(2, 0, point(16_384, 0, 76_331), radius: 2_222),
                stone(3, 0, point(-16_384, 0, 51_057), radius: 2_163),
                stone(4, 0, point(-65_536, -16_384, 44_011), radius: 2_059),
            ],
            volumes: [
                storm(point(24_576, 65_536, 60_581), radius: 2_048),
                storm(point(-65_536, -24_576, 34_209), radius: 2_048),
            ],
            clearance: unit / 8,
            drift: 24,
            target: (modes: [0, 0, 2, 0, 0, 0], steps: [0, 0, 1, 2, 0, 3]), slack: 2, idea: .practice,
            note: "Four tuned islands under drift, overtones and storms: one setting holds."),
    ]

    /// An island at lattice cell (a, b) and height c units: anchor (4u · a, 4u · b, u · c), starting at `start`.
    private static func island(_ a: Int, _ b: Int, _ c: Int, amplitude: Int, modes: [Int], steps: Int, phase: Int,
                               start: (Int, Int)) -> ArchipelagoIsland {
        ArchipelagoIsland(anchor: GridPoint(x: 4 * unit * a, y: 4 * unit * b, z: unit * c), amplitude: amplitude,
                          modes: modes, startMode: start.0, steps: steps, startStep: start.1, phase: phase)
    }

    /// A bridge from island `from` to island `to`.
    private static func bridge(_ from: Int, _ to: Int, segments: Int,
                               fixed: [StandingMode] = []) -> ArchipelagoBridge {
        ArchipelagoBridge(from: from, to: to, segments: segments, fixed: fixed)
    }

    /// A fixed mode (overtone) of a bridge; the values are within the `StandingMode` ranges.
    private static func overtone(_ mode: Int, amplitude: Int, phase: Int) -> StandingMode {
        guard let result = StandingMode(mode: mode, amplitude: amplitude, phase: phase) else {
            preconditionFailure("an authored overtone is a standing mode")
        }
        return result
    }

    /// A grid point.
    private static func point(_ x: Int, _ y: Int, _ z: Int) -> GridPoint {
        GridPoint(x: x, y: y, z: z)
    }

    /// Stepping stone `order` of `bridge`.
    private static func stone(_ bridge: Int, _ order: Int, _ centre: GridPoint, radius: Int) -> ArchipelagoStone {
        ArchipelagoStone(bridge: bridge, order: order, centre: centre, radius: radius)
    }

    /// A spherical storm volume.
    private static func storm(_ centre: GridPoint, radius: Int) -> ArchipelagoVolume {
        ArchipelagoVolume(a: centre, b: centre, radius: radius)
    }

    /// An authored recipe.
    private static func recipe(islands: [ArchipelagoIsland], bridges: [ArchipelagoBridge], stones: [ArchipelagoStone],
                               volumes: [ArchipelagoVolume] = [], clearance: Int = 0, drift: Int = 0,
                               target: (modes: [Int], steps: [Int]), slack: Int, idea: ArchipelagoIdea,
                               note: String) -> ArchipelagoRecipe {
        ArchipelagoRecipe(islands: islands, bridges: bridges, stones: stones, volumes: volumes, clearance: clearance,
                          drift: drift, target: ArchipelagoSettings(modes: target.modes, steps: target.steps),
                          slack: slack, idea: idea, note: note)
    }
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its fewest-tune witness, contrast, teaching tag and variety.
///
/// Invariants of a compiled entry: `tuneCount == tunes.count`, `solvingSettings == 1`, the witness verifies on
/// `level` and `tuneCount ≤ level.budget`. Cost: O(1) to create.
public struct ArchipelagoCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the id is "ha-" and index + 1 in three digits).
    public let index: Int
    /// The band, 0 … 4.
    public let band: Int
    /// The checked level.
    public let level: HarmonicArchipelagoLevel
    /// The solving setting.
    public let target: ArchipelagoSettings
    /// The ±1 tunes from the start to the target (the solver's order).
    public let tunes: [HarmonicArchipelagoPuzzle.Move]
    /// The fewest tunes, `tunes.count`.
    public let tuneCount: Int
    /// The least number of controls whose value differs from the start over all solving settings.
    public let fewestMoves: Int
    /// The number of solving settings in the whole space (1 for every catalog level).
    public let solvingSettings: Int
    /// The puzzle move from the target that breaks the solution and the judge's reason.
    public let contrast: ArchipelagoContrast?
    /// The idea an authored level teaches; nil for generated levels.
    public let idea: ArchipelagoIdea?
    /// The teaching note of an authored level; nil for generated levels.
    public let note: String?
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner`.
    public let variety: [String: Double]

    /// The entry of the given values, unchecked. Cost: O(1).
    public init(index: Int, band: Int, level: HarmonicArchipelagoLevel, target: ArchipelagoSettings,
                tunes: [HarmonicArchipelagoPuzzle.Move], tuneCount: Int, fewestMoves: Int, solvingSettings: Int,
                contrast: ArchipelagoContrast?, idea: ArchipelagoIdea?, note: String?, palette: String,
                variety: [String: Double]) {
        self.index = index
        self.band = band
        self.level = level
        self.target = target
        self.tunes = tunes
        self.tuneCount = tuneCount
        self.fewestMoves = fewestMoves
        self.solvingSettings = solvingSettings
        self.contrast = contrast
        self.idea = idea
        self.note = note
        self.palette = palette
        self.variety = variety
    }
}

/// The compiled catalog: id, seed, entries in catalog order and the rejection totals of the compilation.
public struct ArchipelagoCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resource name in the module bundle: "HarmonicArchipelagoCurriculum" with extension "json".
    public static let resourceName: String = "HarmonicArchipelagoCurriculum"

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [ArchipelagoCurriculumEntry]
    /// The rejected generated candidates by reason, summed over the compilation.
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1).
    public init(id: String, seed: UInt64, entries: [ArchipelagoCurriculumEntry], rejections: [String: Int]) {
        self.id = id
        self.seed = seed
        self.entries = entries
        self.rejections = rejections
    }

    /// `CurriculumText.catalogDigest` of the id and, per entry in order, "<level fingerprint> <tuneCount> <target
    /// mode indices joined by ",">|<target phase steps joined by ",">" (spec clarification 4): 64 lowercase hex
    /// characters.
    ///
    /// Deterministic on every platform. Cost: O(entries · level size).
    public var digest: String {
        var lines: [String] = []
        lines.reserveCapacity(entries.count)
        for entry in entries { lines.append(Self.digestLine(entry)) }
        return CurriculumText.catalogDigest(id: id, lines: lines)
    }

    /// The digest line of `entry` (without its LF).
    static func digestLine(_ entry: ArchipelagoCurriculumEntry) -> String {
        entry.level.fingerprint + " " + String(entry.tuneCount) + " " + CurriculumText.joined(entry.target.modes)
            + "|" + CurriculumText.joined(entry.target.steps)
    }

    /// The stored form: JSON with sorted keys and no whitespace, then one LF (see the file header).
    ///
    /// Deterministic and identical on every platform. Cost: O(size).
    public func encoded() -> Data {
        var stored: [StoredEntry] = []
        stored.reserveCapacity(entries.count)
        for entry in entries { stored.append(StoredEntry(entry)) }
        let document: StoredCurriculum = StoredCurriculum(
            schema: Self.schema, id: id, seed: CurriculumText.seedHex(seed), entries: stored, rejections: rejections,
            digest: digest)
        var data: Data
        do {
            data = try HarmonicArchipelagoLevel.encoder.encode(document)
        } catch {
            preconditionFailure("a catalog always encodes: \(error)")
        }
        data.append(0x0A)
        return data
    }

    /// Decodes and checks a stored catalog. Order: unreadable JSON → `resource`; schema → `schema(n)`; malformed
    /// fields or levels → `resource`; digest → `digest` (see the file header).
    ///
    /// Cost: O(size) plus one level decode per entry. Deterministic.
    /// - Throws: ``ArchipelagoCurriculumError/resource``, ``ArchipelagoCurriculumError/schema(_:)`` or
    ///   ``ArchipelagoCurriculumError/digest``.
    public static func decode(_ data: Data) throws(ArchipelagoCurriculumError) -> ArchipelagoCurriculum {
        let probe: Probe
        do { probe = try JSONDecoder().decode(Probe.self, from: data) } catch { throw .resource }
        guard probe.schema == schema else { throw .schema(probe.schema) }
        let document: StoredCurriculum
        do { document = try JSONDecoder().decode(StoredCurriculum.self, from: data) } catch { throw .resource }
        guard let seed = CurriculumText.seed(hex: document.seed),
              CurriculumText.seedHex(seed) == document.seed else { throw .resource }
        var entries: [ArchipelagoCurriculumEntry] = []
        entries.reserveCapacity(document.entries.count)
        for stored in document.entries { entries.append(try stored.entry()) }
        let catalog: ArchipelagoCurriculum = ArchipelagoCurriculum(id: document.id, seed: seed, entries: entries,
                                                                   rejections: document.rejections)
        guard catalog.digest == document.digest else { throw .digest }
        return catalog
    }

    /// Loads and checks the bundled catalog `HarmonicArchipelagoCurriculum.json` of the module.
    ///
    /// Cost: one file read and ``decode(_:)``. Deterministic for a given resource.
    /// - Throws: ``ArchipelagoCurriculumError/resource`` when the resource is missing or unreadable, else `decode`'s
    ///   error.
    public static func load() throws(ArchipelagoCurriculumError) -> ArchipelagoCurriculum {
        try decode(try resourceData())
    }

    /// The raw bytes of the bundled resource (internal: the tests compare them with a canonical re-encoding).
    static func resourceData() throws(ArchipelagoCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }

    /// The reason of a stored reason text `stone.b.s`, `volume.b.v` or `crossing.i.j`, or nil when it does not parse
    /// (the inverse of `HarmonicArchipelagoField.reasonText` for a non-nil reason).
    static func reason(text: String) -> ArchipelagoReason? {
        let parts: [Substring] = text.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3, let first = Int(parts[1]), let second = Int(parts[2]) else { return nil }
        guard String(first) == parts[1], String(second) == parts[2] else { return nil }
        switch parts[0] {
        case "stone": return .missedStone(bridge: first, stone: second)
        case "volume": return .touchedVolume(bridge: first, volume: second)
        case "crossing": return .crossing(first: first, second: second)
        default: return nil
        }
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

    /// The stored contrast: the puzzle move and the judge's reason text.
    private struct StoredContrast: Codable {
        let island: Int
        let phase: Bool
        let by: Int
        let reason: String
    }

    /// The stored target.
    private struct StoredTarget: Codable {
        let modes: [Int]
        let steps: [Int]
    }

    /// The stored entry; `level` is the level's own canonical JSON object.
    private struct StoredEntry: Codable {
        let index: Int
        let band: Int
        let level: StoredJSONValue
        let target: StoredTarget
        let tunes: [[Int]]
        let tuneCount: Int
        let fewestMoves: Int
        let solvingSettings: Int
        let contrast: StoredContrast?
        let idea: String?
        let note: String?
        let palette: String
        let variety: [String: Double]

        init(_ entry: ArchipelagoCurriculumEntry) {
            index = entry.index
            band = entry.band
            do {
                level = try JSONDecoder().decode(StoredJSONValue.self, from: entry.level.canonicalData())
            } catch {
                preconditionFailure("a level's own JSON always reads back: \(error)")
            }
            target = StoredTarget(modes: entry.target.modes, steps: entry.target.steps)
            var rows: [[Int]] = []
            for move in entry.tunes { rows.append([move.island, move.phase ? 1 : 0, move.by]) }
            tunes = rows
            tuneCount = entry.tuneCount
            fewestMoves = entry.fewestMoves
            solvingSettings = entry.solvingSettings
            if let contrast = entry.contrast {
                self.contrast = StoredContrast(island: contrast.move.island, phase: contrast.move.phase,
                                               by: contrast.move.by,
                                               reason: HarmonicArchipelagoField.reasonText(contrast.reason))
            } else {
                self.contrast = nil
            }
            idea = entry.idea?.rawValue
            note = entry.note
            palette = entry.palette
            variety = entry.variety
        }

        /// The entry, re-checking the level through its own decoder.
        func entry() throws(ArchipelagoCurriculumError) -> ArchipelagoCurriculumEntry {
            var levelData: Data
            do { levelData = try HarmonicArchipelagoLevel.encoder.encode(level) } catch { throw .resource }
            levelData.append(0x0A)
            let decoded: HarmonicArchipelagoLevel
            do { decoded = try HarmonicArchipelagoLevel.decode(levelData) } catch { throw .resource }
            var moves: [HarmonicArchipelagoPuzzle.Move] = []
            for row in tunes {
                guard row.count == 3, row[1] == 0 || row[1] == 1 else { throw .resource }
                moves.append(HarmonicArchipelagoPuzzle.Move(island: row[0], phase: row[1] == 1, by: row[2]))
            }
            guard tuneCount == moves.count else { throw .resource }
            var breaking: ArchipelagoContrast? = nil
            if let contrast {
                guard let reason = ArchipelagoCurriculum.reason(text: contrast.reason) else { throw .resource }
                let move: HarmonicArchipelagoPuzzle.Move = HarmonicArchipelagoPuzzle.Move(
                    island: contrast.island, phase: contrast.phase, by: contrast.by)
                breaking = ArchipelagoContrast(move: move, reason: reason)
            }
            var tag: ArchipelagoIdea? = nil
            if let idea {
                guard let known = ArchipelagoIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            return ArchipelagoCurriculumEntry(
                index: index, band: band, level: decoded,
                target: ArchipelagoSettings(modes: target.modes, steps: target.steps), tunes: moves,
                tuneCount: tuneCount, fewestMoves: fewestMoves, solvingSettings: solvingSettings,
                contrast: breaking, idea: tag, note: note, palette: palette, variety: variety)
        }
    }
}
