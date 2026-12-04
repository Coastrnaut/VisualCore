// HarmonicArchipelagoFieldTests — feature R03-G04-01 T-R03G0401-009 (FR-R03G0401-006, 007, 011; SC-R03G0401-004,
// 007; clarifications 1 … 6 and the second pass). Walkway samples against an in-test recomputation, hand-worked
// sample values, the reversed-bridge and single-island coupling properties, fixed judgements each equal to hand-worked
// facts and to an independent brute force, every setting of five small levels against the brute force, the reason
// precedence, and the pinned trace hash and judgement digest with the digest's limit.
//
// Independence: the recomputation never calls `StandingMode`, `PolylineCourse` or the field. Each mode of number n,
// amplitude A and phase θ adds (A/2) · sin(a₁) + (A/2) · sin(a₂) in Q30, with the kernel's own `sinCos` values at
// a₁ = (n · T + θ_t) mod 65,536 and a₂ = (n · T + 65,536 − θ_t) mod 65,536, θ_t = (θ + n · Ω · t) mod 65,536 and
// T = p · 32,768 / M for the position p (k from the bridge's first island and for fixed modes, M − k from its second
// island); the sum is divided by 2³⁰ and the base line (P · (M − k) + Q · k) by M, both rounded half away from zero by
// quotient and remainder. The brute force decides a stone or a sphere volume exactly in integers (the projection
// parameter of the centre on the segment, as rationals), and a capsule or a bridge pair by a 64-step subdivision of
// each segment (an upper bound of the distance and a lower bound by the step length), refined to 4,096 steps when the
// two bounds straddle the radius; "uncertain" cases are the exact boundary only (the grazing sphere).
//
// Pinning rule (tasks.md T-R03G0401-009): a pinned value "RECORD" prints the computed hash and records an issue; the
// lead pins the value after two host runs agree. Fixtures: `ArchipelagoFixtures`. Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
@testable import HarmonicArchipelagoCore

@Suite struct HarmonicArchipelagoFieldTests {
    typealias Level = HarmonicArchipelagoLevel
    typealias Field = HarmonicArchipelagoField
    typealias F = ArchipelagoFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned trace hash of ha-08-wide at its start settings (pinned 2026-12-04).
    static let pinnedWideTrace: String =
        "30b84c6b1714509a4c2ece0f3de12782edcdefba0d548052c466b213d1550bfc"
    /// The pinned judgement digest of ha-01-span (8 settings; pinned 2026-12-04).
    static let pinnedSpanDigest: String =
        "98c1b33d0325112b89dd4efb00d9f9ddb118232fa4bc5d0ff93577b7004058d6"

    // MARK: Independent recomputation

    /// n / d (d > 0) rounded half away from zero, by quotient and remainder.
    static func divideRounded(_ n: Int64, _ d: Int64) -> Int64 {
        let quotient: Int64 = n / d
        let remainder: Int64 = n % d
        if remainder.magnitude * 2 >= UInt64(d) {
            return n < 0 ? quotient - 1 : quotient + 1
        }
        return quotient
    }

    /// One standing mode's Q30 value at position `position` of `segments`, membrane tick `tick` and drift `drift`.
    static func modeQ30(mode n: Int, amplitude: Int, phase: Int, position: Int, segments: Int, tick: Int,
                        drift: Int) -> Int64 {
        let theta: Int = (phase + n * drift * tick) % 65_536
        let kernelTick: Int = position * 32_768 / segments
        let first: Int = (n * kernelTick + theta) % 65_536
        let second: Int = (n * kernelTick + 65_536 - theta) % 65_536
        let half: Int64 = Int64(amplitude / 2)
        return half * HarmonicKernel.sinCos(phase: Int64(first)).sin
            + half * HarmonicKernel.sinCos(phase: Int64(second)).sin
    }

    /// Island `island`'s Q30 value at `position`: its mode `modes[settings.modes[i]]` and phase
    /// (phase + step · 65,536 / steps) mod 65,536.
    static func islandQ30(_ level: Level, island: Int, settings: ArchipelagoSettings, position: Int, segments: Int,
                          tick: Int) -> Int64 {
        let shape: ArchipelagoIsland = level.islands[island]
        let n: Int = shape.modes[settings.modes[island]]
        let phase: Int = (shape.phase + settings.steps[island] * 65_536 / shape.steps) % 65_536
        return modeQ30(mode: n, amplitude: shape.amplitude, phase: phase, position: position, segments: segments,
                       tick: tick, drift: level.drift)
    }

    /// The samples of `bridge` recomputed from the kernel's sine values (settings in range, no reduction).
    static func expectedSamples(_ level: Level, bridge: Int, settings: ArchipelagoSettings,
                                tick: Int) -> [GridPoint] {
        let shape: ArchipelagoBridge = level.bridges[bridge]
        let m: Int = shape.segments
        let p: GridPoint = level.islands[shape.from].anchor
        let q: GridPoint = level.islands[shape.to].anchor
        var points: [GridPoint] = []
        for k in 0...m {
            if k == 0 || k == m {
                points.append(k == 0 ? p : q)
                continue
            }
            let x: Int64 = divideRounded(Int64(p.x * (m - k) + q.x * k), Int64(m))
            let y: Int64 = divideRounded(Int64(p.y * (m - k) + q.y * k), Int64(m))
            let z: Int64 = divideRounded(Int64(p.z * (m - k) + q.z * k), Int64(m))
            var lift: Int64 = islandQ30(level, island: shape.from, settings: settings, position: k, segments: m,
                                        tick: tick)
            lift += islandQ30(level, island: shape.to, settings: settings, position: m - k, segments: m, tick: tick)
            for mode in shape.fixed {
                lift += modeQ30(mode: mode.mode, amplitude: mode.amplitude, phase: mode.phase, position: k,
                                segments: m, tick: tick, drift: level.drift)
            }
            points.append(GridPoint(x: Int(x), y: Int(y), z: Int(z + divideRounded(lift, 1 << 30))))
        }
        return points
    }

    // MARK: Brute-force contacts

    /// The exact relation of a distance to a radius; `tooClose` is a non-boundary case within 1 unit of r² (the
    /// fixtures avoid it).
    enum Exact: Equatable {
        case inside, boundary, outside, tooClose
    }

    /// Compares `lhs` with `rhs` exactly.
    static func compare(_ lhs: Int, _ rhs: Int) -> Exact {
        if lhs < rhs { return .inside }
        if lhs == rhs { return .boundary }
        return .outside
    }

    /// The exact relation of the distance from `c` to the segment p–q with `radius`, in integers: the projection
    /// parameter (c − p)·d / d·d clamped to [0, 1]; inside the segment d² · |d|² = |w|² · |d|² − (w·d)².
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
        let numerator: Int = ww * dd - wd * wd
        let target: Int = radius * radius * dd
        if numerator == target { return .boundary }
        if abs(numerator - target) < dd { return .tooClose }
        return numerator < target ? .inside : .outside
    }

    /// The Euclidean distance from `point` to the segment a–b, in `Double`.
    static func pointSegment(_ point: [Double], _ a: [Double], _ b: [Double]) -> Double {
        let d: [Double] = [b[0] - a[0], b[1] - a[1], b[2] - a[2]]
        let w: [Double] = [point[0] - a[0], point[1] - a[1], point[2] - a[2]]
        let dd: Double = d[0] * d[0] + d[1] * d[1] + d[2] * d[2]
        var u: Double = 0
        if dd > 0 { u = min(1, max(0, (w[0] * d[0] + w[1] * d[1] + w[2] * d[2]) / dd)) }
        let g: [Double] = [w[0] - d[0] * u, w[1] - d[1] * u, w[2] - d[2] * u]
        return (g[0] * g[0] + g[1] * g[1] + g[2] * g[2]).squareRoot()
    }

    /// `point` as three doubles.
    static func doubles(_ point: GridPoint) -> [Double] {
        [Double(point.x), Double(point.y), Double(point.z)]
    }

    /// The length of a–b.
    static func length(_ a: [Double], _ b: [Double]) -> Double {
        pointSegment(a, b, b)
    }

    /// The least distance from the `steps` + 1 subdivision points of s₀–s₁ to the segment t₀–t₁ (an upper bound of
    /// the segment distance; it exceeds the distance by at most |s| / (2 · steps)).
    static func subdivided(_ s0: [Double], _ s1: [Double], _ t0: [Double], _ t1: [Double], steps: Int) -> Double {
        var best: Double = .infinity
        for i in 0...steps {
            let u: Double = Double(i) / Double(steps)
            let point: [Double] = [s0[0] + (s1[0] - s0[0]) * u, s0[1] + (s1[1] - s0[1]) * u,
                                   s0[2] + (s1[2] - s0[2]) * u]
            best = min(best, pointSegment(point, t0, t1))
        }
        return best
    }

    /// Whether the segments s and t come within `radius` (true), stay clear by more than 0.001 (false), or cannot be
    /// told apart (nil), by subdivision with 64 and then 4,096 steps.
    static func segmentsTouch(_ s0: GridPoint, _ s1: GridPoint, _ t0: GridPoint, _ t1: GridPoint,
                              radius: Int) -> Bool? {
        let a0: [Double] = doubles(s0), a1: [Double] = doubles(s1)
        let b0: [Double] = doubles(t0), b1: [Double] = doubles(t1)
        let r: Double = Double(radius)
        let la: Double = length(a0, a1), lb: Double = length(b0, b1)
        let midA: [Double] = [(a0[0] + a1[0]) / 2, (a0[1] + a1[1]) / 2, (a0[2] + a1[2]) / 2]
        let midB: [Double] = [(b0[0] + b1[0]) / 2, (b0[1] + b1[1]) / 2, (b0[2] + b1[2]) / 2]
        if length(midA, midB) - la / 2 - lb / 2 > r + 1 { return false }
        for steps in [64, 4_096] {
            let upperA: Double = subdivided(a0, a1, b0, b1, steps: steps)
            let upperB: Double = subdivided(b0, b1, a0, a1, steps: steps)
            let upper: Double = min(upperA, upperB)
            let lower: Double = max(upperA - la / Double(2 * steps), upperB - lb / Double(2 * steps))
            if upper < r { return true }
            if lower > r + 0.001 { return false }
        }
        return nil
    }

    /// The brute-force judgement of `settings` (in range) on `level`, independent of the field and of the shared
    /// course judgement. Records an issue for a case it cannot decide.
    static func bruteJudge(_ level: Level, settings: ArchipelagoSettings) -> ArchipelagoJudgement {
        var held: Int = 0
        var last: ArchipelagoJudgement? = nil
        for tick in 0..<7 {
            var points: [[GridPoint]] = []
            for b in 0..<level.bridges.count {
                points.append(expectedSamples(level, bridge: b, settings: settings, tick: tick))
            }
            var entries: [[Int?]] = []
            var ordered: [Bool] = []
            var reason: ArchipelagoReason? = nil
            for b in 0..<level.bridges.count {
                var row: [Int?] = []
                for order in 0..<6 {
                    for stone in level.stones where stone.bridge == b && stone.order == order {
                        var entry: Int? = nil
                        for j in 0..<(points[b].count - 1) where entry == nil {
                            let relation: Exact = exactPointSegment(stone.centre, points[b][j], points[b][j + 1],
                                                                    radius: stone.radius)
                            if relation == .tooClose { Issue.record("stone too close to call: \(level.id) \(b)") }
                            if relation == .inside { entry = j }
                        }
                        row.append(entry)
                    }
                }
                var good: Bool = true
                var missed: Int? = nil
                for order in 0..<row.count where missed == nil {
                    if row[order] == nil {
                        missed = order
                    } else if order > 0, let now = row[order], let before = row[order - 1], now <= before {
                        missed = order
                    }
                }
                if missed != nil { good = false }
                if let missed, reason == nil { reason = .missedStone(bridge: b, stone: missed) }
                entries.append(row)
                ordered.append(good)
            }
            var contact: ArchipelagoContact? = nil
            for b in 0..<level.bridges.count where contact == nil {
                for j in 0..<(points[b].count - 1) where contact == nil {
                    for v in 0..<level.volumes.count where contact == nil {
                        let volume: ArchipelagoVolume = level.volumes[v]
                        var touches: Bool? = nil
                        if volume.a == volume.b {
                            let relation: Exact = exactPointSegment(volume.a, points[b][j], points[b][j + 1],
                                                                    radius: volume.radius)
                            if relation != .tooClose { touches = relation != .outside }
                        } else {
                            touches = segmentsTouch(points[b][j], points[b][j + 1], volume.a, volume.b,
                                                    radius: volume.radius)
                        }
                        if touches == nil { Issue.record("volume too close to call: \(level.id) \(b) \(j) \(v)") }
                        if touches == true { contact = ArchipelagoContact(bridge: b, segment: j, volume: v) }
                    }
                }
            }
            let crossing: ArchipelagoCrossing? = bruteCrossing(level, points: points)
            if reason == nil, let contact { reason = .touchedVolume(bridge: contact.bridge, volume: contact.volume) }
            if reason == nil, let crossing { reason = .crossing(first: crossing.first, second: crossing.second) }
            let facts: ArchipelagoJudgement = ArchipelagoJudgement(
                heldTicks: held, failingTick: reason == nil ? nil : tick, entries: entries, inOrder: ordered,
                contact: contact, crossing: crossing, reason: reason)
            if reason != nil { return facts }
            held += 1
            last = facts
        }
        guard let facts = last else { preconditionFailure("seven ticks were judged") }
        return ArchipelagoJudgement(heldTicks: held, failingTick: nil, entries: facts.entries,
                                    inOrder: facts.inOrder, contact: facts.contact, crossing: facts.crossing,
                                    reason: nil)
    }

    /// The first close pair of bridges i < j by brute force; a segment within 2 of an island two bridges share is
    /// skipped.
    static func bruteCrossing(_ level: Level, points: [[GridPoint]]) -> ArchipelagoCrossing? {
        if level.clearance == 0 { return nil }
        for i in 0..<level.bridges.count {
            for j in (i + 1)..<level.bridges.count {
                let a: ArchipelagoBridge = level.bridges[i]
                let b: ArchipelagoBridge = level.bridges[j]
                var shared: Int = -1
                for island in [a.from, a.to] where island == b.from || island == b.to { shared = island }
                for sa in 0..<a.segments {
                    if shared >= 0 && ((a.from == shared && sa < 2) || (a.to == shared && sa >= a.segments - 2)) {
                        continue
                    }
                    for sb in 0..<b.segments {
                        if shared >= 0 && ((b.from == shared && sb < 2) || (b.to == shared && sb >= b.segments - 2)) {
                            continue
                        }
                        let touch: Bool? = segmentsTouch(points[i][sa], points[i][sa + 1], points[j][sb],
                                                         points[j][sb + 1], radius: level.clearance)
                        if touch == nil { Issue.record("bridges too close to call: \(level.id) \(i).\(sa) \(j).\(sb)") }
                        if touch == true {
                            return ArchipelagoCrossing(first: i, second: j, firstSegment: sa, secondSegment: sb)
                        }
                    }
                }
            }
        }
        return nil
    }

    /// Every setting of `level` (islands in order, mode index then phase step, the last fastest).
    static func everySetting(_ level: Level) -> [ArchipelagoSettings] {
        var result: [ArchipelagoSettings] = [ArchipelagoSettings(modes: [], steps: [])]
        for island in level.islands {
            var next: [ArchipelagoSettings] = []
            for partial in result {
                for mode in 0..<island.modes.count {
                    for step in 0..<island.steps {
                        next.append(ArchipelagoSettings(modes: partial.modes + [mode], steps: partial.steps + [step]))
                    }
                }
            }
            result = next
        }
        return result
    }

    // MARK: Samples

    @Test func spanSamplesMatchTheHandWorkedHeights() throws {
        let level: Level = try F.span()
        let expected: [(modes: [Int], steps: [Int], heights: [Int])] = [
            ([0, 0], [0, 0], [1_000, 1_383, 1_707, 1_924, 2_000, 1_924, 1_707, 1_383, 1_000]),
            ([0, 0], [1, 0], [1_000, 1_000, 1_000, 1_000, 1_000, 1_000, 1_000, 1_000, 1_000]),
            ([0, 0], [2, 0], [1_000, 617, 293, 76, 0, 76, 293, 617, 1_000]),
            ([0, 0], [3, 0], [1_000, 1_000, 1_000, 1_000, 1_000, 1_000, 1_000, 1_000, 1_000]),
            ([1, 0], [0, 0], [1_000, 1_707, 2_000, 1_707, 1_000, 293, 0, 293, 1_000]),
        ]
        for row in expected {
            for tick in [0, 6] {
                let points: [GridPoint] = Field.samples(level, bridge: 0, settings: F.settings(row.modes, row.steps),
                                                        tick: tick)
                #expect(points.count == 9)
                for k in 0..<points.count {
                    #expect(points[k] == F.point(1_000 * k, 0, row.heights[k]), "k \(k) of \(row.modes) \(row.steps)")
                }
            }
        }
    }

    @Test func samplesEqualTheRecomputation() throws {
        let levels: [Level] = [try F.span(), try F.drift(), try F.wide(), try F.maximal()]
        for level in levels {
            var settingsList: [ArchipelagoSettings] = [level.startSettings]
            var other: ArchipelagoSettings = level.startSettings
            for island in 0..<level.islands.count {
                other.modes[island] = (other.modes[island] + 1) % level.islands[island].modes.count
                other.steps[island] = (other.steps[island] + island + 1) % level.islands[island].steps
            }
            settingsList.append(other)
            for settings in settingsList {
                for tick in [0, 6] {
                    for b in 0..<level.bridges.count {
                        let shape: ArchipelagoBridge = level.bridges[b]
                        let points: [GridPoint] = Field.samples(level, bridge: b, settings: settings, tick: tick)
                        #expect(points.count == shape.segments + 1)
                        #expect(points.first == level.islands[shape.from].anchor, "sample 0 is the first anchor")
                        #expect(points.last == level.islands[shape.to].anchor, "sample M is the second anchor")
                        let expected: [GridPoint] = Self.expectedSamples(level, bridge: b, settings: settings,
                                                                         tick: tick)
                        #expect(points == expected, "\(level.id) bridge \(b) tick \(tick)")
                    }
                }
            }
        }
    }

    @Test func oscillatorAndReducedSettings() throws {
        let level: Level = try F.wide()
        let start: ArchipelagoSettings = level.startSettings
        let first: StandingMode = Field.oscillator(level, island: 0, settings: start)
        #expect(first.mode == 5 && first.amplitude == 1_200 && first.phase == 1_000 + 3 * 8_192)
        let second: StandingMode = Field.oscillator(level, island: 1, settings: start)
        #expect(second.mode == 2 && second.phase == (30_000 + 5 * 4_096) % 65_536)
        let fixed: StandingMode = Field.oscillator(level, island: 4, settings: start)
        #expect(fixed.mode == 8 && fixed.amplitude == 2 && fixed.phase == 65_535)
        let wrapped: ArchipelagoSettings = F.settings([-1, 2, 5, 15, -3], [11, -11, 7, -4, 2])
        #expect(Field.modeIndex(level, island: 0, settings: wrapped) == 2)
        #expect(Field.modeIndex(level, island: 1, settings: wrapped) == 0)
        #expect(Field.modeIndex(level, island: 3, settings: wrapped) == 7)
        #expect(Field.phaseStep(level, island: 0, settings: wrapped) == 3)
        #expect(Field.phaseStep(level, island: 1, settings: wrapped) == 5)
        #expect(Field.phaseStep(level, island: 3, settings: wrapped) == 0)
        #expect(Field.phaseStep(level, island: 4, settings: wrapped) == 0, "a fixed phase has one step")
        let short: ArchipelagoSettings = F.settings([0], [])
        #expect(Field.modeIndex(level, island: 3, settings: short) == 7, "a missing entry takes the start")
        #expect(Field.phaseStep(level, island: 1, settings: short) == 5)
        for b in 0..<level.bridges.count {
            #expect(Field.samples(level, bridge: b, settings: wrapped, tick: 3)
                    == Field.samples(level, bridge: b, settings: start, tick: 3), "reduced settings equal the start")
        }
    }

    @Test func aReversedBridgeGivesTheSameSamplesReversed() throws {
        let shared: Level = try F.shared()
        let flipped: Level = try F.shared(id: "ha-06-flipped", reversed: true)
        for settings in Self.everySetting(shared) {
            for tick in [0, 3] {
                let forward: [GridPoint] = Field.samples(shared, bridge: 1, settings: settings, tick: tick)
                let backward: [GridPoint] = Field.samples(flipped, bridge: 1, settings: settings, tick: tick)
                #expect(Array(backward.reversed()) == forward, "island modes are measured from their own end")
            }
        }
        let wide: Level = try F.wide()
        let mirrored: Level = try F.wide(reversed: true)
        let start: ArchipelagoSettings = wide.startSettings
        for tick in [0, 6] {
            for b in 0..<wide.bridges.count {
                let forward: [GridPoint] = Field.samples(wide, bridge: b, settings: start, tick: tick)
                let backward: [GridPoint] = Array(Field.samples(mirrored, bridge: b, settings: start, tick: tick)
                    .reversed())
                #expect(forward.count == backward.count)
                if wide.bridges[b].fixed.isEmpty {
                    #expect(forward == backward, "bridge \(b) without fixed modes reverses exactly")
                } else {
                    for k in 0..<forward.count {
                        #expect(forward[k].x == backward[k].x && forward[k].y == backward[k].y)
                        #expect(abs(forward[k].z - backward[k].z) <= 1,
                                "bridge \(b) sample \(k): mirrored fixed modes agree within the kernel's rounding")
                    }
                }
            }
        }
    }

    @Test func tuningOneIslandRetunesExactlyItsBridges() throws {
        let level: Level = try F.wide()
        let start: ArchipelagoSettings = level.startSettings
        var modeChanged: ArchipelagoSettings = start
        modeChanged.modes[3] = 0
        var phaseChanged: ArchipelagoSettings = start
        phaseChanged.steps[0] = 6
        let checks: [(settings: ArchipelagoSettings, island: Int)] = [(modeChanged, 3), (phaseChanged, 0)]
        for check in checks {
            let touching: [Int] = level.bridges(touching: check.island)
            #expect(touching.count == 2, "island \(check.island) has two bridges")
            for b in 0..<level.bridges.count {
                let before: [GridPoint] = Field.samples(level, bridge: b, settings: start, tick: 0)
                let after: [GridPoint] = Field.samples(level, bridge: b, settings: check.settings, tick: 0)
                if touching.contains(b) {
                    #expect(before != after, "bridge \(b) of island \(check.island) is retuned")
                } else {
                    #expect(before == after, "bridge \(b) does not touch island \(check.island)")
                }
            }
        }
    }

    // MARK: Judgements

    /// One judged configuration: a label, the level, the settings and the hand-worked judgement.
    struct Configuration {
        let label: String
        let level: Level
        let settings: ArchipelagoSettings
        let expected: ArchipelagoJudgement
    }

    /// A judgement from its parts (shorthand).
    static func judgement(_ held: Int, _ failing: Int?, _ entries: [[Int?]], _ inOrder: [Bool],
                          contact: ArchipelagoContact? = nil, crossing: ArchipelagoCrossing? = nil,
                          reason: ArchipelagoReason? = nil) -> ArchipelagoJudgement {
        ArchipelagoJudgement(heldTicks: held, failingTick: failing, entries: entries, inOrder: inOrder,
                             contact: contact, crossing: crossing, reason: reason)
    }

    /// The fixed configurations of SC-R03G0401-004 (see `ArchipelagoFixtures` for the worked geometry).
    static func configurations() throws -> [Configuration] {
        var list: [Configuration] = []
        let two: (start: [Int], flat: [Int]) = ([0, 0], [1, 0])
        list.append(Configuration(label: "a win", level: try F.span(), settings: F.settings(two.start, two.start),
                                  expected: judgement(7, nil, [[3]], [true])))
        list.append(Configuration(label: "a stone missed by one phase step", level: try F.span(),
                                  settings: F.settings(two.start, two.flat),
                                  expected: judgement(0, 0, [[nil]], [false],
                                                      reason: .missedStone(bridge: 0, stone: 0))))
        list.append(Configuration(label: "stones passed out of order", level: try F.order(),
                                  settings: F.settings(two.start, two.start),
                                  expected: judgement(0, 0, [[5, 1]], [false],
                                                      reason: .missedStone(bridge: 0, stone: 1))))
        list.append(Configuration(label: "two stones on one segment", level: try F.pair(),
                                  settings: F.settings(two.start, two.start),
                                  expected: judgement(0, 0, [[2, 2]], [false],
                                                      reason: .missedStone(bridge: 0, stone: 1))))
        list.append(Configuration(label: "a grazing (uncertain) volume contact", level: try F.graze(),
                                  settings: F.settings(two.start, two.start),
                                  expected: judgement(0, 0, [[3]], [true],
                                                      contact: ArchipelagoContact(bridge: 0, segment: 0, volume: 0),
                                                      reason: .touchedVolume(bridge: 0, volume: 0))))
        let four: [Int] = [0, 0, 0, 0]
        list.append(Configuration(label: "a crossing within the clearance", level: try F.cross(),
                                  settings: F.settings(four, [1, 0, 0, 0]),
                                  expected: judgement(0, 0, [[], []], [true, true],
                                                      crossing: ArchipelagoCrossing(first: 0, second: 1,
                                                                                    firstSegment: 3, secondSegment: 3),
                                                      reason: .crossing(first: 0, second: 1))))
        list.append(Configuration(label: "bridges clear of each other", level: try F.cross(),
                                  settings: F.settings(four, four),
                                  expected: judgement(7, nil, [[], []], [true, true])))
        let three: [Int] = [0, 0, 0]
        list.append(Configuration(label: "a shared-island exemption", level: try F.sharedBare(),
                                  settings: F.settings(three, three),
                                  expected: judgement(7, nil, [[], []], [true, true])))
        list.append(Configuration(label: "the same meeting without a shared island", level: try F.coincident(),
                                  settings: F.settings(four, four),
                                  expected: judgement(0, 0, [[], []], [true, true],
                                                      crossing: ArchipelagoCrossing(first: 0, second: 1,
                                                                                    firstSegment: 0, secondSegment: 0),
                                                      reason: .crossing(first: 0, second: 1))))
        list.append(Configuration(label: "a win at tick 0 that the drift breaks at tick 4", level: try F.drift(),
                                  settings: F.settings(two.start, two.start),
                                  expected: judgement(4, 4, [[nil]], [false],
                                                      reason: .missedStone(bridge: 0, stone: 0))))
        list.append(Configuration(label: "the shared island's win", level: try F.shared(),
                                  settings: F.settings(three, three),
                                  expected: judgement(7, nil, [[3], [3]], [true, true])))
        list.append(Configuration(label: "a mode change that retunes two bridges at once", level: try F.shared(),
                                  settings: F.settings([1, 0, 0], three),
                                  expected: judgement(0, 0, [[nil], [nil]], [false, false],
                                                      reason: .missedStone(bridge: 0, stone: 0))))
        return list
    }

    @Test func judgementsEqualTheHandWorkedFactsAndTheBruteForce() throws {
        let list: [Configuration] = try Self.configurations()
        #expect(list.count >= 8)
        for configuration in list {
            let judged: ArchipelagoJudgement = Field.judge(configuration.level, settings: configuration.settings)
            #expect(judged == configuration.expected, "\(configuration.label)")
            let brute: ArchipelagoJudgement = Self.bruteJudge(configuration.level, settings: configuration.settings)
            #expect(judged == brute, "\(configuration.label) against the brute force")
            #expect(judged.isSolved == (judged.reason == nil), "\(configuration.label) solved iff no reason")
            #expect(Field.judge(configuration.level, settings: configuration.settings) == judged, "repeatable")
        }
    }

    @Test func everySettingOfTheSmallLevelsEqualsTheBruteForce() throws {
        let levels: [(level: Level, solved: Int)] = [
            (try F.span(), 1), (try F.cross(), 2), (try F.shared(), 1), (try F.sharedBare(), 8),
            (try F.coincident(), 0),
        ]
        for entry in levels {
            var solved: Int = 0
            for settings in Self.everySetting(entry.level) {
                let judged: ArchipelagoJudgement = Field.judge(entry.level, settings: settings)
                #expect(judged == Self.bruteJudge(entry.level, settings: settings),
                        "\(entry.level.id) \(settings.modes) \(settings.steps)")
                if judged.isSolved { solved += 1 }
            }
            #expect(solved == entry.solved, "\(entry.level.id) solving settings")
        }
        let span: Level = try F.span()
        #expect(Field.judge(span, settings: F.settings([0, 0], [0, 0])).isSolved, "span's only solution")
        #expect(!Field.judge(span, settings: span.startSettings).isSolved, "span does not start solved")
    }

    @Test func theWideLevelEqualsTheBruteForce() throws {
        let level: Level = try F.wide()
        var other: ArchipelagoSettings = level.startSettings
        other.modes = [0, 1, 0, 2, 0]
        other.steps = [7, 0, 0, 3, 0]
        for settings in [level.startSettings, other] {
            #expect(Field.judge(level, settings: settings) == Self.bruteJudge(level, settings: settings))
        }
    }

    @Test func theDriftDecidesAndNoDriftHolds() throws {
        let still: Level = try F.drift(id: "ha-07-still", drift: 0)
        let settings: ArchipelagoSettings = F.settings([0, 0], [0, 0])
        let held: ArchipelagoJudgement = Field.judge(still, settings: settings)
        #expect(held.isSolved && held.failingTick == nil && held.entries == [[3]], "without drift the crest holds")
        let drifting: ArchipelagoJudgement = Field.judge(try F.drift(), settings: settings)
        #expect(drifting.heldTicks == 4 && drifting.failingTick == 4)
        #expect(!drifting.isSolved)
    }

    @Test func theReasonFollowsThePrecedence() throws {
        let stoneAndVolume: Level = try F.base(id: "ha-precedence", stones: [F.crestStone], volumes: [F.grazingSphere])
        let flat: ArchipelagoJudgement = Field.judge(stoneAndVolume, settings: F.settings([0, 0], [1, 0]))
        #expect(flat.reason == .missedStone(bridge: 0, stone: 0), "a missed stone comes before a contact")
        #expect(flat.contact == ArchipelagoContact(bridge: 0, segment: 0, volume: 0), "the contact is still reported")
        let crossAndVolume: Level = try Level(
            id: "ha-precedence-cross", islands: try F.cross().islands, bridges: try F.cross().bridges,
            volumes: [F.volume(F.point(1_000, 0, 1_000), F.point(1_000, 0, 1_000), radius: 50)], clearance: 300,
            budget: 10)
        let step1: ArchipelagoSettings = F.settings([0, 0, 0, 0], [1, 0, 0, 0])
        let meeting: ArchipelagoJudgement = Field.judge(crossAndVolume, settings: step1)
        #expect(meeting.reason == .touchedVolume(bridge: 0, volume: 0), "a contact comes before a crossing")
        #expect(meeting.crossing == ArchipelagoCrossing(first: 0, second: 1, firstSegment: 3, secondSegment: 3))
        #expect(meeting == Self.bruteJudge(crossAndVolume, settings: step1))
    }

    @Test func theMaximalLevelIsJudgedWithoutTrapping() throws {
        let level: Level = try F.maximal()
        let judged: ArchipelagoJudgement = Field.judge(level, settings: level.startSettings)
        #expect((0...7).contains(judged.heldTicks))
        #expect(judged.entries.count == 8 && judged.inOrder.count == 8)
        var counts: [Int] = []
        for row in judged.entries { counts.append(row.count) }
        #expect(counts == [6, 6, 6, 6, 0, 0, 0, 0])
        #expect(Field.judge(level, settings: level.startSettings) == judged, "repeatable")
    }

    // MARK: Hashes

    @Test func traceHashIsPinnedAndCoversEverySample() throws {
        let level: Level = try F.wide()
        let start: ArchipelagoSettings = level.startSettings
        var bytes: [UInt8] = []
        for tick in 0..<7 {
            for b in 0..<level.bridges.count {
                for point in Self.expectedSamples(level, bridge: b, settings: start, tick: tick) {
                    for value in [point.x, point.y, point.z] {
                        let bits: UInt64 = UInt64(bitPattern: Int64(value))
                        for index in 0..<8 { bytes.append(UInt8(truncatingIfNeeded: bits >> UInt64(index * 8))) }
                    }
                }
            }
        }
        let trace: String = Field.traceHash(level, settings: start)
        #expect(trace == StableHash.sha256Hex(bytes), "the trace hashes every recomputed sample")
        #expect(trace.count == 64)
        var other: ArchipelagoSettings = start
        other.steps[1] = 6
        #expect(Field.traceHash(level, settings: other) != trace, "a phase step changes the trace")
        if Self.pinnedWideTrace == "RECORD" {
            print("HarmonicArchipelagoFieldTests pin trace ha-08-wide: \(trace)")
            Issue.record("trace hash of ha-08-wide not pinned yet: \(trace)")
        } else {
            #expect(trace == Self.pinnedWideTrace, "pinned trace hash")
        }
    }

    /// The digest text of `level` written here from the field's judgements (the format of the field's header).
    static func digestText(_ level: Level) -> String {
        var text: String = ""
        for settings in everySetting(level) {
            let judged: ArchipelagoJudgement = Field.judge(level, settings: settings)
            var rows: [String] = []
            for row in judged.entries {
                var parts: [String] = []
                for entry in row {
                    if let entry { parts.append(String(entry)) } else { parts.append("-") }
                }
                rows.append(parts.joined(separator: ","))
            }
            var flags: [String] = []
            for flag in judged.inOrder { flags.append(flag ? "1" : "0") }
            var contact: String = "-"
            if let c = judged.contact { contact = "\(c.bridge).\(c.segment).\(c.volume)" }
            var crossing: String = "-"
            if let c = judged.crossing { crossing = "\(c.first).\(c.second).\(c.firstSegment).\(c.secondSegment)" }
            var reason: String = "-"
            switch judged.reason {
            case .missedStone(let b, let s)?: reason = "stone.\(b).\(s)"
            case .touchedVolume(let b, let v)?: reason = "volume.\(b).\(v)"
            case .crossing(let i, let j)?: reason = "crossing.\(i).\(j)"
            case nil: reason = "-"
            }
            var failing: String = "-"
            if let tick = judged.failingTick { failing = String(tick) }
            var modes: [String] = []
            for value in settings.modes { modes.append(String(value)) }
            var steps: [String] = []
            for value in settings.steps { steps.append(String(value)) }
            let parts: [String] = [modes.joined(separator: ","), steps.joined(separator: ","), String(judged.heldTicks),
                                   failing, rows.joined(separator: ";"), flags.joined(separator: ","), contact,
                                   crossing, reason]
            text += parts.joined(separator: "|") + "\n"
        }
        return text
    }

    @Test func judgementDigestIsPinnedAndCoversEverySetting() throws {
        let span: Level = try F.span()
        #expect(Field.settingsCount(span) == 8)
        let digest: String? = Field.judgementDigest(span)
        let text: String = Self.digestText(span)
        #expect(text.hasPrefix("0,0|0,0|7|-|3|1|-|-|-\n"), "the first setting solves")
        #expect(text.contains("\n0,0|1,0|0|0|-|0|-|-|stone.0.0\n"), "step 1 misses the stone")
        #expect(digest == StableHash.sha256Hex(Array(text.utf8)), "the digest hashes the canonical text")
        #expect(digest?.count == 64)
        #expect(Field.judgementDigest(span) == digest, "repeatable")
        #expect(Field.judgementDigest(try F.order()) != digest, "other stones change the digest")
        let cross: Level = try F.cross()
        #expect(Field.judgementDigest(cross) == StableHash.sha256Hex(Array(Self.digestText(cross).utf8)))
        let value: String = digest ?? "nil"
        if Self.pinnedSpanDigest == "RECORD" {
            print("HarmonicArchipelagoFieldTests pin digest ha-01-span: \(value)")
            Issue.record("judgement digest of ha-01-span not pinned yet: \(value)")
        } else {
            #expect(value == Self.pinnedSpanDigest, "pinned judgement digest")
        }
    }

    @Test func judgementDigestIsBoundedAt4096Settings() throws {
        #expect(Field.digestLimit == 4_096)
        let atLimit: Level = try F.digestEdge()
        #expect(Field.settingsCount(atLimit) == 4_096)
        #expect(Field.judgementDigest(atLimit)?.count == 64, "128 · 32 = 4,096 settings are enumerated")
        let over: Level = try F.digestEdge(over: true)
        #expect(Field.settingsCount(over) == nil)
        #expect(Field.judgementDigest(over) == nil, "6,144 settings have no digest")
        #expect(Field.judgementDigest(try F.wide()) == nil, "24,576 settings have no digest")
        #expect(Field.judgementDigest(try F.maximal()) == nil, "128⁸ settings have no digest (no overflow)")
    }
}
