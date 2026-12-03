// HarmonicHelixCurriculum — feature R03-G01-03 T-R03G0103-007 (agent B) (FR-R03G0103-001 … 003, 008 … 012;
// SC-R03G0103-004, 005, 007; clarifications 1, 3, 4, 5; research D3 … D5; contracts/curriculum.md). The curriculum of
// Harmonic Helix: the teaching ideas, the recipes (authored and generated levels are both built from a recipe by
// `HarmonicHelixCompiler`), the five band shapes, the manifest (id, seed, shapes, 10 authored recipes), the compiled
// catalog of 100 entries, its digest and its stored JSON resource.
//
// Manifest ranges (checked in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64
// characters (`manifest("id")`); exactly 5 shapes (`manifest("shapes")`); exactly 10 authored recipes
// (`manifest("authored")`); per shape, in band order (`shape(band:reason:)`, reason the field name): name 1 … 32
// characters, spirals 1 … 3, dialsPerSpiral within 1 … 2, steps a non-empty duplicate-free subset of {16, 32},
// maxSettingsPerSpiral 1 … 256, ringsPerSpiral within 1 … 4, volumes within 0 … 4, spin within 0 … 256, moves within
// 1 … 30, slack 0 … 10, harmonics within 1 … 3, samples 2 … 512, attempts 1 … 10,000; per authored recipe, in order
// (`recipe(index:reason:)`): spirals 1 … 3, dials 1 … 8 each naming an existing spiral, target one step per dial
// within 0 … steps − 1, ringSamples one non-empty list of at most 4 per spiral, strictly increasing within
// 0 … samples − 1, ringMargin 0 … 4,096, volumes 0 … 4 with radius 1 … 262,144, spin 0 … 256, slack 0 … 10, an idea,
// and a note of 1 … 80 characters. The level initializer re-checks every derived value when the compiler builds it.
//
// Stored form (schema 1): `JSONEncoder` with `.sortedKeys`, no whitespace, plus one LF; keys `digest`, `entries`, `id`,
// `rejections`, `schema`, `seed` (16 lowercase hex digits, so no JSON reader rounds it). An entry holds `band`,
// `contrast` ({dial, delta, reason} with the block's canonical text; absent when nil), `idea` (absent when nil),
// `index`, `level` (the level's own canonical JSON object, so its fingerprint survives a round trip), `moves`, `note`
// (absent when nil), `palette`, `solvingSettings`, `target`, `turns` ([[dial, delta]]) and `variety` (JSON numbers).
// The digest is the SHA-256 hex (`StableHash`) of "<id>\n" then per entry "<fingerprint> <moves> <target joined by
// ",">\n". Decode order: unreadable JSON or no schema → `resource`; schema other than 1 → `schema(n)`; a missing or
// mistyped field, a level the level decoder refuses, an unknown idea or block text → `resource`; a stored digest that
// differs from the recomputed one → `digest`. Integers and fixed strings only; no clock, no random source.

import Foundation
import VisualCoreMath

/// A teaching idea of the curriculum (spec FR-R03G0103-008), introduced in this order: band 1 `oneDial`,
/// `ringOrder`; band 2 `twoDials`, `volume`; band 3 `twoSpirals`; band 4 `threeSpirals`; band 5 `spin`.
///
/// `practice` tags an authored level that repeats its band's idea with a harder start. Stored as the raw value.
public enum HelixIdea: String, Sendable, Codable, CaseIterable {
    /// One dial turns one spiral (every level uses it).
    case oneDial
    /// A spiral threads 2 or more rings in order.
    case ringOrder
    /// A spiral has 2 dials.
    case twoDials
    /// The level has a forbidden volume.
    case volume
    /// The level has 2 or more spirals.
    case twoSpirals
    /// The level has 3 spirals.
    case threeSpirals
    /// The level spins (spin > 0).
    case spin
    /// An authored level that practises its band's idea with a harder start.
    case practice
}

/// A forbidden sphere of a recipe: the compiler turns it into a ``HelixVolume`` with both ends at `centre`.
///
/// Ranges (checked by the manifest and the level): radius 1 … 262,144, centre within ±1,000,000. Cost: O(1).
public struct HelixVolumeSpec: Sendable, Equatable {
    /// The sphere's centre in grid units.
    public let centre: GridPoint
    /// The sphere's radius in grid units.
    public let radius: Int

    /// The sphere of `centre` and `radius`, unchecked. Cost: O(1).
    public init(centre: GridPoint, radius: Int) {
        self.centre = centre
        self.radius = radius
    }
}

/// The recipe of a level: everything but the exact rings, which the compiler derives from the hidden target.
///
/// The rings of spiral s sit on the target's samples `ringSamples[s]`, in that order up the axis; each ring's centre
/// and radius come from the target's samples over the hold ticks plus `ringMargin`. The dials' `start` values are the
/// start setting. Checked by ``HelixCurriculumManifest/init(id:seed:shapes:authored:)`` for authored recipes and by
/// the level initializer for every derived value. Cost: O(1) to create.
public struct HelixRecipe: Sendable, Equatable {
    /// The spirals with their base phases, rise and samples.
    public let spirals: [HelixSpiral]
    /// The dials; each `start` is the start setting.
    public let dials: [HelixDial]
    /// The hidden solving setting, one step per dial.
    public let target: [Int]
    /// Per spiral: strictly increasing sample indices of the rings (ring order = position in the list).
    public let ringSamples: [[Int]]
    /// Grid units added to each ring's radius beyond the target's spread over the hold ticks.
    public let ringMargin: Int
    /// The forbidden spheres.
    public let volumes: [HelixVolumeSpec]
    /// The spin in phase units per tick.
    public let spin: Int
    /// The extra moves of the budget: budget = min(50, minimal moves + slack).
    public let slack: Int
    /// The idea an authored level teaches; nil for generated recipes.
    public let idea: HelixIdea?
    /// The one-line teaching note of an authored level (at most 80 characters); nil for generated recipes.
    public let note: String?

    /// The recipe of the given values, unchecked. Cost: O(1).
    public init(spirals: [HelixSpiral], dials: [HelixDial], target: [Int], ringSamples: [[Int]], ringMargin: Int,
                volumes: [HelixVolumeSpec], spin: Int, slack: Int, idea: HelixIdea?, note: String?) {
        self.spirals = spirals
        self.dials = dials
        self.target = target
        self.ringSamples = ringSamples
        self.ringMargin = ringMargin
        self.volumes = volumes
        self.spin = spin
        self.slack = slack
        self.idea = idea
        self.note = note
    }
}

/// The shape of a difficulty band: what its generated levels may contain (spec clarification 4, research D3).
///
/// Ranges (checked by the manifest): see the file header. Cost: O(1) to create.
public struct HelixBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The number of spirals, 1 … 3.
    public let spirals: Int
    /// The dials per spiral, within 1 … 2.
    public let dialsPerSpiral: ClosedRange<Int>
    /// The allowed step counts of a dial, a non-empty subset of {16, 32}.
    public let steps: [Int]
    /// The largest product of one spiral's dial steps, 1 … 256.
    public let maxSettingsPerSpiral: Int
    /// The rings per spiral, within 1 … 4.
    public let ringsPerSpiral: ClosedRange<Int>
    /// The forbidden volumes, within 0 … 4.
    public let volumes: ClosedRange<Int>
    /// The spin in phase units per tick, within 0 … 256.
    public let spin: ClosedRange<Int>
    /// The minimal-move range of generated levels, within 1 … 30.
    public let moves: ClosedRange<Int>
    /// The extra moves of each level's budget, 0 … 10.
    public let slack: Int
    /// The harmonics per axis, within 1 … 3.
    public let harmonics: ClosedRange<Int>
    /// The samples per spiral, 2 … 512.
    public let samples: Int
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(1).
    public init(name: String, spirals: Int, dialsPerSpiral: ClosedRange<Int>, steps: [Int], maxSettingsPerSpiral: Int,
                ringsPerSpiral: ClosedRange<Int>, volumes: ClosedRange<Int>, spin: ClosedRange<Int>,
                moves: ClosedRange<Int>, slack: Int, harmonics: ClosedRange<Int>, samples: Int, attempts: Int) {
        self.name = name
        self.spirals = spirals
        self.dialsPerSpiral = dialsPerSpiral
        self.steps = steps
        self.maxSettingsPerSpiral = maxSettingsPerSpiral
        self.ringsPerSpiral = ringsPerSpiral
        self.volumes = volumes
        self.spin = spin
        self.moves = moves
        self.slack = slack
        self.harmonics = harmonics
        self.samples = samples
        self.attempts = attempts
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g01.curriculum`.
public enum HelixCurriculumError: Error, Sendable, Equatable {
    /// The manifest itself: "id", "shapes" (not 5) or "authored" (not 10).
    case manifest(String)
    /// A band shape (0-based band) and the field name that is out of range.
    case shape(band: Int, reason: String)
    /// An authored recipe (0-based index in `authored`) and the field or check that refused it.
    case recipe(index: Int, reason: String)
    /// A generated level (0-based catalog index) found no accepted candidate within its band's attempts; the
    /// rejection counts of that level by reason.
    case exhausted(band: Int, level: Int, rejections: [String: Int])
    /// A stored catalog with another schema (the value found).
    case schema(Int)
    /// A stored catalog whose digest differs from the digest of its entries.
    case digest
    /// A missing, unreadable or malformed stored catalog.
    case resource

    /// The stable reason code: "r3-g01.curriculum". Cost: O(1).
    public var reasonCode: String { "r3-g01.curriculum" }
}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
public struct HelixCurriculumManifest: Sendable, Equatable {
    /// Levels per band: 20.
    public static let perBand: Int = 20
    /// Authored levels at the start of each band: 2.
    public static let authoredPerBand: Int = 2
    /// The number of bands: 5.
    public static let bandCount: Int = 5
    /// The longest teaching note: 80 characters.
    public static let maxNoteLength: Int = 80

    /// The catalog id, a lowercase slug.
    public let id: String
    /// The seed every generated level derives from.
    public let seed: UInt64
    /// The 5 band shapes in band order.
    public let shapes: [HelixBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [HelixRecipe]

    /// A checked manifest (see the file header for the ranges and order).
    ///
    /// Cost: O(shapes + recipes · (dials + rings)). Deterministic.
    /// - Throws: the first ``HelixCurriculumError`` (`manifest`, `shape` or `recipe`) in the validation order.
    public init(id: String, seed: UInt64, shapes: [HelixBandShape],
                authored: [HelixRecipe]) throws(HelixCurriculumError) {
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
        guard scalars.count >= 1, scalars.count <= HarmonicHelixLevel.maxIDLength else { return false }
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
    private static func shapeProblem(_ shape: HelixBandShape) -> String? {
        if shape.name.isEmpty || shape.name.count > 32 { return "name" }
        if !(1...3).contains(shape.spirals) { return "spirals" }
        if !within(shape.dialsPerSpiral, 1...2) { return "dialsPerSpiral" }
        if shape.steps.isEmpty || Set(shape.steps).count != shape.steps.count { return "steps" }
        for steps in shape.steps where steps != 16 && steps != 32 { return "steps" }
        if !(1...256).contains(shape.maxSettingsPerSpiral) { return "maxSettingsPerSpiral" }
        if !within(shape.ringsPerSpiral, 1...4) { return "ringsPerSpiral" }
        if !within(shape.volumes, 0...4) { return "volumes" }
        if !within(shape.spin, 0...256) { return "spin" }
        if !within(shape.moves, 1...30) { return "moves" }
        if !(0...10).contains(shape.slack) { return "slack" }
        if !within(shape.harmonics, 1...3) { return "harmonics" }
        if !(2...512).contains(shape.samples) { return "samples" }
        if !(1...10_000).contains(shape.attempts) { return "attempts" }
        return nil
    }

    /// The first refused field of an authored recipe, or nil.
    private static func recipeProblem(_ recipe: HelixRecipe) -> String? {
        if !HarmonicHelixLevel.spiralCounts.contains(recipe.spirals.count) { return "spirals" }
        if !HarmonicHelixLevel.dialCounts.contains(recipe.dials.count) { return "dials" }
        for dial in recipe.dials where dial.spiral < 0 || dial.spiral >= recipe.spirals.count { return "dials" }
        if recipe.target.count != recipe.dials.count { return "target" }
        for index in 0..<recipe.dials.count where recipe.target[index] < 0
            || recipe.target[index] >= recipe.dials[index].steps {
            return "target"
        }
        if recipe.ringSamples.count != recipe.spirals.count { return "ringSamples" }
        for spiral in 0..<recipe.spirals.count {
            let list: [Int] = recipe.ringSamples[spiral]
            if list.isEmpty || list.count > 4 { return "ringSamples" }
            var previous: Int = -1
            for sample in list {
                if sample <= previous || sample >= recipe.spirals[spiral].samples { return "ringSamples" }
                previous = sample
            }
        }
        if !(0...4_096).contains(recipe.ringMargin) { return "ringMargin" }
        if recipe.volumes.count > 4 { return "volumes" }
        for volume in recipe.volumes where !HarmonicHelixLevel.radii.contains(volume.radius) { return "volumes" }
        if !(0...256).contains(recipe.spin) { return "spin" }
        if !(0...10).contains(recipe.slack) { return "slack" }
        if recipe.idea == nil { return "idea" }
        guard let note = recipe.note, !note.isEmpty, note.count <= maxNoteLength else { return "note" }
        return nil
    }
}

// MARK: - The standard manifest

extension HelixCurriculumManifest {
    /// The standard curriculum: id "harmonic-helix", seed 0x48484C5843555252, the band table of spec clarification 4
    /// and research D3, and the 10 authored teaching recipes of clarification 3.
    ///
    /// Authored geometry: spirals of 32 samples, rise 1,024, one x and one y harmonic of amplitude 8,192 and frequency
    /// 1,024 (x phase 16,384, y phase 0: half a circle of radius 8 world units up the axis); spirals side by side carry
    /// a constant x offset (an x harmonic of frequency 0 and phase 16,384). Dials turn harmonic 0 of x or y. Rings
    /// sit where the target's curve is unique among the dial's steps; starts are a few steps from the target.
    public static let standard: HelixCurriculumManifest = {
        do {
            return try HelixCurriculumManifest(id: "harmonic-helix", seed: 0x4848_4C58_4355_5252,
                                               shapes: standardShapes, authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The 5 band shapes of spec clarification 4 (research D3: steps per spiral multiply to at most 256).
    static let standardShapes: [HelixBandShape] = [
        HelixBandShape(name: "first-turn", spirals: 1, dialsPerSpiral: 1...1, steps: [16], maxSettingsPerSpiral: 256,
                       ringsPerSpiral: 1...2, volumes: 0...0, spin: 0...0, moves: 2...6, slack: 4, harmonics: 1...2,
                       samples: 32, attempts: 2_000),
        HelixBandShape(name: "two-dials", spirals: 1, dialsPerSpiral: 2...2, steps: [16], maxSettingsPerSpiral: 256,
                       ringsPerSpiral: 2...3, volumes: 0...1, spin: 0...0, moves: 3...10, slack: 3, harmonics: 1...2,
                       samples: 32, attempts: 2_000),
        HelixBandShape(name: "two-spirals", spirals: 2, dialsPerSpiral: 1...2, steps: [16], maxSettingsPerSpiral: 256,
                       ringsPerSpiral: 2...3, volumes: 1...2, spin: 0...0, moves: 5...14, slack: 3, harmonics: 1...3,
                       samples: 32, attempts: 2_000),
        HelixBandShape(name: "three-spirals", spirals: 3, dialsPerSpiral: 1...2, steps: [16, 32],
                       maxSettingsPerSpiral: 256, ringsPerSpiral: 2...3, volumes: 1...3, spin: 0...0, moves: 8...22,
                       slack: 2, harmonics: 1...3, samples: 32, attempts: 2_000),
        HelixBandShape(name: "spin", spirals: 3, dialsPerSpiral: 1...2, steps: [16, 32], maxSettingsPerSpiral: 256,
                       ringsPerSpiral: 2...4, volumes: 2...4, spin: 64...256, moves: 10...30, slack: 2,
                       harmonics: 1...3, samples: 32, attempts: 2_000),
    ]

    /// The 10 authored recipes, 2 per band in band order (spec clarification 3).
    ///
    /// Minimal moves measured with a floating-point model of the judge while drafting (the compiler's checks are the
    /// proof): 3, 4 | 4, 6 | 6, 7 | 8, 14 | 3, 13, each with one solving setting at the minimal distance.
    static let standardAuthored: [HelixRecipe] = [
        // Band 1: one dial; then two rings in order.
        authoredRecipe(spirals: [helix(offset: 0)], dials: [dial(0, .x, start: 8)], target: [5],
                       rings: [[22]], slack: 4, idea: .oneDial,
                       note: "Turn the dial until the spiral threads the ring."),
        authoredRecipe(spirals: [helix(offset: 0)], dials: [dial(0, .x, start: 15)], target: [3],
                       rings: [[10, 26]], slack: 4, idea: .ringOrder,
                       note: "A spiral threads its rings in order, from the bottom up."),
        // Band 2: two dials on one spiral; then a sphere that rules out the mirrored answer.
        authoredRecipe(spirals: [helix(offset: 0)], dials: [dial(0, .x, start: 4), dial(0, .y, start: 4)],
                       target: [2, 6], rings: [[12, 28]], slack: 3, idea: .twoDials,
                       note: "Two dials shape one spiral: one bends it across, one front to back."),
        authoredRecipe(spirals: [helix(offset: 0)], dials: [dial(0, .x, start: 6)], target: [0],
                       rings: [[8]], volumes: [sphere(x: 5_793, y: 5_793, z: 24_576, radius: 1_024)], slack: 3,
                       idea: .volume, note: "Two answers thread the ring; only one keeps clear of the sphere."),
        // Band 3: two spirals side by side; then three dials over two spirals.
        authoredRecipe(spirals: [helix(offset: -12_000), helix(offset: 12_000)],
                       dials: [dial(0, .x, start: 8), dial(1, .x, start: 0)], target: [5, 3],
                       rings: [[6, 22], [10, 26]], slack: 3, idea: .twoSpirals,
                       note: "Each spiral has its own dial and its own rings."),
        authoredRecipe(spirals: [helix(offset: -12_000), helix(offset: 12_000)],
                       dials: [dial(0, .x, start: 4), dial(0, .y, start: 4), dial(1, .x, start: 9)],
                       target: [2, 6, 6], rings: [[12, 28], [4, 20]], slack: 3, idea: .practice,
                       note: "Two spirals, three dials: settle one spiral at a time."),
        // Band 4: three spirals; then a finer dial of 32 steps among four dials.
        authoredRecipe(spirals: [helix(offset: -24_000), helix(offset: 0), helix(offset: 24_000)],
                       dials: [dial(0, .x, start: 8), dial(1, .x, start: 1), dial(2, .x, start: 9)],
                       target: [5, 3, 6], rings: [[6, 22], [10, 26], [4, 20]], slack: 2, idea: .threeSpirals,
                       note: "Three spirals now; every one must thread its own rings."),
        authoredRecipe(spirals: [helix(offset: -24_000), helix(offset: 0), helix(offset: 24_000)],
                       dials: [dial(0, .x, steps: 32, start: 26), dial(1, .x, start: 0), dial(1, .y, start: 10),
                               dial(2, .x, start: 13)],
                       target: [22, 2, 6, 9], rings: [[10, 26], [12, 28], [14, 30]], slack: 2, idea: .practice,
                       note: "A dial of 32 steps turns in finer steps than one of 16."),
        // Band 5: one spinning spiral; then three spirals spinning twice as fast.
        authoredRecipe(spirals: [helix(offset: 0)], dials: [dial(0, .x, start: 8)], target: [5],
                       rings: [[6, 22]], spin: 64, slack: 2, idea: .spin,
                       note: "The helix spins; the spiral must hold its rings for six ticks."),
        authoredRecipe(spirals: [helix(offset: -24_000), helix(offset: 0), helix(offset: 24_000)],
                       dials: [dial(0, .x, start: 9), dial(1, .x, start: 14), dial(2, .x, start: 2)],
                       target: [5, 3, 6], rings: [[6, 22], [10, 26], [4, 20]], spin: 128, slack: 2, idea: .practice,
                       note: "Three spinning spirals: every one must hold for six ticks."),
    ]

    /// The authored spiral: x = 8,192 · sin(phase 16,384) and y = 8,192 · sin(phase 0) at frequency 1,024, 32 samples,
    /// rise 1,024; a non-zero `offset` adds the constant x harmonic {offset, 0, 16,384}.
    private static func helix(offset: Int32) -> HelixSpiral {
        var x: [Harmonic] = [Harmonic(amplitude: 8_192, frequency: 1_024, phase: 16_384)]
        if offset != 0 { x.append(Harmonic(amplitude: offset, frequency: 0, phase: 16_384)) }
        let y: [Harmonic] = [Harmonic(amplitude: 8_192, frequency: 1_024, phase: 0)]
        return HelixSpiral(x: x, y: y, rise: 1_024, samples: 32)
    }

    /// A dial on harmonic 0 of `axis` of `spiral`.
    private static func dial(_ spiral: Int, _ axis: HelixAxis, steps: Int = 16, start: Int) -> HelixDial {
        HelixDial(spiral: spiral, axis: axis, harmonic: 0, steps: steps, start: start)
    }

    /// A forbidden sphere.
    private static func sphere(x: Int, y: Int, z: Int, radius: Int) -> HelixVolumeSpec {
        HelixVolumeSpec(centre: GridPoint(x: x, y: y, z: z), radius: radius)
    }

    /// An authored recipe with ring margin 96.
    private static func authoredRecipe(spirals: [HelixSpiral], dials: [HelixDial], target: [Int], rings: [[Int]],
                                       volumes: [HelixVolumeSpec] = [], spin: Int = 0, slack: Int, idea: HelixIdea,
                                       note: String) -> HelixRecipe {
        HelixRecipe(spirals: spirals, dials: dials, target: target, ringSamples: rings, ringMargin: 96,
                    volumes: volumes, spin: spin, slack: slack, idea: idea, note: note)
    }
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its minimal witness, contrast, teaching tag and variety.
///
/// Invariants of a compiled entry: `moves == turns.count`, the witness verifies on `level` and `moves ≤ level.budget`.
/// Cost: O(1) to create.
public struct HelixCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the id is "hh-" and index + 1 in three digits).
    public let index: Int
    /// The band, 0 … 4.
    public let band: Int
    /// The checked level.
    public let level: HarmonicHelixLevel
    /// The minimal solving setting, one step per dial.
    public let target: [Int]
    /// The ±1 turns from the start to the target (the solver's order).
    public let turns: [HelixMove]
    /// The minimal move count, `turns.count`.
    public let moves: Int
    /// The number of solving settings of the level.
    public let solvingSettings: UInt64
    /// The ±1 turn from the target that breaks the solution and its block reason.
    public let contrast: HelixContrast?
    /// The idea an authored level teaches; nil for generated levels.
    public let idea: HelixIdea?
    /// The teaching note of an authored level; nil for generated levels.
    public let note: String?
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner`.
    public let variety: [String: Double]

    /// The entry of the given values, unchecked. Cost: O(1).
    public init(index: Int, band: Int, level: HarmonicHelixLevel, target: [Int], turns: [HelixMove], moves: Int,
                solvingSettings: UInt64, contrast: HelixContrast?, idea: HelixIdea?, note: String?, palette: String,
                variety: [String: Double]) {
        self.index = index
        self.band = band
        self.level = level
        self.target = target
        self.turns = turns
        self.moves = moves
        self.solvingSettings = solvingSettings
        self.contrast = contrast
        self.idea = idea
        self.note = note
        self.palette = palette
        self.variety = variety
    }
}

/// The compiled catalog: id, seed, entries in catalog order and the rejection totals of the compilation.
public struct HelixCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resource name in the module bundle: "HarmonicHelixCurriculum" with extension "json".
    public static let resourceName: String = "HarmonicHelixCurriculum"

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [HelixCurriculumEntry]
    /// The rejected generated candidates by reason, summed over the compilation.
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1).
    public init(id: String, seed: UInt64, entries: [HelixCurriculumEntry], rejections: [String: Int]) {
        self.id = id
        self.seed = seed
        self.entries = entries
        self.rejections = rejections
    }

    /// The lowercase hex SHA-256 (`StableHash`) of "<id>\n" then, per entry in order,
    /// "<level fingerprint> <moves> <target steps joined by ",">\n" (spec FR-R03G0103-010).
    ///
    /// Deterministic on every platform. Cost: O(entries · level size).
    public var digest: String {
        var text: String = id + "\n"
        for entry in entries {
            var steps: String = ""
            for index in 0..<entry.target.count {
                if index > 0 { steps += "," }
                steps += String(entry.target[index])
            }
            text += entry.level.fingerprint + " " + String(entry.moves) + " " + steps + "\n"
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
            data = try HarmonicHelixLevel.encoder.encode(document)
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
    /// - Throws: ``HelixCurriculumError/resource``, ``HelixCurriculumError/schema(_:)`` or
    ///   ``HelixCurriculumError/digest``.
    public static func decode(_ data: Data) throws(HelixCurriculumError) -> HelixCurriculum {
        let probe: Probe
        do { probe = try JSONDecoder().decode(Probe.self, from: data) } catch { throw .resource }
        guard probe.schema == schema else { throw .schema(probe.schema) }
        let document: StoredCurriculum
        do { document = try JSONDecoder().decode(StoredCurriculum.self, from: data) } catch { throw .resource }
        guard document.seed.utf8.count == 16, let seed = UInt64(document.seed, radix: 16),
              hex(seed) == document.seed else { throw .resource }
        var entries: [HelixCurriculumEntry] = []
        entries.reserveCapacity(document.entries.count)
        for stored in document.entries { entries.append(try stored.entry()) }
        let catalog: HelixCurriculum = HelixCurriculum(id: document.id, seed: seed, entries: entries,
                                                       rejections: document.rejections)
        guard catalog.digest == document.digest else { throw .digest }
        return catalog
    }

    /// Loads and checks the bundled catalog `HarmonicHelixCurriculum.json` of the module.
    ///
    /// Cost: one file read and ``decode(_:)``.
    /// - Throws: ``HelixCurriculumError/resource`` when the resource is missing or unreadable, else `decode`'s error.
    public static func load() throws(HelixCurriculumError) -> HelixCurriculum {
        try decode(try resourceData())
    }

    /// The raw bytes of the bundled resource (internal: the tests compare them with a fresh compile).
    static func resourceData() throws(HelixCurriculumError) -> Data {
        guard let url = Bundle.module.url(forResource: resourceName, withExtension: "json") else { throw .resource }
        do { return try Data(contentsOf: url) } catch { throw .resource }
    }

    /// `value` as 16 lowercase hex digits.
    static func hex(_ value: UInt64) -> String {
        let digits: String = String(value, radix: 16)
        return String(repeating: "0", count: 16 - digits.count) + digits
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

    /// The stored contrast: the turn and the block's canonical text.
    private struct StoredContrast: Codable {
        let dial: Int
        let delta: Int
        let reason: String
    }

    /// The stored entry; `level` is the level's own canonical JSON object.
    private struct StoredEntry: Codable {
        let index: Int
        let band: Int
        let level: JSONValue
        let target: [Int]
        let turns: [[Int]]
        let moves: Int
        let solvingSettings: UInt64
        let contrast: StoredContrast?
        let idea: String?
        let note: String?
        let palette: String
        let variety: [String: Double]

        init(_ entry: HelixCurriculumEntry) {
            index = entry.index
            band = entry.band
            do {
                level = try JSONDecoder().decode(JSONValue.self, from: entry.level.encoded())
            } catch {
                preconditionFailure("a level's own JSON always reads back: \(error)")
            }
            target = entry.target
            var pairs: [[Int]] = []
            for turn in entry.turns { pairs.append([turn.dial, turn.delta]) }
            turns = pairs
            moves = entry.moves
            solvingSettings = entry.solvingSettings
            if let contrast = entry.contrast {
                self.contrast = StoredContrast(dial: contrast.move.dial, delta: contrast.move.delta,
                                               reason: contrast.reason.text)
            } else {
                self.contrast = nil
            }
            idea = entry.idea?.rawValue
            note = entry.note
            palette = entry.palette
            variety = entry.variety
        }

        /// The entry, re-checking the level through its own decoder.
        func entry() throws(HelixCurriculumError) -> HelixCurriculumEntry {
            var levelData: Data
            do { levelData = try HarmonicHelixLevel.encoder.encode(level) } catch { throw .resource }
            levelData.append(0x0A)
            let decoded: HarmonicHelixLevel
            do { decoded = try HarmonicHelixLevel.decode(levelData) } catch { throw .resource }
            var moveList: [HelixMove] = []
            for pair in turns {
                guard pair.count == 2 else { throw .resource }
                moveList.append(HelixMove(dial: pair[0], delta: pair[1]))
            }
            var breaking: HelixContrast? = nil
            if let contrast {
                guard let block = HelixBlock(text: contrast.reason) else { throw .resource }
                breaking = HelixContrast(move: HelixMove(dial: contrast.dial, delta: contrast.delta), reason: block)
            }
            var tag: HelixIdea? = nil
            if let idea {
                guard let known = HelixIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            return HelixCurriculumEntry(index: index, band: band, level: decoded, target: target, turns: moveList,
                                        moves: moves, solvingSettings: solvingSettings, contrast: breaking,
                                        idea: tag, note: note, palette: palette, variety: variety)
        }
    }
}

/// A JSON value of a level's stored form (objects, arrays, integers, booleans and strings), so a level can be
/// embedded as its own canonical object and re-encoded byte for byte with the same encoder.
private indirect enum JSONValue: Codable, Equatable {
    case bool(Bool)
    case int(Int)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    init(from decoder: any Decoder) throws {
        let container: any SingleValueDecodingContainer = try decoder.singleValueContainer()
        if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Int.self) {
            self = .int(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode([JSONValue].self) {
            self = .array(value)
        } else if let value = try? container.decode([String: JSONValue].self) {
            self = .object(value)
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "not a level JSON value")
        }
    }

    func encode(to encoder: any Encoder) throws {
        var container: any SingleValueEncodingContainer = encoder.singleValueContainer()
        switch self {
        case .bool(let value): try container.encode(value)
        case .int(let value): try container.encode(value)
        case .string(let value): try container.encode(value)
        case .array(let value): try container.encode(value)
        case .object(let value): try container.encode(value)
        }
    }
}
