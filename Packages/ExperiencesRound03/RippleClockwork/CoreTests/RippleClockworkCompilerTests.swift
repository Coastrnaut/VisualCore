// RippleClockworkCompilerTests — feature R03-G02-03 T-R03G0203-004 (agent A) (FR-R03G0203-003 … 008;
// SC-R03G0203-002, 003, 005; clarifications 2, 4 and 5; research D2, D3, D5; contracts/curriculum.md). The
// compiler's pieces on fixed and seeded inputs, never the full catalog (the curriculum tests compile that, one band
// per case):
// - construction: 7 fixed recipes (1 … 4 gears, dials of 4 … 32 steps, 0 … 2 selectors, 1 … 4 nodes with a window
//   wrapping past tick 511, lifts, far volumes) place every node at the rounded mean of the target's 5 hold-tick
//   positions with radius ⌈max distance⌉ + margin, build every volume from its spec, and their target solves (`judge`);
//   the compiler's own refusals name the first bad value;
// - generation: 40 seeded draws per standard band shape stay inside the shape (gears, dials and steps, selectors and
//   ratio choices, at most 2,048 settings, nodes and gaps, volumes, start cost in the shape's moves); deterministic;
// - acceptance: a one-gear level (radius 16,384, ratio 1, one dial of 16 steps, so one dial step moves the whole path
//   by the chord 2 · 16,384 · sin(π / 16) ≈ 6,393 grid units while a node is about 400 + margin wide) gives trivial,
//   targetFails (a volume on the path, or over everything, where the solver alone reports unsolvable), ambiguous
//   (margin 8,000: steps 15, 0 and 1 solve, the start 8 is 7 moves from two of them), outOfBand, overBudget and
//   accepted levels; a two-gear level with a selector and a one-gear level with a far volume are accepted; every
//   accepted level (≤ 256 settings: the fixtures and seeded band-1 candidates) is checked by a brute force that uses
//   only the public `judge`: minimal moves, exactly one minimal solving setting, and `solveDetailed`'s count;
// - geometry key: equal for levels differing only in id and starts, different when a node moves; ideas: the data
//   model's feature-use rules; ids and the variety plan of the standard manifest.
// Time: about 450 judgements (a handful with volumes) and about 60 solves. Explicit types, plain loops, no mutation
// inside an expectation.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import RippleClockworkCore

@Suite struct RippleClockworkCompilerTests {
    typealias Compiler = RippleClockworkCompiler
    typealias Level = RippleClockworkLevel
    typealias Field = RippleClockworkField

    /// The fixed seed of the seeded draws.
    static let seed: UInt64 = 0x5230_3347_3032_0300
    /// Seeded generate draws per band shape.
    static let drawsPerShape: Int = 40
    /// Seeded attempts on the first band shape when looking for accepted candidates.
    static let acceptAttempts: Int = 40
    /// The largest setting count the brute force enumerates.
    static let bruteCap: Int = 256

    // MARK: Fixed recipes

    /// A point.
    static func p(_ x: Int, _ y: Int, _ z: Int) -> GridPoint {
        GridPoint(x: x, y: y, z: z)
    }

    /// The one-gear recipe: radius 16,384, ratio 1, one dial of 16 steps, target step 0, the given start.
    static func dialRecipe(start: Int, margin: Int, ticks: [Int] = [0], volumes: [ClockVolumeSpec] = [],
                           slack: Int = 2) -> ClockRecipe {
        let gear: ClockGear = ClockGear(radius: 16_384, lift: 0, ratio: 1, phase: 0)
        let dial: PhaseDial = PhaseDial(gear: 0, steps: 16, start: start)
        let target: ClockSettings = ClockSettings(dialSteps: [0], ratioIndices: [])
        return ClockRecipe(gears: [gear], dials: [dial], ratios: [], target: target, nodeTicks: ticks, margin: margin,
                           volumes: volumes, slack: slack, idea: nil, note: nil)
    }

    /// Two gears: a dial of 8 steps on gear 0 and a selector [2, 3] on gear 1; target (0, 1); nodes at ticks 0 and
    /// 128 (where the two ratios put gear 1 a quarter turn apart, √2 · 4,096 ≈ 5,793 grid units).
    static func selectorRecipe(dialStart: Int, selectorStart: Int) -> ClockRecipe {
        let gears: [ClockGear] = [ClockGear(radius: 16_384, lift: 0, ratio: 1, phase: 0),
                                  ClockGear(radius: 4_096, lift: 0, ratio: 2, phase: 9_000)]
        let dial: PhaseDial = PhaseDial(gear: 0, steps: 8, start: dialStart)
        let selector: RatioSelector = RatioSelector(gear: 1, allowed: [2, 3], start: selectorStart)
        let target: ClockSettings = ClockSettings(dialSteps: [0], ratioIndices: [1])
        return ClockRecipe(gears: gears, dials: [dial], ratios: [selector], target: target, nodeTicks: [0, 128],
                           margin: 96, volumes: [], slack: 2, idea: nil, note: nil)
    }

    /// Three gears with lifts: dials on gears 0 and 1, a selector on gear 2, three nodes, one far volume.
    static func threeGearRecipe() -> ClockRecipe {
        let gears: [ClockGear] = [ClockGear(radius: 20_000, lift: 1_000, ratio: 1, phase: 0),
                                  ClockGear(radius: 9_000, lift: -500, ratio: 2, phase: 0),
                                  ClockGear(radius: 3_000, lift: 300, ratio: 4, phase: 12_000)]
        let dials: [PhaseDial] = [PhaseDial(gear: 0, steps: 8, start: 3), PhaseDial(gear: 1, steps: 4, start: 1)]
        let selector: RatioSelector = RatioSelector(gear: 2, allowed: [3, 4], start: 0)
        let far: ClockVolumeSpec = ClockVolumeSpec(tick: 200, offset: p(300_000, 0, 0), axis: p(0, 0, 2_048),
                                                   radius: 1_024)
        let target: ClockSettings = ClockSettings(dialSteps: [1, 2], ratioIndices: [1])
        return ClockRecipe(gears: gears, dials: dials, ratios: [selector], target: target, nodeTicks: [10, 100, 300],
                           margin: 200, volumes: [far], slack: 3, idea: nil, note: nil)
    }

    /// Four gears, three dials, two selectors (one sharing gear 2 with a dial), four nodes, two far volumes.
    static func fourGearRecipe() -> ClockRecipe {
        let gears: [ClockGear] = [ClockGear(radius: 24_000, lift: 2_000, ratio: 1, phase: 100),
                                  ClockGear(radius: 11_000, lift: -1_500, ratio: 3, phase: 2_000),
                                  ClockGear(radius: 5_000, lift: 800, ratio: 2, phase: 30_000),
                                  ClockGear(radius: 2_000, lift: 0, ratio: 5, phase: 50_000)]
        let dials: [PhaseDial] = [PhaseDial(gear: 0, steps: 8, start: 0), PhaseDial(gear: 1, steps: 8, start: 4),
                                  PhaseDial(gear: 2, steps: 8, start: 7)]
        let selectors: [RatioSelector] = [RatioSelector(gear: 2, allowed: [2, 5], start: 0),
                                          RatioSelector(gear: 3, allowed: [1, 6], start: 1)]
        let first: ClockVolumeSpec = ClockVolumeSpec(tick: 70, offset: p(0, -400_000, 0), axis: p(5_000, 0, 0),
                                                     radius: 3_000)
        let second: ClockVolumeSpec = ClockVolumeSpec(tick: 330, offset: p(0, 0, 500_000), axis: p(0, 0, 0),
                                                      radius: 2_000)
        let target: ClockSettings = ClockSettings(dialSteps: [3, 0, 5], ratioIndices: [1, 0])
        return ClockRecipe(gears: gears, dials: dials, ratios: selectors, target: target,
                           nodeTicks: [5, 140, 260, 400], margin: 400, volumes: [first, second], slack: 2, idea: nil,
                           note: nil)
    }

    /// One lifted gear of ratio 2 with a dial of 32 steps and one node whose window wraps (509 … 511, 0, 1).
    static func wrapRecipe() -> ClockRecipe {
        let gear: ClockGear = ClockGear(radius: 12_000, lift: 6_000, ratio: 2, phase: 0)
        let dial: PhaseDial = PhaseDial(gear: 0, steps: 32, start: 10)
        let target: ClockSettings = ClockSettings(dialSteps: [20], ratioIndices: [])
        return ClockRecipe(gears: [gear], dials: [dial], ratios: [], target: target, nodeTicks: [509], margin: 96,
                           volumes: [], slack: 2, idea: nil, note: nil)
    }

    /// The fixed construction recipes.
    static func fixedRecipes() -> [ClockRecipe] {
        [dialRecipe(start: 3, margin: 96), dialRecipe(start: 8, margin: 8_000),
         dialRecipe(start: 3, margin: 96, ticks: [0, 256]), selectorRecipe(dialStart: 2, selectorStart: 0),
         threeGearRecipe(), fourGearRecipe(), wrapRecipe()]
    }

    /// The level of `recipe` with id "rc-test"; the test fails (and returns nil) when it is refused.
    static func build(_ recipe: ClockRecipe, budget: Int = 50) -> Level? {
        do {
            return try Compiler.level(from: recipe, id: "rc-test", budget: budget)
        } catch {
            Issue.record("recipe refused: \(error)")
            return nil
        }
    }

    // MARK: Exact references

    /// Σ dial min(d, steps − d) plus Σ selector |Δ| from `a` to `b`.
    static func cost(_ level: Level, from a: ClockSettings, to b: ClockSettings) -> Int {
        var total: Int = 0
        for d in 0..<level.dials.count {
            let steps: Int = level.dials[d].steps
            let forward: Int = ((b.dialSteps[d] - a.dialSteps[d]) % steps + steps) % steps
            total += min(forward, steps - forward)
        }
        for s in 0..<level.ratios.count { total += abs(b.ratioIndices[s] - a.ratioIndices[s]) }
        return total
    }

    /// The number of control settings of `level`.
    static func settingCount(_ level: Level) -> Int {
        var product: Int = 1
        for dial in level.dials { product *= dial.steps }
        for selector in level.ratios { product *= selector.allowed.count }
        return product
    }

    /// What the brute force finds.
    struct Brute {
        /// The least cost of a solving setting from the start (Int.max when none solves).
        let moves: Int
        /// The solving settings at that cost.
        let ties: Int
        /// The first of them in control-vector order.
        let target: ClockSettings?
    }

    /// Enumerates every setting (dials, then selectors; the first control slowest) with `judge` only.
    static func bruteForce(_ level: Level) -> Brute {
        var radices: [Int] = []
        for dial in level.dials { radices.append(dial.steps) }
        for selector in level.ratios { radices.append(selector.allowed.count) }
        let dialCount: Int = level.dials.count
        let start: ClockSettings = level.startSettings
        var values: [Int] = Array(repeating: 0, count: radices.count)
        var best: Int = Int.max
        var ties: Int = 0
        var target: ClockSettings? = nil
        for _ in 0..<settingCount(level) {
            var steps: [Int] = []
            var indices: [Int] = []
            for i in 0..<values.count {
                if i < dialCount { steps.append(values[i]) } else { indices.append(values[i]) }
            }
            let settings: ClockSettings = ClockSettings(dialSteps: steps, ratioIndices: indices)
            if Field.judge(level, settings).isSolved {
                let d: Int = cost(level, from: start, to: settings)
                if d < best {
                    best = d
                    ties = 1
                    target = settings
                } else if d == best {
                    ties += 1
                }
            }
            var i: Int = values.count - 1
            while i >= 0 {
                values[i] += 1
                if values[i] < radices[i] { break }
                values[i] = 0
                i -= 1
            }
        }
        return Brute(moves: best, ties: ties, target: target)
    }

    /// Checks an accepted level (≤ 256 settings) against the brute force and `solveDetailed`.
    static func confirmAccepted(_ level: Level, witness: ClockWitness) {
        #expect(settingCount(level) <= bruteCap)
        guard settingCount(level) <= bruteCap else { return }
        let brute: Brute = bruteForce(level)
        #expect(brute.moves == witness.moveCount)
        #expect(brute.ties == 1)
        #expect(brute.target == witness.target)
        do {
            let detailed: (ClockSolveResult, Int) = try RippleClockworkSolver.solveDetailed(
                level, start: nil, budget: Compiler.workBudget)
            #expect(detailed.1 == brute.ties)
        } catch {
            Issue.record("solveDetailed refused: \(error)")
        }
    }

    /// The rejection key of `accept` with the recipe's target, or "accepted".
    static func outcome(_ level: Level, _ recipe: ClockRecipe, moves: ClosedRange<Int>, slack: Int = 2) -> String {
        switch Compiler.accept(level, target: recipe.target, moves: moves, slack: slack) {
        case .success: return "accepted"
        case .failure(let rejection): return rejection.reason
        }
    }

    // MARK: Construction

    @Test func nodesSitOnTheTargetPathAndTheTargetSolves() {
        let recipes: [ClockRecipe] = Self.fixedRecipes()
        #expect(recipes.count >= 6)
        for recipe in recipes {
            guard let level = Self.build(recipe) else { continue }
            let gears: [ClockGear] = Field.effectiveGears(level, recipe.target)
            #expect(level.nodes.count == recipe.nodeTicks.count)
            for node in level.nodes {
                #expect(node.tick == recipe.nodeTicks[node.order])
                var points: [GridPoint] = []
                for h in 0..<Level.hold { points.append(Field.position(gears, tick: (node.tick + h) % Level.cycle)) }
                var sx: Double = 0
                var sy: Double = 0
                var sz: Double = 0
                for point in points {
                    sx += Double(point.x)
                    sy += Double(point.y)
                    sz += Double(point.z)
                }
                let n: Double = Double(Level.hold)
                let centre: GridPoint = GridPoint(x: Int((sx / n).rounded(.toNearestOrAwayFromZero)),
                                                  y: Int((sy / n).rounded(.toNearestOrAwayFromZero)),
                                                  z: Int((sz / n).rounded(.toNearestOrAwayFromZero)))
                #expect(node.centre == centre)
                var farthest: Double = 0
                for point in points {
                    let dx: Double = Double(point.x - centre.x)
                    let dy: Double = Double(point.y - centre.y)
                    let dz: Double = Double(point.z - centre.z)
                    farthest = max(farthest, (dx * dx + dy * dy + dz * dz).squareRoot())
                }
                #expect(node.radius == Int(farthest.rounded(.up)) + recipe.margin)
            }
            for index in 1..<max(1, level.nodes.count) {
                #expect(level.nodes[index].tick - level.nodes[index - 1].tick >= Level.hold)
            }
            #expect(level.volumes.count == recipe.volumes.count)
            for index in 0..<level.volumes.count {
                let spec: ClockVolumeSpec = recipe.volumes[index]
                let volume: ClockVolume = level.volumes[index]
                let at: GridPoint = Field.position(gears, tick: spec.tick)
                #expect(volume.a == Self.p(at.x + spec.offset.x, at.y + spec.offset.y, at.z + spec.offset.z))
                #expect(volume.b == Self.p(volume.a.x + spec.axis.x, volume.a.y + spec.axis.y,
                                           volume.a.z + spec.axis.z))
                #expect(volume.radius == spec.radius)
            }
            #expect(level.gears == recipe.gears)
            #expect(level.dials == recipe.dials)
            #expect(level.ratios == recipe.ratios)
            #expect(level.id == "rc-test")
            #expect(level.budget == 50)
            let solved: Bool = Field.judge(level, recipe.target).isSolved
            #expect(solved)
        }
    }

    @Test func recipeRefusalsNameTheFirstBadValue() {
        let good: ClockRecipe = Self.dialRecipe(start: 3, margin: 96)
        let pair: ClockRecipe = Self.selectorRecipe(dialStart: 2, selectorStart: 0)
        var cases: [(ClockRecipe, String, Int, RippleClockworkError)] = []
        cases.append((good, "Bad", 50, .id("Bad")))
        cases.append((Self.with(good, target: ClockSettings(dialSteps: [], ratioIndices: [])), "rc-test", 50,
                      .dial(index: 0, reason: "target")))
        cases.append((Self.with(good, target: ClockSettings(dialSteps: [16], ratioIndices: [])), "rc-test", 50,
                      .dial(index: 0, reason: "target")))
        cases.append((Self.with(pair, target: ClockSettings(dialSteps: [0], ratioIndices: [2])), "rc-test", 50,
                      .ratio(index: 0, reason: "target")))
        cases.append((Self.with(pair, target: ClockSettings(dialSteps: [0], ratioIndices: [1, 1])), "rc-test", 50,
                      .ratio(index: 2, reason: "target")))
        cases.append((Self.dialRecipe(start: 3, margin: 96, ticks: [512]), "rc-test", 50,
                      .node(index: 0, reason: "tick")))
        cases.append((Self.dialRecipe(start: 3, margin: 96, ticks: [0, -1]), "rc-test", 50,
                      .node(index: 1, reason: "tick")))
        cases.append((Self.dialRecipe(start: 3, margin: 96, ticks: []), "rc-test", 50,
                      .node(index: 0, reason: "count")))
        cases.append((Self.dialRecipe(start: 3, margin: 96, ticks: [10, 12]), "rc-test", 50,
                      .node(index: 1, reason: "overlap")))
        cases.append((Self.dialRecipe(start: 3, margin: -5_000), "rc-test", 50, .node(index: 0, reason: "radius")))
        let late: ClockVolumeSpec = ClockVolumeSpec(tick: 600, offset: Self.p(0, 0, 0), axis: Self.p(0, 0, 0),
                                                    radius: 100)
        cases.append((Self.dialRecipe(start: 3, margin: 96, volumes: [late]), "rc-test", 50,
                      .volume(index: 0, reason: "tick")))
        let huge: ClockVolumeSpec = ClockVolumeSpec(tick: 0, offset: Self.p(3_000_000, 0, 0), axis: Self.p(0, 0, 0),
                                                    radius: 100)
        cases.append((Self.dialRecipe(start: 3, margin: 96, volumes: [huge]), "rc-test", 50,
                      .volume(index: 0, reason: "a")))
        let long: ClockVolumeSpec = ClockVolumeSpec(tick: 0, offset: Self.p(0, 0, 0), axis: Self.p(0, 0, 3_000_000),
                                                    radius: 100)
        cases.append((Self.dialRecipe(start: 3, margin: 96, volumes: [long]), "rc-test", 50,
                      .volume(index: 0, reason: "b")))
        let edge: ClockVolumeSpec = ClockVolumeSpec(tick: 0, offset: Self.p(990_000, 0, 0), axis: Self.p(0, 0, 0),
                                                    radius: 100)
        cases.append((Self.dialRecipe(start: 3, margin: 96, volumes: [edge]), "rc-test", 50,
                      .volume(index: 0, reason: "a")))
        cases.append((good, "rc-test", 0, .budget(0)))
        cases.append((good, "rc-test", 51, .budget(51)))
        for (recipe, id, budget, expected) in cases {
            var caught: RippleClockworkError? = nil
            do {
                _ = try Compiler.level(from: recipe, id: id, budget: budget)
            } catch {
                caught = error
            }
            #expect(caught == expected)
        }
    }

    /// `recipe` with another target.
    static func with(_ recipe: ClockRecipe, target: ClockSettings) -> ClockRecipe {
        ClockRecipe(gears: recipe.gears, dials: recipe.dials, ratios: recipe.ratios, target: target,
                    nodeTicks: recipe.nodeTicks, margin: recipe.margin, volumes: recipe.volumes, slack: recipe.slack,
                    idea: recipe.idea, note: recipe.note)
    }

    // MARK: Generation

    @Test func seededDrawsStayInsideTheirShape() {
        let shapes: [ClockBandShape] = ClockCurriculumManifest.standard.shapes
        #expect(shapes.count == 5)
        for band in 0..<shapes.count {
            let shape: ClockBandShape = shapes[band]
            var produced: Int = 0
            for draw in 0..<Self.drawsPerShape {
                let index: UInt64 = UInt64(band * Self.drawsPerShape + draw)
                var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: index))
                guard let recipe = Compiler.generate(shape, random: &random) else { continue }
                produced += 1
                Self.checkInside(recipe, shape: shape)
            }
            #expect(produced >= Self.drawsPerShape / 2, "band \(band) produced \(produced)")
        }
    }

    /// The same seed gives the same recipe and leaves the same generator state.
    @Test func generationIsDeterministic() {
        let shapes: [ClockBandShape] = ClockCurriculumManifest.standard.shapes
        for shape in shapes {
            var first: SeededRandom = SeededRandom(seed: Self.seed)
            var second: SeededRandom = SeededRandom(seed: Self.seed)
            let a: ClockRecipe? = Compiler.generate(shape, random: &first)
            let b: ClockRecipe? = Compiler.generate(shape, random: &second)
            #expect(a == b)
            #expect(first == second)
        }
    }

    /// Every bound of `shape` on `recipe`.
    static func checkInside(_ recipe: ClockRecipe, shape: ClockBandShape) {
        #expect(shape.gears.contains(recipe.gears.count))
        #expect(recipe.margin == shape.margin)
        #expect(recipe.slack == shape.slack)
        #expect(recipe.idea == nil)
        #expect(recipe.note == nil)
        var baseRatios: Set<Int> = []
        for index in 0..<recipe.gears.count {
            let gear: ClockGear = recipe.gears[index]
            if index == 0 {
                #expect(gear.radius >= 16_384 && gear.radius <= 32_768)
            } else {
                let previous: Int = recipe.gears[index - 1].radius
                #expect(gear.radius >= max(256, previous * 30 / 100))
                #expect(gear.radius <= max(256, previous * 70 / 100))
            }
            #expect(abs(gear.lift) <= gear.radius / 4)
            #expect(Level.phases.contains(gear.phase))
            if recipe.gears.count <= 5 { #expect(gear.ratio >= 1 && gear.ratio <= 5) }
            baseRatios.insert(gear.ratio)
        }
        #expect(baseRatios.count == recipe.gears.count)
        #expect(recipe.dials.count == shape.dials)
        var settings: Int = 1
        for d in 0..<recipe.dials.count {
            #expect(recipe.dials[d].gear == d)
            #expect(shape.steps.contains(recipe.dials[d].steps))
            settings *= recipe.dials[d].steps
        }
        #expect(recipe.ratios.count == shape.selectors)
        for s in 0..<recipe.ratios.count {
            let selector: RatioSelector = recipe.ratios[s]
            #expect(selector.gear == recipe.gears.count - recipe.ratios.count + s)
            #expect(selector.allowed.count == shape.ratioChoices)
            for j in 0..<selector.allowed.count {
                #expect(selector.allowed[j] >= 1 && selector.allowed[j] <= 8)
                if j > 0 { #expect(selector.allowed[j] > selector.allowed[j - 1]) }
            }
            settings *= selector.allowed.count
        }
        #expect(settings <= 2_048)
        let ticks: [Int] = recipe.nodeTicks
        #expect(shape.nodes.contains(ticks.count))
        for j in 0..<ticks.count {
            #expect(Level.ticks.contains(ticks[j]))
            if j > 0 { #expect(ticks[j] - ticks[j - 1] >= Level.hold + 16) }
        }
        if ticks.count >= 2 { #expect(ticks[0] + Level.cycle - ticks[ticks.count - 1] >= Level.hold + 16) }
        #expect(shape.volumes.contains(recipe.volumes.count))
        for volume in recipe.volumes {
            #expect(volume.radius >= 2_048 && volume.radius <= 6_144)
            #expect(abs(volume.axis.x) <= volume.radius / 2)
            #expect(abs(volume.axis.y) <= volume.radius / 2)
            #expect(abs(volume.axis.z) <= volume.radius / 2)
            for tick in ticks {
                for h in 0..<Level.hold {
                    let forward: Int = ((volume.tick - (tick + h)) % Level.cycle + Level.cycle) % Level.cycle
                    #expect(min(forward, Level.cycle - forward) > 8)
                }
            }
        }
        guard let level = build(recipe) else { return }
        #expect(recipe.target.dialSteps.count == level.dials.count)
        #expect(recipe.target.ratioIndices.count == level.ratios.count)
        for d in 0..<level.dials.count {
            #expect(recipe.target.dialSteps[d] >= 0 && recipe.target.dialSteps[d] < level.dials[d].steps)
        }
        for s in 0..<level.ratios.count {
            let index: Int = recipe.target.ratioIndices[s]
            #expect(index >= 0 && index < level.ratios[s].allowed.count)
        }
        #expect(shape.moves.contains(cost(level, from: level.startSettings, to: recipe.target)))
    }

    // MARK: Acceptance

    @Test func acceptedLevelsAreUniqueAndMinimal() {
        let dial: ClockRecipe = Self.dialRecipe(start: 3, margin: 96)
        let far: ClockVolumeSpec = ClockVolumeSpec(tick: 256, offset: Self.p(0, 0, 40_000), axis: Self.p(0, 0, 0),
                                                   radius: 2_048)
        let guarded: ClockRecipe = Self.dialRecipe(start: 3, margin: 96, volumes: [far])
        let pair: ClockRecipe = Self.selectorRecipe(dialStart: 2, selectorStart: 0)
        let expectedTargets: [ClockSettings] = [ClockSettings(dialSteps: [0], ratioIndices: []),
                                                ClockSettings(dialSteps: [0], ratioIndices: []),
                                                ClockSettings(dialSteps: [0], ratioIndices: [1])]
        let recipes: [ClockRecipe] = [dial, guarded, pair]
        for index in 0..<recipes.count {
            guard let level = Self.build(recipes[index]) else { continue }
            switch Compiler.accept(level, target: recipes[index].target, moves: 1...10, slack: 2) {
            case .success(let witness):
                #expect(witness.moveCount == 3)
                #expect(witness.target == expectedTargets[index])
                #expect(witness.contrast != nil)
                Self.confirmAccepted(level, witness: witness)
            case .failure(let rejection):
                Issue.record("fixture \(index) rejected: \(rejection.reason)")
            }
        }
    }

    @Test func eachRejectionReason() {
        let trivialRecipe: ClockRecipe = Self.dialRecipe(start: 0, margin: 96)
        guard let trivial = Self.build(trivialRecipe) else { return }
        #expect(Self.outcome(trivial, trivialRecipe, moves: 1...10) == "trivial")

        let slab: ClockRecipe = Self.dialRecipe(start: 3, margin: 96)
        guard let level = Self.build(slab) else { return }
        #expect(Self.outcome(level, slab, moves: 5...10) == "outOfBand")
        #expect(Self.outcome(level, slab, moves: 1...2) == "outOfBand")
        #expect(Self.outcome(level, slab, moves: 3...3) == "accepted")
        #expect(Self.outcome(level, slab, moves: 1...10, slack: 47) == "accepted")
        #expect(Self.outcome(level, slab, moves: 1...10, slack: 48) == "overBudget")
        let wrongShape: Result<ClockWitness, ClockRejection> = Compiler.accept(
            level, target: ClockSettings(dialSteps: [], ratioIndices: []), moves: 1...10, slack: 2)
        #expect(wrongShape == .failure(ClockRejection(reason: "targetFails")))

        let wideRecipe: ClockRecipe = Self.dialRecipe(start: 8, margin: 8_000)
        guard let wide = Self.build(wideRecipe) else { return }
        #expect(Self.outcome(wide, wideRecipe, moves: 1...10) == "ambiguous")
        let brute: Brute = Self.bruteForce(wide)
        #expect(brute.moves == 7)
        #expect(brute.ties == 2)
        do {
            let detailed: (ClockSolveResult, Int) = try RippleClockworkSolver.solveDetailed(wide)
            #expect(detailed.1 == brute.ties)
        } catch {
            Issue.record("solveDetailed refused: \(error)")
        }
    }

    /// A volume on the target path fails the target; a volume over everything fails it too, and the solver alone
    /// reports that level unsolvable (accept judges the target first, so "unsolvable" cannot follow it).
    @Test func volumesOverTheTargetFailIt() {
        let onPath: ClockVolumeSpec = ClockVolumeSpec(tick: 256, offset: Self.p(0, 0, 0), axis: Self.p(0, 0, 0),
                                                      radius: 2_048)
        let blocked: ClockRecipe = Self.dialRecipe(start: 3, margin: 96, volumes: [onPath])
        guard let level = Self.build(blocked) else { return }
        let judgement: ClockJudgement = Field.judge(level, blocked.target)
        #expect(!judgement.isSolved)
        #expect(judgement.contact != nil)
        #expect(Self.outcome(level, blocked, moves: 1...10) == "targetFails")

        let everything: ClockVolumeSpec = ClockVolumeSpec(tick: 0, offset: Self.p(-16_384, 0, 0),
                                                          axis: Self.p(0, 0, 0), radius: 262_144)
        let covered: ClockRecipe = Self.dialRecipe(start: 3, margin: 96, volumes: [everything])
        guard let all = Self.build(covered) else { return }
        #expect(Self.outcome(all, covered, moves: 1...10) == "targetFails")
        do {
            let detailed: (ClockSolveResult, Int) = try RippleClockworkSolver.solveDetailed(
                all, start: nil, budget: Compiler.workBudget)
            if case .unsolvable = detailed.0 {} else { Issue.record("expected unsolvable, got \(detailed.0)") }
            #expect(detailed.1 == 0)
        } catch {
            Issue.record("solveDetailed refused: \(error)")
        }
    }

    /// Seeded first-band candidates that pass every check also pass the brute force.
    @Test func acceptedSeededCandidatesPassTheBruteForce() {
        let shapes: [ClockBandShape] = ClockCurriculumManifest.standard.shapes
        guard let shape = shapes.first else {
            Issue.record("no shapes")
            return
        }
        var accepted: Int = 0
        for attempt in 0..<Self.acceptAttempts where accepted < 2 {
            let index: UInt64 = UInt64(10_000 + attempt)
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: index))
            guard let recipe = Compiler.generate(shape, random: &random) else { continue }
            guard let level = try? Compiler.level(from: recipe, id: "rc-key", budget: 50) else { continue }
            guard Self.settingCount(level) <= Self.bruteCap else { continue }
            let result: Result<ClockWitness, ClockRejection> = Compiler.accept(
                level, target: recipe.target, moves: shape.moves, slack: recipe.slack)
            guard case .success(let witness) = result else { continue }
            accepted += 1
            #expect(shape.moves.contains(witness.moveCount))
            #expect(witness.moveCount + recipe.slack <= 50)
            Self.confirmAccepted(level, witness: witness)
        }
        #expect(accepted >= 1, "accepted \(accepted)")
    }

    // MARK: Geometry key and ideas

    @Test func geometryKeyIgnoresIdAndStartsOnly() {
        do {
            let a: Level = try Compiler.level(from: Self.dialRecipe(start: 3, margin: 96), id: "rc-a", budget: 50)
            let b: Level = try Compiler.level(from: Self.dialRecipe(start: 6, margin: 96), id: "rc-b", budget: 50)
            let moved: Level = try Compiler.level(from: Self.dialRecipe(start: 3, margin: 96, ticks: [1]),
                                                  id: "rc-a", budget: 50)
            let c: Level = try Compiler.level(from: Self.selectorRecipe(dialStart: 2, selectorStart: 0),
                                              id: "rc-c", budget: 50)
            let d: Level = try Compiler.level(from: Self.selectorRecipe(dialStart: 5, selectorStart: 1),
                                              id: "rc-d", budget: 50)
            #expect(a.fingerprint != b.fingerprint)
            #expect(Compiler.geometryKey(a) == Compiler.geometryKey(b))
            #expect(Compiler.geometryKey(a) != Compiler.geometryKey(moved))
            #expect(c.fingerprint != d.fingerprint)
            #expect(Compiler.geometryKey(c) == Compiler.geometryKey(d))
            #expect(Compiler.geometryKey(a) != Compiler.geometryKey(c))
            #expect(Compiler.geometryKey(a).count == 64)
        } catch {
            Issue.record("recipe refused: \(error)")
        }
    }

    @Test func ideasFollowTheDefinitions() {
        let cases: [(ClockRecipe, Set<ClockIdea>)] = [
            (Self.dialRecipe(start: 3, margin: 96), [.oneDial]),
            (Self.dialRecipe(start: 3, margin: 96, ticks: [0, 256]), [.oneDial, .nodeOrder]),
            (Self.selectorRecipe(dialStart: 2, selectorStart: 0), [.oneDial, .nodeOrder, .ratio]),
            (Self.threeGearRecipe(), [.oneDial, .nodeOrder, .twoDials, .volume, .ratio]),
            (Self.fourGearRecipe(), [.oneDial, .nodeOrder, .twoDials, .volume, .ratio, .threeDials, .twoRatios]),
            (Self.wrapRecipe(), [.oneDial]),
        ]
        for (recipe, expected) in cases {
            guard let level = Self.build(recipe) else { continue }
            #expect(Compiler.ideas(level) == expected)
            #expect(!Compiler.ideas(level).contains(.practice))
        }
    }

    // MARK: Ids, variety and helpers

    @Test func idsVarietyAndExactHelpers() {
        #expect(Compiler.levelID(0) == "rc-001")
        #expect(Compiler.levelID(41) == "rc-042")
        #expect(Compiler.levelID(99) == "rc-100")
        let manifest: ClockCurriculumManifest = ClockCurriculumManifest.standard
        let varieties: [LevelVariety] = Compiler.plannedVariety(manifest)
        #expect(varieties.count == manifest.shapes.count * ClockCurriculumManifest.perBand)
        var bands: [Int] = []
        for index in 0..<varieties.count { bands.append(index / ClockCurriculumManifest.perBand) }
        #expect(LevelVarietyPlanner.issues(varieties, spec: Compiler.varietySpec, bands: bands).isEmpty)
        let palettes: Set<String> = ["brass", "tide", "ember", "aurora", "dusk"]
        for variety in varieties {
            #expect(palettes.contains(variety.paletteID))
            let glow: Double = variety.values["glow"] ?? -1
            let hue: Double = variety.values["hueShift"] ?? -1
            let scale: Double = variety.values["rippleScale"] ?? -1
            #expect(glow >= 0.6 && glow <= 1.0)
            #expect(hue >= -0.08 && hue <= 0.08)
            #expect(scale >= 0.8 && scale <= 1.2)
        }
        let roots: [(Int64, Int64)] = [(0, 0), (1, 1), (2, 2), (4, 2), (5, 3), (99, 10), (100, 10), (101, 11),
                                       (1_000_000_000_000, 1_000_000), (1_000_000_000_001, 1_000_001)]
        for (value, root) in roots { #expect(Compiler.ceilSquareRoot(value) == root) }
        #expect(Compiler.roundedQuotient(7, 2) == 4)
        #expect(Compiler.roundedQuotient(-7, 2) == -4)
        #expect(Compiler.roundedQuotient(-6, 5) == -1)
        var caught: ClockCurriculumError? = nil
        do {
            _ = try Compiler.compileBand(manifest, band: manifest.shapes.count)
        } catch {
            caught = error
        }
        #expect(caught == .shape(band: manifest.shapes.count, reason: "band"))
    }
}
