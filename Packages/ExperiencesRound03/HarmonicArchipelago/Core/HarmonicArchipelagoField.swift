// HarmonicArchipelagoField — feature R03-G04-01 T-R03G0401-010 (FR-R03G0401-006, 007, 011; SC-R03G0401-004, 007;
// clarifications 1 … 6 and the second pass; research D1, D4, D5; contract
// specs/r03-g04-01-domain-rules-normalized-action-cont/contracts/harmonic-archipelago-core.md). The exact field of a
// level at an island setting: the walkway samples of every bridge, the stone passes, the volume contacts, the bridge
// clearance, the judgement over the membrane ticks 0 … 6, the sample-trace hash and the judgement digest. CPU integer
// truth on the shared `StandingMode`, `PolylineCourse`, `GridPoint` and `HarmonicKernel`; the renderer only portrays
// it.
//
// Island oscillator: the mode n = modes[i mod count] and the phase θ = (phase + s · 65,536 / steps) mod 65,536 for the
// setting's mode index i and phase step s (non-negative remainders; a missing entry takes the island's start), as a
// `StandingMode` of the island's amplitude. Sample k (0 … M) of a bridge from island P to island Q at membrane tick t:
// samples 0 and M are the anchors themselves; for 0 < k < M the base point is (P · (M − k) + Q · k) / M per axis,
// rounded half away from zero (`GridPoint.roundedQuotient`; written over the whole sum so that a bridge stored the
// other way round gives the same points), and z is raised by the Q30 sum of the from-island's mode terms and the fixed
// modes' terms at kernel tick `StandingMode.kernelTick(sample: k, segments: M)` plus the to-island's mode terms at
// kernel tick `kernelTick(sample: M − k, segments: M)`, each mode's terms being `terms(tick: t, drift: Ω)`, rounded
// once from Q30 to grid units half away from zero. Each island is therefore measured from its own end.
//
// Judgement at the membrane ticks t = 0 … 6, stopping at the first unsatisfied one: segment j of a bridge joins its
// samples j and j + 1. Per bridge, its stones in order as `CourseSphere`s give `PolylineCourse.entries` (first inside
// segment, uncertain never passes, strictly increasing); the volumes as `CourseCapsule`s give the first contact
// (`PolylineCourse.firstContact`, inside or uncertain), the first in bridge order being kept. For the pairs of bridges
// i < j in level order (skipped when the clearance is 0), `PolylineCourse.firstClose` at the clearance gives the first
// close segment pair; when the two bridges share an island, the 2 segments at that island's end of each are exempt.
// A tick is satisfied when every bridge is in order, nothing touches and no pair is close. The reason of an
// unsatisfied tick is the first bridge not in order (`missedStone(bridge, stone)`, the stone being the first order
// that is not passed or whose entry does not exceed the previous one), else the first contact
// (`touchedVolume(bridge, volume)`), else the first close pair (`crossing(first, second)`). The facts reported are
// those of the first unsatisfied tick, or of tick 6 when all hold.
//
// The trace hash is `StableHash.sha256Hex` of the little-endian Int64 x, y, z of every sample: ticks 0 … 6 outermost,
// then bridges in level order, then samples in index order. The judgement digest enumerates every setting in
// odometer order (islands in level order, for each its mode index then its phase step, the last digit fastest,
// indices from 0) and hashes the UTF-8 text of one LF-terminated line per setting:
// `<mode indices>|<phase steps>|<held ticks>|<failing tick or ->|<entries of bridge 0>;…|<in order per bridge>|`
// `<contact>|<crossing>|<reason>`, lists comma-separated decimal integers, a missing entry written "-", in-order flags
// 1 or 0, a contact `<bridge>.<segment>.<volume>`, a crossing `<first>.<second>.<segment of first>.<segment of
// second>`, a reason `stone.<bridge>.<stone>`, `volume.<bridge>.<volume>` or `crossing.<first>.<second>`, and "-" for
// none. It is defined only for levels of at most 4,096 settings.
// Cost of one tick at the limits: 8 · 33 samples of at most 8 kernel terms, 8 · 32 · (6 + 16) course verdicts and
// 28 · 32 · 32 clearance verdicts; no caches.
//
// Constraint evaluators — feature R03-G04-02 T-R03G0402-007 (FR-R03G0402-007; research D3; contract
// specs/r03-g04-02-deterministic-solver-proof-and-repl/contracts/harmonic-archipelago-solver.md). `bridgeHolds` and
// `clearanceHolds` decide one bridge constraint or one clearance constraint over the ticks 0 … 6. They run the
// judge's own per-tick code (`bridgeTick` for one bridge's segments, stone passes and first contact; `closePair` for
// one pair's first close segment pair with the shared-island exemption), so they cannot drift from it: a setting is
// solved exactly when every bridge constraint and every clearance constraint holds. The judge's evaluation order and
// first-found semantics, and so its output, the trace hash and the judgement digest, are unchanged.

import Foundation
import VisualCoreMath

/// The island settings: per island in level order, its mode index and its phase step.
///
/// This is the whole puzzle state (the move budget is not part of it). Ranges: `modes[i]` an index into island i's
/// `modes`, `steps[i]` 0 … its steps − 1 (fixed islands stay 0); the field reduces any integer modulo the list or ring
/// length, and a missing entry takes the island's start. Cost: O(islands).
public struct ArchipelagoSettings: Sendable, Hashable, Codable {
    /// The index of each island into its allowed modes, in level order.
    public var modes: [Int]
    /// The phase step of each island, in level order.
    public var steps: [Int]

    /// The settings `modes` and `steps`, unchecked. Cost: O(islands).
    public init(modes: [Int], steps: [Int]) {
        self.modes = modes
        self.steps = steps
    }
}

/// Why a setting does not solve: the one reason of the first unsatisfied tick.
///
/// Indices are 0-based: bridges and volumes in level order, a stone by its order on its bridge. Cost: O(1).
public enum ArchipelagoReason: Sendable, Hashable, Codable {
    /// The first bridge whose stones are not passed in order, and the first stone (by order) missed or out of order.
    case missedStone(bridge: Int, stone: Int)
    /// The first bridge touching a volume, and that volume.
    case touchedVolume(bridge: Int, volume: Int)
    /// The first pair of bridges (first < second) within the clearance.
    case crossing(first: Int, second: Int)
}

/// The first contact of a bridge with a storm volume: the bridge, its segment (joining samples `segment` and
/// `segment + 1`) and the volume, 0-based. Cost: O(1).
public struct ArchipelagoContact: Sendable, Hashable, Codable {
    /// The bridge index.
    public let bridge: Int
    /// The segment index, 0 … M − 1.
    public let segment: Int
    /// The volume index.
    public let volume: Int

    /// The contact of `bridge`'s `segment` with `volume`. Cost: O(1).
    public init(bridge: Int, segment: Int, volume: Int) {
        self.bridge = bridge
        self.segment = segment
        self.volume = volume
    }
}

/// The first pair of bridges within the clearance: the two bridges (first < second) and their closest-reported
/// segments, 0-based. Cost: O(1).
public struct ArchipelagoCrossing: Sendable, Hashable, Codable {
    /// The first bridge index.
    public let first: Int
    /// The second bridge index, above `first`.
    public let second: Int
    /// The segment of the first bridge.
    public let firstSegment: Int
    /// The segment of the second bridge.
    public let secondSegment: Int

    /// The crossing of `first`'s `firstSegment` with `second`'s `secondSegment`. Cost: O(1).
    public init(first: Int, second: Int, firstSegment: Int, secondSegment: Int) {
        self.first = first
        self.second = second
        self.firstSegment = firstSegment
        self.secondSegment = secondSegment
    }
}

/// The judgement of an island setting over the membrane ticks 0 … 6.
///
/// `entries`, `inOrder`, `contact` and `crossing` are the facts of the first unsatisfied tick (`failingTick`), or of
/// tick 6 when every tick holds. Deterministic; cost O(1) to read.
public struct ArchipelagoJudgement: Sendable, Equatable {
    /// Consecutive satisfied ticks from 0, 0 … 7.
    public let heldTicks: Int
    /// The first unsatisfied tick 0 … 6, or nil when solved.
    public let failingTick: Int?
    /// Per bridge, per stone order: the first segment whose verdict is inside, or nil when the stone is not passed.
    public let entries: [[Int?]]
    /// Per bridge: every stone passed with strictly increasing entry segments (true for a bridge without stones).
    public let inOrder: [Bool]
    /// The first volume contact in the order bridge, segment, volume (uncertain counts as touching), or nil.
    public let contact: ArchipelagoContact?
    /// The first pair of bridges within the clearance (pairs in level order, segments in order), or nil.
    public let crossing: ArchipelagoCrossing?
    /// The one reason of the failing tick, or nil when solved.
    public let reason: ArchipelagoReason?

    /// A judgement from its parts. Cost: O(1).
    public init(heldTicks: Int, failingTick: Int?, entries: [[Int?]], inOrder: [Bool], contact: ArchipelagoContact?,
                crossing: ArchipelagoCrossing?, reason: ArchipelagoReason?) {
        self.heldTicks = heldTicks
        self.failingTick = failingTick
        self.entries = entries
        self.inOrder = inOrder
        self.contact = contact
        self.crossing = crossing
        self.reason = reason
    }

    /// Whether the setting wins: `heldTicks` == ``HarmonicArchipelagoLevel/hold`` (7). Cost: O(1).
    public var isSolved: Bool { heldTicks == HarmonicArchipelagoLevel.hold }
}

/// Samples, course tests, the judgement, the trace hash and the digest of a level at an island setting.
public enum HarmonicArchipelagoField {
    /// Phase units in a full turn: 65,536.
    static let phaseUnits: Int = 65_536
    /// The Q30 unit, 2³⁰.
    static let q30: Int64 = 1 << 30
    /// The number of segments exempt from the clearance test at an island two bridges share: 2.
    public static let sharedExemption: Int = 2
    /// The largest number of settings ``judgementDigest(_:)`` enumerates: 4,096.
    public static let digestLimit: Int = 4_096

    /// The mode index of `island` at `settings`, reduced into 0 … modes.count − 1 (the start for a missing entry).
    ///
    /// Range: `island` an index of `level.islands`. Cost: O(1). Deterministic; never traps for any integer entry.
    public static func modeIndex(_ level: HarmonicArchipelagoLevel, island: Int, settings: ArchipelagoSettings) -> Int {
        let shape: ArchipelagoIsland = level.islands[island]
        let raw: Int = island < settings.modes.count ? settings.modes[island] : shape.startMode
        return reduced(raw, shape.modes.count)
    }

    /// The phase step of `island` at `settings`, reduced into 0 … steps − 1 (the start for a missing entry).
    ///
    /// Range: `island` an index of `level.islands`. Cost: O(1). Deterministic; never traps for any integer entry.
    public static func phaseStep(_ level: HarmonicArchipelagoLevel, island: Int, settings: ArchipelagoSettings) -> Int {
        let shape: ArchipelagoIsland = level.islands[island]
        let raw: Int = island < settings.steps.count ? settings.steps[island] : shape.startStep
        return reduced(raw, shape.steps)
    }

    /// The oscillator of `island` at `settings`: mode `modes[modeIndex]`, the island's amplitude and the phase
    /// (phase + step · 65,536 / steps) mod 65,536.
    ///
    /// Range: `island` an index of `level.islands` of a checked level. Exact integers. Cost: O(1).
    public static func oscillator(_ level: HarmonicArchipelagoLevel, island: Int,
                                  settings: ArchipelagoSettings) -> StandingMode {
        let shape: ArchipelagoIsland = level.islands[island]
        let mode: Int = shape.modes[modeIndex(level, island: island, settings: settings)]
        let step: Int = phaseStep(level, island: island, settings: settings)
        let phase: Int = (shape.phase + step * (phaseUnits / shape.steps)) % phaseUnits
        guard let result = StandingMode(mode: mode, amplitude: shape.amplitude, phase: phase) else {
            preconditionFailure("a checked island always has a standing mode")
        }
        return result
    }

    /// The M + 1 samples of `bridge` at `settings` and membrane tick `tick` (see the file header for the formula);
    /// samples 0 and M are the two anchors exactly.
    ///
    /// Range: `bridge` an index of `level.bridges`, `tick` ≥ 0 (phases are taken modulo 65,536). Coordinates stay
    /// within ±1,000,000. Exact and identical on every platform (integer CORDIC, half-away-from-zero rounding). Cost:
    /// O(M · terms) CORDIC evaluations (at most 33 · 8) and one array.
    public static func samples(_ level: HarmonicArchipelagoLevel, bridge: Int, settings: ArchipelagoSettings,
                               tick: Int) -> [GridPoint] {
        precondition(bridge >= 0 && bridge < level.bridges.count, "bridge \(bridge) out of range")
        precondition(tick >= 0, "tick \(tick) is negative")
        let shape: ArchipelagoBridge = level.bridges[bridge]
        let m: Int = shape.segments
        let p: GridPoint = level.islands[shape.from].anchor
        let q: GridPoint = level.islands[shape.to].anchor
        let t: Int = tick & (phaseUnits - 1)
        var near: [Harmonic] = oscillator(level, island: shape.from, settings: settings).terms(tick: t,
                                                                                               drift: level.drift)
        for mode in shape.fixed { near += mode.terms(tick: t, drift: level.drift) }
        let far: [Harmonic] = oscillator(level, island: shape.to, settings: settings).terms(tick: t,
                                                                                            drift: level.drift)
        var points: [GridPoint] = [p]
        points.reserveCapacity(m + 1)
        for k in 1..<m {
            let x: Int64 = GridPoint.roundedQuotient(Int64(p.x * (m - k) + q.x * k), Int64(m))
            let y: Int64 = GridPoint.roundedQuotient(Int64(p.y * (m - k) + q.y * k), Int64(m))
            let z: Int64 = GridPoint.roundedQuotient(Int64(p.z * (m - k) + q.z * k), Int64(m))
            let lift: Int64 = kernelSum(near, tick: StandingMode.kernelTick(sample: k, segments: m))
                + kernelSum(far, tick: StandingMode.kernelTick(sample: m - k, segments: m))
            points.append(GridPoint(x: Int(x), y: Int(y), z: Int(z + GridPoint.roundedQuotient(lift, q30))))
        }
        points.append(q)
        return points
    }

    /// Judges `settings` over the membrane ticks 0 … 6 (see the file header for the rules and the reason order).
    ///
    /// Deterministic; depends only on the level and the settings. Cost: at most 7 ticks of the stated per-tick work;
    /// stops at the first unsatisfied tick.
    public static func judge(_ level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings) -> ArchipelagoJudgement {
        var held: Int = 0
        var last: TickFacts? = nil
        for tick in 0..<HarmonicArchipelagoLevel.hold {
            let facts: TickFacts = judgeTick(level, settings: settings, tick: tick)
            last = facts
            if let reason = facts.reason {
                return ArchipelagoJudgement(heldTicks: held, failingTick: tick, entries: facts.entries,
                                            inOrder: facts.inOrder, contact: facts.contact, crossing: facts.crossing,
                                            reason: reason)
            }
            held += 1
        }
        guard let facts = last else { preconditionFailure("the hold is at least one tick") }
        return ArchipelagoJudgement(heldTicks: held, failingTick: nil, entries: facts.entries, inOrder: facts.inOrder,
                                    contact: facts.contact, crossing: facts.crossing, reason: nil)
    }

    /// Whether the bridge constraint of `bridge` holds at `settings`: at every membrane tick 0 … 6 the bridge enters
    /// all its stones in order (always true for a bridge without stones) and touches no volume (inside or uncertain
    /// counts as touching).
    ///
    /// The per-tick facts come from the judge's own code, so a judgement whose reason is `missedStone(bridge, _)` or
    /// `touchedVolume(bridge, _)` implies false here. Range: `bridge` an index of `level.bridges` (a precondition);
    /// the settings as ``judge(_:settings:)``. Deterministic; depends only on the level, the bridge and the settings.
    /// Cost: at most 7 ticks of one bridge (33 samples of at most 8 kernel terms, 32 · (6 + 16) course verdicts);
    /// stops at the first tick that fails.
    public static func bridgeHolds(_ level: HarmonicArchipelagoLevel, bridge: Int,
                                   settings: ArchipelagoSettings) -> Bool {
        precondition(bridge >= 0 && bridge < level.bridges.count, "bridge \(bridge) out of range")
        let capsules: [CourseCapsule] = volumeCapsules(level)
        for tick in 0..<HarmonicArchipelagoLevel.hold {
            let facts: BridgeTick = bridgeTick(level, bridge: bridge, settings: settings, tick: tick,
                                               capsules: capsules, wantsContact: true)
            if !facts.inOrder || facts.hit != nil { return false }
        }
        return true
    }

    /// Whether the clearance constraint of bridges `first` < `second` holds at `settings`: at every membrane tick
    /// 0 … 6 no segment pair of the two is within the clearance (inside or uncertain counts as close), the 2 segments
    /// at the end of each that lies on a shared island being exempt; always true at clearance 0.
    ///
    /// The per-tick test is the judge's own, so a judgement whose reason is `crossing(first, second)` implies false
    /// here. Range: 0 ≤ `first` < `second` < `level.bridges.count` (a precondition); the settings as
    /// ``judge(_:settings:)``. Deterministic; depends only on the level, the pair and the settings. Cost: at most 7
    /// ticks of two bridges' samples and 32 · 32 clearance verdicts; O(1) at clearance 0; stops at the first tick
    /// that fails.
    public static func clearanceHolds(_ level: HarmonicArchipelagoLevel, first: Int, second: Int,
                                      settings: ArchipelagoSettings) -> Bool {
        precondition(first >= 0 && first < second && second < level.bridges.count,
                     "bridge pair \(first), \(second) out of range")
        if level.clearance == 0 { return true }
        for tick in 0..<HarmonicArchipelagoLevel.hold {
            let a: [Segment3] = course(level, bridge: first, settings: settings, tick: tick)
            let b: [Segment3] = course(level, bridge: second, settings: settings, tick: tick)
            if closePair(level, first: first, second: second, a, b) != nil { return false }
        }
        return true
    }

    /// The lowercase hex SHA-256 of every sample's little-endian Int64 x, y, z: ticks 0 … 6, then bridges in level
    /// order, then samples in index order.
    ///
    /// Identical on every platform. Cost: 7 · O(bridges · M · terms) plus 24 bytes hashed per sample.
    public static func traceHash(_ level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings) -> String {
        var bytes: [UInt8] = []
        for tick in 0..<HarmonicArchipelagoLevel.hold {
            for bridge in 0..<level.bridges.count {
                for point in samples(level, bridge: bridge, settings: settings, tick: tick) {
                    appendLittleEndian(Int64(point.x), to: &bytes)
                    appendLittleEndian(Int64(point.y), to: &bytes)
                    appendLittleEndian(Int64(point.z), to: &bytes)
                }
            }
        }
        return StableHash.sha256Hex(bytes)
    }

    /// The number of settings of `level` (the product over islands of modes.count · steps), or nil above
    /// ``digestLimit`` (4,096).
    ///
    /// Cost: O(islands); never overflows (it stops above the limit). Deterministic.
    public static func settingsCount(_ level: HarmonicArchipelagoLevel) -> Int? {
        var total: Int = 1
        for island in level.islands {
            total *= island.modes.count * island.steps
            if total > digestLimit { return nil }
        }
        return total
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of the canonical text of the judgement of
    /// every setting of `level` in odometer order (see the file header); nil when the level has more than
    /// ``digestLimit`` (4,096) settings.
    ///
    /// Cost: O(settings · judgement), at most 4,096 judgements. Deterministic and identical on every platform.
    public static func judgementDigest(_ level: HarmonicArchipelagoLevel) -> String? {
        guard let total = settingsCount(level) else { return nil }
        let count: Int = level.islands.count
        var modes: [Int] = Array(repeating: 0, count: count)
        var steps: [Int] = Array(repeating: 0, count: count)
        var text: String = ""
        for _ in 0..<total {
            let settings: ArchipelagoSettings = ArchipelagoSettings(modes: modes, steps: steps)
            text += digestLine(settings: settings, judgement: judge(level, settings: settings))
            var island: Int = count - 1
            while island >= 0 {
                steps[island] += 1
                if steps[island] < level.islands[island].steps { break }
                steps[island] = 0
                modes[island] += 1
                if modes[island] < level.islands[island].modes.count { break }
                modes[island] = 0
                island -= 1
            }
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// One LF-terminated digest line of `settings` and its judgement (see the file header for the format).
    static func digestLine(settings: ArchipelagoSettings, judgement: ArchipelagoJudgement) -> String {
        var rows: [String] = []
        for row in judgement.entries {
            var parts: [String] = []
            for entry in row { parts.append(entry.map { String($0) } ?? "-") }
            rows.append(parts.joined(separator: ","))
        }
        var flags: [String] = []
        for flag in judgement.inOrder { flags.append(flag ? "1" : "0") }
        var contact: String = "-"
        if let c = judgement.contact { contact = "\(c.bridge).\(c.segment).\(c.volume)" }
        var crossing: String = "-"
        if let c = judgement.crossing { crossing = "\(c.first).\(c.second).\(c.firstSegment).\(c.secondSegment)" }
        let failing: String = judgement.failingTick.map { String($0) } ?? "-"
        let fields: [String] = [
            joined(settings.modes), joined(settings.steps), String(judgement.heldTicks), failing,
            rows.joined(separator: ";"), flags.joined(separator: ","), contact, crossing, reasonText(judgement.reason),
        ]
        return fields.joined(separator: "|") + "\n"
    }

    /// `values` in decimal, separated by commas. Cost: O(values.count).
    static func joined(_ values: [Int]) -> String {
        var parts: [String] = []
        parts.reserveCapacity(values.count)
        for value in values { parts.append(String(value)) }
        return parts.joined(separator: ",")
    }

    /// The digest text of a reason: `stone.b.s`, `volume.b.v`, `crossing.i.j`, or "-" for none.
    static func reasonText(_ reason: ArchipelagoReason?) -> String {
        switch reason {
        case .missedStone(let bridge, let stone)?: "stone.\(bridge).\(stone)"
        case .touchedVolume(let bridge, let volume)?: "volume.\(bridge).\(volume)"
        case .crossing(let first, let second)?: "crossing.\(first).\(second)"
        case nil: "-"
        }
    }

    // MARK: Internals

    /// The facts of one membrane tick.
    private struct TickFacts {
        let entries: [[Int?]]
        let inOrder: [Bool]
        let contact: ArchipelagoContact?
        let crossing: ArchipelagoCrossing?
        let reason: ArchipelagoReason?
    }

    /// The stones of `bridge` as spheres, by order (orders are 0 … count − 1 each once in a checked level).
    private static func spheres(_ level: HarmonicArchipelagoLevel, bridge: Int) -> [CourseSphere] {
        var stones: [ArchipelagoStone] = []
        for stone in level.stones where stone.bridge == bridge { stones.append(stone) }
        stones.sort { (a: ArchipelagoStone, b: ArchipelagoStone) -> Bool in a.order < b.order }
        var result: [CourseSphere] = []
        for stone in stones { result.append(CourseSphere(centre: stone.centre, radius: stone.radius)) }
        return result
    }

    /// The facts of one bridge at one membrane tick: its segments, its stone entries by order (empty without
    /// stones), whether they are in order, and its first volume contact (nil when not wanted or none).
    private struct BridgeTick {
        let segments: [Segment3]
        let entries: [Int?]
        let inOrder: Bool
        let hit: CourseContact?
    }

    /// The storm volumes of `level` as course capsules, in level order.
    private static func volumeCapsules(_ level: HarmonicArchipelagoLevel) -> [CourseCapsule] {
        var capsules: [CourseCapsule] = []
        for volume in level.volumes { capsules.append(CourseCapsule(a: volume.a, b: volume.b, radius: volume.radius)) }
        return capsules
    }

    /// The segments of `bridge` at `settings` and `tick` (segment j joins samples j and j + 1).
    private static func course(_ level: HarmonicArchipelagoLevel, bridge: Int, settings: ArchipelagoSettings,
                               tick: Int) -> [Segment3] {
        PolylineCourse.segments(samples(level, bridge: bridge, settings: settings, tick: tick))
    }

    /// The facts of `bridge` at one membrane tick, shared by the judge and ``bridgeHolds(_:bridge:settings:)``:
    /// `PolylineCourse.entries` over its stones in order and, when `wantsContact`, `PolylineCourse.firstContact` over
    /// `capsules` (nil without volumes).
    private static func bridgeTick(_ level: HarmonicArchipelagoLevel, bridge: Int, settings: ArchipelagoSettings,
                                   tick: Int, capsules: [CourseCapsule], wantsContact: Bool) -> BridgeTick {
        let segments: [Segment3] = course(level, bridge: bridge, settings: settings, tick: tick)
        let stones: [CourseSphere] = spheres(level, bridge: bridge)
        var row: [Int?] = []
        var good: Bool = true
        if !stones.isEmpty {
            let passes: (entries: [Int?], inOrder: Bool) = PolylineCourse.entries(stones, segments: segments)
            row = passes.entries
            good = passes.inOrder
        }
        var hit: CourseContact? = nil
        if wantsContact, !capsules.isEmpty { hit = PolylineCourse.firstContact(capsules, segments: segments) }
        return BridgeTick(segments: segments, entries: row, inOrder: good, hit: hit)
    }

    /// The stone passes, contact, close pair and reason at one membrane tick.
    private static func judgeTick(_ level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings,
                                  tick: Int) -> TickFacts {
        let capsules: [CourseCapsule] = volumeCapsules(level)
        var courses: [[Segment3]] = []
        var entries: [[Int?]] = []
        var ordered: [Bool] = []
        var contact: ArchipelagoContact? = nil
        var missed: ArchipelagoReason? = nil
        for bridge in 0..<level.bridges.count {
            let facts: BridgeTick = bridgeTick(level, bridge: bridge, settings: settings, tick: tick,
                                               capsules: capsules, wantsContact: contact == nil)
            courses.append(facts.segments)
            entries.append(facts.entries)
            ordered.append(facts.inOrder)
            if !facts.inOrder && missed == nil {
                missed = .missedStone(bridge: bridge, stone: firstMissed(facts.entries))
            }
            if contact == nil, let hit = facts.hit {
                contact = ArchipelagoContact(bridge: bridge, segment: hit.segment, volume: hit.capsule)
            }
        }
        let crossing: ArchipelagoCrossing? = firstCrossing(level, courses: courses)
        var reason: ArchipelagoReason? = missed
        if reason == nil, let contact { reason = .touchedVolume(bridge: contact.bridge, volume: contact.volume) }
        if reason == nil, let crossing { reason = .crossing(first: crossing.first, second: crossing.second) }
        return TickFacts(entries: entries, inOrder: ordered, contact: contact, crossing: crossing, reason: reason)
    }

    /// The first stone order that is not passed or whose entry does not exceed the previous entry (0 when none).
    private static func firstMissed(_ row: [Int?]) -> Int {
        var previous: Int = -1
        for order in 0..<row.count {
            guard let entry = row[order], entry > previous else { return order }
            previous = entry
        }
        return 0
    }

    /// The first pair of bridges i < j within the clearance, with the shared-island end segments exempt, or nil
    /// (always nil at clearance 0).
    private static func firstCrossing(_ level: HarmonicArchipelagoLevel,
                                      courses: [[Segment3]]) -> ArchipelagoCrossing? {
        if level.clearance == 0 { return nil }
        let count: Int = level.bridges.count
        for i in 0..<count {
            for j in (i + 1)..<count {
                if let pair = closePair(level, first: i, second: j, courses[i], courses[j]) {
                    return ArchipelagoCrossing(first: i, second: j, firstSegment: pair.first,
                                               secondSegment: pair.second)
                }
            }
        }
        return nil
    }

    /// The first close segment pair of bridges `first` and `second` (their segments `a` and `b`) at the clearance,
    /// with the shared-island end segments exempt, or nil (nil at clearance 0); shared by the judge and
    /// ``clearanceHolds(_:first:second:settings:)``.
    private static func closePair(_ level: HarmonicArchipelagoLevel, first: Int, second: Int, _ a: [Segment3],
                                  _ b: [Segment3]) -> CourseClosePair? {
        let exempt: (a: (start: Int, end: Int), b: (start: Int, end: Int)) = exemption(level.bridges[first],
                                                                                        level.bridges[second])
        return PolylineCourse.firstClose(a, b, clearance: level.clearance, exemptA: exempt.a, exemptB: exempt.b)
    }

    /// The exempt start and end segment counts of two bridges: 2 at the end of each that lies on a shared island.
    private static func exemption(_ a: ArchipelagoBridge, _ b: ArchipelagoBridge)
        -> (a: (start: Int, end: Int), b: (start: Int, end: Int)) {
        var shared: Int = -1
        if a.from == b.from || a.from == b.to { shared = a.from }
        if a.to == b.from || a.to == b.to { shared = a.to }
        if shared < 0 { return ((0, 0), (0, 0)) }
        let n: Int = sharedExemption
        return ((a.from == shared ? n : 0, a.to == shared ? n : 0), (b.from == shared ? n : 0, b.to == shared ? n : 0))
    }

    /// `value` modulo `count` with a non-negative remainder.
    private static func reduced(_ value: Int, _ count: Int) -> Int {
        ((value % count) + count) % count
    }

    /// `HarmonicKernel.sum` of checked standing-mode terms at a kernel tick (0 … 32,768), which cannot throw.
    private static func kernelSum(_ harmonics: [Harmonic], tick: Int64) -> Int64 {
        do {
            return try HarmonicKernel.sum(harmonics, tick: tick)
        } catch {
            preconditionFailure("checked standing-mode terms never fail: \(error)")
        }
    }

    /// Appends the 8 little-endian bytes of `value`.
    private static func appendLittleEndian(_ value: Int64, to bytes: inout [UInt8]) {
        let bits: UInt64 = UInt64(bitPattern: value)
        for index in 0..<8 {
            bytes.append(UInt8(truncatingIfNeeded: bits >> UInt64(index * 8)))
        }
    }
}
