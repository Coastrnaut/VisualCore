// PendulumTimeglassSceneTests — feature R03-G19-04 T-R03G1904-011, 013, 015 and 017 (agent C) (FR-R03G1904-001 …
// 012; SC-R03G1904-001 … 005, 007, 008; spec US1 … US4, edge cases and counterexamples 1 … 3; research D1 … D14;
// contracts/scene.md §3, §5, §6). The 100 curriculum levels are loaded once (`PendulumTimeglassCurriculum.load()`),
// and three shared walks are computed once per process, in parallel, each result stored at its index:
// - `sweep`: the 800 focus scenes (100 levels × start and target × tiers 0 … 3) compiled with
//   `PendulumTimeglassSceneCompiler.compile` into `TimeglassSweepRow`s (counts, closure results, extremes, records,
//   digests and the mismatch lines of one inspection per scene; no mesh is kept, research D12);
// - `tickSweep`: every tick 0 … H of the 200 start and target schedules at tier 3 (1,548 scenes);
// - `stepRows`: the 366 witness steps at the window's first tick, row 0 (analyze A1).
// `promisedProbeLines` (the 342 phase-2 probe lines of contract §5) is computed once per process from the sweep, the
// fixtures, `pieceMeshes`, `rulesBoundParts`, `stepRows` and one `TimeglassSceneCache` per level over its witness
// settings at their focus ticks, row 0 (the 1,795-key cache walk, in parallel per level); it is shared with the
// phase-2 probe, which prints it and never walks again.
//
// Checked independently of the compiler, against layout, counts, records and shapes written again here from the
// spec's formulas (spec clarifications 1 … 5, research D1 … D4):
// - X(x) = x − (W − 1) ÷ 2, z_t = 0.20 − 0.5 t, present plane z 1.0, dials at z 2.40, dial k at X_k = k − (n − 1) ÷ 2.
// - Counts (vertices / triangles) per detail row 0 … 3 (research D2): bed 24 / 12; bevelled box 380 / 588, 212 / 300,
//   212 / 300, 92 / 108; free bob 145 / 264, 101 / 180, 65 / 112, 37 / 60; capsule 44 / 72, 44 / 72, 22 / 32,
//   22 / 32; shadow 52 / 96, 40 / 72, 28 / 48, 20 / 32; synced ring 125 / 192, 95 / 144, 65 / 96, 45 / 64; contact
//   frame 25 / 32; one dial sector 84 / 52, 60 / 36, 48 / 28, 36 / 20; echo sphere and dial pointer 37 / 60, 37 / 60,
//   17 / 24, 17 / 24; echo box 24 / 12; glyph 0 … 3 72 / 44, 18 / 8, 24 / 12, 24 / 12.
// - Shapes (research D2), rebuilt here from the shared builders at tier 3 on every sweep scene, on every tick scene
//   and on every row of the fixtures, and compared within 1e-9 (indices exactly).
// - Records (research D3) written again from `PendulumTimeglassRun.readout`, `physicalJudge`, `judge` and
//   `readoutHash`; the verdict from `physicalJudge` only, the held flag of tick t from `TimeglassTick.held` (slot
//   (t − 1) mod L).
// Every expected number is the g1904 model's (`.autonomy/private/lead-scripts/g1904`: `run_all.py`, prediction digest
// a99cf75d…; `derive.py`, derived digest f1a6d69d…), never the Swift output.
//
// Replay (spec §Replay strategy, research D14): `replayGivesOneDigestPerSchedule` compiles the 29-schedule subset (the
// five still levels' witnesses, 25 schedules, and fx-small's three-toggle path, 4) twice at tier 3; the other 441
// schedules are bounded by research D14's arithmetic: every schedule comes from the same `PendulumTimeglassRun.applied`
// (checked on all 366 steps), `compile` is a pure function of level, schedule, tick and row, the counts and records
// of all 800 start and target scenes are pinned by the sweep's two digests, and the cache walk compiles every witness
// setting once (1,795 keys).
//
// The five scene digests follow the RECORD rule (tasks.md §RECORD rule, research D11): `pinnedDigests` holds the
// values printed by two agreeing host runs; `digestsArePinned` prints `PROBE scene-digest <id> <hex>` and compares a
// digest with its pin through the non-failing helper `checkDigest` whenever the pin is not "RECORD";
// `PendulumTimeglassPinSetTests` fails while any pin reads "RECORD". `probeCompileTimeOfTheLargestLevel` prints
// `PROBE scene-compile-ms pt-093 <ms>` (never asserted). `pinnedDigests`, `pinnedIndices` and
// `probeCompileTimeOfTheLargestLevel` never read `sweep`, `tickSweep` or `promisedProbeLines`. These two are the only
// PROBE lines of this suite; the shared walks' times are printed as plain lines.
//
// Explicit types, plain loops, no time assertion, no closure literals in arrays, no random draw.
import Dispatch
import Foundation
import PendulumTimeglassCore
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import PendulumTimeglassScene

// MARK: - Fixtures

/// The literal levels of the scene tests (tasks.md §Fixtures): five of R03-G19-01's fixed levels, copied from
/// `PendulumTimeglassTestFixtures.swift` (`TimeglassFixtures`, :57, :69, :86, :111, :127) with their pinned
/// fingerprints (`PendulumTimeglassLevelTests.swift:33`, `:34`, `:36`, `:39`, `:41`), fx-small's solution (:64) and
/// cx-after's solution `1|0`.
///
/// Every member is deterministic; cost O(pendulums · loop) per level plus the level's own checks (one run).
enum TimeglassSceneFixtures {
    /// The five fixture ids → R03-G19-01's pinned fingerprints (PendulumTimeglassLevelTests.swift:33, :34, :36, :39,
    /// :41).
    static let fingerprints: [String: String] = [
        "r03-g19-fx-small": "77b8c7de9a28d9bce8f18350e67044e06102a00072161d52a148bbb865120e08",
        "r03-g19-cx-swap": "4e8834b28af2b0d4893351ea798033f171f85f564f294cffa67fced8ee6ff3d4",
        "r03-g19-cx-after": "0c28c0cf691f768b8483e6ff4859ccafffdd434f8c81b35158ea053cb55007fb",
        "r03-g19-locked": "d29b32c114b684bafbd53100a9f20a6c8bab4dabcf46517a88ae109c5f6cad17",
        "r03-g19-wide": "161a101f0c14cde2a5eea3c6922d3b518aa3fc60063e3f5c66116c8d388e349a",
    ]

    /// r03-g19-fx-small (fixtures :57): width 11, loop 4, horizon 16, window 8 … 16; start contact:6:0,1.
    static func fxSmall() throws(PendulumTimeglassError) -> PendulumTimeglassLevel {
        try PendulumTimeglassLevel(id: "r03-g19-fx-small", width: 11, pivots: [7, 5, 9], amplitudes: [2, 1, 1],
                                   offsets: [0, 0, -1], directions: [1, -1, 1], marks: [8, 4, 10], loop: 4,
                                   startHolds: [[], [], [], []], horizon: 16, window: [8, 16], budget: 6)
    }

    /// r03-g19-cx-swap (fixtures :69): width 6, loop 2, horizon 7, window 4 … 7; `certifiedImpossible`; the start
    /// swaps bobs 0 and 1 between ticks 2 and 3.
    static func cxSwap() throws(PendulumTimeglassError) -> PendulumTimeglassLevel {
        try PendulumTimeglassLevel(id: "r03-g19-cx-swap", width: 6, pivots: [3, 2], amplitudes: [2, 2],
                                   offsets: [0, 2], directions: [-1, -1], marks: [2, 1], loop: 2,
                                   startHolds: [[], []], horizon: 7, window: [4, 7], budget: 4,
                                   certifiedImpossible: true)
    }

    /// r03-g19-cx-after (fixtures :86): width 6, loop 2, horizon 6, window 3 … 6; only `1|0` synchronizes.
    static func cxAfter() throws(PendulumTimeglassError) -> PendulumTimeglassLevel {
        try PendulumTimeglassLevel(id: "r03-g19-cx-after", width: 6, pivots: [3, 2], amplitudes: [1, 1],
                                   offsets: [-1, -1], directions: [1, 1], marks: [4, 2], loop: 2,
                                   startHolds: [[], []], horizon: 6, window: [3, 6], budget: 4)
    }

    /// r03-g19-locked (fixtures :111): width 11, loop 3, horizon 18, window 6 … 18; pendulum 1 locked in slot 0.
    static func locked() throws(PendulumTimeglassError) -> PendulumTimeglassLevel {
        try PendulumTimeglassLevel(id: "r03-g19-locked", width: 11, pivots: [2, 6, 9], amplitudes: [2, 1, 1],
                                   offsets: [0, 1, 0], directions: [1, -1, -1], marks: [0, 5, 10], loop: 3,
                                   startHolds: [[1], [], []], locked: [1], horizon: 18, window: [6, 18], budget: 5)
    }

    /// r03-g19-wide (fixtures :127): every maximum at once (width 24, loop 8, horizon 120, budget 40).
    static func wide() throws(PendulumTimeglassError) -> PendulumTimeglassLevel {
        try PendulumTimeglassLevel(id: "r03-g19-wide", width: 24, pivots: [3, 11, 20], amplitudes: [3, 4, 3],
                                   offsets: [0, -4, 1], directions: [1, 1, -1], marks: [0, 15, 23], loop: 8,
                                   startHolds: [[], [], [], [], [], [], [], []], horizon: 120, window: [60, 120],
                                   budget: 40)
    }

    /// fx-small's only synchronizing schedule "-|-|2|1,2" (fixtures :64).
    static let fxSolution: TimeglassSchedule = schedule([[], [], [2], [1, 2]])

    /// cx-after's synchronizing schedule "1|0": pendulum 1 held in slot 0, pendulum 0 in slot 1.
    static let cxAfterSolution: TimeglassSchedule = schedule([[1], [0]])

    /// The schedule of `holds`. Cost: O(slots).
    static func schedule(_ holds: [[Int]]) -> TimeglassSchedule {
        TimeglassSchedule(holds: holds)
    }
}

// MARK: - Rows

/// The mismatch lines of one inspection of a snapshot, by check (empty when the scene is as the spec says).
struct TimeglassSceneInspection: Sendable {
    /// Part keys, order, roles, per-part counts against the builders' formulas, totals and draw calls.
    var keys: [String] = []
    /// Ground, frame, marks and window: records and shapes; the target's level-only meshes against the start's.
    var levelOnly: [String] = []
    /// Dial parts: records and shapes.
    var dials: [String] = []
    /// Echoes parts and echo records: records and shapes.
    var echoes: [String] = []
    /// Pendulum parts and pendulum records: records and shapes.
    var pendulums: [String] = []
    /// The cursor part: records and shapes.
    var cursor: [String] = []
    /// The verdict part: presence, records and shapes.
    var verdict: [String] = []
    /// The snapshot's fields, readout line, judgement, records text and records digest.
    var records: [String] = []
    /// The bounding sphere and the camera.
    var bounds: [String] = []
    /// Tick scenes: the parts other than the cursor and the pendulums against the schedule's tick-0 scene.
    var ticks: [String] = []

    /// Every mismatch line.
    var all: [String] { keys + levelOnly + dials + echoes + pendulums + cursor + verdict + records + bounds + ticks }
}

/// What one compiled scene showed, without its meshes (research D12): one row per (level, schedule, tick, tier).
/// Shared by the scene suite and the phase-2 probe (contract §6).
struct TimeglassSweepRow: Sendable {
    /// The level id ("pt-001" … "pt-100", or a fixture id).
    let id: String
    /// "start" or "target".
    let label: String
    /// The schedule's line.
    let line: String
    /// The shown tick.
    let tick: Int
    /// The requested tier, 0 … 3.
    let tier: Int
    /// The detail row used (`detailTier`), or −1 when the compile failed.
    let detailRow: Int
    /// The compile error, or nil.
    let failure: String?
    /// The part kinds in order.
    let kinds: [TimeglassPartKind]
    /// The part indices in order.
    let indices: [Int]
    /// The vertices of every part, in order.
    let vertices: [Int]
    /// The triangles of every part, in order.
    let triangles: [Int]
    /// Per part: nil when the mesh validates closed with no problem (or an equal key of the same job was already
    /// validated), else the first problem.
    let closure: [String?]
    /// The records text of every part, in order.
    let records: [String]
    /// The snapshot's records text (research D3).
    let recordsText: String
    /// The judgement text.
    let judgement: String
    /// The verdict record, or nil.
    let verdict: String?
    /// The snapshot's vertex count.
    let vertexCount: Int
    /// The snapshot's draw-call count.
    let drawCalls: Int
    /// The snapshot's records digest.
    let recordsDigest: String
    /// The snapshot's scene digest at tier 3; empty at tiers 0 … 2.
    let digest: String
    /// The least y over every part.
    let lowestY: Double
    /// The greatest y over every part.
    let highestY: Double
    /// The greatest distance of a vertex past the bed's plan rectangle (≤ 0 inside).
    let bedReach: Double
    /// The bounding sphere's radius.
    let boundsRadius: Double
    /// The vertices and triangles of the four level-only parts together.
    let levelOnlyCounts: [Int]
    /// The greatest `Mesh.byteSize` of a dial, echoes or pendulum part (the cached kinds).
    let largestCachedBytes: Int
    /// The inspection of the snapshot.
    let inspection: TimeglassSceneInspection

    /// The sum of the part triangles.
    var triangleCount: Int {
        var total: Int = 0
        for t in triangles { total += t }
        return total
    }
}

/// One witness step at the window's first tick, row 0 (analyze A1): the toggled pendulum, the "<kind> <index>" names
/// of the parts that differ (present in one scene only, or with a different mesh or records), in scene order, and
/// whether the records texts differ.
struct TimeglassStepRow: Sendable {
    /// The level id.
    let id: String
    /// The step, 1 … moves.
    let step: Int
    /// The toggled pendulum.
    let pendulum: Int
    /// The parts that differ, in scene order.
    let changed: [String]
    /// Whether the records texts differ.
    let recordsDiffer: Bool
    /// A compile error of either side, or nil.
    let failure: String?
}

/// What the test knows of a schedule without the compiler: the readout, the judgements, the readout line, the
/// slot-flag masks and the verdict.
struct TimeglassSceneTruth: Sendable {
    /// `PendulumTimeglassRun.readout`.
    let readout: TimeglassReadout
    /// `PendulumTimeglassRun.physicalJudge`.
    let physical: TimeglassJudgement
    /// `PendulumTimeglassRun.judge(…).canonicalText`.
    let judgement: String
    /// `PendulumTimeglassRun.readoutHash`.
    let readoutHash: String
    /// Per pendulum the slot-flag mask (bit s when slot s holds it).
    let masks: [Int]
    /// The verdict, or nil for `unsynced`.
    let verdict: TimeglassVerdictTruth?
}

/// The verdict written again from `physicalJudge` and the readout's tick (research D2, D4).
struct TimeglassVerdictTruth: Sendable, Equatable {
    /// "synced:<t>" or "contact:<t>:<i>,<j>[s]@<S>".
    let text: String
    /// The synchronizing or contact tick.
    let tick: Int
    /// Whether it is a contact.
    let contact: Bool
    /// x_i(t) + x_j(t) for a contact, else 0.
    let sum: Int
    /// Whether the contact is a swap.
    let swapped: Bool
}

/// Vertices and triangles of a shape.
struct TimeglassCount: Sendable, Equatable {
    /// Vertices.
    let v: Int
    /// Triangles.
    let t: Int

    /// The componentwise sum.
    static func + (a: TimeglassCount, b: TimeglassCount) -> TimeglassCount {
        TimeglassCount(v: a.v + b.v, t: a.t + b.t)
    }

    /// `k` copies.
    static func * (k: Int, a: TimeglassCount) -> TimeglassCount {
        TimeglassCount(v: k * a.v, t: k * a.t)
    }
}

/// The detail of one row written again (research D6): bevel, sphere, capsule, ring, sector-arc and echo segments.
struct TimeglassDetailRow: Sendable {
    /// Bevel segments (beam, rails, locked bobs).
    let bevel: Int
    /// Sphere segments of the free bobs.
    let sphere: Int
    /// Arc steps of the rods and the cursor.
    let capsule: Int
    /// Segments of the shadows and synced rings.
    let ring: Int
    /// Arc steps per dial sector.
    let arc: Int
    /// Sphere segments of the moving echoes and the dial pointers.
    let echo: Int
}

/// Values written by index from worker threads under a lock (each result at its index, never in completion order).
final class TimeglassIndexBox<Value: Sendable>: @unchecked Sendable {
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

/// Lines collected from worker threads under a lock (order of arrival; used for mismatch lists only).
final class TimeglassLineBox: @unchecked Sendable {
    private let lock: NSLock = NSLock()
    private var lines: [String] = []

    /// Appends `line`.
    func add(_ line: String) {
        lock.lock()
        lines.append(line)
        lock.unlock()
    }

    /// The lines so far.
    func all() -> [String] {
        lock.lock()
        defer { lock.unlock() }
        return lines
    }
}

// MARK: - The scene suite

/// The scene compiler tests of Pendulum Timeglass (R03-G19-04): counts, layout, parts, records, tier budgets,
/// closure, edge levels, pinned digests, the replay subset, the cache, the refusals and the promised probe lines.
@Suite("PendulumTimeglassScene") struct PendulumTimeglassSceneTests {
    typealias Compiler = PendulumTimeglassSceneCompiler
    typealias Level = PendulumTimeglassLevel
    typealias Snapshot = TimeglassSceneSnapshot
    typealias SceneError = PendulumTimeglassSceneError
    typealias Entry = TimeglassCurriculumEntry
    typealias Run = PendulumTimeglassRun
    typealias Fixtures = TimeglassSceneFixtures
    typealias Kind = TimeglassPartKind

    /// The scene reason code of every refusal.
    static let reasonCode: String = "r3-g19.scene"
    /// The pinned scene digests of pt-001, pt-021, pt-041, pt-061 and pt-081 at their target schedules and focus ticks
    /// (10, 5, 10, 5, 5), tier 0: printed by two agreeing exit-0 host runs (`host-scene`, `host-scene-a2`; tasks.md
    /// §RECORD rule).
    static let pinnedDigests: [String: String] = [
        "pt-001": "ef0263e5aba7814379f9e1b09eace6aa15b8aa1bdb8243e4cd868d46c96d9be1",
        "pt-021": "c67f099c71b0c60829376435c704bb2d7d50aa48310590463d5a1c888277e001",
        "pt-041": "ace6f95595785d4b72f40187ece3c0fa7b4df3428f0cefc7ef288cd7f7308b26",
        "pt-061": "438ede838cc7cde35e118d0c54444397f0ed04f76f999730f8640f476a9e93e7",
        "pt-081": "36fb7c02bccf310dbc70a6b358f38e2fa59d5e89102728ce02404826485e4d94",
    ]
    /// The catalog indices of the pinned levels (the five still levels).
    static let pinnedIndices: [Int] = [0, 20, 40, 60, 80]
    /// The focus ticks of the five still targets (research D8).
    static let stillTicks: [Int] = [10, 5, 10, 5, 5]
    /// The comparison tolerance of positions, 1e-9 world units.
    static let tolerance: Double = 1e-9

    // Layout and shape constants written again (research D1, D2; contract §3).
    static let tickPitch: Double = 0.5
    static let pastZ: Double = 0.20
    static let presentZ: Double = 1.0
    static let dialZ: Double = 2.40
    static let bedMargin: Double = 0.30
    static let bedThickness: Double = 0.10
    static let bedFront: Double = 3.10
    static let bedBack: Double = 0.22
    static let beamY: Double = 1.90
    static let beamSide: Double = 0.12
    static let beamOverhang: Double = 0.40
    static let beamBevel: Double = 0.03
    static let badgeY: Double = 0.12
    static let badgeDepth: Double = 0.04
    static let markRadius: Double = 0.30
    static let railOverhang: Double = 0.20
    static let railHeight: Double = 0.04
    static let railDepth: Double = 0.08
    static let railBevel: Double = 0.015
    static let dialBase: Double = 0.10
    static let dialInner: Double = 0.22
    static let dialOuter: Double = 0.40
    static let dialShare: Double = 0.8
    static let heldHeight: Double = 0.18
    static let freeHeight: Double = 0.06
    static let dialGlyphRadius: Double = 0.16
    static let echoY: Double = 0.30
    static let echoRadius: Double = 0.12
    static let echoBox: Double = 0.20
    static let shadowRadius: Double = 0.24
    static let shadowBottom: Double = 0.145
    static let shadowTop: Double = 0.16
    static let pivotY: Double = 1.84
    static let bobY: Double = 0.62
    static let rodRadius: Double = 0.03
    static let bobRadius: Double = 0.22
    static let bobCube: Double = 0.36
    static let bobBevel: Double = 0.06
    static let tagRadius: Double = 0.10
    static let tagDepth: Double = 0.03
    static let tagZ: Double = 1.245
    static let cursorRadius: Double = 0.025
    static let cursorOverhang: Double = 0.10
    static let pointerReach: Double = 0.55
    static let pointerY: Double = 0.16
    static let pointerRadius: Double = 0.05
    static let ringInner: Double = 0.16
    static let ringOuter: Double = 0.21
    static let ringHalf: Double = 0.03

    /// Detail rows 0 … 3 (research D6): bevel, sphere, capsule, ring, arc steps, echo segments.
    static let detailRows: [TimeglassDetailRow] = [
        TimeglassDetailRow(bevel: 3, sphere: 6, capsule: 3, ring: 24, arc: 6, echo: 3),
        TimeglassDetailRow(bevel: 2, sphere: 5, capsule: 3, ring: 18, arc: 4, echo: 3),
        TimeglassDetailRow(bevel: 2, sphere: 4, capsule: 2, ring: 12, arc: 3, echo: 2),
        TimeglassDetailRow(bevel: 1, sphere: 3, capsule: 2, ring: 8, arc: 2, echo: 2),
    ]
    /// "Temporal puzzles" budgets per tier (BatchPlanner.swift:118–121): instances, draw calls, vertices.
    static let budgets: [[Int]] = [[4_096, 48, 196_608], [2_457, 48, 117_964], [1_433, 48, 68_812], [819, 48, 39_321]]

    // Piece counts per row 0 … 3 (research D2; spec §Model predictions).
    static let bedCount: TimeglassCount = TimeglassCount(v: 24, t: 12)
    static let boxCounts: [TimeglassCount] = [TimeglassCount(v: 380, t: 588), TimeglassCount(v: 212, t: 300),
                                              TimeglassCount(v: 212, t: 300), TimeglassCount(v: 92, t: 108)]
    static let freeBobCounts: [TimeglassCount] = [TimeglassCount(v: 145, t: 264), TimeglassCount(v: 101, t: 180),
                                                  TimeglassCount(v: 65, t: 112), TimeglassCount(v: 37, t: 60)]
    static let capsuleCounts: [TimeglassCount] = [TimeglassCount(v: 44, t: 72), TimeglassCount(v: 44, t: 72),
                                                  TimeglassCount(v: 22, t: 32), TimeglassCount(v: 22, t: 32)]
    static let shadowCounts: [TimeglassCount] = [TimeglassCount(v: 52, t: 96), TimeglassCount(v: 40, t: 72),
                                                 TimeglassCount(v: 28, t: 48), TimeglassCount(v: 20, t: 32)]
    static let ringCounts: [TimeglassCount] = [TimeglassCount(v: 125, t: 192), TimeglassCount(v: 95, t: 144),
                                               TimeglassCount(v: 65, t: 96), TimeglassCount(v: 45, t: 64)]
    static let frameCount: TimeglassCount = TimeglassCount(v: 25, t: 32)
    static let sectorCounts: [TimeglassCount] = [TimeglassCount(v: 84, t: 52), TimeglassCount(v: 60, t: 36),
                                                 TimeglassCount(v: 48, t: 28), TimeglassCount(v: 36, t: 20)]
    static let echoSphereCounts: [TimeglassCount] = [TimeglassCount(v: 37, t: 60), TimeglassCount(v: 37, t: 60),
                                                     TimeglassCount(v: 17, t: 24), TimeglassCount(v: 17, t: 24)]
    static let echoBoxCount: TimeglassCount = TimeglassCount(v: 24, t: 12)
    static let glyphCounts: [TimeglassCount] = [TimeglassCount(v: 72, t: 44), TimeglassCount(v: 18, t: 8),
                                                TimeglassCount(v: 24, t: 12), TimeglassCount(v: 24, t: 12)]

    // MARK: Shared catalog, witnesses and walks

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PendulumTimeglassCurriculum, TimeglassCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<PendulumTimeglassCurriculum, TimeglassCurriculumError> {
        do throws(TimeglassCurriculumError) {
            return .success(try PendulumTimeglassCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The 100 catalog entries, or the load error.
    static func entries() throws -> [Entry] {
        try loaded.get().entries
    }

    /// The schedules a toggle list passes from `start` (the start first); stops at the first refused toggle.
    static func walk(_ level: Level, from start: TimeglassSchedule, _ moves: [TimeglassToggle]) -> [TimeglassSchedule] {
        var schedules: [TimeglassSchedule] = [start]
        for move in moves {
            guard let last = schedules.last, let next = Run.applied(level, last, move) else { break }
            schedules.append(next)
        }
        return schedules
    }

    /// The start and witness schedules of every catalog entry, in catalog order (466 settings, 366 steps), once per
    /// process; empty when the catalog does not load.
    static let witnesses: [[TimeglassSchedule]] = buildWitnesses()

    /// Walks every entry's stored moves from its start with `PendulumTimeglassRun.applied`.
    static func buildWitnesses() -> [[TimeglassSchedule]] {
        guard let curriculum = try? loaded.get() else { return [] }
        var result: [[TimeglassSchedule]] = []
        for entry in curriculum.entries {
            result.append(walk(entry.level, from: entry.level.startSchedule, entry.moves))
        }
        return result
    }

    /// The 800 focus scenes, once per process: catalog order, start then target, tiers 0 … 3 (row index
    /// entry · 8 + which · 4 + tier). Empty when the catalog does not load.
    static let sweep: [TimeglassSweepRow] = buildSweep()

    /// Compiles the 800 scenes into rows, one job per level spread over the cores, each job's rows stored at its
    /// index; shapes are rebuilt at tier 3. Prints the sweep's time.
    static func buildSweep() -> [TimeglassSweepRow] {
        guard let curriculum = try? loaded.get() else { return [] }
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let all: [Entry] = curriculum.entries
        let box: TimeglassIndexBox<[TimeglassSweepRow]> = TimeglassIndexBox(count: all.count)
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            box.set(index, Self.sweepRows(all[index]))
        }
        var rows: [TimeglassSweepRow] = []
        for slot in box.all() { rows += slot ?? [] }
        print("scene-tests sweep-ms \(String(format: "%.1f", milliseconds(clock.now - started))) rows \(rows.count)")
        return rows
    }

    /// The eight sweep rows of one level: start then target at their focus ticks, tiers 0 … 3; the target's
    /// level-only meshes are compared with the start's on every row.
    static func sweepRows(_ entry: Entry) -> [TimeglassSweepRow] {
        let level: Level = entry.level
        let schedules: [TimeglassSchedule] = [level.startSchedule, entry.target]
        let labels: [String] = ["start", "target"]
        var checked: Set<String> = []
        var startLevelOnly: [[Mesh]] = [[], [], [], []]
        var rows: [TimeglassSweepRow] = []
        for which in 0..<2 {
            let truth: TimeglassSceneTruth = Self.truth(level, schedules[which])
            let tick: Int = expectedFocus(level, truth)
            for tier in 0...3 {
                let outcome: (snapshot: Snapshot?, failure: String?) = compileOutcome(level, schedules[which],
                                                                                     tick: tick, tier: tier)
                var levelOnly: [String] = []
                if let snapshot = outcome.snapshot {
                    let meshes: [Mesh] = levelOnlyMeshes(snapshot)
                    if which == 0 {
                        startLevelOnly[tier] = meshes
                    } else if meshes != startLevelOnly[tier] {
                        levelOnly.append("\(level.id) tier \(tier): the target's level-only meshes differ")
                    }
                }
                rows.append(row(level, schedule: schedules[which], label: labels[which], tick: tick, tier: tier,
                                outcome: outcome, truth: truth, shapes: tier == 3, checked: &checked,
                                extra: levelOnly, tickLines: []))
            }
        }
        return rows
    }

    /// Every tick 0 … H of the 200 start and target schedules at tier 3 (1,548 scenes), once per process: catalog
    /// order, start then target, tick ascending. Shapes are rebuilt on every scene, and every part other than the
    /// cursor and the pendulums is compared with the schedule's tick-0 scene.
    static let tickSweep: [TimeglassSweepRow] = buildTickSweep()

    /// Compiles the tick scenes, one job per schedule spread over the cores. Prints the walk's time.
    static func buildTickSweep() -> [TimeglassSweepRow] {
        guard let curriculum = try? loaded.get() else { return [] }
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let all: [Entry] = curriculum.entries
        let box: TimeglassIndexBox<[TimeglassSweepRow]> = TimeglassIndexBox(count: all.count * 2)
        DispatchQueue.concurrentPerform(iterations: all.count * 2) { (job: Int) in
            let entry: Entry = all[job / 2]
            let schedule: TimeglassSchedule = job % 2 == 0 ? entry.level.startSchedule : entry.target
            box.set(job, Self.tickRows(entry.level, schedule, label: job % 2 == 0 ? "start" : "target"))
        }
        var rows: [TimeglassSweepRow] = []
        for slot in box.all() { rows += slot ?? [] }
        print("scene-tests tick-sweep-ms \(String(format: "%.1f", milliseconds(clock.now - started))) "
            + "rows \(rows.count)")
        return rows
    }

    /// The tick rows of one schedule at tier 3.
    static func tickRows(_ level: Level, _ schedule: TimeglassSchedule, label: String) -> [TimeglassSweepRow] {
        let truth: TimeglassSceneTruth = Self.truth(level, schedule)
        var checked: Set<String> = []
        var first: Snapshot?
        var rows: [TimeglassSweepRow] = []
        for tick in 0...level.horizon {
            let outcome: (snapshot: Snapshot?, failure: String?) = compileOutcome(level, schedule, tick: tick, tier: 3)
            var lines: [String] = []
            if let snapshot = outcome.snapshot {
                if let base = first {
                    lines = tickDifferences(base, snapshot, tag: "\(level.id) \(label) tick \(tick)")
                } else {
                    first = snapshot
                }
            }
            rows.append(row(level, schedule: schedule, label: label, tick: tick, tier: 3, outcome: outcome,
                            truth: truth, shapes: true, checked: &checked, extra: [], tickLines: lines))
        }
        return rows
    }

    /// The parts of `other` that differ from `base` although only the cursor and the pendulums may change with the
    /// tick (FR-R03G1904-010; the verdict is the run's, never the tick's).
    static func tickDifferences(_ base: Snapshot, _ other: Snapshot, tag: String) -> [String] {
        var lines: [String] = []
        if partKeys(base) != partKeys(other) { lines.append("\(tag): part keys \(partKeys(other))") }
        for part in other.parts where part.kind != .cursor && part.kind != .pendulum {
            guard let before = Self.part(base, part.kind, part.index) else { continue }
            if before.mesh != part.mesh || before.records != part.records {
                lines.append("\(tag): \(part.kind.rawValue) \(part.index) changed with the tick")
            }
        }
        if base.echoes != other.echoes || base.verdict != other.verdict || base.readout != other.readout
            || base.judgement != other.judgement {
            lines.append("\(tag): the run's records changed with the tick")
        }
        return lines
    }

    /// The 366 witness steps at the window's first tick, row 0, once per process (analyze A1): one job per level
    /// spread over the cores, each level's schedules compiled once, each job's rows stored at its index. Prints the
    /// walk's time. Read by `oneToggleChangesOnlyItsPendulum` and by the `PROBE steps` line.
    static let stepRows: [TimeglassStepRow] = buildStepRows()

    /// Builds ``stepRows``.
    static func buildStepRows() -> [TimeglassStepRow] {
        guard let curriculum = try? loaded.get() else { return [] }
        let all: [Entry] = curriculum.entries
        let walks: [[TimeglassSchedule]] = witnesses
        guard walks.count == all.count else { return [] }
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let box: TimeglassIndexBox<[TimeglassStepRow]> = TimeglassIndexBox(count: all.count)
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            box.set(index, Self.levelSteps(all[index], walks[index]))
        }
        var rows: [TimeglassStepRow] = []
        for slot in box.all() { rows += slot ?? [] }
        print("scene-tests step-rows-ms \(String(format: "%.1f", milliseconds(clock.now - started))) "
            + "steps \(rows.count)")
        return rows
    }

    /// The step rows of one level's witness.
    static func levelSteps(_ entry: Entry, _ schedules: [TimeglassSchedule]) -> [TimeglassStepRow] {
        let level: Level = entry.level
        let tick: Int = level.window.first ?? 0
        var scenes: [(snapshot: Snapshot?, failure: String?)] = []
        for schedule in schedules { scenes.append(compileOutcome(level, schedule, tick: tick, tier: 0)) }
        var rows: [TimeglassStepRow] = []
        for step in 1..<max(scenes.count, 1) {
            let pendulum: Int = step - 1 < entry.moves.count ? entry.moves[step - 1].pendulum : -1
            guard let a = scenes[step - 1].snapshot, let b = scenes[step].snapshot else {
                let failure: String = scenes[step - 1].failure ?? scenes[step].failure ?? "no snapshot"
                rows.append(TimeglassStepRow(id: level.id, step: step, pendulum: pendulum, changed: [],
                                             recordsDiffer: false, failure: failure))
                continue
            }
            rows.append(TimeglassStepRow(id: level.id, step: step, pendulum: pendulum, changed: changedParts(a, b),
                                         recordsDiffer: a.recordsText != b.recordsText, failure: nil))
        }
        return rows
    }

    /// The "<kind> <index>" names of the parts present in one scene only or with a different mesh or records: `a`'s
    /// parts in scene order, then `b`'s parts that `a` lacks.
    static func changedParts(_ a: Snapshot, _ b: Snapshot) -> [String] {
        var changed: [String] = []
        for part in a.parts {
            let name: String = "\(part.kind.rawValue) \(part.index)"
            guard let other = Self.part(b, part.kind, part.index) else {
                changed.append(name)
                continue
            }
            if other.mesh != part.mesh || other.records != part.records { changed.append(name) }
        }
        for part in b.parts where Self.part(a, part.kind, part.index) == nil {
            changed.append("\(part.kind.rawValue) \(part.index)")
        }
        return changed
    }

    // MARK: Truth written again

    /// The readout, judgements, readout line, masks and verdict of `schedule` (research D3, D4).
    static func truth(_ level: Level, _ schedule: TimeglassSchedule) -> TimeglassSceneTruth {
        let readout: TimeglassReadout = Run.readout(level, schedule)
        let physical: TimeglassJudgement = Run.physicalJudge(level, schedule)
        var masks: [Int] = []
        for k in 0..<level.pendulumCount {
            var mask: Int = 0
            for slot in 0..<min(level.loop, schedule.holds.count) where schedule.holds[slot].contains(k) {
                mask |= 1 << slot
            }
            masks.append(mask)
        }
        var verdict: TimeglassVerdictTruth?
        switch physical {
        case let .synced(tick):
            verdict = TimeglassVerdictTruth(text: "synced:\(tick)", tick: tick, contact: false, sum: 0, swapped: false)
        case let .contact(tick, first, second):
            if tick >= 0 && tick < readout.ticks.count {
                let row: TimeglassTick = readout.ticks[tick]
                let swapped: Bool = row.contact?.swapped ?? false
                let sum: Int = row.positions[first] + row.positions[second]
                verdict = TimeglassVerdictTruth(text: "contact:\(tick):\(first),\(second)" + (swapped ? "s" : "")
                                                    + "@\(sum)", tick: tick, contact: true, sum: sum, swapped: swapped)
            }
        case .unsynced, .impossible:
            verdict = nil
        }
        return TimeglassSceneTruth(readout: readout, physical: physical,
                                   judgement: Run.judge(level, schedule).canonicalText,
                                   readoutHash: Run.readoutHash(level, schedule), masks: masks, verdict: verdict)
    }

    /// The focus tick written again: the verdict's tick, else the window's first tick (clarify Q8).
    static func expectedFocus(_ level: Level, _ truth: TimeglassSceneTruth) -> Int {
        if let verdict = truth.verdict { return verdict.tick }
        return level.window.first ?? 0
    }

    /// X(x) = x − (W − 1) ÷ 2 (research D1).
    static func x(_ level: Level, _ position: Int) -> Double {
        Double(position) - Double(level.width - 1) / 2
    }

    /// z_t = 0.20 − 0.5 t (research D1).
    static func z(_ tick: Int) -> Double {
        pastZ - tickPitch * Double(tick)
    }

    /// The x of dial k: k − (n − 1) ÷ 2.
    static func dialX(_ pendulum: Int, count: Int) -> Double {
        Double(pendulum) - Double(count - 1) / 2
    }

    /// The bed's plan rectangle: half width max(W, n) ÷ 2 + 0.30, z −(0.22 + 0.5 H) … 3.10.
    static func bedRectangle(_ level: Level) -> (half: Double, back: Double, front: Double) {
        (Double(max(level.width, level.pendulumCount)) / 2 + bedMargin,
         -(bedBack + tickPitch * Double(level.horizon)), bedFront)
    }

    /// The part keys of a level and run in scene order (FR-R03G1904-001).
    static func expectedKeys(_ level: Level, _ truth: TimeglassSceneTruth) -> [String] {
        var keys: [String] = ["ground 0", "frame 0", "marks 0", "window 0"]
        for kind in ["dial", "echoes", "pendulum"] {
            for k in 0..<level.pendulumCount { keys.append("\(kind) \(k)") }
        }
        keys.append("cursor 0")
        if truth.verdict != nil { keys.append("verdict 0") }
        return keys
    }

    /// Integers joined by ",".
    static func joined(_ values: [Int]) -> String {
        var texts: [String] = []
        for value in values { texts.append(String(value)) }
        return texts.joined(separator: ",")
    }

    /// Flags as "1" / "0".
    static func flags(_ values: [Bool]) -> String {
        var text: String = ""
        for value in values { text += value ? "1" : "0" }
        return text
    }

    /// The held flags of pendulum k at ticks 1 … H (`TimeglassTick.held`).
    static func held(_ truth: TimeglassSceneTruth, _ k: Int) -> [Bool] {
        var result: [Bool] = []
        for row in truth.readout.ticks where row.tick > 0 { result.append(row.held[k]) }
        return result
    }

    /// The positions of pendulum k at ticks 0 … H.
    static func positions(_ truth: TimeglassSceneTruth, _ k: Int) -> [Int] {
        var result: [Int] = []
        for row in truth.readout.ticks { result.append(row.positions[k]) }
        return result
    }

    /// The records text of part (kind, index) written again (research D3; data-model §TimeglassScenePart).
    static func expectedRecords(_ level: Level, _ kind: Kind, _ k: Int, tick: Int,
                                truth: TimeglassSceneTruth) -> String {
        switch kind {
        case .ground:
            return "\(level.width),\(level.pendulumCount),\(level.horizon)"
        case .frame:
            return "\(level.width)"
        case .marks:
            return joined(level.marks)
        case .window:
            return joined(level.window)
        case .dial:
            var bits: [Bool] = []
            for slot in 0..<level.loop { bits.append((truth.masks[k] >> slot) & 1 == 1) }
            return flags(bits) + (level.locked.contains(k) ? "l" : "")
        case .echoes:
            return joined(positions(truth, k)) + "|" + flags(held(truth, k))
        case .pendulum:
            let position: Int = truth.readout.ticks[tick].positions[k]
            return "\(level.pivots[k]),\(position)" + (level.locked.contains(k) ? "l" : "")
                + (position == level.marks[k] ? "m" : "")
        case .cursor:
            return "\(tick),\(tick % level.loop)"
        case .verdict:
            return truth.verdict?.text ?? ""
        }
    }

    /// The counts of part (kind, index) at detail row `row` from the builders' formulas (FR-R03G1904-009).
    static func expectedCounts(_ level: Level, _ kind: Kind, _ k: Int, row: Int, tick: Int,
                               truth: TimeglassSceneTruth) -> TimeglassCount {
        let n: Int = level.pendulumCount
        switch kind {
        case .ground:
            return bedCount
        case .frame:
            return boxCounts[row]
        case .marks:
            var total: TimeglassCount = TimeglassCount(v: 0, t: 0)
            for g in 0..<n { total = total + glyphCounts[g] }
            return total
        case .window:
            return (level.window[0] < level.window[1] ? 2 : 1) * boxCounts[row]
        case .dial:
            return level.loop * sectorCounts[row] + glyphCounts[k]
        case .echoes:
            var total: TimeglassCount = echoSphereCounts[row]
            for flag in held(truth, k) { total = total + (flag ? echoBoxCount : echoSphereCounts[row]) }
            return total
        case .pendulum:
            let bob: TimeglassCount = level.locked.contains(k) ? boxCounts[row] : freeBobCounts[row]
            return shadowCounts[row] + capsuleCounts[row] + bob + glyphCounts[k]
        case .cursor:
            return capsuleCounts[row] + n * echoSphereCounts[row]
        case .verdict:
            if truth.verdict?.contact == true { return frameCount }
            return n * ringCounts[row]
        }
    }

    // MARK: Shapes written again from the shared builders (research D2)

    /// The bed: a flat prism of 4 points, depth 0.10, centre (0, 0.05, 0).
    static func bedShape(_ level: Level) throws(MeshError) -> Mesh {
        let bed: (half: Double, back: Double, front: Double) = bedRectangle(level)
        let far: Double = -bed.back
        let outline: [Vec2] = [Vec2(-bed.half, -bedFront), Vec2(bed.half, -bedFront), Vec2(bed.half, far),
                               Vec2(-bed.half, far)]
        return try Mesh.flatPrism(outline: outline, depth: bedThickness, centre: Vec3(0, bedThickness / 2, 0))
    }

    /// The beam: a bevelled box (W + 0.40) × 0.12 × 0.12, bevel 0.03, at (0, 1.90, 1.0).
    static func beamShape(_ level: Level, _ d: TimeglassDetailRow) throws(MeshError) -> Mesh {
        try Mesh.bevelledBox(size: Vec3(Double(level.width) + beamOverhang, beamSide, beamSide), radius: beamBevel,
                             segments: d.bevel).translated(by: Vec3(0, beamY, presentZ))
    }

    /// A flat glyph badge of shape `shape` and circumradius `radius`, depth 0.04, at `centre`.
    static func badgeShape(_ shape: Int, radius: Double, centre: Vec3) throws(MeshError) -> Mesh {
        try Mesh.flatPrism(outline: try MeshOutline.glyphShape(shape, circumradius: radius), depth: badgeDepth,
                           centre: centre)
    }

    /// The marks: per pendulum k the badge `glyphShape(k, 0.30)` at (X(m_k), 0.12, 1.0).
    static func marksShape(_ level: Level) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = []
        for k in 0..<level.pendulumCount {
            meshes.append(try badgeShape(k, radius: markRadius, centre: Vec3(x(level, level.marks[k]), badgeY,
                                                                              presentZ)))
        }
        return try Mesh.merged(meshes)
    }

    /// The window: a rail (W + 0.20) × 0.04 × 0.08, bevel 0.015, at z_first, and a second at z_last when they differ.
    static func windowShape(_ level: Level, _ d: TimeglassDetailRow) throws(MeshError) -> Mesh {
        let rail: Mesh = try Mesh.bevelledBox(size: Vec3(Double(level.width) + railOverhang, railHeight, railDepth),
                                              radius: railBevel, segments: d.bevel)
        var meshes: [Mesh] = [rail.translated(by: Vec3(0, badgeY, z(level.window[0])))]
        if level.window[0] < level.window[1] { meshes.append(rail.translated(by: Vec3(0, badgeY, z(level.window[1])))) }
        return try Mesh.merged(meshes)
    }

    /// Dial k: the sector ring of L sectors around (X_k, 0.10, 2.40) (0.18 tall where slot s holds k, else 0.06) and
    /// the badge `glyphShape(k, 0.16)` at (X_k, 0.12, 2.40).
    static func dialShape(_ level: Level, _ k: Int, mask: Int, _ d: TimeglassDetailRow) throws(MeshError) -> Mesh {
        let centre: Double = dialX(k, count: level.pendulumCount)
        var heights: [Double] = []
        for slot in 0..<level.loop { heights.append((mask >> slot) & 1 == 1 ? heldHeight : freeHeight) }
        let ring: Mesh = try Mesh.sectorRing(around: Vec3(centre, dialBase, dialZ), inner: dialInner,
                                             outer: dialOuter, heights: heights, share: dialShare, firstSpoke: 0,
                                             steps: d.arc)
        let glyph: Mesh = try badgeShape(k, radius: dialGlyphRadius, centre: Vec3(centre, badgeY, dialZ))
        return try Mesh.merged([ring, glyph])
    }

    /// Echoes k: per tick t a dial mark at (X(x_k(t)), 0.30, z_t), a sphere 0.12 at tick 0 and where the bob moved,
    /// a box 0.20 (bevel 0) where `TimeglassTick.held[k]` of tick t is set.
    static func echoesShape(_ level: Level, _ k: Int, truth: TimeglassSceneTruth,
                            _ d: TimeglassDetailRow) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = []
        for row in truth.readout.ticks {
            let heldIn: Bool = row.tick > 0 && row.held[k]
            meshes.append(try Mesh.dialMark(at: Vec3(x(level, row.positions[k]), echoY, z(row.tick)),
                                            adjustable: !heldIn, radius: echoRadius, cubeSize: echoBox, cubeBevel: 0,
                                            sphereSegments: d.echo, bevelSegments: d.bevel))
        }
        return try Mesh.merged(meshes)
    }

    /// The four shapes of pendulum k at position `position`: shadow, rod, bob, tag (research D2).
    static func pendulumShapes(_ level: Level, _ k: Int, position: Int,
                               _ d: TimeglassDetailRow) throws(MeshError) -> [Mesh] {
        let bx: Double = x(level, position)
        let shadow: Mesh = try Mesh.band(inner: 0, outer: shadowRadius, bottom: shadowBottom, top: shadowTop,
                                         segments: d.ring).translated(by: Vec3(bx, 0, presentZ))
        let rod: Mesh = try Mesh.capsule(from: Vec3(x(level, level.pivots[k]), pivotY, presentZ),
                                         to: Vec3(bx, bobY, presentZ), radius: rodRadius, segments: d.capsule)
        let bob: Mesh = try Mesh.dialMark(at: Vec3(bx, bobY, presentZ), adjustable: !level.locked.contains(k),
                                          radius: bobRadius, cubeSize: bobCube, cubeBevel: bobBevel,
                                          sphereSegments: d.sphere, bevelSegments: d.bevel)
        let tag: Mesh = try Mesh.extrusion(outline: try MeshOutline.glyphShape(k, circumradius: tagRadius),
                                           depth: tagDepth, caps: true).translated(by: Vec3(bx, bobY, tagZ))
        return [shadow, rod, bob, tag]
    }

    /// The cursor at tick s: a capsule across the echoes at z_s and per dial a pointer sphere at θ = 2π (s mod L) ÷ L.
    static func cursorShape(_ level: Level, tick: Int, _ d: TimeglassDetailRow) throws(MeshError) -> Mesh {
        let reach: Double = Double(level.width) / 2 + cursorOverhang
        var meshes: [Mesh] = [try Mesh.capsule(from: Vec3(-reach, echoY, z(tick)), to: Vec3(reach, echoY, z(tick)),
                                               radius: cursorRadius, segments: d.capsule)]
        for k in 0..<level.pendulumCount {
            meshes.append(try Mesh.sphere(centre: pointerCentre(level, k, tick: tick), radius: pointerRadius,
                                          segments: d.echo))
        }
        return try Mesh.merged(meshes)
    }

    /// The pointer centre of dial k at tick s: (X_k + 0.55 sin θ, 0.16, 2.40 − 0.55 cos θ), θ = 2π (s mod L) ÷ L.
    static func pointerCentre(_ level: Level, _ k: Int, tick: Int) -> Vec3 {
        let theta: Double = 2 * Double.pi * Double(tick % level.loop) / Double(level.loop)
        return Vec3(dialX(k, count: level.pendulumCount) + pointerReach * sin(theta), pointerY,
                    dialZ - pointerReach * cos(theta))
    }

    /// The verdict: synced rings on every mark at z_t, or one square frame at the contact (halfway for a swap).
    static func verdictShape(_ level: Level, _ verdict: TimeglassVerdictTruth,
                             _ d: TimeglassDetailRow) throws(MeshError) -> Mesh {
        if verdict.contact {
            let depth: Double = verdict.swapped ? (z(verdict.tick - 1) + z(verdict.tick)) / 2 : z(verdict.tick)
            let centre: Vec3 = Vec3(Double(verdict.sum) / 2 - Double(level.width - 1) / 2, echoY, depth)
            return try Mesh.band(inner: ringInner, outer: ringOuter, bottom: -ringHalf, top: ringHalf, segments: 4)
                .translated(by: centre)
        }
        var meshes: [Mesh] = []
        for k in 0..<level.pendulumCount {
            meshes.append(try Mesh.band(inner: ringInner, outer: ringOuter, bottom: -ringHalf, top: ringHalf,
                                        segments: d.ring)
                .translated(by: Vec3(x(level, level.marks[k]), echoY, z(verdict.tick))))
        }
        return try Mesh.merged(meshes)
    }

    /// The mesh of part (kind, index) written again.
    static func expectedMesh(_ level: Level, _ kind: Kind, _ k: Int, row: Int, tick: Int,
                             truth: TimeglassSceneTruth) throws(MeshError) -> Mesh {
        let d: TimeglassDetailRow = detailRows[row]
        switch kind {
        case .ground:
            return try bedShape(level)
        case .frame:
            return try beamShape(level, d)
        case .marks:
            return try marksShape(level)
        case .window:
            return try windowShape(level, d)
        case .dial:
            return try dialShape(level, k, mask: truth.masks[k], d)
        case .echoes:
            return try echoesShape(level, k, truth: truth, d)
        case .pendulum:
            return try Mesh.merged(try pendulumShapes(level, k, position: truth.readout.ticks[tick].positions[k], d))
        case .cursor:
            return try cursorShape(level, tick: tick, d)
        case .verdict:
            guard let verdict = truth.verdict else { throw MeshError.invalidInput("no verdict") }
            return try verdictShape(level, verdict, d)
        }
    }

    /// Why `actual` differs from `expected` (vertex count, indices exactly, positions within 1e-9), or nil.
    static func meshDifference(_ actual: Mesh, _ expected: Mesh) -> String? {
        if actual.positions.count != expected.positions.count {
            return "\(actual.positions.count) vertices, expected \(expected.positions.count)"
        }
        if actual.indices != expected.indices { return "indices differ" }
        for i in 0..<actual.positions.count where !near(actual.positions[i], expected.positions[i]) {
            return "vertex \(i) at \(actual.positions[i]), expected \(expected.positions[i])"
        }
        return nil
    }

    // MARK: Inspection

    /// The inspection category of a part kind.
    static func category(_ kind: Kind) -> WritableKeyPath<TimeglassSceneInspection, [String]> {
        switch kind {
        case .ground, .frame, .marks, .window: return \.levelOnly
        case .dial: return \.dials
        case .echoes: return \.echoes
        case .pendulum: return \.pendulums
        case .cursor: return \.cursor
        case .verdict: return \.verdict
        }
    }

    /// Inspects `snapshot` of `schedule` at `tick` against everything written again here; shapes when `shapes`.
    static func inspect(_ level: Level, _ schedule: TimeglassSchedule, tick: Int, _ snapshot: Snapshot,
                        truth: TimeglassSceneTruth, shapes: Bool) -> TimeglassSceneInspection {
        var found: TimeglassSceneInspection = TimeglassSceneInspection()
        let tag: String = "\(level.id) \(schedule.line) t\(tick) tier \(snapshot.tier)"
        let row: Int = snapshot.detailTier
        guard row >= 0 && row <= 3 else {
            found.keys.append("\(tag): detail row \(row)")
            return found
        }
        let keys: [String] = partKeys(snapshot)
        let expected: [String] = expectedKeys(level, truth)
        if keys != expected { found.keys.append("\(tag): parts \(keys), expected \(expected)") }
        var vertices: Int = 0
        var text: String = ""
        for part in snapshot.parts {
            let name: String = "\(part.kind.rawValue) \(part.index)"
            vertices += part.mesh.positions.count
            text += name + " " + part.records + "\n"
            guard part.index >= 0 && (part.index < level.pendulumCount || part.index == 0) else {
                found.keys.append("\(tag): \(name) out of range")
                continue
            }
            if part.role != role(part.kind) { found.keys.append("\(tag): \(name) role \(part.role)") }
            let counts: TimeglassCount = expectedCounts(level, part.kind, part.index, row: row, tick: tick,
                                                        truth: truth)
            if part.mesh.positions.count != counts.v || part.mesh.triangleCount != counts.t {
                found.keys.append("\(tag): \(name) \(part.mesh.positions.count) / \(part.mesh.triangleCount), "
                    + "expected \(counts.v) / \(counts.t)")
            }
            let records: String = expectedRecords(level, part.kind, part.index, tick: tick, truth: truth)
            if part.records != records {
                let line: String = "\(tag): \(name) records \(part.records), expected \(records)"
                found[keyPath: category(part.kind)].append(line)
                found.records.append(line)
            }
            if shapes {
                do throws(MeshError) {
                    let mesh: Mesh = try expectedMesh(level, part.kind, part.index, row: row, tick: tick, truth: truth)
                    if let difference = meshDifference(part.mesh, mesh) {
                        found[keyPath: category(part.kind)].append("\(tag): \(name) shape: \(difference)")
                    }
                } catch {
                    found[keyPath: category(part.kind)].append("\(tag): \(name) shape not rebuilt: \(error)")
                }
            }
        }
        if snapshot.vertexCount != vertices || snapshot.drawCalls != snapshot.parts.count {
            found.keys.append("\(tag): totals \(snapshot.vertexCount) / \(snapshot.drawCalls), parts \(vertices)")
        }
        inspectRecords(level, schedule, tick: tick, snapshot, truth: truth, text: text, tag: tag, into: &found)
        var meshes: [Mesh] = []
        for part in snapshot.parts { meshes.append(part.mesh) }
        let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
        if snapshot.boundsCentre != sphere.centre || snapshot.boundsRadius != sphere.radius {
            found.bounds.append("\(tag): bounds \(snapshot.boundsCentre) \(snapshot.boundsRadius)")
        }
        if Compiler.camera(snapshot) != SphereFraming.authoredCamera(centre: sphere.centre, radius: sphere.radius) {
            found.bounds.append("\(tag): camera")
        }
        return found
    }

    /// The structured records, the readout line, the judgement and the records text of a snapshot.
    static func inspectRecords(_ level: Level, _ schedule: TimeglassSchedule, tick: Int, _ snapshot: Snapshot,
                               truth: TimeglassSceneTruth, text: String, tag: String,
                               into found: inout TimeglassSceneInspection) {
        if snapshot.schedule != schedule || snapshot.tick != tick || snapshot.levelFingerprint != level.fingerprint {
            found.records.append("\(tag): schedule, tick or fingerprint")
        }
        if snapshot.readout != truth.readoutHash { found.records.append("\(tag): readout \(snapshot.readout)") }
        if snapshot.judgement != truth.judgement { found.records.append("\(tag): judgement \(snapshot.judgement)") }
        if snapshot.verdict != truth.verdict?.text {
            found.verdict.append("\(tag): verdict \(String(describing: snapshot.verdict))")
        }
        if truth.readout.judgement != truth.physical { found.verdict.append("\(tag): readout judgement differs") }
        let n: Int = level.pendulumCount
        if snapshot.echoes.count != n || snapshot.pendulums.count != n {
            found.records.append("\(tag): \(snapshot.echoes.count) echo and \(snapshot.pendulums.count) "
                + "pendulum records")
        } else {
            for k in 0..<n {
                let echo: TimeglassEchoRecord = snapshot.echoes[k]
                if echo.pendulum != k || echo.positions != positions(truth, k) || echo.held != held(truth, k)
                    || echo.text != expectedRecords(level, .echoes, k, tick: tick, truth: truth) {
                    found.echoes.append("\(tag): echo record \(k) \(echo.text)")
                }
                let bob: TimeglassPendulumRecord = snapshot.pendulums[k]
                let position: Int = truth.readout.ticks[tick].positions[k]
                if bob.pendulum != k || bob.pivot != level.pivots[k] || bob.position != position
                    || bob.locked != level.locked.contains(k) || bob.onMark != (position == level.marks[k])
                    || bob.text != expectedRecords(level, .pendulum, k, tick: tick, truth: truth) {
                    found.pendulums.append("\(tag): pendulum record \(k) \(bob.text)")
                }
            }
        }
        let full: String = text + "readout \(truth.readoutHash)\njudgement \(truth.judgement)\n"
        if snapshot.recordsText != full { found.records.append("\(tag): records text") }
        if snapshot.recordsDigest != sha(full) { found.records.append("\(tag): records digest") }
    }

    /// The sweep row of one compile with its own closure set (fixtures and edge levels).
    static func row(_ level: Level, schedule: TimeglassSchedule, label: String, tier: Int) -> TimeglassSweepRow {
        let truth: TimeglassSceneTruth = Self.truth(level, schedule)
        let tick: Int = expectedFocus(level, truth)
        var checked: Set<String> = []
        return row(level, schedule: schedule, label: label, tick: tick, tier: tier,
                   outcome: compileOutcome(level, schedule, tick: tick, tier: tier), truth: truth, shapes: true,
                   checked: &checked, extra: [], tickLines: [])
    }

    /// The sweep row of one compile; closure is validated once per mesh key in `checked`, the counts on every part.
    static func row(_ level: Level, schedule: TimeglassSchedule, label: String, tick: Int, tier: Int,
                    outcome: (snapshot: Snapshot?, failure: String?), truth: TimeglassSceneTruth, shapes: Bool,
                    checked: inout Set<String>, extra: [String], tickLines: [String]) -> TimeglassSweepRow {
        guard let snapshot = outcome.snapshot else {
            return TimeglassSweepRow(id: level.id, label: label, line: schedule.line, tick: tick, tier: tier,
                                     detailRow: -1, failure: outcome.failure ?? "no snapshot", kinds: [], indices: [],
                                     vertices: [], triangles: [], closure: [], records: [], recordsText: "",
                                     judgement: "", verdict: nil, vertexCount: 0, drawCalls: 0, recordsDigest: "",
                                     digest: "", lowestY: 0, highestY: 0, bedReach: 0, boundsRadius: 0,
                                     levelOnlyCounts: [0, 0], largestCachedBytes: 0,
                                     inspection: TimeglassSceneInspection())
        }
        var kinds: [Kind] = []
        var indices: [Int] = []
        var vertices: [Int] = []
        var triangles: [Int] = []
        var closure: [String?] = []
        var records: [String] = []
        var lowest: Double = Double.infinity
        var highest: Double = -Double.infinity
        var reach: Double = -Double.infinity
        var levelOnly: [Int] = [0, 0]
        var cachedBytes: Int = 0
        let bed: (half: Double, back: Double, front: Double) = bedRectangle(level)
        for part in snapshot.parts {
            kinds.append(part.kind)
            indices.append(part.index)
            vertices.append(part.mesh.positions.count)
            triangles.append(part.mesh.triangleCount)
            records.append(part.records)
            var key: String = "\(part.kind.rawValue) \(part.index) row \(snapshot.detailTier)"
            let k: Int = part.index
            switch part.kind {
            case .ground, .frame, .marks, .window:
                levelOnly[0] += part.mesh.positions.count
                levelOnly[1] += part.mesh.triangleCount
            case .dial, .echoes:
                if k >= 0 && k < truth.masks.count { key += " m\(truth.masks[k])" }
                cachedBytes = max(cachedBytes, part.mesh.byteSize)
            case .pendulum:
                if k >= 0 && k < level.pendulumCount { key += " x\(truth.readout.ticks[tick].positions[k])" }
                cachedBytes = max(cachedBytes, part.mesh.byteSize)
            case .cursor:
                key += " t\(tick)"
            case .verdict:
                key += " " + part.records
            }
            if checked.contains(key) {
                closure.append(nil)
            } else {
                checked.insert(key)
                closure.append(closureProblem(part.mesh))
            }
            for p in part.mesh.positions {
                lowest = min(lowest, p.y)
                highest = max(highest, p.y)
                reach = max(reach, abs(p.x) - bed.half, p.z - bed.front, bed.back - p.z)
            }
        }
        var inspection: TimeglassSceneInspection = inspect(level, schedule, tick: tick, snapshot, truth: truth,
                                                           shapes: shapes)
        inspection.levelOnly += extra
        inspection.ticks += tickLines
        return TimeglassSweepRow(id: level.id, label: label, line: schedule.line, tick: tick, tier: tier,
                                 detailRow: snapshot.detailTier, failure: nil, kinds: kinds, indices: indices,
                                 vertices: vertices, triangles: triangles, closure: closure, records: records,
                                 recordsText: snapshot.recordsText, judgement: snapshot.judgement,
                                 verdict: snapshot.verdict, vertexCount: snapshot.vertexCount,
                                 drawCalls: snapshot.drawCalls, recordsDigest: snapshot.recordsDigest,
                                 digest: tier == 3 ? snapshot.digest : "", lowestY: lowest, highestY: highest,
                                 bedReach: reach, boundsRadius: snapshot.boundsRadius, levelOnlyCounts: levelOnly,
                                 largestCachedBytes: cachedBytes, inspection: inspection)
    }

    /// The sweep rows of one level and schedule (tiers 0 … 3), or nil when the sweep is short.
    static func rows(entry index: Int, which: Int) -> [TimeglassSweepRow]? {
        let first: Int = index * 8 + which * 4
        guard first + 3 < sweep.count else { return nil }
        return Array(sweep[first..<(first + 4)])
    }

    /// Every mismatch line of `pick` over `rows`.
    static func lines(_ rows: [TimeglassSweepRow],
                      _ pick: KeyPath<TimeglassSceneInspection, [String]>) -> [String] {
        var found: [String] = []
        for row in rows { found += row.inspection[keyPath: pick] }
        return found
    }

    /// The fixture scenes of contract §5 at their focus ticks, tiers 0 … 3: fx-small start, its solution
    /// ("target"), cx-swap start, cx-after's `1|0` ("target"), wide start (four rows each).
    static func fixtureRows() throws -> [[TimeglassSweepRow]] {
        let small: Level = try Fixtures.fxSmall()
        let swap: Level = try Fixtures.cxSwap()
        let after: Level = try Fixtures.cxAfter()
        let wide: Level = try Fixtures.wide()
        let cases: [(Level, TimeglassSchedule, String)] = [
            (small, small.startSchedule, "start"), (small, Fixtures.fxSolution, "target"),
            (swap, swap.startSchedule, "start"), (after, Fixtures.cxAfterSolution, "target"),
            (wide, wide.startSchedule, "start"),
        ]
        var result: [[TimeglassSweepRow]] = []
        for (level, schedule, label) in cases {
            var four: [TimeglassSweepRow] = []
            for tier in 0...3 { four.append(row(level, schedule: schedule, label: label, tier: tier)) }
            result.append(four)
        }
        return result
    }

    // MARK: Helpers

    /// The compile of `schedule` at `tick` and `tier`, or its error text.
    static func compileOutcome(_ level: Level, _ schedule: TimeglassSchedule, tick: Int,
                               tier: Int) -> (snapshot: Snapshot?, failure: String?) {
        do throws(SceneError) {
            return (try Compiler.compile(level, schedule: schedule, tick: tick, tier: tier), nil)
        } catch {
            return (nil, "\(error)")
        }
    }

    /// The refusal of `compile`, or nil.
    static func refusal(_ level: Level, _ schedule: TimeglassSchedule, tick: Int, tier: Int) -> SceneError? {
        do throws(SceneError) {
            _ = try Compiler.compile(level, schedule: schedule, tick: tick, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of a fresh cache's snapshot with its builds afterwards.
    static func cacheRefusal(_ level: Level, _ schedule: TimeglassSchedule, tick: Int,
                             tier: Int) -> (error: SceneError?, levelBuilds: Int, partBuilds: Int) {
        let cache: TimeglassSceneCache = TimeglassSceneCache(level: level)
        do throws(SceneError) {
            _ = try cache.snapshot(schedule: schedule, tick: tick, tier: tier)
            return (nil, cache.levelBuilds, cache.partBuilds)
        } catch {
            return (error, cache.levelBuilds, cache.partBuilds)
        }
    }

    /// The refusal of the budget seam, or nil.
    static func budgetRefusal(_ level: Level, _ schedule: TimeglassSchedule, tick: Int,
                              budget: FamilyBudget) -> SceneError? {
        do throws(SceneError) {
            _ = try Compiler.compile(level, schedule: schedule, tick: tick, tier: 0, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The first board reason written again from `isBoard`'s rule (research D5), or nil for a board.
    static func expectedReason(_ level: Level, _ schedule: TimeglassSchedule) -> String? {
        let holds: [[Int]] = schedule.holds
        if holds.count != level.loop { return "slots" }
        for (slot, list) in holds.enumerated() {
            var previous: Int = -1
            for index in list {
                if index <= previous || index >= level.pendulumCount { return "slot \(slot)" }
                previous = index
            }
        }
        for k in level.locked {
            for slot in 0..<level.loop where holds[slot].contains(k) != level.startHolds[slot].contains(k) {
                return "locked \(k)"
            }
        }
        return nil
    }

    /// The first problem of `mesh` validated with closure required, or nil when it is valid, closed, with no boundary
    /// edge and 3 T even (then every welded edge has exactly two triangles: edges = 3 T ÷ 2).
    static func closureProblem(_ mesh: Mesh) -> String? {
        let report: MeshReport = mesh.validate(requireClosed: true)
        if !report.isValid {
            if let problem = report.problems.first { return "\(problem)" }
            return "\(report.moreProblems) problems"
        }
        if !report.summary.isClosed || report.summary.boundaryEdges != 0 { return "not closed" }
        if (3 * mesh.triangleCount) % 2 != 0 { return "odd 3 T" }
        return nil
    }

    /// A duration in milliseconds.
    static func milliseconds(_ duration: Duration) -> Double {
        (Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18) * 1_000
    }

    /// Whether `a` and `b` lie within `tol`.
    static func near(_ a: Double, _ b: Double, _ tol: Double = PendulumTimeglassSceneTests.tolerance) -> Bool {
        abs(a - b) <= tol
    }

    /// Whether `a` and `b` lie within `tol` componentwise.
    static func near(_ a: Vec3, _ b: Vec3, _ tol: Double = PendulumTimeglassSceneTests.tolerance) -> Bool {
        near(a.x, b.x, tol) && near(a.y, b.y, tol) && near(a.z, b.z, tol)
    }

    /// SHA-256 hex of `text`.
    static func sha(_ text: String) -> String {
        StableHash.sha256Hex(Array(text.utf8))
    }

    /// The part (kind, index) of a snapshot, or nil.
    static func part(_ snapshot: Snapshot, _ kind: Kind, _ index: Int) -> TimeglassScenePart? {
        for part in snapshot.parts where part.kind == kind && part.index == index { return part }
        return nil
    }

    /// The "<kind> <index>" keys of a snapshot in order.
    static func partKeys(_ snapshot: Snapshot) -> [String] {
        var keys: [String] = []
        for part in snapshot.parts { keys.append("\(part.kind.rawValue) \(part.index)") }
        return keys
    }

    /// The meshes of the four level-only parts of a snapshot, in order.
    static func levelOnlyMeshes(_ snapshot: Snapshot) -> [Mesh] {
        var meshes: [Mesh] = []
        for part in snapshot.parts
        where part.kind == .ground || part.kind == .frame || part.kind == .marks || part.kind == .window {
            meshes.append(part.mesh)
        }
        return meshes
    }

    /// The kind code of contract §5: g, f, m, w, d<k>, e<k>, p<k>, c, v.
    static func code(_ kind: Kind, _ index: Int) -> String {
        switch kind {
        case .ground: return "g"
        case .frame: return "f"
        case .marks: return "m"
        case .window: return "w"
        case .dial: return "d\(index)"
        case .echoes: return "e\(index)"
        case .pendulum: return "p\(index)"
        case .cursor: return "c"
        case .verdict: return "v"
        }
    }

    /// The kind codes of a row joined by ",".
    static func codes(_ row: TimeglassSweepRow) -> String {
        var list: [String] = []
        for (position, kind) in row.kinds.enumerated() { list.append(code(kind, row.indices[position])) }
        return list.joined(separator: ",")
    }

    /// The colour role of a kind (one per kind).
    static func role(_ kind: Kind) -> TimeglassColorRole {
        switch kind {
        case .ground: return .ground
        case .frame: return .frame
        case .marks: return .mark
        case .window: return .window
        case .dial: return .dial
        case .echoes: return .echo
        case .pendulum: return .pendulum
        case .cursor: return .cursor
        case .verdict: return .verdict
        }
    }

    /// The distinct dial, echoes and pendulum keys (kind, pendulum, value) of `schedules` at their focus ticks, counted
    /// from the masks and the readout (research D7).
    static func modelKeys(_ level: Level, _ schedules: [TimeglassSchedule]) -> Int {
        var keys: Set<String> = []
        for schedule in schedules {
            let truth: TimeglassSceneTruth = Self.truth(level, schedule)
            let tick: Int = expectedFocus(level, truth)
            for k in 0..<level.pendulumCount {
                keys.insert("d \(k) \(truth.masks[k])")
                keys.insert("e \(k) \(truth.masks[k])")
                keys.insert("p \(k) \(truth.readout.ticks[tick].positions[k])")
            }
        }
        return keys.count
    }

    /// The counts text of the 200 tier-0 … 3 scenes: per level and schedule "<id> <label> <kinds> <v0> <t0> …
    /// <v3> <t3>\n" (research D3).
    static func countLines() -> String {
        var text: String = ""
        var index: Int = 0
        while index + 3 < sweep.count {
            let first: TimeglassSweepRow = sweep[index]
            text += "\(first.id) \(first.label) \(codes(first))"
            for tier in 0...3 { text += " \(sweep[index + tier].vertexCount) \(sweep[index + tier].triangleCount)" }
            text += "\n"
            index += 4
        }
        return text
    }

    /// The 200 records texts at tier 0 in catalog order, start before target.
    static func recordTexts() -> String {
        var text: String = ""
        for row in sweep where row.tier == 0 { text += row.recordsText }
        return text
    }

    // MARK: T-R03G1904-011 — every schedule becomes a scene (US1)

    /// A known scene of spec §Model predictions: id, label, focus tick, parts, kinds, vertices and triangles per
    /// row 0 … 3, judgement and the records digest's first 8 hex digits.
    struct KnownScene: Sendable {
        /// The level id.
        let id: String
        /// "start" or "target".
        let label: String
        /// The focus tick.
        let tick: Int
        /// The part count.
        let parts: Int
        /// The kind codes.
        let kinds: String
        /// Vertices per row 0 … 3.
        let vertices: [Int]
        /// Triangles per row 0 … 3.
        let triangles: [Int]
        /// The judgement text.
        let judgement: String
        /// The records digest's first 8 hex digits.
        let records: String
    }

    /// The seven curriculum scenes of spec §Model predictions.
    static let knownScenes: [KnownScene] = [
        KnownScene(id: "pt-001", label: "target", tick: 10, parts: 9, kinds: "g,f,m,w,d0,e0,p0,c,v",
                   vertices: [1_892, 1_422, 1_236, 916], triangles: [2_360, 1_596, 1_288, 788],
                   judgement: "synced:10", records: "c14dd812"),
        KnownScene(id: "pt-021", label: "target", tick: 5, parts: 12, kinds: "g,f,m,w,d0,d1,e0,e1,p0,p1,c,v",
                   vertices: [3_151, 2_327, 1_925, 1_385], triangles: [3_860, 2_640, 2_028, 1_240],
                   judgement: "synced:5", records: "8b1dd4bb"),
        KnownScene(id: "pt-041", label: "target", tick: 10, parts: 12, kinds: "g,f,m,w,d0,d1,e0,e1,p0,p1,c,v",
                   vertices: [3_144, 2_492, 1_838, 1_414], triangles: [4_128, 3_144, 2_048, 1_416],
                   judgement: "synced:10", records: "ddfab9a5"),
        KnownScene(id: "pt-061", label: "target", tick: 5, parts: 15,
                   kinds: "g,f,m,w,d0,d1,d2,e0,e1,e2,p0,p1,p2,c,v", vertices: [4_864, 3_566, 2_812, 1_956],
                   triangles: [6_300, 4_368, 3_180, 1_928], judgement: "synced:5", records: "f443e5da"),
        KnownScene(id: "pt-081", label: "target", tick: 5, parts: 18,
                   kinds: "g,f,m,w,d0,d1,d2,d3,e0,e1,e2,e3,p0,p1,p2,p3,c,v", vertices: [5_165, 3_977, 3_079, 2_331],
                   triangles: [6_244, 4_584, 3_188, 2_136], judgement: "synced:5", records: "a22dc984"),
        KnownScene(id: "pt-093", label: "target", tick: 9, parts: 18,
                   kinds: "g,f,m,w,d0,d1,d2,d3,e0,e1,e2,e3,p0,p1,p2,p3,c,v", vertices: [6_726, 5_150, 4_040, 3_032],
                   triangles: [8_084, 5_868, 4_148, 2_732], judgement: "synced:9", records: "648d50aa"),
        KnownScene(id: "pt-011", label: "start", tick: 3, parts: 8, kinds: "g,f,m,w,d0,e0,p0,c",
                   vertices: [1_638, 1_198, 982, 682], triangles: [2_228, 1_512, 1_144, 676], judgement: "unsynced",
                   records: "cdef33b0"),
    ]

    /// The four rows of a known scene from the sweep, or nil.
    static func knownRows(_ scene: KnownScene) -> [TimeglassSweepRow]? {
        guard let number = Int(scene.id.dropFirst(3)) else { return nil }
        return rows(entry: number - 1, which: scene.label == "start" ? 0 : 1)
    }

    @Test func everyCurriculumLevelCompiles() throws {
        let rows: [TimeglassSweepRow] = Self.sweep
        #expect(rows.count == 800, "800 focus scenes: \(rows.count)")
        var failures: [String] = []
        for row in rows where row.failure != nil { failures.append("\(row.id) \(row.label) \(row.tier)") }
        #expect(failures.isEmpty, "`.mesh` cannot fire on a curriculum level (research D13): \(failures.prefix(3))")
        let keys: [String] = Self.lines(rows, \.keys)
        #expect(keys.isEmpty, "parts in scene order with the builders' counts on every row: \(keys.prefix(3))")
        var fewest: Int = Int.max
        var most: Int = 0
        for row in rows {
            fewest = min(fewest, row.kinds.count)
            most = max(most, row.kinds.count)
        }
        #expect(fewest == 8 && most == 18, "8 … 18 parts: \(fewest) … \(most)")
        for scene in Self.knownScenes {
            guard let four = Self.knownRows(scene) else {
                Issue.record("\(scene.id) \(scene.label) missing")
                continue
            }
            var vs: [Int] = []
            var ts: [Int] = []
            for row in four {
                vs.append(row.vertexCount)
                ts.append(row.triangleCount)
            }
            #expect(four[0].id == scene.id && four[0].tick == scene.tick && four[0].kinds.count == scene.parts,
                    "\(scene.id) \(scene.label): tick \(four[0].tick), \(four[0].kinds.count) parts")
            #expect(Self.codes(four[0]) == scene.kinds, "\(scene.id) kinds \(Self.codes(four[0]))")
            #expect(vs == scene.vertices && ts == scene.triangles, "\(scene.id) \(scene.label): \(vs) / \(ts)")
            #expect(four[0].judgement == scene.judgement, "\(scene.id) judgement \(four[0].judgement)")
        }
        let counts: String = Self.countLines()
        let first: String = counts.split(separator: "\n").first.map(String.init) ?? ""
        #expect(first == "pt-001 start g,f,m,w,d0,e0,p0,c 1897 2648 1457 1932 1101 1312 801 844", "\(first)")
        #expect(Self.sha(counts) == "ab655c67c607b4d1385a616d8d068794fd551910936e1773066ff38e7655c28c",
                "the counts digest over the 200 scenes (SC-R03G1904-001)")
        var sums: [Int] = [0, 0, 0, 0]
        var largest: [(Int, String)] = [(0, ""), (0, ""), (0, ""), (0, "")]
        var least: [(Int, String)] = [(Int.max, ""), (Int.max, ""), (Int.max, ""), (Int.max, "")]
        var verdicts: Int = 0
        for row in rows where row.tier >= 0 && row.tier <= 3 {
            sums[row.tier] += row.vertexCount
            let name: String = "\(row.id) \(row.label)"
            if row.vertexCount > largest[row.tier].0 { largest[row.tier] = (row.vertexCount, name) }
            if row.vertexCount < least[row.tier].0 { least[row.tier] = (row.vertexCount, name) }
            if row.tier == 0 && row.verdict != nil { verdicts += 1 }
        }
        #expect(sums == [707_161, 535_273, 424_769, 312_833], "row sums \(sums)")
        for tier in 0...3 {
            #expect(largest[tier].1 == "pt-093 target" && least[tier].1 == "pt-011 start",
                    "row \(tier): largest \(largest[tier]), least \(least[tier])")
        }
        #expect(verdicts == 119, "119 of the 200 scenes draw a verdict: \(verdicts)")
    }

    @Test func everyTickCompiles() throws {
        let rows: [TimeglassSweepRow] = Self.tickSweep
        #expect(rows.count == 1_548, "1,548 tick scenes at row 3: \(rows.count)")
        var failures: [String] = []
        var largest: Int = 0
        for row in rows {
            if let failure = row.failure { failures.append("\(row.id) \(row.label) t\(row.tick): \(failure)") }
            if row.detailRow != 3 { failures.append("\(row.id) \(row.label) t\(row.tick): row \(row.detailRow)") }
            largest = max(largest, row.vertexCount)
        }
        #expect(failures.isEmpty, "\(failures.count): \(failures.prefix(3))")
        #expect(largest == 3_032, "largest tick scene at row 3: \(largest)")
        let ticks: [String] = Self.lines(rows, \.ticks)
        #expect(ticks.isEmpty, "only the cursor and the pendulum parts change with the tick: \(ticks.prefix(3))")
        for path in [\TimeglassSceneInspection.keys, \.pendulums, \.cursor, \.records] {
            let found: [String] = Self.lines(rows, path)
            #expect(found.isEmpty, "\(found.count): \(found.prefix(3))")
        }
        // A tick past the judgement keeps the bobs swinging (the pendulum records follow the readout, checked above)
        // and the verdict unchanged (the verdict part equals tick 0's, checked above).
        var swinging: Int = 0
        var index: Int = 0
        while index < rows.count {
            let first: TimeglassSweepRow = rows[index]
            var end: Int = index
            while end < rows.count && rows[end].id == first.id && rows[end].label == first.label { end += 1 }
            if let verdictTick = Self.verdictTick(first.verdict), verdictTick + 1 < end - index {
                let at: [String] = Self.pendulumRecords(rows[index + verdictTick])
                for later in (index + verdictTick + 1)..<end where Self.pendulumRecords(rows[later]) != at {
                    swinging += 1
                }
            }
            index = end
        }
        #expect(swinging > 0, "bobs move on after the judgement in \(swinging) tick scenes")
    }

    /// The tick of a verdict record ("synced:<t>" or "contact:<t>:…"), or nil.
    static func verdictTick(_ verdict: String?) -> Int? {
        guard let verdict else { return nil }
        let fields: [Substring] = verdict.split(separator: ":")
        guard fields.count >= 2 else { return nil }
        return Int(fields[1])
    }

    /// The pendulum part records of a row, in order.
    static func pendulumRecords(_ row: TimeglassSweepRow) -> [String] {
        var found: [String] = []
        for (position, kind) in row.kinds.enumerated() where kind == .pendulum { found.append(row.records[position]) }
        return found
    }

    @Test func layoutFollowsTheLine() throws {
        #expect(Compiler.tickPitch == 0.5 && Compiler.presentZ == 1.0 && Compiler.dialZ == 2.40)
        let all: [Entry] = try Self.entries()
        var off: [String] = []
        for entry in all {
            let level: Level = entry.level
            for position in 0..<level.width {
                let expected: Double = Double(position) - Double(level.width - 1) / 2
                if Compiler.lineX(level, position).bitPattern != expected.bitPattern {
                    off.append("\(level.id) x \(position)")
                }
            }
            for tick in 0...level.horizon {
                let expected: Double = 0.20 - 0.5 * Double(tick)
                if Compiler.tickZ(tick).bitPattern != expected.bitPattern { off.append("\(level.id) t \(tick)") }
            }
        }
        #expect(off.isEmpty, "lineX and tickZ bit for bit: \(off.prefix(3))")
        // Every sweep scene and every fixture at tier 0: lowest y exactly 0 (the bed's bottom), highest y 1.96 (the
        // beam's top) within 1e-9, every vertex inside the bed's plan rectangle (FR-R03G1904-002, research D1).
        var scenes: [TimeglassSweepRow] = Self.sweep
        for four in try Self.fixtureRows() { scenes += four }
        var outside: [String] = []
        for row in scenes where row.failure == nil {
            if row.lowestY != 0 || !Self.near(row.highestY, 1.96) {
                outside.append("\(row.id) \(row.label) tier \(row.tier): y \(row.lowestY) … \(row.highestY)")
            }
            if row.bedReach > Self.tolerance {
                outside.append("\(row.id) \(row.label) tier \(row.tier): \(row.bedReach) past the bed")
            }
        }
        #expect(outside.isEmpty, "\(outside.count): \(outside.prefix(3))")
        #expect(scenes.count == 820)
        let bounds: [String] = Self.lines(scenes, \.bounds)
        #expect(bounds.isEmpty, "bounding sphere and camera: \(bounds.prefix(3))")
    }

    @Test func groundFrameMarksAndWindowFollowTheLevel() throws {
        var rows: [TimeglassSweepRow] = Self.sweep + Self.tickSweep
        for four in try Self.fixtureRows() { rows += four }
        let found: [String] = Self.lines(rows, \.levelOnly)
        #expect(found.isEmpty, "\(found.count): \(found.prefix(3))")
        let all: [Entry] = try Self.entries()
        var single: Int = 0
        for entry in all where entry.level.window[0] == entry.level.window[1] { single += 1 }
        #expect(single == 62, "one rail on 62 levels: \(single)")
        // The frame: one bevelled box (W + 0.40) × 0.12 × 0.12, bevel 0.03, 380 / 588 at row 0.
        let entry: Entry = all[0]
        let snapshot: Snapshot = try Compiler.compile(entry.level, schedule: entry.target, tick: 10, tier: 0)
        let frame: TimeglassScenePart? = Self.part(snapshot, .frame, 0)
        #expect(frame?.mesh.positions.count == 380 && frame?.mesh.triangleCount == 588 && frame?.records == "4")
        #expect(Self.part(snapshot, .ground, 0)?.records == "4,1,10")
        #expect(Self.part(snapshot, .window, 0)?.records == "10,10")
        #expect(Self.part(snapshot, .window, 0)?.mesh.positions.count == 380, "one rail at row 0")
        // The four level-only parts equal across start, target and every tick of a level, on every row.
        let start: Snapshot = try Compiler.compile(entry.level, schedule: entry.level.startSchedule, tick: 3, tier: 0)
        #expect(Self.levelOnlyMeshes(start) == Self.levelOnlyMeshes(snapshot))
    }

    @Test func marksAndDialsShowTheGlyphs() throws {
        var rows: [TimeglassSweepRow] = Self.sweep + Self.tickSweep
        for four in try Self.fixtureRows() { rows += four }
        let marks: [String] = Self.lines(rows, \.levelOnly) + Self.lines(rows, \.dials)
        #expect(marks.isEmpty, "badges, dial glyphs: \(marks.prefix(3))")
        // research D13 `flatPrism` / `extrusion` row: 4, 3 or 12 distinct points of positive area; depths 0.10, 0.04,
        // 0.03; every glyph prism and tag of shapes 0 … 3 builds closed with the model's counts.
        let expected: [[Int]] = [[72, 44], [18, 8], [24, 12], [24, 12]]
        let points: [Int] = [12, 3, 4, 4]
        for shape in 0...3 {
            for radius in [Self.markRadius, Self.dialGlyphRadius, Self.tagRadius] {
                let outline: [Vec2] = try MeshOutline.glyphShape(shape, circumradius: radius)
                #expect(outline.count == points[shape] && Self.signedArea(outline) > 0, "shape \(shape) r \(radius)")
                let prism: Mesh = try Self.badgeShape(shape, radius: radius, centre: Vec3(0, Self.badgeY, 0))
                let tag: Mesh = try Mesh.extrusion(outline: outline, depth: Self.tagDepth, caps: true)
                #expect([prism.positions.count, prism.triangleCount] == expected[shape], "prism \(shape)")
                #expect([tag.positions.count, tag.triangleCount] == expected[shape], "tag \(shape)")
                #expect(Self.closureProblem(prism) == nil && Self.closureProblem(tag) == nil, "closed \(shape)")
            }
        }
        let all: [Entry] = try Self.entries()
        let bed: Mesh = try Self.bedShape(all[0].level)
        #expect(bed.positions.count == 24 && bed.triangleCount == 12 && Self.closureProblem(bed) == nil)
        #expect(Self.bedThickness > 0 && Self.badgeDepth > 0 && Self.tagDepth > 0)
    }

    /// The signed area of an outline (positive when counter-clockwise).
    static func signedArea(_ outline: [Vec2]) -> Double {
        var area: Double = 0
        for i in 0..<outline.count {
            let a: Vec2 = outline[i]
            let b: Vec2 = outline[(i + 1) % outline.count]
            area += a.x * b.y - b.x * a.y
        }
        return area / 2
    }

    @Test func dialsFollowTheSchedule() throws {
        var rows: [TimeglassSweepRow] = Self.sweep + Self.tickSweep
        for four in try Self.fixtureRows() { rows += four }
        let found: [String] = Self.lines(rows, \.dials)
        #expect(found.isEmpty, "dial sectors, glyphs and records equal to the board's holds: \(found.prefix(3))")
        // dial-3 252 / 156 and dial-8 672 / 416 at row 0 (sector rings alone).
        let d: TimeglassDetailRow = Self.detailRows[0]
        var counts: [[Int]] = []
        for loop in [3, 8] {
            let ring: Mesh = try Mesh.sectorRing(around: Vec3(0, Self.dialBase, Self.dialZ), inner: Self.dialInner,
                                                 outer: Self.dialOuter,
                                                 heights: Array(repeating: Self.freeHeight, count: loop),
                                                 share: Self.dialShare, firstSpoke: 0, steps: d.arc)
            counts.append([ring.positions.count, ring.triangleCount])
        }
        #expect(counts == [[252, 156], [672, 416]], "\(counts)")
        // research D13 `sectorRing` row: L ≥ 2, heights 0.06 and 0.18 > 0, share 0.8, first spoke 0,
        // 0 < 0.22 < 0.40.
        var loops: Int = Int.max
        for entry in try Self.entries() { loops = min(loops, entry.level.loop) }
        #expect(loops >= 2 && Self.freeHeight > 0 && Self.heldHeight > Self.freeHeight)
        #expect(Self.dialShare > 0 && Self.dialShare < 1 && 0 < Self.dialInner && Self.dialInner < Self.dialOuter)
        // The pointer reaches X_k + 0.60, the next dial's sector edge X_{k+1} − 0.40 at most touching (research D2).
        #expect(Self.pointerReach + Self.pointerRadius <= 1 - Self.dialOuter + Self.tolerance)
    }

    @Test func echoesFollowTheRun() throws {
        var rows: [TimeglassSweepRow] = Self.sweep + Self.tickSweep
        for four in try Self.fixtureRows() { rows += four }
        let found: [String] = Self.lines(rows, \.echoes)
        #expect(found.isEmpty, "one echo per tick at the run's position, sphere or box by `held`: \(found.prefix(3))")
        // Gap between echoes ≥ 0.26: pitch 0.5 less two sphere radii (sphere to box 0.28, box to box 0.30).
        let gap: Double = Self.tickPitch - 2 * Self.echoRadius
        #expect(Self.near(gap, 0.26) && Self.tickPitch - Self.echoRadius - Self.echoBox / 2 > gap)
        // Measured on pt-001's target echoes at row 0: consecutive shapes never overlap along z.
        let entry: Entry = try Self.entries()[0]
        let truth: TimeglassSceneTruth = Self.truth(entry.level, entry.target)
        var lastFar: Double = Double.infinity
        var least: Double = Double.infinity
        for row in truth.readout.ticks {
            let heldIn: Bool = row.tick > 0 && row.held[0]
            let shape: Mesh = try Mesh.dialMark(at: Vec3(Self.x(entry.level, row.positions[0]), Self.echoY,
                                                         Self.z(row.tick)), adjustable: !heldIn,
                                                radius: Self.echoRadius, cubeSize: Self.echoBox, cubeBevel: 0,
                                                sphereSegments: 3, bevelSegments: 3)
            var nearZ: Double = -Double.infinity
            var farZ: Double = Double.infinity
            for p in shape.positions {
                nearZ = max(nearZ, p.z)
                farZ = min(farZ, p.z)
            }
            if lastFar.isFinite { least = min(least, lastFar - nearZ) }
            lastFar = farZ
        }
        #expect(least >= 0.26 - Self.tolerance, "least echo gap \(least)")
        // research D13 `Mesh.sphere` / `dialMark` row: radii 0.05, 0.12, 0.22 > 0; segments ≥ 2; finite centres.
        var segments: Int = Int.max
        for d in Self.detailRows { segments = min(segments, d.echo, d.sphere) }
        #expect(segments >= 2 && Self.pointerRadius > 0 && Self.echoRadius > 0 && Self.bobRadius > 0)
    }

    @Test func pendulumsHangAtTheTick() throws {
        var rows: [TimeglassSweepRow] = Self.sweep + Self.tickSweep
        for four in try Self.fixtureRows() { rows += four }
        let found: [String] = Self.lines(rows, \.pendulums)
        #expect(found.isEmpty, "shadow, rod, bob and tag at the tick's position: \(found.prefix(3))")
        // The four shapes at row 0: shadow 52 / 96, rod 44 / 72, free bob 145 / 264, locked bob 380 / 588; the tag
        // at z 1.23 … 1.26; gaps tag ≥ 0.01, shadow ≥ 0.24.
        let level: Level = try Fixtures.locked()
        let d: TimeglassDetailRow = Self.detailRows[0]
        let free: [Mesh] = try Self.pendulumShapes(level, 0, position: level.pivots[0], d)
        let held: [Mesh] = try Self.pendulumShapes(level, 1, position: level.pivots[1], d)
        var counts: [[Int]] = []
        for mesh in [free[0], free[1], free[2], held[2]] { counts.append([mesh.positions.count, mesh.triangleCount]) }
        #expect(counts == [[52, 96], [44, 72], [145, 264], [380, 588]], "\(counts)")
        let tag: (lo: Vec3, hi: Vec3) = Self.box(free[3])
        #expect(Self.near(tag.lo.z, 1.23) && Self.near(tag.hi.z, 1.26), "tag z \(tag.lo.z) … \(tag.hi.z)")
        let ball: (lo: Vec3, hi: Vec3) = Self.box(free[2])
        let cube: (lo: Vec3, hi: Vec3) = Self.box(held[2])
        let shadow: (lo: Vec3, hi: Vec3) = Self.box(free[0])
        #expect(tag.lo.z - ball.hi.z >= 0.01 - Self.tolerance && tag.lo.z - cube.hi.z >= 0.01 - Self.tolerance,
                "tag gap \(tag.lo.z - ball.hi.z)")
        #expect(ball.lo.y - shadow.hi.y >= 0.24 - Self.tolerance && cube.lo.y - shadow.hi.y >= 0.24 - Self.tolerance,
                "shadow gap \(ball.lo.y - shadow.hi.y)")
        // research D13 `bevelledBox` clamp row: bevels 0.03 < 0.06, 0.015 < 0.02, 0.06 < 0.18; the echo box radius 0.
        #expect(Self.beamBevel < Self.beamSide / 2 && Self.railBevel < Self.railHeight / 2
                && Self.bobBevel < Self.bobCube / 2)
        // research D13 `Mesh.capsule` row (the rod): radius 0.03 > 0; segments ≥ 2; length ≥ 1.22.
        var capsule: Int = Int.max
        for row in Self.detailRows { capsule = min(capsule, row.capsule) }
        #expect(capsule >= 2 && Self.rodRadius > 0 && Self.near(Self.pivotY - Self.bobY, 1.22))
    }

    /// The axis-aligned box of a mesh.
    static func box(_ mesh: Mesh) -> (lo: Vec3, hi: Vec3) {
        var lo: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
        var hi: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
        for p in mesh.positions {
            lo = Vec3(min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z))
            hi = Vec3(max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z))
        }
        return (lo, hi)
    }

    @Test func cursorMarksTheTick() throws {
        var rows: [TimeglassSweepRow] = Self.sweep + Self.tickSweep
        for four in try Self.fixtureRows() { rows += four }
        let found: [String] = Self.lines(rows, \.cursor)
        #expect(found.isEmpty, "the cursor at z_s and one pointer per dial at slot s mod L: \(found.prefix(3))")
        // fx-small at tick 11: slot 3 of 4, θ = 3π/2, the pointer of dial 0 at (X_0 − 0.55, 0.16, 2.40).
        let small: Level = try Fixtures.fxSmall()
        let snapshot: Snapshot = try Compiler.compile(small, schedule: Fixtures.fxSolution, tick: 11, tier: 0)
        #expect(Self.part(snapshot, .cursor, 0)?.records == "11,3")
        let pointer: Vec3 = Self.pointerCentre(small, 0, tick: 11)
        #expect(Self.near(pointer, Vec3(-1 - 0.55, 0.16, 2.40)), "\(pointer)")
        // research D13 `Mesh.capsule` row (the cursor): radius 0.025 > 0; length W + 0.20 ≥ 2.2.
        var width: Int = Int.max
        for entry in try Self.entries() { width = min(width, entry.level.width) }
        #expect(Self.cursorRadius > 0 && Double(width) + 2 * Self.cursorOverhang >= 2.2 - Self.tolerance)
    }

    @Test func verdictFollowsThePhysicalJudge() throws {
        var rows: [TimeglassSweepRow] = Self.sweep + Self.tickSweep
        for four in try Self.fixtureRows() { rows += four }
        let found: [String] = Self.lines(rows, \.verdict)
        #expect(found.isEmpty, "rings, frame or nothing by `physicalJudge`: \(found.prefix(3))")
        var impossible: Int = 0
        for row in rows where row.verdict == "impossible" || row.verdict?.hasPrefix("unsynced") == true {
            impossible += 1
        }
        #expect(impossible == 0, "the verdict is never `impossible` or `unsynced`")
        // Synced ring 125 / 192 at row 0; contact frame 25 / 32 on every row.
        let d: TimeglassDetailRow = Self.detailRows[0]
        let ring: Mesh = try Mesh.band(inner: Self.ringInner, outer: Self.ringOuter, bottom: -Self.ringHalf,
                                       top: Self.ringHalf, segments: d.ring)
        let frame: Mesh = try Mesh.band(inner: Self.ringInner, outer: Self.ringOuter, bottom: -Self.ringHalf,
                                        top: Self.ringHalf, segments: 4)
        let ringCounts: [Int] = [ring.positions.count, ring.triangleCount]
        let frameCounts: [Int] = [frame.positions.count, frame.triangleCount]
        #expect(ringCounts == [125, 192] && frameCounts == [25, 32], "ring \(ringCounts), frame \(frameCounts)")
        // research D13 `Mesh.band` row: 0 ≤ inner 0 or 0.16 < outer 0.21 or 0.24; bottom < top; segments ≥ 4.
        var ringSegments: Int = Int.max
        for row in Self.detailRows { ringSegments = min(ringSegments, row.ring) }
        #expect(ringSegments >= 4 && Self.ringInner < Self.ringOuter && Self.shadowRadius > 0)
        #expect(-Self.ringHalf < Self.ringHalf && Self.shadowBottom < Self.shadowTop)
        // An unsynchronized scene has no verdict part; cx-swap's start reads `impossible` but draws its contact.
        let swap: Snapshot = try Compiler.compile(try Fixtures.cxSwap(), schedule: try Fixtures.cxSwap().startSchedule,
                                                  tick: 3, tier: 0)
        #expect(swap.judgement == "impossible" && swap.verdict == "contact:3:0,1s@3")
    }

    @Test func focusTickFollowsTheJudge() throws {
        let all: [Entry] = try Self.entries()
        var off: [String] = []
        for entry in all {
            for schedule in [entry.level.startSchedule, entry.target] {
                let expected: Int = Self.expectedFocus(entry.level, Self.truth(entry.level, schedule))
                let tick: Int = Compiler.focusTick(entry.level, schedule)
                if tick != expected { off.append("\(entry.level.id) \(schedule.line): \(tick), expected \(expected)") }
            }
        }
        #expect(off.isEmpty, "\(off.count): \(off.prefix(3))")
        var stills: [Int] = []
        for index in Self.pinnedIndices { stills.append(Compiler.focusTick(all[index].level, all[index].target)) }
        #expect(stills == Self.stillTicks, "still ticks \(stills)")
        #expect(Compiler.focusTick(all[92].level, all[92].target) == 9, "pt-093 target")
        #expect(Compiler.focusTick(all[10].level, all[10].level.startSchedule) == 3, "pt-011 start")
        let small: Level = try Fixtures.fxSmall()
        let wide: Level = try Fixtures.wide()
        #expect(Compiler.focusTick(small, small.startSchedule) == 6)
        #expect(Compiler.focusTick(wide, wide.startSchedule) == 60)
    }

    @Test func recordsEqualTheRun() throws {
        var rows: [TimeglassSweepRow] = Self.sweep + Self.tickSweep
        for four in try Self.fixtureRows() { rows += four }
        let found: [String] = Self.lines(rows, \.records)
        #expect(found.isEmpty, "\(found.count): \(found.prefix(3))")
        for scene in Self.knownScenes {
            let digest: String = Self.knownRows(scene)?[0].recordsDigest ?? ""
            #expect(digest.hasPrefix(scene.records), "\(scene.id) \(scene.label) records digest \(digest)")
        }
        guard let first = Self.rows(entry: 0, which: 1)?[0] else {
            Issue.record("pt-001 target missing")
            return
        }
        #expect(first.recordsDigest == "c14dd812743250d8a28586d89b32e23d237a1e18b58a7ab5f1553395927ced35")
        let lines: [Substring] = first.recordsText.split(separator: "\n")
        let expected: [String] = ["ground 0 4,1,10", "frame 0 4", "marks 0 1", "window 0 10,10", "dial 0 11",
                                  "echoes 0 1,1,1,1,1,1,1,1,1,1,1|1111111111", "pendulum 0 2,1m", "cursor 0 10,0",
                                  "verdict 0 synced:10"]
        #expect(lines.count == expected.count + 2, "\(lines.count) lines")
        for (index, line) in expected.enumerated() where index < lines.count {
            #expect(String(lines[index]) == line, "pt-001 line \(index): \(lines[index])")
        }
        #expect(Self.sha(Self.recordTexts()) == "616bd19971dd9c7750c04dd2798833c7cda69d5a18dd5162038b69e8426762e5",
                "the records digest over the 200 scenes (SC-R03G1904-004)")
    }

    @Test func oneToggleChangesOnlyItsPendulum() throws {
        let rows: [TimeglassStepRow] = Self.stepRows
        #expect(rows.count == 366, "366 witness steps: \(rows.count)")
        var dial: Int = 0
        var echoes: Int = 0
        var pendulum: Int = 0
        var verdict: Int = 0
        var other: [String] = []
        var records: Int = 0
        for row in rows {
            if let failure = row.failure { other.append("\(row.id) step \(row.step): \(failure)") }
            if row.recordsDiffer { records += 1 }
            for name in row.changed {
                if name == "dial \(row.pendulum)" {
                    dial += 1
                } else if name == "echoes \(row.pendulum)" {
                    echoes += 1
                } else if name == "pendulum \(row.pendulum)" {
                    pendulum += 1
                } else if name == "verdict 0" {
                    verdict += 1
                } else {
                    other.append("\(row.id) step \(row.step): \(name)")
                }
            }
        }
        #expect(dial == 366 && echoes == 366 && pendulum == 343 && verdict == 159,
                "dial \(dial), echoes \(echoes), pendulum \(pendulum), verdict \(verdict) (research D7)")
        #expect(other.isEmpty, "0 other changes: \(other.prefix(3))")
        #expect(records == 366, "every step changes the records: \(records)")
    }

    @Test func fixturesAreR03G1901s() throws {
        let levels: [Level] = [try Fixtures.fxSmall(), try Fixtures.cxSwap(), try Fixtures.cxAfter(),
                               try Fixtures.locked(), try Fixtures.wide()]
        for level in levels {
            #expect(level.fingerprint == Fixtures.fingerprints[level.id], "\(level.id) fingerprint (R03-G19-01)")
        }
        #expect(Fixtures.fingerprints.count == 5)
        #expect(Fixtures.fxSolution.line == "-|-|2|1,2" && Fixtures.cxAfterSolution.line == "1|0")
        // id, label, tick, parts, row 0 and row 3 vertices / triangles, judgement, records digest (8 hex).
        let model: [(String, String, Int, Int, [Int], String, String)] = [
            ("r03-g19-fx-small", "start", 6, 15, [5_304, 7_232, 2_276, 2_500], "contact:6:0,1", "295620c3"),
            ("r03-g19-fx-small", "target", 11, 15, [5_498, 7_200, 2_470, 2_516], "synced:11", "1818e8ca"),
            ("r03-g19-cx-swap", "start", 3, 12, [2_987, 4_188, 1_225, 1_316], "impossible", "a48d2960"),
            ("r03-g19-cx-after", "target", 3, 12, [3_060, 4_132, 1_298, 1_292], "synced:3", "fc1ef2b1"),
            ("r03-g19-wide", "start", 60, 14, [17_831, 26_544, 7_987, 10_196], "unsynced", "0f5fc4f6"),
        ]
        let fixtures: [[TimeglassSweepRow]] = try Self.fixtureRows()
        #expect(fixtures.count == model.count)
        for (index, four) in fixtures.enumerated() where index < model.count && four.count == 4 {
            let m: (String, String, Int, Int, [Int], String, String) = model[index]
            let counts: [Int] = [four[0].vertexCount, four[0].triangleCount, four[3].vertexCount,
                                 four[3].triangleCount]
            #expect(four[0].id == m.0 && four[0].label == m.1 && four[0].tick == m.2 && four[0].kinds.count == m.3,
                    "\(m.0) \(m.1): tick \(four[0].tick), \(four[0].kinds.count) parts")
            #expect(counts == m.4 && four[0].judgement == m.5, "\(m.0) \(m.1): \(counts) \(four[0].judgement)")
            #expect(four[0].recordsDigest.hasPrefix(m.6), "\(m.0) \(m.1) records \(four[0].recordsDigest)")
            var open: [String] = []
            for row in four {
                if row.failure != nil || row.detailRow != row.tier { open.append("tier \(row.tier)") }
                open += row.inspection.all
            }
            #expect(open.isEmpty, "\(m.0) \(m.1): \(open.prefix(3))")
        }
        // fx-small's solution records text and the cx-swap lines, line for line (spec §Model predictions).
        let solution: String = """
            ground 0 11,3,16
            frame 0 11
            marks 0 8,4,10
            window 0 8,16
            dial 0 0000
            dial 1 0001
            dial 2 0011
            echoes 0 7,8,9,8,7,6,5,6,7,8,9,8,7,6,5,6,7|0000000000000000
            echoes 1 5,4,5,6,6,5,4,5,5,6,5,4,4,5,6,5,5|0001000100010001
            echoes 2 8,9,10,10,10,9,8,8,8,9,10,10,10,9,8,8,8|0011001100110011
            pendulum 0 7,8m
            pendulum 1 5,4m
            pendulum 2 9,10m
            cursor 0 11,3
            verdict 0 synced:11
            readout 3adfb972f8e119137762fd652ec79c70f4589e871edc9e9874b93f925b831ec8
            judgement synced:11

            """
        if fixtures.count == 5 {
            #expect(fixtures[1][0].recordsText == solution, "fx-small solution records text")
            #expect(fixtures[1][0].recordsDigest == "1818e8ca6264251bba62b99c145d9be202665db49b565b29588f08f3dcbb8278")
            let swap: TimeglassSweepRow = fixtures[2][0]
            for line in ["echoes 0 3,2,1,2,3,4,5,4|0000000", "echoes 1 4,3,2,1,0,1,2,3|0000000", "pendulum 0 3,2m",
                         "pendulum 1 2,1m", "verdict 0 contact:3:0,1s@3", "judgement impossible"] {
                #expect(swap.recordsText.contains(line + "\n"), "cx-swap: \(line)")
            }
            #expect(swap.recordsDigest == "a48d296086bd071b35d5f40999b7281daf0a9c6459f97dbd1c224bbccce029c1")
        }
    }

    @Test func glyphShapeMatchesHueGlyph() throws {
        // `glyphShape(k, r)` equals `hueGlyph(HueStep(wrapping: 3 k).glyph, r)` bit for bit for the four pendulums
        // (analyze A13); research D13 `glyphShape` row: radii 0.30, 0.16, 0.10 finite and > 0, so it never throws.
        for k in 0...3 {
            let glyph: HueGlyph = HueStep(wrapping: 3 * k).glyph
            #expect(glyph.shape == k, "HueStep(wrapping: \(3 * k)).glyph.shape")
            for radius in [Self.markRadius, Self.dialGlyphRadius, Self.tagRadius] {
                #expect(radius.isFinite && radius > 0)
                let shape: [Vec2] = try MeshOutline.glyphShape(k, circumradius: radius)
                let hue: [Vec2] = try MeshOutline.hueGlyph(glyph, circumradius: radius)
                var same: Bool = shape.count == hue.count
                for i in 0..<min(shape.count, hue.count)
                where shape[i].x.bitPattern != hue[i].x.bitPattern || shape[i].y.bitPattern != hue[i].y.bitPattern {
                    same = false
                }
                #expect(same, "glyph \(k) radius \(radius)")
            }
        }
        // Every badge, dial glyph and tag of the scenes is rebuilt from `glyphShape` in the inspections.
        var rows: [TimeglassSweepRow] = Self.sweep
        for four in try Self.fixtureRows() { rows += four }
        let shapes: [String] = Self.lines(rows, \.levelOnly) + Self.lines(rows, \.dials)
            + Self.lines(rows, \.pendulums)
        #expect(shapes.isEmpty, "\(shapes.prefix(3))")
    }

    @Test func counterexamplesAreCaught() throws {
        let all: [Entry] = try Self.entries()
        // cx1: pt-001's witness schedule `0|-`: echo 1 is a box and the bob stays on 1.
        let first: Entry = all[0]
        let witness: [TimeglassSchedule] = Self.witnesses.first ?? []
        #expect(witness.count >= 2 && witness[1].line == "0|-", "pt-001 witness of \(witness.count) schedules")
        if witness.count >= 2 {
            let truth: TimeglassSceneTruth = Self.truth(first.level, witness[1])
            let tick: Int = Self.expectedFocus(first.level, truth)
            let snapshot: Snapshot = try Compiler.compile(first.level, schedule: witness[1], tick: tick, tier: 0)
            let echo: TimeglassEchoRecord? = snapshot.echoes.first
            let opening: [Int] = Array((echo?.positions ?? []).prefix(2))
            #expect(echo?.held.first == true && opening == [1, 1], "\(String(describing: echo))")
            let rows: TimeglassSweepRow = Self.row(first.level, schedule: witness[1], label: "cx1", tier: 0)
            #expect(rows.inspection.echoes.isEmpty, "\(rows.inspection.echoes.prefix(2))")
        }
        let cx: TimeglassCounterexamples = Self.counterexamples(all)
        #expect(cx.readings == 8_529 && cx.differ == 3_175 && cx.firstDiffer == "pt-001:0|-:t1",
                "cx1 \(cx.readings) \(cx.differ) \(cx.firstDiffer)")
        #expect(cx.heldMismatch == 0, "TimeglassTick.held is slot (t − 1) mod L on every reading")
        // cx2: pt-058's start `-|0,1|-`: contact:1:0,1s@9, the frame at X(4.5) and z −0.05; the only swap of 75.
        let swap: Entry = all[57]
        #expect(swap.level.id == "pt-058" && swap.level.startSchedule.line == "-|0,1|-")
        let swapped: Snapshot = try Compiler.compile(swap.level, schedule: swap.level.startSchedule, tick: 1, tier: 0)
        #expect(swapped.verdict == "contact:1:0,1s@9", "\(String(describing: swapped.verdict))")
        if let frame = Self.part(swapped, .verdict, 0) {
            let expected: Mesh = try Mesh.band(inner: Self.ringInner, outer: Self.ringOuter, bottom: -Self.ringHalf,
                                               top: Self.ringHalf, segments: 4)
                .translated(by: Vec3(Self.x(swap.level, 0) + 4.5, Self.echoY, -0.05))
            #expect(Self.meshDifference(frame.mesh, expected) == nil, "the frame halfway")
        } else {
            Issue.record("pt-058: no verdict part")
        }
        #expect(cx.contacts == 75 && cx.swaps == 1 && cx.firstSwap == "pt-058:contact:1:0,1s@9",
                "cx2 \(cx.contacts) \(cx.swaps) \(cx.firstSwap)")
        // cx3: pt-049's target `0,1|0,1|0,1|0`: synced:7, rings at tick 7 and no frame although both bobs stand on 4
        // at tick 8; 1 of the 100 targets.
        let after: Entry = all[48]
        #expect(after.level.id == "pt-049" && after.target.line == "0,1|0,1|0,1|0")
        let won: Snapshot = try Compiler.compile(after.level, schedule: after.target, tick: 7, tier: 0)
        #expect(won.verdict == "synced:7" && Self.part(won, .verdict, 0)?.mesh.positions.count
                    == after.level.pendulumCount * Self.ringCounts[0].v, "rings, no frame")
        let run: TimeglassReadout = Run.readout(after.level, after.target)
        #expect(run.ticks.count > 8 && run.ticks[8].positions == [4, 4] && run.ticks[8].contact != nil)
        #expect(cx.targets == 100 && cx.laterContacts == 1 && cx.firstLater == "pt-049:synced:7:t8",
                "cx3 \(cx.targets) \(cx.laterContacts) \(cx.firstLater)")
    }

    /// The counts of spec §Counterexamples 1 … 3 over the witness settings and the targets, written from the
    /// readout and the schedules (no compile).
    struct TimeglassCounterexamples: Sendable {
        /// cx1: the echo readings of ticks 1 … H over the witness settings (n · H each).
        var readings: Int = 0
        /// cx1: the readings whose slot (t − 1) mod L and slot t mod L flags differ.
        var differ: Int = 0
        /// cx1: the first such reading, "<id>:<line>:t<t>".
        var firstDiffer: String = "none"
        /// Readings where `TimeglassTick.held` differs from slot (t − 1) mod L (0 expected).
        var heldMismatch: Int = 0
        /// cx2: the contact judgements over the witness settings.
        var contacts: Int = 0
        /// cx2: the swaps among them.
        var swaps: Int = 0
        /// cx2: the first swap, "<id>:<verdict record>".
        var firstSwap: String = "none"
        /// cx3: the targets.
        var targets: Int = 0
        /// cx3: the synchronized targets with a later contact in the readout.
        var laterContacts: Int = 0
        /// cx3: the first, "<id>:synced:<t>:t<u>".
        var firstLater: String = "none"
    }

    /// Counts the three counterexamples over the 466 witness settings and the 100 targets.
    static func counterexamples(_ all: [Entry]) -> TimeglassCounterexamples {
        var found: TimeglassCounterexamples = TimeglassCounterexamples()
        for (index, schedules) in witnesses.enumerated() where index < all.count {
            let level: Level = all[index].level
            for schedule in schedules {
                let truth: TimeglassSceneTruth = Self.truth(level, schedule)
                for k in 0..<level.pendulumCount {
                    for tick in 1...level.horizon {
                        found.readings += 1
                        let previous: Bool = schedule.holds[(tick - 1) % level.loop].contains(k)
                        let current: Bool = schedule.holds[tick % level.loop].contains(k)
                        if truth.readout.ticks[tick].held[k] != previous { found.heldMismatch += 1 }
                        if previous != current {
                            found.differ += 1
                            if found.firstDiffer == "none" {
                                found.firstDiffer = "\(level.id):\(schedule.line):t\(tick)"
                            }
                        }
                    }
                }
                if let verdict = truth.verdict, verdict.contact {
                    found.contacts += 1
                    if verdict.swapped {
                        found.swaps += 1
                        if found.firstSwap == "none" { found.firstSwap = "\(level.id):\(verdict.text)" }
                    }
                }
            }
        }
        for entry in all {
            found.targets += 1
            let truth: TimeglassSceneTruth = Self.truth(entry.level, entry.target)
            guard case let .synced(tick) = truth.physical else { continue }
            for row in truth.readout.ticks where row.tick > tick && row.contact != nil {
                found.laterContacts += 1
                if found.firstLater == "none" { found.firstLater = "\(entry.level.id):synced:\(tick):t\(row.tick)" }
                break
            }
        }
        return found
    }

    // MARK: T-R03G1904-013 — bounded geometry on every tier (US2)

    @Test func everySceneFitsItsTier() throws {
        #expect(TimeglassSceneDetail.table.count == 4)
        for (index, row) in Self.detailRows.enumerated() where index < TimeglassSceneDetail.table.count {
            let detail: TimeglassSceneDetail = TimeglassSceneDetail.table[index]
            let actual: [Int] = [detail.tier, detail.bevelSegments, detail.sphereSegments, detail.capsuleSegments,
                                 detail.ringSegments, detail.arcSteps, detail.echoSegments]
            #expect(actual == [index, row.bevel, row.sphere, row.capsule, row.ring, row.arc, row.echo],
                    "detail row \(index) (research D6)")
        }
        var budgets: [FamilyBudget] = []
        for tier in 0...3 { budgets.append(try FamilyBudget.round3(.temporalPuzzles, tier: tier)) }
        let rows: [TimeglassSweepRow] = Self.sweep
        #expect(rows.count == 800)
        var over: [String] = []
        var steps: Int = 0
        for row in rows where row.failure == nil {
            let budget: FamilyBudget = budgets[row.tier]
            var sum: Int = 0
            for v in row.vertices { sum += v }
            if row.detailRow != row.tier { steps += 1 }
            if row.vertexCount > budget.maxVertices || row.drawCalls > budget.maxDrawCalls
                || row.kinds.count > budget.maxInstances || row.drawCalls != row.kinds.count || row.kinds.count > 18
                || row.vertexCount != sum {
                over.append("\(row.id) \(row.label) tier \(row.tier): \(row.vertexCount) / \(row.drawCalls)")
            }
        }
        #expect(over.isEmpty, "\(over.prefix(3))")
        #expect(steps == 0, "no curriculum scene steps down")
        // Each row strictly fewer vertices than the row before, with the same parts and records (so the same echoes,
        // sectors, glyphs, rails, rings and frames); ≤ 18 items, so the plan's `cap` and `invalidItem` cannot fire
        // (research D13).
        var group: Int = 0
        while group + 3 < rows.count {
            for tier in 1...3 {
                let finer: TimeglassSweepRow = rows[group + tier - 1]
                let coarser: TimeglassSweepRow = rows[group + tier]
                #expect(coarser.vertexCount < finer.vertexCount, "\(coarser.id) \(coarser.label) tier \(tier)")
                #expect(coarser.kinds == finer.kinds && coarser.indices == finer.indices
                        && coarser.records == finer.records, "\(coarser.id) \(coarser.label) tier \(tier) parts")
            }
            group += 4
        }
    }

    @Test func overBudgetStepsDown() throws {
        let entry: Entry = try Self.entries()[92]
        #expect(entry.level.id == "pt-093")
        let full: Snapshot = try Compiler.compile(entry.level, schedule: entry.target, tick: 9, tier: 0)
        #expect(full.detailTier == 0 && full.vertexCount == 6_726)
        let standard: FamilyBudget = try FamilyBudget.round3(.temporalPuzzles, tier: 0)
        let tight: FamilyBudget = try FamilyBudget(family: .temporalPuzzles, tier: 0,
                                                   maxInstances: standard.maxInstances,
                                                   maxDrawCalls: standard.maxDrawCalls, maxVertices: 5_000)
        let stepped: Snapshot = try Compiler.compile(entry.level, schedule: entry.target, tick: 9, tier: 0,
                                                     budget: tight)
        #expect(stepped.tier == 0 && stepped.detailTier == 2, "5,000 vertices: row \(stepped.detailTier)")
        #expect(stepped.vertexCount == 4_040 && stepped.vertexCount <= tight.maxVertices)
        #expect(Self.partKeys(stepped) == Self.partKeys(full), "no part is dropped")
        var same: Bool = stepped.parts.count == full.parts.count
        for (position, part) in stepped.parts.enumerated()
        where position < full.parts.count && part.records != full.parts[position].records {
            same = false
        }
        #expect(same && stepped.echoes == full.echoes && stepped.pendulums == full.pendulums
                && stepped.verdict == full.verdict && stepped.recordsDigest == full.recordsDigest, "equal records")
        #expect(stepped.digest != full.digest, "the detail row is part of the digest")
        let row2: Snapshot = try Compiler.compile(entry.level, schedule: entry.target, tick: 9, tier: 2)
        #expect(stepped.parts == row2.parts, "detail row 2 gives tier 2's meshes")
    }

    @Test func tooSmallBudgetIsRefused() throws {
        let entry: Entry = try Self.entries()[92]
        let standard: FamilyBudget = try FamilyBudget.round3(.temporalPuzzles, tier: 0)
        let tiny: FamilyBudget = try FamilyBudget(family: .temporalPuzzles, tier: 0,
                                                  maxInstances: standard.maxInstances,
                                                  maxDrawCalls: standard.maxDrawCalls, maxVertices: 3_000)
        let refusal: SceneError? = Self.budgetRefusal(entry.level, entry.target, tick: 9, budget: tiny)
        #expect(refusal == .budget(tier: 0, vertices: 3_032), "\(String(describing: refusal))")
        #expect(refusal?.reasonCode == Self.reasonCode)
    }

    @Test func rulesBoundFitsEveryTier() throws {
        let vertices: [Int] = [24_535, 22_547, 15_477, 14_233]
        let triangles: [Int] = [36_488, 33_876, 9_688, 8_036]
        let largestParts: [Int] = [4_477, 4_477, 2_904, 2_904]
        let order: [String] = ["ground 0", "frame 0", "marks 0", "window 0", "dial 0", "dial 1", "dial 2", "dial 3",
                               "echoes 0", "echoes 1", "echoes 2", "echoes 3", "pendulum 0", "pendulum 1",
                               "pendulum 2", "pendulum 3", "cursor 0", "verdict 0"]
        var boundBytes: Int = 0
        for row in 0...3 {
            let parts: [TimeglassScenePart] = try Compiler.rulesBoundParts(row: row)
            #expect(parts.count == 18, "row \(row): 18 parts")
            var keys: [String] = []
            var v: Int = 0
            var t: Int = 0
            var largest: Int = 0
            var largestIndices: Int = 0
            var open: [String] = []
            for part in parts {
                keys.append("\(part.kind.rawValue) \(part.index)")
                v += part.mesh.positions.count
                t += part.mesh.triangleCount
                if part.mesh.positions.count > largest {
                    largest = part.mesh.positions.count
                    largestIndices = part.mesh.indices.count
                }
                if row == 0 { boundBytes = max(boundBytes, part.mesh.byteSize) }
                if let problem = Self.closureProblem(part.mesh) {
                    open.append("\(part.kind) \(part.index): \(problem)")
                }
                #expect(part.role == Self.role(part.kind) && part.mesh.positions.count > 0)
            }
            #expect(keys == order, "row \(row) parts \(keys)")
            #expect(v == vertices[row] && t == triangles[row], "rules bound row \(row): \(v) / \(t)")
            #expect(largest == largestParts[row], "largest part row \(row): \(largest)")
            #expect(largest < MeshBudget.default.maxVertices && largestIndices < MeshBudget.default.maxIndices
                    && MeshBudget.default.maxVertices == 262_144 && MeshBudget.default.maxIndices == 1_572_864,
                    "Mesh.merged's .budget cannot fire")
            if row == 0 { #expect(largestIndices == 21_780, "largest part indices \(largestIndices)") }
            #expect(open.isEmpty, "row \(row): \(open.prefix(3))")
        }
        #expect(vertices[0] < Self.budgets[3][2], "row 0 of the rules bound fits tier 3: no legal scene steps down")
        // The memory counts of research D12 (T-R03G1904-019): the rules bound 24,535 / 36,488 (above); the level-only
        // parts ≤ 1,302 / 1,852 at row 0 over the curriculum; pt-093's target 6,726 / 8,084; the largest cached
        // curriculum part 27,136 bytes. The 2,008,096-byte snapshot, the 1,026,696 GPU bytes and the 4,124,672-byte
        // cache follow by arithmetic.
        var levelV: Int = 0
        var levelT: Int = 0
        var cached: Int = 0
        for row in Self.sweep where row.tier == 0 {
            levelV = max(levelV, row.levelOnlyCounts[0])
            levelT = max(levelT, row.levelOnlyCounts[1])
            cached = max(cached, row.largestCachedBytes)
        }
        #expect(levelV == 1_302 && levelT == 1_852, "level-only parts \(levelV) / \(levelT)")
        #expect(cached == 27_136, "largest cached curriculum part \(cached) bytes")
        let largest: TimeglassSweepRow? = Self.rows(entry: 92, which: 1)?[0]
        #expect(largest?.vertexCount == 6_726 && largest?.triangleCount == 8_084)
        #expect(boundBytes == 230_384, "largest rules-bound part \(boundBytes) bytes")
        #expect(64 * vertices[0] + 12 * triangles[0] == 2_008_096 && 24 * vertices[0] + 12 * triangles[0] == 1_026_696
                && 152 * cached == 4_124_672 && 64 * 6_726 + 12 * 8_084 == 527_472, "research D12's bytes")
        // Every merge has at least one shape: n ≥ 1 and H ≥ 1 on every level.
        var fewest: Int = Int.max
        for entry in try Self.entries() { fewest = min(fewest, entry.level.pendulumCount, entry.level.horizon) }
        #expect(fewest >= 1)
    }

    @Test func budgetsExistForEveryTier() throws {
        for tier in 0...3 {
            let budget: FamilyBudget = try FamilyBudget.round3(.temporalPuzzles, tier: tier)
            #expect([budget.maxInstances, budget.maxDrawCalls, budget.maxVertices] == Self.budgets[tier],
                    "tier \(tier) budget")
        }
        var unknown: Bool = false
        do throws(BatchPlanError) {
            _ = try FamilyBudget.round3(.temporalPuzzles, tier: 4)
        } catch {
            unknown = true
        }
        #expect(unknown, "no budget beyond tier 3")
        let entry: Entry = try Self.entries()[0]
        #expect(Self.refusal(entry.level, entry.target, tick: 10, tier: 4) == .tier(4),
                "tier is checked before a budget (`unknownBudget` → `.tier` cannot fire)")
    }

    // MARK: T-R03G1904-015 — well-formed meshes (US3)

    @Test func everyPartIsClosed() {
        var open: [String] = []
        var parts: Int = 0
        for rows in [Self.sweep, Self.tickSweep] {
            for row in rows {
                parts += row.closure.count
                for (position, problem) in row.closure.enumerated() {
                    if let problem {
                        open.append("\(row.id) \(row.label) t\(row.tick) tier \(row.tier) part \(position): \(problem)")
                    }
                    if (3 * row.triangles[position]) % 2 != 0 { open.append("\(row.id) part \(position): odd 3 T") }
                }
            }
        }
        #expect(Self.sweep.count == 800 && Self.tickSweep.count == 1_548)
        #expect(open.isEmpty, "\(open.count) open meshes: \(open.prefix(5))")
        #expect(parts >= (800 + 1_548) * 8)
    }

    @Test func edgeLevelsAreClosed() throws {
        let all: [Entry] = try Self.entries()
        var cases: [(Level, TimeglassSchedule, String)] = [
            (all[0].level, all[0].target, "pt-001 target (held at every tick)"),
            (all[57].level, all[57].level.startSchedule, "pt-058 start (a swap)"),
            (all[92].level, all[92].target, "pt-093 target (four pendulums with locks)"),
        ]
        let small: Level = try Fixtures.fxSmall()
        let swap: Level = try Fixtures.cxSwap()
        let after: Level = try Fixtures.cxAfter()
        let locked: Level = try Fixtures.locked()
        let wide: Level = try Fixtures.wide()
        cases.append((small, small.startSchedule, "fx-small start"))
        cases.append((small, Fixtures.fxSolution, "fx-small solution"))
        cases.append((swap, swap.startSchedule, "cx-swap start"))
        cases.append((after, Fixtures.cxAfterSolution, "cx-after 1|0"))
        cases.append((locked, locked.startSchedule, "locked start"))
        cases.append((wide, wide.startSchedule, "wide start (width 24, H 120, L 8, 121 echoes per stack)"))
        var jobs: [(level: Level, schedule: TimeglassSchedule, tag: String, tier: Int)] = []
        for (level, schedule, tag) in cases {
            for tier in 0...3 { jobs.append((level, schedule, tag, tier)) }
        }
        let box: TimeglassLineBox = TimeglassLineBox()
        let work: [(level: Level, schedule: TimeglassSchedule, tag: String, tier: Int)] = jobs
        DispatchQueue.concurrentPerform(iterations: work.count) { (index: Int) in
            let job: (level: Level, schedule: TimeglassSchedule, tag: String, tier: Int) = work[index]
            let row: TimeglassSweepRow = Self.row(job.level, schedule: job.schedule, label: job.tag, tier: job.tier)
            let tag: String = "\(job.tag) tier \(job.tier)"
            if let failure = row.failure { box.add("\(tag): \(failure)") }
            if row.detailRow != job.tier { box.add("\(tag): detail row \(row.detailRow)") }
            for (position, problem) in row.closure.enumerated() {
                if let problem { box.add("\(tag) part \(position): \(problem)") }
            }
            for line in row.inspection.all { box.add(line) }
        }
        let lines: [String] = box.all()
        #expect(work.count == 36, "9 edge scenes on 4 tiers: \(work.count)")
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(3))")
        // The longest run: 121 echoes per stack.
        let longest: Snapshot = try Compiler.compile(wide, schedule: wide.startSchedule, tick: 60, tier: 0)
        #expect(longest.echoes.first?.positions.count == 121 && longest.parts.count == 14)
    }

    // MARK: T-R03G1904-017 — the same scene everywhere, separate from the truth (US4)

    @Test func digestsArePinned() throws {
        let all: [Entry] = try PendulumTimeglassCurriculum.load().entries
        var seen: Set<String> = []
        for (position, index) in Self.pinnedIndices.enumerated() {
            let entry: Entry = all[index]
            let id: String = entry.level.id
            #expect(id == String(format: "pt-%03d", index + 1))
            let tick: Int = Self.stillTicks[position]
            #expect(Compiler.focusTick(entry.level, entry.target) == tick, "\(id): focus tick")
            let snapshot: Snapshot = try Compiler.compile(entry.level, schedule: entry.target, tick: tick, tier: 0)
            let again: Snapshot = try Compiler.compile(entry.level, schedule: entry.target, tick: tick, tier: 0)
            let digest: String = snapshot.digest
            print("PROBE scene-digest \(id) \(digest)")
            Self.checkDigest(id, digest)
            #expect(snapshot == again && digest == again.digest, "\(id): compiling twice gives an equal snapshot")
            #expect(digest == Self.sceneDigest(of: snapshot), "\(id): research D3's definition")
            seen.insert(digest)
        }
        #expect(seen.count == Self.pinnedIndices.count, "distinct digests")
        let entry: Entry = all[0]
        let target: Snapshot = try Compiler.compile(entry.level, schedule: entry.target, tick: 10, tier: 0)
        let coarse: Snapshot = try Compiler.compile(entry.level, schedule: entry.target, tick: 10, tier: 3)
        let earlier: Snapshot = try Compiler.compile(entry.level, schedule: entry.target, tick: 9, tier: 0)
        #expect(target.digest != coarse.digest && target.digest != earlier.digest, "the digest names tier and tick")
    }

    /// The scene digest written again (research D3): SHA-256 of "pt-scene 1\n<tier> <detailTier>\n", per part
    /// "<kind> <index> <mesh digest> <records>\n", then "readout <hex>\n" and "judgement <text>\n".
    static func sceneDigest(of snapshot: Snapshot) -> String {
        var text: String = "pt-scene 1\n\(snapshot.tier) \(snapshot.detailTier)\n"
        for part in snapshot.parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest) \(part.records)\n"
        }
        text += "readout \(snapshot.readout)\njudgement \(snapshot.judgement)\n"
        return sha(text)
    }

    /// The RECORD rule's non-failing helper: checks the form of `digest` and compares it with its pin only when the
    /// pin is not "RECORD".
    static func checkDigest(_ id: String, _ digest: String) {
        #expect(digest.count == 64, "\(id): 64 hex digits")
        var hex: Bool = true
        for character in digest where !"0123456789abcdef".contains(character) { hex = false }
        #expect(hex, "\(id): lowercase hex")
        let pinned: String = pinnedDigests[id] ?? "RECORD"
        if pinned != "RECORD" {
            #expect(digest == pinned, "\(id): pinned scene digest")
        }
    }

    @Test func replayGivesOneDigestPerSchedule() throws {
        // The 29-schedule subset at tier 3 at the focus ticks (spec §Replay strategy): the witnesses of the five still
        // levels (3, 3, 4, 5, 10 schedules) and fx-small's three-toggle path from its empty start to `fxSolution` (4),
        // each compiled twice and compared whole. The other 441 schedules are bounded by research D14's arithmetic
        // (see the file header).
        let all: [Entry] = try Self.entries()
        var cases: [(level: Level, schedules: [TimeglassSchedule], target: TimeglassSchedule)] = []
        for index in Self.pinnedIndices where index < all.count && index < Self.witnesses.count {
            cases.append((all[index].level, Self.witnesses[index], all[index].target))
        }
        let small: Level = try Fixtures.fxSmall()
        let path: [TimeglassToggle] = [TimeglassToggle(pendulum: 2, slot: 2), TimeglassToggle(pendulum: 1, slot: 3),
                                       TimeglassToggle(pendulum: 2, slot: 3)]
        cases.append((small, Self.walk(small, from: small.startSchedule, path), Fixtures.fxSolution))
        let box: TimeglassLineBox = TimeglassLineBox()
        let counted: TimeglassIndexBox<Int> = TimeglassIndexBox(count: cases.count)
        let work: [(level: Level, schedules: [TimeglassSchedule], target: TimeglassSchedule)] = cases
        DispatchQueue.concurrentPerform(iterations: work.count) { (index: Int) in
            let item: (level: Level, schedules: [TimeglassSchedule], target: TimeglassSchedule) = work[index]
            if item.schedules.last != item.target { box.add("\(item.level.id): the toggles do not reach the target") }
            var digests: [String] = []
            for schedule in item.schedules {
                let tick: Int = Compiler.focusTick(item.level, schedule)
                let first: (snapshot: Snapshot?, failure: String?) = Self.compileOutcome(item.level, schedule,
                                                                                        tick: tick, tier: 3)
                let second: (snapshot: Snapshot?, failure: String?) = Self.compileOutcome(item.level, schedule,
                                                                                         tick: tick, tier: 3)
                guard let a = first.snapshot, let b = second.snapshot else {
                    box.add("\(item.level.id) \(schedule.line): \(first.failure ?? second.failure ?? "")")
                    continue
                }
                if a != b || a.digest != b.digest {
                    box.add("\(item.level.id) \(schedule.line): the second compile differs")
                }
                digests.append(a.digest)
            }
            if digests.count != item.schedules.count { box.add("\(item.level.id): not one digest per schedule") }
            if Set(digests).count != digests.count { box.add("\(item.level.id): two schedules share a digest") }
            counted.set(index, digests.count)
        }
        let lines: [String] = box.all()
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(3))")
        var per: [Int] = []
        for value in counted.all() { per.append(value ?? 0) }
        #expect(per == [3, 3, 4, 5, 10, 4], "the 29-schedule subset: \(per)")
    }

    @Test func cacheEqualsCompileAndCountsPartBuilds() throws {
        // One cache per level over the four rows (the five still levels' start and witness schedules, and
        // r03-g19-wide's start and one toggle): equal to compile on every schedule; levelBuilds +1 per row; partBuilds
        // the distinct (row, kind, pendulum, value) keys used (still levels 9, 12, 15, 22, 38 keys per row). The
        // research D13 `cacheFailure` row: no cached builder refuses, so no snapshot fails through the cache.
        let all: [Entry] = try Self.entries()
        var cases: [(level: Level, schedules: [TimeglassSchedule], keys: Int)] = []
        let stillKeys: [Int] = [9, 12, 15, 22, 38]
        for (position, index) in Self.pinnedIndices.enumerated() where index < Self.witnesses.count {
            cases.append((all[index].level, Self.witnesses[index], stillKeys[position]))
        }
        let wide: Level = try Fixtures.wide()
        var wideSchedules: [TimeglassSchedule] = [wide.startSchedule]
        if let toggled = Run.applied(wide, wide.startSchedule, TimeglassToggle(pendulum: 0, slot: 0)) {
            wideSchedules.append(toggled)
        }
        cases.append((wide, wideSchedules, Self.modelKeys(wide, wideSchedules)))
        let box: TimeglassLineBox = TimeglassLineBox()
        let work: [(level: Level, schedules: [TimeglassSchedule], keys: Int)] = cases
        DispatchQueue.concurrentPerform(iterations: work.count) { (index: Int) in
            let item: (level: Level, schedules: [TimeglassSchedule], keys: Int) = work[index]
            if Self.modelKeys(item.level, item.schedules) != item.keys {
                box.add("\(item.level.id): \(Self.modelKeys(item.level, item.schedules)) keys, expected \(item.keys)")
            }
            let cache: TimeglassSceneCache = TimeglassSceneCache(level: item.level)
            for row in 0...3 {
                for schedule in item.schedules {
                    let tick: Int = Compiler.focusTick(item.level, schedule)
                    do throws(SceneError) {
                        let cached: Snapshot = try cache.snapshot(schedule: schedule, tick: tick, tier: row)
                        let compiled: Snapshot = try Compiler.compile(item.level, schedule: schedule, tick: tick,
                                                                      tier: row)
                        if cached != compiled {
                            box.add("\(item.level.id) \(schedule.line) row \(row): cache != compile")
                        }
                    } catch {
                        box.add("\(item.level.id) \(schedule.line) row \(row): \(error)")
                    }
                }
                if cache.levelBuilds != row + 1 {
                    box.add("\(item.level.id) row \(row): levelBuilds \(cache.levelBuilds)")
                }
                if cache.partBuilds != item.keys * (row + 1) {
                    box.add("\(item.level.id) row \(row): partBuilds \(cache.partBuilds), "
                        + "expected \(item.keys * (row + 1))")
                }
            }
        }
        // A new tick (FR-R03G1904-010; analyze A11): walking ticks 0 … H of each still target through one cache at
        // row 0 adds exactly the (pendulum, position) pairs not seen before, and no dial or echoes key.
        for (position, index) in Self.pinnedIndices.enumerated() where index < all.count {
            let level: Level = all[index].level
            let target: TimeglassSchedule = all[index].target
            let run: TimeglassReadout = Run.readout(level, target)
            let cache: TimeglassSceneCache = TimeglassSceneCache(level: level)
            var seen: Set<String> = []
            var builds: Int = 0
            for row in run.ticks {
                var fresh: Int = row.tick == 0 ? 2 * level.pendulumCount : 0
                for k in 0..<level.pendulumCount where !seen.contains("\(k) \(row.positions[k])") {
                    seen.insert("\(k) \(row.positions[k])")
                    fresh += 1
                }
                builds += fresh
                let cached: Snapshot = try cache.snapshot(schedule: target, tick: row.tick, tier: 0)
                let compiled: Snapshot = try Compiler.compile(level, schedule: target, tick: row.tick, tier: 0)
                if cached != compiled { box.add("\(level.id) tick \(row.tick): cache != compile") }
                if cache.partBuilds != builds {
                    box.add("\(level.id) tick \(row.tick): partBuilds \(cache.partBuilds), expected \(builds)")
                }
            }
            #expect(cache.levelBuilds == 1, "\(level.id): one level-only build")
            #expect(Compiler.focusTick(level, target) == Self.stillTicks[position])
        }
        let lines: [String] = box.all()
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(3))")
        #expect(cases.count == 6)
    }

    @Test func sceneCacheEvictsOldestPastItsCap() throws {
        // r03-g19-wide's start holds 9 part keys per snapshot (3 dials, 3 echoes, 3 pendulums), in scene order; a cache
        // of 4 keeps the last 4 and drops the oldest first, so a repeat of the same snapshot rebuilds all 9, while the
        // default cap keeps every key. The snapshots still equal `compile`.
        let wide: Level = try Fixtures.wide()
        #expect(TimeglassSceneCache.partCapacity == 256)
        let capped: TimeglassSceneCache = TimeglassSceneCache(level: wide, partCap: 4)
        let roomy: TimeglassSceneCache = TimeglassSceneCache(level: wide)
        let compiled: Snapshot = try Compiler.compile(wide, schedule: wide.startSchedule, tick: 60, tier: 0)
        var cappedBuilds: [Int] = []
        var roomyBuilds: [Int] = []
        for _ in 0..<2 {
            let a: Snapshot = try capped.snapshot(schedule: wide.startSchedule, tick: 60, tier: 0)
            let b: Snapshot = try roomy.snapshot(schedule: wide.startSchedule, tick: 60, tier: 0)
            #expect(a == compiled && b == compiled, "the cache equals compile")
            cappedBuilds.append(capped.partBuilds)
            roomyBuilds.append(roomy.partBuilds)
        }
        #expect(cappedBuilds == [9, 18], "the oldest keys were dropped and are rebuilt: \(cappedBuilds)")
        #expect(roomyBuilds == [9, 9], "the default cap keeps every key: \(roomyBuilds)")
        // research D13 cache row: a witness replay holds ≤ 38 keys per row × 4 rows = 152 < 256 entries and
        // ≤ 152 × 27,136 = 4,124,672 bytes < 32 MiB.
        let all: [Entry] = try Self.entries()
        var most: Int = 0
        for (index, schedules) in Self.witnesses.enumerated() where index < all.count {
            most = max(most, Self.modelKeys(all[index].level, schedules))
        }
        #expect(most == 38 && most * 4 == 152 && 152 < TimeglassSceneCache.partCapacity, "\(most) keys")
        #expect(152 * 27_136 == 4_124_672 && 4_124_672 < MeshCache.defaultMaxBytes)
    }

    @Test func compilingLeavesThePlayStateUnchanged() throws {
        let all: [Entry] = try Self.entries()
        for (position, index) in Self.pinnedIndices.enumerated() where index < all.count {
            let entry: Entry = all[index]
            let play: PendulumTimeglassPlay = PendulumTimeglassPlay(level: entry.level)
            let before: PendulumTimeglassPlay = play
            let fingerprint: String = play.fingerprint
            let tick: Int = Self.stillTicks[position]
            for tier in 0...3 { _ = try Compiler.compile(play.level, schedule: entry.target, tick: tick, tier: tier) }
            let cache: TimeglassSceneCache = TimeglassSceneCache(level: play.level)
            _ = try cache.snapshot(schedule: play.schedule, tick: 0, tier: 0)
            _ = try cache.snapshot(schedule: entry.target, tick: tick, tier: 0)
            _ = Self.refusal(play.level, play.schedule, tick: 0, tier: 4)
            #expect(play == before && play.fingerprint == fingerprint, "\(entry.level.id): the play is unchanged")
        }
    }

    @Test func refusals() throws {
        // Eight cases in research D5's order (analyze A4), each on `compile` and on a fresh cache, which builds
        // nothing (levelBuilds and partBuilds 0).
        let small: Level = try Fixtures.fxSmall()
        let locked: Level = try Fixtures.locked()
        struct Case {
            let label: String
            let level: Level
            let schedule: TimeglassSchedule
            let tick: Int
            let tier: Int
            let expected: PendulumTimeglassSceneError
        }
        let start: TimeglassSchedule = small.startSchedule
        let cases: [Case] = [
            Case(label: "tier -1", level: small, schedule: start, tick: 0, tier: -1, expected: .tier(-1)),
            Case(label: "tier 4", level: small, schedule: start, tick: 0, tier: 4, expected: .tier(4)),
            Case(label: "tick -1", level: small, schedule: start, tick: -1, tier: 0, expected: .tick(-1)),
            Case(label: "tick 17 (H 16)", level: small, schedule: start, tick: 17, tier: 0, expected: .tick(17)),
            Case(label: "five slots", level: small, schedule: Fixtures.schedule([[], [], [], [], []]), tick: 0,
                 tier: 0, expected: .schedule(reason: "slots")),
            Case(label: "slot 0 not strictly ascending", level: small,
                 schedule: Fixtures.schedule([[1, 0], [], [], []]), tick: 0, tier: 0,
                 expected: .schedule(reason: "slot 0")),
            Case(label: "slot 1 names no pendulum", level: small, schedule: Fixtures.schedule([[], [3], [], []]),
                 tick: 0, tier: 0, expected: .schedule(reason: "slot 1")),
            Case(label: "locked 1 not held", level: locked, schedule: Fixtures.schedule([[], [], []]), tick: 0,
                 tier: 0, expected: .schedule(reason: "locked 1")),
        ]
        #expect(cases.count == 8)
        for check in cases {
            let refusal: SceneError? = Self.refusal(check.level, check.schedule, tick: check.tick, tier: check.tier)
            let cached: (error: SceneError?, levelBuilds: Int, partBuilds: Int) = Self.cacheRefusal(
                check.level, check.schedule, tick: check.tick, tier: check.tier)
            #expect(refusal == check.expected, "\(check.label): \(String(describing: refusal))")
            #expect(refusal?.reasonCode == Self.reasonCode, "\(check.label): reason code")
            #expect(cached.error == refusal && cached.levelBuilds == 0 && cached.partBuilds == 0,
                    "\(check.label): the cache refuses alike and builds nothing")
        }
        // The order: tier before tick before the board.
        let bad: TimeglassSchedule = Fixtures.schedule([[], [], [], [], []])
        #expect(Self.refusal(small, bad, tick: 17, tier: 4) == .tier(4))
        #expect(Self.refusal(small, bad, tick: 17, tier: 0) == .tick(17))
        let mesh: SceneError = .mesh(part: "echoes 1", reason: "open")
        let budget: SceneError = .budget(tier: 3, vertices: 60_000)
        #expect(mesh.reasonCode == Self.reasonCode && budget.reasonCode == Self.reasonCode)
        // The population of analyze A5: per curriculum start and slot s, slot s replaced by each ascending subset of
        // 0 ..< n, by [n] and by [0, 0]; plus each start with one slot more and one fewer. `boardReason` is nil
        // exactly where `isBoard` holds and equals the reason written again; no mesh is built.
        var population: Int = 0
        var boards: Int = 0
        var tallies: [Int] = [0, 0, 0]
        var mismatched: [String] = []
        for entry in try Self.entries() {
            let level: Level = entry.level
            let puzzle: PendulumTimeglassPuzzle = PendulumTimeglassPuzzle(level: level)
            let begin: [[Int]] = level.startSchedule.holds
            let n: Int = level.pendulumCount
            var candidates: [[[Int]]] = [begin + [[]], Array(begin.dropLast())]
            for slot in 0..<level.loop {
                var lists: [[Int]] = []
                for mask in 0..<(1 << n) {
                    var list: [Int] = []
                    for k in 0..<n where (mask >> k) & 1 == 1 { list.append(k) }
                    lists.append(list)
                }
                lists.append([n])
                lists.append([0, 0])
                for list in lists {
                    var holds: [[Int]] = begin
                    holds[slot] = list
                    candidates.append(holds)
                }
            }
            for holds in candidates {
                population += 1
                let schedule: TimeglassSchedule = TimeglassSchedule(holds: holds)
                let reason: String? = Compiler.boardReason(level, schedule)
                let board: Bool = puzzle.isBoard(schedule)
                if board != (reason == nil) { mismatched.append("\(level.id) \(schedule.line): isBoard \(board)") }
                if reason != Self.expectedReason(level, schedule) {
                    mismatched.append("\(level.id) \(schedule.line): \(String(describing: reason))")
                }
                if board { boards += 1 }
                if let reason {
                    if reason == "slots" {
                        tallies[0] += 1
                    } else if reason.hasPrefix("slot ") {
                        tallies[1] += 1
                    } else if reason.hasPrefix("locked ") {
                        tallies[2] += 1
                    }
                }
            }
        }
        #expect(mismatched.isEmpty, "boardReason versus isBoard: \(mismatched.count): \(mismatched.prefix(3))")
        #expect(population == 3_428 && boards == 1_354 && population - boards == 2_074,
                "\(population) schedules, \(boards) boards (analyze A5)")
        #expect(tallies == [200, 694, 1_180], "slots, slot <s>, locked <k>: \(tallies)")
    }

    @Test func probeListsEveryPromisedField() throws {
        let lines: [String] = Self.promisedProbeLines
        #expect(lines.count == 342, "342 promised lines: \(lines.count)")
        let prefixes: [(String, Int)] = [
            ("PROBE piece ", 4), ("PROBE rules_bound ", 4), ("PROBE scene ", 205), ("PROBE rows_sum ", 4),
            ("PROBE largest ", 4), ("PROBE least ", 4), ("PROBE still_scene ", 5), ("PROBE counterexample ", 3),
            ("PROBE cache_keys ", 101), ("PROBE steps ", 1), ("PROBE every_tick ", 1), ("PROBE verdicts ", 1),
            ("PROBE bounds ", 1), ("PROBE gaps ", 1), ("PROBE memory ", 1), ("PROBE records_digest ", 1),
            ("PROBE counts_digest ", 1),
        ]
        var counted: Int = 0
        var order: [String] = []
        for line in lines {
            for (prefix, _) in prefixes where line.hasPrefix(prefix) && order.last != prefix { order.append(prefix) }
        }
        for (prefix, count) in prefixes {
            var found: Int = 0
            for line in lines where line.hasPrefix(prefix) { found += 1 }
            counted += found
            #expect(found == count, "\(prefix)lines: \(found), expected \(count)")
        }
        #expect(counted == lines.count, "no other line")
        var expectedOrder: [String] = []
        for (prefix, _) in prefixes { expectedOrder.append(prefix) }
        #expect(order == expectedOrder, "the order of contract §5")
        var sceneFields: Bool = true
        for line in lines where line.hasPrefix("PROBE scene ") {
            for field in [" tick=", " kinds=", " v0..v3=", " t0..t3=", " records=", " judgement="]
            where !line.contains(field) {
                sceneFields = false
            }
        }
        #expect(sceneFields, "every scene line carries tick, kinds, v0..v3, t0..t3, records and judgement")
        let asserted: [String] = [
            "PROBE piece row=0 bed=24/12 box=380/588 free-bob=145/264 capsule=44/72 shadow=52/96 synced-ring=125/192 "
                + "contact-frame=25/32 dial-3=252/156 dial-8=672/416 echo-sphere=37/60 echo-box=24/12 glyph-0=72/44 "
                + "glyph-1=18/8 glyph-2=24/12 glyph-3=24/12",
            "PROBE piece row=1 bed=24/12 box=212/300 free-bob=101/180 capsule=44/72 shadow=40/72 synced-ring=95/144 "
                + "contact-frame=25/32 dial-3=180/108 dial-8=480/288 echo-sphere=37/60 echo-box=24/12 glyph-0=72/44 "
                + "glyph-1=18/8 glyph-2=24/12 glyph-3=24/12",
            "PROBE piece row=2 bed=24/12 box=212/300 free-bob=65/112 capsule=22/32 shadow=28/48 synced-ring=65/96 "
                + "contact-frame=25/32 dial-3=144/84 dial-8=384/224 echo-sphere=17/24 echo-box=24/12 glyph-0=72/44 "
                + "glyph-1=18/8 glyph-2=24/12 glyph-3=24/12",
            "PROBE piece row=3 bed=24/12 box=92/108 free-bob=37/60 capsule=22/32 shadow=20/32 synced-ring=45/64 "
                + "contact-frame=25/32 dial-3=108/60 dial-8=288/160 echo-sphere=17/24 echo-box=24/12 glyph-0=72/44 "
                + "glyph-1=18/8 glyph-2=24/12 glyph-3=24/12",
            "PROBE rules_bound row=0 vertices=24535 triangles=36488 parts=18 largest=4477",
            "PROBE rules_bound row=1 vertices=22547 triangles=33876 parts=18 largest=4477",
            "PROBE rules_bound row=2 vertices=15477 triangles=9688 parts=18 largest=2904",
            "PROBE rules_bound row=3 vertices=14233 triangles=8036 parts=18 largest=2904",
            "PROBE rows_sum row=0 vertices=707161", "PROBE rows_sum row=1 vertices=535273",
            "PROBE rows_sum row=2 vertices=424769", "PROBE rows_sum row=3 vertices=312833",
            "PROBE largest row=0 pt-093 target vertices=6726", "PROBE largest row=1 pt-093 target vertices=5150",
            "PROBE largest row=2 pt-093 target vertices=4040", "PROBE largest row=3 pt-093 target vertices=3032",
            "PROBE least row=0 pt-011 start vertices=1638", "PROBE least row=1 pt-011 start vertices=1198",
            "PROBE least row=2 pt-011 start vertices=982", "PROBE least row=3 pt-011 start vertices=682",
            "PROBE still_scene pt-001 parts=9 vertices=1892 keys=9 witness-steps=2",
            "PROBE still_scene pt-021 parts=12 vertices=3151 keys=12 witness-steps=2",
            "PROBE still_scene pt-041 parts=12 vertices=3144 keys=15 witness-steps=3",
            "PROBE still_scene pt-061 parts=15 vertices=4864 keys=22 witness-steps=4",
            "PROBE still_scene pt-081 parts=18 vertices=5165 keys=38 witness-steps=9",
            "PROBE counterexample cx1 readings=8529 differ=3175 first=pt-001:0|-:t1",
            "PROBE counterexample cx2 contacts=75 swaps=1 first=pt-058:contact:1:0,1s@9",
            "PROBE counterexample cx3 targets=100 later-contact=1 first=pt-049:synced:7:t8",
            "PROBE cache_keys pt-001 9", "PROBE cache_keys pt-021 12", "PROBE cache_keys pt-041 15",
            "PROBE cache_keys pt-061 22", "PROBE cache_keys pt-081 38", "PROBE cache_keys pt-100 38",
            "PROBE cache_keys total 1795",
            "PROBE steps total=366 dial=366 echoes=366 pendulum=343 verdict=159 other=0",
            "PROBE every_tick scenes=1548 largest-row3=3032",
            "PROBE verdicts parts=119 of=200",
            "PROBE gaps echo=0.26 tag=0.01 shadow=0.24 dial-glyph=0.06",
            "PROBE memory bound-cpu=2008096 bound-gpu=1026696 largest-part-bytes=27136 bound-part-bytes=230384",
            "PROBE records_digest 616bd19971dd9c7750c04dd2798833c7cda69d5a18dd5162038b69e8426762e5",
            "PROBE counts_digest ab655c67c607b4d1385a616d8d068794fd551910936e1773066ff38e7655c28c",
        ]
        let present: Set<String> = Set(lines)
        for line in asserted { #expect(present.contains(line), "missing: \(line)") }
        // Lines whose records hex or radii are known only in part: the prefix up to the known digits.
        let prefixesOnly: [String] = [
            "PROBE scene pt-001 start tick=",
            "PROBE scene pt-001 target tick=10 kinds=g,f,m,w,d0,e0,p0,c,v v0..v3=1892,1422,1236,916 "
                + "t0..t3=2360,1596,1288,788 records=c14dd812743250d8 judgement=synced:10",
            "PROBE scene pt-093 target tick=9 kinds=g,f,m,w,d0,d1,d2,d3,e0,e1,e2,e3,p0,p1,p2,p3,c,v "
                + "v0..v3=6726,5150,4040,3032 t0..t3=8084,5868,4148,2732 records=648d50aa",
            "PROBE scene pt-011 start tick=3 kinds=g,f,m,w,d0,e0,p0,c v0..v3=1638,1198,982,682 "
                + "t0..t3=2228,1512,1144,676 records=cdef33b0",
            "PROBE scene r03-g19-fx-small start tick=6 kinds=",
            "PROBE scene r03-g19-fx-small target tick=11 kinds=",
            "PROBE scene r03-g19-cx-swap start tick=3 kinds=",
            "PROBE scene r03-g19-cx-after target tick=3 kinds=",
            "PROBE scene r03-g19-wide start tick=60 kinds=",
            "PROBE bounds lowest-y=0 highest-y=1.96 radius-min=",
        ]
        for prefix in prefixesOnly {
            var found: Bool = false
            for line in lines where line.hasPrefix(prefix) { found = true }
            #expect(found, "missing: \(prefix)")
        }
        var suffixes: Int = 0
        for line in lines where line.hasPrefix("PROBE scene pt-001 target ") && line.hasSuffix(" judgement=synced:10") {
            suffixes += 1
        }
        #expect(suffixes == 1)
    }

    @Test func probeCompileTimeOfTheLargestLevel() throws {
        let entry: Entry = try PendulumTimeglassCurriculum.load().entries[92]
        #expect(entry.level.id == "pt-093")
        _ = try Compiler.compile(entry.level, schedule: entry.target, tick: 9, tier: 0)
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let snapshot: Snapshot = try Compiler.compile(entry.level, schedule: entry.target, tick: 9, tier: 0)
        let elapsed: Duration = clock.now - started
        print("PROBE scene-compile-ms \(entry.level.id) \(String(format: "%.3f", Self.milliseconds(elapsed)))")
        #expect(snapshot.parts.count == 18)
    }

    // MARK: The promised probe lines (contract §5, computed once per process)

    /// The 342 phase-2 probe lines of contract §5 in their printed order (4 + 4 + 205 + 4 + 4 + 4 + 5 + 3 + 101 + 1 +
    /// 1 + 1 + 1 + 1 + 1 + 1 + 1), computed once per process from the sweep, the fixtures, `pieceMeshes`,
    /// `rulesBoundParts`, `stepRows`, `tickSweep` and one `TimeglassSceneCache` per level over its witness settings at
    /// their focus ticks, row 0 (the cache walk, in parallel per level). A thrown error or a disagreement with the
    /// counts written here becomes a `PROBE error` line (so the count check fails). Shared by
    /// `probeListsEveryPromisedField` and the phase-2 probe.
    static let promisedProbeLines: [String] = buildProbeLines()

    /// "<v>/<t>" of a mesh.
    static func counts(_ mesh: Mesh) -> String {
        "\(mesh.positions.count)/\(mesh.triangleCount)"
    }

    /// The `PROBE scene` line of four rows (tiers 0 … 3) of one level and schedule.
    static func sceneLine(_ four: [TimeglassSweepRow]) -> String {
        var vs: [String] = []
        var ts: [String] = []
        for row in four {
            vs.append(String(row.vertexCount))
            ts.append(String(row.triangleCount))
        }
        let first: TimeglassSweepRow = four[0]
        return "PROBE scene \(first.id) \(first.label) tick=\(first.tick) kinds=\(codes(first)) "
            + "v0..v3=\(vs.joined(separator: ",")) t0..t3=\(ts.joined(separator: ",")) "
            + "records=\(first.recordsDigest.prefix(16)) judgement=\(first.judgement)"
    }

    /// Builds ``promisedProbeLines``.
    static func buildProbeLines() -> [String] {
        var lines: [String] = []
        for row in 0...3 {
            do throws(SceneError) {
                var line: String = "PROBE piece row=\(row)"
                for piece in try Compiler.pieceMeshes(row: row) { line += " \(piece.name)=\(counts(piece.mesh))" }
                lines.append(line)
            } catch {
                lines.append("PROBE error piece row \(row) \(error)")
            }
        }
        var boundCPU: Int = 0
        var boundGPU: Int = 0
        var boundPart: Int = 0
        for row in 0...3 {
            do throws(SceneError) {
                let parts: [TimeglassScenePart] = try Compiler.rulesBoundParts(row: row)
                var v: Int = 0
                var t: Int = 0
                var largest: Int = 0
                for part in parts {
                    v += part.mesh.positions.count
                    t += part.mesh.triangleCount
                    largest = max(largest, part.mesh.positions.count)
                    if row == 0 { boundPart = max(boundPart, part.mesh.byteSize) }
                }
                if row == 0 {
                    boundCPU = 64 * v + 12 * t
                    boundGPU = 24 * v + 12 * t
                }
                lines.append("PROBE rules_bound row=\(row) vertices=\(v) triangles=\(t) parts=\(parts.count) "
                    + "largest=\(largest)")
            } catch {
                lines.append("PROBE error rules_bound row \(row) \(error)")
            }
        }
        guard let curriculum = try? loaded.get(), sweep.count == curriculum.entries.count * 8 else {
            lines.append("PROBE error catalog or sweep")
            return lines
        }
        let all: [Entry] = curriculum.entries
        var sums: [Int] = [0, 0, 0, 0]
        var largest: [(Int, String)] = [(0, ""), (0, ""), (0, ""), (0, "")]
        var least: [(Int, String)] = [(Int.max, ""), (Int.max, ""), (Int.max, ""), (Int.max, "")]
        for index in 0..<all.count {
            for which in 0..<2 {
                guard let four = rows(entry: index, which: which) else { continue }
                lines.append(sceneLine(four))
                for tier in 0...3 {
                    sums[tier] += four[tier].vertexCount
                    let label: String = "\(four[tier].id) \(four[tier].label)"
                    if four[tier].vertexCount > largest[tier].0 { largest[tier] = (four[tier].vertexCount, label) }
                    if four[tier].vertexCount < least[tier].0 { least[tier] = (four[tier].vertexCount, label) }
                }
            }
        }
        do {
            for four in try fixtureRows() {
                for row in four where row.failure != nil {
                    lines.append("PROBE error fixture \(row.id) \(row.failure ?? "")")
                }
                lines.append(sceneLine(four))
            }
        } catch {
            lines.append("PROBE error fixtures \(error)")
        }
        for tier in 0...3 { lines.append("PROBE rows_sum row=\(tier) vertices=\(sums[tier])") }
        for tier in 0...3 { lines.append("PROBE largest row=\(tier) \(largest[tier].1) vertices=\(largest[tier].0)") }
        for tier in 0...3 { lines.append("PROBE least row=\(tier) \(least[tier].1) vertices=\(least[tier].0)") }
        let walk: [TimeglassCacheWalk] = cacheWalk(all)
        for index in pinnedIndices where index < all.count && index < walk.count {
            guard let four = rows(entry: index, which: 1) else { continue }
            lines.append("PROBE still_scene \(four[0].id) parts=\(four[0].kinds.count) vertices=\(four[0].vertexCount) "
                + "keys=\(walk[index].keys) witness-steps=\(all[index].moves.count)")
        }
        let cx: TimeglassCounterexamples = counterexamples(all)
        lines.append("PROBE counterexample cx1 readings=\(cx.readings) differ=\(cx.differ) first=\(cx.firstDiffer)")
        lines.append("PROBE counterexample cx2 contacts=\(cx.contacts) swaps=\(cx.swaps) first=\(cx.firstSwap)")
        lines.append("PROBE counterexample cx3 targets=\(cx.targets) later-contact=\(cx.laterContacts) "
            + "first=\(cx.firstLater)")
        var total: Int = 0
        for (index, result) in walk.enumerated() where index < all.count {
            for error in result.errors.prefix(3) { lines.append("PROBE error cache_keys \(error)") }
            if result.keys != result.model {
                lines.append("PROBE error cache_keys \(all[index].level.id) built \(result.keys) model \(result.model)")
            }
            lines.append("PROBE cache_keys \(all[index].level.id) \(result.keys)")
            total += result.keys
        }
        lines.append("PROBE cache_keys total \(total)")
        lines.append(stepsLine())
        var tickLargest: Int = 0
        for row in tickSweep where row.tier == 3 { tickLargest = max(tickLargest, row.vertexCount) }
        lines.append("PROBE every_tick scenes=\(tickSweep.count) largest-row3=\(tickLargest)")
        var verdicts: Int = 0
        var scenes: Int = 0
        var lowest: Double = Double.infinity
        var highest: Double = -Double.infinity
        var cached: Int = 0
        for row in sweep {
            lowest = min(lowest, row.lowestY)
            highest = max(highest, row.highestY)
            if row.tier == 0 {
                scenes += 1
                if row.verdict != nil { verdicts += 1 }
                cached = max(cached, row.largestCachedBytes)
            }
        }
        lines.append("PROBE verdicts parts=\(verdicts) of=\(scenes)")
        var radii: [Double] = []
        for index in pinnedIndices { if let four = rows(entry: index, which: 1) { radii.append(four[0].boundsRadius) } }
        lines.append("PROBE bounds lowest-y=\(String(format: "%g", lowest)) highest-y=\(String(format: "%g", highest)) "
            + "radius-min=\(String(format: "%.3f", radii.min() ?? 0)) "
            + "radius-max=\(String(format: "%.3f", radii.max() ?? 0))")
        lines.append(gapsLine())
        lines.append("PROBE memory bound-cpu=\(boundCPU) bound-gpu=\(boundGPU) largest-part-bytes=\(cached) "
            + "bound-part-bytes=\(boundPart)")
        lines.append("PROBE records_digest \(sha(recordTexts()))")
        lines.append("PROBE counts_digest \(sha(countLines()))")
        return lines
    }

    /// One level's cache walk: the part builds of one `TimeglassSceneCache` over its witness settings at their focus
    /// ticks, row 0; the keys counted from the masks and the readout; the errors.
    struct TimeglassCacheWalk: Sendable {
        /// `partBuilds` after the walk.
        let keys: Int
        /// ``PendulumTimeglassSceneTests/modelKeys(_:_:)`` of the walk.
        let model: Int
        /// The compile errors, "<id> <line> <error>".
        let errors: [String]
    }

    /// The cache walk of research D7 over the 100 witnesses (466 settings), one cache per level, in parallel per
    /// level, each result stored at its index. Prints its time.
    static func cacheWalk(_ all: [Entry]) -> [TimeglassCacheWalk] {
        let walks: [[TimeglassSchedule]] = witnesses
        guard walks.count == all.count else { return [] }
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let box: TimeglassIndexBox<TimeglassCacheWalk> = TimeglassIndexBox(count: all.count)
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            let level: Level = all[index].level
            let cache: TimeglassSceneCache = TimeglassSceneCache(level: level)
            var errors: [String] = []
            for schedule in walks[index] {
                let tick: Int = Compiler.focusTick(level, schedule)
                do throws(SceneError) {
                    _ = try cache.snapshot(schedule: schedule, tick: tick, tier: 0)
                } catch {
                    errors.append("\(level.id) \(schedule.line) \(error)")
                }
            }
            box.set(index, TimeglassCacheWalk(keys: cache.partBuilds, model: Self.modelKeys(level, walks[index]),
                                              errors: errors))
        }
        var result: [TimeglassCacheWalk] = []
        for slot in box.all() { result.append(slot ?? TimeglassCacheWalk(keys: 0, model: -1, errors: ["missing"])) }
        print("scene-tests cache-walk-ms \(String(format: "%.1f", milliseconds(clock.now - started))) "
            + "levels \(result.count)")
        return result
    }

    /// The `PROBE steps` line from ``stepRows``: steps, then the toggled pendulum's dial, echoes and pendulum changes,
    /// the verdict changes and every other change.
    static func stepsLine() -> String {
        var dial: Int = 0
        var echoes: Int = 0
        var pendulum: Int = 0
        var verdict: Int = 0
        var other: Int = 0
        for row in stepRows {
            if row.failure != nil { other += 1 }
            for name in row.changed {
                if name == "dial \(row.pendulum)" {
                    dial += 1
                } else if name == "echoes \(row.pendulum)" {
                    echoes += 1
                } else if name == "pendulum \(row.pendulum)" {
                    pendulum += 1
                } else if name == "verdict 0" {
                    verdict += 1
                } else {
                    other += 1
                }
            }
        }
        return "PROBE steps total=\(stepRows.count) dial=\(dial) echoes=\(echoes) pendulum=\(pendulum) "
            + "verdict=\(verdict) other=\(other)"
    }

    /// The `PROBE gaps` line: the model's gaps from the shapes' sizes (research D2): echoes 0.5 − 2 · 0.12; tag
    /// (1.245 − 0.015) − (1.0 + 0.22); shadow (0.62 − 0.22) − 0.16; dial glyph 0.22 − 0.16. Each is measured again on
    /// the shared builders' shapes by `echoesFollowTheRun` and `pendulumsHangAtTheTick`.
    static func gapsLine() -> String {
        let echo: Double = tickPitch - 2 * echoRadius
        let tag: Double = (tagZ - tagDepth / 2) - (presentZ + bobRadius)
        let shadow: Double = (bobY - bobRadius) - shadowTop
        let glyph: Double = dialInner - dialGlyphRadius
        return "PROBE gaps echo=\(String(format: "%.2f", echo)) tag=\(String(format: "%.2f", tag)) "
            + "shadow=\(String(format: "%.2f", shadow)) dial-glyph=\(String(format: "%.2f", glyph))"
    }
}

// MARK: - The pin set

/// Fails while any pinned scene digest still reads "RECORD" (tasks.md §RECORD rule; skipped by the two RECORD runs
/// with `--skip PendulumTimeglassPinSetTests`).
@Suite struct PendulumTimeglassPinSetTests {
    @Test func noDigestIsRecord() {
        let pins: [String: String] = PendulumTimeglassSceneTests.pinnedDigests
        #expect(pins.count == 5)
        for id in ["pt-001", "pt-021", "pt-041", "pt-061", "pt-081"] {
            let pin: String = pins[id] ?? "RECORD"
            #expect(pin != "RECORD", "\(id) is not pinned")
            var hex: Bool = pin.count == 64
            for character in pin where !"0123456789abcdef".contains(character) { hex = false }
            #expect(hex, "\(id): 64 lowercase hex digits")
        }
    }
}
