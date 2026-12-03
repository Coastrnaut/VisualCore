// HarmonicHelixFieldTests — feature R03-G01-01 T-R03G0101-005 (FR-R03G0101-004 … 007, 011; SC-R03G0101-004, 007;
// clarifications Q1 … Q4). Samples against an in-test recomputation from `HarmonicKernel.sum` and its own
// half-away-from-zero division, the dial phase formula, the spin, fifteen judged configurations each equal to an
// independent brute force, and the pinned sample-trace hash.
//
// The brute force recomputes every sample itself, then decides ring passes with exact integer arithmetic (the squared
// distance from a centre to a segment compared with r² as a rational: inside, on the boundary or outside; boundary
// counts as uncertain, so it does not pass), spheres the same way (boundary touches) and non-degenerate capsules with
// `SegmentDistance.squared(_:_:)`, `bound` and `verdict`. The test coordinates stay below 10,000, so every exact
// difference from r² that is not zero exceeds `SegmentDistance`'s error bound and the two methods agree.
//
// The circle level: one spiral x = 4,096·sin(2π(1,024k + 16,384 + dial)/65,536), y = 4,096·sin(2π·1,024k/65,536),
// rise 32, 64 samples (one full turn), one x dial of 64 steps (one sample's angle per step). Its rings sit on samples
// 8, 24 and 40 of step 0. The two-spiral level adds a spiral of x harmonics (2,048, 1,024, 16,384) and
// (512, 512, 0), y harmonic (2,048, 1,024, 0), rise 48, 48 samples, with a y dial of 16 steps whose rings sit on its
// samples 5, 20 and 35 at step 3, and a column capsule (0, 0, −1,000)–(0, 0, 3,000) of radius 200 (the second
// spiral clears the axis by about 270 at step 3; the radius-500 variant touches it). Every frequency is within
// 0 … 1,024.
// Expected outcomes were worked out before the run with an independent model of the kernel. Explicit types, plain
// loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
@testable import HarmonicHelixCore

@Suite struct HarmonicHelixFieldTests {
    typealias Level = HarmonicHelixLevel
    typealias Field = HarmonicHelixField

    /// The pinned trace hashes of the circle level (spin 1,024, step 0) and the two-spiral level at its witness
    /// (steps [0, 3]); pinned 2026-12-03, equal to an independent Python port of the kernel.
    static let pinnedCircleTrace: String =
        "cecf9de45f4415e1aef2b1112eb378a98071bc8a6d34d264a357b405f11a6de4"
    static let pinnedTwoSpiralTrace: String =
        "81e6ec9552ef3b564ef73488d499cdbfcd04fda4dc95d8f7f34f1f708b8c4ada"

    // MARK: Builders

    /// The circle spiral of radius 4,096, rise 32, 64 samples.
    static let circle: HelixSpiral = HelixSpiral(x: [Harmonic(amplitude: 4_096, frequency: 1_024, phase: 16_384)],
                                                 y: [Harmonic(amplitude: 4_096, frequency: 1_024, phase: 0)],
                                                 rise: 32, samples: 64)
    /// The second spiral of the two-spiral level.
    static let second: HelixSpiral = HelixSpiral(
        x: [Harmonic(amplitude: 2_048, frequency: 1_024, phase: 16_384),
            Harmonic(amplitude: 512, frequency: 512, phase: 0)],
        y: [Harmonic(amplitude: 2_048, frequency: 1_024, phase: 0)], rise: 48, samples: 48)
    /// The x dial of the circle: 64 steps.
    static let circleDial: HelixDial = HelixDial(spiral: 0, axis: .x, harmonic: 0, steps: 64, start: 0)
    /// The y dial of the second spiral: 16 steps.
    static let secondDial: HelixDial = HelixDial(spiral: 1, axis: .y, harmonic: 0, steps: 16, start: 0)

    /// A circle level with the given rings, volumes and spin.
    static func circleLevel(rings: [HelixRing], volumes: [HelixVolume] = [], spin: Int = 0) throws -> Level {
        try Level(id: "hh-field-circle", spirals: [circle], dials: [circleDial], rings: rings, volumes: volumes,
                  budget: 14, spin: spin)
    }

    /// Sample `k` of a spiral of the circle level at step 0, tick 0, recomputed in the test.
    static func circlePoint(_ k: Int) -> GridPoint {
        expectedSamples(circle, dials: [circleDial], spiralIndex: 0, steps: [0], spin: 0, tick: 0)[k]
    }

    /// The three rings on circle samples 8, 24 and 40 with `orders` and `radius`.
    static func circleRings(orders: [Int] = [0, 1, 2], radius: Int = 64) -> [HelixRing] {
        let ks: [Int] = [8, 24, 40]
        var rings: [HelixRing] = []
        for index in 0..<3 {
            rings.append(HelixRing(spiral: 0, order: orders[index], centre: circlePoint(ks[index]), radius: radius))
        }
        return rings
    }

    /// A sphere of `radius` at `centre`.
    static func sphere(_ centre: GridPoint, radius: Int) -> HelixVolume {
        HelixVolume(a: centre, b: centre, radius: radius)
    }

    /// The two-spiral level: circle rings at step 0, second-spiral rings at step 3, the column capsule of
    /// `columnRadius` (200 clears the witness, 500 touches it).
    static func twoSpiralLevel(columnRadius: Int = 200) throws -> Level {
        var rings: [HelixRing] = circleRings()
        let secondPoints: [GridPoint] = expectedSamples(second, dials: [circleDial, secondDial], spiralIndex: 1,
                                                        steps: [0, 3], spin: 0, tick: 0)
        let ks: [Int] = [5, 20, 35]
        for index in 0..<3 {
            rings.append(HelixRing(spiral: 1, order: index, centre: secondPoints[ks[index]], radius: 64))
        }
        let column: HelixVolume = HelixVolume(a: GridPoint(x: 0, y: 0, z: -1_000), b: GridPoint(x: 0, y: 0, z: 3_000),
                                              radius: columnRadius)
        return try Level(id: "hh-field-two", spirals: [circle, second], dials: [circleDial, secondDial],
                         rings: rings, volumes: [column], budget: 18, spin: 0)
    }

    // MARK: Independent recomputation

    /// n / 2³⁰ rounded half away from zero, by quotient and remainder (not the kernel's shifts).
    static func divideRounded(_ n: Int64) -> Int64 {
        let unit: Int64 = 1 << 30
        let quotient: Int64 = n / unit
        let remainder: Int64 = n % unit
        if remainder.magnitude * 2 >= UInt64(unit) {
            return n < 0 ? quotient - 1 : quotient + 1
        }
        return quotient
    }

    /// The samples of `spiral` (index `spiralIndex` among `dials`' targets) recomputed from `HarmonicKernel.sum`.
    static func expectedSamples(_ spiral: HelixSpiral, dials: [HelixDial], spiralIndex: Int, steps: [Int], spin: Int,
                                tick: Int) -> [GridPoint] {
        var axes: [[Harmonic]] = [spiral.x, spiral.y]
        let axisNames: [HelixAxis] = [.x, .y]
        for a in 0..<2 {
            var shifted: [Harmonic] = []
            for h in 0..<axes[a].count {
                var phase: Int = Int(axes[a][h].phase) + spin * tick
                for d in 0..<dials.count {
                    let dial: HelixDial = dials[d]
                    if dial.spiral == spiralIndex && dial.axis == axisNames[a] && dial.harmonic == h {
                        phase += steps[d] * 65_536 / dial.steps
                    }
                }
                phase = phase % 65_536
                shifted.append(Harmonic(amplitude: axes[a][h].amplitude, frequency: axes[a][h].frequency,
                                        phase: Int32(phase)))
            }
            axes[a] = shifted
        }
        var points: [GridPoint] = []
        for k in 0..<spiral.samples {
            var x: Int64 = 0
            var y: Int64 = 0
            do {
                x = divideRounded(try HarmonicKernel.sum(axes[0], tick: Int64(k)))
                y = divideRounded(try HarmonicKernel.sum(axes[1], tick: Int64(k)))
            } catch {
                Issue.record("kernel refused \(error)")
            }
            points.append(GridPoint(x: Int(x), y: Int(y), z: k * spiral.rise))
        }
        return points
    }

    /// The exact relation of a squared distance to r².
    enum Exact: Equatable {
        case inside, boundary, outside
    }

    /// Compares `lhs` with `rhs` exactly.
    static func compare(_ lhs: Int, _ rhs: Int) -> Exact {
        if lhs < rhs { return .inside }
        if lhs == rhs { return .boundary }
        return .outside
    }

    /// The exact relation of the distance from `c` to the segment p–q with `radius`, in integers: the projection
    /// parameter t = (c − p)·d / d·d clamped to [0, 1]; inside the segment d²·|d|² = |w|²·|d|² − (w·d)².
    static func exactPointSegment(_ c: GridPoint, _ p: GridPoint, _ q: GridPoint, radius: Int) -> Exact {
        let w: [Int] = [c.x - p.x, c.y - p.y, c.z - p.z]
        let d: [Int] = [q.x - p.x, q.y - p.y, q.z - p.z]
        let wd: Int = w[0] * d[0] + w[1] * d[1] + w[2] * d[2]
        let dd: Int = d[0] * d[0] + d[1] * d[1] + d[2] * d[2]
        let ww: Int = w[0] * w[0] + w[1] * w[1] + w[2] * w[2]
        if dd == 0 || wd <= 0 { return compare(ww, radius * radius) }
        if wd >= dd {
            let e: [Int] = [c.x - q.x, c.y - q.y, c.z - q.z]
            return compare(e[0] * e[0] + e[1] * e[1] + e[2] * e[2], radius * radius)
        }
        return compare(ww * dd - wd * wd, radius * radius * dd)
    }

    /// `point` as a `Vec3`.
    static func vector(_ point: GridPoint) -> Vec3 {
        Vec3(Double(point.x), Double(point.y), Double(point.z))
    }

    /// The brute-force judgement of `steps` on `level`, independent of `HarmonicHelixField`.
    static func bruteForce(_ level: Level, steps: [Int]) throws -> HelixJudgement {
        var held: Int = 0
        var passes: [[Bool]] = []
        var ordered: [Bool] = []
        var contact: HelixContact? = nil
        for tick in 0..<6 {
            passes = []
            ordered = []
            contact = nil
            for s in 0..<level.spirals.count {
                let points: [GridPoint] = expectedSamples(level.spirals[s], dials: level.dials, spiralIndex: s,
                                                          steps: steps, spin: level.spin, tick: tick)
                var spiralPasses: [Bool] = []
                var entries: [Int] = []
                for order in 0..<12 {
                    for ring in level.rings where ring.spiral == s && ring.order == order {
                        var entry: Int = -1
                        for j in 0..<(points.count - 1) where entry < 0 {
                            let relation: Exact = exactPointSegment(ring.centre, points[j], points[j + 1],
                                                                    radius: ring.radius)
                            if relation == .inside { entry = j }
                        }
                        spiralPasses.append(entry >= 0)
                        entries.append(entry)
                    }
                }
                var good: Bool = true
                for index in 0..<entries.count {
                    if entries[index] < 0 { good = false }
                    if index > 0 && entries[index] <= entries[index - 1] { good = false }
                }
                passes.append(spiralPasses)
                ordered.append(good)
                if contact != nil { continue }
                for j in 0..<(points.count - 1) where contact == nil {
                    for v in 0..<level.volumes.count where contact == nil {
                        let volume: HelixVolume = level.volumes[v]
                        let touches: Bool
                        if volume.a == volume.b {
                            let relation: Exact = exactPointSegment(volume.a, points[j], points[j + 1],
                                                                    radius: volume.radius)
                            touches = relation != .outside
                        } else {
                            let segment: Segment3 = try Segment3(vector(points[j]), vector(points[j + 1]))
                            let axis: Segment3 = try Segment3(vector(volume.a), vector(volume.b))
                            let d2: Double = SegmentDistance.squared(segment, axis)
                            let verdict: ContactVerdict = try SegmentDistance.verdict(
                                distanceSquared: d2, radius: Double(volume.radius),
                                bound: SegmentDistance.bound(segment, axis))
                            touches = verdict != .outside
                        }
                        if touches { contact = HelixContact(spiral: s, segment: j, volume: v) }
                    }
                }
            }
            var satisfied: Bool = contact == nil
            for good in ordered where !good { satisfied = false }
            if !satisfied { break }
            held += 1
        }
        return HelixJudgement(ringPasses: passes, inOrder: ordered, volumeContact: contact, holdTicks: held)
    }

    // MARK: Samples, dial phase, spin

    @Test func roundingIsHalfAwayFromZero() {
        let half: Int64 = 1 << 29
        let inputs: [Int64] = [0, half - 1, half, -half + 1, -half, 3 * half, -3 * half, 5 * half - 1,
                               32_768 << 30, -(32_768 << 30)]
        let expected: [Int64] = [0, 0, 1, 0, -1, 2, -2, 2, 32_768, -32_768]
        for index in 0..<inputs.count {
            #expect(Field.rounded(inputs[index]) == expected[index], "round(\(inputs[index]))")
            #expect(Self.divideRounded(inputs[index]) == expected[index], "the test's own rounding")
        }
    }

    @Test func samplesEqualTheRecomputation() throws {
        let level: Level = try Self.twoSpiralLevel()
        let settings: [[Int]] = [[0, 0], [0, 3], [1, 15], [63, 8], [32, 1], [-1, 17], [64, 16]]
        for steps in settings {
            for tick in [0, 1, 5] {
                for s in 0..<2 {
                    let got: [GridPoint] = Field.samples(level, spiral: s, steps: steps, spinTick: tick)
                    var wrapped: [Int] = []
                    for d in 0..<steps.count {
                        let n: Int = level.dials[d].steps
                        wrapped.append(((steps[d] % n) + n) % n)
                    }
                    let want: [GridPoint] = Self.expectedSamples(level.spirals[s], dials: level.dials, spiralIndex: s,
                                                                 steps: wrapped, spin: level.spin, tick: tick)
                    #expect(got == want, "spiral \(s) steps \(steps) tick \(tick)")
                    #expect(got.count == level.spirals[s].samples)
                }
            }
        }
        let circleLevel: Level = try Self.circleLevel(rings: Self.circleRings())
        let first: [GridPoint] = Field.samples(circleLevel, spiral: 0, steps: [0], spinTick: 0)
        #expect(first[0] == GridPoint(x: 4_096, y: 0, z: 0), "the quarter turn is exact")
        #expect(first[8] == GridPoint(x: 2_896, y: 2_896, z: 256))
        #expect(first[16] == GridPoint(x: 0, y: 4_096, z: 512))
        #expect(first[24] == GridPoint(x: -2_896, y: 2_896, z: 768))
        #expect(first[40] == GridPoint(x: -2_896, y: -2_896, z: 1_280))
        #expect(first[63].z == 63 * 32)
    }

    @Test func dialPhaseIsStepTimesTurnOverSteps() {
        var steps: Int = 4
        while steps <= 1_024 {
            let dial: HelixDial = HelixDial(spiral: 0, axis: .y, harmonic: 0, steps: steps, start: 0)
            for step in [0, 1, steps / 2, steps - 1] {
                #expect(Field.phase(of: dial, step: step) == step * 65_536 / steps, "steps \(steps) step \(step)")
            }
            #expect(Field.phase(of: dial, step: steps - 1) + 65_536 / steps == 65_536, "the last step wraps to 0")
            steps *= 2
        }
        let quarter: HelixDial = HelixDial(spiral: 0, axis: .x, harmonic: 0, steps: 4, start: 0)
        #expect(Field.phase(of: quarter, step: 1) == 16_384)
        #expect(Field.phase(of: quarter, step: 3) == 49_152)
    }

    @Test func aDialStepIsOneSampleOfTheCircle() throws {
        let level: Level = try Self.circleLevel(rings: Self.circleRings())
        let zero: [GridPoint] = Field.samples(level, spiral: 0, steps: [0], spinTick: 0)
        let wrapped: [GridPoint] = Field.samples(level, spiral: 0, steps: [64], spinTick: 0)
        let last: [GridPoint] = Field.samples(level, spiral: 0, steps: [63], spinTick: 0)
        #expect(wrapped == zero, "step 64 wraps exactly to step 0")
        #expect(last != zero)
        // A dial on x alone shifts x by one sample: x at step 1 equals x of the next sample at step 0.
        let one: [GridPoint] = Field.samples(level, spiral: 0, steps: [1], spinTick: 0)
        for k in 0..<63 {
            #expect(one[k].x == zero[k + 1].x, "x shifted at \(k)")
            #expect(one[k].y == zero[k].y, "y unchanged at \(k)")
        }
    }

    @Test func spinAddsSpinTimesTick() throws {
        let spun: Level = try Self.circleLevel(rings: Self.circleRings(), spin: 1_024)
        let still: Level = try Self.circleLevel(rings: Self.circleRings(), spin: 0)
        let base: [GridPoint] = Field.samples(still, spiral: 0, steps: [0], spinTick: 0)
        for tick in 0..<6 {
            let moved: [GridPoint] = Field.samples(spun, spiral: 0, steps: [0], spinTick: tick)
            for k in 0..<(64 - tick) {
                #expect(moved[k].x == base[k + tick].x && moved[k].y == base[k + tick].y, "tick \(tick) sample \(k)")
                #expect(moved[k].z == k * 32)
            }
            // The spin equals a dial turn of the same phase on both axes.
            let want: [GridPoint] = Self.expectedSamples(Self.circle, dials: [Self.circleDial], spiralIndex: 0,
                                                         steps: [0], spin: 1_024, tick: tick)
            #expect(moved == want)
        }
        let odd: Level = try Self.circleLevel(rings: Self.circleRings(), spin: 7)
        for tick in [0, 3, 65_536 / 7 + 1] {
            let got: [GridPoint] = Field.samples(odd, spiral: 0, steps: [5], spinTick: tick)
            let want: [GridPoint] = Self.expectedSamples(Self.circle, dials: [Self.circleDial], spiralIndex: 0,
                                                         steps: [5], spin: 7, tick: tick)
            #expect(got == want, "spin 7 tick \(tick)")
        }
    }

    // MARK: Judgements

    /// One configuration: a label, the level, the dial steps and the expected outcome.
    struct Configuration {
        let label: String
        let level: Level
        let steps: [Int]
        let holdTicks: Int
        let ringPasses: [[Bool]]
        let inOrder: [Bool]
        let contact: HelixContact?
    }

    static func configurations() throws -> [Configuration] {
        var list: [Configuration] = []
        let all: [[Bool]] = [[true, true, true]]
        let none: [[Bool]] = [[false, false, false]]
        let rings: [HelixRing] = circleRings()
        list.append(Configuration(label: "win", level: try circleLevel(rings: rings), steps: [0], holdTicks: 6,
                                  ringPasses: all, inOrder: [true], contact: nil))
        list.append(Configuration(label: "ring missed by one step", level: try circleLevel(rings: rings), steps: [1],
                                  holdTicks: 0, ringPasses: none, inOrder: [false], contact: nil))
        list.append(Configuration(label: "missed by one step down", level: try circleLevel(rings: rings),
                                  steps: [63], holdTicks: 0, ringPasses: none, inOrder: [false], contact: nil))
        list.append(Configuration(label: "out of order", level: try circleLevel(rings: circleRings(orders: [2, 0, 1])),
                                  steps: [0], holdTicks: 0, ringPasses: all, inOrder: [false], contact: nil))
        let p30: GridPoint = circlePoint(30)
        let graze: HelixVolume = sphere(GridPoint(x: p30.x + 10, y: p30.y, z: p30.z), radius: 32)
        list.append(Configuration(label: "volume graze", level: try circleLevel(rings: rings, volumes: [graze]),
                                  steps: [0], holdTicks: 0, ringPasses: all, inOrder: [true],
                                  contact: HelixContact(spiral: 0, segment: 29, volume: 0)))
        // Sample 0 is exactly (4,096, 0, 0) and segment 0 leaves it inwards, so (4,160, 0, 0) is exactly 64 away.
        let rim: GridPoint = GridPoint(x: 4_160, y: 0, z: 0)
        var uncertainRings: [HelixRing] = rings
        uncertainRings[0] = HelixRing(spiral: 0, order: 0, centre: rim, radius: 64)
        list.append(Configuration(label: "uncertain ring", level: try circleLevel(rings: uncertainRings), steps: [0],
                                  holdTicks: 0, ringPasses: [[false, true, true]], inOrder: [false], contact: nil))
        list.append(Configuration(label: "uncertain volume",
                                  level: try circleLevel(rings: rings, volumes: [sphere(rim, radius: 64)]),
                                  steps: [0], holdTicks: 0, ringPasses: all, inOrder: [true],
                                  contact: HelixContact(spiral: 0, segment: 0, volume: 0)))
        list.append(Configuration(label: "volume just clear",
                                  level: try circleLevel(rings: rings, volumes: [sphere(rim, radius: 63)]),
                                  steps: [0], holdTicks: 6, ringPasses: all, inOrder: [true], contact: nil))
        list.append(Configuration(label: "hold of 5",
                                  level: try circleLevel(rings: circleRings(radius: 150), spin: 1_024), steps: [0],
                                  holdTicks: 5, ringPasses: none, inOrder: [false], contact: nil))
        let two: Level = try twoSpiralLevel()
        list.append(Configuration(label: "second win", level: two, steps: [0, 3], holdTicks: 6,
                                  ringPasses: [[true, true, true], [true, true, true]], inOrder: [true, true],
                                  contact: nil))
        list.append(Configuration(label: "second spiral one step off", level: two, steps: [0, 2], holdTicks: 0,
                                  ringPasses: [[true, true, true], [false, false, false]], inOrder: [true, false],
                                  contact: nil))
        list.append(Configuration(label: "third ring alone", level: two, steps: [0, 4], holdTicks: 0,
                                  ringPasses: [[true, true, true], [false, false, true]], inOrder: [true, false],
                                  contact: nil))
        let thick: Level = try twoSpiralLevel(columnRadius: 500)
        list.append(Configuration(label: "every ring but the column touched", level: thick, steps: [0, 3],
                                  holdTicks: 0, ringPasses: [[true, true, true], [true, true, true]],
                                  inOrder: [true, true], contact: HelixContact(spiral: 1, segment: 17, volume: 0)))
        list.append(Configuration(label: "column touched off the witness", level: thick, steps: [0, 4],
                                  holdTicks: 0, ringPasses: [[true, true, true], [false, false, true]],
                                  inOrder: [true, false], contact: HelixContact(spiral: 1, segment: 15, volume: 0)))
        let bar: HelixVolume = HelixVolume(a: GridPoint(x: p30.x + 15, y: p30.y, z: 900),
                                           b: GridPoint(x: p30.x + 15, y: p30.y, z: 1_020), radius: 20)
        list.append(Configuration(label: "capsule graze", level: try circleLevel(rings: rings, volumes: [bar]),
                                  steps: [0], holdTicks: 0, ringPasses: all, inOrder: [true],
                                  contact: HelixContact(spiral: 0, segment: 29, volume: 0)))
        return list
    }

    @Test func judgementsEqualTheBruteForce() throws {
        let list: [Configuration] = try Self.configurations()
        #expect(list.count >= 8)
        for configuration in list {
            let got: HelixJudgement = Field.judge(configuration.level, steps: configuration.steps)
            let brute: HelixJudgement = try Self.bruteForce(configuration.level, steps: configuration.steps)
            #expect(got == brute, "\(configuration.label): kernel equals brute force")
            #expect(got.holdTicks == configuration.holdTicks, "\(configuration.label): hold")
            #expect(got.ringPasses == configuration.ringPasses, "\(configuration.label): passes")
            #expect(got.inOrder == configuration.inOrder, "\(configuration.label): order")
            #expect(got.volumeContact == configuration.contact, "\(configuration.label): contact")
            #expect(got.isSolved == (configuration.holdTicks == 6), "\(configuration.label): solved")
        }
    }

    @Test func boundaryCasesAreExactlyOnTheRadius() {
        // The uncertain configurations really sit on the boundary: exact distance² == r² from segment 0.
        let p0: GridPoint = Self.circlePoint(0)
        let p1: GridPoint = Self.circlePoint(1)
        let rim: GridPoint = GridPoint(x: 4_160, y: 0, z: 0)
        #expect(p0 == GridPoint(x: 4_096, y: 0, z: 0))
        #expect(Self.exactPointSegment(rim, p0, p1, radius: 64) == .boundary)
        #expect(Self.exactPointSegment(rim, p0, p1, radius: 65) == .inside)
        #expect(Self.exactPointSegment(rim, p0, p1, radius: 63) == .outside)
        do {
            let segment: Segment3 = try Segment3(Self.vector(p0), Self.vector(p1))
            let centre: Segment3 = try Segment3(Self.vector(rim), Self.vector(rim))
            let d2: Double = SegmentDistance.squared(point: Self.vector(rim), segment: segment)
            let verdict: ContactVerdict = try SegmentDistance.verdict(
                distanceSquared: d2, radius: 64, bound: SegmentDistance.bound(segment, centre))
            #expect(d2 == 4_096)
            #expect(verdict == .uncertain)
        } catch {
            Issue.record("segment refused: \(error)")
        }
    }

    @Test func judgingIsRepeatable() throws {
        let level: Level = try Self.twoSpiralLevel()
        let first: HelixJudgement = Field.judge(level, steps: [0, 3])
        for _ in 0..<3 {
            #expect(Field.judge(level, steps: [0, 3]) == first)
        }
        #expect(first.isSolved)
    }

    // MARK: Trace hash

    @Test func traceHashIsPinnedAndCoversEverySample() throws {
        let circleLevel: Level = try Self.circleLevel(rings: Self.circleRings(radius: 150), spin: 1_024)
        let twoLevel: Level = try Self.twoSpiralLevel()
        let checks: [(label: String, level: Level, steps: [Int], pinned: String)] = [
            ("circle", circleLevel, [0], Self.pinnedCircleTrace),
            ("two spirals", twoLevel, [0, 3], Self.pinnedTwoSpiralTrace),
        ]
        for check in checks {
            let hash: String = Field.traceHash(check.level, steps: check.steps)
            var bytes: [UInt8] = []
            for tick in 0..<6 {
                for s in 0..<check.level.spirals.count {
                    let points: [GridPoint] = Self.expectedSamples(check.level.spirals[s], dials: check.level.dials,
                                                                   spiralIndex: s, steps: check.steps,
                                                                   spin: check.level.spin, tick: tick)
                    for point in points {
                        for value in [point.x, point.y, point.z] {
                            var bits: UInt64 = UInt64(bitPattern: Int64(value))
                            for _ in 0..<8 {
                                bytes.append(UInt8(bits & 0xFF))
                                bits >>= 8
                            }
                        }
                    }
                }
            }
            #expect(hash == StableHash.sha256Hex(bytes), "\(check.label): the hash covers the recomputed samples")
            #expect(hash.count == 64)
            #expect(Field.traceHash(check.level, steps: check.steps) == hash, "\(check.label): repeatable")
            if check.pinned == "RECORD" {
                print("HarmonicHelixFieldTests pin trace \(check.label): \(hash)")
                Issue.record("trace hash of \(check.label) not pinned yet: \(hash)")
            } else {
                #expect(hash == check.pinned, "\(check.label): pinned trace hash")
            }
        }
        #expect(Field.traceHash(twoLevel, steps: [0, 3]) != Field.traceHash(twoLevel, steps: [0, 2]))
    }
}
