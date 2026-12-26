// PhaseGardenSceneFixtures — feature R03-G21-04 T-R03G2104-016 (agent C) (FR-R03G2104-001 … 010; SC-R03G2104-001 …
// 005; tasks.md §Fixtures; contracts/scene.md §4, §8). Shared by the scene suite and the probe suite:
// - `BloomSceneFixtures`: the ten literal levels of R03-G21-01 with their pinned fingerprints, fx-small's synced loop
//   `020202` and the three edits that reach it;
// - `BloomSceneModel`: the scene written again from the spec, without the compiler: part keys, records (research D3),
//   vertex and triangle counts from the shared builders' formulas (research D2) and the shapes themselves, rebuilt
//   from the shared builders with this file's own constants and spoke expression;
// - the row structs, and the shared statics of `BloomSceneFixtures` (each computed once per process, in parallel,
//   every result stored at its index; no mesh is kept):
//   `loaded` the bundled curriculum, `witnesses` the 411 witness loops, `sweep` the 800 focus scenes (row index
//   entry · 8 + which · 4 + tier; which 0 start, 1 target), `tickSweep` the 1,696 scenes of every tick at tier 3,
//   `stepRows` the 311 witness edits at tier 3, `cacheWalk` one `BloomSceneCache` per level over its witness loops at
//   tier 0.
//
// The rules come from `PhaseGardenRun` (the committed core); the scene compiler is never asked for an expected value.
// Explicit types, plain loops, no random draw, no clock.
import Dispatch
import Foundation
import PhaseGardenCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import PhaseGardenScene

// MARK: - Fixtures

/// The ten fixed levels of R03-G21-01 (`PhaseGardenTestFixtures.swift`), rebuilt here because a test target cannot
/// import another; `fixturesAreR03G2101s` compares their fingerprints.
///
/// Every member is deterministic; cost O(flowers + links + loop) per level plus the level's own checks (one run).
enum BloomSceneFixtures {
    typealias Level = PhaseGardenLevel

    /// The ten pinned fingerprints, in the order of ``all()`` (PhaseGardenLevelTests.swift:33 … :42).
    static let fingerprints: [String] = [
        "eebeca603bbc129051680eac48c1676fe6ed8c3979c4dbd1b1dc5928b6fe57f2",
        "1bfb8e4ffea071ccd22b66d41e36d32736ce95aef53c27f3bfd4d2416c50b6f7",
        "6e1a571e20b5fca7c2818ba90b959b0f7113f262214884f7c9d25094eccb5f97",
        "7f573225e141cdc2b7739a4f21d2f1d6739c3d419d61379d6bd85847a718d001",
        "67dba48fbe74a63e350b9331752ad85fc059867f3b7bec7250c37be337841bcf",
        "d13df2b5bcf0ee26f3a569959bad4dc45c472a3280cfa9771a5789ad0a88b284",
        "3c8dae8f433ec6e8abdcf4171ebe1592a3e1d75d044fac1c37fb9488ac61b46d",
        "4d26fd02a9b4046773ce1f8dac1a31d1424af097e675268c2815f01782e27528",
        "6f6ae05f656a0433e286defb2282ea1a7b9ee9fe0cc7efd5029a1eadccba46c5",
        "008f7edf6618079d886ce028a3c9553e8042c0842613e9a1830b7de6b6133289",
    ]

    /// fx-small's nearest synced loop, `020202` (synced:8).
    static let fxSmallSolution: GustLoop = GustLoop(values: [0, 2, 0, 2, 0, 2])

    /// The three edits from fx-small's start `010101` to ``fxSmallSolution``, in slot order.
    static let fxEdits: [GustEdit] = [GustEdit(slot: 1, value: 2), GustEdit(slot: 3, value: 2),
                                      GustEdit(slot: 5, value: 2)]

    /// r03-g21-fx-small: 3 flowers, loop 6, horizon 24; start `010101` wilted:8:2.
    static func fxSmall() throws(PhaseGardenError) -> Level {
        try Level(id: "r03-g21-fx-small", periods: [8, 12, 9], phases: [0, 0, 1], stamina: [1, 1, 0],
                  linkFrom: [1], linkTo: [2], linkNudge: [1], loop: 6, gusts: [0, 1, 0, 1, 0, 1], locked: [],
                  hold: 4, horizon: 24, budget: 6)
    }

    /// r03-g21-cx-cascade: 2 flowers, loop 2, horizon 6; start `00` wilted:3:0.
    static func cxCascade() throws(PhaseGardenError) -> Level {
        try Level(id: "r03-g21-cx-cascade", periods: [6, 5], phases: [3, 4], stamina: [0, 1], linkFrom: [0],
                  linkTo: [1], linkNudge: [1], loop: 2, gusts: [0, 0], locked: [], hold: 1, horizon: 6, budget: 3)
    }

    /// r03-g21-cx-wilt: 2 flowers, loop 2, horizon 8, certified impossible; start `00` physically wilted:1:1.
    static func cxWilt() throws(PhaseGardenError) -> Level {
        try Level(id: "r03-g21-cx-wilt", periods: [3, 3], phases: [0, 2], stamina: [1, 0], linkFrom: [0],
                  linkTo: [1], linkNudge: [1], loop: 2, gusts: [0, 0], locked: [], hold: 2, horizon: 8, budget: 3,
                  certifiedImpossible: true)
    }

    /// r03-g21-cx-late: 2 flowers, loop 2, horizon 6, certified impossible; start `00` physically unsynced.
    static func cxLate() throws(PhaseGardenError) -> Level {
        try Level(id: "r03-g21-cx-late", periods: [6, 4], phases: [0, 2], stamina: [1, 1], linkFrom: [0],
                  linkTo: [1], linkNudge: [1], loop: 2, gusts: [0, 0], locked: [], hold: 3, horizon: 6, budget: 3,
                  certifiedImpossible: true)
    }

    /// r03-g21-pair: 2 flowers, loop 3, horizon 30; start `201` wilted:4:0.
    static func pair() throws(PhaseGardenError) -> Level {
        try Level(id: "r03-g21-pair", periods: [5, 9], phases: [0, 0], stamina: [0, 2], linkFrom: [1], linkTo: [0],
                  linkNudge: [2], loop: 3, gusts: [2, 0, 1], locked: [], hold: 2, horizon: 30, budget: 4)
    }

    /// r03-g21-trio: 3 flowers, loop 4, horizon 40; start `1320` wilted:5:1.
    static func trio() throws(PhaseGardenError) -> Level {
        try Level(id: "r03-g21-trio", periods: [12, 11, 11], phases: [10, 3, 5], stamina: [2, 0, 2],
                  linkFrom: [0, 2], linkTo: [1, 0], linkNudge: [2, 3], loop: 4, gusts: [1, 3, 2, 0], locked: [],
                  hold: 3, horizon: 40, budget: 6)
    }

    /// r03-g21-quad: 4 flowers, loop 4, horizon 48; start `1103` wilted:5:2.
    static func quad() throws(PhaseGardenError) -> Level {
        try Level(id: "r03-g21-quad", periods: [12, 7, 9, 6], phases: [4, 2, 1, 4], stamina: [1, 2, 0, 1],
                  linkFrom: [0, 0], linkTo: [1, 2], linkNudge: [1, 2], loop: 4, gusts: [1, 1, 0, 3], locked: [],
                  hold: 2, horizon: 48, budget: 8)
    }

    /// r03-g21-locked: 3 flowers, loop 5, slots 1 and 3 locked, horizon 40; start `22102` wilted:1:1.
    static func locked() throws(PhaseGardenError) -> Level {
        try Level(id: "r03-g21-locked", periods: [7, 8, 5], phases: [5, 6, 3], stamina: [0, 0, 0],
                  linkFrom: [0, 2], linkTo: [2, 0], linkNudge: [3, 3], loop: 5, gusts: [2, 2, 1, 0, 2],
                  locked: [1, 3], hold: 2, horizon: 40, budget: 6)
    }

    /// r03-g21-wide: 4 flowers, 4 links, loop 8, stamina 6, horizon 120; start `00000000` wilted:43:3.
    static func wide() throws(PhaseGardenError) -> Level {
        try Level(id: "r03-g21-wide", periods: [12, 11, 10, 9], phases: [0, 3, 6, 8], stamina: [6, 6, 6, 6],
                  linkFrom: [0, 1, 2, 3], linkTo: [1, 2, 3, 0], linkNudge: [1, 2, 3, 1], loop: 8,
                  gusts: [0, 0, 0, 0, 0, 0, 0, 0], locked: [], hold: 6, horizon: 120, budget: 40)
    }

    /// r03-g21-tight: 2 flowers, loop 3, horizon 9; start `102` wilted:8:1.
    static func tight() throws(PhaseGardenError) -> Level {
        try Level(id: "r03-g21-tight", periods: [7, 6], phases: [0, 2], stamina: [1, 1], linkFrom: [1], linkTo: [0],
                  linkNudge: [1], loop: 3, gusts: [1, 0, 2], locked: [], hold: 4, horizon: 9, budget: 1)
    }

    /// The ten levels, in the order of ``fingerprints``.
    static func all() throws(PhaseGardenError) -> [Level] {
        [try fxSmall(), try cxCascade(), try cxWilt(), try cxLate(), try pair(), try trio(), try quad(), try locked(),
         try wide(), try tight()]
    }
}

// MARK: - Rows

/// Vertices and triangles of a shape or a part.
struct BloomCount: Sendable, Equatable {
    /// Vertices.
    let v: Int
    /// Triangles.
    let t: Int

    /// The componentwise sum.
    static func + (a: BloomCount, b: BloomCount) -> BloomCount {
        BloomCount(v: a.v + b.v, t: a.t + b.t)
    }

    /// `k` copies.
    static func * (k: Int, a: BloomCount) -> BloomCount {
        BloomCount(v: k * a.v, t: k * a.t)
    }
}

/// What the tests know of a loop without the compiler, read once from the committed core.
struct BloomSceneTruth: Sendable {
    /// `PhaseGardenRun.ticks`: ticks 0 … H.
    let ticks: [BloomTick]
    /// `PhaseGardenRun.physicalJudge`.
    let physical: BloomJudgement
    /// `PhaseGardenRun.judge(…).canonicalText`.
    let judgement: String
    /// `PhaseGardenRun.readoutHash`.
    let readout: String
    /// The sync tick, else the wilt tick, else the horizon.
    let focus: Int
}

/// One compiled scene without its meshes.
struct BloomSweepRow: Sendable {
    /// The level id.
    let id: String
    /// "start", "target" or a test's own label.
    let label: String
    /// The loop's line.
    let line: String
    /// The shown tick.
    let tick: Int
    /// The requested tier.
    let tier: Int
    /// The compile error, or nil. Every later member is empty or 0 (`detailRow` −1) when it is set.
    var failure: String?
    /// The detail row used.
    var detailRow: Int = -1
    /// The part kinds in order.
    var kinds: [BloomPartKind] = []
    /// The part indices in order.
    var indices: [Int] = []
    /// The vertices of every part.
    var vertices: [Int] = []
    /// The triangles of every part.
    var triangles: [Int] = []
    /// The records of every part.
    var records: [String] = []
    /// Per part the first problem of the closed validation, or nil.
    var closure: [String?] = []
    /// The snapshot's records text.
    var recordsText: String = ""
    /// The snapshot's records digest.
    var recordsDigest: String = ""
    /// The snapshot's judgement text.
    var judgement: String = ""
    /// The snapshot's verdict record, or nil.
    var verdict: String?
    /// The snapshot's vertex count.
    var vertexCount: Int = 0
    /// The snapshot's draw calls.
    var drawCalls: Int = 0
    /// The least y over every part.
    var lowestY: Double = 0
    /// The greatest y over every part.
    var highestY: Double = 0
    /// The bounding sphere's radius.
    var boundsRadius: Double = 0
    /// The greatest `Mesh.byteSize` of a loop, flower or trail part (the cached kinds).
    var largestCachedBytes: Int = 0
    /// Every difference from ``BloomSceneModel``, "<category>: <text>" with a part kind's raw value, "keys",
    /// "counts", "records" or "bounds" as category; empty when the scene is as the spec says.
    var mismatches: [String] = []

    /// The sum of the part triangles.
    var triangleCount: Int { triangles.reduce(0, +) }
}

/// One witness edit: both loops compiled at tier 3 at the focus tick of the edited loop.
struct BloomStepRow: Sendable {
    /// The level id.
    let id: String
    /// The edit, 1 … moves.
    let step: Int
    /// The parts "<kind> <index>" present in one scene only or with a different mesh or records, in scene order.
    let changed: [String]
    /// The parts whose meshes differ although their records are equal (never expected).
    let unexplained: [String]
    /// A compile error, or nil.
    let failure: String?

    /// How many trails changed.
    var trails: Int {
        var count: Int = 0
        for name in changed where name.hasPrefix("trail ") { count += 1 }
        return count
    }

    /// Whether a part of `kind` changed.
    func changes(_ kind: BloomPartKind) -> Bool {
        for name in changed where name.hasPrefix(kind.rawValue + " ") { return true }
        return false
    }
}

/// One level's cache walk: one `BloomSceneCache` over its witness loops at their focus ticks, tier 0.
struct BloomCacheWalk: Sendable {
    /// The level id.
    let id: String
    /// `partBuilds` after the walk.
    let keys: Int
    /// The distinct loop, flower and trail records of the walk, from ``BloomSceneModel``.
    let modelKeys: Int
    /// The trail records among them.
    let trailKeys: Int
    /// The greatest `Mesh.byteSize` of a cached part.
    let largestPartBytes: Int
    /// The compile errors.
    let errors: [String]
}

/// The counterexample counts over the 411 witness loops (spec §Counterexamples), from `PhaseGardenRun.ticks`.
struct BloomCounterexampleCounts: Sendable {
    /// Blooms whose own growth stays below the period.
    var cascadeBlooms: Int = 0
    /// Targets with such a bloom at the sync tick.
    var targetsNeedingCascade: Int = 0
    /// Ticks on which at least two but not all flowers bloom.
    var partialTicks: Int = 0
    /// The `unsynced` loops with a common bloom, "<id>:<loop>", in catalog order.
    var lateLoops: [String] = []
}

/// Values written by index from worker threads under a lock.
final class BloomIndexBox<Value: Sendable>: @unchecked Sendable {
    private let lock: NSLock = NSLock()
    private var slots: [Value?]

    /// `count` empty slots.
    init(count: Int) {
        slots = [Value?](repeating: nil, count: count)
    }

    /// Stores `value` at `index`.
    func set(_ index: Int, _ value: Value) {
        lock.lock()
        slots[index] = value
        lock.unlock()
    }

    /// The stored values in index order.
    func all() -> [Value] {
        lock.lock()
        defer { lock.unlock() }
        var values: [Value] = []
        for slot in slots {
            if let slot { values.append(slot) }
        }
        return values
    }
}

// MARK: - The model

/// The scene written again from the spec (clarifications 1 … 5; research D1 … D4).
enum BloomSceneModel {
    typealias Level = PhaseGardenLevel

    /// One detail row written again (research D6).
    struct Detail: Sendable {
        /// Bevel segments of a lock cube.
        let bevel: Int
        /// Sphere segments of nudge beads, slot marks and the pointer.
        let sphere: Int
        /// Capsule segments of stems and arcs.
        let capsule: Int
        /// Segments of the corollas and the tick, sync and hold rings.
        let ring: Int
        /// Arc steps per sector.
        let arc: Int
        /// Sphere segments of the trail beads.
        let bead: Int
    }

    /// Detail rows 0 … 3.
    static let details: [Detail] = [
        Detail(bevel: 3, sphere: 6, capsule: 3, ring: 24, arc: 6, bead: 3),
        Detail(bevel: 2, sphere: 5, capsule: 3, ring: 24, arc: 4, bead: 3),
        Detail(bevel: 2, sphere: 4, capsule: 2, ring: 12, arc: 3, bead: 2),
        Detail(bevel: 1, sphere: 3, capsule: 2, ring: 12, arc: 2, bead: 2),
    ]

    // Layout (research D1).
    static let headRadius: Double = 1.60
    static let trailStart: Double = 2.40
    static let tickPitch: Double = 0.40
    static let beadBase: Double = 0.24
    static let phaseRise: Double = 0.06
    static let bedMargin: Double = 0.60
    static let bedTop: Double = 0.10
    static let bedSegments: Int = 48
    // The dial (research D2).
    static let dialInner: Double = 0.30
    static let dialOuter: Double = 0.70
    static let gustHeight: Double = 0.18
    static let calmHeight: Double = 0.06
    static let share: Double = 0.8
    static let badgeReach: Double = 0.50
    static let badgeRadius: Double = 0.10
    static let badgeDepth: Double = 0.03
    static let badgeY: Double = 0.30
    static let markReach: Double = 0.85
    static let markY: Double = 0.16
    static let markRadius: Double = 0.06
    static let lockEdge: Double = 0.12
    static let lockBevel: Double = 0.02
    // Pollen.
    static let arcBase: Double = 1.40
    static let arcStep: Double = 0.12
    static let arcRadius: Double = 0.025
    static let nudgeRadius: Double = 0.05
    static let nudgeFractions: [Double] = [0.62, 0.72, 0.82]
    // Flowers.
    static let stemRadius: Double = 0.04
    static let headY: Double = 0.86
    static let petalInner: Double = 0.10
    static let petalOuter: Double = 0.42
    static let petalRaised: Double = 0.12
    static let petalFlat: Double = 0.04
    static let tagRadius: Double = 0.08
    static let tagDepth: Double = 0.03
    static let tagY: Double = 1.10
    static let corollaInner: Double = 0.46
    static let corollaOuter: Double = 0.52
    static let corollaTop: Double = 0.92
    static let pipInner: Double = 0.12
    static let pipOuter: Double = 0.24
    static let pipSpent: Double = 0.10
    static let pipLeft: Double = 0.04
    // Trails, cursor and verdict.
    static let beadRadius: Double = 0.08
    static let bloomRadius: Double = 0.16
    static let bloomDepth: Double = 0.05
    static let loneEdge: Double = 0.16
    static let ringBottom: Double = 0.10
    static let cursorHalf: Double = 0.03
    static let cursorTop: Double = 0.19
    static let pointerReach: Double = 1.00
    static let pointerY: Double = 0.16
    static let pointerRadius: Double = 0.05
    static let syncHalf: Double = 0.20
    static let holdHalf: Double = 0.05
    static let verdictTop: Double = 0.16
    static let frameInner: Double = 0.20
    static let frameOuter: Double = 0.26
    static let frameHalfHeight: Double = 0.04

    // MARK: Layout

    /// The point at `radius` on spoke `k` of `n` about the garden centre: angle 2π k ÷ n from −z, clockwise from
    /// above. Written here again, not through `SpokeLayout`.
    static func spoke(_ k: Int, of n: Int, radius: Double, y: Double) -> Vec3 {
        let angle: Double = Double.pi * 2 * Double(k) / Double(n)
        return Vec3(radius * sin(angle), y, -(radius * cos(angle)))
    }

    /// ρ_t.
    static func tickRadius(_ tick: Int) -> Double { trailStart + tickPitch * Double(tick) }

    /// The bead of flower `k` at tick `tick`.
    static func beadCentre(_ level: Level, _ k: Int, tick: Int, phase: Int) -> Vec3 {
        spoke(k, of: level.flowerCount, radius: tickRadius(tick), y: beadBase + phaseRise * Double(phase))
    }

    /// The bed's radius.
    static func bedRadius(_ level: Level) -> Double { tickRadius(level.horizon) + bedMargin }

    /// The highest point of a level's scenes: the glyph tags, or the top arc's nudge beads.
    static func highestY(_ level: Level) -> Double {
        let tag: Double = tagY + tagDepth / 2
        if level.linkCount == 0 { return tag }
        return max(tag, arcBase + arcStep * Double(level.linkCount - 1) + nudgeRadius)
    }

    /// The gaps of `PROBE gaps`, in its order, from the shapes' sizes (research D2). The sizes are proven on the
    /// compiled meshes by the shape tests; `boundsAndGaps` measures the gaps there as well.
    static let gaps: [(name: String, value: Double)] = [
        ("bead", tickPitch - 2 * bloomRadius),
        ("badge", (badgeY - badgeDepth / 2) - (bedTop + gustHeight)),
        ("mark", markReach - lockEdge / 2 * 2.squareRoot() - dialOuter),
        ("arc", arcStep - 2 * nudgeRadius),
        ("tag", (tagY - tagDepth / 2) - (headY + petalRaised)),
        ("corolla", corollaInner - petalOuter),
        ("pips", pipInner - stemRadius),
        ("stem", petalInner - stemRadius),
    ]

    // MARK: Truth and records

    /// Reads the committed core once for a board.
    static func truth(_ level: Level, _ gusts: GustLoop) -> BloomSceneTruth {
        let physical: BloomJudgement = PhaseGardenRun.physicalJudge(level, gusts)
        let focus: Int
        switch physical {
        case .synced(let tick): focus = tick
        case .wilted(let tick, _): focus = tick
        case .unsynced, .impossible: focus = level.horizon
        }
        return BloomSceneTruth(ticks: PhaseGardenRun.ticks(level, gusts), physical: physical,
                               judgement: PhaseGardenRun.judge(level, gusts).canonicalText,
                               readout: PhaseGardenRun.readoutHash(level, gusts), focus: focus)
    }

    /// "" when flower `k` did not bloom into `tick`, "c" when every flower did, "l" when some flower did not.
    static func bloomCode(_ tick: BloomTick, _ k: Int, of n: Int) -> String {
        guard tick.bloomed.contains(k) else { return "" }
        return tick.bloomed.count == n ? "c" : "l"
    }

    /// The values joined by ",".
    static func joined(_ values: [Int]) -> String {
        var texts: [String] = []
        for value in values { texts.append("\(value)") }
        return texts.joined(separator: ",")
    }

    /// The verdict record, or nil for a run that neither syncs nor wilts.
    static func verdict(_ level: Level, _ truth: BloomSceneTruth) -> String? {
        switch truth.physical {
        case .synced(let tick): return "synced:\(tick)+\(level.hold)"
        case .wilted(let tick, let flower): return "wilted:\(tick):\(flower)"
        case .unsynced, .impossible: return nil
        }
    }

    /// The parts in scene order.
    static func keys(_ level: Level, _ truth: BloomSceneTruth) -> [BloomPartKey] {
        var keys: [BloomPartKey] = [BloomPartKey(kind: .ground, index: 0), BloomPartKey(kind: .loop, index: 0)]
        if level.linkCount > 0 { keys.append(BloomPartKey(kind: .pollen, index: 0)) }
        for k in 0..<level.flowerCount { keys.append(BloomPartKey(kind: .flower, index: k)) }
        for k in 0..<level.flowerCount { keys.append(BloomPartKey(kind: .trail, index: k)) }
        keys.append(BloomPartKey(kind: .cursor, index: 0))
        if verdict(level, truth) != nil { keys.append(BloomPartKey(kind: .verdict, index: 0)) }
        return keys
    }

    /// The records of one part at `tick` (research D3). `gusts` is a board, so its line is the normalized line.
    static func records(_ level: Level, _ gusts: GustLoop, _ key: BloomPartKey, tick: Int,
                        _ truth: BloomSceneTruth) -> String {
        let n: Int = level.flowerCount
        let k: Int = key.index
        switch key.kind {
        case .ground:
            return "\(n),\(level.loop),\(level.horizon)"
        case .loop:
            return gusts.line + "|" + (level.locked.isEmpty ? "-" : joined(level.locked))
        case .pollen:
            var links: [String] = []
            for i in 0..<level.linkCount {
                links.append("\(level.linkFrom[i])>\(level.linkTo[i])+\(level.linkNudge[i])")
            }
            return links.joined(separator: ";")
        case .flower:
            let now: BloomTick = truth.ticks[tick]
            return "\(now.phases[k]),\(now.lone[k])/\(level.stamina[k])" + bloomCode(now, k, of: n)
        case .trail:
            var phases: [Int] = []
            var codes: String = ""
            for row in truth.ticks {
                phases.append(row.phases[k])
                let code: String = bloomCode(row, k, of: n)
                codes += code.isEmpty ? "." : code
            }
            return joined(phases) + "|" + codes
        case .cursor:
            return "\(tick),\(tick % level.loop)"
        case .verdict:
            return verdict(level, truth) ?? ""
        }
    }

    /// The whole records text (contract §4).
    static func recordsText(_ level: Level, _ gusts: GustLoop, tick: Int, _ truth: BloomSceneTruth) -> String {
        var text: String = ""
        for key in keys(level, truth) {
            text += "\(key.kind.rawValue) \(key.index) " + records(level, gusts, key, tick: tick, truth) + "\n"
        }
        return text + "readout \(truth.readout)\njudgement \(truth.judgement)\n"
    }

    /// The cached parts' record texts ("<kind> <index> <records>") of one scene, in scene order.
    static func cacheTexts(_ level: Level, _ gusts: GustLoop, tick: Int, _ truth: BloomSceneTruth) -> [String] {
        var texts: [String] = []
        for key in keys(level, truth) where key.kind == .loop || key.kind == .flower || key.kind == .trail {
            texts.append("\(key.kind.rawValue) \(key.index) " + records(level, gusts, key, tick: tick, truth))
        }
        return texts
    }

    // MARK: Counts (the shared builders' formulas, research D2)

    /// A sphere of `g` segments.
    static func sphereCount(_ g: Int) -> BloomCount { BloomCount(v: 4 * g * g + 1, t: 8 * g * g - 4 * g) }

    /// A bevelled box of `b` segments.
    static func lockCount(_ b: Int) -> BloomCount {
        let side: Int = 2 * b + 2
        let quads: Int = 2 * b + 1
        return BloomCount(v: 6 * side * side - 4, t: 12 * quads * quads)
    }

    /// A plain box.
    static let boxCount: BloomCount = BloomCount(v: 24, t: 12)

    /// A capsule of `c` segments.
    static func capsuleCount(_ c: Int) -> BloomCount { BloomCount(v: 4 * c * c + 2 * c + 2, t: 8 * c * c) }

    /// A band with a hole of `s` segments.
    static func ringCount(_ s: Int) -> BloomCount { BloomCount(v: 5 * (s + 1), t: 8 * s) }

    /// The bed: a disc of 48 segments.
    static let bedCount: BloomCount = BloomCount(v: 2 * (bedSegments + 1) + 2, t: 4 * bedSegments)

    /// A sector ring of `count` sectors with `steps` arc steps.
    static func sectorCount(_ count: Int, _ steps: Int) -> BloomCount {
        BloomCount(v: 6 * count * (2 * steps + 2), t: count * (8 * steps + 4))
    }

    /// The flat prism of glyph `shape` (12, 3, 4 or 4 outline points).
    static func glyphCount(_ shape: Int) -> BloomCount {
        let points: Int = shape == 0 ? 12 : (shape == 1 ? 3 : 4)
        return BloomCount(v: 6 * points, t: 4 * points - 4)
    }

    /// The counts of the shapes of one part in merge order.
    static func shapeCounts(_ level: Level, _ gusts: GustLoop, _ key: BloomPartKey, tick: Int, row: Int,
                            _ truth: BloomSceneTruth) -> [BloomCount] {
        let d: Detail = details[row]
        let n: Int = level.flowerCount
        let k: Int = key.index
        var shapes: [BloomCount] = []
        switch key.kind {
        case .ground:
            shapes.append(bedCount)
        case .loop:
            shapes.append(sectorCount(level.loop, d.arc))
            for value in gusts.values where value > 0 { shapes.append(glyphCount(value - 1)) }
            for slot in 0..<level.loop {
                shapes.append(level.locked.contains(slot) ? lockCount(d.bevel) : sphereCount(d.sphere))
            }
        case .pollen:
            for nudge in level.linkNudge {
                shapes.append(capsuleCount(d.capsule))
                for _ in 0..<nudge { shapes.append(sphereCount(d.sphere)) }
            }
        case .flower:
            shapes.append(capsuleCount(d.capsule))
            shapes.append(sectorCount(level.periods[k], d.arc))
            shapes.append(glyphCount(k))
            if truth.ticks[tick].bloomed.contains(k) { shapes.append(ringCount(d.ring)) }
            if level.stamina[k] > 0 { shapes.append(sectorCount(level.stamina[k], d.arc)) }
        case .trail:
            for now in truth.ticks {
                switch bloomCode(now, k, of: n) {
                case "c": shapes.append(glyphCount(k))
                case "l": shapes.append(boxCount)
                default: shapes.append(sphereCount(d.bead))
                }
            }
        case .cursor:
            shapes.append(ringCount(d.ring))
            shapes.append(sphereCount(d.sphere))
        case .verdict:
            switch truth.physical {
            case .synced:
                shapes.append(ringCount(d.ring))
                if level.hold > 0 { shapes.append(ringCount(d.ring)) }
            case .wilted:
                shapes.append(ringCount(4))
            case .unsynced, .impossible:
                break
            }
        }
        return shapes
    }

    /// The sum of ``shapeCounts(_:_:_:tick:row:_:)``.
    static func count(_ level: Level, _ gusts: GustLoop, _ key: BloomPartKey, tick: Int, row: Int,
                      _ truth: BloomSceneTruth) -> BloomCount {
        var total: BloomCount = BloomCount(v: 0, t: 0)
        for shape in shapeCounts(level, gusts, key, tick: tick, row: row, truth) { total = total + shape }
        return total
    }

    // MARK: Shapes (rebuilt from the shared builders, research D2)

    /// The flat glyph `shape` of `radius` and `depth` at `centre`.
    static func glyph(_ shape: Int, radius: Double, depth: Double, at centre: Vec3) throws(MeshError) -> Mesh {
        let outline: [Vec2] = try MeshOutline.glyphShape(shape, circumradius: radius)
        return try Mesh.flatPrism(outline: outline, depth: depth, centre: centre)
    }

    /// `tall` sectors of height `high`, the rest of height `low`.
    static func heights(_ count: Int, tall: Int, high: Double, low: Double) -> [Double] {
        var values: [Double] = []
        for j in 0..<count { values.append(j < tall ? high : low) }
        return values
    }

    /// The horizontal ring ±`half` about ρ_tick with its top at `top`.
    static func ring(_ tick: Int, half: Double, top: Double, _ d: Detail) throws(MeshError) -> Mesh {
        try Mesh.band(inner: tickRadius(tick) - half, outer: tickRadius(tick) + half, bottom: ringBottom, top: top,
                      segments: d.ring)
    }

    /// The mesh of one part.
    static func mesh(_ level: Level, _ gusts: GustLoop, _ key: BloomPartKey, tick: Int, row: Int,
                     _ truth: BloomSceneTruth) throws(MeshError) -> Mesh {
        let d: Detail = details[row]
        switch key.kind {
        case .ground:
            return try Mesh.band(inner: 0, outer: bedRadius(level), bottom: 0, top: bedTop, segments: bedSegments)
        case .loop:
            return try Mesh.merged(loopShapes(level, gusts, d))
        case .pollen:
            return try Mesh.merged(pollenShapes(level, d))
        case .flower:
            return try Mesh.merged(flowerShapes(level, key.index, truth.ticks[tick], d))
        case .trail:
            return try Mesh.merged(trailShapes(level, key.index, truth, d))
        case .cursor:
            let pointer: Vec3 = spoke(tick % level.loop, of: level.loop, radius: pointerReach, y: pointerY)
            return try Mesh.merged([try ring(tick, half: cursorHalf, top: cursorTop, d),
                                    try Mesh.sphere(centre: pointer, radius: pointerRadius, segments: d.sphere)])
        case .verdict:
            return try Mesh.merged(verdictShapes(level, truth, d))
        }
    }

    /// The dial's shapes: sector ring, badges, marks.
    static func loopShapes(_ level: Level, _ gusts: GustLoop, _ d: Detail) throws(MeshError) -> [Mesh] {
        var sectors: [Double] = []
        for value in gusts.values { sectors.append(value > 0 ? gustHeight : calmHeight) }
        var shapes: [Mesh] = [try Mesh.sectorRing(around: Vec3(0, bedTop, 0), inner: dialInner, outer: dialOuter,
                                                  heights: sectors, share: share, firstSpoke: 0, steps: d.arc)]
        for (slot, value) in gusts.values.enumerated() where value > 0 {
            shapes.append(try glyph(value - 1, radius: badgeRadius, depth: badgeDepth,
                                    at: spoke(slot, of: level.loop, radius: badgeReach, y: badgeY)))
        }
        for slot in 0..<level.loop {
            let centre: Vec3 = spoke(slot, of: level.loop, radius: markReach, y: markY)
            if level.locked.contains(slot) {
                let cube: Mesh = try Mesh.bevelledBox(size: Vec3(lockEdge, lockEdge, lockEdge), radius: lockBevel,
                                                      segments: d.bevel)
                shapes.append(cube.translated(by: centre))
            } else {
                shapes.append(try Mesh.sphere(centre: centre, radius: markRadius, segments: d.sphere))
            }
        }
        return shapes
    }

    /// Per link the arc and its nudge beads.
    static func pollenShapes(_ level: Level, _ d: Detail) throws(MeshError) -> [Mesh] {
        let n: Int = level.flowerCount
        var shapes: [Mesh] = []
        for i in 0..<level.linkCount {
            let y: Double = arcBase + arcStep * Double(i)
            let a: Vec3 = spoke(level.linkFrom[i], of: n, radius: headRadius, y: y)
            let b: Vec3 = spoke(level.linkTo[i], of: n, radius: headRadius, y: y)
            shapes.append(try Mesh.capsule(from: a, to: b, radius: arcRadius, segments: d.capsule))
            for bead in 0..<level.linkNudge[i] {
                let centre: Vec3 = a + (b - a) * nudgeFractions[bead]
                shapes.append(try Mesh.sphere(centre: centre, radius: nudgeRadius, segments: d.sphere))
            }
        }
        return shapes
    }

    /// Stem, petals, tag, corolla when bloomed, pips when the stamina is at least 1.
    static func flowerShapes(_ level: Level, _ k: Int, _ now: BloomTick, _ d: Detail) throws(MeshError) -> [Mesh] {
        let n: Int = level.flowerCount
        let foot: Vec3 = spoke(k, of: n, radius: headRadius, y: bedTop)
        let head: Vec3 = spoke(k, of: n, radius: headRadius, y: headY)
        let petals: [Double] = heights(level.periods[k], tall: now.phases[k], high: petalRaised, low: petalFlat)
        var shapes: [Mesh] = [
            try Mesh.capsule(from: foot, to: head, radius: stemRadius, segments: d.capsule),
            try Mesh.sectorRing(around: head, inner: petalInner, outer: petalOuter, heights: petals, share: share,
                                firstSpoke: 0, steps: d.arc),
            try glyph(k, radius: tagRadius, depth: tagDepth, at: spoke(k, of: n, radius: headRadius, y: tagY)),
        ]
        if now.bloomed.contains(k) {
            let corolla: Mesh = try Mesh.band(inner: corollaInner, outer: corollaOuter, bottom: headY,
                                              top: corollaTop, segments: d.ring)
            shapes.append(corolla.translated(by: Vec3(head.x, 0, head.z)))
        }
        if level.stamina[k] > 0 {
            let pips: [Double] = heights(level.stamina[k], tall: now.lone[k], high: pipSpent, low: pipLeft)
            shapes.append(try Mesh.sectorRing(around: foot, inner: pipInner, outer: pipOuter, heights: pips,
                                              share: share, firstSpoke: 0, steps: d.arc))
        }
        return shapes
    }

    /// One bead per tick 0 … H.
    static func trailShapes(_ level: Level, _ k: Int, _ truth: BloomSceneTruth,
                            _ d: Detail) throws(MeshError) -> [Mesh] {
        var shapes: [Mesh] = []
        for now in truth.ticks {
            let centre: Vec3 = beadCentre(level, k, tick: now.tick, phase: now.phases[k])
            switch bloomCode(now, k, of: level.flowerCount) {
            case "c":
                shapes.append(try glyph(k, radius: bloomRadius, depth: bloomDepth, at: centre))
            case "l":
                let box: Mesh = try Mesh.bevelledBox(size: Vec3(loneEdge, loneEdge, loneEdge), radius: 0,
                                                     segments: d.bevel)
                shapes.append(box.translated(by: centre))
            default:
                shapes.append(try Mesh.sphere(centre: centre, radius: beadRadius, segments: d.bead))
            }
        }
        return shapes
    }

    /// The sync and hold rings or the wilt frame.
    static func verdictShapes(_ level: Level, _ truth: BloomSceneTruth, _ d: Detail) throws(MeshError) -> [Mesh] {
        switch truth.physical {
        case .synced(let tick):
            var rings: [Mesh] = [try ring(tick, half: syncHalf, top: verdictTop, d)]
            if level.hold > 0 { rings.append(try ring(tick + level.hold, half: holdHalf, top: verdictTop, d)) }
            return rings
        case .wilted(let tick, let flower):
            let frame: Mesh = try Mesh.band(inner: frameInner, outer: frameOuter, bottom: -frameHalfHeight,
                                            top: frameHalfHeight, segments: 4)
            let phase: Int = truth.ticks[tick].phases[flower]
            return [frame.translated(by: beadCentre(level, flower, tick: tick, phase: phase))]
        case .unsynced, .impossible:
            return []
        }
    }

    // MARK: Comparison

    /// The first difference of two meshes: counts, indices, then positions and normals within 1e-9; nil when equal.
    static func difference(_ actual: Mesh, _ expected: Mesh) -> String? {
        if actual.positions.count != expected.positions.count {
            return "\(actual.positions.count) vertices, expected \(expected.positions.count)"
        }
        if actual.normals.count != expected.normals.count { return "\(actual.normals.count) normals" }
        if actual.indices != expected.indices { return "indices differ" }
        for i in 0..<actual.positions.count {
            if !near(actual.positions[i], expected.positions[i]) {
                return "vertex \(i) \(actual.positions[i]), expected \(expected.positions[i])"
            }
            if !near(actual.normals[i], expected.normals[i]) { return "normal \(i)" }
        }
        return nil
    }

    /// Whether `a` and `b` lie within 1e-9 of each other.
    static func near(_ a: Double, _ b: Double) -> Bool { abs(a - b) <= 1e-9 }

    /// Whether `a` and `b` lie within 1e-9 componentwise.
    static func near(_ a: Vec3, _ b: Vec3) -> Bool { near(a.x, b.x) && near(a.y, b.y) && near(a.z, b.z) }

    /// The first problem of `mesh` validated with closure required, or nil. A valid closed report has no boundary
    /// and no non-manifold edge, so the welded edges number 3 × triangles ÷ 2, which must be a whole number.
    static func closureProblem(_ mesh: Mesh) -> String? {
        let report: MeshReport = mesh.validate(requireClosed: true)
        if !report.isValid { return report.description }
        if !report.summary.isClosed || report.summary.boundaryEdges != 0 { return "not closed" }
        if mesh.triangleCount == 0 || mesh.triangleCount % 2 != 0 { return "\(mesh.triangleCount) triangles" }
        return nil
    }

    /// The colour role of a part kind (one per kind).
    static func role(_ kind: BloomPartKind) -> BloomColorRole {
        switch kind {
        case .ground: return .ground
        case .loop: return .loop
        case .pollen: return .pollen
        case .flower: return .flower
        case .trail: return .trail
        case .cursor: return .cursor
        case .verdict: return .verdict
        }
    }
}

/// The meshes one job has already checked: a repeated key must bring an equal mesh and is then not validated or
/// rebuilt again. Dropped with the job.
struct BloomCheckedParts {
    /// Per "<row> <kind> <index> <records>" the mesh and its first closure problem.
    private var seen: [String: (mesh: Mesh, problem: String?)] = [:]

    /// The closure problem of `part` on detail `row`, whether it was already checked, or a line when an equal key
    /// carries another mesh.
    mutating func check(_ part: BloomScenePart, row: Int) -> (problem: String?, known: Bool) {
        let key: String = "\(row) \(part.kind.rawValue) \(part.index) \(part.records)"
        if let entry = seen[key] {
            if entry.mesh == part.mesh { return (entry.problem, true) }
            return ("equal records with another mesh", false)
        }
        let problem: String? = BloomSceneModel.closureProblem(part.mesh)
        seen[key] = (part.mesh, problem)
        return (problem, false)
    }
}

// MARK: - The shared statics

extension BloomSceneFixtures {
    /// The catalog indices of the five still levels pg-001, pg-021, pg-041, pg-061, pg-081.
    static let pinnedIndices: [Int] = [0, 20, 40, 60, 80]

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PhaseGardenCurriculum, PhaseGardenCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<PhaseGardenCurriculum, PhaseGardenCurriculumError> {
        do throws(PhaseGardenCurriculumError) {
            return .success(try PhaseGardenCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The 100 entries, or none when the catalog does not load (every count check then fails).
    static var entries: [PhaseGardenCurriculumEntry] {
        switch loaded {
        case .success(let curriculum): return curriculum.entries
        case .failure: return []
        }
    }

    /// The loops an edit list passes from `start`, the start first; stops at the first refused edit.
    static func walk(_ level: PhaseGardenLevel, from start: GustLoop, _ edits: [GustEdit]) -> [GustLoop] {
        var loops: [GustLoop] = [start]
        var current: GustLoop = start
        for edit in edits {
            guard let next = PhaseGardenRun.applied(level, current, edit) else { break }
            loops.append(next)
            current = next
        }
        return loops
    }

    /// Per catalog entry its start and the loop after each stored edit: 411 loops, 311 edits.
    static let witnesses: [[GustLoop]] = buildWitnesses()

    /// Walks every entry's stored edits.
    static func buildWitnesses() -> [[GustLoop]] {
        var result: [[GustLoop]] = []
        for entry in entries { result.append(walk(entry.level, from: entry.level.startGusts, entry.moves)) }
        return result
    }

    /// The 800 focus scenes: catalog order, start then target, tiers 0 … 3.
    static let sweep: [BloomSweepRow] = buildSweep()

    /// One job per level.
    static func buildSweep() -> [BloomSweepRow] {
        let all: [PhaseGardenCurriculumEntry] = entries
        let box: BloomIndexBox<[BloomSweepRow]> = BloomIndexBox(count: all.count)
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            let level: PhaseGardenLevel = all[index].level
            var checked: BloomCheckedParts = BloomCheckedParts()
            var rows: [BloomSweepRow] = []
            for which in 0..<2 {
                let gusts: GustLoop = which == 0 ? level.startGusts : all[index].target
                let truth: BloomSceneTruth = BloomSceneModel.truth(level, gusts)
                for tier in 0...3 {
                    rows.append(row(level, gusts, label: which == 0 ? "start" : "target", tick: truth.focus,
                                    tier: tier, truth, shapes: tier == 3, &checked))
                }
            }
            box.set(index, rows)
        }
        return box.all().flatMap { $0 }
    }

    /// Every tick 0 … H of the 200 start and target loops at tier 3: catalog order, start then target, tick
    /// ascending; 1,696 scenes.
    static let tickSweep: [BloomSweepRow] = buildTickSweep()

    /// One job per loop.
    static func buildTickSweep() -> [BloomSweepRow] {
        let all: [PhaseGardenCurriculumEntry] = entries
        let box: BloomIndexBox<[BloomSweepRow]> = BloomIndexBox(count: 2 * all.count)
        DispatchQueue.concurrentPerform(iterations: 2 * all.count) { (job: Int) in
            let level: PhaseGardenLevel = all[job / 2].level
            let gusts: GustLoop = job % 2 == 0 ? level.startGusts : all[job / 2].target
            let truth: BloomSceneTruth = BloomSceneModel.truth(level, gusts)
            var checked: BloomCheckedParts = BloomCheckedParts()
            var rows: [BloomSweepRow] = []
            for tick in 0...level.horizon {
                rows.append(row(level, gusts, label: job % 2 == 0 ? "start" : "target", tick: tick, tier: 3, truth,
                                shapes: true, &checked))
            }
            box.set(job, rows)
        }
        return box.all().flatMap { $0 }
    }

    /// The 311 witness edits, catalog order, step ascending.
    static let stepRows: [BloomStepRow] = buildStepRows()

    /// One job per level.
    static func buildStepRows() -> [BloomStepRow] {
        let all: [PhaseGardenCurriculumEntry] = entries
        let walks: [[GustLoop]] = witnesses
        let box: BloomIndexBox<[BloomStepRow]> = BloomIndexBox(count: all.count)
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            var rows: [BloomStepRow] = []
            for step in 1..<max(1, walks[index].count) {
                rows.append(stepRow(all[index].level, step: step, from: walks[index][step - 1],
                                    to: walks[index][step]))
            }
            box.set(index, rows)
        }
        return box.all().flatMap { $0 }
    }

    /// Compares the scenes of two loops at the focus tick of `after`, tier 3.
    static func stepRow(_ level: PhaseGardenLevel, step: Int, from before: GustLoop,
                        to after: GustLoop) -> BloomStepRow {
        let tick: Int = BloomSceneModel.truth(level, after).focus
        do {
            let a: BloomSceneSnapshot = try PhaseGardenSceneCompiler.compile(level, gusts: before, tick: tick, tier: 3)
            let b: BloomSceneSnapshot = try PhaseGardenSceneCompiler.compile(level, gusts: after, tick: tick, tier: 3)
            var changed: [String] = []
            var unexplained: [String] = []
            for kind in BloomPartKind.allCases {
                for index in 0..<PhaseGardenLevel.maxFlowers {
                    let x: BloomScenePart? = part(a, kind, index)
                    let y: BloomScenePart? = part(b, kind, index)
                    if x == nil && y == nil { continue }
                    let name: String = "\(kind.rawValue) \(index)"
                    if x?.records != y?.records {
                        changed.append(name)
                    } else if x != y {
                        changed.append(name)
                        unexplained.append(name)
                    }
                }
            }
            return BloomStepRow(id: level.id, step: step, changed: changed, unexplained: unexplained, failure: nil)
        } catch {
            return BloomStepRow(id: level.id, step: step, changed: [], unexplained: [], failure: "\(error)")
        }
    }

    /// The cache walk of the 100 levels, catalog order: 411 loops at tier 0.
    static let cacheWalk: [BloomCacheWalk] = buildCacheWalk()

    /// One cache and one job per level.
    static func buildCacheWalk() -> [BloomCacheWalk] {
        let all: [PhaseGardenCurriculumEntry] = entries
        let walks: [[GustLoop]] = witnesses
        let box: BloomIndexBox<BloomCacheWalk> = BloomIndexBox(count: all.count)
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            let level: PhaseGardenLevel = all[index].level
            let cache: BloomSceneCache = BloomSceneCache(level: level)
            var errors: [String] = []
            var texts: Set<String> = []
            var largest: Int = 0
            for gusts in walks[index] {
                let truth: BloomSceneTruth = BloomSceneModel.truth(level, gusts)
                for text in BloomSceneModel.cacheTexts(level, gusts, tick: truth.focus, truth) { texts.insert(text) }
                do {
                    let scene: BloomSceneSnapshot = try cache.snapshot(gusts: gusts, tick: truth.focus, tier: 0)
                    for part in scene.parts where part.kind == .loop || part.kind == .flower || part.kind == .trail {
                        largest = max(largest, part.mesh.byteSize)
                    }
                } catch {
                    errors.append("\(level.id) \(gusts.line): \(error)")
                }
            }
            var trails: Int = 0
            for text in texts where text.hasPrefix("trail ") { trails += 1 }
            box.set(index, BloomCacheWalk(id: level.id, keys: cache.partBuilds, modelKeys: texts.count,
                                          trailKeys: trails, largestPartBytes: largest, errors: errors))
        }
        return box.all()
    }

    /// The counterexample counts over the witness loops. Cost: 411 runs of the core.
    static func counterexampleCounts() -> BloomCounterexampleCounts {
        var counts: BloomCounterexampleCounts = BloomCounterexampleCounts()
        for (index, entry) in entries.enumerated() {
            let level: PhaseGardenLevel = entry.level
            for gusts in witnesses[index] {
                let truth: BloomSceneTruth = BloomSceneModel.truth(level, gusts)
                var common: Bool = false
                for tick in 1...level.horizon {
                    counts.cascadeBlooms += cascadeBlooms(level, gusts, truth, tick: tick)
                    let bloomed: Int = truth.ticks[tick].bloomed.count
                    if bloomed == level.flowerCount { common = true }
                    if bloomed >= 2 && bloomed < level.flowerCount { counts.partialTicks += 1 }
                }
                if common && truth.physical == .unsynced { counts.lateLoops.append("\(level.id):\(gusts.line)") }
            }
            let target: BloomSceneTruth = BloomSceneModel.truth(level, entry.target)
            if cascadeBlooms(level, entry.target, target, tick: target.focus) > 0 { counts.targetsNeedingCascade += 1 }
        }
        return counts
    }

    /// The flowers that bloom into `tick` although phase + 1 + gust stays below their period.
    static func cascadeBlooms(_ level: PhaseGardenLevel, _ gusts: GustLoop, _ truth: BloomSceneTruth,
                              tick: Int) -> Int {
        let gust: Int = gusts.values[(tick - 1) % level.loop]
        var count: Int = 0
        for k in truth.ticks[tick].bloomed {
            let grown: Int = truth.ticks[tick - 1].phases[k] + 1 + (gust == k + 1 ? 1 : 0)
            if grown < level.periods[k] { count += 1 }
        }
        return count
    }

    /// The part (kind, index) of a snapshot, or nil.
    static func part(_ scene: BloomSceneSnapshot, _ kind: BloomPartKind, _ index: Int) -> BloomScenePart? {
        for part in scene.parts where part.kind == kind && part.index == index { return part }
        return nil
    }

    // MARK: One row

    /// Compiles one scene and compares it with ``BloomSceneModel``: keys, roles, counts, records and bounds always,
    /// the shapes when `shapes` is set.
    static func row(_ level: PhaseGardenLevel, _ gusts: GustLoop, label: String, tick: Int, tier: Int,
                    _ truth: BloomSceneTruth, shapes: Bool, _ checked: inout BloomCheckedParts) -> BloomSweepRow {
        var row: BloomSweepRow = BloomSweepRow(id: level.id, label: label, line: gusts.line, tick: tick, tier: tier)
        let scene: BloomSceneSnapshot
        do {
            scene = try PhaseGardenSceneCompiler.compile(level, gusts: gusts, tick: tick, tier: tier)
        } catch {
            row.failure = "\(error)"
            return row
        }
        let detail: Int = scene.detailTier
        row.detailRow = detail
        row.recordsText = scene.recordsText
        row.recordsDigest = scene.recordsDigest
        row.judgement = scene.judgement
        row.verdict = scene.verdict
        row.vertexCount = scene.vertexCount
        row.drawCalls = scene.drawCalls
        row.boundsRadius = scene.boundsRadius
        var low: Double = Double.infinity
        var high: Double = -Double.infinity
        let keys: [BloomPartKey] = BloomSceneModel.keys(level, truth)
        for (position, part) in scene.parts.enumerated() {
            row.kinds.append(part.kind)
            row.indices.append(part.index)
            row.vertices.append(part.mesh.positions.count)
            row.triangles.append(part.mesh.triangleCount)
            row.records.append(part.records)
            for p in part.mesh.positions {
                low = min(low, p.y)
                high = max(high, p.y)
            }
            if part.kind == .loop || part.kind == .flower || part.kind == .trail {
                row.largestCachedBytes = max(row.largestCachedBytes, part.mesh.byteSize)
            }
            let check: (problem: String?, known: Bool) = checked.check(part, row: detail)
            row.closure.append(check.problem)
            let key: BloomPartKey = BloomPartKey(kind: part.kind, index: part.index)
            guard position < keys.count, keys[position] == key, (0...3).contains(detail) else {
                row.mismatches.append("keys: part \(position) is \(part.kind.rawValue) \(part.index)")
                continue
            }
            row.mismatches += partMismatches(level, gusts, part, key, tick: tick, detail: detail, truth,
                                             shapes: shapes && !check.known)
        }
        row.lowestY = low
        row.highestY = high
        if scene.parts.count != keys.count { row.mismatches.append("keys: \(scene.parts.count) of \(keys.count)") }
        row.mismatches += snapshotMismatches(level, gusts, scene, tick: tick, tier: tier, truth)
        return row
    }

    /// The differences of one part from the model.
    static func partMismatches(_ level: PhaseGardenLevel, _ gusts: GustLoop, _ part: BloomScenePart,
                               _ key: BloomPartKey, tick: Int, detail: Int, _ truth: BloomSceneTruth,
                               shapes: Bool) -> [String] {
        let name: String = "\(part.kind.rawValue): \(level.id) \(gusts.line) t\(tick) row \(detail) \(part.index)"
        var lines: [String] = []
        let records: String = BloomSceneModel.records(level, gusts, key, tick: tick, truth)
        if part.records != records { lines.append("\(name) records \(part.records), expected \(records)") }
        if part.role != BloomSceneModel.role(part.kind) { lines.append("\(name) role") }
        let count: BloomCount = BloomSceneModel.count(level, gusts, key, tick: tick, row: detail, truth)
        if part.mesh.positions.count != count.v || part.mesh.triangleCount != count.t {
            lines.append("counts: \(name) \(part.mesh.positions.count)/\(part.mesh.triangleCount), "
                + "expected \(count.v)/\(count.t)")
        }
        guard shapes else { return lines }
        do {
            let expected: Mesh = try BloomSceneModel.mesh(level, gusts, key, tick: tick, row: detail, truth)
            if let text = BloomSceneModel.difference(part.mesh, expected) { lines.append("\(name) shape: \(text)") }
        } catch {
            lines.append("\(name) model: \(error)")
        }
        return lines
    }

    /// The differences of the snapshot's own fields from the run and the model.
    static func snapshotMismatches(_ level: PhaseGardenLevel, _ gusts: GustLoop, _ scene: BloomSceneSnapshot,
                                   tick: Int, tier: Int, _ truth: BloomSceneTruth) -> [String] {
        let name: String = "\(level.id) \(gusts.line) t\(tick) tier \(tier)"
        var lines: [String] = []
        if scene.fingerprint != level.fingerprint { lines.append("records: \(name) fingerprint") }
        if scene.gusts != gusts || scene.tick != tick || scene.tier != tier { lines.append("records: \(name) input") }
        if scene.readout != truth.readout { lines.append("records: \(name) readout") }
        if scene.judgement != truth.judgement { lines.append("records: \(name) judgement \(scene.judgement)") }
        if scene.verdict != BloomSceneModel.verdict(level, truth) { lines.append("records: \(name) verdict") }
        let text: String = BloomSceneModel.recordsText(level, gusts, tick: tick, truth)
        if scene.recordsText != text { lines.append("records: \(name) text") }
        if scene.recordsDigest != StableHash.sha256Hex(Array(text.utf8)) { lines.append("records: \(name) digest") }
        lines += recordMismatches(level, scene, name, tick: tick, truth)
        var total: Int = 0
        for part in scene.parts { total += part.mesh.positions.count }
        if scene.vertexCount != total || scene.drawCalls != scene.parts.count { lines.append("counts: \(name) totals") }
        let half: Double = BloomSceneModel.highestY(level) / 2
        let bed: Double = BloomSceneModel.bedRadius(level)
        let radius: Double = (bed * bed + half * half).squareRoot()
        if !BloomSceneModel.near(scene.boundsCentre, Vec3(0, half, 0)) {
            lines.append("bounds: \(name) centre \(scene.boundsCentre)")
        }
        if !BloomSceneModel.near(scene.boundsRadius, radius) {
            lines.append("bounds: \(name) radius \(scene.boundsRadius), expected \(radius)")
        }
        return lines
    }

    /// The differences of the flower and trail records from the run.
    static func recordMismatches(_ level: PhaseGardenLevel, _ scene: BloomSceneSnapshot, _ name: String, tick: Int,
                                 _ truth: BloomSceneTruth) -> [String] {
        let n: Int = level.flowerCount
        guard scene.flowers.count == n, scene.trails.count == n else { return ["records: \(name) record counts"] }
        var lines: [String] = []
        let now: BloomTick = truth.ticks[tick]
        for k in 0..<n {
            let flower: BloomFlowerRecord = scene.flowers[k]
            let code: String = BloomSceneModel.bloomCode(now, k, of: n)
            var shown: String = ""
            if let bloom = flower.bloom { shown = String(bloom) }
            if flower.flower != k || flower.phase != now.phases[k] || flower.lone != now.lone[k]
                || flower.stamina != level.stamina[k] || shown != code
                || flower.text != part(scene, .flower, k)?.records {
                lines.append("records: \(name) flower \(k)")
            }
            let trail: BloomTrailRecord = scene.trails[k]
            var phases: [Int] = []
            var blooms: String = ""
            for row in truth.ticks {
                phases.append(row.phases[k])
                let bloom: String = BloomSceneModel.bloomCode(row, k, of: n)
                blooms += bloom.isEmpty ? "." : bloom
            }
            if trail.flower != k || trail.phases != phases || String(trail.blooms) != blooms
                || trail.text != part(scene, .trail, k)?.records {
                lines.append("records: \(name) trail \(k)")
            }
        }
        return lines
    }
}
