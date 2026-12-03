// HarmonicHelixCompilerTests — feature R03-G01-03 T-R03G0103-004 (agent A) (FR-R03G0103-003 … 008; SC-R03G0103-002,
// 003, 005; clarifications 2, 4 and 5; research D2, D3; contracts/curriculum.md). The compiler's pieces on fixed and
// seeded inputs, never the full catalog (the curriculum tests compile that once):
// - construction: 7 fixed recipes (1 … 3 spirals, 1 … 3 rings per spiral, spin 0 … 64, far volumes) place every ring
//   at the rounded mean of the target's sample over the 6 hold ticks with radius max(128, ⌈max distance⌉ + margin),
//   keep every volume radius + 64 clear of every target segment at every tick, and their target solves (`judge`);
// - generation: 50 seeded draws per standard band shape stay inside the shape;
// - acceptance: a "slab" spiral (x is one constant harmonic the dial turns, so a setting d steps from the target moves
//   the whole spiral by 16,384 · (cos(d · π / 8) − 1) grid units in x, the same for +d and −d) gives trivial,
//   unsolvable (a sphere over everything), targetFails (a sphere on a target sample), ambiguous (ring radius 2,000:
//   the target and both neighbours solve, the start opposite), outOfBand, overBudget and an accepted level; every
//   accepted level (the slab and seeded band 1 and 2 candidates, ≤ 65,536 settings) is checked by a brute force that
//   uses only `judge`: minimal moves, exactly one minimal solving setting, and `solveDetailed`'s per-spiral ties;
// - geometry key: equal for levels differing only in id and start, different when a ring moves;
// - ideas: the FR-008 definitions; recipe refusals of the compiler's own checks.
// Explicit types, plain loops, no mutation inside an expectation.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import HarmonicHelixCore

@Suite struct HarmonicHelixCompilerTests {
    typealias Compiler = HarmonicHelixCompiler
    typealias Level = HarmonicHelixLevel

    /// The fixed seed of the seeded draws.
    static let seed: UInt64 = 0x5230_3347_3031_0300
    /// Seeded generate draws per band shape.
    static let drawsPerShape: Int = 50
    /// Seeded attempts per shape when looking for accepted candidates.
    static let acceptAttempts: Int = 200

    // MARK: Fixed recipes

    /// A moving harmonic.
    static func wave(_ amplitude: Int32, _ frequency: Int32, _ phase: Int32) -> Harmonic {
        Harmonic(amplitude: amplitude, frequency: frequency, phase: phase)
    }

    /// The slab spiral: x is one constant harmonic (amplitude 16,384, phase 16,384 so the target step 0 sits on the
    /// peak), y a moving harmonic; 32 samples, rise 1,024.
    static func slabSpiral() -> HelixSpiral {
        HelixSpiral(x: [wave(16_384, 0, 16_384)], y: [wave(12_000, 768, 0)], rise: 1_024, samples: 32)
    }

    /// The slab recipe: one dial of 16 steps on the constant x harmonic, target 0, the given start, rings and margin.
    static func slabRecipe(start: Int, margin: Int, rings: [Int] = [10],
                           volumes: [HelixVolumeSpec] = []) -> HelixRecipe {
        let dial: HelixDial = HelixDial(spiral: 0, axis: .x, harmonic: 0, steps: 16, start: start)
        return HelixRecipe(spirals: [slabSpiral()], dials: [dial], target: [0], ringSamples: [rings],
                           ringMargin: margin, volumes: volumes, spin: 0, slack: 2, idea: nil, note: nil)
    }

    /// A single helix with one dial, three rings, spin 0.
    static func helixRecipe() -> HelixRecipe {
        let spiral: HelixSpiral = HelixSpiral(x: [wave(8_192, 512, 0)], y: [wave(8_192, 512, 16_384)], rise: 1_024,
                                              samples: 32)
        let dial: HelixDial = HelixDial(spiral: 0, axis: .x, harmonic: 0, steps: 16, start: 2)
        return HelixRecipe(spirals: [spiral], dials: [dial], target: [5], ringSamples: [[4, 12, 25]],
                           ringMargin: 96, volumes: [], spin: 0, slack: 3, idea: nil, note: nil)
    }

    /// Two offset spirals, two dials on the first and one of 32 steps on the second, spin 32.
    static func twoSpiralRecipe() -> HelixRecipe {
        let left: HelixSpiral = HelixSpiral(x: [wave(4_096, 768, 1_000), wave(-32_768, 0, 16_384)],
                                            y: [wave(4_096, 768, 17_384)], rise: 1_024, samples: 32)
        let right: HelixSpiral = HelixSpiral(x: [wave(-4_096, 1_024, 30_000), wave(32_768, 0, 16_384)],
                                             y: [wave(4_096, 1_024, 46_384)], rise: 1_024, samples: 32)
        let dials: [HelixDial] = [
            HelixDial(spiral: 0, axis: .x, harmonic: 0, steps: 16, start: 1),
            HelixDial(spiral: 0, axis: .y, harmonic: 0, steps: 16, start: 9),
            HelixDial(spiral: 1, axis: .x, harmonic: 0, steps: 32, start: 20),
        ]
        return HelixRecipe(spirals: [left, right], dials: dials, target: [3, 7, 10], ringSamples: [[3, 9], [14]],
                           ringMargin: 96, volumes: [], spin: 32, slack: 3, idea: nil, note: nil)
    }

    /// Three spirals of one dial each, spin 16, one far sphere.
    static func threeSpiralRecipe() -> HelixRecipe {
        let a: HelixSpiral = HelixSpiral(x: [wave(6_000, 512, 0), wave(-32_768, 0, 16_384)],
                                         y: [wave(6_000, 512, 16_384)], rise: 1_024, samples: 32)
        let b: HelixSpiral = HelixSpiral(x: [wave(5_000, 768, 4_000)], y: [wave(-5_000, 768, 20_384)],
                                         rise: 1_024, samples: 32)
        let c: HelixSpiral = HelixSpiral(x: [wave(4_500, 1_024, 9_000), wave(32_768, 0, 16_384)],
                                         y: [wave(4_500, 1_024, 25_384)], rise: 1_024, samples: 32)
        let dials: [HelixDial] = [
            HelixDial(spiral: 0, axis: .x, harmonic: 0, steps: 16, start: 0),
            HelixDial(spiral: 1, axis: .y, harmonic: 0, steps: 32, start: 31),
            HelixDial(spiral: 2, axis: .x, harmonic: 0, steps: 16, start: 12),
        ]
        let far: HelixVolumeSpec = HelixVolumeSpec(centre: GridPoint(x: 300_000, y: 0, z: 16_000), radius: 2_048)
        return HelixRecipe(spirals: [a, b, c], dials: dials, target: [4, 17, 8], ringSamples: [[2], [10, 20], [28]],
                           ringMargin: 120, volumes: [far], spin: 16, slack: 2, idea: nil, note: nil)
    }

    /// One spiral of three harmonics per axis, two dials, one far sphere.
    static func richRecipe() -> HelixRecipe {
        let spiral: HelixSpiral = HelixSpiral(
            x: [wave(9_000, 512, 100), wave(-4_096, 768, 2_000), wave(5_000, 1_024, 7_000)],
            y: [wave(9_000, 512, 16_484), wave(6_000, 768, 9_000), wave(-4_500, 1_024, 33_000)],
            rise: 1_024, samples: 32)
        let dials: [HelixDial] = [
            HelixDial(spiral: 0, axis: .x, harmonic: 1, steps: 16, start: 8),
            HelixDial(spiral: 0, axis: .y, harmonic: 2, steps: 16, start: 2),
        ]
        let far: HelixVolumeSpec = HelixVolumeSpec(centre: GridPoint(x: -300_000, y: 0, z: 0), radius: 1_024)
        return HelixRecipe(spirals: [spiral], dials: dials, target: [11, 6], ringSamples: [[6, 16, 26]],
                           ringMargin: 96, volumes: [far], spin: 0, slack: 4, idea: nil, note: nil)
    }

    /// A small helix with spin 64.
    static func spinRecipe() -> HelixRecipe {
        let spiral: HelixSpiral = HelixSpiral(x: [wave(4_096, 1_024, 0)], y: [wave(4_096, 1_024, 16_384)],
                                              rise: 1_024, samples: 32)
        let dial: HelixDial = HelixDial(spiral: 0, axis: .y, harmonic: 0, steps: 32, start: 30)
        return HelixRecipe(spirals: [spiral], dials: [dial], target: [9], ringSamples: [[5, 18]], ringMargin: 96,
                           volumes: [], spin: 64, slack: 2, idea: nil, note: nil)
    }

    /// The fixed construction recipes.
    static func fixedRecipes() -> [HelixRecipe] {
        [slabRecipe(start: 3, margin: 96), slabRecipe(start: 5, margin: 300, rings: [5, 20]), helixRecipe(),
         twoSpiralRecipe(), threeSpiralRecipe(), richRecipe(), spinRecipe()]
    }

    /// The level of `recipe` with id "hh-test"; the test fails (and returns nil) when it is refused.
    static func build(_ recipe: HelixRecipe, budget: Int = 50) -> Level? {
        do {
            return try Compiler.level(from: recipe, id: "hh-test", budget: budget)
        } catch {
            Issue.record("recipe refused: \(error)")
            return nil
        }
    }

    // MARK: Exact references

    /// The samples of every spiral at every hold tick: [spiral][tick][sample].
    static func targetSamples(_ level: Level, steps: [Int]) -> [[[GridPoint]]] {
        var result: [[[GridPoint]]] = []
        for spiral in 0..<level.spirals.count {
            var ticks: [[GridPoint]] = []
            for tick in 0..<Level.hold {
                ticks.append(HarmonicHelixField.samples(level, spiral: spiral, steps: steps, spinTick: tick))
            }
            result.append(ticks)
        }
        return result
    }

    /// Whether a sphere at `centre` is certainly farther than `reach` from every segment in `ticks`.
    static func clears(_ centre: GridPoint, reach: Int, ticks: [[[GridPoint]]]) -> Bool {
        let c: Vec3 = Vec3(Double(centre.x), Double(centre.y), Double(centre.z))
        guard let axis = try? Segment3(c, c) else { return false }
        for spiral in ticks {
            for points in spiral {
                for j in 0..<(points.count - 1) {
                    let a: Vec3 = Vec3(Double(points[j].x), Double(points[j].y), Double(points[j].z))
                    let b: Vec3 = Vec3(Double(points[j + 1].x), Double(points[j + 1].y), Double(points[j + 1].z))
                    guard let segment = try? Segment3(a, b) else { return false }
                    let d2: Double = SegmentDistance.squared(point: c, segment: segment)
                    let bound: Double = SegmentDistance.bound(segment, axis)
                    guard let verdict = try? SegmentDistance.verdict(distanceSquared: d2, radius: Double(reach),
                                                                     bound: bound) else { return false }
                    if verdict != .outside { return false }
                }
            }
        }
        return true
    }

    /// Σ min(d, steps − d) over `dials`.
    static func distance(_ level: Level, from a: [Int], to b: [Int], dials: [Int]) -> Int {
        var total: Int = 0
        for d in dials {
            let steps: Int = level.dials[d].steps
            let forward: Int = ((b[d] - a[d]) % steps + steps) % steps
            total += min(forward, steps - forward)
        }
        return total
    }

    /// What a brute force over a set of dials finds.
    struct Brute {
        /// The least distance of a solving setting from the start (Int.max when none solves).
        let moves: Int
        /// The solving settings at that distance.
        let ties: Int
        /// The first of them in lexicographic order.
        let target: [Int]?
    }

    /// Enumerates every setting of `dials` (first slowest), the other dials at `base`, with `judge` only.
    static func bruteForce(_ level: Level, dials: [Int], base: [Int], start: [Int]) -> Brute {
        var size: Int = 1
        for d in dials { size *= level.dials[d].steps }
        var values: [Int] = Array(repeating: 0, count: dials.count)
        var best: Int = Int.max
        var ties: Int = 0
        var target: [Int]? = nil
        for _ in 0..<size {
            var setting: [Int] = base
            for i in 0..<dials.count { setting[dials[i]] = values[i] }
            if HarmonicHelixField.judge(level, steps: setting).isSolved {
                let d: Int = distance(level, from: start, to: setting, dials: dials)
                if d < best {
                    best = d
                    ties = 1
                    target = setting
                } else if d == best {
                    ties += 1
                }
            }
            var i: Int = dials.count - 1
            while i >= 0 {
                values[i] += 1
                if values[i] < level.dials[dials[i]].steps { break }
                values[i] = 0
                i -= 1
            }
        }
        return Brute(moves: best, ties: ties, target: target)
    }

    /// The dials' start steps.
    static func starts(_ level: Level) -> [Int] {
        var result: [Int] = []
        for dial in level.dials { result.append(dial.start) }
        return result
    }

    /// The product of all dial steps.
    static func settings(_ level: Level) -> Int {
        var product: Int = 1
        for dial in level.dials { product *= dial.steps }
        return product
    }

    /// Checks an accepted level against the brute force and `solveDetailed` (≤ 65,536 settings).
    static func confirmAccepted(_ level: Level, witness: HelixWitness) {
        #expect(settings(level) <= 65_536)
        let start: [Int] = starts(level)
        var all: [Int] = []
        for d in 0..<level.dials.count { all.append(d) }
        let full: Brute = bruteForce(level, dials: all, base: start, start: start)
        #expect(full.moves == witness.moves)
        #expect(full.ties == 1)
        #expect(full.target == witness.target)
        let detailed: (HelixSolveResult, [Int])
        do {
            detailed = try HarmonicHelixSolver.solveDetailed(level, start: nil, budget: Compiler.workBudget)
        } catch {
            Issue.record("solveDetailed refused: \(error)")
            return
        }
        var perSpiral: [Int] = []
        for spiral in 0..<level.spirals.count {
            var dials: [Int] = []
            for d in 0..<level.dials.count where level.dials[d].spiral == spiral { dials.append(d) }
            let part: Brute = bruteForce(level, dials: dials, base: witness.target, start: start)
            perSpiral.append(part.ties)
        }
        #expect(detailed.1 == perSpiral)
        let ones: [Int] = Array(repeating: 1, count: level.spirals.count)
        #expect(perSpiral == ones)
    }

    /// The rejection key of `accept`, or "accepted".
    static func outcome(_ level: Level, moves: ClosedRange<Int>) -> String {
        switch Compiler.accept(level, moves: moves) {
        case .success: return "accepted"
        case .failure(let rejection): return rejection.reason
        }
    }

    // MARK: Construction

    @Test func ringsSitOnTheTargetSamplesAndTheTargetSolves() {
        let recipes: [HelixRecipe] = Self.fixedRecipes()
        #expect(recipes.count >= 6)
        for recipe in recipes {
            guard let level = Self.build(recipe) else { continue }
            let ticks: [[[GridPoint]]] = Self.targetSamples(level, steps: recipe.target)
            var expectedRings: Int = 0
            for list in recipe.ringSamples { expectedRings += list.count }
            #expect(level.rings.count == expectedRings)
            for ring in level.rings {
                let k: Int = recipe.ringSamples[ring.spiral][ring.order]
                var sx: Int = 0
                var sy: Int = 0
                var sz: Int = 0
                for tick in 0..<Level.hold {
                    sx += ticks[ring.spiral][tick][k].x
                    sy += ticks[ring.spiral][tick][k].y
                    sz += ticks[ring.spiral][tick][k].z
                }
                let n: Double = Double(Level.hold)
                let centre: GridPoint = GridPoint(x: Int((Double(sx) / n).rounded(.toNearestOrAwayFromZero)),
                                                  y: Int((Double(sy) / n).rounded(.toNearestOrAwayFromZero)),
                                                  z: Int((Double(sz) / n).rounded(.toNearestOrAwayFromZero)))
                #expect(ring.centre == centre)
                var farthest: Double = 0
                for tick in 0..<Level.hold {
                    let p: GridPoint = ticks[ring.spiral][tick][k]
                    let dx: Double = Double(p.x - centre.x)
                    let dy: Double = Double(p.y - centre.y)
                    let dz: Double = Double(p.z - centre.z)
                    farthest = max(farthest, (dx * dx + dy * dy + dz * dz).squareRoot())
                }
                let radius: Int = max(Compiler.minimumRingRadius, Int(farthest.rounded(.up)) + recipe.ringMargin)
                #expect(ring.radius == radius)
            }
            #expect(level.volumes.count == recipe.volumes.count)
            for index in 0..<level.volumes.count {
                let volume: HelixVolume = level.volumes[index]
                #expect(volume.a == recipe.volumes[index].centre)
                #expect(volume.b == recipe.volumes[index].centre)
                #expect(volume.radius == recipe.volumes[index].radius)
                let clear: Bool = Self.clears(volume.a, reach: volume.radius + Compiler.volumeClearance, ticks: ticks)
                #expect(clear)
            }
            #expect(level.dials == recipe.dials)
            #expect(level.spin == recipe.spin)
            #expect(level.id == "hh-test")
            #expect(level.budget == 50)
            let solved: Bool = HarmonicHelixField.judge(level, steps: recipe.target).isSolved
            #expect(solved)
        }
    }

    @Test func recipeRefusalsNameTheFirstBadValue() {
        let good: HelixRecipe = Self.slabRecipe(start: 3, margin: 96)
        let shortTarget: HelixRecipe = HelixRecipe(
            spirals: good.spirals, dials: good.dials, target: [], ringSamples: good.ringSamples, ringMargin: 96,
            volumes: [], spin: 0, slack: 2, idea: nil, note: nil)
        let wideTarget: HelixRecipe = HelixRecipe(
            spirals: good.spirals, dials: good.dials, target: [16], ringSamples: good.ringSamples, ringMargin: 96,
            volumes: [], spin: 0, slack: 2, idea: nil, note: nil)
        let missingList: HelixRecipe = HelixRecipe(
            spirals: good.spirals, dials: good.dials, target: [0], ringSamples: [], ringMargin: 96,
            volumes: [], spin: 0, slack: 2, idea: nil, note: nil)
        let farSample: HelixRecipe = HelixRecipe(
            spirals: good.spirals, dials: good.dials, target: [0], ringSamples: [[4, 32]], ringMargin: 96,
            volumes: [], spin: 0, slack: 2, idea: nil, note: nil)
        let noRings: HelixRecipe = HelixRecipe(
            spirals: good.spirals, dials: good.dials, target: [0], ringSamples: [[]], ringMargin: 96,
            volumes: [], spin: 0, slack: 2, idea: nil, note: nil)
        let badSpin: HelixRecipe = HelixRecipe(
            spirals: good.spirals, dials: good.dials, target: [0], ringSamples: good.ringSamples, ringMargin: 96,
            volumes: [], spin: 2_000, slack: 2, idea: nil, note: nil)
        let cases: [(HelixRecipe, Int, HarmonicHelixError)] = [
            (shortTarget, 50, .dial(index: 0, reason: "target")),
            (wideTarget, 50, .dial(index: 0, reason: "target")),
            (missingList, 50, .ring(index: 0, reason: "samples")),
            (farSample, 50, .ring(index: 1, reason: "sample")),
            (noRings, 50, .ring(index: 0, reason: "count")),
            (badSpin, 50, .spin(2_000)),
            (good, 0, .budget(0)),
            (good, 51, .budget(51)),
        ]
        for (recipe, budget, expected) in cases {
            var caught: HarmonicHelixError? = nil
            do {
                _ = try Compiler.level(from: recipe, id: "hh-test", budget: budget)
            } catch {
                caught = error
            }
            #expect(caught == expected)
        }
    }

    // MARK: Generation

    @Test func seededDrawsStayInsideTheirShape() {
        let shapes: [HelixBandShape] = HelixCurriculumManifest.standard.shapes
        #expect(shapes.count == 5)
        for band in 0..<shapes.count {
            let shape: HelixBandShape = shapes[band]
            var produced: Int = 0
            for draw in 0..<Self.drawsPerShape {
                let index: UInt64 = UInt64(band * Self.drawsPerShape + draw)
                var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: index))
                guard let recipe = Compiler.generate(shape, random: &random) else { continue }
                produced += 1
                Self.checkInside(recipe, shape: shape)
            }
            #expect(produced >= Self.drawsPerShape / 5, "band \(band) produced \(produced)")
        }
    }

    /// The same seed gives the same recipe and leaves the same generator state.
    @Test func generationIsDeterministic() {
        let shapes: [HelixBandShape] = HelixCurriculumManifest.standard.shapes
        for shape in shapes {
            var first: SeededRandom = SeededRandom(seed: Self.seed)
            var second: SeededRandom = SeededRandom(seed: Self.seed)
            let a: HelixRecipe? = Compiler.generate(shape, random: &first)
            let b: HelixRecipe? = Compiler.generate(shape, random: &second)
            #expect(a == b)
            #expect(first == second)
        }
    }

    /// Every bound of `shape` on `recipe`.
    static func checkInside(_ recipe: HelixRecipe, shape: HelixBandShape) {
        #expect(recipe.spirals.count == shape.spirals)
        #expect(recipe.ringMargin == 96)
        #expect(recipe.slack == shape.slack)
        #expect(recipe.idea == nil)
        #expect(recipe.note == nil)
        for spiral in recipe.spirals {
            #expect(spiral.samples == shape.samples)
            #expect(spiral.rise == 1_024)
            var movingX: Int = 0
            for h in spiral.x where h.frequency != 0 { movingX += 1 }
            var movingY: Int = 0
            for h in spiral.y where h.frequency != 0 { movingY += 1 }
            #expect(shape.harmonics.contains(movingX))
            #expect(shape.harmonics.contains(movingY))
            #expect(movingY == spiral.y.count)
        }
        #expect(recipe.target.count == recipe.dials.count)
        var total: Int = 0
        for index in 0..<recipe.dials.count {
            let dial: HelixDial = recipe.dials[index]
            #expect(shape.steps.contains(dial.steps))
            #expect(recipe.target[index] >= 0 && recipe.target[index] < dial.steps)
            let forward: Int = ((recipe.target[index] - dial.start) % dial.steps + dial.steps) % dial.steps
            total += min(forward, dial.steps - forward)
            let harmonics: [Harmonic] = dial.axis == .x ? recipe.spirals[dial.spiral].x : recipe.spirals[dial.spiral].y
            #expect(dial.harmonic < harmonics.count)
            if dial.harmonic < harmonics.count { #expect(harmonics[dial.harmonic].frequency != 0) }
        }
        #expect(shape.moves.contains(total))
        for spiral in 0..<recipe.spirals.count {
            var count: Int = 0
            var product: Int = 1
            var aims: Set<String> = []
            for dial in recipe.dials where dial.spiral == spiral {
                count += 1
                product *= dial.steps
                aims.insert("\(dial.axis.rawValue)\(dial.harmonic)")
            }
            #expect(shape.dialsPerSpiral.contains(count))
            #expect(product <= shape.maxSettingsPerSpiral)
            #expect(aims.count == count)
            let rings: [Int] = recipe.ringSamples[spiral]
            #expect(shape.ringsPerSpiral.contains(rings.count))
            for j in 0..<rings.count {
                #expect(rings[j] >= 2 && rings[j] <= shape.samples - 3)
                if j > 0 { #expect(rings[j] - rings[j - 1] >= 3) }
            }
        }
        #expect(recipe.ringSamples.count == recipe.spirals.count)
        #expect(shape.volumes.contains(recipe.volumes.count))
        #expect(shape.spin.contains(recipe.spin))
        #expect(recipe.spin % 16 == 0)
        guard let level = build(recipe) else { return }
        let ticks: [[[GridPoint]]] = targetSamples(level, steps: recipe.target)
        for volume in recipe.volumes {
            #expect(volume.radius >= 1_024 && volume.radius <= 4_096)
            let clear: Bool = clears(volume.centre, reach: volume.radius + Compiler.volumeClearance, ticks: ticks)
            #expect(clear)
        }
    }

    // MARK: Acceptance

    @Test func acceptedSlabIsUniqueAndMinimal() {
        guard let level = Self.build(Self.slabRecipe(start: 3, margin: 96)) else { return }
        switch Compiler.accept(level, moves: 1...10) {
        case .success(let witness):
            #expect(witness.moves == 3)
            #expect(witness.target == [0])
            #expect(witness.solvingSettings == 1)
            #expect(witness.contrast != nil)
            Self.confirmAccepted(level, witness: witness)
        case .failure(let rejection):
            Issue.record("slab rejected: \(rejection.reason)")
        }
    }

    @Test func eachRejectionReason() {
        guard let trivial = Self.build(Self.slabRecipe(start: 0, margin: 96)) else { return }
        #expect(Self.outcome(trivial, moves: 1...10) == "trivial")

        let everything: HelixVolumeSpec = HelixVolumeSpec(centre: GridPoint(x: 0, y: 0, z: 16_000), radius: 262_144)
        guard let blocked = Self.build(Self.slabRecipe(start: 3, margin: 96, volumes: [everything])) else { return }
        #expect(Self.outcome(blocked, moves: 1...10) == "unsolvable")

        guard let wide = Self.build(Self.slabRecipe(start: 8, margin: 2_000)) else { return }
        #expect(Self.outcome(wide, moves: 1...10) == "ambiguous")
        let start: [Int] = Self.starts(wide)
        let brute: Brute = Self.bruteForce(wide, dials: [0], base: start, start: start)
        #expect(brute.moves == 7)
        #expect(brute.ties == 2)
        do {
            let detailed: (HelixSolveResult, [Int]) = try HarmonicHelixSolver.solveDetailed(wide)
            #expect(detailed.1 == [brute.ties])
        } catch {
            Issue.record("solveDetailed refused: \(error)")
        }

        guard let slab = Self.build(Self.slabRecipe(start: 3, margin: 96)) else { return }
        #expect(Self.outcome(slab, moves: 5...10) == "outOfBand")
        #expect(Self.outcome(slab, moves: 1...2) == "outOfBand")
        #expect(Self.outcome(slab, moves: 3...3) == "accepted")

        guard let tight = Self.build(Self.slabRecipe(start: 3, margin: 96), budget: 2) else { return }
        #expect(Self.outcome(tight, moves: 1...10) == "overBudget")
    }

    /// A sphere centred on a target sample (tick 0) makes the target fail: the compiler's "targetFails" check.
    @Test func volumeOnTheTargetFailsIt() {
        guard let plain = Self.build(Self.slabRecipe(start: 3, margin: 96)) else { return }
        let point: GridPoint = HarmonicHelixField.samples(plain, spiral: 0, steps: [0], spinTick: 0)[20]
        let onTarget: HelixVolumeSpec = HelixVolumeSpec(centre: point, radius: 1_024)
        guard let level = Self.build(Self.slabRecipe(start: 3, margin: 96, volumes: [onTarget])) else { return }
        let judgement: HelixJudgement = HarmonicHelixField.judge(level, steps: [0])
        #expect(!judgement.isSolved)
        #expect(judgement.volumeContact != nil)
    }

    /// Seeded band 1 and 2 candidates that pass every check also pass the brute force.
    @Test func acceptedSeededCandidatesPassTheBruteForce() {
        let shapes: [HelixBandShape] = HelixCurriculumManifest.standard.shapes
        #expect(shapes.count >= 2)
        for band in 0..<min(2, shapes.count) {
            let shape: HelixBandShape = shapes[band]
            var accepted: Int = 0
            for attempt in 0..<Self.acceptAttempts where accepted < 3 {
                let index: UInt64 = UInt64(10_000 + band * Self.acceptAttempts + attempt)
                var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: index))
                guard let recipe = Compiler.generate(shape, random: &random) else { continue }
                guard let level = try? Compiler.level(from: recipe, id: "hh-key", budget: 50) else { continue }
                guard HarmonicHelixField.judge(level, steps: recipe.target).isSolved else { continue }
                guard case .success(let witness) = Compiler.accept(level, moves: shape.moves) else { continue }
                accepted += 1
                #expect(shape.moves.contains(witness.moves))
                #expect(HarmonicHelixReplay.verify(level, witness: witness))
                Self.confirmAccepted(level, witness: witness)
            }
            #expect(accepted >= 1, "band \(band) accepted \(accepted)")
        }
    }

    // MARK: Geometry key and ideas

    @Test func geometryKeyIgnoresIdAndStartOnly() {
        let first: HelixRecipe = Self.slabRecipe(start: 3, margin: 96)
        let second: HelixRecipe = Self.slabRecipe(start: 6, margin: 96)
        let moved: HelixRecipe = Self.slabRecipe(start: 3, margin: 96, rings: [11])
        do {
            let a: Level = try Compiler.level(from: first, id: "hh-a", budget: 50)
            let b: Level = try Compiler.level(from: second, id: "hh-b", budget: 50)
            let c: Level = try Compiler.level(from: moved, id: "hh-a", budget: 50)
            #expect(a.fingerprint != b.fingerprint)
            #expect(Compiler.geometryKey(a) == Compiler.geometryKey(b))
            #expect(Compiler.geometryKey(a) != Compiler.geometryKey(c))
            #expect(Compiler.geometryKey(a).count == 64)
        } catch {
            Issue.record("recipe refused: \(error)")
        }
    }

    @Test func ideasFollowTheDefinitions() {
        let cases: [(HelixRecipe, Set<HelixIdea>)] = [
            (Self.slabRecipe(start: 3, margin: 96), [.oneDial]),
            (Self.slabRecipe(start: 5, margin: 300, rings: [5, 20]), [.oneDial, .ringOrder]),
            (Self.richRecipe(), [.oneDial, .ringOrder, .twoDials, .volume]),
            (Self.twoSpiralRecipe(), [.oneDial, .ringOrder, .twoDials, .twoSpirals, .spin]),
            (Self.threeSpiralRecipe(), [.oneDial, .ringOrder, .volume, .twoSpirals, .threeSpirals, .spin]),
            (Self.spinRecipe(), [.oneDial, .ringOrder, .spin]),
        ]
        for (recipe, expected) in cases {
            guard let level = Self.build(recipe) else { continue }
            #expect(Compiler.ideas(of: level) == expected)
            #expect(!Compiler.ideas(of: level).contains(.practice))
        }
    }
}
