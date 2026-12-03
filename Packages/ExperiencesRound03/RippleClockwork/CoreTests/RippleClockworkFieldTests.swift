// RippleClockworkFieldTests — feature R03-G02-01 T-R03G0201-005 (FR-R03G0201-004 … 007, 011; SC-R03G0201-004, 007;
// clarifications 1 … 4 and the second pass). Positions against an in-test recomputation from `HarmonicKernel.sum`
// (cosine as phase + 16,384) with its own half-away-from-zero division; the cycle closing after 512 ticks for every
// ratio 1 … 8; sub-ticks; dial and ratio overrides; the sagitta formula, the depth rule and a soundness check; 19
// judged configurations each equal to an independent dense brute force; the pinned trace hash.
//
// The brute force recomputes every position itself, holds nodes by exact Int64 squared distance at the 5 hold ticks,
// and samples the path at every 1/8 tick (4,096 samples), comparing the exact squared distance from each sample to
// each capsule axis (a rational in Int128, no `SegmentDistance`) with (radius + S_k)², S_k and k recomputed in the
// test. It never calls the field's judge. A kernel contact must name the same volume, and its chord's time window
// [start, end] in eighths of a tick must contain the brute force's first touching sample; contact presence, node holds,
// the first miss and the depth must be equal.
//
// Fixtures (worked out before the run with an independent model of the kernel and the rules):
// - base: gears (4,096, lift 0, ratio 1) and (1,024, lift 512), a 32-step dial and a selector over [2, 3, 4] on
//   gear 1; witness dial 5, ratio index 1 (ratio 3); nodes centred on the positions at ticks 42, 202 and 362 with
//   radii 120, 200 and 56 (held at 40 … 44, 200 … 204, 360 … 364); S_0 = 2.
// - ratio: the base gears with nodes at the ratio-4 positions; it wins only after a ratio shift to index 2.
// - simple: one circle of 4,096 (ratio 1, a 64-step dial), nodes (0, 4,096, 0) at 126 and (4,096, 0, 0) at 510 (the
//   second hold wraps 510, 511, 0, 1, 2); tick 0 is exactly (4,096, 0, 0) and S_0 = 2, so a sphere at (4,160, 0, 0) of
//   radius 62 is exactly radius + S_0 away (uncertain: touching) and of radius 61 is clear.
// - fast: one gear of radius 32,768 and ratio 8 (about 3,217 grid units per tick, S = 41, 11, 4, 2), a node of radius
//   6,600 at tick 10, and thin volumes between ticks 20 and 21 that a tick-only check would miss.
// Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
@testable import RippleClockworkCore

@Suite struct RippleClockworkFieldTests {
    typealias Level = RippleClockworkLevel
    typealias Field = RippleClockworkField
    typealias Fixtures = RippleClockworkLevelTests

    /// The pinned trace hashes of the base level at its witness and of the fast level at step 0 (pinned 2026-12-03
    /// after two agreeing host runs).
    static let pinnedBaseTrace: String = "38591f3c149da0ca854c1b240edf88c2bcd872d4c7621e50e8f821af6d204f60"
    static let pinnedFastTrace: String = "77c27cfed1b51001a6f846732234477df08a45bd6eec0054870828751da7684d"

    /// The witness settings of the base level: dial 5, ratio index 1.
    static let witness: ClockSettings = ClockSettings(dialSteps: [5], ratioIndices: [1])

    // MARK: Independent recomputation

    /// n / 2³⁰ rounded half away from zero, by quotient and remainder (not the field's shifts).
    static func divideRounded(_ n: Int64) -> Int64 {
        let unit: Int64 = 1 << 30
        let quotient: Int64 = n / unit
        let remainder: Int64 = n % unit
        if remainder.magnitude * 2 >= UInt64(unit) {
            return n < 0 ? quotient - 1 : quotient + 1
        }
        return quotient
    }

    /// The gears with the controls applied, recomputed in the test.
    static func expectedGears(_ level: Level, _ settings: ClockSettings) -> [ClockGear] {
        var result: [ClockGear] = level.gears
        for d in 0..<level.dials.count {
            let dial: PhaseDial = level.dials[d]
            var step: Int = settings.dialSteps[d] % dial.steps
            if step < 0 { step += dial.steps }
            let old: ClockGear = result[dial.gear]
            result[dial.gear] = ClockGear(radius: old.radius, lift: old.lift, ratio: old.ratio,
                                          phase: step * 65_536 / dial.steps)
        }
        for s in 0..<level.ratios.count {
            let selector: RatioSelector = level.ratios[s]
            let old: ClockGear = result[selector.gear]
            result[selector.gear] = ClockGear(radius: old.radius, lift: old.lift,
                                              ratio: selector.allowed[settings.ratioIndices[s]], phase: old.phase)
        }
        return result
    }

    /// The position at kernel tick `n` with frequencies 128 · ratio / 2^shift (shift 0 … 6), from `HarmonicKernel.sum`.
    static func expectedPosition(_ gears: [ClockGear], n: Int, shift: Int) -> GridPoint {
        var xs: [Harmonic] = []
        var ys: [Harmonic] = []
        var zs: [Harmonic] = []
        for gear in gears {
            let frequency: Int32 = Int32(128 * gear.ratio / (1 << shift))
            xs.append(Harmonic(amplitude: Int32(gear.radius), frequency: frequency,
                               phase: Int32((gear.phase + 16_384) % 65_536)))
            ys.append(Harmonic(amplitude: Int32(gear.radius), frequency: frequency, phase: Int32(gear.phase)))
            zs.append(Harmonic(amplitude: Int32(gear.lift), frequency: frequency, phase: Int32(gear.phase)))
        }
        var values: [Int] = [0, 0, 0]
        let axes: [[Harmonic]] = [xs, ys, zs]
        for a in 0..<3 {
            do {
                values[a] = Int(divideRounded(try HarmonicKernel.sum(axes[a], tick: Int64(n))))
            } catch {
                Issue.record("kernel refused \(error)")
            }
        }
        return GridPoint(x: values[0], y: values[1], z: values[2])
    }

    /// S_k recomputed: the smallest integer not below 10 · Σ (A + |V|) · r² / (524,288 · 4^k), plus 1.
    static func expectedSagitta(_ gears: [ClockGear], depth: Int) -> Int {
        var total: Int = 0
        for gear in gears { total += (gear.radius + abs(gear.lift)) * gear.ratio * gear.ratio }
        var denominator: Int = 524_288
        for _ in 0..<depth { denominator *= 4 }
        let numerator: Int = 10 * total
        var ceiling: Int = numerator / denominator
        if ceiling * denominator < numerator { ceiling += 1 }
        return ceiling + 1
    }

    /// The depth recomputed: the first k with S_k ≤ ⌊minRadius / 4⌋, else 3.
    static func expectedDepth(_ gears: [ClockGear], minRadius: Int) -> Int {
        var k: Int = 0
        while k < 3 && expectedSagitta(gears, depth: k) > minRadius / 4 { k += 1 }
        return k
    }

    /// Exact squared distance from `point` to `centre` in Int64.
    static func squaredDistance(_ point: GridPoint, _ centre: GridPoint) -> Int64 {
        let dx: Int64 = Int64(point.x - centre.x)
        let dy: Int64 = Int64(point.y - centre.y)
        let dz: Int64 = Int64(point.z - centre.z)
        return dx * dx + dy * dy + dz * dz
    }

    /// Whether the exact distance from `point` to the segment a–b is at most `radius`, in Int128: with w = point − a,
    /// d = b − a, the projection is clamped to the ends; inside the segment d²·|d|² = |w|²·|d|² − (w·d)².
    static func withinSegment(_ point: GridPoint, _ a: GridPoint, _ b: GridPoint, radius: Int) -> Bool {
        let w: [Int128] = [Int128(point.x - a.x), Int128(point.y - a.y), Int128(point.z - a.z)]
        let d: [Int128] = [Int128(b.x - a.x), Int128(b.y - a.y), Int128(b.z - a.z)]
        let wd: Int128 = w[0] * d[0] + w[1] * d[1] + w[2] * d[2]
        let dd: Int128 = d[0] * d[0] + d[1] * d[1] + d[2] * d[2]
        let ww: Int128 = w[0] * w[0] + w[1] * w[1] + w[2] * w[2]
        let r2: Int128 = Int128(radius) * Int128(radius)
        if dd == 0 || wd <= 0 { return ww <= r2 }
        if wd >= dd { return Int128(squaredDistance(point, b)) <= r2 }
        return ww * dd - wd * wd <= r2 * dd
    }

    /// The brute-force result: node holds, first miss, first touching 1/8-tick sample and volume, and the depth.
    struct Brute {
        let holds: [Int]
        let miss: ClockMiss?
        let touch: (sample: Int, volume: Int)?
        let depth: Int
    }

    /// The dense brute force of `settings` on `level`, independent of `RippleClockworkField`.
    static func bruteForce(_ level: Level, _ settings: ClockSettings) -> Brute {
        let gears: [ClockGear] = expectedGears(level, settings)
        var holds: [Int] = []
        var miss: ClockMiss? = nil
        for node in level.nodes {
            var held: Int = 0
            var first: Int = -1
            for h in 0..<5 {
                let t: Int = (node.tick + h) % 512
                let point: GridPoint = expectedPosition(gears, n: t, shift: 0)
                let r: Int64 = Int64(node.radius)
                if squaredDistance(point, node.centre) <= r * r {
                    held += 1
                } else if first < 0 {
                    first = t
                }
            }
            holds.append(held)
            if miss == nil && held < 5 { miss = ClockMiss(order: node.order, tick: first) }
        }
        if level.volumes.isEmpty { return Brute(holds: holds, miss: miss, touch: nil, depth: 0) }
        var minRadius: Int = 262_144
        for volume in level.volumes { minRadius = min(minRadius, volume.radius) }
        let k: Int = expectedDepth(gears, minRadius: minRadius)
        let s: Int = expectedSagitta(gears, depth: k)
        for sample in 0..<4_096 {
            let point: GridPoint = expectedPosition(gears, n: sample, shift: 3)
            for v in 0..<level.volumes.count {
                let volume: ClockVolume = level.volumes[v]
                if withinSegment(point, volume.a, volume.b, radius: volume.radius + s) {
                    return Brute(holds: holds, miss: miss, touch: (sample, v), depth: k)
                }
            }
        }
        return Brute(holds: holds, miss: miss, touch: nil, depth: k)
    }

    // MARK: Fixture levels

    /// The base level with `nodes` and `volumes`.
    static func baseLevel(nodes: [ClockNode] = Fixtures.baseNodes, volumes: [ClockVolume] = []) throws -> Level {
        try Fixtures.baseFamily(id: "rc-field-base", nodes: nodes, volumes: volumes)
    }

    /// The base nodes with node 0 scheduled one tick early (39): the particle arrives one tick late.
    static func lateNodes() -> [ClockNode] {
        var nodes: [ClockNode] = Fixtures.baseNodes
        nodes[0] = ClockNode(order: 0, centre: nodes[0].centre, radius: 120, tick: 39)
        return nodes
    }

    /// The simple level with `volumes`.
    static func simpleLevel(volumes: [ClockVolume] = []) throws -> Level {
        try Fixtures.base(id: "rc-field-simple", volumes: volumes)
    }

    /// The fast gear: radius 32,768, ratio 8.
    static let fastGear: ClockGear = ClockGear(radius: 32_768, lift: 0, ratio: 8, phase: 0)

    /// The fast level with one volume.
    static func fastLevel(_ volume: ClockVolume) throws -> Level {
        try Fixtures.base(id: "rc-field-fast", gears: [fastGear], dials: [PhaseDial(gear: 0, steps: 4, start: 0)],
                          nodes: [ClockNode(order: 0, centre: GridPoint(x: 12_540, y: 30_274, z: 0), radius: 6_600,
                                            tick: 10)],
                          volumes: [volume], budget: 3)
    }

    /// A vertical capsule of half-length `half` through `point`.
    static func column(_ point: GridPoint, half: Int, radius: Int) -> ClockVolume {
        ClockVolume(a: GridPoint(x: point.x, y: point.y, z: point.z - half),
                    b: GridPoint(x: point.x, y: point.y, z: point.z + half), radius: radius)
    }

    /// The base path half way between ticks 150 and 151 (sub-tick 1 of depth 1), recomputed.
    static let baseMid150: GridPoint = GridPoint(x: -122, y: 4_184, z: 121)
    /// The base path at tick 300.
    static let baseTick300: GridPoint = GridPoint(x: -2_635, y: -2_632, z: -263)
    /// The fast path half way between ticks 20 and 21.
    static let fastMid20: GridPoint = GridPoint(x: -14_010, y: 29_622, z: 0)
    /// The fast path at 20 3/8 ticks.
    static let fastThreeEighths20: GridPoint = GridPoint(x: -13_646, y: 29_792, z: 0)

    @Test func fixturePointsAreThePathPositions() throws {
        let base: Level = try Self.baseLevel()
        let gears: [ClockGear] = Self.expectedGears(base, Self.witness)
        let ticks: [Int] = [42, 202, 362]
        for index in 0..<3 {
            #expect(Self.expectedPosition(gears, n: ticks[index], shift: 0) == Fixtures.baseNodes[index].centre)
        }
        let ratioGears: [ClockGear] = Self.expectedGears(base, ClockSettings(dialSteps: [5], ratioIndices: [2]))
        for index in 0..<3 {
            #expect(Self.expectedPosition(ratioGears, n: ticks[index], shift: 0) == Fixtures.ratioNodes[index].centre)
        }
        #expect(Self.expectedPosition(gears, n: 301, shift: 1) == Self.baseMid150)
        #expect(Self.expectedPosition(gears, n: 300, shift: 0) == Self.baseTick300)
        #expect(Self.expectedPosition([Self.fastGear], n: 41, shift: 1) == Self.fastMid20)
        #expect(Self.expectedPosition([Self.fastGear], n: 163, shift: 3) == Self.fastThreeEighths20)
        #expect(Self.expectedPosition([Self.fastGear], n: 12, shift: 0) == GridPoint(x: 12_540, y: 30_274, z: 0))
        #expect(Self.expectedPosition([Fixtures.circleGear], n: 0, shift: 0) == GridPoint(x: 4_096, y: 0, z: 0))
        #expect(Self.expectedPosition([Fixtures.circleGear], n: 128, shift: 0) == GridPoint(x: 0, y: 4_096, z: 0))
    }

    // MARK: Positions

    @Test func roundingIsHalfAwayFromZero() {
        let half: Int64 = 1 << 29
        let inputs: [Int64] = [0, half - 1, half, -half + 1, -half, 3 * half, -3 * half, 5 * half - 1,
                               262_144 << 30, -(262_144 << 30)]
        let expected: [Int64] = [0, 0, 1, 0, -1, 2, -2, 2, 262_144, -262_144]
        for index in 0..<inputs.count {
            #expect(Field.rounded(inputs[index]) == expected[index], "round(\(inputs[index]))")
            #expect(Self.divideRounded(inputs[index]) == expected[index], "the test's own rounding")
        }
    }

    /// Gear sets used by the position tests.
    static func gearSets() -> [[ClockGear]] {
        var maximal: [ClockGear] = []
        for g in 0..<8 {
            let sign: Int = g % 2 == 0 ? 1 : -1
            maximal.append(ClockGear(radius: 32_768, lift: sign * 32_768, ratio: g + 1, phase: g * 8_191))
        }
        return [
            [Fixtures.circleGear],
            [ClockGear(radius: 4_096, lift: 0, ratio: 1, phase: 0), ClockGear(radius: 1_024, lift: 512, ratio: 3,
                                                                              phase: 10_240)],
            [ClockGear(radius: 20_000, lift: 3_000, ratio: 5, phase: 1_000),
             ClockGear(radius: 8_000, lift: -6_000, ratio: 7, phase: 30_000)],
            [ClockGear(radius: 1, lift: -32_768, ratio: 8, phase: 65_535)],
            maximal,
        ]
    }

    @Test func positionsEqualTheRecomputation() {
        let ticks: [Int] = [0, 1, 7, 100, 255, 256, 511, 512, 1_000, 65_535]
        for gears in Self.gearSets() {
            for tick in ticks {
                for depth in 0...3 {
                    for sub in [0, (1 << depth) - 1] {
                        let got: GridPoint = Field.position(gears, tick: tick, depth: depth, sub: sub)
                        let want: GridPoint = Self.expectedPosition(gears, n: (tick << depth) + sub, shift: depth)
                        #expect(got == want, "\(gears.count) gears tick \(tick) depth \(depth) sub \(sub)")
                        #expect(abs(got.x) <= 262_144 && abs(got.y) <= 262_144 && abs(got.z) <= 262_144)
                    }
                }
            }
        }
    }

    @Test func aSubTickAtZeroIsTheTick() {
        for gears in Self.gearSets() {
            for tick in [0, 3, 77, 300, 511] {
                let atTick: GridPoint = Field.position(gears, tick: tick)
                for depth in 1...3 {
                    #expect(Field.position(gears, tick: tick, depth: depth, sub: 0) == atTick, "depth \(depth)")
                }
            }
        }
    }

    @Test func theCycleClosesForEveryRatio() {
        for ratio in 1...8 {
            let gears: [ClockGear] = [ClockGear(radius: 5_000, lift: -3_000, ratio: ratio, phase: 12_345),
                                      ClockGear(radius: 1_000, lift: 200, ratio: 9 - ratio, phase: 777)]
            for tick in [0, 1, 99, 511] {
                #expect(Field.position(gears, tick: tick + 512) == Field.position(gears, tick: tick), "ratio \(ratio)")
            }
            for depth in 1...3 {
                let closing: GridPoint = Field.position(gears, tick: 512, depth: depth, sub: 0)
                #expect(closing == Field.position(gears, tick: 0), "ratio \(ratio) depth \(depth) closes")
                let last: GridPoint = Field.position(gears, tick: 511, depth: depth, sub: (1 << depth) - 1)
                let wrapped: GridPoint = Field.position(gears, tick: 1_023, depth: depth, sub: (1 << depth) - 1)
                #expect(last == wrapped)
            }
            let single: [ClockGear] = [ClockGear(radius: 5_000, lift: 0, ratio: ratio, phase: 0)]
            let start: GridPoint = Field.position(single, tick: 0)
            var returns: Int = 0
            for tick in 1...512 where Field.position(single, tick: tick) == start { returns += 1 }
            var expectedReturns: Int = 1
            var odd: Int = ratio
            while odd % 2 == 0 {
                expectedReturns *= 2
                odd /= 2
            }
            #expect(returns == expectedReturns, "ratio \(ratio) is back at its start gcd(ratio, 512) times")
        }
    }

    @Test func cycleIsTheTickPositionsOfTheEffectiveGears() throws {
        let level: Level = try Self.baseLevel()
        let points: [GridPoint] = Field.cycle(level, Self.witness)
        #expect(points.count == 512)
        let gears: [ClockGear] = Self.expectedGears(level, Self.witness)
        for tick in 0..<512 {
            #expect(points[tick] == Self.expectedPosition(gears, n: tick, shift: 0), "tick \(tick)")
        }
    }

    @Test func dialsSetPhasesAndSelectorsSetRatios() throws {
        let level: Level = try Self.baseLevel()
        for step in [-1, 0, 1, 5, 31, 32, 33] {
            for index in 0..<3 {
                let settings: ClockSettings = ClockSettings(dialSteps: [step], ratioIndices: [index])
                let gears: [ClockGear] = Field.effectiveGears(level, settings)
                #expect(gears == Self.expectedGears(level, settings))
                #expect(gears[0] == level.gears[0], "gear 0 has no control")
                #expect(gears[1].ratio == [2, 3, 4][index])
                #expect(gears[1].phase == ((step % 32) + 32) % 32 * 2_048, "step \(step)")
                #expect(gears[1].radius == 1_024 && gears[1].lift == 512)
            }
        }
        var steps: Int = 4
        while steps <= 1_024 {
            let dialLevel: Level = try Fixtures.base(dials: [PhaseDial(gear: 0, steps: steps, start: 0)])
            for step in [0, 1, steps / 2, steps - 1, steps] {
                let gears: [ClockGear] = Field.effectiveGears(dialLevel, ClockSettings(dialSteps: [step],
                                                                                       ratioIndices: []))
                #expect(gears[0].phase == (step % steps) * 65_536 / steps, "steps \(steps) step \(step)")
            }
            steps *= 2
        }
        // Counterexample 1: step 31 of 32 turned to 32 wraps exactly to phase 0, the start position.
        let wrapped: [GridPoint] = Field.cycle(level, ClockSettings(dialSteps: [32], ratioIndices: [1]))
        #expect(wrapped == Field.cycle(level, ClockSettings(dialSteps: [0], ratioIndices: [1])))
    }

    // MARK: Sagitta and depth

    @Test func sagittaFollowsTheIntegerFormula() {
        let sets: [[ClockGear]] = Self.gearSets()
        let base3: [ClockGear] = sets[1]
        let fast: [ClockGear] = [Self.fastGear]
        var maximal: [ClockGear] = []
        for g in 0..<8 { maximal.append(ClockGear(radius: 32_768, lift: 32_768, ratio: 8, phase: g * 8_191)) }
        let checks: [(gears: [ClockGear], expected: [Int])] = [
            (base3, [2, 2, 2, 2]), (fast, [41, 11, 4, 2]), (sets[2], [26, 8, 3, 2]), (maximal, [641, 161, 41, 11]),
        ]
        for check in checks {
            for depth in 0...3 {
                let got: Int = Field.sagitta(check.gears, depth: depth)
                #expect(got == check.expected[depth], "depth \(depth)")
                #expect(got == Self.expectedSagitta(check.gears, depth: depth))
            }
        }
        for gears in sets {
            for depth in 0...3 {
                #expect(Field.sagitta(gears, depth: depth) == Self.expectedSagitta(gears, depth: depth))
            }
        }
    }

    @Test func depthIsTheSmallestSufficientSplit() {
        let fast: [ClockGear] = [Self.fastGear]
        let radii: [Int] = [300, 164, 163, 100, 44, 40, 8, 4, 1, 262_144]
        let expected: [Int] = [0, 0, 1, 1, 1, 2, 3, 3, 3, 0]
        for index in 0..<radii.count {
            #expect(Field.depth(fast, minRadius: radii[index]) == expected[index], "radius \(radii[index])")
            #expect(Field.depth(fast, minRadius: radii[index]) == Self.expectedDepth(fast, minRadius: radii[index]))
        }
    }

    @Test func sagittaBoundIsSound() {
        // 64 chords (every 8th tick) of two gear sets; the path at 1/64-tick samples never leaves the chord between
        // the rounded sub-tick positions by more than S_k.
        let sets: [(gears: [ClockGear], depth: Int)] = [([Self.fastGear], 0), (Self.gearSets()[2], 2)]
        var chords: Int = 0
        for set in sets {
            let s: Int = Field.sagitta(set.gears, depth: set.depth)
            let span: Int = 64 >> set.depth
            for tick in stride(from: 0, to: 512, by: 8) {
                let a: GridPoint = Field.position(set.gears, tick: tick, depth: set.depth, sub: 0)
                // The chord ends at the next sub-tick: (tick, 1) at depth ≥ 1, (tick + 1, 0) at depth 0.
                let next: Int = (tick << set.depth) + 1
                let b: GridPoint = Field.position(set.gears, tick: next >> set.depth, depth: set.depth,
                                                  sub: next & ((1 << set.depth) - 1))
                #expect(a == Self.expectedPosition(set.gears, n: 64 * tick, shift: 6))
                #expect(b == Self.expectedPosition(set.gears, n: 64 * tick + span, shift: 6))
                for j in 0...span {
                    let sample: GridPoint = Self.expectedPosition(set.gears, n: 64 * tick + j, shift: 6)
                    #expect(Self.withinSegment(sample, a, b, radius: s), "tick \(tick) sample \(j)")
                }
                chords += 1
            }
        }
        #expect(chords == 128)
    }

    // MARK: Judgements

    /// One configuration: a label, the level, the settings and the expected outcome.
    struct Configuration {
        let label: String
        let level: Level
        let settings: ClockSettings
        let holds: [Int]
        let miss: ClockMiss?
        let contact: VolumeContact?
        let depth: Int
    }

    static func configurations() throws -> [Configuration] {
        var list: [Configuration] = []
        let base: Level = try baseLevel()
        let all3: [Int] = [5, 5, 5]
        let off: ClockSettings = ClockSettings(dialSteps: [6], ratioIndices: [1])
        list.append(Configuration(label: "win", level: base, settings: witness, holds: all3, miss: nil, contact: nil,
                                  depth: 0))
        list.append(Configuration(label: "node missed by one phase step", level: base, settings: off,
                                  holds: [0, 2, 0], miss: ClockMiss(order: 0, tick: 40), contact: nil, depth: 0))
        list.append(Configuration(label: "missed by one step down", level: base,
                                  settings: ClockSettings(dialSteps: [4], ratioIndices: [1]), holds: [0, 2, 0],
                                  miss: ClockMiss(order: 0, tick: 40), contact: nil, depth: 0))
        let late: Level = try baseLevel(nodes: lateNodes())
        list.append(Configuration(label: "one tick late (hold 4 of 5)", level: late, settings: witness,
                                  holds: [4, 5, 5], miss: ClockMiss(order: 0, tick: 39), contact: nil, depth: 0))
        var small: [ClockNode] = Fixtures.baseNodes
        small[1] = ClockNode(order: 1, centre: small[1].centre, radius: 100, tick: 200)
        list.append(Configuration(label: "second node too small", level: try baseLevel(nodes: small),
                                  settings: witness, holds: [5, 3, 5], miss: ClockMiss(order: 1, tick: 200),
                                  contact: nil, depth: 0))
        let between: ClockVolume = ClockVolume(a: baseMid150, b: baseMid150, radius: 20)
        list.append(Configuration(label: "swept through between ticks only",
                                  level: try baseLevel(volumes: [between]), settings: witness, holds: all3, miss: nil,
                                  contact: VolumeContact(tick: 150, subTick: 0, volume: 0), depth: 0))
        let atTick: ClockVolume = column(baseTick300, half: 300, radius: 20)
        list.append(Configuration(label: "graze at a tick", level: try baseLevel(volumes: [atTick]),
                                  settings: witness, holds: all3, miss: nil,
                                  contact: VolumeContact(tick: 299, subTick: 0, volume: 0), depth: 0))
        list.append(Configuration(label: "missed node and contact", level: try baseLevel(nodes: lateNodes(),
                                                                                          volumes: [atTick]),
                                  settings: witness, holds: [4, 5, 5], miss: ClockMiss(order: 0, tick: 39),
                                  contact: VolumeContact(tick: 299, subTick: 0, volume: 0), depth: 0))
        let ratio: Level = try baseLevel(nodes: Fixtures.ratioNodes)
        list.append(Configuration(label: "win through a ratio shift", level: ratio,
                                  settings: ClockSettings(dialSteps: [5], ratioIndices: [2]), holds: all3, miss: nil,
                                  contact: nil, depth: 0))
        list.append(Configuration(label: "ratio not shifted", level: ratio, settings: witness, holds: [0, 0, 0],
                                  miss: ClockMiss(order: 0, tick: 40), contact: nil, depth: 0))
        let simple: Level = try simpleLevel()
        let zero: ClockSettings = ClockSettings(dialSteps: [0], ratioIndices: [])
        list.append(Configuration(label: "hold wraps the cycle end", level: simple, settings: zero, holds: [5, 5],
                                  miss: nil, contact: nil, depth: 0))
        list.append(Configuration(label: "simple one step off", level: simple,
                                  settings: ClockSettings(dialSteps: [1], ratioIndices: []), holds: [0, 0],
                                  miss: ClockMiss(order: 0, tick: 126), contact: nil, depth: 0))
        let rim: GridPoint = GridPoint(x: 4_160, y: 0, z: 0)
        list.append(Configuration(label: "uncertain volume (touching)",
                                  level: try simpleLevel(volumes: [ClockVolume(a: rim, b: rim, radius: 62)]),
                                  settings: zero, holds: [5, 5], miss: nil,
                                  contact: VolumeContact(tick: 0, subTick: 0, volume: 0), depth: 0))
        list.append(Configuration(label: "volume just clear",
                                  level: try simpleLevel(volumes: [ClockVolume(a: rim, b: rim, radius: 61)]),
                                  settings: zero, holds: [5, 5], miss: nil, contact: nil, depth: 0))
        let fastCases: [(label: String, volume: ClockVolume, contact: VolumeContact, depth: Int)] = [
            ("tunnelling column", column(fastMid20, half: 500, radius: 300),
             VolumeContact(tick: 20, subTick: 0, volume: 0), 0),
            ("thin column, depth 1", column(fastMid20, half: 500, radius: 100),
             VolumeContact(tick: 20, subTick: 0, volume: 0), 1),
            ("thin sphere, depth 2", ClockVolume(a: fastThreeEighths20, b: fastThreeEighths20, radius: 40),
             VolumeContact(tick: 20, subTick: 1, volume: 0), 2),
            ("needle column, depth 3", column(fastThreeEighths20, half: 500, radius: 8),
             VolumeContact(tick: 20, subTick: 2, volume: 0), 3),
            ("needle sphere, depth 3 by default", ClockVolume(a: fastThreeEighths20, b: fastThreeEighths20, radius: 4),
             VolumeContact(tick: 20, subTick: 2, volume: 0), 3),
        ]
        for fastCase in fastCases {
            list.append(Configuration(label: fastCase.label, level: try fastLevel(fastCase.volume), settings: zero,
                                      holds: [5], miss: nil, contact: fastCase.contact, depth: fastCase.depth))
        }
        return list
    }

    @Test func judgementsEqualTheBruteForce() throws {
        let list: [Configuration] = try Self.configurations()
        #expect(list.count >= 8)
        for configuration in list {
            let label: String = configuration.label
            let got: ClockJudgement = Field.judge(configuration.level, configuration.settings)
            let brute: Brute = Self.bruteForce(configuration.level, configuration.settings)
            #expect(got.nodeHolds == brute.holds, "\(label): holds equal the brute force")
            #expect(got.firstMiss == brute.miss, "\(label): first miss equals the brute force")
            #expect(got.depth == brute.depth, "\(label): depth equals the brute force")
            #expect((got.contact == nil) == (brute.touch == nil), "\(label): contact presence")
            if let contact = got.contact, let touch = brute.touch {
                #expect(contact.volume == touch.volume, "\(label): contact volume")
                let eighths: Int = 1 << (3 - got.depth)
                let start: Int = ((contact.tick << got.depth) + contact.subTick) * eighths
                #expect(start <= touch.sample && touch.sample <= start + eighths,
                        "\(label): chord [\(start), \(start + eighths)] holds sample \(touch.sample)")
            }
            #expect(got.nodeHolds == configuration.holds, "\(label): holds")
            #expect(got.firstMiss == configuration.miss, "\(label): first miss")
            #expect(got.contact == configuration.contact, "\(label): contact")
            #expect(got.depth == configuration.depth, "\(label): depth")
            #expect(got.isSolved == (configuration.miss == nil && configuration.contact == nil), "\(label): solved")
        }
    }

    @Test func betweenTickCasesTouchNoTickPosition() throws {
        // The "between ticks" volumes are farther than radius + S_k from every tick position, so a tick-only check
        // would call them clear (counterexample 2); the "at a tick" capsule holds tick 300 itself.
        let base: Level = try Self.baseLevel()
        let baseTicks: [GridPoint] = Field.cycle(base, Self.witness)
        let s: Int = Field.sagitta(Self.expectedGears(base, Self.witness), depth: 0)
        #expect(s == 2)
        for point in baseTicks {
            #expect(!Self.withinSegment(point, Self.baseMid150, Self.baseMid150, radius: 20 + s))
        }
        #expect(Self.withinSegment(baseTicks[300], Self.baseTick300, Self.baseTick300, radius: 0))
        let fastTicks: [GridPoint] = Field.cycle(try Self.fastLevel(Self.column(Self.fastMid20, half: 500,
                                                                                 radius: 300)),
                                                 ClockSettings(dialSteps: [0], ratioIndices: []))
        let top: GridPoint = GridPoint(x: Self.fastMid20.x, y: Self.fastMid20.y, z: 500)
        let bottom: GridPoint = GridPoint(x: Self.fastMid20.x, y: Self.fastMid20.y, z: -500)
        for point in fastTicks {
            #expect(!Self.withinSegment(point, bottom, top, radius: 300 + 41))
        }
    }

    @Test func theUncertainCaseSitsExactlyOnTheEnlargedRadius() throws {
        let p0: GridPoint = Field.position([Fixtures.circleGear], tick: 0)
        let p1: GridPoint = Field.position([Fixtures.circleGear], tick: 1)
        let rim: GridPoint = GridPoint(x: 4_160, y: 0, z: 0)
        #expect(p0 == GridPoint(x: 4_096, y: 0, z: 0))
        #expect(Field.sagitta([Fixtures.circleGear], depth: 0) == 2)
        #expect(Self.squaredDistance(p0, rim) == 64 * 64, "exactly radius 62 + S_0 2")
        let chord: Segment3 = try Segment3(Vec3(Double(p0.x), Double(p0.y), Double(p0.z)),
                                           Vec3(Double(p1.x), Double(p1.y), Double(p1.z)))
        let centre: Vec3 = Vec3(Double(rim.x), Double(rim.y), Double(rim.z))
        let point: Segment3 = try Segment3(centre, centre)
        let d2: Double = SegmentDistance.squared(point: centre, segment: chord)
        #expect(d2 == 4_096)
        let verdict: ContactVerdict = try SegmentDistance.verdict(distanceSquared: d2, radius: 64,
                                                                  bound: SegmentDistance.bound(chord, point))
        #expect(verdict == .uncertain)
    }

    @Test func judgingIsRepeatableAndIgnoresTheBudget() throws {
        let level: Level = try Self.baseLevel()
        let first: ClockJudgement = Field.judge(level, Self.witness)
        #expect(first.isSolved)
        for _ in 0..<3 {
            #expect(Field.judge(level, Self.witness) == first)
        }
        let other: Level = try Fixtures.baseFamily(id: "rc-field-budget", nodes: Fixtures.baseNodes, budget: 50)
        #expect(Field.judge(other, Self.witness) == first)
    }

    // MARK: Trace hash

    @Test func traceHashIsPinnedAndCoversEveryTick() throws {
        let base: Level = try Self.baseLevel()
        let fast: Level = try Self.fastLevel(Self.column(Self.fastMid20, half: 500, radius: 300))
        let checks: [(label: String, level: Level, settings: ClockSettings, pinned: String)] = [
            ("base", base, Self.witness, Self.pinnedBaseTrace),
            ("fast", fast, ClockSettings(dialSteps: [0], ratioIndices: []), Self.pinnedFastTrace),
        ]
        for check in checks {
            let hash: String = Field.traceHash(check.level, check.settings)
            let gears: [ClockGear] = Self.expectedGears(check.level, check.settings)
            var bytes: [UInt8] = []
            for tick in 0..<512 {
                let point: GridPoint = Self.expectedPosition(gears, n: tick, shift: 0)
                for value in [point.x, point.y, point.z] {
                    var bits: UInt64 = UInt64(bitPattern: Int64(value))
                    for _ in 0..<8 {
                        bytes.append(UInt8(bits & 0xFF))
                        bits >>= 8
                    }
                }
            }
            #expect(bytes.count == 512 * 24)
            #expect(hash == StableHash.sha256Hex(bytes), "\(check.label): the hash covers the recomputed ticks")
            #expect(hash.count == 64)
            #expect(Field.traceHash(check.level, check.settings) == hash, "\(check.label): repeatable")
            if check.pinned == "RECORD" {
                print("RippleClockworkFieldTests pin trace \(check.label): \(hash)")
                Issue.record("trace hash of \(check.label) not pinned yet: \(hash)")
            } else {
                #expect(hash == check.pinned, "\(check.label): pinned trace hash")
            }
        }
        #expect(Field.traceHash(base, Self.witness) != Field.traceHash(base, ClockSettings(dialSteps: [6],
                                                                                            ratioIndices: [1])))
    }
}
