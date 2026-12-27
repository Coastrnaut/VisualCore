// TimeLockLabyrinthSceneFixtures — feature R03-G20-04 T-R03G2004-014 (FR-R03G2004-001 … 011; spec clarifications 1 … 5,
// §Model predictions; contracts/scene.md §3, §5, §6; data-model.md §3, §4). The literal levels, the row structs, the
// scene written again from the specification (truth, counts, records, shapes) and the shared walks of the scene suite
// and the probe:
// - `sweep`: the 800 focus scenes (100 levels × start and target × tiers 0 … 3), each with a fresh `compile`;
// - `tickSweep`: every tick 0 … H of the 200 pattern sets at tier 3 (2,930 scenes), one cache per pattern set;
// - `stepRows`: the 362 witness toggles at the horizon tick, tier 3, each side with a fresh `compile`;
// - `cacheWalk`: the 462 witness settings on four rows through one cache per level.
// Each is computed once per process, in parallel, every result stored at its index (never in completion order); no mesh
// outlives its job. `promisedProbeLines`, the 343 lines of contract §5, is built once from them.
//
// Nothing here is taken from the compiler under test. The run comes from `TimeLockLabyrinthRun.readout` (R03-G20-01,
// committed and pinned), the sentinel offsets from a second walk of the shared `ShuttleStep`, the counts from the
// shared builders' formulas and the shapes from the shared builders with the sizes of contract §3. A shape is compared
// as the set of its oriented triangles (positions rounded to 1e-6), so the merge order is left to the pinned digests.
//
// Explicit types, plain loops, no time assertion, no random draw; the walks' times are printed as plain lines.
import Dispatch
import Foundation
import Testing
import TimeLockLabyrinthCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import TimeLockLabyrinthScene

// MARK: - Levels

/// The literal levels of the scene tests: six of R03-G20-01's fixed levels, copied from
/// `CoreTests/TimeLockLabyrinthTestFixtures.swift` (a test target cannot import another), with their pinned
/// fingerprints (`CoreTests/TimeLockLabyrinthLevelTests.swift:34` … `:37`, `:40`, `:42`).
///
/// Every member is deterministic; the cost is the level's own checks.
enum LabyrinthSceneFixtures {
    /// Fixture id → R03-G20-01's pinned fingerprint.
    static let fingerprints: [String: String] = [
        "r03-g20-fx-small": "31013e42461a42ee7829b7d52e8c0e91ce4394c50639bc0c5b2ec812baa26d2f",
        "r03-g20-cx-swap": "f1e139fd7f864364b55023a2d421f38ee6dc24dbe50929b595b74e008d86f2ff",
        "r03-g20-cx-hold": "ed54115d1c804541d964ffaed944a37ed0651d808b22793f640bd2790cf8a51a",
        "r03-g20-cx-after": "ae05ba021b7243c54d5dc7a5a5914cdb601cf5140ce186d827f10ffad48c9eba",
        "r03-g20-locked": "85b2b9c929c6b357e5f3f60c8807aca44cff932dbab2c5fddec5027b674582bf",
        "r03-g20-wide": "860cefc00bc82e8ef90b9f5ccef8c4a9f2a720e3c36c5cf7071d5e1ee77dc912",
    ]

    /// r03-g20-fx-small: 6 × 6, three gates, loop 4, two sentinels, hold 2, horizon 17; the start is stranded.
    static func fxSmall() throws(TimeLockLabyrinthError) -> TimeLockLabyrinthLevel {
        try TimeLockLabyrinthLevel(
            id: "r03-g20-fx-small", columns: 6, rows: 6, route: [6, 7, 8, 9, 10, 16, 22, 28, 29],
            gateIndices: [1, 3, 4], gatePatterns: [[0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]], loop: 4,
            sentinelPivots: [15, 23], sentinelAxes: [1, 1], sentinelAmplitudes: [2, 1], sentinelOffsets: [-1, -1],
            sentinelDirections: [1, 1], hold: 2, horizon: 17, budget: 6)
    }

    /// r03-g20-cx-swap: 6 × 2, `certifiedImpossible`; every pattern set is caught by a swap at tick 3.
    static func cxSwap() throws(TimeLockLabyrinthError) -> TimeLockLabyrinthLevel {
        try TimeLockLabyrinthLevel(
            id: "r03-g20-cx-swap", columns: 6, rows: 2, route: [0, 1, 2, 3, 4, 5], gateIndices: [4],
            gatePatterns: [[0, 0]], loop: 2, sentinelPivots: [3], sentinelAxes: [0], sentinelAmplitudes: [2],
            sentinelOffsets: [2], sentinelDirections: [-1], hold: 2, horizon: 11, budget: 4,
            certifiedImpossible: true)
    }

    /// r03-g20-cx-hold: 5 × 3, `certifiedImpossible`; the sentinel patrols the exit, so the hold is never completed.
    static func cxHold() throws(TimeLockLabyrinthError) -> TimeLockLabyrinthLevel {
        try TimeLockLabyrinthLevel(
            id: "r03-g20-cx-hold", columns: 5, rows: 3, route: [5, 6, 7, 8, 9], gateIndices: [1],
            gatePatterns: [[0, 0]], loop: 2, sentinelPivots: [9], sentinelAxes: [1], sentinelAmplitudes: [1],
            sentinelOffsets: [0], sentinelDirections: [-1], hold: 3, horizon: 8, budget: 4,
            certifiedImpossible: true)
    }

    /// r03-g20-cx-after: 6 × 5; only `001` escapes, with the sentinel on the exit after the hold.
    static func cxAfter() throws(TimeLockLabyrinthError) -> TimeLockLabyrinthLevel {
        try TimeLockLabyrinthLevel(
            id: "r03-g20-cx-after", columns: 6, rows: 5, route: [12, 13, 14, 15, 16, 17], gateIndices: [1],
            gatePatterns: [[0, 0, 0]], loop: 3, sentinelPivots: [17], sentinelAxes: [1], sentinelAmplitudes: [2],
            sentinelOffsets: [2], sentinelDirections: [-1], hold: 2, horizon: 10, budget: 4)
    }

    /// r03-g20-locked: 8 × 5, three gates, gate 1 locked at [0, 1, 1], two sentinels, horizon 20.
    static func locked() throws(TimeLockLabyrinthError) -> TimeLockLabyrinthLevel {
        try TimeLockLabyrinthLevel(
            id: "r03-g20-locked", columns: 8, rows: 5, route: [16, 17, 18, 19, 20, 21, 22, 23],
            gateIndices: [2, 4, 6], gatePatterns: [[0, 0, 0], [0, 1, 1], [0, 0, 0]], loop: 3, locked: [1],
            sentinelPivots: [19, 22], sentinelAxes: [1, 1], sentinelAmplitudes: [1, 1], sentinelOffsets: [-1, -1],
            sentinelDirections: [1, 1], hold: 2, horizon: 20, budget: 5)
    }

    /// r03-g20-wide: every maximum at once (12 × 12, route 32, 6 gates, loop 8, 3 sentinels, hold 6, horizon 120).
    static func wide() throws(TimeLockLabyrinthError) -> TimeLockLabyrinthLevel {
        let route: [Int] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 23, 35, 47, 59, 71, 83, 95, 107, 119, 131, 143, 142,
                            141, 140, 139, 138, 137, 136, 135, 134]
        let closed: [Int] = Array(repeating: 0, count: 8)
        return try TimeLockLabyrinthLevel(
            id: "r03-g20-wide", columns: 12, rows: 12, route: route, gateIndices: [3, 8, 14, 19, 24, 29],
            gatePatterns: Array(repeating: closed, count: 6), loop: 8, sentinelPivots: [29, 81, 114],
            sentinelAxes: [1, 0, 1], sentinelAmplitudes: [2, 2, 2], sentinelOffsets: [-2, 2, 2],
            sentinelDirections: [1, -1, -1], hold: 6, horizon: 120, budget: 40)
    }

    /// fx-small's nearest escape `0001|1000|0010` (escaped:15).
    static let fxSolution: LabyrinthPatterns = LabyrinthPatterns(gates: [[0, 0, 0, 1], [1, 0, 0, 0], [0, 0, 1, 0]])

    /// The three toggles from fx-small's all-closed start to ``fxSolution``.
    static let fxPath: [LabyrinthToggle] = [LabyrinthToggle(gate: 0, slot: 3), LabyrinthToggle(gate: 1, slot: 0),
                                            LabyrinthToggle(gate: 2, slot: 2)]

    /// cx-after's one escape `001` (escaped:7).
    static let cxAfterSolution: LabyrinthPatterns = LabyrinthPatterns(gates: [[0, 0, 1]])
}

// MARK: - Rows

/// What a mismatch line is about; a test reads the lines of its own topics.
enum LabyrinthTopic: Sendable, Equatable, CaseIterable {
    case parts, counts, levelOnly, door, dial, path, sweep, body, cursor, verdict, records, bounds, closure
}

/// One mismatch between a compiled scene and the specification.
struct LabyrinthProblem: Sendable {
    /// The topic.
    let topic: LabyrinthTopic
    /// What differs, with the scene's name.
    let text: String
}

/// Vertices and triangles of a shape.
struct LabyrinthCount: Sendable, Equatable {
    /// Vertices.
    let v: Int
    /// Triangles.
    let t: Int

    /// The componentwise sum.
    static func + (a: LabyrinthCount, b: LabyrinthCount) -> LabyrinthCount {
        LabyrinthCount(v: a.v + b.v, t: a.t + b.t)
    }

    /// `k` copies.
    static func * (k: Int, a: LabyrinthCount) -> LabyrinthCount {
        LabyrinthCount(v: k * a.v, t: k * a.t)
    }
}

/// What one compiled scene showed, without its meshes: one row per (level, patterns, tick, tier).
struct LabyrinthSweepRow: Sendable {
    /// The level id.
    let id: String
    /// "start" or "target".
    let label: String
    /// The shown tick.
    let tick: Int
    /// The requested tier.
    let tier: Int
    /// The compile error, or nil.
    var failure: String?
    /// The detail row used, −1 when the compile failed.
    var detailRow: Int = -1
    /// The part kinds in order.
    var kinds: [LabyrinthPartKind] = []
    /// The part indices in order.
    var indices: [Int] = []
    /// The vertices and triangles of every part in order.
    var counts: [LabyrinthCount] = []
    /// The records of every part in order.
    var records: [String] = []
    /// The snapshot's records text.
    var recordsText: String = ""
    /// The snapshot's records digest.
    var recordsDigest: String = ""
    /// The judgement text.
    var judgement: String = ""
    /// The verdict record, or nil.
    var verdict: String?
    /// The snapshot's vertex count.
    var vertexCount: Int = 0
    /// The snapshot's draw calls.
    var drawCalls: Int = 0
    /// The least y over every part.
    var lowestY: Double = 0
    /// The greatest y over every part.
    var highestY: Double = 0
    /// The greatest distance of a vertex past the bed's plan rectangle (≤ 0 inside).
    var bedReach: Double = 0
    /// The snapshot's bounding radius.
    var boundsRadius: Double = 0
    /// Every mismatch against the specification.
    var problems: [LabyrinthProblem] = []

    /// The sum of the part counts.
    var total: LabyrinthCount {
        var sum: LabyrinthCount = LabyrinthCount(v: 0, t: 0)
        for count in counts { sum = sum + count }
        return sum
    }

    /// The counts of part (kind, index), or nil.
    func count(_ kind: LabyrinthPartKind, _ index: Int = 0) -> LabyrinthCount? {
        for position in 0..<kinds.count where kinds[position] == kind && indices[position] == index {
            return counts[position]
        }
        return nil
    }

    /// The records of part (kind, index), or "".
    func record(_ kind: LabyrinthPartKind, _ index: Int = 0) -> String {
        for position in 0..<kinds.count where kinds[position] == kind && indices[position] == index {
            return records[position]
        }
        return ""
    }
}

/// One witness toggle at the horizon tick: the names of the parts absent from one scene or with a different mesh or
/// records.
struct LabyrinthStepRow: Sendable {
    /// The level id.
    let id: String
    /// The toggled gate.
    let gate: Int
    /// "<kind> <index>" of every changed part.
    let changed: [String]
    /// Whether the two scenes' records texts differ.
    let recordsDiffer: Bool
    /// A compile error of either side, or nil.
    let failure: String?
}

/// One level's cache walk over its witness settings at their focus ticks on four rows, and what the snapshots showed
/// at row 0.
struct LabyrinthCacheRow: Sendable {
    /// The part builds of each row.
    var keys: [Int] = []
    /// The distinct door, dial, path, traveler and sentinel keys counted from the run.
    var model: Int = 0
    /// The compile errors.
    var errors: [String] = []
    /// The greatest `Mesh.byteSize` of a cached kind at row 0.
    var largestBytes: Int = 0
    /// Ticks 1 … H read over the settings.
    var readings: Int = 0
    /// Readings where slot t mod L would give another wait flag than the scene's path record.
    var differ: Int = 0
    /// "<id>:<patterns>:t<tick>" of the first, or "".
    var firstDiffer: String = ""
    /// Settings whose verdict part is a contact.
    var caught: Int = 0
    /// Contacts recorded as a swap.
    var swaps: Int = 0
    /// "<id>:<patterns>:<judgement>s" of the first, or "".
    var firstSwap: String = ""
    /// Contacts after the arrival and within the hold.
    var onExit: Int = 0
    /// "<id>:<patterns>:<judgement>" of the first, or "".
    var firstOnExit: String = ""
}

/// Values written by index from worker threads under a lock.
final class LabyrinthIndexBox<Value: Sendable>: @unchecked Sendable {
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

    /// Every slot in index order.
    func all() -> [Value?] {
        lock.lock()
        defer { lock.unlock() }
        return slots
    }
}

/// The next job number, taken by the worker threads under a lock.
final class LabyrinthCounter: @unchecked Sendable {
    private let lock: NSLock = NSLock()
    private var value: Int = 0

    /// 0, 1, 2, … in turn.
    func take() -> Int {
        lock.lock()
        defer { lock.unlock() }
        value += 1
        return value - 1
    }
}

// MARK: - Truth

/// The verdict written again from `physicalJudge` and the readout.
struct LabyrinthVerdictTruth: Sendable, Equatable {
    /// The record: "escaped:<a>+<hold>", "caught:<t>:<j>@<cell>" or "caught:<t>:<j>s@<traveler>,<sentinel>".
    let text: String
    /// The arrival or contact tick.
    let tick: Int
    /// Whether it is a contact.
    let contact: Bool
    /// Whether the contact is a swap.
    let swapped: Bool
}

/// What the tests know of a pattern set without the compiler.
struct LabyrinthTruth: Sendable {
    /// `TimeLockLabyrinthRun.readout`.
    let readout: LabyrinthReadout
    /// Per tick the offset of every sentinel, walked with the shared `ShuttleStep`.
    let offsets: [[Int]]
    /// `judge(level, patterns).canonicalText`.
    let judgement: String
    /// `readoutHash`.
    let readoutHash: String
    /// The verdict, or nil for `stranded`.
    let verdict: LabyrinthVerdictTruth?
    /// The arrival tick, the contact tick, or the horizon.
    let focus: Int

    /// The truth of `patterns`. Cost: three runs. Deterministic.
    init(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns) {
        let run: LabyrinthReadout = TimeLockLabyrinthRun.readout(level, patterns)
        readout = run
        judgement = TimeLockLabyrinthRun.judge(level, patterns).canonicalText
        readoutHash = TimeLockLabyrinthRun.readoutHash(level, patterns)
        var shuttles: [ShuttleStep] = []
        for j in 0..<level.sentinelCount { if let start = level.startShuttle(j) { shuttles.append(start) } }
        var walked: [[Int]] = []
        for _ in 0...level.horizon {
            var row: [Int] = []
            for j in 0..<shuttles.count {
                row.append(shuttles[j].offset)
                shuttles[j] = shuttles[j].stepped()
            }
            walked.append(row)
        }
        offsets = walked
        switch TimeLockLabyrinthRun.physicalJudge(level, patterns) {
        case let .escaped(tick):
            verdict = LabyrinthVerdictTruth(text: "escaped:\(tick)+\(level.hold)", tick: tick, contact: false,
                                            swapped: false)
            focus = tick
        case let .caught(tick, sentinel):
            let cells: [Int] = run.ticks[tick].cells
            let swapped: Bool = cells[0] != cells[sentinel + 1]
            let place: String = swapped ? "s@\(cells[0]),\(cells[sentinel + 1])" : "@\(cells[0])"
            verdict = LabyrinthVerdictTruth(text: "caught:\(tick):\(sentinel)" + place, tick: tick, contact: true,
                                            swapped: swapped)
            focus = tick
        case .stranded, .impossible:
            verdict = nil
            focus = level.horizon
        }
    }
}

// MARK: - The scene written again

/// The expected scene of (level, patterns, tick, row): part order, counts, records and shapes from the numbers of
/// contract §3. Deterministic; the shapes cost what the shared builders cost.
struct LabyrinthExpectedScene {
    typealias Kind = LabyrinthPartKind

    /// The level.
    let level: TimeLockLabyrinthLevel
    /// The patterns.
    let patterns: LabyrinthPatterns
    /// The run and verdict.
    let truth: LabyrinthTruth
    /// The shown tick.
    let tick: Int
    /// The detail row.
    let row: Int

    /// Detail rows 0 … 3 (spec clarification 4): bevel, sphere, capsule, ring, arc, echo.
    static let detailRows: [[Int]] = [[3, 6, 3, 24, 6, 3], [2, 5, 3, 18, 4, 3], [2, 4, 2, 12, 3, 2],
                                      [1, 3, 2, 8, 2, 2]]
    /// The outline points of glyph 0 … 3.
    static let glyphPoints: [Int] = [12, 3, 4, 4]

    /// Bevel segments.
    var bevel: Int { Self.detailRows[row][0] }
    /// Traveler sphere segments.
    var ball: Int { Self.detailRows[row][1] }
    /// Capsule arc steps.
    var arc: Int { Self.detailRows[row][2] }
    /// Ring segments.
    var ring: Int { Self.detailRows[row][3] }
    /// Sector arc steps.
    var sectorSteps: Int { Self.detailRows[row][4] }
    /// Echo, hub and pointer sphere segments.
    var bead: Int { Self.detailRows[row][5] }
    /// The slot of the step from the shown tick.
    var slot: Int { tick % level.loop }
    /// The exit cell.
    var exit: Int { level.route[level.route.count - 1] }

    /// Every part (kind, index) in scene order.
    var order: [(kind: Kind, index: Int)] {
        var list: [(kind: Kind, index: Int)] = [(.ground, 0), (.route, 0), (.corridors, 0)]
        for k in 0..<level.gateCount { list.append((.door, k)) }
        for k in 0..<level.gateCount { list.append((.dial, k)) }
        list.append((.path, 0))
        for j in 0..<level.sentinelCount { list.append((.sweep, j)) }
        list.append((.traveler, 0))
        for j in 0..<level.sentinelCount { list.append((.sentinel, j)) }
        list.append((.cursor, 0))
        if truth.verdict != nil { list.append((.verdict, 0)) }
        return list
    }

    // MARK: Counts

    /// A box with a bevel of `segments` segments: 6 (2 b + 2)² − 4 vertices, 12 (2 b + 1)² triangles.
    static func boxCount(_ segments: Int) -> LabyrinthCount {
        let side: Int = 2 * segments + 2
        return LabyrinthCount(v: 6 * side * side - 4, t: 12 * (side - 1) * (side - 1))
    }

    /// A sphere: 4 g² + 1 vertices, 8 g² − 4 g triangles.
    static func sphereCount(_ segments: Int) -> LabyrinthCount {
        LabyrinthCount(v: 4 * segments * segments + 1, t: 8 * segments * segments - 4 * segments)
    }

    /// A capsule: 4 c² + 2 c + 2 vertices, 8 c² triangles.
    static func capsuleCount(_ segments: Int) -> LabyrinthCount {
        LabyrinthCount(v: 4 * segments * segments + 2 * segments + 2, t: 8 * segments * segments)
    }

    /// A band with a hole: 5 (s + 1) vertices, 8 s triangles.
    static func bandCount(_ segments: Int) -> LabyrinthCount {
        LabyrinthCount(v: 5 * (segments + 1), t: 8 * segments)
    }

    /// A flat prism of n outline points: 6 n vertices, 4 n − 4 triangles.
    static func prismCount(_ points: Int) -> LabyrinthCount {
        LabyrinthCount(v: 6 * points, t: 4 * points - 4)
    }

    /// The counts of part (kind, index) from the builders' formulas.
    func count(_ kind: Kind, _ index: Int) -> LabyrinthCount {
        let box: LabyrinthCount = Self.boxCount(bevel)
        let echo: LabyrinthCount = Self.sphereCount(bead)
        switch kind {
        case .ground:
            return Self.prismCount(4)
        case .route:
            return level.route.count * Self.prismCount(4) + Self.bandCount(ring)
        case .corridors:
            var sum: LabyrinthCount = LabyrinthCount(v: 0, t: 0)
            for j in 0..<level.sentinelCount { sum = sum + Self.prismCount(4) + Self.prismCount(Self.glyphPoints[j]) }
            return sum
        case .door:
            return (isOpen(index, slot) ? 3 : 4) * box
        case .dial:
            let sector: LabyrinthCount = LabyrinthCount(v: 6 * (2 * sectorSteps + 2), t: 8 * sectorSteps + 4)
            return level.loop * sector + (level.locked.contains(index) ? box : echo)
        case .path:
            var boxes: Int = 0
            for shown in truth.readout.ticks where shown.waited { boxes += 1 }
            return boxes * Self.prismCount(4) + (level.horizon + 1 - boxes) * echo
        case .sweep:
            return (level.horizon + 1) * Self.prismCount(Self.glyphPoints[index])
        case .traveler:
            return Self.sphereCount(ball)
        case .sentinel:
            return box + Self.prismCount(Self.glyphPoints[index])
        case .cursor:
            return Self.capsuleCount(arc) + level.gateCount * echo
        case .verdict:
            let contact: Bool = truth.verdict?.contact ?? false
            return contact ? Self.bandCount(4) : (level.hold + 1) * Self.bandCount(ring)
        }
    }

    // MARK: Records

    /// Integers joined by ",".
    static func joined(_ values: [Int]) -> String {
        var parts: [String] = []
        for value in values { parts.append(String(value)) }
        return parts.joined(separator: ",")
    }

    /// Whether `gate` is open in `slot`.
    func isOpen(_ gate: Int, _ slot: Int) -> Bool {
        patterns.gates[gate][slot] == 1
    }

    /// The cells of body `body` (0 the traveler) at ticks 0 … H.
    func cells(_ body: Int) -> [Int] {
        var list: [Int] = []
        for shown in truth.readout.ticks { list.append(shown.cells[body]) }
        return list
    }

    /// The records of part (kind, index) (data model §3).
    func record(_ kind: Kind, _ index: Int) -> String {
        let shown: LabyrinthTick = truth.readout.ticks[tick]
        switch kind {
        case .ground:
            return "\(level.columns),\(level.rows),\(level.horizon)"
        case .route:
            return Self.joined(level.route)
        case .corridors:
            var groups: [String] = []
            for j in 0..<level.sentinelCount {
                groups.append(Self.joined([level.sentinelPivots[j], level.sentinelAxes[j],
                                           level.sentinelAmplitudes[j]]))
            }
            return groups.joined(separator: ";")
        case .door:
            let place: Int = level.gateIndices[index]
            return Self.joined([place, level.route[place], isOpen(index, slot) ? 1 : 0]) + lock(index)
        case .dial:
            var text: String = ""
            for s in 0..<level.loop { text += isOpen(index, s) ? "1" : "0" }
            return text + lock(index)
        case .path:
            var indices: [Int] = []
            var flags: String = ""
            for step in truth.readout.ticks {
                indices.append(step.routeIndex)
                if step.tick > 0 { flags += step.waited ? "1" : "0" }
            }
            return Self.joined(indices) + "|" + flags
        case .sweep:
            return Self.joined(cells(index + 1))
        case .traveler:
            let atExit: Bool = shown.routeIndex == level.route.count - 1
            return Self.joined([shown.routeIndex, level.route[shown.routeIndex]]) + (atExit ? "e" : "")
        case .sentinel:
            let offset: Int = truth.offsets[tick][index]
            return Self.joined([offset, level.sentinelCell(index, offset: offset) ?? -1])
        case .cursor:
            return Self.joined([tick, slot])
        case .verdict:
            return truth.verdict?.text ?? "none"
        }
    }

    /// "l" for a locked gate.
    func lock(_ gate: Int) -> String {
        level.locked.contains(gate) ? "l" : ""
    }

    /// The records text: every part line, the readout line and the judgement line.
    var recordsText: String {
        var text: String = ""
        for part in order { text += "\(part.kind.rawValue) \(part.index) \(record(part.kind, part.index))\n" }
        return text + "readout \(truth.readoutHash)\njudgement \(truth.judgement)\n"
    }

    // MARK: Shapes

    /// The world centre of `cell` at height `y`: X = x − (C − 1) ÷ 2, Z = (R − 1) ÷ 2 − row.
    func centre(_ cell: Int, y: Double) -> Vec3 {
        let x: Double = Double(cell % level.columns) - Double(level.columns - 1) / 2
        let z: Double = Double(level.rows - 1) / 2 - Double(cell / level.columns)
        return Vec3(x, y, z)
    }

    /// The height of tick `t`: 1.60 + 0.25 t.
    static func height(_ t: Int) -> Double {
        1.60 + 0.25 * Double(t)
    }

    /// The axis-aligned prism of half sizes `hx`, `hz` about `centre`.
    static func slab(_ hx: Double, _ hz: Double, depth: Double, centre: Vec3) throws(MeshError) -> Mesh {
        let outline: [Vec2] = [Vec2(-hx, -hz), Vec2(hx, -hz), Vec2(hx, hz), Vec2(-hx, hz)]
        return try Mesh.flatPrism(outline: outline, depth: depth, centre: centre)
    }

    /// The flat glyph prism of `shape`.
    static func glyph(_ shape: Int, _ radius: Double, depth: Double, centre: Vec3) throws(MeshError) -> Mesh {
        let outline: [Vec2] = try MeshOutline.glyphShape(shape, circumradius: radius)
        return try Mesh.flatPrism(outline: outline, depth: depth, centre: centre)
    }

    /// A bevelled box of `size` about `centre`.
    func box(_ size: Vec3, bevel radius: Double, centre: Vec3) throws(MeshError) -> Mesh {
        try Mesh.bevelledBox(size: size, radius: radius, segments: bevel).translated(by: centre)
    }

    /// The verdict band of `segments` segments about `centre`.
    static func band(_ segments: Int, centre: Vec3) throws(MeshError) -> Mesh {
        try Mesh.band(inner: 0.16, outer: 0.21, bottom: -0.03, top: 0.03, segments: segments).translated(by: centre)
    }

    /// The path's bead centres and shapes, ticks 0 … H.
    var pathBeads: (centres: [Vec3], shapes: [BeadShape]) {
        var centres: [Vec3] = []
        var shapes: [BeadShape] = []
        for shown in truth.readout.ticks {
            centres.append(centre(level.route[shown.routeIndex], y: Self.height(shown.tick)))
            shapes.append(shown.waited ? .cube(edge: 0.16, bevel: 0, segments: bevel)
                            : .sphere(radius: 0.10, segments: bead))
        }
        return (centres, shapes)
    }

    /// The pointer centre of `gate`: 0.50 from the door along spoke `slot`, clockwise from −z, at y 1.10.
    func pointer(_ gate: Int) -> Vec3 {
        let door: Vec3 = centre(level.route[level.gateIndices[gate]], y: 0)
        let theta: Double = 2 * Double.pi * Double(slot) / Double(level.loop)
        return Vec3(door.x + 0.50 * sin(theta), 1.10, door.z - 0.50 * cos(theta))
    }

    /// The centre of the contact frame: the shared cell at y_t, or halfway between the traveler's two cells and the
    /// two ticks for a swap.
    func contactCentre(_ verdict: LabyrinthVerdictTruth) -> Vec3 {
        let ticks: [LabyrinthTick] = truth.readout.ticks
        let now: Vec3 = centre(ticks[verdict.tick].cells[0], y: Self.height(verdict.tick))
        guard verdict.swapped else { return now }
        let before: Vec3 = centre(ticks[verdict.tick - 1].cells[0], y: Self.height(verdict.tick - 1))
        return (now + before) * 0.5
    }

    /// The mesh of part (kind, index) from the shared builders and the sizes of contract §3.
    func mesh(_ kind: Kind, _ index: Int) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = []
        switch kind {
        case .ground:
            let hx: Double = Double(level.columns) / 2 + 0.40
            let hz: Double = Double(level.rows) / 2 + 0.40
            return try Self.slab(hx, hz, depth: 0.10, centre: Vec3(0, 0.05, 0))
        case .route:
            for (place, cell) in level.route.enumerated() {
                meshes.append(try Self.glyph(place == 0 ? 3 : 2, place == 0 ? 0.36 : 0.40, depth: 0.04,
                                             centre: centre(cell, y: 0.12)))
            }
            let band: Mesh = try Mesh.band(inner: 0.42, outer: 0.48, bottom: 0.10, top: 0.16, segments: ring)
            meshes.append(band.translated(by: centre(exit, y: 0)))
        case .corridors:
            for j in 0..<level.sentinelCount {
                let half: Double = Double(level.sentinelAmplitudes[j]) + 0.30
                let along: Bool = level.sentinelAxes[j] == 0
                let pivot: Int = level.sentinelPivots[j]
                meshes.append(try Self.slab(along ? half : 0.06, along ? 0.06 : half, depth: 0.02,
                                            centre: centre(pivot, y: 0.11)))
                meshes.append(try Self.glyph(j, 0.20, depth: 0.03, centre: centre(pivot, y: 0.145)))
            }
        case .door:
            let place: Int = level.gateIndices[index]
            let cell: Int = level.route[place]
            let step: Vec3 = centre(cell, y: 0) - centre(level.route[place - 1], y: 0)
            let alongX: Bool = abs(step.x) > 0.5
            func size(_ across: Double, _ height: Double, _ along: Double) -> Vec3 {
                alongX ? Vec3(along, height, across) : Vec3(across, height, along)
            }
            for sign in [-0.36, 0.36] {
                let shift: Vec3 = alongX ? Vec3(0, 0, sign) : Vec3(sign, 0, 0)
                meshes.append(try box(size(0.12, 0.78, 0.12), bevel: 0.02, centre: centre(cell, y: 0.49) + shift))
            }
            meshes.append(try box(size(0.84, 0.10, 0.12), bevel: 0.02, centre: centre(cell, y: 0.95)))
            if !isOpen(index, slot) {
                meshes.append(try box(size(0.56, 0.68, 0.06), bevel: 0.02, centre: centre(cell, y: 0.50)))
            }
        case .dial:
            let cell: Int = level.route[level.gateIndices[index]]
            var heights: [Double] = []
            for s in 0..<level.loop { heights.append(isOpen(index, s) ? 0.18 : 0.06) }
            meshes.append(try Mesh.sectorRing(around: centre(cell, y: 1.02), inner: 0.22, outer: 0.40,
                                              heights: heights, share: 0.8, firstSpoke: 0, steps: sectorSteps))
            if level.locked.contains(index) {
                meshes.append(try box(Vec3(0.16, 0.16, 0.16), bevel: 0.03, centre: centre(cell, y: 1.12)))
            } else {
                meshes.append(try Mesh.sphere(centre: centre(cell, y: 1.12), radius: 0.10, segments: bead))
            }
        case .path:
            let beads: (centres: [Vec3], shapes: [BeadShape]) = pathBeads
            return try Mesh.beads(at: beads.centres, shapes: beads.shapes)
        case .sweep:
            for (t, cell) in cells(index + 1).enumerated() {
                meshes.append(try Self.glyph(index, 0.12, depth: 0.05, centre: centre(cell, y: Self.height(t))))
            }
        case .traveler:
            let cell: Int = truth.readout.ticks[tick].cells[0]
            return try Mesh.sphere(centre: centre(cell, y: 0.40), radius: 0.24, segments: ball)
        case .sentinel:
            let cell: Int = truth.readout.ticks[tick].cells[index + 1]
            meshes.append(try box(Vec3(0.40, 0.40, 0.40), bevel: 0.06, centre: centre(cell, y: 0.36)))
            meshes.append(try Self.glyph(index, 0.14, depth: 0.03, centre: centre(cell, y: 0.585)))
        case .cursor:
            let half: Double = Double(level.columns) / 2 + 0.30
            let front: Double = Double(level.rows) / 2 + 0.30
            let y: Double = Self.height(tick)
            meshes.append(try Mesh.capsule(from: Vec3(-half, y, front), to: Vec3(half, y, front), radius: 0.03,
                                           segments: arc))
            for gate in 0..<level.gateCount {
                meshes.append(try Mesh.sphere(centre: pointer(gate), radius: 0.05, segments: bead))
            }
        case .verdict:
            guard let verdict = truth.verdict else { throw MeshError.invalidInput("no verdict") }
            if verdict.contact { return try Self.band(4, centre: contactCentre(verdict)) }
            for t in verdict.tick...(verdict.tick + level.hold) {
                meshes.append(try Self.band(ring, centre: centre(exit, y: Self.height(t))))
            }
        }
        return try Mesh.merged(meshes)
    }
}

// MARK: - Mesh checks

/// Order-free comparison, closure and extent of meshes.
enum LabyrinthMeshCheck {
    /// The rounded position of `p` mixed into 64 bits (1e-6 grid, its cell borders off the decimal sizes used here).
    static func key(_ p: Vec3) -> UInt64 {
        var hash: UInt64 = 0xCBF2_9CE4_8422_2325
        for value in [p.x, p.y, p.z] {
            let grid: Int64 = Int64((value * 1_000_000 + 0.7137).rounded(.down))
            hash = mix(hash ^ UInt64(bitPattern: grid))
        }
        return hash
    }

    /// A 64-bit finalizer.
    static func mix(_ value: UInt64) -> UInt64 {
        var x: UInt64 = value &+ 0x9E37_79B9_7F4A_7C15
        x = (x ^ (x >> 30)) &* 0xBF58_476D_1CE4_E5B9
        x = (x ^ (x >> 27)) &* 0x94D0_49BB_1331_11EB
        return x ^ (x >> 31)
    }

    /// A sum over the oriented triangles, equal for equal triangle sets in any order and from any first corner.
    static func shape(_ mesh: Mesh) -> UInt64 {
        var keys: [UInt64] = []
        keys.reserveCapacity(mesh.positions.count)
        for p in mesh.positions { keys.append(key(p)) }
        var sum: UInt64 = 0
        var corner: Int = 0
        while corner + 2 < mesh.indices.count {
            let a: UInt64 = keys[Int(mesh.indices[corner])]
            let b: UInt64 = keys[Int(mesh.indices[corner + 1])]
            let c: UInt64 = keys[Int(mesh.indices[corner + 2])]
            sum = sum &+ mix(mix(a &+ mix(b)) &+ mix(b &+ mix(c)) &+ mix(c &+ mix(a)))
            corner += 3
        }
        return sum
    }

    /// The first problem of `mesh` validated with closure required, or nil: valid, closed, 0 boundary edges and 3 T
    /// even, so every welded edge has exactly two triangles.
    static func closureProblem(_ mesh: Mesh) -> String? {
        let report: MeshReport = mesh.validate(requireClosed: true)
        if !report.isValid { return report.problems.first.map { "\($0)" } ?? "\(report.moreProblems) problems" }
        if !report.summary.isClosed || report.summary.boundaryEdges != 0 { return "not closed" }
        if (3 * mesh.triangleCount) % 2 != 0 { return "odd 3 T" }
        return nil
    }

    /// The number of undirected edges between distinct rounded positions.
    static func weldedEdges(_ mesh: Mesh) -> Int {
        var keys: [UInt64] = []
        for p in mesh.positions { keys.append(key(p)) }
        var edges: Set<[UInt64]> = []
        var corner: Int = 0
        while corner + 2 < mesh.indices.count {
            for side in 0..<3 {
                let a: UInt64 = keys[Int(mesh.indices[corner + side])]
                let b: UInt64 = keys[Int(mesh.indices[corner + (side + 1) % 3])]
                edges.insert(a < b ? [a, b] : [b, a])
            }
            corner += 3
        }
        return edges.count
    }

    /// The box of the positions.
    static func box(_ mesh: Mesh) -> (lo: Vec3, hi: Vec3) {
        guard case let .box(lo, hi) = mesh.bounds else { return (.zero, .zero) }
        return (lo, hi)
    }
}

/// The checks of one mesh per part key within one job: a mesh is validated and rebuilt once per (kind, index, records,
/// row), and every later part of that key must equal it bit for bit.
final class LabyrinthMeshMemo {
    /// The checked mesh of one key.
    struct Entry {
        /// The first mesh of the key.
        let mesh: Mesh
        /// The least corner.
        let lo: Vec3
        /// The greatest corner.
        let hi: Vec3
        /// Its problems.
        let problems: [LabyrinthProblem]
    }

    private var entries: [String: Entry] = [:]

    /// The entry of `part`, checked on its first use; `fresh` is true then.
    func entry(_ part: LabyrinthScenePart, _ scene: LabyrinthExpectedScene, shapes: Bool,
               tag: String) -> (entry: Entry, fresh: Bool) {
        let name: String = "\(part.kind.rawValue) \(part.index)"
        let key: String = "\(scene.row) \(name) \(part.records)"
        if let known = entries[key] { return (known, false) }
        var problems: [LabyrinthProblem] = []
        if let open = LabyrinthMeshCheck.closureProblem(part.mesh) {
            problems.append(LabyrinthProblem(topic: .closure, text: "\(tag) \(name): \(open)"))
        }
        if shapes {
            let topic: LabyrinthTopic = LabyrinthInspection.topic(part.kind)
            do throws(MeshError) {
                let expected: Mesh = try scene.mesh(part.kind, part.index)
                if LabyrinthMeshCheck.shape(expected) != LabyrinthMeshCheck.shape(part.mesh) {
                    problems.append(LabyrinthProblem(topic: topic, text: "\(tag) \(name): another shape, box "
                        + "\(LabyrinthMeshCheck.box(part.mesh)), expected \(LabyrinthMeshCheck.box(expected))"))
                }
            } catch {
                problems.append(LabyrinthProblem(topic: topic, text: "\(tag) \(name): not rebuilt: \(error)"))
            }
        }
        let box: (lo: Vec3, hi: Vec3) = LabyrinthMeshCheck.box(part.mesh)
        let made: Entry = Entry(mesh: part.mesh, lo: box.lo, hi: box.hi, problems: problems)
        entries[key] = made
        return (made, true)
    }
}

/// The inspection of one snapshot against the scene written again.
enum LabyrinthInspection {
    /// The topic of a part kind.
    static func topic(_ kind: LabyrinthPartKind) -> LabyrinthTopic {
        switch kind {
        case .ground, .route, .corridors: return .levelOnly
        case .door: return .door
        case .dial: return .dial
        case .path: return .path
        case .sweep: return .sweep
        case .traveler, .sentinel: return .body
        case .cursor: return .cursor
        case .verdict: return .verdict
        }
    }

    /// The colour role of a part kind.
    static func role(_ kind: LabyrinthPartKind) -> LabyrinthColorRole {
        switch kind {
        case .ground: return .ground
        case .route: return .route
        case .corridors: return .corridor
        case .door: return .door
        case .dial: return .dial
        case .path: return .path
        case .sweep: return .sweep
        case .traveler: return .traveler
        case .sentinel: return .sentinel
        case .cursor: return .cursor
        case .verdict: return .verdict
        }
    }

    /// The row of `snapshot`: counts, records, extents and every mismatch. `shapes` rebuilds each new mesh; `sphere`
    /// checks the bounding sphere and the camera.
    static func row(_ snapshot: LabyrinthSceneSnapshot, _ scene: LabyrinthExpectedScene, label: String,
                    shapes: Bool, sphere: Bool, memo: LabyrinthMeshMemo) -> LabyrinthSweepRow {
        let level: TimeLockLabyrinthLevel = scene.level
        var row: LabyrinthSweepRow = LabyrinthSweepRow(id: level.id, label: label, tick: scene.tick,
                                                       tier: snapshot.tier)
        let tag: String = "\(level.id) \(scene.patterns.line) t\(scene.tick) row \(scene.row)"
        var found: [LabyrinthProblem] = []
        func note(_ topic: LabyrinthTopic, _ text: String) {
            found.append(LabyrinthProblem(topic: topic, text: tag + " " + text))
        }
        row.detailRow = snapshot.detailTier
        row.recordsText = snapshot.recordsText
        row.recordsDigest = snapshot.recordsDigest
        row.judgement = snapshot.judgement
        row.verdict = snapshot.verdict
        row.vertexCount = snapshot.vertexCount
        row.drawCalls = snapshot.drawCalls
        row.boundsRadius = snapshot.boundsRadius
        row.lowestY = Double.infinity
        row.highestY = -Double.infinity
        row.bedReach = -Double.infinity
        let order: [(kind: LabyrinthPartKind, index: Int)] = scene.order
        var sameOrder: Bool = snapshot.parts.count == order.count
        for (position, part) in snapshot.parts.enumerated() where position < order.count {
            if part.kind != order[position].kind || part.index != order[position].index { sameOrder = false }
        }
        if !sameOrder { note(.parts, "part order") }
        let halfX: Double = Double(level.columns) / 2 + 0.40
        let halfZ: Double = Double(level.rows) / 2 + 0.40
        for part in snapshot.parts {
            let name: String = "\(part.kind.rawValue) \(part.index)"
            let count: LabyrinthCount = LabyrinthCount(v: part.mesh.positions.count, t: part.mesh.triangleCount)
            row.kinds.append(part.kind)
            row.indices.append(part.index)
            row.counts.append(count)
            row.records.append(part.records)
            guard sameOrder else { continue }
            if part.role != role(part.kind) { note(.parts, "\(name) role \(part.role)") }
            let expected: LabyrinthCount = scene.count(part.kind, part.index)
            if count != expected { note(.counts, "\(name) \(count), expected \(expected)") }
            let record: String = scene.record(part.kind, part.index)
            if part.records != record {
                note(topic(part.kind), "\(name) records \(part.records), expected \(record)")
                note(.records, "\(name) records \(part.records), expected \(record)")
            }
            let known: (entry: LabyrinthMeshMemo.Entry, fresh: Bool) = memo.entry(part, scene, shapes: shapes,
                                                                                  tag: tag)
            if known.fresh {
                found += known.entry.problems
            } else if known.entry.mesh != part.mesh {
                note(topic(part.kind), "\(name) differs from an equal key's mesh")
            }
            let lo: Vec3 = known.entry.lo
            let hi: Vec3 = known.entry.hi
            row.lowestY = min(row.lowestY, lo.y)
            row.highestY = max(row.highestY, hi.y)
            row.bedReach = max(row.bedReach, max(hi.x, -lo.x) - halfX, max(hi.z, -lo.z) - halfZ)
        }
        if snapshot.vertexCount != row.total.v { note(.counts, "vertex count \(snapshot.vertexCount)") }
        if snapshot.drawCalls != snapshot.parts.count { note(.counts, "draw calls \(snapshot.drawCalls)") }
        found += recordProblems(snapshot, scene, tag: tag)
        if sphere {
            var meshes: [Mesh] = []
            for part in snapshot.parts { meshes.append(part.mesh) }
            let bounds: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
            if snapshot.boundsCentre != bounds.centre || snapshot.boundsRadius != bounds.radius {
                note(.bounds, "sphere \(snapshot.boundsCentre) \(snapshot.boundsRadius)")
            }
            let camera: OrbitCamera = SphereFraming.authoredCamera(centre: bounds.centre, radius: bounds.radius)
            if TimeLockLabyrinthSceneCompiler.camera(snapshot) != camera { note(.bounds, "camera") }
        }
        row.problems = found
        return row
    }

    /// The snapshot's own fields, path and sentinel records, verdict, readout, judgement, records text and digest.
    static func recordProblems(_ snapshot: LabyrinthSceneSnapshot, _ scene: LabyrinthExpectedScene,
                               tag: String) -> [LabyrinthProblem] {
        var lines: [String] = []
        let ticks: [LabyrinthTick] = scene.truth.readout.ticks
        var indices: [Int] = []
        var cells: [Int] = []
        var waited: [Bool] = []
        for shown in ticks {
            indices.append(shown.routeIndex)
            cells.append(shown.cells[0])
            if shown.tick > 0 { waited.append(shown.waited) }
        }
        if snapshot.path.indices != indices || snapshot.path.cells != cells || snapshot.path.waited != waited {
            lines.append("path record")
        }
        if snapshot.path.text != scene.record(.path, 0) { lines.append("path text \(snapshot.path.text)") }
        if snapshot.sentinels.count != scene.level.sentinelCount { lines.append("sentinel records") }
        for (j, record) in snapshot.sentinels.enumerated() where j < scene.level.sentinelCount {
            if record.sentinel != j || record.offset != scene.truth.offsets[scene.tick][j]
                || record.cell != ticks[scene.tick].cells[j + 1] || record.text != scene.record(.sentinel, j) {
                lines.append("sentinel record \(j) \(record.text)")
            }
        }
        if snapshot.levelFingerprint != scene.level.fingerprint { lines.append("level fingerprint") }
        if snapshot.patterns != scene.patterns || snapshot.tick != scene.tick { lines.append("patterns or tick") }
        if snapshot.verdict != scene.truth.verdict?.text { lines.append("verdict \(snapshot.verdict ?? "nil")") }
        if snapshot.readout != scene.truth.readoutHash { lines.append("readout \(snapshot.readout)") }
        if snapshot.judgement != scene.truth.judgement { lines.append("judgement \(snapshot.judgement)") }
        let text: String = scene.recordsText
        if snapshot.recordsText != text { lines.append("records text") }
        if snapshot.recordsDigest != TimeLockLabyrinthSceneTests.sha(text) { lines.append("records digest") }
        var found: [LabyrinthProblem] = []
        for line in lines { found.append(LabyrinthProblem(topic: .records, text: tag + " " + line)) }
        return found
    }
}

// MARK: - The shared walks

extension TimeLockLabyrinthSceneTests {
    typealias Compiler = TimeLockLabyrinthSceneCompiler
    typealias Level = TimeLockLabyrinthLevel
    typealias Snapshot = LabyrinthSceneSnapshot
    typealias SceneError = TimeLockLabyrinthSceneError
    typealias Entry = LabyrinthCurriculumEntry
    typealias Run = TimeLockLabyrinthRun
    typealias Fixtures = LabyrinthSceneFixtures

    /// The bundled curriculum, loaded once.
    static let loaded: Result<TimeLockLabyrinthCurriculum, LabyrinthCurriculumError> = {
        do throws(LabyrinthCurriculumError) {
            return .success(try TimeLockLabyrinthCurriculum.load())
        } catch {
            return .failure(error)
        }
    }()

    /// The 100 entries; [] when the catalog does not load (then every count below fails).
    static var entries: [Entry] {
        (try? loaded.get())?.entries ?? []
    }

    /// Per level the start and every pattern set of its witness (462 settings). A toggle that `applied` refuses ends
    /// the walk early.
    static let witnesses: [[LabyrinthPatterns]] = {
        var all: [[LabyrinthPatterns]] = []
        for entry in entries { all.append(walk(entry.level, entry.moves)) }
        return all
    }()

    /// The start patterns of `level` and the pattern set after each of `moves`.
    static func walk(_ level: Level, _ moves: [LabyrinthToggle]) -> [LabyrinthPatterns] {
        var sets: [LabyrinthPatterns] = [level.startPatterns]
        for move in moves {
            guard let next = Run.applied(level, sets[sets.count - 1], move) else { break }
            sets.append(next)
        }
        return sets
    }

    /// The 800 focus scenes in catalog order, start then target, tiers 0 … 3 (row entry · 8 + which · 4 + tier).
    /// Shapes are rebuilt at tier 3. One job per level.
    static let sweep: [LabyrinthSweepRow] = {
        parallel("sweep", count: entries.count) { (index: Int) -> [LabyrinthSweepRow] in
            let entry: Entry = entries[index]
            let memo: LabyrinthMeshMemo = LabyrinthMeshMemo()
            var rows: [LabyrinthSweepRow] = []
            for (label, patterns) in [("start", entry.level.startPatterns), ("target", entry.target)] {
                rows += fourRows(entry.level, patterns, label: label, shapeRows: [3], memo: memo)
            }
            return rows
        }
    }()

    /// Every tick 0 … H of the 200 pattern sets at tier 3 (2,930 scenes), catalog order, start then target, ticks
    /// ascending; one cache per pattern set and one job per pattern set. Shapes are rebuilt for every new key.
    static let tickSweep: [LabyrinthSweepRow] = {
        parallel("tick-sweep", count: entries.count * 2) { (job: Int) -> [LabyrinthSweepRow] in
            let entry: Entry = entries[job / 2]
            let patterns: LabyrinthPatterns = job % 2 == 0 ? entry.level.startPatterns : entry.target
            let label: String = job % 2 == 0 ? "start" : "target"
            let truth: LabyrinthTruth = LabyrinthTruth(entry.level, patterns)
            let cache: LabyrinthSceneCache = LabyrinthSceneCache(level: entry.level)
            let memo: LabyrinthMeshMemo = LabyrinthMeshMemo()
            var rows: [LabyrinthSweepRow] = []
            for tick in 0...entry.level.horizon {
                do throws(SceneError) {
                    let snapshot: Snapshot = try cache.snapshot(patterns: patterns, tick: tick, tier: 3)
                    let scene: LabyrinthExpectedScene = LabyrinthExpectedScene(level: entry.level, patterns: patterns,
                                                                               truth: truth, tick: tick, row: 3)
                    rows.append(LabyrinthInspection.row(snapshot, scene, label: label, shapes: true, sphere: false,
                                                        memo: memo))
                } catch {
                    rows.append(LabyrinthSweepRow(id: entry.level.id, label: label, tick: tick, tier: 3,
                                                  failure: "\(error)"))
                }
            }
            return rows
        }
    }()

    /// The 362 witness toggles at the horizon tick, tier 3, each pattern set compiled fresh; one job per level.
    static let stepRows: [LabyrinthStepRow] = {
        let walks: [[LabyrinthPatterns]] = witnesses
        return parallel("step-rows", count: walks.count) { (index: Int) -> [LabyrinthStepRow] in
            let entry: Entry = entries[index]
            var scenes: [Result<Snapshot, SceneError>] = []
            for patterns in walks[index] {
                scenes.append(outcome(entry.level, patterns, tick: entry.level.horizon, tier: 3))
            }
            var rows: [LabyrinthStepRow] = []
            for step in 0..<entry.moves.count {
                let gate: Int = entry.moves[step].gate
                guard step + 1 < scenes.count, case let .success(a) = scenes[step],
                      case let .success(b) = scenes[step + 1] else {
                    rows.append(LabyrinthStepRow(id: entry.level.id, gate: gate, changed: [], recordsDiffer: false,
                                                 failure: "step \(step) has no scene"))
                    continue
                }
                rows.append(LabyrinthStepRow(id: entry.level.id, gate: gate, changed: changedParts(a, b),
                                             recordsDiffer: a.recordsText != b.recordsText, failure: nil))
            }
            return rows
        }
    }()

    /// The 462 witness settings at their focus ticks on rows 0 … 3 through one cache per level; one job per level.
    static let cacheWalk: [LabyrinthCacheRow] = {
        let walks: [[LabyrinthPatterns]] = witnesses
        return parallel("cache-walk", count: walks.count) { (index: Int) -> [LabyrinthCacheRow] in
            [cacheRow(entries[index].level, walks[index])]
        }
    }()

    /// The cache walk of one level.
    static func cacheRow(_ level: Level, _ walk: [LabyrinthPatterns]) -> LabyrinthCacheRow {
        var row: LabyrinthCacheRow = LabyrinthCacheRow()
        row.model = modelKeys(level, walk)
        let cache: LabyrinthSceneCache = LabyrinthSceneCache(level: level)
        for tier in 0...3 {
            let before: Int = cache.partBuilds
            for patterns in walk {
                let focus: Int = LabyrinthTruth(level, patterns).focus
                do throws(SceneError) {
                    let snapshot: Snapshot = try cache.snapshot(patterns: patterns, tick: focus, tier: tier)
                    if tier == 0 { read(snapshot, level, into: &row) }
                } catch {
                    row.errors.append("\(level.id) \(patterns.line) row \(tier): \(error)")
                }
            }
            row.keys.append(cache.partBuilds - before)
        }
        return row
    }

    /// Adds what `snapshot` shows of the three counterexamples and the largest cached part to `row`.
    static func read(_ snapshot: Snapshot, _ level: Level, into row: inout LabyrinthCacheRow) {
        for part in snapshot.parts {
            switch part.kind {
            case .door, .dial, .path, .traveler, .sentinel: row.largestBytes = max(row.largestBytes, part.mesh.byteSize)
            case .ground, .route, .corridors, .sweep, .cursor, .verdict: break
            }
        }
        let name: String = "\(level.id):\(snapshot.patterns.line)"
        let last: Int = level.route.count - 1
        for t in 1...level.horizon where snapshot.path.waited.count == level.horizon {
            row.readings += 1
            if wrongWait(level, snapshot, t) != snapshot.path.waited[t - 1] {
                row.differ += 1
                if row.firstDiffer.isEmpty { row.firstDiffer = "\(name):t\(t)" }
            }
        }
        guard let verdict = snapshot.verdict, verdict.hasPrefix("caught:") else { return }
        row.caught += 1
        let head: String = String(verdict.prefix { $0 != "@" })
        if head.hasSuffix("s") {
            row.swaps += 1
            if row.firstSwap.isEmpty { row.firstSwap = "\(name):\(head)" }
        }
        let tick: Int = Int(verdict.split(separator: ":")[1]) ?? -1
        if let arrival = snapshot.path.indices.firstIndex(of: last), arrival <= tick, tick <= arrival + level.hold {
            row.onExit += 1
            if row.firstOnExit.isEmpty { row.firstOnExit = "\(name):\(snapshot.judgement)" }
        }
    }

    /// The wait flag of tick `t` by the wrong rule of counterexample 1: the next gate read in slot t mod L.
    static func wrongWait(_ level: Level, _ snapshot: Snapshot, _ t: Int) -> Bool {
        let next: Int = snapshot.path.indices[t - 1] + 1
        guard next < level.route.count, let gate = level.gateIndices.firstIndex(of: next) else { return false }
        return snapshot.patterns.gates[gate][t % level.loop] != 1
    }

    /// The distinct (kind, index, value) keys of `walk` at the focus ticks (data model §4), from the run.
    static func modelKeys(_ level: Level, _ walk: [LabyrinthPatterns]) -> Int {
        var keys: Set<String> = []
        for patterns in walk {
            let truth: LabyrinthTruth = LabyrinthTruth(level, patterns)
            for (gate, slots) in patterns.gates.enumerated() {
                keys.insert("door \(gate) \(slots[truth.focus % level.loop])")
                keys.insert("dial \(gate) \(slots)")
            }
            keys.insert("path \(patterns.line)")
            keys.insert("traveler \(truth.readout.ticks[truth.focus].routeIndex)")
            for (j, offset) in truth.offsets[truth.focus].enumerated() { keys.insert("sentinel \(j) \(offset)") }
        }
        return keys.count
    }

    // MARK: Walk helpers

    /// The rows of `count` jobs run in parallel, joined in job order; the time is printed as a plain line. The workers
    /// are threads of their own: the tests that wait for a shared walk occupy the dispatch pool, and
    /// `concurrentPerform` was then left with its calling thread only.
    static func parallel<Row: Sendable>(_ name: String, count: Int,
                                        _ job: @escaping @Sendable (Int) -> [Row]) -> [Row] {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let box: LabyrinthIndexBox<[Row]> = LabyrinthIndexBox(count: count)
        let next: LabyrinthCounter = LabyrinthCounter()
        let group: DispatchGroup = DispatchGroup()
        for _ in 0..<min(count, ProcessInfo.processInfo.activeProcessorCount) {
            group.enter()
            let worker: Thread = Thread {
                while true {
                    let index: Int = next.take()
                    if index >= count { break }
                    autoreleasepool { box.set(index, job(index)) }
                }
                group.leave()
            }
            worker.stackSize = 8 << 20
            worker.qualityOfService = .userInitiated
            worker.start()
        }
        group.wait()
        var rows: [Row] = []
        for slot in box.all() { rows += slot ?? [] }
        print("scene-tests \(name) rows=\(rows.count) ms=\(String(format: "%.0f", milliseconds(clock.now - started)))")
        return rows
    }

    /// The four tier rows of `patterns` at its focus tick, each compiled fresh; shapes rebuilt on `shapeRows`.
    static func fourRows(_ level: Level, _ patterns: LabyrinthPatterns, label: String, shapeRows: [Int],
                         memo: LabyrinthMeshMemo) -> [LabyrinthSweepRow] {
        let truth: LabyrinthTruth = LabyrinthTruth(level, patterns)
        var rows: [LabyrinthSweepRow] = []
        for tier in 0...3 {
            do throws(SceneError) {
                let snapshot: Snapshot = try Compiler.compile(level, patterns: patterns, tick: truth.focus, tier: tier)
                guard snapshot.detailTier >= 0, snapshot.detailTier <= 3 else {
                    rows.append(LabyrinthSweepRow(id: level.id, label: label, tick: truth.focus, tier: tier,
                                                  failure: "detail row \(snapshot.detailTier)"))
                    continue
                }
                let scene: LabyrinthExpectedScene = LabyrinthExpectedScene(
                    level: level, patterns: patterns, truth: truth, tick: truth.focus, row: snapshot.detailTier)
                rows.append(LabyrinthInspection.row(snapshot, scene, label: label, shapes: shapeRows.contains(tier),
                                                    sphere: true, memo: memo))
            } catch {
                rows.append(LabyrinthSweepRow(id: level.id, label: label, tick: truth.focus, tier: tier,
                                              failure: "\(error)"))
            }
        }
        return rows
    }

    /// The five fixture scenes of contract §5 on four rows with every shape rebuilt: fx-small start, fx-small target
    /// (its solution), cx-swap start, cx-after target (`001`), wide start.
    static let fixtureRows: [[LabyrinthSweepRow]] = {
        guard let small = try? Fixtures.fxSmall(), let swap = try? Fixtures.cxSwap(),
              let after = try? Fixtures.cxAfter(), let wide = try? Fixtures.wide() else { return [] }
        let levels: [Level] = [small, small, swap, after, wide]
        let sets: [LabyrinthPatterns] = [small.startPatterns, Fixtures.fxSolution, swap.startPatterns,
                                         Fixtures.cxAfterSolution, wide.startPatterns]
        let labels: [String] = ["start", "target", "start", "target", "start"]
        return parallel("fixtures", count: levels.count) { (index: Int) -> [[LabyrinthSweepRow]] in
            [fourRows(levels[index], sets[index], label: labels[index], shapeRows: [0, 1, 2, 3],
                      memo: LabyrinthMeshMemo())]
        }
    }()

    /// The scene of a fresh `compile`, or its error.
    static func outcome(_ level: Level, _ patterns: LabyrinthPatterns, tick: Int,
                        tier: Int) -> Result<Snapshot, SceneError> {
        do throws(SceneError) {
            return .success(try Compiler.compile(level, patterns: patterns, tick: tick, tier: tier))
        } catch {
            return .failure(error)
        }
    }

    /// The part (kind, index) of `snapshot`, or nil.
    static func part(_ snapshot: Snapshot, _ kind: LabyrinthPartKind, _ index: Int = 0) -> LabyrinthScenePart? {
        for part in snapshot.parts where part.kind == kind && part.index == index { return part }
        return nil
    }

    /// "<kind> <index>" of every part absent from one scene or with another mesh or records.
    static func changedParts(_ a: Snapshot, _ b: Snapshot) -> [String] {
        var changed: [String] = []
        for old in a.parts {
            let new: LabyrinthScenePart? = part(b, old.kind, old.index)
            if new?.mesh != old.mesh || new?.records != old.records {
                changed.append("\(old.kind.rawValue) \(old.index)")
            }
        }
        for new in b.parts where part(a, new.kind, new.index) == nil {
            changed.append("\(new.kind.rawValue) \(new.index)")
        }
        return changed
    }

    /// The four tier rows of entry `index`, start (0) or target (1), or nil when the sweep is short.
    static func focusRows(_ index: Int, _ which: Int) -> [LabyrinthSweepRow]? {
        let first: Int = index * 8 + which * 4
        guard first + 3 < sweep.count else { return nil }
        return Array(sweep[first..<(first + 4)])
    }

    /// The mismatch texts of `topics` over `rows`, compile failures included.
    static func problems(_ rows: [LabyrinthSweepRow], _ topics: [LabyrinthTopic]) -> [String] {
        var lines: [String] = []
        for row in rows {
            if let failure = row.failure { lines.append("\(row.id) \(row.label) t\(row.tick): \(failure)") }
            for problem in row.problems where topics.contains(problem.topic) { lines.append(problem.text) }
        }
        return lines
    }

    /// A duration in milliseconds.
    static func milliseconds(_ duration: Duration) -> Double {
        let parts: (seconds: Int64, attoseconds: Int64) = duration.components
        return Double(parts.seconds) * 1_000 + Double(parts.attoseconds) / 1e15
    }

    /// SHA-256 hex of `text`.
    static func sha(_ text: String) -> String {
        StableHash.sha256Hex(Array(text.utf8))
    }

    /// Whether two points agree within 1e-9 on every axis.
    static func near(_ a: Vec3, _ b: Vec3) -> Bool {
        abs(a.x - b.x) <= 1e-9 && abs(a.y - b.y) <= 1e-9 && abs(a.z - b.z) <= 1e-9
    }

    // MARK: The promised probe lines (contract §5)

    /// The kind letters of a row: g, r, c, d<k>, l<k>, p, w<j>, t, s<j>, u, v.
    static func letters(_ row: LabyrinthSweepRow) -> String {
        let letter: [LabyrinthPartKind: String] = [
            .ground: "g", .route: "r", .corridors: "c", .door: "d", .dial: "l", .path: "p", .sweep: "w",
            .traveler: "t", .sentinel: "s", .cursor: "u", .verdict: "v",
        ]
        var list: [String] = []
        for (position, kind) in row.kinds.enumerated() {
            let indexed: Bool = kind == .door || kind == .dial || kind == .sweep || kind == .sentinel
            list.append((letter[kind] ?? "?") + (indexed ? String(row.indices[position]) : ""))
        }
        return list.joined(separator: ",")
    }

    /// The `scene` line of four tier rows.
    static func sceneLine(_ four: [LabyrinthSweepRow]) -> String {
        var v: [Int] = []
        var t: [Int] = []
        for row in four {
            v.append(row.vertexCount)
            t.append(row.total.t)
        }
        let first: LabyrinthSweepRow = four[0]
        return "PROBE scene \(first.id) \(first.label) tick=\(first.tick) kinds=\(letters(first)) "
            + "v0..v3=\(LabyrinthExpectedScene.joined(v)) t0..t3=\(LabyrinthExpectedScene.joined(t)) "
            + "records=\(first.recordsDigest.prefix(16)) judgement=\(first.judgement)"
    }

    /// The 343 promised lines in the model's order, built once from the walks. A thrown error becomes an extra
    /// `PROBE error` line, so the count check fails.
    static let promisedProbeLines: [String] = {
        var lines: [String] = pieceLines() + sceneLines()
        let walk: [LabyrinthCacheRow] = cacheWalk
        for index in pinnedIndices {
            guard let four = focusRows(index, 1), index < walk.count else { continue }
            lines.append("PROBE still_scene \(four[0].id) parts=\(four[0].kinds.count) vertices=\(four[0].vertexCount) "
                + "keys=\(walk[index].keys[0]) witness-steps=\(entries[index].moves.count)")
        }
        lines += counterexampleLines(walk)
        lines += cacheLines(walk)
        lines.append(stepsLine())
        lines += closingLines(walk)
        return lines
    }()

    /// The four `piece` and the four `rules_bound` lines through the compiler's two seams.
    static func pieceLines() -> [String] {
        var lines: [String] = []
        for row in 0...3 {
            do throws(SceneError) {
                var line: String = "PROBE piece row=\(row)"
                for piece in try Compiler.pieceMeshes(row: row) {
                    line += " \(piece.name)=\(piece.mesh.positions.count)/\(piece.mesh.triangleCount)"
                }
                lines.append(line)
            } catch {
                lines.append("PROBE error piece row=\(row) \(error)")
            }
        }
        for row in 0...3 {
            do throws(SceneError) {
                let parts: [LabyrinthScenePart] = try Compiler.rulesBoundParts(row: row)
                var v: Int = 0
                var t: Int = 0
                var largest: Int = 0
                for part in parts {
                    v += part.mesh.positions.count
                    t += part.mesh.triangleCount
                    largest = max(largest, part.mesh.positions.count)
                }
                lines.append("PROBE rules_bound row=\(row) vertices=\(v) triangles=\(t) parts=\(parts.count) "
                    + "largest=\(largest)")
            } catch {
                lines.append("PROBE error rules_bound row=\(row) \(error)")
            }
        }
        return lines
    }

    /// The 205 `scene` lines, then `rows_sum`, `largest` and `least` over the 200 curriculum scenes.
    static func sceneLines() -> [String] {
        var lines: [String] = []
        var sums: [Int] = [0, 0, 0, 0]
        var largest: [(v: Int, name: String)] = Array(repeating: (-1, ""), count: 4)
        var least: [(v: Int, name: String)] = Array(repeating: (Int.max, ""), count: 4)
        for index in 0..<entries.count {
            for which in 0...1 {
                guard let four = focusRows(index, which) else { continue }
                lines.append(sceneLine(four))
                for tier in 0...3 {
                    let v: Int = four[tier].vertexCount
                    let name: String = "\(four[tier].id) \(four[tier].label)"
                    sums[tier] += v
                    if v > largest[tier].v { largest[tier] = (v, name) }
                    if v < least[tier].v { least[tier] = (v, name) }
                }
            }
        }
        for four in fixtureRows { lines.append(sceneLine(four)) }
        for row in 0...3 { lines.append("PROBE rows_sum row=\(row) vertices=\(sums[row])") }
        for row in 0...3 { lines.append("PROBE largest row=\(row) \(largest[row].name) vertices=\(largest[row].v)") }
        for row in 0...3 { lines.append("PROBE least row=\(row) \(least[row].name) vertices=\(least[row].v)") }
        return lines
    }

    /// The sum of the cache rows' counterexample counts; the first names in catalog order.
    static func counterexampleTotals(_ walk: [LabyrinthCacheRow]) -> LabyrinthCacheRow {
        var sum: LabyrinthCacheRow = LabyrinthCacheRow()
        for row in walk {
            sum.readings += row.readings
            sum.differ += row.differ
            sum.caught += row.caught
            sum.swaps += row.swaps
            sum.onExit += row.onExit
            sum.largestBytes = max(sum.largestBytes, row.largestBytes)
            if sum.firstDiffer.isEmpty { sum.firstDiffer = row.firstDiffer }
            if sum.firstSwap.isEmpty { sum.firstSwap = row.firstSwap }
            if sum.firstOnExit.isEmpty { sum.firstOnExit = row.firstOnExit }
        }
        return sum
    }

    /// The three `counterexample` lines.
    static func counterexampleLines(_ walk: [LabyrinthCacheRow]) -> [String] {
        let sum: LabyrinthCacheRow = counterexampleTotals(walk)
        return ["PROBE counterexample cx1 readings=\(sum.readings) differ=\(sum.differ) first=\(sum.firstDiffer)",
                "PROBE counterexample cx2 caught=\(sum.caught) swaps=\(sum.swaps) first=\(sum.firstSwap)",
                "PROBE counterexample cx3 caught=\(sum.caught) on-exit=\(sum.onExit) first=\(sum.firstOnExit)"]
    }

    /// The 101 `cache_keys` lines (row 0); a row with another number or an error adds a `PROBE error cache_keys` line.
    static func cacheLines(_ walk: [LabyrinthCacheRow]) -> [String] {
        var lines: [String] = []
        var total: Int = 0
        for (index, row) in walk.enumerated() {
            let id: String = entries[index].level.id
            for error in row.errors { lines.append("PROBE error cache_keys \(error)") }
            if row.keys != Array(repeating: row.model, count: 4) {
                lines.append("PROBE error cache_keys \(id) rows \(row.keys) model \(row.model)")
            }
            lines.append("PROBE cache_keys \(id) \(row.keys[0])")
            total += row.keys[0]
        }
        lines.append("PROBE cache_keys total \(total)")
        return lines
    }

    /// The changes of the 362 toggles by kind: dial, path, verdict, traveler, door of the toggled gate, and other.
    static func stepTotals() -> [Int] {
        var totals: [Int] = [0, 0, 0, 0, 0, 0]
        for row in stepRows {
            if row.failure != nil { totals[5] += 1 }
            let names: [String] = ["dial \(row.gate)", "path 0", "verdict 0", "traveler 0", "door \(row.gate)"]
            for name in row.changed { totals[names.firstIndex(of: name) ?? 5] += 1 }
        }
        return totals
    }

    /// The `steps` line.
    static func stepsLine() -> String {
        let n: [Int] = stepTotals()
        return "PROBE steps total=\(stepRows.count) dial=\(n[0]) path=\(n[1]) verdict=\(n[2]) traveler=\(n[3]) "
            + "door=\(n[4]) other=\(n[5])"
    }

    /// The last eight lines: every_tick, verdicts, bounds, gaps, memory and the three digests.
    static func closingLines(_ walk: [LabyrinthCacheRow]) -> [String] {
        var lines: [String] = []
        var largest: Int = 0
        for row in tickSweep { largest = max(largest, row.vertexCount) }
        lines.append("PROBE every_tick scenes=\(tickSweep.count) largest-row3=\(largest)")
        var verdicts: Int = 0
        var scenes: Int = 0
        var lowest: Double = Double.infinity
        var highest: Double = -Double.infinity
        var least: Double = Double.infinity
        var most: Double = -Double.infinity
        for row in sweep where row.tier == 0 {
            scenes += 1
            if row.kinds.last == .verdict { verdicts += 1 }
            lowest = min(lowest, row.lowestY)
            highest = max(highest, row.highestY)
            least = min(least, row.boundsRadius)
            most = max(most, row.boundsRadius)
        }
        lines.append("PROBE verdicts parts=\(verdicts) of=\(scenes)")
        lines.append("PROBE bounds lowest-y=\(String(format: "%.2f", lowest)) "
            + "highest-y=\(String(format: "%.2f", highest)) radius-min=\(String(format: "%.3f", least)) "
            + "radius-max=\(String(format: "%.3f", most))")
        lines.append(gapsLine())
        lines.append(memoryLine(largestPart: counterexampleTotals(walk).largestBytes))
        lines.append("PROBE records_digest \(sha(recordTexts()))")
        lines.append("PROBE counts_digest \(sha(countsText()))")
        lines.append("PROBE echo_stack paths=\(scenes) digest=\(sha(echoText()))")
        return lines
    }

    /// The `gaps` line: the free space between the shapes merged into one part, from the sizes of contract §3.
    static func gapsLine() -> String {
        let square: Double = 0.40 / 2.0.squareRoot()
        let pitch: Double = 0.25
        let gaps: [(name: String, digits: Int, value: Double)] = [
            ("echo", 2, pitch - 2 * 0.10), ("sweep", 2, pitch - 0.05), ("tile", 4, 1 - 2 * square),
            ("entry-tile", 4, 1 - 0.36 - square), ("exit-ring", 4, 0.42 - 0.40), ("panel", 2, 0.30 - 0.28),
            ("lintel", 2, 0.90 - 0.88), ("hub", 4, 0.22 - 0.08 * 2.0.squareRoot()), ("badge", 2, 0.13 - 0.12),
            ("tag", 2, 0.57 - 0.56), ("rings", 2, pitch - 2 * 0.03),
            ("pointer-below-capsule", 2, (1.60 - 0.03) - (1.10 + 0.05)),
        ]
        var line: String = "PROBE gaps"
        for gap in gaps { line += " \(gap.name)=\(String(format: "%.\(gap.digits)f", gap.value))" }
        return line
    }

    /// The `memory` line: the rules bound at 64 CPU and 24 GPU bytes per vertex and 12 per triangle, the largest cached
    /// curriculum part, and the largest cached part of the rules (a path of 121 spheres) by `Mesh.byteSize`.
    static func memoryLine(largestPart: Int) -> String {
        do throws(SceneError) {
            var v: Int = 0
            var t: Int = 0
            var path: Int = 0
            for part in try Compiler.rulesBoundParts(row: 0) {
                v += part.mesh.positions.count
                t += part.mesh.triangleCount
                if part.kind == .path { path = part.mesh.byteSize }
            }
            return "PROBE memory bound-cpu=\(64 * v + 12 * t) bound-gpu=\(24 * v + 12 * t) "
                + "largest-part-bytes=\(largestPart) bound-part-bytes=\(path)"
        } catch {
            return "PROBE error memory \(error)"
        }
    }

    /// The records texts of the 200 focus scenes in catalog order, start before target.
    static func recordTexts() -> String {
        var text: String = ""
        for row in sweep where row.tier == 0 { text += row.recordsText }
        return text
    }

    /// Per focus scene "<id> <label> <kinds> <v t per row>\n".
    static func countsText() -> String {
        var text: String = ""
        for index in 0..<entries.count {
            for which in 0...1 {
                guard let four = focusRows(index, which) else { continue }
                text += "\(four[0].id) \(four[0].label) \(letters(four[0]))"
                for row in four { text += " \(row.total.v) \(row.total.t)" }
                text += "\n"
            }
        }
        return text
    }

    /// Per focus scene "<id> <label> <wait flags of ticks 0 … H> <v t of the path per row>\n".
    static func echoText() -> String {
        var text: String = ""
        for index in 0..<entries.count {
            for which in 0...1 {
                guard let four = focusRows(index, which) else { continue }
                let flags: Substring = four[0].record(.path).split(separator: "|").last ?? ""
                text += "\(four[0].id) \(four[0].label) 0\(flags)"
                for row in four {
                    let count: LabyrinthCount = row.count(.path) ?? LabyrinthCount(v: 0, t: 0)
                    text += " \(count.v) \(count.t)"
                }
                text += "\n"
            }
        }
        return text
    }
}
