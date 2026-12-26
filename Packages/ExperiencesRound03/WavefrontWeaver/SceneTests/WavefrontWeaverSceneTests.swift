// WavefrontWeaverSceneTests — feature R03-G18-04 T-R03G1804-013, 015, 017 and 019 (agent C) (FR-R03G1804-001 … 012;
// SC-R03G1804-001 … 005, 007, 008; spec US1 … US4, edge cases and counterexamples 1 … 3; research D1 … D14;
// contracts/scene.md §3, §5, §6). The 100 curriculum levels are loaded once (`WavefrontWeaverCurriculum.load()`),
// and the 800 scenes (100 levels × start and target × tiers 0 … 3) are compiled once per process, in parallel, with
// `WavefrontWeaverSceneCompiler.compile` into the shared `sweep` of `WavefrontSweepRow`s: counts, closure results,
// position extremes, gaps, records, digests and the mismatch lines of one inspection per scene. No mesh is kept
// (research D12). The 515 witness states are compiled once at tier 3 (`witnessCompile`, research D7) for the step,
// node and crest checks. `promisedProbeLines` (the 340 phase-2 probe lines of contract §5) is computed once per
// process from the sweep, the fixtures, `pieceMeshes`, `rulesBoundParts`, the witness scenes, the crest search and
// one cache run per level over its witness states at tier 3, and is shared with the phase-2 probe.
//
// Checked independently of the compiler, against layout, counts, records and shapes written again here from the
// spec's formulas (spec clarifications 1 … 5, research D1 … D4):
// - Cell (x, y, z) of a level of size (s_x, s_y, s_z) sits at (x − (s_x − 1) ÷ 2, 0.70 + z, (s_y − 1) ÷ 2 − y).
// - Counts: flat prism of p points 6 p / 4 p − 4; sphere 4 g² + 1 / 8 g² − 4 g; bevelled cube 6 (2 b + 2)² − 4 /
//   12 (2 b + 1)²; band of s segments 5 (s + 1) / 8 s; closed tube of N points and n sides (N + 1)(n + 1) / 2 n N.
//   Detail rows (bevel, sphere, tube sides, oscillator samples, ring segments): 3, 6, 10, 24, 24 / 2, 5, 8, 18, 18 /
//   2, 4, 6, 12, 12 / 1, 3, 4, 8, 8 (research D6).
// - Shapes (research D2), rebuilt here from the shared builders at tier 3 on every sweep scene and on every row of
//   the edge states and compared within 1e-9: ground `LatticeLayout.bed` (margin 0.30, thickness 0.10); rocks, per
//   rock the bevelled cube 0.40 (bevel 0.06); marks, per target `Mesh.band(0.30, 0.40, −0.46, −0.42)` of the ring
//   segments, per forbidden cell the same band of 4 segments; source k, the body (sphere 0.18, or bevelled cube 0.32
//   bevel 0.06 when anchored), the closed oscillator tube (radius 0.025) through c + (0.30 sin θ, 0.05 cos(θ − α),
//   −0.30 cos θ), θ = 2π j ÷ N, α = 2π φ ÷ 12, and `Mesh.dialMark` at c + (0.30 sin α, 0.24, −0.30 cos α) (sphere
//   0.05, or cube 0.09 bevel 0.02 when locked); shells k, per radius R = 12 m − φ > 0 and octant (+,+,+) … (−,−,−) the
//   facet of the plane Σ σᵢ uᵢ = 2 R in units of 1 ÷ (2 k) on the box between the lattice walls, kept with ≥ 3
//   distinct integer points, ordered by `ConvexHull2D.hull` of (u₀, u₁), drawn as a 0.03 slab by `Mesh.extrusion`
//   in the frame of `Mesh.orthonormalFrame`; nodes, per node in cells order the sphere 0.08 at c + (0, 0.38, 0).
// - Records (research D3) are written again from `readout`, `judge` and the crest facets; the readout hash text is
//   rebuilt from the snapshot's records and compared with `WavefrontWeaverField.readoutHash`.
// Every expected number is the g1804 model's (`.autonomy/private/lead-scripts/g1804`: `run_all.py`, prediction
// digest 6f10fdb8…; `derive.py`, derived digest d3f26ce3…), never the Swift output.
//
// Replay (spec §Replay strategy, research D14): `replayGivesOneDigestPerState` compiles the 29-state subset (the five
// still levels' witnesses, 24 states, and fx-small's 4-step witness, 5) twice at tier 3; the other 491 states are
// bounded by research D14's arithmetic: every state comes from the same `WavefrontWeaverField.applied` (checked on all
// 415 steps), `compile` is a pure function of level, state and row, the counts and records of all 800 start and
// target scenes are pinned by the sweep's two digests, and every witness state is compiled once at tier 3 for the
// step check.
//
// The five scene digests follow the RECORD rule (tasks.md §RECORD rule, research D11): `pinnedDigests` holds the
// values printed by two agreeing host runs; `digestsArePinned` prints `PROBE scene-digest <id> <hex>` and compares a
// digest with its pin through the non-failing helper `checkDigest` whenever the pin is not "RECORD";
// `WavefrontWeaverPinSetTests` fails while any pin reads "RECORD". `probeCompileTimeOfTheLargestLevel` prints
// `PROBE scene-compile-ms ww-084 <ms>` (never asserted). `pinnedDigests`, `pinnedIndices` and
// `probeCompileTimeOfTheLargestLevel` never read `sweep` or `promisedProbeLines`. These two are the only PROBE lines
// of this suite; the sweep and witness compile times are printed as plain lines.
//
// Explicit types, plain loops, no time assertion, no closure literals in arrays, no random draw.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
import WavefrontWeaverCore
@testable import WavefrontWeaverScene

// MARK: - Fixtures

/// The literal levels of the scene tests (tasks.md §Fixtures): three of R03-G18-01's fixed levels, copied from
/// `WavefrontWeaverTestFixtures.swift` (:62, :82, :131 … :150) with their pinned fingerprints
/// (`WavefrontWeaverLevelTests.swift:34`, `:36`, `:42`), the cube's physical twin, fx-small's solution (:69) and
/// 4-step witness (`WavefrontWeaverReplayTests.swift:146`), and one synthetic level holding the smallest kept facet.
///
/// Every member is deterministic; cost O(objects) per level plus the level's own checks.
enum WavefrontSceneFixtures {
    /// R03-G18-01's pinned fingerprint of `r03-g18-fx-small` (`WavefrontWeaverLevelTests.swift:34`).
    static let fxSmallFingerprint: String = "3280ea35ccb0300754158b11b7a3f59a1261e64ea19322d928476c2ccf3b2c1e"
    /// R03-G18-01's pinned fingerprint of `r03-g18-cx-coherence` (`WavefrontWeaverLevelTests.swift:36`).
    static let cxCoherenceFingerprint: String = "e582ce1c1d11ae346ac06b5613f1bbdb8e89acb7e8f42e314f397b8e5b6f9b6d"
    /// R03-G18-01's pinned fingerprint of `r03-g18-cube` (`WavefrontWeaverLevelTests.swift:42`).
    static let cubeFingerprint: String = "85cb1ca8c7e42f2b5f3d74ca0b520388a070b662129325cd753d15faa3baf35e"

    /// `r03-g18-fx-small`: 3 × 3 × 2, λ 3; source 0 at (0, 0, 1) phase 4 (locked), source 1 at (2, 0, 0) phase 10;
    /// rock (0, 1, 1); targets (2, 2, 0), (0, 1, 0), (1, 1, 1); forbidden (2, 1, 1). Start `unwoven:0,1,2:`.
    static func fxSmall() throws(WavefrontWeaverError) -> WavefrontWeaverLevel {
        try WavefrontWeaverLevel(id: "r03-g18-fx-small", size: [3, 3, 2], wavelength: 3,
                                 sourceCells: [[0, 0, 1], [2, 0, 0]], sourcePhases: [4, 10], anchored: [],
                                 locked: [0], rockCells: [[0, 1, 1]], targetCells: [[2, 2, 0], [0, 1, 0], [1, 1, 1]],
                                 forbiddenCells: [[2, 1, 1]], budget: 10)
    }

    /// `r03-g18-cx-coherence`: 3 × 1 × 1, λ 12; sources (0, 0, 0) phase 11 and (2, 0, 0) phase 0, both anchored;
    /// target (1, 0, 0). Start `unwoven:0:`.
    static func cxCoherence() throws(WavefrontWeaverError) -> WavefrontWeaverLevel {
        try WavefrontWeaverLevel(id: "r03-g18-cx-coherence", size: [3, 1, 1], wavelength: 12,
                                 sourceCells: [[0, 0, 0], [2, 0, 0]], sourcePhases: [11, 0], anchored: [0, 1],
                                 targetCells: [[1, 0, 0]], budget: 10)
    }

    /// `r03-g18-cube`, certified impossible: every object maximum at once (4 × 4 × 4, 4 sources, 16 rocks, 8 targets,
    /// 8 forbidden cells); judgement `impossible`, physically `unwoven:0,1,2,3,4,5,6,7:`.
    static func cube() throws(WavefrontWeaverError) -> WavefrontWeaverLevel {
        try cubeLevel(certifiedImpossible: true)
    }

    /// `r03-g18-cube` without `certifiedImpossible`: the physical twin of ``cube()``.
    static func cubeTwin() throws(WavefrontWeaverError) -> WavefrontWeaverLevel {
        try cubeLevel(certifiedImpossible: false)
    }

    /// The 16 rocks of `r03-g18-cube`, in stored order.
    static let cubeRocks: [[Int]] = [
        [1, 3, 0], [2, 0, 0], [0, 2, 0], [3, 1, 0], [0, 0, 2], [3, 3, 1], [1, 3, 3], [3, 2, 3],
        [0, 1, 3], [2, 0, 3], [3, 0, 1], [1, 0, 3], [0, 3, 2], [2, 3, 0], [3, 1, 3], [0, 2, 2],
    ]
    /// The 8 targets of `r03-g18-cube`, in stored order.
    static let cubeTargets: [[Int]] = [
        [1, 1, 1], [2, 2, 2], [1, 2, 1], [2, 1, 2], [1, 1, 2], [2, 2, 1], [1, 2, 2], [2, 1, 1],
    ]
    /// The 8 forbidden cells of `r03-g18-cube`, in stored order.
    static let cubeForbidden: [[Int]] = [
        [0, 0, 3], [3, 3, 0], [0, 3, 3], [3, 0, 0], [1, 0, 0], [0, 1, 0], [0, 0, 1], [2, 3, 3],
    ]

    /// The literal of `r03-g18-cube` with the given flag.
    static func cubeLevel(certifiedImpossible: Bool) throws(WavefrontWeaverError) -> WavefrontWeaverLevel {
        try WavefrontWeaverLevel(id: "r03-g18-cube", size: [4, 4, 4], wavelength: 12,
                                 sourceCells: [[0, 0, 0], [3, 3, 3], [0, 3, 0], [3, 0, 3]],
                                 sourcePhases: [0, 3, 6, 9], anchored: [0, 2], locked: [1, 3], rockCells: cubeRocks,
                                 targetCells: cubeTargets, forbiddenCells: cubeForbidden, budget: 60,
                                 certifiedImpossible: certifiedImpossible)
    }

    /// The only woven state of `r03-g18-fx-small`: source 0 where it starts (phase 4), source 1 at (2, 2, 0) phase 0.
    static let fxSmallSolution: WeaveState = WeaveState(positions: [GridPoint(x: 0, y: 0, z: 1),
                                                                    GridPoint(x: 2, y: 2, z: 0)], phases: [4, 0])

    /// fx-small's witness: s1 +y, s1 +y, s1 +1, s1 +1.
    static let fxSmallWitness: [WeaveMove] = witness()

    /// Builds ``fxSmallWitness``.
    static func witness() -> [WeaveMove] {
        var moves: [WeaveMove] = [.move(source: 1, axis: .plusY), .move(source: 1, axis: .plusY)]
        for _ in 0..<2 {
            if let turn = DialTurn(control: 1, direction: 1) { moves.append(.turn(turn)) }
        }
        return moves
    }

    /// A synthetic level holding the smallest kept facet (research D4: area √3 ÷ 72 ≈ 0.024056, edge √(1/18)): 2 × 1
    /// × 1, λ 2 (k 6), one source at (0, 0, 0) phase 11, so its first radius is 1 ÷ 6 and every octant holds a corner
    /// triangle of legs 1 ÷ 6; target (1, 0, 0) (arrival 5, so the start is not woven).
    static func smallestFacet() throws(WavefrontWeaverError) -> WavefrontWeaverLevel {
        try WavefrontWeaverLevel(id: "r03-g18-04-smallest-facet", size: [2, 1, 1], wavelength: 2,
                                 sourceCells: [[0, 0, 0]], sourcePhases: [11], targetCells: [[1, 0, 0]], budget: 10)
    }
}

// MARK: - Sweep rows

/// The mismatch lines of one inspection of a snapshot, by check (empty when the scene is as the spec says).
struct WavefrontSceneInspection: Sendable {
    /// Part keys, order, roles, per-part counts against the builders' formulas, totals and echoes.
    var keys: [String] = []
    /// The records of every part, the structured records, the field line, the judgement and the digests.
    var records: [String] = []
    /// The shapes rebuilt from the shared builders (each line starts with the part kind).
    var shapes: [String] = []
    /// The source parts measured on the compiler's meshes: hand centre and the three gaps.
    var sources: [String] = []
    /// The bounding sphere and the camera.
    var bounds: [String] = []
    /// The level-only parts of a target scene against its start scene (ground, rocks, marks).
    var levelOnly: [String] = []

    /// Every mismatch line.
    var all: [String] { keys + records + shapes + sources + bounds + levelOnly }
}

/// What one compiled scene of the sweep showed, without its meshes (research D12): one row per (level, state, tier).
/// Shared by the scene suite and the phase-2 probe (contract §6).
struct WavefrontSweepRow: Sendable {
    /// The level id ("ww-001" … "ww-100", or a fixture id).
    let id: String
    /// "start" or "target".
    let label: String
    /// The catalog index of the level, 0 … 99, or −1 for a fixture.
    let entryIndex: Int
    /// The requested tier, 0 … 3.
    let tier: Int
    /// The detail row used (`detailTier`), or −1 when the compile failed.
    let detailRow: Int
    /// The compile error, or nil.
    let failure: String?
    /// The part kinds in order.
    let kinds: [WavefrontPartKind]
    /// The part indices in order (source and shells index, else 0).
    let indices: [Int]
    /// The vertices of every part, in order.
    let vertices: [Int]
    /// The triangles of every part, in order.
    let triangles: [Int]
    /// Per part: nil when the mesh validates closed with no problem (or an equal mesh key of the same level was already
    /// validated in the sweep), else the first problem.
    let closure: [String?]
    /// The records text of every part, in order.
    let records: [String]
    /// The snapshot's records text (research D3).
    let recordsText: String
    /// The judgement text.
    let judgement: String
    /// The snapshot's vertex count.
    let vertexCount: Int
    /// The snapshot's draw-call count.
    let drawCalls: Int
    /// The snapshot's records digest (research D3).
    let recordsDigest: String
    /// The snapshot's scene digest at tier 3; empty at tiers 0 … 2 (the five pinned tier-0 digests are compiled and
    /// read by `digestsArePinned`).
    let digest: String
    /// The componentwise least position over every part.
    let lowest: Vec3
    /// The componentwise greatest position over every part.
    let highest: Vec3
    /// The least y of a shells vertex (+∞ without shells).
    let shellLowestY: Double
    /// The greatest distance of a shells vertex past a lattice wall (0 without shells).
    let wallReach: Double
    /// The least hand-above-body, oscillator-past-body and hand-above-crest gaps of the source parts (+∞ without one).
    let gaps: [Double]
    /// The inspection of the snapshot.
    let inspection: WavefrontSceneInspection

    /// The sum of the part triangles.
    var triangleCount: Int {
        var total: Int = 0
        for t in triangles { total += t }
        return total
    }
}

// MARK: - The scene suite

/// The scene compiler tests of Wavefront Weaver (R03-G18-04): counts, layout, parts, records, crest shells, tier
/// budgets, closure, edge states, pinned digests, the cache, the refusals and the promised probe lines.
@Suite("WavefrontWeaverScene") struct WavefrontWeaverSceneTests {
    typealias Compiler = WavefrontWeaverSceneCompiler
    typealias Level = WavefrontWeaverLevel
    typealias Snapshot = WavefrontSceneSnapshot
    typealias SceneError = WavefrontWeaverSceneError
    typealias Entry = WeaveCurriculumEntry
    typealias Field = WavefrontWeaverField
    typealias Puzzle = WavefrontWeaverPuzzle
    typealias Fixtures = WavefrontSceneFixtures

    /// The scene reason code of every refusal.
    static let reasonCode: String = "r3-g18.scene"
    /// The pinned scene digests of ww-001, ww-021, ww-041, ww-061 and ww-081 at their targets, tier 0: the values
    /// printed by two agreeing exit-0 host runs (`host-scene`, `host-scene-a2`; tasks.md §RECORD rule).
    static let pinnedDigests: [String: String] = [
        "ww-001": "682663d056ada0b4bac72ee62650d33d6aaeb45378a2d41b9097f1a134f5febb",
        "ww-021": "9660842a0f475bee208f930e20302cb0b584866fe26245ad7354f97871aa16f8",
        "ww-041": "c2c53a25586c82fc19ebc19bef4c062fb51f046497531710b596286b3222e6fd",
        "ww-061": "4237452ead0e1b4046010a3666850762178576d8ef4cc25a741215d28f85115b",
        "ww-081": "3c45d375686c13268b347f63ac739f0d15a8bce5fd4995812fca42b51c19d75b",
    ]
    /// The catalog indices of the pinned levels (the five still levels).
    static let pinnedIndices: [Int] = [0, 20, 40, 60, 80]
    /// The comparison tolerance of positions, 1e-9 world units.
    static let tolerance: Double = 1e-9
    /// The detail rows of research D6: tier, bevel segments, sphere segments, tube sides, oscillator samples, ring
    /// segments.
    static let detailRows: [[Int]] = [[0, 3, 6, 10, 24, 24], [1, 2, 5, 8, 18, 18], [2, 2, 4, 6, 12, 12],
                                      [3, 1, 3, 4, 8, 8]]
    /// The "Wave mathematics" budgets (instances, draw calls, vertices) of tiers 0 … 3 (BatchPlanner.swift:110–113).
    static let budgets: [[Int]] = [[4_096, 48, 262_144], [2_457, 48, 157_286], [1_433, 48, 91_750], [819, 48, 52_428]]
    /// The eight octants (σx, σy, σz), x outermost: index 0 = (+,+,+) … 7 = (−,−,−) (research D4).
    static let octants: [[Int]] = [[1, 1, 1], [1, 1, -1], [1, -1, 1], [1, -1, -1], [-1, 1, 1], [-1, 1, -1],
                                   [-1, -1, 1], [-1, -1, -1]]
    /// The wavelengths of a checked level.
    static let wavelengths: [Int] = [2, 3, 4, 6, 12]
    /// The model's cache keys (source, cell, phase) per curriculum level over its start and witness states, catalog
    /// order (`derive.py`, "cache keys per level"; total 584, most 12 at ww-099).
    static let modelCacheKeys: [Int] = [
        2, 3, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 4, 5, 3, 3, 3, 3, 3, 3, 3, 4,
        4, 4, 4, 4, 4, 4, 4, 4, 5, 5, 4, 5, 4, 5, 4, 5, 4, 5, 5, 6, 5, 6, 6, 6, 6, 5, 6, 5, 7, 7,
        6, 7, 6, 7, 7, 7, 7, 7, 6, 7, 7, 7, 6, 7, 7, 7, 7, 8, 8, 8, 10, 11, 10, 10, 10, 10, 10, 10, 10, 10,
        10, 10, 10, 11, 11, 11, 11, 11, 12, 12,
    ]

    // Shape constants of spec clarification 2 (research D2), written again here.
    static let rockEdge: Double = 0.40
    static let rockBevel: Double = 0.06
    static let ringInner: Double = 0.30
    static let ringOuter: Double = 0.40
    static let ringBottom: Double = -0.46
    static let ringTop: Double = -0.42
    static let ballRadius: Double = 0.18
    static let blockEdge: Double = 0.32
    static let blockBevel: Double = 0.06
    static let oscillatorRadius: Double = 0.30
    static let oscillatorAmplitude: Double = 0.05
    static let tubeRadius: Double = 0.025
    static let handHeight: Double = 0.24
    static let handRadius: Double = 0.05
    static let handCube: Double = 0.09
    static let handBevel: Double = 0.02
    static let beadRadius: Double = 0.08
    static let beadLift: Double = 0.38
    static let slabDepth: Double = 0.03

    // MARK: Shared catalog, witnesses and sweep

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<WavefrontWeaverCurriculum, WeaveCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<WavefrontWeaverCurriculum, WeaveCurriculumError> {
        do throws(WeaveCurriculumError) {
            return .success(try WavefrontWeaverCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The 100 catalog entries, or the load error.
    static func entries() throws -> [Entry] {
        try loaded.get().entries
    }

    /// The states a move list passes from `start` (the start first); stops at the first refused move.
    static func walk(_ level: Level, from start: WeaveState, _ moves: [WeaveMove]) -> [WeaveState] {
        var states: [WeaveState] = [start]
        for move in moves {
            guard let last = states.last, let next = Field.applied(level, last, move) else { break }
            states.append(next)
        }
        return states
    }

    /// The start and witness states of every catalog entry, in catalog order (515 states, 415 steps), once per
    /// process; empty when the catalog does not load.
    static let witnesses: [[WeaveState]] = buildWitnesses()

    /// Walks every entry's stored moves from its start.
    static func buildWitnesses() -> [[WeaveState]] {
        guard let curriculum = try? loaded.get() else { return [] }
        var result: [[WeaveState]] = []
        for entry in curriculum.entries {
            result.append(walk(entry.level, from: entry.level.startState, entry.moves))
        }
        return result
    }

    /// The 800 scenes, compiled once per process: catalog order, start then target, tiers 0 … 3 (row index
    /// entry · 8 + which · 4 + tier). Empty when the catalog does not load.
    static let sweep: [WavefrontSweepRow] = buildSweep()

    /// Compiles the 800 scenes into rows, one job per level spread over the cores; shapes are rebuilt at tier 3; the
    /// target's level-only parts are compared with the start's on every row. Prints the sweep's time.
    static func buildSweep() -> [WavefrontSweepRow] {
        guard let curriculum = try? loaded.get() else { return [] }
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let all: [Entry] = curriculum.entries
        let box: RowBox = RowBox(count: all.count * 8)
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            let entry: Entry = all[index]
            let states: [WeaveState] = [entry.level.startState, entry.target]
            let labels: [String] = ["start", "target"]
            var checked: Set<String> = []
            var startParts: [[Mesh]] = [[], [], [], []]
            for which in 0..<2 {
                let truth: SceneTruth = Self.truth(entry.level, states[which])
                for tier in 0...3 {
                    let outcome: (snapshot: Snapshot?, failure: String?) = compileOutcome(entry.level, states[which],
                                                                                         tier: tier)
                    var levelOnly: [String] = []
                    if let snapshot = outcome.snapshot {
                        if which == 0 {
                            startParts[tier] = levelOnlyParts(snapshot)
                        } else if levelOnlyParts(snapshot) != startParts[tier] {
                            levelOnly.append("\(entry.level.id) tier \(tier): level-only parts differ")
                        }
                    }
                    box.set(index * 8 + which * 4 + tier,
                            row(entry.level, state: states[which], label: labels[which], entryIndex: index,
                                tier: tier, outcome: outcome, truth: truth, shapes: tier == 3, checked: &checked,
                                levelOnly: levelOnly))
                }
            }
        }
        let rows: [WavefrontSweepRow] = box.all()
        print("scene-tests sweep-ms \(String(format: "%.1f", milliseconds(clock.now - started))) rows \(rows.count)")
        return rows
    }

    /// The meshes of the ground, rocks and marks parts of a snapshot, in order (the marks records follow the
    /// readout, so only the meshes are level-only).
    static func levelOnlyParts(_ snapshot: Snapshot) -> [Mesh] {
        var meshes: [Mesh] = []
        for part in snapshot.parts where part.kind == .ground || part.kind == .rocks || part.kind == .marks {
            meshes.append(part.mesh)
        }
        return meshes
    }

    /// The sweep's rows, written by index from the worker threads under a lock.
    final class RowBox: @unchecked Sendable {
        private let lock: NSLock = NSLock()
        private var slots: [WavefrontSweepRow?]
        init(count: Int) { slots = [WavefrontSweepRow?](repeating: nil, count: count) }
        func set(_ index: Int, _ row: WavefrontSweepRow) {
            lock.lock()
            slots[index] = row
            lock.unlock()
        }
        func all() -> [WavefrontSweepRow] {
            lock.lock()
            defer { lock.unlock() }
            var result: [WavefrontSweepRow] = []
            for slot in slots { if let row = slot { result.append(row) } }
            return result
        }
    }

    /// The compile of `state` at `tier`, or its error text.
    static func compileOutcome(_ level: Level, _ state: WeaveState,
                               tier: Int) -> (snapshot: Snapshot?, failure: String?) {
        do throws(SceneError) {
            return (try Compiler.compile(level, state: state, tier: tier), nil)
        } catch {
            return (nil, "\(error)")
        }
    }

    /// The sweep row of one compile with its own closure set (used for fixtures and edge states, entry index −1).
    static func row(_ level: Level, state: WeaveState, label: String, entryIndex: Int, tier: Int,
                    shapes: Bool) -> WavefrontSweepRow {
        var checked: Set<String> = []
        return row(level, state: state, label: label, entryIndex: entryIndex, tier: tier,
                   outcome: compileOutcome(level, state, tier: tier), truth: truth(level, state), shapes: shapes,
                   checked: &checked, levelOnly: [])
    }

    /// The sweep row of one compile; closure is validated once per mesh key in `checked` (ground, rocks and marks by
    /// row, source and shells parts by row, source, cell and phase, nodes by row and state), the counts on every part.
    static func row(_ level: Level, state: WeaveState, label: String, entryIndex: Int, tier: Int,
                    outcome: (snapshot: Snapshot?, failure: String?), truth: SceneTruth, shapes: Bool,
                    checked: inout Set<String>, levelOnly: [String]) -> WavefrontSweepRow {
        let none: Vec3 = Vec3(0, 0, 0)
        guard let snapshot = outcome.snapshot else {
            return WavefrontSweepRow(id: level.id, label: label, entryIndex: entryIndex, tier: tier, detailRow: -1,
                                     failure: outcome.failure ?? "no snapshot", kinds: [], indices: [], vertices: [],
                                     triangles: [], closure: [], records: [], recordsText: "", judgement: "",
                                     vertexCount: 0, drawCalls: 0, recordsDigest: "", digest: "", lowest: none,
                                     highest: none, shellLowestY: Double.infinity, wallReach: 0,
                                     gaps: [Double.infinity, Double.infinity, Double.infinity],
                                     inspection: WavefrontSceneInspection())
        }
        var kinds: [WavefrontPartKind] = []
        var indices: [Int] = []
        var vertices: [Int] = []
        var triangles: [Int] = []
        var closure: [String?] = []
        var records: [String] = []
        var lo: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
        var hi: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
        var shellLowest: Double = Double.infinity
        var reach: Double = 0
        let size: GridPoint = level.latticeSize
        for part in snapshot.parts {
            kinds.append(part.kind)
            indices.append(part.index)
            vertices.append(part.mesh.positions.count)
            triangles.append(part.mesh.triangleCount)
            var key: String = "\(part.kind.rawValue) \(part.index) row \(snapshot.detailTier)"
            switch part.kind {
            case .ground, .rocks, .marks:
                break
            case .source, .shells:
                if part.index >= 0 && part.index < state.positions.count && part.index < state.phases.count {
                    key += " \(text(state.positions[part.index]))p\(state.phases[part.index])"
                }
            case .nodes:
                key += " " + state.line
            }
            if checked.contains(key) {
                closure.append(nil)
            } else {
                checked.insert(key)
                closure.append(closureProblem(part.mesh))
            }
            records.append(part.records)
            for p in part.mesh.positions {
                lo = Vec3(min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z))
                hi = Vec3(max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z))
                if part.kind == .shells {
                    shellLowest = min(shellLowest, p.y)
                    let past: Double = max(abs(p.x) - Double(size.x) / 2, abs(p.z) - Double(size.y) / 2,
                                           p.y - (Double(size.z) + 0.2), 0.2 - p.y)
                    reach = max(reach, past)
                }
            }
        }
        var inspection: WavefrontSceneInspection = inspect(level, state, snapshot, truth: truth, shapes: shapes)
        inspection.levelOnly = levelOnly
        let measured: (gaps: [Double], lines: [String]) = sourceMeasures(level, state, snapshot)
        inspection.sources = measured.lines
        return WavefrontSweepRow(id: level.id, label: label, entryIndex: entryIndex, tier: tier,
                                 detailRow: snapshot.detailTier, failure: nil, kinds: kinds, indices: indices,
                                 vertices: vertices, triangles: triangles, closure: closure, records: records,
                                 recordsText: snapshot.recordsText, judgement: snapshot.judgement,
                                 vertexCount: snapshot.vertexCount, drawCalls: snapshot.drawCalls,
                                 recordsDigest: snapshot.recordsDigest, digest: tier == 3 ? snapshot.digest : "",
                                 lowest: lo, highest: hi, shellLowestY: shellLowest, wallReach: reach,
                                 gaps: measured.gaps, inspection: inspection)
    }

    /// The sweep rows of one level and state (tiers 0 … 3), or nil when the sweep is short.
    static func rows(entry index: Int, which: Int) -> [WavefrontSweepRow]? {
        let first: Int = index * 8 + which * 4
        guard first + 3 < sweep.count else { return nil }
        return Array(sweep[first..<(first + 4)])
    }

    /// Every mismatch line of `pick` over the sweep.
    static func sweepLines(_ pick: (WavefrontSceneInspection) -> [String]) -> [String] {
        var lines: [String] = []
        for row in sweep { lines += pick(row.inspection) }
        return lines
    }

    /// The witness states compiled once each at tier 3 (515 snapshots; nil where a compile failed), with the errors
    /// and the time taken (research D7, amended at analyze).
    struct WitnessCompile: Sendable {
        let scenes: [[Snapshot?]]
        let errors: [String]
        let milliseconds: Double
    }

    /// The witness scenes, once per process. Prints their time.
    static let witnessCompile: WitnessCompile = buildWitnessCompile()

    /// Compiles every witness state at tier 3, one job per level.
    static func buildWitnessCompile() -> WitnessCompile {
        guard let curriculum = try? loaded.get(), witnesses.count == curriculum.entries.count else {
            return WitnessCompile(scenes: [], errors: ["catalog or witnesses"], milliseconds: 0)
        }
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let all: [Entry] = curriculum.entries
        let states: [[WeaveState]] = witnesses
        let box: SceneBox = SceneBox(count: all.count)
        let errors: LineBox = LineBox()
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            var scenes: [Snapshot?] = []
            for state in states[index] {
                let outcome: (snapshot: Snapshot?, failure: String?) = compileOutcome(all[index].level, state, tier: 3)
                if let failure = outcome.failure { errors.add("\(all[index].level.id) \(state.line): \(failure)") }
                scenes.append(outcome.snapshot)
            }
            box.set(index, scenes)
        }
        let elapsed: Double = milliseconds(clock.now - started)
        print("scene-tests witness-compile-ms \(String(format: "%.1f", elapsed)) states 515")
        return WitnessCompile(scenes: box.all(), errors: errors.all(), milliseconds: elapsed)
    }

    /// Witness scene lists written by index from the worker threads under a lock.
    final class SceneBox: @unchecked Sendable {
        private let lock: NSLock = NSLock()
        private var slots: [[Snapshot?]]
        init(count: Int) { slots = [[Snapshot?]](repeating: [], count: count) }
        func set(_ index: Int, _ scenes: [Snapshot?]) {
            lock.lock()
            slots[index] = scenes
            lock.unlock()
        }
        func all() -> [[Snapshot?]] {
            lock.lock()
            defer { lock.unlock() }
            return slots
        }
    }

    // MARK: Helpers

    /// The first problem of `mesh` validated with closure required, or nil when it is valid with no boundary edge and
    /// 3 T even (then every welded edge has exactly two triangles: edges = 3 T ÷ 2).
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
    static func near(_ a: Double, _ b: Double, _ tol: Double = WavefrontWeaverSceneTests.tolerance) -> Bool {
        abs(a - b) <= tol
    }

    /// Whether `a` and `b` lie within `tol` componentwise.
    static func near(_ a: Vec3, _ b: Vec3, _ tol: Double = WavefrontWeaverSceneTests.tolerance) -> Bool {
        abs(a.x - b.x) <= tol && abs(a.y - b.y) <= tol && abs(a.z - b.z) <= tol
    }

    /// Whether `a` and `b` are bit-identical.
    static func same(_ a: Vec3, _ b: Vec3) -> Bool {
        a.x.bitPattern == b.x.bitPattern && a.y.bitPattern == b.y.bitPattern && a.z.bitPattern == b.z.bitPattern
    }

    /// The SHA-256 hex of the UTF-8 of `text`.
    static func sha(_ text: String) -> String {
        StableHash.sha256Hex(Array(text.utf8))
    }

    /// The grid point of a stored cell [x, y, z].
    static func point(_ cell: [Int]) -> GridPoint {
        GridPoint(x: cell.count > 0 ? cell[0] : -1, y: cell.count > 1 ? cell[1] : -1, z: cell.count > 2 ? cell[2] : -1)
    }

    /// "x,y,z" of a cell.
    static func text(_ cell: GridPoint) -> String {
        "\(cell.x),\(cell.y),\(cell.z)"
    }

    /// Integers joined by "," (negative values with "-").
    static func joined(_ values: [Int]) -> String {
        var texts: [String] = []
        for value in values { texts.append(String(value)) }
        return texts.joined(separator: ",")
    }

    /// The world centre of `cell` written again from research D1: (x − (s_x − 1) ÷ 2, 0.70 + z, (s_y − 1) ÷ 2 − y).
    static func centre(_ size: GridPoint, _ cell: GridPoint) -> Vec3 {
        Vec3(Double(cell.x) - Double(size.x - 1) / 2, 0.70 + Double(cell.z), Double(size.y - 1) / 2 - Double(cell.y))
    }

    /// The part with `kind` and `index`, or nil.
    static func part(_ snapshot: Snapshot, _ kind: WavefrontPartKind, _ index: Int) -> WavefrontScenePart? {
        for part in snapshot.parts where part.kind == kind && part.index == index { return part }
        return nil
    }

    /// "<kind> <index>" for every part.
    static func partKeys(_ snapshot: Snapshot) -> [String] {
        var keys: [String] = []
        for part in snapshot.parts { keys.append("\(part.kind.rawValue) \(part.index)") }
        return keys
    }

    /// The model's kind code of a part: g ground, r rocks, m marks, s<k> source k, w<k> shells k, n nodes.
    static func code(_ kind: WavefrontPartKind, _ index: Int) -> String {
        switch kind {
        case .ground: return "g"
        case .rocks: return "r"
        case .marks: return "m"
        case .source: return "s\(index)"
        case .shells: return "w\(index)"
        case .nodes: return "n"
        }
    }

    /// The kind codes of a sweep row joined by ",".
    static func codes(_ row: WavefrontSweepRow) -> String {
        var parts: [String] = []
        for (position, kind) in row.kinds.enumerated() { parts.append(code(kind, row.indices[position])) }
        return parts.joined(separator: ",")
    }

    /// The expected role of a part kind.
    static func role(_ kind: WavefrontPartKind) -> WavefrontColorRole {
        switch kind {
        case .ground: return .ground
        case .rocks: return .rock
        case .marks: return .mark
        case .source: return .source
        case .shells: return .shell
        case .nodes: return .node
        }
    }

    /// The compile refusal for these inputs, or nil when it succeeds.
    static func refusal(_ level: Level, _ state: WeaveState, tier: Int) -> SceneError? {
        do throws(SceneError) {
            _ = try Compiler.compile(level, state: state, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The cache refusal for these inputs, or nil when it succeeds.
    static func cacheRefusal(_ level: Level, _ state: WeaveState, tier: Int) -> SceneError? {
        let cache: WavefrontSceneCache = WavefrontSceneCache(level: level)
        do throws(SceneError) {
            _ = try cache.snapshot(state: state, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The internal validation's refusal (no mesh is built), or nil when it accepts.
    static func validation(_ level: Level, _ state: WeaveState, tier: Int) -> SceneError? {
        do throws(SceneError) {
            try Compiler.validate(level, state: state, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The compile refusal against an explicit budget, or nil when it succeeds.
    static func budgetRefusal(_ level: Level, _ state: WeaveState, budget: FamilyBudget) -> SceneError? {
        do throws(SceneError) {
            _ = try Compiler.compile(level, state: state, tier: 0, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The board reason of research D5 written again ("lists count", then per source in index order "cell k",
    /// "shared k", "phase k", "anchored k", "locked k"), or nil for a board.
    static func expectedReason(_ level: Level, _ state: WeaveState) -> String? {
        let count: Int = level.sourceCells.count
        if state.positions.count != count || state.phases.count != count { return "lists count" }
        let size: GridPoint = level.latticeSize
        for k in 0..<count {
            let cell: GridPoint = state.positions[k]
            let inside: Bool = cell.x >= 0 && cell.y >= 0 && cell.z >= 0 && cell.x < size.x && cell.y < size.y
                && cell.z < size.z
            var rock: Bool = false
            for stored in level.rockCells where point(stored) == cell { rock = true }
            if !inside || rock { return "cell \(k)" }
            for other in 0..<k where state.positions[other] == cell { return "shared \(k)" }
            if state.phases[k] < 0 || state.phases[k] > 11 { return "phase \(k)" }
            if level.anchored.contains(k) && cell != point(level.sourceCells[k]) { return "anchored \(k)" }
            if level.locked.contains(k) && state.phases[k] != level.sourcePhases[k] { return "locked \(k)" }
        }
        return nil
    }

    /// `state` with source `k` at `cell` and phase `phase`.
    static func changed(_ state: WeaveState, source k: Int, cell: GridPoint, phase: Int) -> WeaveState {
        var positions: [GridPoint] = state.positions
        var phases: [Int] = state.phases
        positions[k] = cell
        phases[k] = phase
        return WeaveState(positions: positions, phases: phases)
    }

    /// The witness state of catalog entry `index` whose line is `line`, or nil.
    static func witnessState(_ index: Int, _ line: String) -> WeaveState? {
        guard index >= 0 && index < witnesses.count else { return nil }
        for state in witnesses[index] where state.line == line { return state }
        return nil
    }

    // MARK: Counts written again from the spec (spec clarification 2, research D2)

    /// Vertices and triangles.
    struct Count: Sendable, Equatable {
        var v: Int
        var t: Int
        static func + (a: Count, b: Count) -> Count { Count(v: a.v + b.v, t: a.t + b.t) }
        static func * (k: Int, a: Count) -> Count { Count(v: k * a.v, t: k * a.t) }
    }

    static func prismCount(_ p: Int) -> Count { Count(v: 6 * p, t: 4 * p - 4) }
    static func sphereCount(_ g: Int) -> Count { Count(v: 4 * g * g + 1, t: 8 * g * g - 4 * g) }
    static func cubeCount(_ b: Int) -> Count {
        Count(v: 6 * (2 * b + 2) * (2 * b + 2) - 4, t: 12 * (2 * b + 1) * (2 * b + 1))
    }
    static func bandCount(_ s: Int) -> Count { Count(v: 5 * (s + 1), t: 8 * s) }
    static func tubeCount(points n: Int, sides s: Int) -> Count { Count(v: (n + 1) * (s + 1), t: 2 * s * n) }

    /// The body, oscillator and hand counts of a source part at detail `row`.
    static func sourceCounts(anchored: Bool, locked: Bool, row: [Int]) -> [Count] {
        let body: Count = anchored ? cubeCount(row[1]) : sphereCount(row[2])
        let ring: Count = tubeCount(points: row[4], sides: row[3])
        let hand: Count = locked ? cubeCount(row[1]) : sphereCount(row[2])
        return [body, ring, hand]
    }

    // MARK: Crest shells written again (spec clarification 3, research D4)

    /// One kept facet: its octant and its distinct integer points (unsigned, units of 1 ÷ (2 k)), in hull order when
    /// ordered.
    struct CrestFacet: Sendable, Equatable {
        let octant: Int
        let points: [[Int]]
    }

    /// A source's crest shells: the wave number, the drawn radii (numerators R = 12 m − φ) and their kept facets.
    struct Crest: Sendable, Equatable {
        let k: Int
        let radii: [Int]
        let facets: [[CrestFacet]]

        /// The kept facets per radius.
        var facetCounts: [Int] {
            var counts: [Int] = []
            for ring in facets { counts.append(ring.count) }
            return counts
        }

        /// The model's record "k<k>:<R>f<n>,…".
        var text: String {
            var pieces: [String] = []
            for (position, radius) in radii.enumerated() { pieces.append("\(radius)f\(facets[position].count)") }
            return "k\(k):" + pieces.joined(separator: ",")
        }

        /// The shells part's count: 6 p / 4 p − 4 per facet of p points.
        var count: Count {
            var total: Count = Count(v: 0, t: 0)
            for ring in facets {
                for facet in ring { total = total + WavefrontWeaverSceneTests.prismCount(facet.points.count) }
            }
            return total
        }
    }

    /// The extents of octant `signs` from `cell` in units of 1 ÷ (2 k): to the lattice walls (σ = +1: k (2 s − 1 −
    /// 2 p), σ = −1: k (2 p + 1)) or, for counterexample 2, to the cell centres (2 k (s − 1 − p), 2 k p).
    static func extents(_ size: GridPoint, _ cell: GridPoint, k: Int, signs: [Int], walls: Bool) -> [Int] {
        let sides: [Int] = [size.x, size.y, size.z]
        let at: [Int] = [cell.x, cell.y, cell.z]
        var result: [Int] = []
        for axis in 0..<3 {
            if walls {
                result.append(signs[axis] > 0 ? k * (2 * sides[axis] - 1 - 2 * at[axis]) : k * (2 * at[axis] + 1))
            } else {
                result.append(signs[axis] > 0 ? 2 * k * (sides[axis] - 1 - at[axis]) : 2 * k * at[axis])
            }
        }
        return result
    }

    /// The distinct points of the plane u₀ + u₁ + u₂ = `reach` on the 12 edges of the box [0, e₀] × [0, e₁] × [0, e₂]
    /// (two coordinates at 0 or their extent, the third solved), exact.
    static func slice(_ extent: [Int], reach: Int) -> [[Int]] {
        var found: [[Int]] = []
        for i in 0..<3 {
            let j: Int = (i + 1) % 3
            let l: Int = (i + 2) % 3
            for a in [0, extent[j]] {
                for b in [0, extent[l]] {
                    let u: Int = reach - a - b
                    if u < 0 || u > extent[i] { continue }
                    var point: [Int] = [0, 0, 0]
                    point[i] = u
                    point[j] = a
                    point[l] = b
                    if !found.contains(point) { found.append(point) }
                }
            }
        }
        return found
    }

    /// The points of a facet in the order of the shared `ConvexHull2D.hull` of their (u₀, u₁) projection, u₂
    /// restored in integers (research D4, amended at analyze); empty when the hull drops a point.
    static func hullOrder(_ points: [[Int]], reach: Int) -> [[Int]] {
        var flat: [Vec2] = []
        for p in points { flat.append(Vec2(Double(p[0]), Double(p[1]))) }
        let hull: [Vec2] = ConvexHull2D.hull(flat)
        guard hull.count == points.count else { return [] }
        var ordered: [[Int]] = []
        for q in hull {
            let u0: Int = Int(q.x)
            let u1: Int = Int(q.y)
            ordered.append([u0, u1, reach - u0 - u1])
        }
        return ordered
    }

    /// The crest shells of a source at `cell` and `phase` with wave number `k` (research D4): radii R = 12 m − φ > 0
    /// while 2 R ≤ the largest octant corner sum, per radius the octants in order with ≥ 3 distinct points; radii
    /// without a facet are not drawn. `walls` false clips to the cell centres instead (counterexample 2).
    static func crest(_ size: GridPoint, _ cell: GridPoint, phase: Int, k: Int, walls: Bool = true,
                      ordered: Bool = false) -> Crest {
        var boxes: [[Int]] = []
        var farthest: Int = 0
        for signs in octants {
            let box: [Int] = extents(size, cell, k: k, signs: signs, walls: walls)
            boxes.append(box)
            farthest = max(farthest, box[0] + box[1] + box[2])
        }
        var radii: [Int] = []
        var facets: [[CrestFacet]] = []
        var m: Int = 0
        while 2 * (12 * m - phase) <= farthest {
            let radius: Int = 12 * m - phase
            m += 1
            if radius <= 0 { continue }
            var kept: [CrestFacet] = []
            for (index, box) in boxes.enumerated() {
                let points: [[Int]] = slice(box, reach: 2 * radius)
                if points.count < 3 { continue }
                kept.append(CrestFacet(octant: index, points: ordered ? hullOrder(points, reach: 2 * radius) : points))
            }
            if !kept.isEmpty {
                radii.append(radius)
                facets.append(kept)
            }
        }
        return Crest(k: k, radii: radii, facets: facets)
    }

    /// The world points of a facet of octant `signs` around `centre`: centre + (σx u₀, σz u₂, −σy u₁) ÷ (2 k).
    static func worldPoints(_ facet: CrestFacet, k: Int, centre: Vec3) -> [Vec3] {
        let signs: [Int] = octants[facet.octant]
        let scale: Double = Double(2 * k)
        var points: [Vec3] = []
        for u in facet.points {
            let offset: Vec3 = Vec3(Double(signs[0] * u[0]) / scale, Double(signs[2] * u[2]) / scale,
                                    -Double(signs[1] * u[1]) / scale)
            points.append(centre + offset)
        }
        return points
    }

    /// The world area and least edge of a facet (hull order).
    static func areaAndEdge(_ facet: CrestFacet, k: Int) -> (area: Double, edge: Double) {
        let points: [Vec3] = worldPoints(facet, k: k, centre: Vec3(0, 0, 0))
        var sum: Vec3 = Vec3(0, 0, 0)
        var edge: Double = Double.infinity
        for i in 0..<points.count {
            let a: Vec3 = points[i]
            let b: Vec3 = points[(i + 1) % points.count]
            sum += a.cross(b)
            edge = min(edge, (b - a).length)
        }
        return (sum.length / 2, edge)
    }

    // MARK: Shapes written again from the shared builders (spec clarification 2, research D2, D4)

    /// The facet slab of research D4: the polygon's centroid o, the frame (e₁, e₂) of `Mesh.orthonormalFrame(n)`,
    /// the outline (d·e₂, d·e₁), `Mesh.extrusion(depth: 0.03, caps: true)` mapped o + e₂ x + e₁ y + n z.
    static func slab(_ points: [Vec3], normal: Vec3) throws(MeshError) -> Mesh {
        var sum: Vec3 = Vec3(0, 0, 0)
        for p in points { sum += p }
        let origin: Vec3 = sum / Double(points.count)
        let frame: (e1: Vec3, e2: Vec3) = Mesh.orthonormalFrame(normal)
        var outline: [Vec2] = []
        for p in points {
            let d: Vec3 = p - origin
            outline.append(Vec2(d.dot(frame.e2), d.dot(frame.e1)))
        }
        var mesh: Mesh = try Mesh.extrusion(outline: outline, depth: slabDepth, caps: true)
        for i in 0..<mesh.positions.count {
            let p: Vec3 = mesh.positions[i]
            mesh.positions[i] = origin + frame.e2 * p.x + frame.e1 * p.y + normal * p.z
            let n: Vec3 = mesh.normals[i]
            mesh.normals[i] = frame.e2 * n.x + frame.e1 * n.y + normal * n.z
        }
        return mesh
    }

    /// The shells part of a crest around `centre`: one slab per kept facet, radii ascending, octants in order.
    static func shellsShape(_ crest: Crest, centre: Vec3) throws(MeshError) -> Mesh {
        let root3: Double = Double(3).squareRoot()
        var slabs: [Mesh] = []
        for ring in crest.facets {
            for facet in ring {
                let signs: [Int] = octants[facet.octant]
                let normal: Vec3 = Vec3(Double(signs[0]) / root3, Double(signs[2]) / root3, -Double(signs[1]) / root3)
                slabs.append(try slab(worldPoints(facet, k: crest.k, centre: centre), normal: normal))
            }
        }
        return try Mesh.merged(slabs)
    }

    /// The body, oscillator and hand of a source at `c` (research D2), in merge order.
    static func sourceShapes(_ c: Vec3, phase: Int, anchored: Bool, locked: Bool,
                             row: [Int]) throws(MeshError) -> [Mesh] {
        let body: Mesh
        if anchored {
            body = try Mesh.bevelledBox(size: Vec3(blockEdge, blockEdge, blockEdge), radius: blockBevel,
                                        segments: row[1]).translated(by: c)
        } else {
            body = try Mesh.sphere(centre: c, radius: ballRadius, segments: row[2])
        }
        let alpha: Double = 2 * Double.pi * Double(phase) / 12
        var path: [Vec3] = []
        for j in 0..<row[4] {
            let theta: Double = 2 * Double.pi * Double(j) / Double(row[4])
            path.append(c + Vec3(oscillatorRadius * sin(theta), oscillatorAmplitude * cos(theta - alpha),
                                 -oscillatorRadius * cos(theta)))
        }
        let ring: Mesh = try Mesh.tube(path: path, radius: tubeRadius, sides: row[3], caps: false, closed: true)
        let hand: Mesh = try Mesh.dialMark(at: handCentre(c, phase: phase), adjustable: !locked, radius: handRadius,
                                           cubeSize: handCube, cubeBevel: handBevel, sphereSegments: row[2],
                                           bevelSegments: row[1])
        return [body, ring, hand]
    }

    /// The hand centre c + (0.30 sin α, 0.24, −0.30 cos α), α = 2π φ ÷ 12.
    static func handCentre(_ c: Vec3, phase: Int) -> Vec3 {
        let alpha: Double = 2 * Double.pi * Double(phase) / 12
        return c + Vec3(oscillatorRadius * sin(alpha), handHeight, -oscillatorRadius * cos(alpha))
    }

    /// The expected meshes of every truth part at detail `row`, with the reach of each object shape from its cell
    /// centre (across, up or down).
    static func expectedShapes(_ level: Level, _ state: WeaveState, _ truth: SceneTruth,
                               row: [Int]) throws(MeshError) -> (meshes: [Mesh], across: Double, vertical: Double) {
        let size: GridPoint = level.latticeSize
        var meshes: [Mesh] = []
        var across: Double = 0
        var vertical: Double = 0
        func measure(_ mesh: Mesh, _ c: Vec3) {
            for p in mesh.positions {
                across = max(across, abs(p.x - c.x), abs(p.z - c.z))
                vertical = max(vertical, abs(p.y - c.y))
            }
        }
        for part in truth.parts {
            switch part.kind {
            case .ground:
                meshes.append(try LatticeLayout.bed(size: size, margin: 0.30, thickness: 0.10))
            case .rocks:
                var blocks: [Mesh] = []
                for stored in level.rockCells {
                    let c: Vec3 = centre(size, point(stored))
                    let block: Mesh = try Mesh.bevelledBox(size: Vec3(rockEdge, rockEdge, rockEdge), radius: rockBevel,
                                                           segments: row[1]).translated(by: c)
                    measure(block, c)
                    blocks.append(block)
                }
                meshes.append(try Mesh.merged(blocks))
            case .marks:
                var bands: [Mesh] = []
                for stored in level.targetCells + level.forbiddenCells {
                    let c: Vec3 = centre(size, point(stored))
                    let segments: Int = bands.count < level.targetCells.count ? row[5] : 4
                    let band: Mesh = try Mesh.band(inner: ringInner, outer: ringOuter, bottom: ringBottom, top: ringTop,
                                                   segments: segments).translated(by: c)
                    measure(band, c)
                    bands.append(band)
                }
                meshes.append(try Mesh.merged(bands))
            case .source:
                let k: Int = part.index
                let c: Vec3 = centre(size, state.positions[k])
                let shapes: [Mesh] = try sourceShapes(c, phase: state.phases[k], anchored: level.anchored.contains(k),
                                                      locked: level.locked.contains(k), row: row)
                for shape in shapes { measure(shape, c) }
                meshes.append(try Mesh.merged(shapes))
            case .shells:
                let k: Int = part.index
                let ordered: Crest = crest(size, state.positions[k], phase: state.phases[k], k: level.waveNumber,
                                           ordered: true)
                meshes.append(try shellsShape(ordered, centre: centre(size, state.positions[k])))
            case .nodes:
                var beads: [Mesh] = []
                for cell in truth.readout.nodes {
                    let c: Vec3 = centre(size, cell)
                    let bead: Mesh = try Mesh.sphere(centre: c + Vec3(0, beadLift, 0), radius: beadRadius,
                                                     segments: row[2])
                    measure(bead, c)
                    beads.append(bead)
                }
                meshes.append(try Mesh.merged(beads))
            }
        }
        return (meshes, across, vertical)
    }

    /// The first difference of two meshes (counts, indices, positions or normals within 1e-9), or nil.
    static func meshDifference(_ actual: Mesh, _ expected: Mesh) -> String? {
        if actual.positions.count != expected.positions.count || actual.normals.count != expected.normals.count {
            return "\(actual.positions.count) vertices, expected \(expected.positions.count)"
        }
        if actual.indices != expected.indices { return "indices differ" }
        for i in 0..<actual.positions.count where !near(actual.positions[i], expected.positions[i]) {
            return "position \(i) \(actual.positions[i]) expected \(expected.positions[i])"
        }
        for i in 0..<actual.normals.count where !near(actual.normals[i], expected.normals[i], 1e-9) {
            return "normal \(i) differs"
        }
        return nil
    }

    // MARK: Records written again (research D3)

    /// One expected part: kind, index, records and the shapes it holds (for its counts).
    struct PartTruth: Sendable {
        let kind: WavefrontPartKind
        let index: Int
        let records: String
        var rocks: Int = 0
        var rings: Int = 0
        var frames: Int = 0
        var anchored: Bool = false
        var locked: Bool = false
        var shells: Count = Count(v: 0, t: 0)
        var beads: Int = 0

        /// The part's vertices and triangles at detail `row` (research D2).
        func count(_ row: [Int]) -> Count {
            typealias T = WavefrontWeaverSceneTests
            switch kind {
            case .ground: return T.prismCount(4)
            case .rocks: return rocks * T.cubeCount(row[1])
            case .marks: return rings * T.bandCount(row[5]) + frames * T.bandCount(4)
            case .source:
                let pieces: [Count] = T.sourceCounts(anchored: anchored, locked: locked, row: row)
                return pieces[0] + pieces[1] + pieces[2]
            case .shells: return shells
            case .nodes: return beads * T.sphereCount(row[2])
            }
        }
    }

    /// The scene a level and state must give, written again from the field and the spec.
    struct SceneTruth: Sendable {
        let parts: [PartTruth]
        let crests: [Crest]
        let readout: WavefrontReadout
        let sources: [String]
        let field: String
        let judgement: String
        let recordsText: String
    }

    /// The truth of `level` at `state` (spec clarifications 2, 3 and 5).
    static func truth(_ level: Level, _ state: WeaveState) -> SceneTruth {
        let size: GridPoint = level.latticeSize
        let readout: WavefrontReadout = Field.readout(level, state)
        var parts: [PartTruth] = [PartTruth(kind: .ground, index: 0, records: "\(size.x),\(size.y),\(size.z)")]
        if !level.rockCells.isEmpty {
            var cells: [String] = []
            for stored in level.rockCells { cells.append(text(point(stored))) }
            var rocks: PartTruth = PartTruth(kind: .rocks, index: 0, records: cells.joined(separator: ";"))
            rocks.rocks = level.rockCells.count
            parts.append(rocks)
        }
        var targets: [String] = []
        for (index, stored) in level.targetCells.enumerated() where index < readout.targets.count {
            targets.append(text(point(stored)) + readout.targets[index].text)
        }
        var forbidden: [String] = []
        for (index, stored) in level.forbiddenCells.enumerated() where index < readout.forbidden.count {
            forbidden.append(text(point(stored)) + readout.forbidden[index].text)
        }
        let marksText: String = targets.joined(separator: ";") + "|" + forbidden.joined(separator: ";")
        var marks: PartTruth = PartTruth(kind: .marks, index: 0, records: marksText)
        marks.rings = level.targetCells.count
        marks.frames = level.forbiddenCells.count
        parts.append(marks)
        var sources: [String] = []
        var crests: [Crest] = []
        let count: Int = min(state.positions.count, state.phases.count)
        for k in 0..<count {
            var record: String = text(state.positions[k]) + "p\(state.phases[k])"
            if level.anchored.contains(k) { record += "a" }
            if level.locked.contains(k) { record += "l" }
            sources.append(record)
            var source: PartTruth = PartTruth(kind: .source, index: k, records: record)
            source.anchored = level.anchored.contains(k)
            source.locked = level.locked.contains(k)
            parts.append(source)
            crests.append(crest(size, state.positions[k], phase: state.phases[k], k: level.waveNumber))
        }
        for (k, shell) in crests.enumerated() where !shell.radii.isEmpty {
            var shells: PartTruth = PartTruth(kind: .shells, index: k, records: shell.text)
            shells.shells = shell.count
            parts.append(shells)
        }
        if !readout.nodes.isEmpty {
            var cells: [String] = []
            for cell in readout.nodes { cells.append(text(cell)) }
            var nodes: PartTruth = PartTruth(kind: .nodes, index: 0, records: cells.joined(separator: ";"))
            nodes.beads = readout.nodes.count
            parts.append(nodes)
        }
        var intensities: [Int] = []
        for cell in readout.cells { intensities.append(cell.intensity) }
        let field: String = joined(intensities)
        let judgement: String = Field.judge(level, state).canonicalText
        var recordsText: String = ""
        for part in parts { recordsText += "\(part.kind.rawValue) \(part.index) \(part.records)\n" }
        recordsText += "field \(field)\njudgement \(judgement)\n"
        return SceneTruth(parts: parts, crests: crests, readout: readout, sources: sources, field: field,
                          judgement: judgement, recordsText: recordsText)
    }

    /// The readout hash text of `WavefrontWeaverField.readoutHash`, rebuilt from the snapshot's records: the lattice
    /// line, the source records ("k:" + record), the nodes record, the field line, the target and forbidden letters
    /// and the physical judgement.
    static func readoutText(_ level: Level, _ state: WeaveState, _ snapshot: Snapshot) -> String {
        let size: GridPoint = level.latticeSize
        var sources: [String] = []
        var nodes: String = ""
        for part in snapshot.parts {
            if part.kind == .source { sources.append("\(part.index):" + part.records) }
            if part.kind == .nodes { nodes = part.records }
        }
        var targets: [String] = []
        for (index, mark) in snapshot.targets.enumerated() { targets.append("\(index):" + mark.text) }
        var forbidden: [String] = []
        for (index, mark) in snapshot.forbidden.enumerated() { forbidden.append("\(index):" + mark.text) }
        var text: String = "lattice \(size.x),\(size.y),\(size.z) lambda \(level.wavelength)\n"
        text += "sources " + sources.joined(separator: ";") + "\n"
        text += "nodes " + nodes + "\n"
        text += "intensity " + joined(snapshot.intensities) + "\n"
        text += "targets " + targets.joined(separator: ";") + "\n"
        text += "forbidden " + forbidden.joined(separator: ";") + "\n"
        text += "judgement " + Field.physicalJudge(level, state).canonicalText + "\n"
        return text
    }

    /// The scene digest of research D3, written again: SHA-256 of "ww-scene 1\n<tier> <detailTier>\n", per part
    /// "<kind> <index> <mesh digest> <records>\n", "field <intensities>\n" and "judgement <text>\n".
    static func sceneDigest(of snapshot: Snapshot) -> String {
        var text: String = "ww-scene 1\n\(snapshot.tier) \(snapshot.detailTier)\n"
        for part in snapshot.parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest) \(part.records)\n"
        }
        text += "field \(joined(snapshot.intensities))\njudgement \(snapshot.judgement)\n"
        return sha(text)
    }

    // MARK: Inspection

    /// Every mismatch of `snapshot` against the truth: part keys, order, roles and counts; records, structured
    /// records, field, judgement, digests and the readout hash; bounds and camera; shapes when `shapes`.
    static func inspect(_ level: Level, _ state: WeaveState, _ snapshot: Snapshot, truth: SceneTruth,
                        shapes: Bool) -> WavefrontSceneInspection {
        var found: WavefrontSceneInspection = WavefrontSceneInspection()
        let tag: String = "\(level.id) \(state.line) tier \(snapshot.tier)"
        guard snapshot.detailTier >= 0 && snapshot.detailTier < detailRows.count else {
            found.keys.append("\(tag): detail row \(snapshot.detailTier)")
            return found
        }
        let row: [Int] = detailRows[snapshot.detailTier]
        var expectedKeys: [String] = []
        for part in truth.parts { expectedKeys.append("\(part.kind.rawValue) \(part.index)") }
        if partKeys(snapshot) != expectedKeys {
            found.keys.append("\(tag): parts \(partKeys(snapshot)), expected \(expectedKeys)")
            return found
        }
        var sum: Int = 0
        for (position, part) in snapshot.parts.enumerated() {
            let want: PartTruth = truth.parts[position]
            let counted: Count = Count(v: part.mesh.positions.count, t: part.mesh.triangleCount)
            sum += counted.v
            if counted != want.count(row) {
                found.keys.append("\(tag) \(part.kind.rawValue) \(part.index): \(counted.v)/\(counted.t), "
                    + "expected \(want.count(row).v)/\(want.count(row).t)")
            }
            if part.role != role(part.kind) { found.keys.append("\(tag) \(part.kind.rawValue): role \(part.role)") }
            if counted.v == 0 { found.keys.append("\(tag) \(part.kind.rawValue): an empty part") }
            if part.records != want.records {
                found.records.append("\(tag) \(part.kind.rawValue) \(part.index): '\(part.records)', "
                    + "expected '\(want.records)'")
            }
        }
        if snapshot.vertexCount != sum || snapshot.drawCalls != snapshot.parts.count {
            found.keys.append("\(tag): vertexCount \(snapshot.vertexCount) / \(sum), drawCalls \(snapshot.drawCalls)")
        }
        if snapshot.tier < 0 || snapshot.state != state || snapshot.levelFingerprint != level.fingerprint {
            found.keys.append("\(tag): tier, state or fingerprint echo")
        }
        inspectRecords(level, state, snapshot, truth: truth, tag: tag, into: &found)
        var meshes: [Mesh] = []
        for part in snapshot.parts { meshes.append(part.mesh) }
        let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
        if !same(sphere.centre, snapshot.boundsCentre) || sphere.radius.bitPattern != snapshot.boundsRadius.bitPattern {
            found.bounds.append("\(tag): bounds \(snapshot.boundsCentre) \(snapshot.boundsRadius)")
        }
        let camera: OrbitCamera = SphereFraming.authoredCamera(centre: sphere.centre, radius: sphere.radius)
        if Compiler.camera(snapshot) != camera { found.bounds.append("\(tag): camera") }
        if shapes { inspectShapes(level, state, snapshot, truth: truth, row: row, tag: tag, into: &found) }
        return found
    }

    /// The records half of ``inspect(_:_:_:truth:shapes:)``.
    static func inspectRecords(_ level: Level, _ state: WeaveState, _ snapshot: Snapshot, truth: SceneTruth,
                               tag: String, into found: inout WavefrontSceneInspection) {
        if snapshot.recordsText != truth.recordsText {
            found.records.append("\(tag): records text differs")
        }
        if snapshot.recordsDigest != sha(truth.recordsText) { found.records.append("\(tag): records digest") }
        if joined(snapshot.intensities) != truth.field { found.records.append("\(tag): field line") }
        if snapshot.judgement != truth.judgement { found.records.append("\(tag): judgement \(snapshot.judgement)") }
        if snapshot.targets != truth.readout.targets || snapshot.forbidden != truth.readout.forbidden {
            found.records.append("\(tag): marks echo")
        }
        if snapshot.nodes != truth.readout.nodes { found.records.append("\(tag): nodes echo") }
        if snapshot.sources.count != truth.sources.count {
            found.records.append("\(tag): \(snapshot.sources.count) source records")
        } else {
            for (k, record) in snapshot.sources.enumerated() {
                let wanted: Bool = record.source == k && record.cell == state.positions[k]
                    && record.phase == state.phases[k] && record.anchored == level.anchored.contains(k)
                    && record.locked == level.locked.contains(k) && record.text == truth.sources[k]
                if !wanted { found.records.append("\(tag): source record \(k) \(record.text)") }
            }
        }
        var shells: [String] = []
        for (k, shell) in truth.crests.enumerated() where !shell.radii.isEmpty {
            shells.append("\(k) \(shell.k) \(joined(shell.radii)) \(joined(shell.facetCounts)) \(shell.text)")
        }
        var actual: [String] = []
        for record in snapshot.shells {
            actual.append("\(record.source) \(record.waveNumber) \(joined(record.radii)) \(joined(record.facets)) "
                + record.text)
        }
        if actual != shells { found.records.append("\(tag): shell records \(actual), expected \(shells)") }
        if sha(readoutText(level, state, snapshot)) != Field.readoutHash(level, state) {
            found.records.append("\(tag): the records differ from the readout hash's texts")
        }
    }

    /// The shapes half of ``inspect(_:_:_:truth:shapes:)``: every part against its rebuild; object shapes within 0.40
    /// across and 0.46 up or down of their cell centre.
    static func inspectShapes(_ level: Level, _ state: WeaveState, _ snapshot: Snapshot, truth: SceneTruth,
                              row: [Int], tag: String, into found: inout WavefrontSceneInspection) {
        do throws(MeshError) {
            let expected: (meshes: [Mesh], across: Double, vertical: Double) = try expectedShapes(level, state, truth,
                                                                                                   row: row)
            for (position, part) in snapshot.parts.enumerated() where position < expected.meshes.count {
                if let difference = meshDifference(part.mesh, expected.meshes[position]) {
                    found.shapes.append("\(part.kind.rawValue) \(part.index) \(tag): \(difference)")
                }
            }
            if expected.across > ringOuter + tolerance || expected.vertical > 0.46 + tolerance {
                found.shapes.append("reach \(tag): \(expected.across) across, \(expected.vertical) up or down")
            }
        } catch {
            found.shapes.append("rebuild \(tag): \(error)")
        }
    }

    /// The source parts measured on the compiler's meshes (split by the builders' counts into body, oscillator and
    /// hand): the hand's box centre against c + (0.30 sin α, 0.24, −0.30 cos α) within 1e-9, and the least gaps hand
    /// above body, oscillator past body (horizontal) and hand above the oscillator crest.
    static func sourceMeasures(_ level: Level, _ state: WeaveState,
                               _ snapshot: Snapshot) -> (gaps: [Double], lines: [String]) {
        var gaps: [Double] = [Double.infinity, Double.infinity, Double.infinity]
        var lines: [String] = []
        guard snapshot.detailTier >= 0 && snapshot.detailTier < detailRows.count else { return (gaps, lines) }
        let row: [Int] = detailRows[snapshot.detailTier]
        let size: GridPoint = level.latticeSize
        for part in snapshot.parts where part.kind == .source && part.index < state.positions.count {
            let k: Int = part.index
            let pieces: [Count] = sourceCounts(anchored: level.anchored.contains(k), locked: level.locked.contains(k),
                                               row: row)
            let positions: [Vec3] = part.mesh.positions
            guard positions.count == pieces[0].v + pieces[1].v + pieces[2].v else { continue }
            let c: Vec3 = centre(size, state.positions[k])
            var bodyTop: Double = -Double.infinity
            var bodyOut: Double = 0
            var ringIn: Double = Double.infinity
            var ringTop: Double = -Double.infinity
            var lo: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
            var hi: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
            for (i, p) in positions.enumerated() {
                let horizontal: Double = ((p.x - c.x) * (p.x - c.x) + (p.z - c.z) * (p.z - c.z)).squareRoot()
                if i < pieces[0].v {
                    bodyTop = max(bodyTop, p.y - c.y)
                    bodyOut = max(bodyOut, horizontal)
                } else if i < pieces[0].v + pieces[1].v {
                    ringIn = min(ringIn, horizontal)
                    ringTop = max(ringTop, p.y - c.y)
                } else {
                    lo = Vec3(min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z))
                    hi = Vec3(max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z))
                }
            }
            let middle: Vec3 = (lo + hi) / 2
            if !near(middle, handCentre(c, phase: state.phases[k])) {
                lines.append("\(level.id) \(state.line) source \(k): hand at \(middle)")
            }
            let handBottom: Double = lo.y - c.y
            gaps[0] = min(gaps[0], handBottom - bodyTop)
            gaps[1] = min(gaps[1], ringIn - bodyOut)
            gaps[2] = min(gaps[2], handBottom - ringTop)
        }
        return (gaps, lines)
    }

    // MARK: T-R03G1804-013 — every lattice becomes a scene (US1)

    /// The counts digest lines over the 200 curriculum scenes from the sweep (research D3): "<id> <label> <kinds>
    /// <v0> <t0> … <v3> <t3>\n".
    static func countLines() -> String {
        var text: String = ""
        for index in 0..<(sweep.count / 8) {
            for which in 0..<2 {
                guard let four = rows(entry: index, which: which) else { continue }
                var line: String = "\(four[0].id) \(four[0].label) \(codes(four[0]))"
                for tier in 0...3 { line += " \(four[tier].vertexCount) \(four[tier].triangleCount)" }
                text += line + "\n"
            }
        }
        return text
    }

    /// The concatenated tier-0 records texts of the 200 curriculum scenes, start before target (research D3).
    static func recordTexts() -> String {
        var text: String = ""
        for index in 0..<(sweep.count / 8) {
            for which in 0..<2 {
                guard let four = rows(entry: index, which: which) else { continue }
                text += four[0].recordsText
            }
        }
        return text
    }

    @Test func everyCurriculumLevelCompiles() throws {
        let all: [Entry] = try Self.entries()
        #expect(all.count == 100)
        let rows: [WavefrontSweepRow] = Self.sweep
        #expect(rows.count == 800)
        var failures: [String] = []
        for row in rows where row.failure != nil || row.detailRow != row.tier {
            failures.append("\(row.id) \(row.label) tier \(row.tier): \(row.failure ?? "detail row \(row.detailRow)")")
        }
        #expect(failures.isEmpty, "\(failures.count) failures: \(failures.prefix(3))")
        // Parts in the order ground, rocks (R > 0), marks, sources 0 … n − 1, shells in source order (a source with a
        // facet), nodes (a node); per scene and row the model's vertices and triangles (the counts of spec
        // clarification 2 against every part).
        let keys: [String] = Self.sweepLines { (found: WavefrontSceneInspection) -> [String] in found.keys }
        #expect(keys.isEmpty, "\(keys.count) part, count or role mismatches: \(keys.prefix(3))")
        var sums: [Int] = [0, 0, 0, 0]
        var largest: [(Int, String)] = [(0, ""), (0, ""), (0, ""), (0, "")]
        var least: [(Int, String)] = [(Int.max, ""), (Int.max, ""), (Int.max, ""), (Int.max, "")]
        var fewest: Int = Int.max
        var most: Int = 0
        var startsWithoutShells: Int = 0
        var startsWithoutNode: Int = 0
        for index in 0..<all.count {
            for which in 0..<2 {
                guard let four = Self.rows(entry: index, which: which) else { continue }
                fewest = min(fewest, four[0].kinds.count)
                most = max(most, four[0].kinds.count)
                if which == 0 && !four[0].kinds.contains(.shells) { startsWithoutShells += 1 }
                if which == 0 && !four[0].kinds.contains(.nodes) { startsWithoutNode += 1 }
                for tier in 0...3 {
                    let row: WavefrontSweepRow = four[tier]
                    sums[tier] += row.vertexCount
                    let label: String = "\(row.id) \(row.label)"
                    if row.vertexCount > largest[tier].0 { largest[tier] = (row.vertexCount, label) }
                    if row.vertexCount < least[tier].0 { least[tier] = (row.vertexCount, label) }
                }
            }
        }
        let lines: String = Self.countLines()
        #expect(lines.hasPrefix("ww-001 start g,m,s0,w0,n 1544 2344 1080 1516 832 1072 542 580\n"), "first count line")
        #expect(Self.sha(lines) == "d58c69f3ea5e1c2fcd1a00045b67dfc2685d7e24a15fe73f8570628fe6842fc7",
                "counts digest (research D3)")
        #expect(sums == [552_009, 367_969, 298_593, 180_017], "row sums \(sums)")
        let largestCounts: [Int] = [5_687, 3_895, 3_247, 2_085]
        let leastCounts: [Int] = [949, 603, 457, 243]
        for tier in 0...3 {
            #expect(largest[tier].0 == largestCounts[tier] && largest[tier].1 == "ww-084 target",
                    "largest at row \(tier): \(largest[tier])")
            #expect(least[tier].0 == leastCounts[tier] && least[tier].1 == "ww-019 start",
                    "least at row \(tier): \(least[tier])")
        }
        #expect(fewest == 3 && most == 10, "3 … 10 parts: \(fewest) … \(most)")
        if let ww084 = Self.rows(entry: 83, which: 1), let ww019 = Self.rows(entry: 18, which: 0) {
            #expect(Self.codes(ww084[0]) == "g,r,m,s0,s1,s2,w0,w1,w2,n" && Self.codes(ww019[0]) == "g,m,s0")
            #expect(ww084[0].triangleCount == 8_388 && ww019[0].triangleCount == 1_536)
        }
        #expect(startsWithoutShells == 8 && startsWithoutNode == 53,
                "starts without shells \(startsWithoutShells), without a node \(startsWithoutNode)")
    }

    @Test func layoutIsTheSharedLattice() throws {
        #expect(Compiler.layerLift == 0.70 && Compiler.bedMargin == 0.30 && Compiler.bedThickness == 0.10)
        var levels: [Level] = []
        for entry in try Self.entries() { levels.append(entry.level) }
        levels.append(try Fixtures.fxSmall())
        levels.append(try Fixtures.cxCoherence())
        levels.append(try Fixtures.cube())
        var wrong: [String] = []
        var cells: Int = 0
        for level in levels {
            for cell in level.cells {
                cells += 1
                let actual: Vec3 = Compiler.cellCentre(level, cell)
                let shared: Vec3 = LatticeLayout.cellCentre(cell, size: level.latticeSize, lift: 0.70)
                if !Self.same(actual, shared) { wrong.append("\(level.id) \(cell): not the shared layout") }
                if !Self.near(actual, Self.centre(level.latticeSize, cell)) { wrong.append("\(level.id) \(cell)") }
            }
        }
        #expect(wrong.isEmpty, "\(wrong.count): \(wrong.prefix(3))")
        #expect(cells > 0, "every cell of every level: \(cells)")
        // The box (FR-002): lowest y exactly 0, |x| ≤ s_x ÷ 2 + 0.30 + 0.0087, |z| ≤ s_y ÷ 2 + 0.30 + 0.0087,
        // highest y ≤ s_z + 0.2087, the lowest shell point at y ≥ 0.1913 (research D1).
        var extremes: [WavefrontSweepRow] = []
        for row in Self.sweep where row.failure == nil { extremes.append(row) }
        let fixtureLevels: [Level] = [try Fixtures.fxSmall(), try Fixtures.cxCoherence(), try Fixtures.cube()]
        for level in fixtureLevels {
            extremes.append(Self.row(level, state: level.startState, label: "start", entryIndex: -1, tier: 0,
                                     shapes: true))
        }
        #expect(extremes.count == 803)
        var outside: [String] = []
        var levelOf: [String: GridPoint] = [:]
        for level in levels { levelOf[level.id] = level.latticeSize }
        for row in extremes {
            guard let size = levelOf[row.id] else { continue }
            let halfX: Double = Double(size.x) / 2 + 0.30 + 0.0087
            let halfZ: Double = Double(size.y) / 2 + 0.30 + 0.0087
            let tag: String = "\(row.id) \(row.label) tier \(row.tier)"
            if row.lowest.y != 0 { outside.append("\(tag): lowest y \(row.lowest.y)") }
            if row.lowest.x < -halfX || row.highest.x > halfX { outside.append("\(tag): x \(row.lowest.x)") }
            if row.lowest.z < -halfZ || row.highest.z > halfZ { outside.append("\(tag): z \(row.lowest.z)") }
            if row.highest.y > Double(size.z) + 0.2087 { outside.append("\(tag): highest y \(row.highest.y)") }
            if row.shellLowestY < 0.1913 { outside.append("\(tag): lowest shell y \(row.shellLowestY)") }
            if row.wallReach > 0.0087 { outside.append("\(tag): wall reach \(row.wallReach)") }
        }
        #expect(outside.isEmpty, "\(outside.count): \(outside.prefix(3))")
        // Every object shape within 0.40 across and 0.46 up or down of its cell centre (tier-3 rebuilds and the
        // fixtures at tier 0).
        var reach: [String] = []
        for row in extremes { for line in row.inspection.shapes where line.hasPrefix("reach ") { reach.append(line) } }
        #expect(reach.isEmpty, "\(reach.prefix(3))")
    }

    @Test func latticeLayoutBed() throws {
        // The ground part equals `LatticeLayout.bed(size:margin: 0.30, thickness: 0.10)` bit for bit (24 / 12 on every
        // row): the witness scenes hold every level's start at tier 3 and the bed has no detail.
        let all: [Entry] = try Self.entries()
        let scenes: [[Snapshot?]] = Self.witnessCompile.scenes
        #expect(scenes.count == all.count)
        var wrong: [String] = []
        var checked: Int = 0
        for (index, entry) in all.enumerated() where index < scenes.count {
            guard let first = scenes[index].first, let snapshot = first,
                  let ground = Self.part(snapshot, .ground, 0) else {
                wrong.append("\(entry.level.id): no ground")
                continue
            }
            let bed: Mesh = try LatticeLayout.bed(size: entry.level.latticeSize, margin: 0.30, thickness: 0.10)
            var bits: Bool = ground.mesh.positions.count == bed.positions.count && ground.mesh.indices == bed.indices
            if bits {
                for i in 0..<bed.positions.count where !Self.same(ground.mesh.positions[i], bed.positions[i]) {
                    bits = false
                }
            }
            if !bits || ground.mesh != bed || ground.mesh.digest != bed.digest { wrong.append(entry.level.id) }
            checked += 1
        }
        #expect(wrong.isEmpty && checked == 100, "\(wrong.prefix(3))")
        var counts: Set<String> = []
        for row in Self.sweep where !row.vertices.isEmpty { counts.insert("\(row.vertices[0])/\(row.triangles[0])") }
        #expect(counts == ["24/12"], "ground counts on every row: \(counts)")
        // research D13, `flatPrism` and `LatticeLayout` rows: 4 outline points (6 · 4 = 24 vertices), depth 0.10 > 0,
        // margin 0.30 finite and ≥ 0, sides 1 … 4 of a checked level; the refusals exist but cannot fire.
        for entry in all {
            let size: GridPoint = entry.level.latticeSize
            #expect(size.x >= 1 && size.x <= 4 && size.y >= 1 && size.y <= 4 && size.z >= 1 && size.z <= 4)
        }
        #expect(Self.prismCount(4) == Count(v: 24, t: 12))
        var refused: Int = 0
        let bad: [(GridPoint, Double, Double)] = [(GridPoint(x: 0, y: 1, z: 1), 0.30, 0.10),
                                                  (GridPoint(x: 2, y: 2, z: 1), -0.1, 0.10),
                                                  (GridPoint(x: 2, y: 2, z: 1), 0.30, 0)]
        for (size, margin, thickness) in bad {
            do throws(MeshError) {
                _ = try LatticeLayout.bed(size: size, margin: margin, thickness: thickness)
            } catch {
                refused += 1
            }
        }
        #expect(refused == 3, "the bed's refusals exist: \(refused)")
    }

    @Test func groundRocksAndMarksFollowTheLevel() throws {
        let all: [Entry] = try Self.entries()
        var wrong: [String] = []
        for index in 0..<all.count {
            let level: Level = all[index].level
            for which in 0..<2 {
                guard let four = Self.rows(entry: index, which: which) else { continue }
                let first: WavefrontSweepRow = four[0]
                let size: GridPoint = level.latticeSize
                if first.records.first != "\(size.x),\(size.y),\(size.z)" { wrong.append("\(level.id) ground record") }
                let hasRocks: Bool = first.kinds.contains(.rocks)
                if hasRocks != !level.rockCells.isEmpty { wrong.append("\(level.id) rocks presence") }
                if let at = first.kinds.firstIndex(of: .rocks) {
                    var cells: [String] = []
                    for stored in level.rockCells { cells.append(Self.text(Self.point(stored))) }
                    if first.records[at] != cells.joined(separator: ";") { wrong.append("\(level.id) rocks record") }
                    if first.vertices[at] != 380 * level.rockCells.count
                        || first.triangles[at] != 588 * level.rockCells.count {
                        wrong.append("\(level.id) rocks counts \(first.vertices[at])")
                    }
                }
                if let at = first.kinds.firstIndex(of: .marks) {
                    let rings: Int = level.targetCells.count
                    let frames: Int = level.forbiddenCells.count
                    if first.vertices[at] != 125 * rings + 25 * frames
                        || first.triangles[at] != 192 * rings + 32 * frames {
                        wrong.append("\(level.id) marks counts \(first.vertices[at])")
                    }
                    for tier in 1...3 {
                        let ring: Count = Self.bandCount(Self.detailRows[tier][5])
                        if four[tier].vertices[at] != ring.v * rings + 25 * frames {
                            wrong.append("\(level.id) marks counts at tier \(tier)")
                        }
                    }
                } else {
                    wrong.append("\(level.id) no marks")
                }
            }
        }
        #expect(wrong.isEmpty, "\(wrong.count): \(wrong.prefix(3))")
        // Shapes (tier 3 rebuilds: bevelled cubes 0.40 bevel 0.06 at the rock cells, rings and square frames on the
        // cells' floors) and the three level-only parts equal across the start and target of every level.
        var shapes: [String] = []
        for row in Self.sweep {
            for line in row.inspection.shapes
            where line.hasPrefix("ground ") || line.hasPrefix("rocks ") || line.hasPrefix("marks ") {
                shapes.append(line)
            }
        }
        #expect(shapes.isEmpty, "\(shapes.prefix(3))")
        let levelOnly: [String] = Self.sweepLines { (found: WavefrontSceneInspection) -> [String] in found.levelOnly }
        #expect(levelOnly.isEmpty, "\(levelOnly.prefix(3))")
        #expect(Self.cubeCount(3) == Count(v: 380, t: 588) && Self.bandCount(24) == Count(v: 125, t: 192)
                && Self.bandCount(4) == Count(v: 25, t: 32), "the pieces of research D2 at row 0")
    }

    @Test func marksFollowTheReadout() throws {
        // The marks record "<x>,<y>,<z><l|d>" joined by ";", "|", then "<x>,<y>,<z><b|q>" equals the readout's
        // targets and forbidden letters at every start and target (the inspection writes it again from `readout`).
        let all: [Entry] = try Self.entries()
        var wrong: [String] = []
        for index in 0..<all.count {
            let level: Level = all[index].level
            let states: [WeaveState] = [level.startState, all[index].target]
            for which in 0..<2 {
                guard let four = Self.rows(entry: index, which: which),
                      let at = four[0].kinds.firstIndex(of: .marks) else {
                    wrong.append("\(level.id) no marks")
                    continue
                }
                let shown: WavefrontReadout = Field.readout(level, states[which])
                var targets: [String] = []
                for (t, stored) in level.targetCells.enumerated() {
                    targets.append(Self.text(Self.point(stored)) + shown.targets[t].text)
                }
                var forbidden: [String] = []
                for (f, stored) in level.forbiddenCells.enumerated() {
                    forbidden.append(Self.text(Self.point(stored)) + shown.forbidden[f].text)
                }
                let expected: String = targets.joined(separator: ";") + "|" + forbidden.joined(separator: ";")
                for tier in 0...3 where four[tier].records[at] != expected {
                    wrong.append("\(level.id) \(which) tier \(tier): \(four[tier].records[at])")
                }
                if which == 1 && expected.contains("d") { wrong.append("\(level.id): a dark target at the target") }
            }
        }
        #expect(wrong.isEmpty, "\(wrong.count): \(wrong.prefix(3))")
        var records: [String] = []
        for row in Self.sweep {
            for line in row.inspection.records where line.contains("marks") { records.append(line) }
        }
        #expect(records.isEmpty, "\(records.prefix(3))")
        // research D13, `Mesh.band` row: 0 < inner 0.30 < outer 0.40, bottom −0.46 < top −0.42, segments ≥ 4.
        var segments: Int = Int.max
        for row in Self.detailRows { segments = min(segments, row[5]) }
        #expect(0 < Self.ringInner && Self.ringInner < Self.ringOuter && Self.ringBottom < Self.ringTop)
        #expect(segments >= 4 && segments == 8, "ring segments ≥ 4 on every row; the frame uses 4")
        let frame: Mesh = try Mesh.band(inner: Self.ringInner, outer: Self.ringOuter, bottom: Self.ringBottom,
                                        top: Self.ringTop, segments: 4)
        #expect(Self.closureProblem(frame) == nil && frame.positions.count == 25)
    }

    @Test func sourcesShowTheirDials() throws {
        // Shapes (tier-3 rebuilds of body, oscillator tube and hand) and, on every row, the hand's centre measured
        // on the compiler's mesh at c + (0.30 sin α, 0.24, −0.30 cos α) within 1e-9.
        var shapes: [String] = []
        for row in Self.sweep {
            for line in row.inspection.shapes where line.hasPrefix("source ") { shapes.append(line) }
        }
        #expect(shapes.isEmpty, "\(shapes.prefix(3))")
        let hands: [String] = Self.sweepLines { (found: WavefrontSceneInspection) -> [String] in found.sources }
        #expect(hands.isEmpty, "\(hands.count): \(hands.prefix(3))")
        // Gaps on every row (model, research D2): hand above body ≥ 0.0100, oscillator past body ≥ 0.0487, hand above
        // the oscillator crest ≥ 0.1150.
        var gaps: [Double] = [Double.infinity, Double.infinity, Double.infinity]
        for row in Self.sweep {
            for i in 0..<3 { gaps[i] = min(gaps[i], row.gaps[i]) }
        }
        #expect(gaps[0] >= 0.0100 - Self.tolerance, "hand above body: \(gaps[0])")
        #expect(gaps[1] >= 0.0487, "oscillator past body: \(gaps[1])")
        #expect(gaps[2] >= 0.1150 - Self.tolerance, "hand above the crest: \(gaps[2])")
        // Records "<x>,<y>,<z>p<φ>[a][l]" equal to the readout hash's source text (the inspection rebuilds the hash
        // text from the records); 71 anchored and 109 locked sources over the curriculum's starts.
        let records: [String] = Self.sweepLines { (found: WavefrontSceneInspection) -> [String] in found.records }
        #expect(records.isEmpty, "\(records.count): \(records.prefix(3))")
        var anchored: Int = 0
        var locked: Int = 0
        let all: [Entry] = try Self.entries()
        for index in 0..<all.count {
            guard let four = Self.rows(entry: index, which: 0) else { continue }
            for (position, kind) in four[0].kinds.enumerated() where kind == .source {
                let record: String = four[0].records[position]
                if record.hasSuffix("a") || record.hasSuffix("al") { anchored += 1 }
                if record.hasSuffix("l") { locked += 1 }
            }
        }
        #expect(anchored == 71 && locked == 109, "anchored \(anchored), locked \(locked)")
        // research D13: sphere radii 0.05, 0.08, 0.18 > 0 and segments ≥ 3; bevels 0.06 < 0.16, 0.06 < 0.20,
        // 0.02 < 0.045; tube radius 0.025 > 0 and N ≥ 8 distinct points on a circle of radius 0.30.
        var least: [Int] = [Int.max, Int.max, Int.max]
        for row in Self.detailRows {
            least[0] = min(least[0], row[2])
            least[1] = min(least[1], row[4])
            least[2] = min(least[2], row[1])
        }
        #expect(least[0] >= 3 && least[1] >= 8 && least[2] >= 1)
        #expect(Self.handRadius > 0 && Self.beadRadius > 0 && Self.ballRadius > 0 && Self.tubeRadius > 0)
        #expect(Self.blockBevel < Self.blockEdge / 2 && Self.rockBevel < Self.rockEdge / 2
                && Self.handBevel < Self.handCube / 2)
        let pieces: [Count] = Self.sourceCounts(anchored: true, locked: true, row: Self.detailRows[0])
        #expect(pieces == [Count(v: 380, t: 588), Count(v: 275, t: 480), Count(v: 380, t: 588)])
        let ball: [Count] = Self.sourceCounts(anchored: false, locked: false, row: Self.detailRows[0])
        #expect(ball[0] == Count(v: 145, t: 264) && ball[2] == Count(v: 145, t: 264))
    }

    /// Every lattice size 1 … 4 per side, cell, wavelength and phase: the compiler's crest shells against the ones
    /// written again here, and the extremes (radii, facets, points, part counts, area, edge, crest cells).
    struct CrestSearch: Sendable {
        var configurations: Int = 0
        var mismatches: [String] = []
        var radii: Int = 0
        var facets: Int = 0
        var points: [Int] = [Int.max, 0]
        var largest: Count = Count(v: 0, t: 0)
        var largestAt: String = ""
        var area: Double = Double.infinity
        var edge: Double = Double.infinity
        var crestCells: Int = 0
    }

    /// The crest search, once per process (parallel over the 64 lattice sizes).
    static let crestSearch: CrestSearch = buildCrestSearch()

    /// Runs the crest search.
    static func buildCrestSearch() -> CrestSearch {
        var sizes: [GridPoint] = []
        for x in 1...4 { for y in 1...4 { for z in 1...4 { sizes.append(GridPoint(x: x, y: y, z: z)) } } }
        let box: SearchBox = SearchBox()
        let all: [GridPoint] = sizes
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            let size: GridPoint = all[index]
            var found: CrestSearch = CrestSearch()
            for z in 0..<size.z {
                for y in 0..<size.y {
                    for x in 0..<size.x {
                        let cell: GridPoint = GridPoint(x: x, y: y, z: z)
                        for wavelength in wavelengths {
                            let k: Int = 12 / wavelength
                            for phase in 0..<12 {
                                searchOne(size, cell, k: k, phase: phase, into: &found)
                            }
                        }
                    }
                }
            }
            box.add(found)
        }
        return box.merged()
    }

    /// One configuration of the crest search.
    static func searchOne(_ size: GridPoint, _ cell: GridPoint, k: Int, phase: Int, into found: inout CrestSearch) {
        found.configurations += 1
        let mine: Crest = crest(size, cell, phase: phase, k: k, ordered: true)
        let theirs: WavefrontCrestShell = Compiler.crestShell(size: size, waveNumber: k, cell: cell, phase: phase)
        var theirCounts: [Int] = []
        var theirPoints: [Int] = []
        for ring in theirs.facets {
            theirCounts.append(ring.count)
            for facet in ring { theirPoints.append(facet.points.count) }
        }
        var myPoints: [Int] = []
        var facets: Int = 0
        for ring in mine.facets {
            facets += ring.count
            for facet in ring {
                myPoints.append(facet.points.count)
                found.points[0] = min(found.points[0], facet.points.count)
                found.points[1] = max(found.points[1], facet.points.count)
                let measured: (area: Double, edge: Double) = areaAndEdge(facet, k: k)
                found.area = min(found.area, measured.area)
                found.edge = min(found.edge, measured.edge)
            }
        }
        if theirs.radii != mine.radii || theirCounts != mine.facetCounts || theirPoints != myPoints {
            if found.mismatches.count < 5 { found.mismatches.append("\(size) \(cell) k \(k) phase \(phase)") }
        }
        found.radii = max(found.radii, mine.radii.count)
        found.facets = max(found.facets, facets)
        let count: Count = mine.count
        if count.v > found.largest.v {
            found.largest = count
            found.largestAt = "\(size.x),\(size.y),\(size.z) \(text(cell)) k \(k) phase \(phase)"
        }
        var cells: Int = 0
        for z in 0..<size.z {
            for y in 0..<size.y {
                for x in 0..<size.x {
                    let d: Int = abs(x - cell.x) + abs(y - cell.y) + abs(z - cell.z)
                    if (k * d + phase) % 12 == 0 { cells += 1 }
                }
            }
        }
        found.crestCells = max(found.crestCells, cells)
    }

    /// Crest search results gathered from the worker threads under a lock.
    final class SearchBox: @unchecked Sendable {
        private let lock: NSLock = NSLock()
        private var total: CrestSearch = CrestSearch()
        func add(_ found: CrestSearch) {
            lock.lock()
            total.configurations += found.configurations
            if total.mismatches.count < 5 { total.mismatches += found.mismatches }
            total.radii = max(total.radii, found.radii)
            total.facets = max(total.facets, found.facets)
            total.points = [min(total.points[0], found.points[0]), max(total.points[1], found.points[1])]
            let tie: Bool = found.largest.v == total.largest.v && found.largestAt < total.largestAt
            if found.largest.v > total.largest.v || tie {
                total.largest = found.largest
                total.largestAt = found.largestAt
            }
            total.area = min(total.area, found.area)
            total.edge = min(total.edge, found.edge)
            total.crestCells = max(total.crestCells, found.crestCells)
            lock.unlock()
        }
        func merged() -> CrestSearch {
            lock.lock()
            defer { lock.unlock() }
            return total
        }
    }

    @Test func shellsFollowTheCrests() throws {
        // Per source radii R = 12 m − φ > 0 ascending, k = 12 ÷ λ, a facet per octant and radius kept with ≥ 3
        // distinct points, octant order (+,+,+) … (−,−,−): the shell records and the tier-3 slabs of every sweep scene
        // against the ones written here.
        var lines: [String] = []
        for row in Self.sweep {
            for line in row.inspection.shapes where line.hasPrefix("shells ") { lines.append(line) }
            for line in row.inspection.records where line.contains("shell") { lines.append(line) }
        }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(3))")
        // Over every lattice size, cell, wavelength and phase (model, research D4): the compiler's `crestShell` equals
        // the crest written here; ≤ 6 radii, ≤ 28 facets, ≤ 612 vertices / 312 triangles per shells part (size
        // 4 × 4 × 4, cell (0, 0, 0), λ 2, φ 7); facets 3 … 6 points; smallest kept area 0.024056, edge 0.235702.
        let search: CrestSearch = Self.crestSearch
        #expect(search.configurations == 1_000 * 5 * 12, "configurations \(search.configurations)")
        #expect(search.mismatches.isEmpty, "crestShell differs: \(search.mismatches)")
        #expect(search.radii == 6 && search.facets == 28, "radii \(search.radii), facets \(search.facets)")
        #expect(search.largest == Count(v: 612, t: 312) && search.largestAt == "4,4,4 0,0,0 k 6 phase 7",
                "largest shells part \(search.largest) at \(search.largestAt)")
        #expect(search.points == [3, 6], "facet points \(search.points)")
        #expect(abs(search.area - 0.024056) <= 5e-7 && abs(search.edge - 0.235702) <= 5e-7,
                "smallest area \(search.area), edge \(search.edge)")
        // The largest shells part built by the compiler's own builder.
        let size: GridPoint = GridPoint(x: 4, y: 4, z: 4)
        let corner: GridPoint = GridPoint(x: 0, y: 0, z: 0)
        let largest: WavefrontCrestShell = Compiler.crestShell(size: size, waveNumber: 6, cell: corner, phase: 7)
        let mesh: Mesh = try Compiler.shellsMesh(largest, centre: Self.centre(size, corner))
        #expect(mesh.positions.count == 612 && mesh.triangleCount == 312 && Self.closureProblem(mesh) == nil)
        // fx-small's solution: `k4:8f7,20f2` and `k4:12f6,24f1`.
        let small: Level = try Fixtures.fxSmall()
        let solved: Snapshot = try Compiler.compile(small, state: Fixtures.fxSmallSolution, tier: 0)
        #expect(Self.part(solved, .shells, 0)?.records == "k4:8f7,20f2")
        #expect(Self.part(solved, .shells, 1)?.records == "k4:12f6,24f1")
        var texts: [String] = []
        for record in solved.shells { texts.append(record.text) }
        #expect(texts == ["k4:8f7,20f2", "k4:12f6,24f1"])
        // The part is absent when no radius gives a facet: the cube's source 0 (phase 0; radius 12 lies beyond).
        let cube: Level = try Fixtures.cube()
        let impossible: Snapshot = try Compiler.compile(cube, state: cube.startState, tier: 0)
        #expect(Self.part(impossible, .shells, 0) == nil && Self.part(impossible, .shells, 1) != nil)
        // research D13: ≥ 3 distinct points (exact), area ≥ 0.024056 > 0, edge ≥ 0.235702 > 0, depth 0.03 > 0; the
        // shells `.mesh` reason cannot fire (radii and facets come from the field's own arrival rule).
        #expect(Self.slabDepth > 0 && search.area > 0 && search.edge > 0)
    }

    /// The crest cells of the witness states (research D4): per source every cell at arrival 0 other than its own,
    /// with whether it lies within 1e-9 of the plane of a drawn facet (a kept facet of that radius and octant, and the
    /// radius in the snapshot's shell record); the sources on their own crest (phase 0).
    struct CrestCells: Sendable {
        var cells: Int = 0
        var onFacet: Int = 0
        var ownPhase0: Int = 0
        var misses: [String] = []
    }

    /// The crest cells, once per process.
    static let crestCells: CrestCells = buildCrestCells()

    /// Counts the crest cells over the 515 witness states.
    static func buildCrestCells() -> CrestCells {
        var found: CrestCells = CrestCells()
        guard let curriculum = try? loaded.get() else { return found }
        let scenes: [[Snapshot?]] = witnessCompile.scenes
        let root3: Double = Double(3).squareRoot()
        for (index, entry) in curriculum.entries.enumerated() where index < witnesses.count && index < scenes.count {
            let level: Level = entry.level
            let size: GridPoint = level.latticeSize
            let k: Int = level.waveNumber
            for (position, state) in witnesses[index].enumerated() where position < scenes[index].count {
                let shown: WavefrontReadout = Field.readout(level, state)
                for source in 0..<state.positions.count {
                    if state.phases[source] == 0 { found.ownPhase0 += 1 }
                    let own: GridPoint = state.positions[source]
                    let crestOf: Crest = crest(size, own, phase: state.phases[source], k: k)
                    var drawn: [Int] = []
                    if let snapshot = scenes[index][position] {
                        for record in snapshot.shells where record.source == source { drawn = record.radii }
                    }
                    let c: Vec3 = Compiler.cellCentre(level, own)
                    for cell in shown.cells where cell.cell != own && cell.arrivals[source] == 0 {
                        found.cells += 1
                        let w: Vec3 = Compiler.cellCentre(level, cell.cell) - c
                        let lattice: [Double] = [w.x, -w.z, w.y]
                        var on: Bool = false
                        for (r, radius) in crestOf.radii.enumerated() where drawn.contains(radius) {
                            for facet in crestOf.facets[r] {
                                let signs: [Int] = octants[facet.octant]
                                var inside: Bool = true
                                var dot: Double = 0
                                for axis in 0..<3 {
                                    if Double(signs[axis]) * lattice[axis] < -tolerance { inside = false }
                                    dot += Double(signs[axis]) * lattice[axis]
                                }
                                let distance: Double = abs(dot - Double(radius) / Double(k)) / root3
                                if inside && distance <= tolerance { on = true }
                            }
                        }
                        if on {
                            found.onFacet += 1
                        } else if found.misses.count < 3 {
                            found.misses.append("\(level.id) \(state.line) source \(source) cell \(cell.cell)")
                        }
                    }
                }
            }
        }
        return found
    }

    @Test func crestCellsLieOnFacets() throws {
        #expect(Self.witnessCompile.errors.isEmpty, "\(Self.witnessCompile.errors.prefix(3))")
        let found: CrestCells = Self.crestCells
        #expect(found.cells == 5_431 && found.onFacet == 5_431, "\(found.onFacet) of \(found.cells): \(found.misses)")
        #expect(found.ownPhase0 == 85, "sources on their own crest at phase 0: \(found.ownPhase0)")
    }

    @Test func nodesFollowTheField() throws {
        // One bead (sphere 0.08, 145 / 264 at row 0) at c + (0, 0.38, 0) per node of `readout.nodes` in cells order,
        // none elsewhere, the part absent with no node; records the node cells joined by ";" (the sweep's
        // inspection), and the same over every witness state at tier 3 with the shapes rebuilt.
        var lines: [String] = []
        for row in Self.sweep {
            for line in row.inspection.shapes where line.hasPrefix("nodes ") { lines.append(line) }
            for line in row.inspection.records where line.contains("nodes") { lines.append(line) }
        }
        #expect(lines.isEmpty, "\(lines.prefix(3))")
        #expect(Self.sphereCount(6) == Count(v: 145, t: 264))
        let all: [Entry] = try Self.entries()
        let scenes: [[Snapshot?]] = Self.witnessCompile.scenes
        #expect(scenes.count == all.count)
        let box: LineBox = LineBox()
        let counted: LineBox = LineBox()
        let states: [[WeaveState]] = Self.witnesses
        DispatchQueue.concurrentPerform(iterations: min(all.count, scenes.count, states.count)) { (index: Int) in
            let level: Level = all[index].level
            var onRock: Int = 0
            var onSource: Int = 0
            for (position, state) in states[index].enumerated() {
                guard position < scenes[index].count, let snapshot = scenes[index][position] else {
                    box.add("\(level.id) \(state.line): no scene")
                    continue
                }
                let truth: SceneTruth = Self.truth(level, state)
                let found: WavefrontSceneInspection = Self.inspect(level, state, snapshot, truth: truth, shapes: true)
                for line in found.all { box.add(line) }
                let beads: String = ";" + (Self.part(snapshot, .nodes, 0)?.records ?? "") + ";"
                for cell in truth.readout.nodes {
                    if level.isRock(cell) { onRock += 1 }
                    if state.positions.contains(cell) { onSource += 1 }
                    if !beads.contains(";" + Self.text(cell) + ";") {
                        box.add("\(level.id) \(state.line): no bead at \(cell)")
                    }
                }
            }
            counted.add("\(onRock) \(onSource)")
        }
        let problems: [String] = box.all()
        #expect(problems.isEmpty, "\(problems.count): \(problems.prefix(3))")
        var onRock: Int = 0
        var onSource: Int = 0
        for line in counted.all() {
            let fields: [Substring] = line.split(separator: " ")
            if fields.count == 2 {
                onRock += Int(fields[0]) ?? 0
                onSource += Int(fields[1]) ?? 0
            }
        }
        #expect(onRock == 42 && onSource == 21, "node readings on a rock \(onRock), on a source \(onSource)")
    }

    @Test func recordsEqualTheField() throws {
        // Source, shells, marks and nodes records, the field line and the judgement equal `readout`, the readout
        // hash's texts and `judge` at every start and target (the inspection).
        let records: [String] = Self.sweepLines { (found: WavefrontSceneInspection) -> [String] in found.records }
        #expect(records.isEmpty, "\(records.count): \(records.prefix(3))")
        let all: [Entry] = try Self.entries()
        let digests: [(Int, Int, String)] = [
            (0, 1, "cb94428278e03394434b922f319996ec033e9c8dc50aa7a79383b73efff51007"),
            (20, 1, "4a9fbd0c0812c54eedf2d057c5861e5f16676ea42e9697e7108514eda28bc0ad"),
            (40, 1, "9de0eeec71dd35225171c57756c2420af31ded8a613c70ebf4ba7306f8ca944d"),
            (60, 1, "6828cdf0b4df23907549130d1ef5a31f03c1d4f1e8e10affcb3f0917f56af886"),
            (80, 1, "63745a15bb64778ccdd710dfe28eb5734a448b04e3ffae4cc0474c51aea2db3b"),
            (83, 1, "ea1181d07d4853c2c50c59c94de5d8d77c0166b2e8fbd6efab44576d9fb3cb7c"),
            (18, 0, "5fb0264d693ac0e67262bb6959a29f9dc2b7e0402c7fe4ec69d7e11f3fc5b436"),
        ]
        for (index, which, digest) in digests {
            guard let four = Self.rows(entry: index, which: which) else {
                Issue.record("entry \(index) missing")
                continue
            }
            for tier in 0...3 {
                #expect(four[tier].recordsDigest == digest, "\(all[index].level.id) tier \(tier) records digest")
            }
        }
        // The still records of ww-001 and ww-081 at their targets (spec §Model predictions).
        let still: [(Int, [String])] = [
            (0, ["ground 0 3,3,1", "marks 0 2,0,0l;1,1,0l|", "source 0 0,0,0p10a", "shells 0 k1:2f6",
                 "nodes 0 2,0,0;1,1,0;0,2,0"]),
            (80, ["ground 0 4,4,2", "rocks 0 2,1,0;0,0,0;2,3,1", "marks 0 1,1,0l;0,1,1l|0,2,0q;0,1,0q;2,0,0q",
                  "source 0 3,3,1p7a", "source 1 3,0,1p8l", "source 2 3,1,1p9a", "shells 0 k1:5f4", "shells 1 k1:4f6",
                  "shells 2 k1:3f7", "nodes 0 1,1,0;0,1,1"]),
        ]
        for (index, lines) in still {
            guard let four = Self.rows(entry: index, which: 1) else { continue }
            var actual: [String] = []
            for (position, kind) in four[0].kinds.enumerated() {
                actual.append("\(kind.rawValue) \(four[0].indices[position]) \(four[0].records[position])")
            }
            #expect(actual == lines, "\(all[index].level.id) still records: \(actual)")
            #expect(four[0].judgement == "woven")
        }
        #expect(Self.sha(Self.recordTexts()) == "bc5fd415f3d91c44ac862b4c44bd657baaedca9eefd68cf3242dce8a0f9b79b5",
                "records digest of the 200 scenes (research D3)")
    }

    /// What the 415 witness steps change, compared on the tier-3 witness scenes (research D7).
    struct StepSummary: Sendable {
        var total: Int = 0
        var moves: Int = 0
        var turns: Int = 0
        var sourceOwn: Int = 0
        var shellsBoth: Int = 0
        var shellsFlip: Int = 0
        var shellsNone: Int = 0
        var nodes: Int = 0
        var marks: Int = 0
        var problems: [String] = []
    }

    /// The step summary, once per process.
    static let stepSummary: StepSummary = buildStepSummary()

    /// Compares every consecutive pair of witness scenes.
    static func buildStepSummary() -> StepSummary {
        var found: StepSummary = StepSummary()
        let scenes: [[Snapshot?]] = witnessCompile.scenes
        for (index, states) in witnesses.enumerated() where index < scenes.count {
            for step in 1..<max(states.count, 1) where step < scenes[index].count {
                guard let a = scenes[index][step - 1], let b = scenes[index][step] else {
                    found.problems.append("entry \(index) step \(step): no scene")
                    continue
                }
                compareStep(a, b, tag: "entry \(index) step \(step)", into: &found)
            }
        }
        return found
    }

    /// One witness step: exactly one source's (cell, phase) key changes; only that source's part, its shells part,
    /// the nodes part and the records may differ.
    static func compareStep(_ a: Snapshot, _ b: Snapshot, tag: String, into found: inout StepSummary) {
        found.total += 1
        var moved: [Int] = []
        let count: Int = min(a.state.positions.count, b.state.positions.count)
        for k in 0..<count
        where a.state.positions[k] != b.state.positions[k] || a.state.phases[k] != b.state.phases[k] {
            moved.append(k)
        }
        guard moved.count == 1, let k = moved.first else {
            found.problems.append("\(tag): \(moved.count) source keys change")
            return
        }
        if a.state.positions[k] != b.state.positions[k] { found.moves += 1 } else { found.turns += 1 }
        if part(a, .source, k) != part(b, .source, k) { found.sourceOwn += 1 }
        let before: Bool = part(a, .shells, k) != nil
        let after: Bool = part(b, .shells, k) != nil
        if before && after {
            found.shellsBoth += 1
        } else if before || after {
            found.shellsFlip += 1
        } else {
            found.shellsNone += 1
        }
        if part(a, .nodes, 0) != part(b, .nodes, 0) { found.nodes += 1 }
        let marksA: WavefrontScenePart? = part(a, .marks, 0)
        let marksB: WavefrontScenePart? = part(b, .marks, 0)
        if marksA?.records != marksB?.records { found.marks += 1 }
        if marksA?.mesh != marksB?.mesh || part(a, .ground, 0) != part(b, .ground, 0)
            || part(a, .rocks, 0) != part(b, .rocks, 0) {
            found.problems.append("\(tag): a level-only mesh changed")
        }
        for other in 0..<count where other != k {
            if part(a, .source, other) != part(b, .source, other)
                || part(a, .shells, other) != part(b, .shells, other) {
                found.problems.append("\(tag): source \(other) changed")
            }
        }
    }

    @Test func oneStepChangesOneSourceKey() throws {
        #expect(Self.witnessCompile.errors.isEmpty, "\(Self.witnessCompile.errors.prefix(3))")
        var states: Int = 0
        for walk in Self.witnesses { states += walk.count }
        #expect(states == 515 && Self.witnesses.count == 100, "515 witness states: \(states)")
        let all: [Entry] = try Self.entries()
        for (index, walk) in Self.witnesses.enumerated() where index < all.count {
            #expect(walk.count == all[index].moves.count + 1 && walk.last == all[index].target,
                    "\(all[index].level.id): the witness reaches its target through `applied`")
        }
        let found: StepSummary = Self.stepSummary
        #expect(found.problems.isEmpty, "\(found.problems.count): \(found.problems.prefix(3))")
        #expect(found.total == 415 && found.moves == 285 && found.turns == 130, "steps \(found)")
        #expect(found.sourceOwn == 415, "the stepped source's part changes every step: \(found.sourceOwn)")
        #expect(found.shellsBoth == 377 && found.shellsFlip == 17 && found.shellsNone == 21,
                "shells \(found.shellsBoth) / \(found.shellsFlip) / \(found.shellsNone)")
        #expect(found.nodes == 273 && found.marks == 211, "nodes \(found.nodes), marks records \(found.marks)")
    }

    @Test func fixturesAreR03G1801s() throws {
        let small: Level = try Fixtures.fxSmall()
        let coherence: Level = try Fixtures.cxCoherence()
        let cube: Level = try Fixtures.cube()
        #expect(small.fingerprint == Fixtures.fxSmallFingerprint)
        #expect(coherence.fingerprint == Fixtures.cxCoherenceFingerprint)
        #expect(cube.fingerprint == Fixtures.cubeFingerprint)
        let walked: [WeaveState] = Self.walk(small, from: small.startState, Fixtures.fxSmallWitness)
        #expect(walked.count == 5 && walked.last == Fixtures.fxSmallSolution, "fx-small's witness reaches its solution")
        // The model's counts on rows 0 … 3, records digests and judgements (spec §Model predictions).
        struct Case {
            let level: Level
            let state: WeaveState
            let counts: [Int]
            let digest: String
            let judgement: String
        }
        let cases: [Case] = [
            Case(level: small, state: small.startState,
                 counts: [2_619, 3_764, 1_853, 2_408, 1_495, 1_772, 1_019, 976],
                 digest: "6daba1f461e3b51a40b49651d091bd5fe57ade971550002eaa2f7c2bad0ea773",
                 judgement: "unwoven:0,1,2:"),
            Case(level: small, state: Fixtures.fxSmallSolution,
                 counts: [3_399, 5_308, 2_369, 3_448, 1_795, 2_404, 1_151, 1_296],
                 digest: "55b48fee811e7e798aa011ef44f698e4e112df3718c7e187a45022df6a8f9b40", judgement: "woven"),
            Case(level: coherence, state: coherence.startState,
                 counts: [1_917, 2_948, 1_255, 1_772, 993, 1_300, 585, 620],
                 digest: "70c67b0296251dd9b39053966278d2824b460fdfbb6bc01c01f7a3ce8e3d22d1", judgement: "unwoven:0:"),
            Case(level: cube, state: cube.startState,
                 counts: [10_792, 16_684, 6_600, 9_436, 5_896, 8_204, 3_040, 3_580],
                 digest: "dc58463d1742a4c7a79537981c5e004dcba2ecb7025e0f5bfaab3c11a505284e", judgement: "impossible"),
        ]
        for item in cases {
            var counts: [Int] = []
            for tier in 0...3 {
                let snapshot: Snapshot = try Compiler.compile(item.level, state: item.state, tier: tier)
                var triangles: Int = 0
                for part in snapshot.parts { triangles += part.mesh.triangleCount }
                counts += [snapshot.vertexCount, triangles]
                #expect(snapshot.recordsDigest == item.digest, "\(item.level.id) \(item.state.line) records digest")
                #expect(snapshot.judgement == item.judgement)
            }
            #expect(counts == item.counts, "\(item.level.id) \(item.state.line): \(counts)")
        }
        // fx-small's solution and start records texts, line for line (spec §Model predictions).
        let solution: [String] = [
            "ground 0 3,3,2", "rocks 0 0,1,1", "marks 0 2,2,0l;0,1,0l;1,1,1l|2,1,1q", "source 0 0,0,1p4l",
            "source 1 2,2,0p0", "shells 0 k4:8f7,20f2", "shells 1 k4:12f6,24f1",
            "nodes 0 1,0,0;0,1,0;2,2,0;2,0,1;1,1,1;0,2,1",
            "field -8,16,-8,16,-8,-8,-8,-8,16,-8,-8,16,-8,16,-8,16,-8,-8", "judgement woven",
        ]
        let solved: Snapshot = try Compiler.compile(small, state: Fixtures.fxSmallSolution, tier: 0)
        #expect(solved.recordsText == solution.joined(separator: "\n") + "\n", "\(solved.recordsText)")
        let start: [String] = [
            "ground 0 3,3,2", "rocks 0 0,1,1", "marks 0 2,2,0d;0,1,0d;1,1,1d|2,1,1q", "source 0 0,0,1p4l",
            "source 1 2,0,0p10", "shells 0 k4:8f7,20f2", "shells 1 k4:2f8,14f4",
            "field -12,12,0,12,-12,0,0,0,0,0,-12,12,0,12,-12,0,0,0", "judgement unwoven:0,1,2:",
        ]
        let opened: Snapshot = try Compiler.compile(small, state: small.startState, tier: 0)
        #expect(opened.recordsText == start.joined(separator: "\n") + "\n", "\(opened.recordsText)")
    }

    @Test func counterexamplesAreCaught() throws {
        let all: [Entry] = try Self.entries()
        // 1. Shells only at whole radii: ww-082's witness state, source 0 (λ 6, k 2, phase 7) draws `k2:5f8` (8 facets,
        // 240 / 128), no node, `unwoven:0,1:`; 55 fractional readings (40 at λ 4, 15 at λ 6).
        let ww082: Level = all[81].level
        guard let state1 = Self.witnessState(81, "1,1,1p7;3,1,2p0;0,3,0p2") else {
            Issue.record("ww-082's witness state is missing")
            return
        }
        let cx1: Snapshot = try Compiler.compile(ww082, state: state1, tier: 0)
        let shells: WavefrontScenePart? = Self.part(cx1, .shells, 0)
        #expect(shells?.records == "k2:5f8" && shells?.mesh.positions.count == 240 && shells?.mesh.triangleCount == 128)
        #expect(Self.part(cx1, .nodes, 0) == nil && cx1.nodes.isEmpty && cx1.judgement == "unwoven:0,1:")
        let fractional: (all: Int, l4: Int, l6: Int) = Self.fractionalReadings(all)
        #expect(fractional.all == 55 && fractional.l4 == 40 && fractional.l6 == 15, "\(fractional)")
        // 2. Shells clipped between cell centres: ww-001's target draws `k1:2f6` (6 facets, the centre box 0); 190 of
        // the 200 scenes would lose 1,796 facets; 60 flat levels.
        let ww001: Level = all[0].level
        let target: Snapshot = try Compiler.compile(ww001, state: all[0].target, tier: 0)
        #expect(Self.part(target, .shells, 0)?.records == "k1:2f6")
        let centres: Crest = Self.crest(ww001.latticeSize, all[0].target.positions[0], phase: all[0].target.phases[0],
                                        k: ww001.waveNumber, walls: false)
        #expect(centres.radii.isEmpty, "the centre box keeps no facet: \(centres.text)")
        let lost: (scenes: Int, facets: Int, flat: Int) = Self.centreBoxLoss(all)
        #expect(lost.scenes == 190 && lost.facets == 1_796 && lost.flat == 60, "\(lost)")
        // 3. A node by equal arrivals: ww-044's witness state, cell (3, 0, 0) arrivals 11 and 11, intensity 14, no
        // bead; 603 equal non-zero readings, 66 troughs, the first at ww-082, cell (2, 3, 0), intensity −24.
        guard let state3 = Self.witnessState(43, "3,1,0p10;1,0,0p9") else {
            Issue.record("ww-044's witness state is missing")
            return
        }
        let ww044: Level = all[43].level
        let cell: GridPoint = GridPoint(x: 3, y: 0, z: 0)
        let reading: WeaveCellReadout = Field.cell(ww044, state3, at: cell)
        #expect(reading.arrivals == [11, 11] && reading.intensity == 14 && !reading.isNode)
        let cx3: Snapshot = try Compiler.compile(ww044, state: state3, tier: 0)
        #expect(!cx3.nodes.contains(cell) && cx3.judgement == "unwoven:0,1:")
        let beads: String = ";" + (Self.part(cx3, .nodes, 0)?.records ?? "") + ";"
        #expect(!beads.contains(";3,0,0;"), "no bead at (3, 0, 0)")
        let equal: (readings: Int, troughs: Int, first: String) = Self.equalArrivals(all)
        #expect(equal.readings == 603 && equal.troughs == 66, "\(equal)")
        #expect(equal.first == "ww-082 1,1,1p10;3,3,2p0;0,3,0p2 2,3,0 -24", "first trough \(equal.first)")
    }

    /// Counterexample 1: the source readings over the witness states whose crest radii are fractional (φ not a
    /// multiple of k), in all and at λ 4 and 6.
    static func fractionalReadings(_ all: [Entry]) -> (all: Int, l4: Int, l6: Int) {
        var total: Int = 0
        var l4: Int = 0
        var l6: Int = 0
        for (index, states) in witnesses.enumerated() where index < all.count {
            let level: Level = all[index].level
            for state in states {
                for phase in state.phases where phase % level.waveNumber != 0 {
                    total += 1
                    if level.wavelength == 4 { l4 += 1 }
                    if level.wavelength == 6 { l6 += 1 }
                }
            }
        }
        return (total, l4, l6)
    }

    /// Counterexample 2: the start and target scenes that would lose facets if the shells were clipped to the cell
    /// centres, the facets lost and the flat levels.
    static func centreBoxLoss(_ all: [Entry]) -> (scenes: Int, facets: Int, flat: Int) {
        var scenes: Int = 0
        var facets: Int = 0
        var flat: Int = 0
        for entry in all {
            let level: Level = entry.level
            if level.latticeSize.z == 1 { flat += 1 }
            for state in [level.startState, entry.target] {
                var walls: Int = 0
                var centres: Int = 0
                for k in 0..<state.positions.count {
                    let a: Crest = crest(level.latticeSize, state.positions[k], phase: state.phases[k],
                                         k: level.waveNumber)
                    let b: Crest = crest(level.latticeSize, state.positions[k], phase: state.phases[k],
                                         k: level.waveNumber, walls: false)
                    for n in a.facetCounts { walls += n }
                    for n in b.facetCounts { centres += n }
                }
                if centres < walls {
                    scenes += 1
                    facets += walls - centres
                }
            }
        }
        return (scenes, facets, flat)
    }

    /// Counterexample 3: the cell readings over the witness states (two or more sources) with equal non-zero
    /// arrivals, the troughs (every arrival 6) and the first trough "<id> <state> <cell> <intensity>".
    static func equalArrivals(_ all: [Entry]) -> (readings: Int, troughs: Int, first: String) {
        var readings: Int = 0
        var troughs: Int = 0
        var first: String = ""
        for (index, states) in witnesses.enumerated() where index < all.count {
            let level: Level = all[index].level
            for state in states where state.positions.count >= 2 {
                for cell in Field.readout(level, state).cells {
                    guard let a = cell.arrivals.first, a != 0 else { continue }
                    var equal: Bool = true
                    for b in cell.arrivals where b != a { equal = false }
                    if !equal { continue }
                    readings += 1
                    if a == 6 {
                        troughs += 1
                        if first.isEmpty { first = "\(level.id) \(state.line) \(text(cell.cell)) \(cell.intensity)" }
                    }
                }
            }
        }
        return (readings, troughs, first)
    }

    // MARK: T-R03G1804-015 — bounded geometry on every tier (US2)

    @Test func everySceneFitsItsTier() throws {
        #expect(WavefrontSceneDetail.table.count == 4)
        for (index, row) in Self.detailRows.enumerated() where index < WavefrontSceneDetail.table.count {
            let detail: WavefrontSceneDetail = WavefrontSceneDetail.table[index]
            let actual: [Int] = [detail.tier, detail.bevelSegments, detail.sphereSegments, detail.tubeSides,
                                 detail.oscillatorSamples, detail.ringSegments]
            #expect(actual == row, "detail row \(index) (research D6)")
        }
        var budgets: [FamilyBudget] = []
        for tier in 0...3 { budgets.append(try FamilyBudget.round3(.waveMathematics, tier: tier)) }
        let rows: [WavefrontSweepRow] = Self.sweep
        #expect(rows.count == 800)
        var over: [String] = []
        var steps: Int = 0
        for row in rows where row.failure == nil {
            let budget: FamilyBudget = budgets[row.tier]
            var sum: Int = 0
            for v in row.vertices { sum += v }
            if row.detailRow != row.tier { steps += 1 }
            if row.vertexCount > budget.maxVertices || row.drawCalls > budget.maxDrawCalls
                || row.kinds.count > budget.maxInstances || row.drawCalls != row.kinds.count || row.kinds.count > 12
                || row.vertexCount != sum {
                over.append("\(row.id) \(row.label) tier \(row.tier): \(row.vertexCount) / \(row.drawCalls)")
            }
        }
        #expect(over.isEmpty, "\(over.prefix(3))")
        #expect(steps == 0, "no curriculum scene steps down")
        // Each row strictly fewer vertices than the row before, with the same parts and records (so the same bodies,
        // oscillators, hands, facets, rings, frames, rocks and beads); ≤ 12 items, so the plan's `cap` and
        // `invalidItem` cannot fire (research D13).
        var group: Int = 0
        while group + 3 < rows.count {
            for tier in 1...3 {
                let finer: WavefrontSweepRow = rows[group + tier - 1]
                let coarser: WavefrontSweepRow = rows[group + tier]
                #expect(coarser.vertexCount < finer.vertexCount, "\(coarser.id) \(coarser.label) tier \(tier)")
                #expect(coarser.kinds == finer.kinds && coarser.indices == finer.indices
                        && coarser.records == finer.records, "\(coarser.id) \(coarser.label) tier \(tier) parts")
            }
            group += 4
        }
    }

    @Test func overBudgetStepsDown() throws {
        let entry: Entry = try Self.entries()[83]
        #expect(entry.level.id == "ww-084")
        let full: Snapshot = try Compiler.compile(entry.level, state: entry.target, tier: 0)
        #expect(full.detailTier == 0 && full.vertexCount == 5_687)
        let standard: FamilyBudget = try FamilyBudget.round3(.waveMathematics, tier: 0)
        let tight: FamilyBudget = try FamilyBudget(family: .waveMathematics, tier: 0,
                                                   maxInstances: standard.maxInstances,
                                                   maxDrawCalls: standard.maxDrawCalls, maxVertices: 3_500)
        let stepped: Snapshot = try Compiler.compile(entry.level, state: entry.target, tier: 0, budget: tight)
        #expect(stepped.tier == 0 && stepped.detailTier == 2,
                "3,500 vertices step down to row 2: \(stepped.detailTier)")
        #expect(stepped.vertexCount == 3_247 && stepped.vertexCount <= tight.maxVertices)
        #expect(Self.partKeys(stepped) == Self.partKeys(full), "no part is dropped")
        var same: Bool = true
        for (position, part) in stepped.parts.enumerated() where part.records != full.parts[position].records {
            same = false
        }
        #expect(same && stepped.sources == full.sources && stepped.shells == full.shells
                && stepped.judgement == full.judgement && stepped.recordsDigest == full.recordsDigest, "equal records")
        #expect(stepped.digest != full.digest, "the detail row is part of the digest")
        let row2: Snapshot = try Compiler.compile(entry.level, state: entry.target, tier: 2)
        #expect(stepped.parts == row2.parts, "detail row 2 gives tier 2's meshes")
    }

    @Test func tooSmallBudgetIsRefused() throws {
        let entry: Entry = try Self.entries()[83]
        let standard: FamilyBudget = try FamilyBudget.round3(.waveMathematics, tier: 0)
        let tiny: FamilyBudget = try FamilyBudget(family: .waveMathematics, tier: 0,
                                                  maxInstances: standard.maxInstances,
                                                  maxDrawCalls: standard.maxDrawCalls, maxVertices: 2_000)
        let refusal: SceneError? = Self.budgetRefusal(entry.level, entry.target, budget: tiny)
        #expect(refusal == .budget(tier: 0, vertices: 2_085), "\(String(describing: refusal))")
        #expect(refusal?.reasonCode == Self.reasonCode)
    }

    @Test func rulesBoundFitsEveryTier() throws {
        let vertices: [Int] = [18_532, 12_436, 10_724, 6_604]
        let triangles: [Int] = [27_532, 16_780, 13_644, 6_796]
        let largestParts: [Int] = [6_080, 3_392, 3_392, 1_472]
        let order: [String] = ["ground 0", "rocks 0", "marks 0", "source 0", "source 1", "source 2", "source 3",
                               "shells 0", "shells 1", "shells 2", "shells 3", "nodes 0"]
        for row in 0...3 {
            let parts: [WavefrontScenePart] = try Compiler.rulesBoundParts(row: row)
            #expect(parts.count == 12, "row \(row): 12 parts")
            var keys: [String] = []
            var v: Int = 0
            var t: Int = 0
            var largest: Int = 0
            var open: [String] = []
            for part in parts {
                keys.append("\(part.kind.rawValue) \(part.index)")
                v += part.mesh.positions.count
                t += part.mesh.triangleCount
                largest = max(largest, part.mesh.positions.count)
                if let problem = Self.closureProblem(part.mesh) {
                    open.append("\(part.kind) \(part.index): \(problem)")
                }
                #expect(part.records == "bound" && part.role == Self.role(part.kind))
            }
            #expect(keys == order, "row \(row) parts \(keys)")
            #expect(v == vertices[row] && t == triangles[row], "rules bound row \(row): \(v) / \(t)")
            #expect(largest == largestParts[row], "largest part row \(row): \(largest)")
            #expect(largest < MeshBudget.default.maxVertices && MeshBudget.default.maxVertices == 262_144,
                    "Mesh.merged's .budget cannot fire")
            #expect(open.isEmpty, "row \(row): \(open.prefix(3))")
            if row == 0 && parts.count == 12 {
                // The memory counts of research D12 (T-R03G1804-021): the rules bound 18,532 / 27,532 (above); the
                // level-only parts ≤ 7,304 / 11,212; the largest source part 1,035 / 1,656; the largest shells part
                // 612 / 312. The 1,516,432-byte snapshot, the 6,782,976-byte cache and the 775,152 GPU bytes follow by
                // arithmetic.
                var levelV: Int = 0
                var levelT: Int = 0
                for part in parts.prefix(3) {
                    levelV += part.mesh.positions.count
                    levelT += part.mesh.triangleCount
                }
                #expect(levelV == 7_304 && levelT == 11_212, "level-only parts \(levelV) / \(levelT)")
                #expect(parts[3].mesh.positions.count == 1_035 && parts[3].mesh.triangleCount == 1_656)
                #expect(parts[7].mesh.positions.count == 612 && parts[7].mesh.triangleCount == 312)
                #expect(64 * vertices[0] + 12 * triangles[0] == 1_516_432 && 24 * vertices[0] + 12 * triangles[0]
                        == 775_152 && 128 * (32 * 1_035 + 12 * 1_656) == 6_782_976, "research D12's bytes")
            }
        }
        #expect(vertices[0] < Self.budgets[3][2], "row 0 of the rules bound fits tier 3: no legal scene steps down")
        // Rocks, shells and nodes are built only when non-empty (no empty merge): the sweep's part keys equal the
        // ones written again here, and no part is empty.
        let keys: [String] = Self.sweepLines { (found: WavefrontSceneInspection) -> [String] in found.keys }
        #expect(keys.isEmpty)
        var largestCurriculum: [Int] = [0, 0, 0, 0]
        for row in Self.sweep where row.tier >= 0 && row.tier <= 3 {
            for v in row.vertices { largestCurriculum[row.tier] = max(largestCurriculum[row.tier], v) }
        }
        #expect(largestCurriculum == [1_140, 636, 636, 306], "largest curriculum part per row \(largestCurriculum)")
    }

    @Test func budgetsExistForEveryTier() throws {
        for tier in 0...3 {
            let budget: FamilyBudget = try FamilyBudget.round3(.waveMathematics, tier: tier)
            #expect([budget.maxInstances, budget.maxDrawCalls, budget.maxVertices] == Self.budgets[tier],
                    "tier \(tier) budget")
        }
        var unknown: Bool = false
        do throws(BatchPlanError) {
            _ = try FamilyBudget.round3(.waveMathematics, tier: 4)
        } catch {
            unknown = true
        }
        #expect(unknown, "no budget beyond tier 3")
        let entry: Entry = try Self.entries()[0]
        #expect(Self.refusal(entry.level, entry.target, tier: 4) == .tier(4), "tier is checked before a budget")
    }

    // MARK: T-R03G1804-017 — well-formed meshes (US3)

    @Test func everyPartIsClosed() {
        let rows: [WavefrontSweepRow] = Self.sweep
        #expect(rows.count == 800)
        var open: [String] = []
        var parts: Int = 0
        for row in rows {
            parts += row.closure.count
            for (position, problem) in row.closure.enumerated() {
                if let problem {
                    open.append("\(row.id) \(row.label) tier \(row.tier) part \(position): \(problem)")
                }
                if (3 * row.triangles[position]) % 2 != 0 { open.append("\(row.id) part \(position): odd 3 T") }
            }
        }
        #expect(open.isEmpty, "\(open.count) open meshes: \(open.prefix(5))")
        #expect(parts >= 800 * 3)
    }

    @Test func edgeLevelsAreClosed() throws {
        let small: Level = try Fixtures.fxSmall()
        let coherence: Level = try Fixtures.cxCoherence()
        let cube: Level = try Fixtures.cube()
        let twin: Level = try Fixtures.cubeTwin()
        let tiny: Level = try Fixtures.smallestFacet()
        let all: [Entry] = try Self.entries()
        var jobs: [(level: Level, state: WeaveState, tier: Int)] = []
        var states: [(Level, WeaveState)] = []
        for state in Self.walk(small, from: small.startState, Fixtures.fxSmallWitness) { states.append((small, state)) }
        states.append((coherence, coherence.startState))
        states.append((cube, cube.startState))
        states.append((twin, twin.startState))
        if let fractional = Self.witnessState(81, "1,1,1p7;3,1,2p0;0,3,0p2") {
            states.append((all[81].level, fractional))
        }
        states.append((tiny, tiny.startState))
        #expect(states.count == 10,
                "fx-small's 5 witness states, cx-coherence, the cube and its twin, cx1, the smallest")
        for (level, state) in states {
            for tier in 0...3 { jobs.append((level, state, tier)) }
        }
        let box: LineBox = LineBox()
        let work: [(level: Level, state: WeaveState, tier: Int)] = jobs
        DispatchQueue.concurrentPerform(iterations: work.count) { (index: Int) in
            let job: (level: Level, state: WeaveState, tier: Int) = work[index]
            let row: WavefrontSweepRow = Self.row(job.level, state: job.state, label: job.state.line, entryIndex: -1,
                                                  tier: job.tier, shapes: true)
            let tag: String = "\(job.level.id) \(job.state.line) \(job.tier)"
            if let failure = row.failure { box.add("\(tag): \(failure)") }
            if row.detailRow != job.tier { box.add("\(tag): detail row \(row.detailRow)") }
            for (position, problem) in row.closure.enumerated() {
                if let problem { box.add("\(tag) part \(position): \(problem)") }
            }
            for line in row.inspection.all { box.add(line) }
        }
        let lines: [String] = box.all()
        #expect(work.count == 40, "10 states on 4 tiers: \(work.count)")
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(3))")
        // The cube: every object maximum, judgement `impossible`; source 0 at phase 0 sits on its own crest (no
        // shells part); the smallest kept facet (area 0.024056) is drawn and closed.
        let impossible: Snapshot = try Compiler.compile(cube, state: cube.startState, tier: 0)
        #expect(impossible.judgement == "impossible" && impossible.parts.count == 10)
        #expect(cube.startState.phases[0] == 0 && Self.part(impossible, .shells, 0) == nil)
        let smallest: Crest = Self.crest(tiny.latticeSize, tiny.startState.positions[0], phase: 11, k: 6, ordered: true)
        var area: Double = Double.infinity
        for ring in smallest.facets { for facet in ring { area = min(area, Self.areaAndEdge(facet, k: 6).area) } }
        #expect(abs(area - 0.024056) <= 5e-7, "the smallest kept facet: \(area)")
        let drawn: Snapshot = try Compiler.compile(tiny, state: tiny.startState, tier: 0)
        #expect(Self.part(drawn, .shells, 0)?.records.hasPrefix("k6:1f8") == true)
    }

    // MARK: T-R03G1804-019 — the same scene everywhere, separate from the truth (US4)

    @Test func digestsArePinned() throws {
        let all: [Entry] = try WavefrontWeaverCurriculum.load().entries
        var seen: Set<String> = []
        for index in Self.pinnedIndices {
            let entry: Entry = all[index]
            let id: String = entry.level.id
            #expect(id == String(format: "ww-%03d", index + 1))
            let snapshot: Snapshot = try Compiler.compile(entry.level, state: entry.target, tier: 0)
            let again: Snapshot = try Compiler.compile(entry.level, state: entry.target, tier: 0)
            let digest: String = snapshot.digest
            print("PROBE scene-digest \(id) \(digest)")
            Self.checkDigest(id, digest)
            #expect(snapshot == again && digest == again.digest, "\(id): compiling twice gives an equal snapshot")
            #expect(digest == Self.sceneDigest(of: snapshot), "\(id): research D3's definition")
            seen.insert(digest)
        }
        #expect(seen.count == Self.pinnedIndices.count, "distinct digests")
        let entry: Entry = all[0]
        let target: Snapshot = try Compiler.compile(entry.level, state: entry.target, tier: 0)
        let coarse: Snapshot = try Compiler.compile(entry.level, state: entry.target, tier: 3)
        let start: Snapshot = try Compiler.compile(entry.level, state: entry.level.startState, tier: 0)
        #expect(target.digest != coarse.digest && target.digest != start.digest, "the digest names tier and state")
    }

    /// The RECORD rule's non-failing helper (PhotonOrchardSceneTests.swift:2210): checks the form of `digest` and
    /// compares it with its pin only when the pin is not "RECORD".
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

    @Test func replayGivesOneDigestPerState() throws {
        // The 29-state subset at tier 3 (spec §Replay strategy): the five still levels' witnesses (2, 4, 4, 6, 8
        // states) and fx-small's 4-step witness (5), each compiled twice and compared whole. The other 491 states are
        // bounded by research D14's arithmetic (see the file header).
        let all: [Entry] = try Self.entries()
        var cases: [(level: Level, states: [WeaveState], target: WeaveState)] = []
        for index in Self.pinnedIndices where index < all.count {
            cases.append((all[index].level, Self.walk(all[index].level, from: all[index].level.startState,
                                                      all[index].moves), all[index].target))
        }
        let small: Level = try Fixtures.fxSmall()
        cases.append((small, Self.walk(small, from: small.startState, Fixtures.fxSmallWitness),
                      Fixtures.fxSmallSolution))
        let box: LineBox = LineBox()
        let counted: LineBox = LineBox()
        let work: [(level: Level, states: [WeaveState], target: WeaveState)] = cases
        DispatchQueue.concurrentPerform(iterations: work.count) { (index: Int) in
            let item: (level: Level, states: [WeaveState], target: WeaveState) = work[index]
            if item.states.last != item.target { box.add("\(item.level.id): the moves do not reach the target") }
            var digests: [String] = []
            for state in item.states {
                let first: (snapshot: Snapshot?, failure: String?) = Self.compileOutcome(item.level, state, tier: 3)
                let second: (snapshot: Snapshot?, failure: String?) = Self.compileOutcome(item.level, state, tier: 3)
                guard let a = first.snapshot, let b = second.snapshot else {
                    box.add("\(item.level.id) \(state.line): \(first.failure ?? second.failure ?? "")")
                    continue
                }
                if a != b { box.add("\(item.level.id) \(state.line): the second compile differs") }
                digests.append(a.digest)
            }
            if digests.count != item.states.count { box.add("\(item.level.id): not one digest per state") }
            if Set(digests).count != digests.count { box.add("\(item.level.id): two states share a digest") }
            for digest in digests where digest.count != 64 { box.add("\(item.level.id): digest \(digest)") }
            counted.add("\(item.level.id) \(digests.count)")
        }
        let lines: [String] = box.all()
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(3))")
        var states: [String: Int] = [:]
        for line in counted.all() {
            let fields: [Substring] = line.split(separator: " ")
            if fields.count == 2 { states[String(fields[0])] = Int(fields[1]) ?? 0 }
        }
        #expect(states == ["ww-001": 2, "ww-021": 4, "ww-041": 4, "ww-061": 6, "ww-081": 8, "r03-g18-fx-small": 5],
                "the 29-state subset: \(states)")
    }

    /// The distinct (source, cell, phase) keys of `states`.
    static func sourceKeys(_ states: [WeaveState]) -> Int {
        var keys: Set<String> = []
        for state in states {
            for k in 0..<min(state.positions.count, state.phases.count) {
                keys.insert("\(k) \(text(state.positions[k])) \(state.phases[k])")
            }
        }
        return keys.count
    }

    @Test func cacheEqualsCompileAndCountsPartBuilds() throws {
        // The (source, cell, phase) keys of research D7 counted from the field: 584 per row over all 100 witnesses,
        // ww-099 the most with 12; each level's count the model's.
        let all: [Entry] = try Self.entries()
        var keysTotal: Int = 0
        var most: (Int, String) = (0, "")
        var perLevel: [Int] = []
        for (index, witness) in Self.witnesses.enumerated() where index < all.count {
            let keys: Int = Self.sourceKeys(witness)
            perLevel.append(keys)
            keysTotal += keys
            if keys > most.0 { most = (keys, all[index].level.id) }
        }
        #expect(keysTotal == 584 && most.0 == 12 && most.1 == "ww-099", "\(keysTotal) keys, most \(most)")
        #expect(perLevel == Self.modelCacheKeys, "keys per level")
        // One cache per level over the four rows: equal to compile at every state; levelBuilds +1 per row; part
        // builds the distinct (row, kind, source, cell, phase) keys used (still levels 2, 4, 4, 6, 10 source keys;
        // the cube's start and its one-step states).
        var cases: [(level: Level, states: [WeaveState], keys: Int)] = []
        let stillKeys: [Int] = [2, 4, 4, 6, 10]
        for (position, index) in Self.pinnedIndices.enumerated() where index < Self.witnesses.count {
            cases.append((all[index].level, Self.witnesses[index], stillKeys[position]))
        }
        let cube: Level = try Fixtures.cube()
        var cubeStates: [WeaveState] = [cube.startState]
        for move in Field.moves(cube, cube.startState) {
            if let next = Field.applied(cube, cube.startState, move) { cubeStates.append(next) }
        }
        cases.append((cube, cubeStates, Self.sourceKeys(cubeStates)))
        let box: LineBox = LineBox()
        let work: [(level: Level, states: [WeaveState], keys: Int)] = cases
        DispatchQueue.concurrentPerform(iterations: work.count) { (index: Int) in
            let item: (level: Level, states: [WeaveState], keys: Int) = work[index]
            if Self.sourceKeys(item.states) != item.keys {
                box.add("\(item.level.id): \(Self.sourceKeys(item.states)) keys, expected \(item.keys)")
            }
            let cache: WavefrontSceneCache = WavefrontSceneCache(level: item.level)
            var used: Set<String> = []
            for row in 0...3 {
                for state in item.states {
                    do throws(SceneError) {
                        let cached: Snapshot = try cache.snapshot(state: state, tier: row)
                        let compiled: Snapshot = try Compiler.compile(item.level, state: state, tier: row)
                        if cached != compiled { box.add("\(item.level.id) \(state.line) row \(row): cache != compile") }
                        for part in compiled.parts where part.kind == .source || part.kind == .shells {
                            let k: Int = part.index
                            used.insert("\(row) \(part.kind.rawValue) \(k) \(Self.text(state.positions[k])) "
                                + "\(state.phases[k])")
                        }
                    } catch {
                        box.add("\(item.level.id) \(state.line) row \(row): \(error)")
                    }
                }
                if cache.levelBuilds != row + 1 {
                    box.add("\(item.level.id) row \(row): levelBuilds \(cache.levelBuilds)")
                }
                if cache.partBuilds != used.count {
                    box.add("\(item.level.id) row \(row): partBuilds \(cache.partBuilds), expected \(used.count)")
                }
            }
        }
        let lines: [String] = box.all()
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(3))")
        #expect(cases.count == 6)
    }

    @Test func sceneCacheEvictsOldestPastItsCap() throws {
        // Oldest first: fx-small's start holds four part keys (two sources, two shells parts), filling a cache of 4;
        // a turn of source 1 adds two keys and drops the two least recently used (source 1's and shells 1's old
        // keys), which the start then rebuilds.
        let small: Level = try Fixtures.fxSmall()
        guard let turn = DialTurn(control: 1, direction: 1),
              let turned = Field.applied(small, small.startState, .turn(turn)) else {
            Issue.record("the turn was refused")
            return
        }
        let capped: WavefrontSceneCache = WavefrontSceneCache(level: small, partCap: 4)
        let roomy: WavefrontSceneCache = WavefrontSceneCache(level: small)
        var cappedBuilds: [Int] = []
        var roomyBuilds: [Int] = []
        for state in [small.startState, turned, small.startState] {
            let a: Snapshot = try capped.snapshot(state: state, tier: 0)
            let b: Snapshot = try roomy.snapshot(state: state, tier: 0)
            let compiled: Snapshot = try Compiler.compile(small, state: state, tier: 0)
            #expect(a == compiled && b == compiled, "\(state.line): the cache equals compile")
            #expect(Self.part(compiled, .shells, 1) != nil, "\(state.line): source 1 draws shells")
            cappedBuilds.append(capped.partBuilds)
            roomyBuilds.append(roomy.partBuilds)
        }
        #expect(cappedBuilds == [4, 6, 8], "the oldest keys were dropped and are rebuilt: \(cappedBuilds)")
        #expect(roomyBuilds == [4, 6, 6], "the default cap keeps every key: \(roomyBuilds)")
        // The cube (4 source and 3 shells keys per snapshot) through a cap of 4: every key rebuilt, still equal to
        // compile.
        let cube: Level = try Fixtures.cube()
        let small4: WavefrontSceneCache = WavefrontSceneCache(level: cube, partCap: 4)
        let first: Snapshot = try small4.snapshot(state: cube.startState, tier: 0)
        #expect(small4.partBuilds == 7)
        let second: Snapshot = try small4.snapshot(state: cube.startState, tier: 0)
        #expect(small4.partBuilds == 14, "at most 4 part meshes held: \(small4.partBuilds)")
        let compiled: Snapshot = try Compiler.compile(cube, state: cube.startState, tier: 0)
        #expect(first == compiled && second == compiled, "the cache still equals compile")
        // research D13 last row: a witness replay holds ≤ 12 keys per row × 2 parts × 4 rows = 96 < 128 entries.
        var most: Int = 0
        for witness in Self.witnesses { most = max(most, Self.sourceKeys(witness)) }
        #expect(most == 12 && most * 2 * 4 == 96 && 96 < 128, "\(most) keys")
    }

    @Test func compilingLeavesThePlayStateUnchanged() throws {
        let all: [Entry] = try Self.entries()
        for index in Self.pinnedIndices where index < all.count {
            let entry: Entry = all[index]
            let play: WavefrontWeaverPlay = WavefrontWeaverPlay(level: entry.level)
            let before: WavefrontWeaverPlay = play
            let fingerprint: String = play.fingerprint
            for tier in 0...3 { _ = try Compiler.compile(play.level, state: entry.target, tier: tier) }
            let cache: WavefrontSceneCache = WavefrontSceneCache(level: play.level)
            _ = try cache.snapshot(state: play.state, tier: 0)
            _ = try cache.snapshot(state: entry.target, tier: 0)
            _ = Self.refusal(play.level, play.state, tier: 4)
            #expect(play == before && play.fingerprint == fingerprint, "\(entry.level.id): the play is unchanged")
            #expect(play.level == entry.level)
        }
    }

    @Test func impossibleLevelDigestsApart() throws {
        let impossible: Level = try Fixtures.cube()
        let twin: Level = try Fixtures.cubeTwin()
        #expect(impossible.certifiedImpossible && !twin.certifiedImpossible)
        let a: Snapshot = try Compiler.compile(impossible, state: impossible.startState, tier: 0)
        let b: Snapshot = try Compiler.compile(twin, state: twin.startState, tier: 0)
        #expect(a.parts == b.parts, "the lattice is physical: equal kinds, indices, meshes and part records")
        #expect(a.sources == b.sources && a.shells == b.shells && a.nodes == b.nodes && a.intensities == b.intensities)
        #expect(a.judgement == "impossible" && b.judgement == "unwoven:0,1,2,3,4,5,6,7:",
                "\(a.judgement) / \(b.judgement)")
        #expect(a.digest != b.digest && a.recordsDigest != b.recordsDigest, "the digests differ")
    }

    @Test func refusals() throws {
        // fx-small: source 0 at (0, 0, 1) phase 4, locked; source 1 at (2, 0, 0) phase 10; rock (0, 1, 1).
        // cx-coherence: both sources anchored.
        let small: Level = try Fixtures.fxSmall()
        let coherence: Level = try Fixtures.cxCoherence()
        struct Case {
            let label: String
            let level: Level
            let state: WeaveState
            let tier: Int
            let expected: WavefrontWeaverSceneError
        }
        let start: WeaveState = small.startState
        let other: GridPoint = GridPoint(x: 1, y: 0, z: 0)
        let short: WeaveState = WeaveState(positions: [start.positions[0]], phases: [4])
        let cases: [Case] = [
            Case(label: "tier -1", level: small, state: start, tier: -1, expected: .tier(-1)),
            Case(label: "tier 4", level: small, state: start, tier: 4, expected: .tier(4)),
            Case(label: "tier before the state", level: small, state: short, tier: 4, expected: .tier(4)),
            Case(label: "a short positions list", level: small, state: short, tier: 0,
                 expected: .state(reason: "lists count")),
            Case(label: "a short phases list", level: small,
                 state: WeaveState(positions: start.positions, phases: [4]), tier: 0,
                 expected: .state(reason: "lists count")),
            Case(label: "a cell outside the lattice", level: small,
                 state: Self.changed(start, source: 1, cell: GridPoint(x: 3, y: 0, z: 0), phase: 10), tier: 0,
                 expected: .state(reason: "cell 1")),
            Case(label: "a cell on a rock", level: small,
                 state: Self.changed(start, source: 1, cell: GridPoint(x: 0, y: 1, z: 1), phase: 10), tier: 0,
                 expected: .state(reason: "cell 1")),
            Case(label: "two sources on one cell", level: small,
                 state: Self.changed(start, source: 1, cell: start.positions[0], phase: 10), tier: 0,
                 expected: .state(reason: "shared 1")),
            Case(label: "a phase 12", level: small, state: Self.changed(start, source: 1, cell: start.positions[1],
                                                                       phase: 12), tier: 0,
                 expected: .state(reason: "phase 1")),
            Case(label: "a moved anchored source", level: coherence,
                 state: Self.changed(coherence.startState, source: 0, cell: other, phase: 11), tier: 0,
                 expected: .state(reason: "anchored 0")),
            Case(label: "a turned locked dial", level: small,
                 state: Self.changed(start, source: 0, cell: start.positions[0], phase: 5), tier: 0,
                 expected: .state(reason: "locked 0")),
            Case(label: "the first failing source", level: small,
                 state: WeaveState(positions: [start.positions[0], GridPoint(x: 0, y: 1, z: 1)], phases: [5, 12]),
                 tier: 0, expected: .state(reason: "locked 0")),
        ]
        for check in cases {
            let refusal: SceneError? = Self.refusal(check.level, check.state, tier: check.tier)
            let cached: SceneError? = Self.cacheRefusal(check.level, check.state, tier: check.tier)
            let validated: SceneError? = Self.validation(check.level, check.state, tier: check.tier)
            #expect(refusal == check.expected, "\(check.label): \(String(describing: refusal))")
            #expect(refusal?.reasonCode == Self.reasonCode, "\(check.label): reason code")
            #expect(cached == refusal && validated == refusal, "\(check.label): the cache and validate refuse alike")
            if check.tier >= 0 && check.tier <= 3 {
                #expect(Puzzle(level: check.level).isBoard(check.state) == (validated == nil), "\(check.label)")
            }
        }
        #expect(cases.count >= 9)
        // `validate` accepts exactly what `isBoard` accepts, with research D5's first reason, on every single-source
        // change of the 100 starts: each source to every lattice cell, to the six cells one step past the lattice
        // from its start cell, and to every phase −1 … 12 at its start cell (the other sources at their start); no
        // mesh is built.
        let all: [Entry] = try Self.entries()
        let box: LineBox = LineBox()
        let tallies: LineBox = LineBox()
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            let level: Level = all[index].level
            let puzzle: Puzzle = Puzzle(level: level)
            let begin: WeaveState = level.startState
            let size: GridPoint = level.latticeSize
            var changes: Int = 0
            var accepted: Int = 0
            for k in 0..<begin.positions.count {
                let at: GridPoint = begin.positions[k]
                var candidates: [WeaveState] = []
                for cell in level.cells {
                    candidates.append(Self.changed(begin, source: k, cell: cell, phase: begin.phases[k]))
                }
                let past: [GridPoint] = [GridPoint(x: -1, y: at.y, z: at.z), GridPoint(x: size.x, y: at.y, z: at.z),
                                         GridPoint(x: at.x, y: -1, z: at.z), GridPoint(x: at.x, y: size.y, z: at.z),
                                         GridPoint(x: at.x, y: at.y, z: -1), GridPoint(x: at.x, y: at.y, z: size.z)]
                for cell in past {
                    candidates.append(Self.changed(begin, source: k, cell: cell, phase: begin.phases[k]))
                }
                for phase in -1...12 { candidates.append(Self.changed(begin, source: k, cell: at, phase: phase)) }
                for candidate in candidates {
                    changes += 1
                    let validated: SceneError? = Self.validation(level, candidate, tier: 3)
                    let board: Bool = puzzle.isBoard(candidate)
                    if board != (validated == nil) { box.add("\(level.id) \(candidate.line): isBoard \(board)") }
                    if board { accepted += 1 }
                    if let reason = Self.expectedReason(level, candidate) {
                        if validated != .state(reason: reason) {
                            let got: String = String(describing: validated)
                            box.add("\(level.id) \(candidate.line): \(got), expected \(reason)")
                        }
                    } else if validated != nil {
                        box.add("\(level.id) \(candidate.line): refused a board")
                    }
                }
            }
            tallies.add("\(changes) \(accepted)")
        }
        let mismatched: [String] = box.all()
        var changes: Int = 0
        var accepted: Int = 0
        for line in tallies.all() {
            let fields: [Substring] = line.split(separator: " ")
            if fields.count == 2 {
                changes += Int(fields[0]) ?? 0
                accepted += Int(fields[1]) ?? 0
            }
        }
        #expect(mismatched.isEmpty, "validate versus isBoard: \(mismatched.count): \(mismatched.prefix(3))")
        #expect(changes == 7_582 && accepted == 2_848 && changes - accepted == 4_734,
                "\(changes) changes, \(accepted) boards (model, research D5)")
        let mesh: SceneError = .mesh(part: "shells 1", reason: "open")
        let budget: SceneError = .budget(tier: 3, vertices: 60_000)
        #expect(mesh.reasonCode == Self.reasonCode && budget.reasonCode == Self.reasonCode)
    }

    @Test func probeListsEveryPromisedField() throws {
        let lines: [String] = Self.promisedProbeLines
        #expect(lines.count == 340, "340 promised lines: \(lines.count)")
        let prefixes: [(String, Int)] = [
            ("PROBE piece ", 4), ("PROBE rules_bound ", 4), ("PROBE scene ", 204), ("PROBE rows_sum ", 4),
            ("PROBE largest ", 4), ("PROBE least ", 4), ("PROBE still_scene ", 5), ("PROBE counterexample ", 3),
            ("PROBE cache_keys ", 101), ("PROBE steps ", 1), ("PROBE shells ", 1), ("PROBE facets ", 1),
            ("PROBE crest ", 1), ("PROBE edges ", 1), ("PROBE records_digest ", 1), ("PROBE counts_digest ", 1),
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
            for field in [" kinds=", " v0..v3=", " t0..t3=", " records=", " judgement="] where !line.contains(field) {
                sceneFields = false
            }
        }
        #expect(sceneFields, "every scene line carries kinds, v0..v3, t0..t3, records and judgement")
        let pieces: [String] = [
            "PROBE piece row=0 ground=24/12 rock=380/588 target-ring=125/192 forbidden-frame=25/32 "
                + "movable-body=145/264 anchored-body=380/588 oscillator=275/480 tunable-hand=145/264 "
                + "locked-hand=380/588 node-bead=145/264 facet-3=18/8 facet-6=36/20",
            "PROBE piece row=1 ground=24/12 rock=212/300 target-ring=95/144 forbidden-frame=25/32 movable-body=101/180 "
                + "anchored-body=212/300 oscillator=171/288 tunable-hand=101/180 locked-hand=212/300 node-bead=101/180 "
                + "facet-3=18/8 facet-6=36/20",
            "PROBE piece row=2 ground=24/12 rock=212/300 target-ring=65/96 forbidden-frame=25/32 movable-body=65/112 "
                + "anchored-body=212/300 oscillator=91/144 tunable-hand=65/112 locked-hand=212/300 node-bead=65/112 "
                + "facet-3=18/8 facet-6=36/20",
            "PROBE piece row=3 ground=24/12 rock=92/108 target-ring=45/64 forbidden-frame=25/32 movable-body=37/60 "
                + "anchored-body=92/108 oscillator=45/64 tunable-hand=37/60 locked-hand=92/108 node-bead=37/60 "
                + "facet-3=18/8 facet-6=36/20",
        ]
        let asserted: [String] = pieces + [
            "PROBE rules_bound row=0 vertices=18532 triangles=27532 parts=12 largest=6080",
            "PROBE rules_bound row=1 vertices=12436 triangles=16780 parts=12 largest=3392",
            "PROBE rules_bound row=2 vertices=10724 triangles=13644 parts=12 largest=3392",
            "PROBE rules_bound row=3 vertices=6604 triangles=6796 parts=12 largest=1472",
            "PROBE scene ww-001 target kinds=g,m,s0,w0,n v0..v3=1653,1145,861,543 t0..t3=2592,1680,1168,624 "
                + "records=cb94428278e03394 judgement=woven",
            "PROBE scene ww-021 target kinds=g,r,m,s0,w0,n v0..v3=2226,1506,1186,720 t0..t3=3468,2184,1604,816 "
                + "records=4a9fbd0c0812c54e judgement=woven",
            "PROBE scene ww-041 target kinds=g,m,s0,w0,n v0..v3=1312,878,660,390 t0..t3=2120,1340,944,484 "
                + "records=9de0eeec71dd3522 judgement=woven",
            "PROBE scene ww-061 target kinds=g,r,m,s0,w0,n v0..v3=2823,1861,1475,841 t0..t3=4504,2800,2104,1040 "
                + "records=6828cdf0b4df2390 judgement=woven",
            "PROBE scene ww-081 target kinds=g,r,m,s0,s1,s2,w0,w1,w2,n v0..v3=4569,2969,2489,1451 "
                + "t0..t3=6972,4152,3284,1568 records=63745a15bb64778c judgement=woven",
            "PROBE scene ww-084 target kinds=g,r,m,s0,s1,s2,w0,w1,w2,n v0..v3=5687,3895,3247,2085 "
                + "t0..t3=8388,5220,4052,2116 records=ea1181d07d4853c2 judgement=woven",
            "PROBE scene r03-g18-fx-small start kinds=g,r,m,s0,s1,w0,w1 v0..v3=2619,1853,1495,1019 "
                + "t0..t3=3764,2408,1772,976 records=6daba1f461e3b51a judgement=unwoven:0,1,2:",
            "PROBE scene r03-g18-fx-small target kinds=g,r,m,s0,s1,w0,w1,n v0..v3=3399,2369,1795,1151 "
                + "t0..t3=5308,3448,2404,1296 records=55b48fee811e7e79 judgement=woven",
            "PROBE scene r03-g18-cx-coherence start kinds=g,m,s0,s1,w0 v0..v3=1917,1255,993,585 "
                + "t0..t3=2948,1772,1300,620 records=70c67b0296251dd9 judgement=unwoven:0:",
            "PROBE scene r03-g18-cube start kinds=g,r,m,s0,s1,s2,s3,w1,w2,w3 v0..v3=10792,6600,5896,3040 "
                + "t0..t3=16684,9436,8204,3580 records=dc58463d1742a4c7 judgement=impossible",
            "PROBE rows_sum row=0 vertices=552009", "PROBE rows_sum row=1 vertices=367969",
            "PROBE rows_sum row=2 vertices=298593", "PROBE rows_sum row=3 vertices=180017",
            "PROBE largest row=0 ww-084 target vertices=5687", "PROBE largest row=1 ww-084 target vertices=3895",
            "PROBE largest row=2 ww-084 target vertices=3247", "PROBE largest row=3 ww-084 target vertices=2085",
            "PROBE least row=0 ww-019 start vertices=949", "PROBE least row=1 ww-019 start vertices=603",
            "PROBE least row=2 ww-019 start vertices=457", "PROBE least row=3 ww-019 start vertices=243",
            "PROBE still_scene ww-001 parts=5 vertices=1653 keys=2 witness-steps=1",
            "PROBE still_scene ww-021 parts=6 vertices=2226 keys=4 witness-steps=3",
            "PROBE still_scene ww-041 parts=5 vertices=1312 keys=4 witness-steps=3",
            "PROBE still_scene ww-061 parts=6 vertices=2823 keys=6 witness-steps=5",
            "PROBE still_scene ww-081 parts=10 vertices=4569 keys=10 witness-steps=7",
            "PROBE counterexample cx1 fractional=55 l4=40 l6=15 ww-082=k2:5f8 vertices=240 triangles=128",
            "PROBE counterexample cx2 losing=190 facets=1796 flat=60",
            "PROBE counterexample cx3 equal=603 troughs=66",
            "PROBE cache_keys ww-099 12", "PROBE cache_keys total 584",
            "PROBE steps total=415 moves=285 turns=130 source-own=415 shells-both=377 shells-flip=17 shells-none=21 "
                + "nodes=273 marks=211",
            "PROBE shells max-vertices=612 max-triangles=312 radii=6 facets=28 crest-cells=32",
            "PROBE facets points=3..6 min-area=0.024056 min-edge=0.235702",
            "PROBE crest cells=5431 on-facet=5431 own-phase0=85",
            "PROBE edges gap-hand=0.0100 gap-oscillator=0.0487 gap-crest=0.1150 wall-reach=0.0087",
            "PROBE records_digest bc5fd415f3d91c44ac862b4c44bd657baaedca9eefd68cf3242dce8a0f9b79b5",
            "PROBE counts_digest d58c69f3ea5e1c2fcd1a00045b67dfc2685d7e24a15fe73f8570628fe6842fc7",
        ]
        let present: Set<String> = Set(lines)
        for line in asserted { #expect(present.contains(line), "missing: \(line)") }
        // The first curriculum line and the least scene (their start judgements are not in the model's output).
        let prefixesOnly: [String] = [
            "PROBE scene ww-001 start kinds=g,m,s0,w0,n v0..v3=1544,1080,832,542 t0..t3=2344,1516,1072,580 records=",
            "PROBE scene ww-019 start kinds=g,m,s0 v0..v3=949,603,457,243 t0..t3=1536,924,664,308 "
                + "records=5fb0264d693ac0e6 judgement=unwoven",
        ]
        for prefix in prefixesOnly {
            var found: Bool = false
            for line in lines where line.hasPrefix(prefix) { found = true }
            #expect(found, "missing: \(prefix)")
        }
        // Every level's cache keys: the model's list (`derive.py`).
        let all: [Entry] = try Self.entries()
        for (index, keys) in Self.modelCacheKeys.enumerated() where index < all.count {
            let line: String = "PROBE cache_keys \(all[index].level.id) \(keys)"
            #expect(present.contains(line), "missing: \(line)")
        }
    }

    @Test func probeCompileTimeOfTheLargestLevel() throws {
        let entry: Entry = try WavefrontWeaverCurriculum.load().entries[83]
        #expect(entry.level.id == "ww-084")
        _ = try Compiler.compile(entry.level, state: entry.target, tier: 0)
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let snapshot: Snapshot = try Compiler.compile(entry.level, state: entry.target, tier: 0)
        let elapsed: Duration = clock.now - started
        print("PROBE scene-compile-ms \(entry.level.id) \(String(format: "%.3f", Self.milliseconds(elapsed)))")
        #expect(snapshot.parts.count == 10)
    }

    // MARK: The promised probe lines (contract §5, computed once per process)

    /// The 340 phase-2 probe lines of contract §5 in their printed order (4 + 4 + 204 + 4 + 4 + 4 + 5 + 3 + 101 + 1 +
    /// 1 + 1 + 1 + 1 + 1 + 1), computed once per process from the sweep, the fixtures, `pieceMeshes`,
    /// `rulesBoundParts`, the witness scenes, the crest search and one cache run per level over its start and witness
    /// states at tier 3. A thrown error becomes a `PROBE error` line (so the count check fails). Shared by
    /// `probeListsEveryPromisedField` and the phase-2 probe.
    static let promisedProbeLines: [String] = buildProbeLines()

    /// "<v>/<t>" of a mesh.
    static func counts(_ mesh: Mesh) -> String {
        "\(mesh.positions.count)/\(mesh.triangleCount)"
    }

    /// The `PROBE scene` line of four rows (tiers 0 … 3) of one level and state.
    static func sceneLine(_ four: [WavefrontSweepRow], id: String, label: String) -> String {
        var vs: [String] = []
        var ts: [String] = []
        for row in four {
            vs.append(String(row.vertexCount))
            ts.append(String(row.triangleCount))
        }
        let first: WavefrontSweepRow = four[0]
        return "PROBE scene \(id) \(label) kinds=\(codes(first)) v0..v3=\(vs.joined(separator: ",")) "
            + "t0..t3=\(ts.joined(separator: ",")) records=\(first.recordsDigest.prefix(16)) "
            + "judgement=\(first.judgement)"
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
        for row in 0...3 {
            do throws(SceneError) {
                let parts: [WavefrontScenePart] = try Compiler.rulesBoundParts(row: row)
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
                lines.append(sceneLine(four, id: four[0].id, label: four[0].label))
                for tier in 0...3 {
                    sums[tier] += four[tier].vertexCount
                    let label: String = "\(four[tier].id) \(four[tier].label)"
                    if four[tier].vertexCount > largest[tier].0 { largest[tier] = (four[tier].vertexCount, label) }
                    if four[tier].vertexCount < least[tier].0 { least[tier] = (four[tier].vertexCount, label) }
                }
            }
        }
        lines += fixtureSceneLines()
        for tier in 0...3 { lines.append("PROBE rows_sum row=\(tier) vertices=\(sums[tier])") }
        for tier in 0...3 { lines.append("PROBE largest row=\(tier) \(largest[tier].1) vertices=\(largest[tier].0)") }
        for tier in 0...3 { lines.append("PROBE least row=\(tier) \(least[tier].1) vertices=\(least[tier].0)") }
        for index in pinnedIndices where index < all.count && index < witnesses.count {
            guard let four = rows(entry: index, which: 1) else { continue }
            lines.append("PROBE still_scene \(four[0].id) parts=\(four[0].kinds.count) vertices=\(four[0].vertexCount) "
                + "keys=\(sourceKeys(witnesses[index])) witness-steps=\(all[index].moves.count)")
        }
        lines += counterexampleLines(all)
        lines += cacheKeyLines(all)
        let steps: StepSummary = stepSummary
        for problem in steps.problems.prefix(3) { lines.append("PROBE error steps \(problem)") }
        lines.append("PROBE steps total=\(steps.total) moves=\(steps.moves) turns=\(steps.turns) "
            + "source-own=\(steps.sourceOwn) shells-both=\(steps.shellsBoth) shells-flip=\(steps.shellsFlip) "
            + "shells-none=\(steps.shellsNone) nodes=\(steps.nodes) marks=\(steps.marks)")
        lines += crestLines()
        lines.append(edgesLine())
        lines.append("PROBE records_digest \(sha(recordTexts()))")
        lines.append("PROBE counts_digest \(sha(countLines()))")
        return lines
    }

    /// The four fixture `PROBE scene` lines: fx-small's start and its solution (labelled "target"), cx-coherence's
    /// start and the cube's start.
    static func fixtureSceneLines() -> [String] {
        var lines: [String] = []
        do throws(WavefrontWeaverError) {
            let small: Level = try Fixtures.fxSmall()
            let coherence: Level = try Fixtures.cxCoherence()
            let cube: Level = try Fixtures.cube()
            let cases: [(Level, WeaveState, String)] = [(small, small.startState, "start"),
                                                        (small, Fixtures.fxSmallSolution, "target"),
                                                        (coherence, coherence.startState, "start"),
                                                        (cube, cube.startState, "start")]
            for (level, state, label) in cases {
                var four: [WavefrontSweepRow] = []
                for tier in 0...3 {
                    four.append(row(level, state: state, label: label, entryIndex: -1, tier: tier, shapes: false))
                }
                for row in four where row.failure != nil {
                    lines.append("PROBE error fixture \(level.id) \(row.failure ?? "")")
                }
                lines.append(sceneLine(four, id: level.id, label: label))
            }
        } catch {
            lines.append("PROBE error fixtures \(error.reasonCode)")
        }
        return lines
    }

    /// The three counterexample lines of contract §5 (spec §Counterexamples 1 … 3).
    static func counterexampleLines(_ all: [Entry]) -> [String] {
        var lines: [String] = []
        let fractional: (all: Int, l4: Int, l6: Int) = fractionalReadings(all)
        var record: String = "none"
        var counted: String = "vertices=0 triangles=0"
        if all.count > 81, let state = witnessState(81, "1,1,1p7;3,1,2p0;0,3,0p2") {
            let outcome: (snapshot: Snapshot?, failure: String?) = compileOutcome(all[81].level, state, tier: 0)
            if let failure = outcome.failure { lines.append("PROBE error counterexample cx1 \(failure)") }
            if let snapshot = outcome.snapshot, let shells = part(snapshot, .shells, 0) {
                record = shells.records
                counted = "vertices=\(shells.mesh.positions.count) triangles=\(shells.mesh.triangleCount)"
            }
        }
        lines.append("PROBE counterexample cx1 fractional=\(fractional.all) l4=\(fractional.l4) l6=\(fractional.l6) "
            + "ww-082=\(record) \(counted)")
        let lost: (scenes: Int, facets: Int, flat: Int) = centreBoxLoss(all)
        lines.append("PROBE counterexample cx2 losing=\(lost.scenes) facets=\(lost.facets) flat=\(lost.flat)")
        let equal: (readings: Int, troughs: Int, first: String) = equalArrivals(all)
        lines.append("PROBE counterexample cx3 equal=\(equal.readings) troughs=\(equal.troughs)")
        return lines
    }

    /// The 101 `PROBE cache_keys` lines: per level the distinct (source, cell, phase) keys of the snapshots of one
    /// cache run over its start and witness states at tier 3, then the total.
    static func cacheKeyLines(_ all: [Entry]) -> [String] {
        var lines: [String] = []
        var total: Int = 0
        for (index, witness) in witnesses.enumerated() where index < all.count {
            let level: Level = all[index].level
            let cache: WavefrontSceneCache = WavefrontSceneCache(level: level)
            var shown: [WeaveState] = []
            for state in witness {
                do throws(SceneError) {
                    shown.append(try cache.snapshot(state: state, tier: 3).state)
                } catch {
                    lines.append("PROBE error cache_keys \(level.id) \(state.line) \(error)")
                }
            }
            let keys: Int = sourceKeys(shown)
            lines.append("PROBE cache_keys \(level.id) \(keys)")
            total += keys
        }
        lines.append("PROBE cache_keys total \(total)")
        return lines
    }

    /// The `PROBE shells`, `PROBE facets` and `PROBE crest` lines: the crest search (the compiler's `crestShell`
    /// against the crest written here; the largest part built by `shellsMesh`) and the crest cells.
    static func crestLines() -> [String] {
        var lines: [String] = []
        let search: CrestSearch = crestSearch
        for mismatch in search.mismatches.prefix(3) { lines.append("PROBE error crestShell \(mismatch)") }
        var built: String = "max-vertices=0 max-triangles=0"
        let size: GridPoint = GridPoint(x: 4, y: 4, z: 4)
        let corner: GridPoint = GridPoint(x: 0, y: 0, z: 0)
        do throws(MeshError) {
            let mesh: Mesh = try Compiler.shellsMesh(Compiler.crestShell(size: size, waveNumber: 6, cell: corner,
                                                                         phase: 7), centre: centre(size, corner))
            if search.largest.v == mesh.positions.count && search.largest.t == mesh.triangleCount {
                built = "max-vertices=\(mesh.positions.count) max-triangles=\(mesh.triangleCount)"
            } else {
                lines.append("PROBE error shells largest \(search.largestAt)")
            }
        } catch {
            lines.append("PROBE error shells \(error)")
        }
        lines.append("PROBE shells \(built) radii=\(search.radii) facets=\(search.facets) "
            + "crest-cells=\(search.crestCells)")
        lines.append("PROBE facets points=\(search.points[0])..\(search.points[1]) "
            + "min-area=\(String(format: "%.6f", search.area)) min-edge=\(String(format: "%.6f", search.edge))")
        let found: CrestCells = crestCells
        lines.append("PROBE crest cells=\(found.cells) on-facet=\(found.onFacet) own-phase0=\(found.ownPhase0)")
        return lines
    }

    /// The `PROBE edges` line: the model's gaps from the shapes' sizes (research D2: hand above a ball body (0.24 −
    /// 0.05) − 0.18; oscillator inner edge (0.30 − 0.025) past a block body's corner 0.16 √2; hand above the
    /// oscillator crest (0.24 − 0.05) − (0.05 + 0.025)), each checked against the least gap measured on the sweep,
    /// and the wall reach measured on the sweep's shells (research D1).
    static func edgesLine() -> String {
        let hand: Double = (handHeight - handRadius) - ballRadius
        let oscillator: Double = (oscillatorRadius - tubeRadius) - blockEdge / 2 * Double(2).squareRoot()
        let crestGap: Double = (handHeight - handRadius) - (oscillatorAmplitude + tubeRadius)
        var measured: [Double] = [Double.infinity, Double.infinity, Double.infinity]
        var reach: Double = 0
        for row in sweep {
            for i in 0..<3 { measured[i] = min(measured[i], row.gaps[i]) }
            reach = max(reach, row.wallReach)
        }
        if measured[0] < hand - tolerance || measured[1] < oscillator || measured[2] < crestGap - tolerance {
            return "PROBE error edges measured \(measured)"
        }
        return "PROBE edges gap-hand=\(String(format: "%.4f", hand)) "
            + "gap-oscillator=\(String(format: "%.4f", oscillator)) gap-crest=\(String(format: "%.4f", crestGap)) "
            + "wall-reach=\(String(format: "%.4f", reach))"
    }

    // MARK: Shared test plumbing

    /// Lines collected from worker threads under a lock.
    final class LineBox: @unchecked Sendable {
        private let lock: NSLock = NSLock()
        private var lines: [String] = []
        func add(_ line: String) {
            lock.lock()
            lines.append(line)
            lock.unlock()
        }
        func all() -> [String] {
            lock.lock()
            defer { lock.unlock() }
            return lines
        }
    }
}

// MARK: - The pin set

/// Fails while any pinned scene digest still reads "RECORD" (tasks.md §RECORD rule; skipped by the two RECORD runs
/// with `--skip WavefrontWeaverPinSetTests`).
@Suite struct WavefrontWeaverPinSetTests {
    @Test func noDigestIsRecord() {
        let pins: [String: String] = WavefrontWeaverSceneTests.pinnedDigests
        #expect(pins.count == 5)
        for id in ["ww-001", "ww-021", "ww-041", "ww-061", "ww-081"] {
            let pin: String = pins[id] ?? "RECORD"
            #expect(pin != "RECORD", "\(id) is not pinned")
            var hex: Bool = pin.count == 64
            for character in pin where !"0123456789abcdef".contains(character) { hex = false }
            #expect(hex, "\(id): 64 lowercase hex digits")
        }
    }
}
