// RippleClockworkCurriculum — feature R03-G02-03 T-R03G0203-007 (agent B) (FR-R03G0203-001, 002, 008 … 012;
// SC-R03G0203-004, 005, 007; clarifications 1, 3, 4, 5; research D2 … D5; contracts/curriculum.md). The curriculum of
// Ripple Clockwork: the teaching ideas, the recipes (authored and generated levels are both built from a recipe by
// `RippleClockworkCompiler`), the five band shapes, the manifest (id, seed, shapes, 10 authored recipes), the compiled
// catalog of 100 entries, its digest and its stored JSON resource.
//
// Manifest ranges (checked in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64
// characters (`manifest("id")`); exactly 5 shapes (`manifest("shapes")`); exactly 10 authored recipes
// (`manifest("authored")`); per shape, in band order (`shape(band:reason:)`, reason the field name): name 1 … 32
// characters, gears within 1 … 8, dials 0 … gears.lowerBound, steps a non-empty duplicate-free list of powers of two
// 4 … 1,024, selectors 0 … min(4, gears.lowerBound), ratioChoices 0 or 2 … 8 (2 … 8 when selectors > 0), at least one
// control ("controls"), the largest setting count (largest steps ^ dials · ratioChoices ^ selectors) at most 2,048
// ("settings"), nodes within 1 … 12, volumes within 0 … 16, moves within 1 … 30, slack 0 … 10, margin 0 … 65,536,
// clearance 0 … 262,144, attempts 1 … 10,000; per authored recipe, in order (`recipe(index:reason:)`): gears 1 … 8 in
// the level ranges ("gears"), dials 0 … 8 on distinct existing gears with power-of-two steps 4 … 1,024 and a start in
// range ("dials"), selectors 0 … 4 on distinct existing gears with 2 … 8 strictly increasing ratios within 1 … 8 and a
// start in range ("ratios"), at least one control ("controls"), a setting count of at most 2,048 ("settings"), the
// target one in-range value per control ("target"), a start that differs from the target ("start", so the start cost
// is at least 1), nodeTicks 1 … 12 ticks within 0 … 511, increasing, at least 16 apart including the wrap past 511
// ("nodeTicks"), margin 0 … 65,536, volumes 0 … 16 with tick 0 … 511, offset and axis within ±262,144 per coordinate
// and radius 1 … 262,144 ("volumes"), slack 0 … 10, an idea, and a note of 1 … 80 characters. The level initializer
// re-checks every derived value when the compiler builds it.
//
// Stored form (schema 1): `JSONEncoder` with `.sortedKeys`, no whitespace, plus one LF; keys `digest`, `entries`, `id`,
// `rejections`, `schema`, `seed` (16 lowercase hex digits, so no JSON reader rounds it). An entry holds `band`,
// `contrast` ({control, delta, reason} with the block's canonical text; absent when nil), `idea` (absent when nil),
// `index`, `level` (the level's own canonical JSON object, so its fingerprint survives a round trip), `moveCount`,
// `moves` ([[control, delta]]), `note` (absent when nil), `palette`, `solvingSettings`, `target` ({dialSteps,
// ratioIndices}) and `variety` (JSON numbers). The digest is the SHA-256 hex (`StableHash`) of "<id>\n" then per entry
// "<fingerprint> <moveCount> <target dial steps joined by ","> <target ratio indices joined by "," or "-" when
// empty>\n". Decode order: unreadable JSON or no schema → `resource`; schema other than 1 → `schema(n)`; a missing or
// mistyped field, a level the level decoder refuses, an unknown idea or block text → `resource`; a stored digest that
// differs from the recomputed one → `digest`. Integers and fixed strings only; no clock, no random source.

import Foundation
import VisualCoreMath

/// A teaching idea of the curriculum (spec FR-R03G0203-008), introduced in this order: band 1 `oneDial`,
/// `nodeOrder`; band 2 `twoDials`, `volume`; band 3 `ratio`; band 4 `threeDials`; band 5 `twoRatios`.
///
/// `practice` tags an authored level that repeats its band's idea with a harder start. Stored as the raw value.
public enum ClockIdea: String, Sendable, Codable, CaseIterable {
    /// One dial moves the wave point (every level uses it).
    case oneDial
    /// The point visits 2 or more nodes in order.
    case nodeOrder
    /// The level has 2 or more dials.
    case twoDials
    /// The level has a forbidden volume.
    case volume
    /// The level has a ratio selector.
    case ratio
    /// The level has 3 dials.
    case threeDials
    /// The level has 2 ratio selectors.
    case twoRatios
    /// An authored level that practises its band's idea with a harder start.
    case practice
}

/// A forbidden capsule of a recipe, placed relative to the hidden target's path (research D2).
///
/// The compiler builds the capsule with end a = (the target's tick position at `tick`) + `offset`, end b = a + `axis`
/// (a sphere when `axis` is zero) and `radius`. Ranges (checked by the manifest for authored recipes, by the level for
/// every derived end): tick 0 … 511, offset and axis within ±262,144 per coordinate, radius 1 … 262,144. Cost: O(1).
public struct ClockVolumeSpec: Sendable, Equatable {
    /// The tick of the target's path the capsule is placed from, 0 … 511.
    public let tick: Int
    /// The first end's offset from the target's position at `tick`, in grid units.
    public let offset: GridPoint
    /// The second end minus the first end, in grid units (zero for a sphere).
    public let axis: GridPoint
    /// The capsule radius in grid units, 1 … 262,144.
    public let radius: Int

    /// The capsule spec of `tick`, `offset`, `axis` and `radius`, unchecked. Cost: O(1).
    public init(tick: Int, offset: GridPoint, axis: GridPoint, radius: Int) {
        self.tick = tick
        self.offset = offset
        self.axis = axis
        self.radius = radius
    }
}

/// The recipe of a level: everything but the exact nodes and capsules, which the compiler derives from the target.
///
/// Node i sits on the target's path at `nodeTicks[i]`: its centre is the rounded mean of the target's 5 hold-tick
/// positions and its radius the ceiling of the largest distance to them plus `margin` (research D2). The dials' and
/// selectors' `start` values are the start setting. Checked by
/// ``ClockCurriculumManifest/init(id:seed:shapes:authored:)`` for authored recipes and by the level initializer for
/// every derived value. Cost: O(1) to create.
public struct ClockRecipe: Sendable, Equatable {
    /// The gears, largest first.
    public let gears: [ClockGear]
    /// The phase dials; each `start` is the start step.
    public let dials: [PhaseDial]
    /// The ratio selectors; each `start` is the start index.
    public let ratios: [RatioSelector]
    /// The hidden solving setting: one step per dial and one index per selector.
    public let target: ClockSettings
    /// The first hold tick of each node, increasing, at least 16 apart (node order = position in the list).
    public let nodeTicks: [Int]
    /// Grid units added to each node's radius beyond the target's spread over the hold ticks.
    public let margin: Int
    /// The forbidden capsules, placed from the target's path.
    public let volumes: [ClockVolumeSpec]
    /// The extra moves of the budget: budget = min(50, minimal moves + slack).
    public let slack: Int
    /// The idea an authored level teaches; nil for generated recipes.
    public let idea: ClockIdea?
    /// The one-line teaching note of an authored level (at most 80 characters); nil for generated recipes.
    public let note: String?

    /// The recipe of the given values, unchecked. Cost: O(1).
    public init(gears: [ClockGear], dials: [PhaseDial], ratios: [RatioSelector], target: ClockSettings,
                nodeTicks: [Int], margin: Int, volumes: [ClockVolumeSpec], slack: Int, idea: ClockIdea?,
                note: String?) {
        self.gears = gears
        self.dials = dials
        self.ratios = ratios
        self.target = target
        self.nodeTicks = nodeTicks
        self.margin = margin
        self.volumes = volumes
        self.slack = slack
        self.idea = idea
        self.note = note
    }
}

/// The shape of a difficulty band: what its generated levels may contain (spec clarification 4, research D2, D3).
///
/// Ranges (checked by the manifest): see the file header. Cost: O(1) to create.
public struct ClockBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The number of gears, within 1 … 8.
    public let gears: ClosedRange<Int>
    /// The number of phase dials, 0 … gears.lowerBound (on the largest gears).
    public let dials: Int
    /// The allowed step counts of a dial: powers of two 4 … 1,024.
    public let steps: [Int]
    /// The number of ratio selectors, 0 … min(4, gears.lowerBound) (on the smallest gears).
    public let selectors: Int
    /// The allowed ratios per selector: 0 (no selector) or 2 … 8.
    public let ratioChoices: Int
    /// The number of nodes, within 1 … 12.
    public let nodes: ClosedRange<Int>
    /// The number of forbidden capsules, within 0 … 16.
    public let volumes: ClosedRange<Int>
    /// The minimal-move range of generated levels, within 1 … 30.
    public let moves: ClosedRange<Int>
    /// The extra moves of each level's budget, 0 … 10.
    public let slack: Int
    /// Grid units added to each node's radius, 0 … 65,536.
    public let margin: Int
    /// Grid units between the target's path and a generated capsule's surface, 0 … 262,144.
    public let clearance: Int
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(1).
    public init(name: String, gears: ClosedRange<Int>, dials: Int, steps: [Int], selectors: Int, ratioChoices: Int,
                nodes: ClosedRange<Int>, volumes: ClosedRange<Int>, moves: ClosedRange<Int>, slack: Int, margin: Int,
                clearance: Int, attempts: Int) {
        self.name = name
        self.gears = gears
        self.dials = dials
        self.steps = steps
        self.selectors = selectors
        self.ratioChoices = ratioChoices
        self.nodes = nodes
        self.volumes = volumes
        self.moves = moves
        self.slack = slack
        self.margin = margin
        self.clearance = clearance
        self.attempts = attempts
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g02.curriculum`.
public enum ClockCurriculumError: Error, Sendable, Equatable {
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

    /// The stable reason code: "r3-g02.curriculum". Cost: O(1).
    public var reasonCode: String { "r3-g02.curriculum" }
}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
public struct ClockCurriculumManifest: Sendable, Equatable {
    /// Levels per band: 20.
    public static let perBand: Int = 20
    /// Authored levels at the start of each band: 2.
    public static let authoredPerBand: Int = 2
    /// The number of bands: 5.
    public static let bandCount: Int = 5
    /// The longest teaching note: 80 characters.
    public static let maxNoteLength: Int = 80
    /// The largest setting count of a level: 2,048.
    public static let maxSettings: Int = 2_048
    /// The least gap in ticks between two node ticks (and across the wrap past tick 511): 16.
    public static let nodeGap: Int = 16

    /// The catalog id, a lowercase slug.
    public let id: String
    /// The seed every generated level derives from.
    public let seed: UInt64
    /// The 5 band shapes in band order.
    public let shapes: [ClockBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [ClockRecipe]

    /// A checked manifest (see the file header for the ranges and order).
    ///
    /// Cost: O(shapes + recipes · (gears + controls + nodes + volumes)). Deterministic.
    /// - Throws: the first ``ClockCurriculumError`` (`manifest`, `shape` or `recipe`) in the validation order.
    public init(id: String, seed: UInt64, shapes: [ClockBandShape],
                authored: [ClockRecipe]) throws(ClockCurriculumError) {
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
        guard scalars.count >= 1, scalars.count <= RippleClockworkLevel.maxIDLength else { return false }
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

    /// Whether `steps` is a power of two within the level's dial step range (4 … 1,024).
    private static func isDialSteps(_ steps: Int) -> Bool {
        RippleClockworkLevel.dialSteps.contains(steps) && (steps & (steps - 1)) == 0
    }

    /// `base` raised to `exponent` (≥ 0), or nil when it exceeds ``maxSettings``.
    private static func boundedPower(_ base: Int, _ exponent: Int) -> Int? {
        var product: Int = 1
        for _ in 0..<max(0, exponent) {
            product *= base
            if product > maxSettings { return nil }
        }
        return product
    }

    /// The first out-of-range field of `shape`, or nil.
    private static func shapeProblem(_ shape: ClockBandShape) -> String? {
        if shape.name.isEmpty || shape.name.count > 32 { return "name" }
        if !within(shape.gears, RippleClockworkLevel.gearCounts) { return "gears" }
        if shape.dials < 0 || shape.dials > shape.gears.lowerBound { return "dials" }
        if shape.steps.isEmpty || Set(shape.steps).count != shape.steps.count { return "steps" }
        for steps in shape.steps where !isDialSteps(steps) { return "steps" }
        if shape.selectors < 0 || shape.selectors > min(RippleClockworkLevel.selectorCounts.upperBound,
                                                         shape.gears.lowerBound) {
            return "selectors"
        }
        let choicesInRange: Bool = RippleClockworkLevel.allowedCounts.contains(shape.ratioChoices)
        if shape.ratioChoices != 0 && !choicesInRange { return "ratioChoices" }
        if shape.selectors > 0 && !choicesInRange { return "ratioChoices" }
        if shape.dials + shape.selectors < 1 { return "controls" }
        let largest: Int = shape.steps.max() ?? 1
        guard let dialSettings = boundedPower(largest, shape.dials),
              let ratioSettings = boundedPower(max(1, shape.ratioChoices), shape.selectors),
              dialSettings * ratioSettings <= maxSettings else { return "settings" }
        if !within(shape.nodes, RippleClockworkLevel.nodeCounts) { return "nodes" }
        if !within(shape.volumes, RippleClockworkLevel.volumeCounts) { return "volumes" }
        if !within(shape.moves, 1...30) { return "moves" }
        if !(0...10).contains(shape.slack) { return "slack" }
        if !(0...65_536).contains(shape.margin) { return "margin" }
        if !(0...262_144).contains(shape.clearance) { return "clearance" }
        if !(1...10_000).contains(shape.attempts) { return "attempts" }
        return nil
    }

    /// The first refused field of an authored recipe, or nil.
    private static func recipeProblem(_ recipe: ClockRecipe) -> String? {
        if let reason = controlProblem(recipe) { return reason }
        if let reason = nodeProblem(recipe.nodeTicks) { return reason }
        if !(0...65_536).contains(recipe.margin) { return "margin" }
        if !RippleClockworkLevel.volumeCounts.contains(recipe.volumes.count) { return "volumes" }
        let spread: ClosedRange<Int> = -262_144...262_144
        for volume in recipe.volumes {
            let ends: [Int] = [volume.offset.x, volume.offset.y, volume.offset.z,
                               volume.axis.x, volume.axis.y, volume.axis.z]
            for value in ends where !spread.contains(value) { return "volumes" }
            if !RippleClockworkLevel.ticks.contains(volume.tick) { return "volumes" }
            if !RippleClockworkLevel.radii.contains(volume.radius) { return "volumes" }
        }
        if !(0...10).contains(recipe.slack) { return "slack" }
        if recipe.idea == nil { return "idea" }
        guard let note = recipe.note, !note.isEmpty, note.count <= maxNoteLength else { return "note" }
        return nil
    }

    /// The first refused gear, dial, selector, setting-count, target or start field of `recipe`, or nil.
    private static func controlProblem(_ recipe: ClockRecipe) -> String? {
        if !RippleClockworkLevel.gearCounts.contains(recipe.gears.count) { return "gears" }
        for gear in recipe.gears {
            if !RippleClockworkLevel.gearRadii.contains(gear.radius) || !RippleClockworkLevel.lifts.contains(gear.lift)
                || !RippleClockworkLevel.gearRatios.contains(gear.ratio)
                || !RippleClockworkLevel.phases.contains(gear.phase) {
                return "gears"
            }
        }
        if !RippleClockworkLevel.dialCounts.contains(recipe.dials.count) { return "dials" }
        var dialGears: Set<Int> = []
        for dial in recipe.dials {
            if dial.gear < 0 || dial.gear >= recipe.gears.count || !dialGears.insert(dial.gear).inserted {
                return "dials"
            }
            if !isDialSteps(dial.steps) || dial.start < 0 || dial.start >= dial.steps { return "dials" }
        }
        if !RippleClockworkLevel.selectorCounts.contains(recipe.ratios.count) { return "ratios" }
        var selectorGears: Set<Int> = []
        for selector in recipe.ratios {
            if selector.gear < 0 || selector.gear >= recipe.gears.count
                || !selectorGears.insert(selector.gear).inserted {
                return "ratios"
            }
            if !RippleClockworkLevel.allowedCounts.contains(selector.allowed.count) { return "ratios" }
            var previous: Int = 0
            for ratio in selector.allowed {
                if ratio <= previous || !RippleClockworkLevel.gearRatios.contains(ratio) { return "ratios" }
                previous = ratio
            }
            if selector.start < 0 || selector.start >= selector.allowed.count { return "ratios" }
        }
        if recipe.dials.count + recipe.ratios.count < 1 { return "controls" }
        var count: Int = 1
        for dial in recipe.dials {
            count *= dial.steps
            if count > maxSettings { return "settings" }
        }
        for selector in recipe.ratios {
            count *= selector.allowed.count
            if count > maxSettings { return "settings" }
        }
        let target: ClockSettings = recipe.target
        if target.dialSteps.count != recipe.dials.count || target.ratioIndices.count != recipe.ratios.count {
            return "target"
        }
        for index in 0..<recipe.dials.count where target.dialSteps[index] < 0
            || target.dialSteps[index] >= recipe.dials[index].steps {
            return "target"
        }
        for index in 0..<recipe.ratios.count where target.ratioIndices[index] < 0
            || target.ratioIndices[index] >= recipe.ratios[index].allowed.count {
            return "target"
        }
        var starts: [Int] = []
        for dial in recipe.dials { starts.append(dial.start) }
        var indices: [Int] = []
        for selector in recipe.ratios { indices.append(selector.start) }
        if ClockSettings(dialSteps: starts, ratioIndices: indices) == target { return "start" }
        return nil
    }

    /// "nodeTicks" when the ticks are not 1 … 12 increasing values within 0 … 511 at least ``nodeGap`` apart
    /// (including the gap from the last tick past 511 to the first), else nil.
    private static func nodeProblem(_ ticks: [Int]) -> String? {
        guard RippleClockworkLevel.nodeCounts.contains(ticks.count) else { return "nodeTicks" }
        for tick in ticks where !RippleClockworkLevel.ticks.contains(tick) { return "nodeTicks" }
        for index in 1..<ticks.count where ticks[index] - ticks[index - 1] < nodeGap { return "nodeTicks" }
        if ticks.count > 1, let first = ticks.first, let last = ticks.last,
           first + RippleClockworkLevel.cycle - last < nodeGap {
            return "nodeTicks"
        }
        return nil
    }
}

// MARK: - The standard manifest

extension ClockCurriculumManifest {
    /// The standard curriculum: id "ripple-clockwork", seed 0x5249504C45434C4B, the band table of spec clarification
    /// 4 and research D3, and the 10 authored teaching recipes of clarification 3.
    ///
    /// Authored geometry (research D3): gear radii fall with the gear index (gear 0 the largest, 22,528 … 32,768),
    /// distinct base ratios, dials on the largest gears, selectors on the smallest; node ticks well apart and away
    /// from tick 0 (where every ratio gives the same angle); capsules placed off the target's path.
    public static let standard: ClockCurriculumManifest = {
        do {
            return try ClockCurriculumManifest(id: "ripple-clockwork", seed: 0x5249_504C_4543_4C4B,
                                               shapes: standardShapes, authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The 5 band shapes of spec clarification 4 (setting counts at most 16, 256, 768, 1,024 and 2,048).
    static let standardShapes: [ClockBandShape] = [
        ClockBandShape(name: "first-dial", gears: 2...2, dials: 1, steps: [16], selectors: 0, ratioChoices: 0,
                       nodes: 1...2, volumes: 0...0, moves: 2...6, slack: 4, margin: 800, clearance: 1_500,
                       attempts: 2_000),
        ClockBandShape(name: "two-dials", gears: 2...3, dials: 2, steps: [8, 16], selectors: 0, ratioChoices: 0,
                       nodes: 2...2, volumes: 0...1, moves: 3...10, slack: 3, margin: 700, clearance: 1_500,
                       attempts: 2_000),
        ClockBandShape(name: "ratio", gears: 3...3, dials: 2, steps: [8, 16], selectors: 1, ratioChoices: 3,
                       nodes: 2...3, volumes: 1...2, moves: 4...12, slack: 3, margin: 600, clearance: 1_500,
                       attempts: 2_000),
        ClockBandShape(name: "three-dials", gears: 3...4, dials: 3, steps: [8], selectors: 1, ratioChoices: 2,
                       nodes: 2...3, volumes: 1...3, moves: 6...13, slack: 2, margin: 500, clearance: 1_500,
                       attempts: 2_000),
        ClockBandShape(name: "two-ratios", gears: 4...4, dials: 3, steps: [8], selectors: 2, ratioChoices: 2,
                       nodes: 3...4, volumes: 2...4, moves: 8...14, slack: 2, margin: 400, clearance: 1_500,
                       attempts: 2_000),
    ]

    /// The 10 authored recipes, 2 per band in band order (spec clarification 3).
    ///
    /// Minimal moves measured with a floating-point model of the judge while drafting (the compiler's checks are the
    /// proof): 4, 4 | 6, 6 | 6, 13 | 11, 13 | 8, 14, each with one solving setting at the minimal cost. In the volume
    /// level the nearest setting that holds the node (1 move) touches the capsule, so the answer goes round (6).
    static let standardAuthored: [ClockRecipe] = [
        // Band 1: one dial and one node; then two nodes in order.
        authoredRecipe(gears: [gear(24_576, 6_144, 1, 0), gear(9_216, -3_072, 3, 8_192)],
                       dials: [dial(0, 16, 1)], target: settings([5]), ticks: [96], margin: 800, slack: 4,
                       idea: .oneDial, note: "Turn the dial until the wave point sits in the node."),
        authoredRecipe(gears: [gear(24_576, 4_096, 1, 0), gear(11_264, -5_120, 2, 20_480)],
                       dials: [dial(0, 16, 14)], target: settings([10]), ticks: [64, 288], margin: 800, slack: 4,
                       idea: .nodeOrder, note: "The point visits the nodes in order and holds in each one."),
        // Band 2: two dials; then a capsule that rules out the nearest answer.
        authoredRecipe(gears: [gear(26_624, 5_120, 1, 0), gear(13_312, -4_096, 2, 0),
                               gear(5_120, 2_048, 4, 40_960)],
                       dials: [dial(0, 16, 0), dial(1, 8, 3)], target: settings([3, 6]), ticks: [48, 224],
                       margin: 700, slack: 3,
                       idea: .twoDials, note: "Two dials each turn a gear; the wave point is their sum."),
        authoredRecipe(gears: [gear(22_528, 3_072, 1, 0), gear(12_288, -6_144, 3, 0)],
                       dials: [dial(0, 16, 12), dial(1, 8, 1)], target: settings([9, 6]), ticks: [40],
                       margin: 1_500, volumes: [sphere(218, -36_552, 17_578, 5_070, radius: 1_329)], slack: 3,
                       idea: .volume, note: "The nearest answer grazes the capsule; take the longer way round."),
        // Band 3: a ratio selector; then two dials, a selector, three nodes and a capsule.
        authoredRecipe(gears: [gear(24_576, 4_096, 1, 0), gear(12_288, -4_096, 2, 16_384),
                               gear(6_144, 3_072, 3, 0)],
                       dials: [dial(0, 16, 13)], ratios: [selector(2, [2, 3, 5], 0)], target: settings([1], [2]),
                       ticks: [128, 320], margin: 600, slack: 3,
                       idea: .ratio, note: "A ratio selector changes how fast its gear turns."),
        authoredRecipe(gears: [gear(26_624, 2_048, 1, 8_192), gear(14_336, -6_144, 2, 0),
                               gear(7_168, 4_096, 3, 24_576)],
                       dials: [dial(0, 16, 3), dial(1, 8, 6)], ratios: [selector(2, [1, 3, 4], 2)],
                       target: settings([10, 2], [0]), ticks: [90, 250, 410], margin: 600,
                       volumes: [sphere(170, 2_611, -1_549, 0, radius: 1_536)], slack: 3,
                       idea: .practice, note: "Two dials and a selector: settle the largest gear first."),
        // Band 4: three dials; then three dials, a selector and two capsules.
        authoredRecipe(gears: [gear(28_672, 4_096, 1, 0), gear(14_336, -2_048, 2, 0), gear(7_168, 6_144, 3, 0),
                               gear(3_072, -1_024, 5, 16_384)],
                       dials: [dial(0, 8, 0), dial(1, 8, 5), dial(2, 8, 2)], target: settings([3, 1, 6]),
                       ticks: [112, 368], margin: 500,
                       volumes: [sphere(240, 2_757, -1_270, 0, radius: 1_536)], slack: 2,
                       idea: .threeDials, note: "Three dials now; the largest gear moves the point the most."),
        authoredRecipe(gears: [gear(30_720, 3_072, 1, 4_096), gear(16_384, -5_120, 2, 0), gear(8_192, 2_048, 3, 0),
                               gear(4_096, 3_072, 4, 32_768)],
                       dials: [dial(0, 8, 6), dial(1, 8, 0), dial(2, 8, 4)], ratios: [selector(3, [3, 5], 1)],
                       target: settings([2, 4, 0], [0]), ticks: [70, 230, 400], margin: 500,
                       volumes: [capsule(150, -2_723, -561, 0, axisZ: -3_072, radius: 1_280),
                                 sphere(320, 1_431, -2_383, 0, radius: 1_280)], slack: 2,
                       idea: .practice, note: "Three dials, a selector and two capsules: plan the whole cycle."),
        // Band 5: two selectors; then every control, four nodes and three capsules.
        authoredRecipe(gears: [gear(28_672, 4_096, 1, 0), gear(14_336, -3_072, 2, 8_192), gear(7_168, 2_048, 3, 0),
                               gear(4_096, 5_120, 4, 0)],
                       dials: [dial(0, 8, 1), dial(1, 8, 6), dial(2, 8, 3)],
                       ratios: [selector(2, [3, 4], 1), selector(3, [4, 5], 0)],
                       target: settings([4, 3, 3], [0, 1]), ticks: [60, 200, 330], margin: 400,
                       volumes: [sphere(130, 1_197, -2_222, 0, radius: 1_024),
                                 sphere(270, 2_412, 744, 0, radius: 1_024)], slack: 2,
                       idea: .twoRatios, note: "Two selectors: each small gear can change its speed."),
        authoredRecipe(gears: [gear(32_768, 2_048, 1, 0), gear(18_432, -4_096, 2, 0), gear(9_216, 6_144, 3, 16_384),
                               gear(4_608, -2_048, 5, 0)],
                       dials: [dial(0, 8, 6), dial(1, 8, 2), dial(2, 8, 7)],
                       ratios: [selector(2, [2, 3], 0), selector(3, [4, 5], 1)],
                       target: settings([2, 6, 3], [1, 0]), ticks: [40, 150, 280, 420], margin: 400,
                       volumes: [sphere(10, -526, 2_775, 0, radius: 1_024),
                                 capsule(202, -2_307, -1_629, 0, axisZ: 2_048, radius: 1_024),
                                 sphere(378, 2_706, 808, 0, radius: 1_024)], slack: 2,
                       idea: .practice, note: "Every control at once: four nodes, three capsules, one answer."),
    ]

    /// A gear of `radius`, `lift`, `ratio` and `phase`.
    private static func gear(_ radius: Int, _ lift: Int, _ ratio: Int, _ phase: Int) -> ClockGear {
        ClockGear(radius: radius, lift: lift, ratio: ratio, phase: phase)
    }

    /// A dial on `gear` with `steps` and start step `start`.
    private static func dial(_ gear: Int, _ steps: Int, _ start: Int) -> PhaseDial {
        PhaseDial(gear: gear, steps: steps, start: start)
    }

    /// A selector on `gear` over `allowed`, starting at index `start`.
    private static func selector(_ gear: Int, _ allowed: [Int], _ start: Int) -> RatioSelector {
        RatioSelector(gear: gear, allowed: allowed, start: start)
    }

    /// The settings of `steps` and `indices`.
    private static func settings(_ steps: [Int], _ indices: [Int] = []) -> ClockSettings {
        ClockSettings(dialSteps: steps, ratioIndices: indices)
    }

    /// A sphere offset by (x, y, z) from the target's position at `tick`.
    private static func sphere(_ tick: Int, _ x: Int, _ y: Int, _ z: Int, radius: Int) -> ClockVolumeSpec {
        ClockVolumeSpec(tick: tick, offset: GridPoint(x: x, y: y, z: z), axis: GridPoint(x: 0, y: 0, z: 0),
                        radius: radius)
    }

    /// A vertical capsule offset by (x, y, z) from the target's position at `tick`, its axis `axisZ` long.
    private static func capsule(_ tick: Int, _ x: Int, _ y: Int, _ z: Int, axisZ: Int,
                                radius: Int) -> ClockVolumeSpec {
        ClockVolumeSpec(tick: tick, offset: GridPoint(x: x, y: y, z: z), axis: GridPoint(x: 0, y: 0, z: axisZ),
                        radius: radius)
    }

    /// An authored recipe.
    private static func authoredRecipe(gears: [ClockGear], dials: [PhaseDial], ratios: [RatioSelector] = [],
                                       target: ClockSettings, ticks: [Int], margin: Int,
                                       volumes: [ClockVolumeSpec] = [], slack: Int, idea: ClockIdea,
                                       note: String) -> ClockRecipe {
        ClockRecipe(gears: gears, dials: dials, ratios: ratios, target: target, nodeTicks: ticks, margin: margin,
                    volumes: volumes, slack: slack, idea: idea, note: note)
    }
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its minimal witness, contrast, teaching tag and variety.
///
/// Invariants of a compiled entry: `moveCount == moves.count`, the witness verifies on `level` and
/// `moveCount ≤ level.budget`. Cost: O(1) to create.
public struct ClockCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the id is "rc-" and index + 1 in three digits).
    public let index: Int
    /// The band, 0 … 4.
    public let band: Int
    /// The checked level.
    public let level: RippleClockworkLevel
    /// The minimal solving setting.
    public let target: ClockSettings
    /// The ±1 moves from the start to the target (the solver's order).
    public let moves: [ClockMove]
    /// The minimal move count, `moves.count`.
    public let moveCount: Int
    /// The number of solving settings of the level (the solver's whole-search count).
    public let solvingSettings: UInt64
    /// The ±1 move from the target that breaks the solution and its block reason.
    public let contrast: ClockContrast?
    /// The idea an authored level teaches; nil for generated levels.
    public let idea: ClockIdea?
    /// The teaching note of an authored level; nil for generated levels.
    public let note: String?
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner`.
    public let variety: [String: Double]

    /// The entry of the given values, unchecked. Cost: O(1).
    public init(index: Int, band: Int, level: RippleClockworkLevel, target: ClockSettings, moves: [ClockMove],
                moveCount: Int, solvingSettings: UInt64, contrast: ClockContrast?, idea: ClockIdea?, note: String?,
                palette: String, variety: [String: Double]) {
        self.index = index
        self.band = band
        self.level = level
        self.target = target
        self.moves = moves
        self.moveCount = moveCount
        self.solvingSettings = solvingSettings
        self.contrast = contrast
        self.idea = idea
        self.note = note
        self.palette = palette
        self.variety = variety
    }
}

/// The compiled catalog: id, seed, entries in catalog order and the rejection totals of the compilation.
public struct ClockCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resource name in the module bundle: "RippleClockworkCurriculum" with extension "json".
    public static let resourceName: String = "RippleClockworkCurriculum"

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [ClockCurriculumEntry]
    /// The rejected generated candidates by reason, summed over the compilation.
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1).
    public init(id: String, seed: UInt64, entries: [ClockCurriculumEntry], rejections: [String: Int]) {
        self.id = id
        self.seed = seed
        self.entries = entries
        self.rejections = rejections
    }

    /// The lowercase hex SHA-256 (`StableHash`) of "<id>\n" then, per entry in order, "<level fingerprint>
    /// <moveCount> <target dial steps joined by ","> <target ratio indices joined by "," or "-" when empty>\n"
    /// (spec clarification 5).
    ///
    /// Deterministic on every platform. Cost: O(entries · level size).
    public var digest: String {
        var text: String = id + "\n"
        for entry in entries {
            let ratios: String = entry.target.ratioIndices.isEmpty ? "-" : Self.joined(entry.target.ratioIndices)
            text += entry.level.fingerprint + " " + String(entry.moveCount) + " "
                + Self.joined(entry.target.dialSteps) + " " + ratios + "\n"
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
            data = try RippleClockworkLevel.encoder.encode(document)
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
    /// - Throws: ``ClockCurriculumError/resource``, ``ClockCurriculumError/schema(_:)`` or
    ///   ``ClockCurriculumError/digest``.
    public static func decode(_ data: Data) throws(ClockCurriculumError) -> ClockCurriculum {
        let probe: Probe
        do { probe = try JSONDecoder().decode(Probe.self, from: data) } catch { throw .resource }
        guard probe.schema == schema else { throw .schema(probe.schema) }
        let document: StoredCurriculum
        do { document = try JSONDecoder().decode(StoredCurriculum.self, from: data) } catch { throw .resource }
        guard document.seed.utf8.count == 16, let seed = UInt64(document.seed, radix: 16),
              hex(seed) == document.seed else { throw .resource }
        var entries: [ClockCurriculumEntry] = []
        entries.reserveCapacity(document.entries.count)
        for stored in document.entries { entries.append(try stored.entry()) }
        let catalog: ClockCurriculum = ClockCurriculum(id: document.id, seed: seed, entries: entries,
                                                       rejections: document.rejections)
        guard catalog.digest == document.digest else { throw .digest }
        return catalog
    }

    /// Loads and checks the bundled catalog `RippleClockworkCurriculum.json` of the module.
    ///
    /// Cost: one file read and ``decode(_:)``.
    /// - Throws: ``ClockCurriculumError/resource`` when the resource is missing or unreadable, else `decode`'s error.
    public static func load() throws(ClockCurriculumError) -> ClockCurriculum {
        try decode(try resourceData())
    }

    /// The raw bytes of the bundled resource (internal: the tests compare them with a canonical re-encoding).
    static func resourceData() throws(ClockCurriculumError) -> Data {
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

    /// The stored contrast: the move and the block's canonical text.
    private struct StoredContrast: Codable {
        let control: Int
        let delta: Int
        let reason: String
    }

    /// The stored entry; `level` is the level's own canonical JSON object.
    private struct StoredEntry: Codable {
        let index: Int
        let band: Int
        let level: JSONValue
        let target: ClockSettings
        let moves: [[Int]]
        let moveCount: Int
        let solvingSettings: UInt64
        let contrast: StoredContrast?
        let idea: String?
        let note: String?
        let palette: String
        let variety: [String: Double]

        init(_ entry: ClockCurriculumEntry) {
            index = entry.index
            band = entry.band
            do {
                level = try JSONDecoder().decode(JSONValue.self, from: entry.level.encoded())
            } catch {
                preconditionFailure("a level's own JSON always reads back: \(error)")
            }
            target = entry.target
            var pairs: [[Int]] = []
            for move in entry.moves { pairs.append([move.control, move.delta]) }
            moves = pairs
            moveCount = entry.moveCount
            solvingSettings = entry.solvingSettings
            if let contrast = entry.contrast {
                self.contrast = StoredContrast(control: contrast.move.control, delta: contrast.move.delta,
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
        func entry() throws(ClockCurriculumError) -> ClockCurriculumEntry {
            var levelData: Data
            do { levelData = try RippleClockworkLevel.encoder.encode(level) } catch { throw .resource }
            levelData.append(0x0A)
            let decoded: RippleClockworkLevel
            do { decoded = try RippleClockworkLevel.decode(levelData) } catch { throw .resource }
            var moveList: [ClockMove] = []
            for pair in moves {
                guard pair.count == 2 else { throw .resource }
                moveList.append(ClockMove(control: pair[0], delta: pair[1]))
            }
            var breaking: ClockContrast? = nil
            if let contrast {
                guard let block = ClockBlock(text: contrast.reason) else { throw .resource }
                breaking = ClockContrast(move: ClockMove(control: contrast.control, delta: contrast.delta),
                                         reason: block)
            }
            var tag: ClockIdea? = nil
            if let idea {
                guard let known = ClockIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            return ClockCurriculumEntry(index: index, band: band, level: decoded, target: target, moves: moveList,
                                        moveCount: moveCount, solvingSettings: solvingSettings, contrast: breaking,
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
