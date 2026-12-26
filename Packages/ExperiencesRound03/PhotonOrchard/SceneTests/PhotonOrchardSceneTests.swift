// PhotonOrchardSceneTests — feature R03-G17-04 T-R03G1704-011, 013, 015 and 017 (agent C) (FR-R03G1704-001 … 012;
// SC-R03G1704-001 … 005, 007, 008; spec US1 … US4, edge cases and counterexamples 1 … 3; research D1 … D7, D11 … D14;
// contracts/scene.md §3, §5, §6). The 100 curriculum levels are loaded once (`PhotonOrchardCurriculum.load()`), and
// the 800 scenes (100 levels × start and target settings × tiers 0 … 3) are compiled once per process, in parallel,
// with `PhotonOrchardSceneCompiler.compile`, into the shared `sweep` of `PhotonSweepRow`s: counts, closure results,
// position extremes, records, digests and the mismatch lines of one inspection per scene. No mesh is kept (research
// D12). `promisedProbeLines` (the 336 phase-2 probe lines of contract §5) is computed once per process from the
// sweep, the fixtures, `pieceMeshes`, `rulesBoundParts` and one cache run over every witness, and is shared with the
// phase-2 probe.
//
// Checked independently of the compiler, against a layout, counts, records and drawn chains written again here from
// the spec's formulas (spec clarifications 1 … 5, research D1 … D4):
// - Cell (x, y, z) of a level of size (s_x, s_y, s_z) sits at (x − (s_x − 1) ÷ 2, 0.70 + z, (s_y − 1) ÷ 2 − y); the
//   axes +x, +y, +z, −x, −y, −z map to (1, 0, 0), (0, 0, −1), (0, 1, 0) and their negatives.
// - Counts: flat prism of p points 6 p / 4 p − 4; sphere 4 s² + 1 / 8 s² − 4 s; bevelled cube 6 (2 b + 2)² − 4 /
//   12 (2 b + 1)²; capped open tube through m points with n sides (m + 2)(n + 1) / 2 n m; sector ring of S sectors
//   and a steps 6 S (2 a + 2) / S (8 a + 4). Detail rows (bevel, sphere, tube sides, elbow K, crown steps): 3, 6, 10,
//   8, 3 / 2, 5, 8, 6, 2 / 2, 4, 6, 4, 2 / 1, 3, 4, 2, 1.
// - Shapes, rebuilt here from the shared builders at tier 3 on every sweep scene and on every row of the fixtures and
//   compared within 1e-9: ground, the flat prism of the rectangle ±(s_x ÷ 2 + 0.30), ±(s_y ÷ 2 + 0.30), depth 0.10, at
//   (0, 0.05, 0); foliage, per leaf the flat prism of polar([0.40, 0.18] × 5, from π/2), depth 0.30; emitters, per
//   emitter the bevelled cube 0.44 (bevel 0.08) at the cell centre, the badge (flat prism of `MeshOutline.hueGlyph`,
//   circumradius 0.16, depth 0.04) 0.27 above it and `marks` spheres of radius 0.03 at x + (m − (marks − 1) ÷ 2) ·
//   0.09, y + 0.33; prism k, the flat prism of polar([0.30] × 3, from π/2), depth 0.50, merged with `Mesh.dialMark` at
//   the cell centre + 0.40 · axisVector (sphere 0.07 or cube 0.13 bevel 0.03); fruits, per fruit the sphere 0.24 of 3
//   segments and its badge 0.30 above; beam e, `Mesh.tube` of radius 0.05 through the drawn chain's points (S, per
//   bend P − 0.30 a, K − 1 Bézier samples, P + 0.30 b, then the end face B − 0.30 c or last cell + 0.50 c); flares, per
//   reached fruit `Mesh.sectorRing` around the centre − (0, 0.07, 0), radii 0.30 … 0.36, 6 sectors of share 0.6 from
//   spoke 0, heights 0.14 (ripe) or 0.14 / 0.05 alternating from sector 0 (bruised).
// - The drawn chain (research D4) is walked again here geometrically (first object along each axis, undirected leg
//   keys, stop at the first repeat), as the model's `scene.chain`, and compared with `drawnChain` and `tubePoints`.
// - Records (research D3) are written again from `trace`, `readout` and `judge`.
// Every expected number is the g1704 model's (`.autonomy/private/lead-scripts/g1704`: `run_all.py`, prediction digest
// 12c1f2ac…; `derive.py`, derived digest cd94b3f3…), never the Swift output.
//
// Replay (spec §Replay strategy, research D14): `replayGivesOneDigestPerSetting` compiles the 32-setting subset (the
// five still levels' witnesses, 26 settings, and fx-small's 5-turn witness, 6) twice at tier 3; the other 95
// witnesses (492 settings) are bounded by research D14's arithmetic: every setting comes from the same
// `PhotonOrchardField.turned` (checked on all 418 turns), `compile` is a pure function of level, setting and row, the
// counts and records of all 800 start and target scenes are pinned by the sweep's two digests, and the probe's cache
// run covers every witness.
//
// The five scene digests follow the RECORD rule (tasks.md §RECORD rule, research D11): `pinnedDigests` holds the
// values printed by two agreeing host runs; `digestsArePinned` prints `PROBE scene-digest <id> <hex>` and compares a
// digest with its pin through the non-failing helper `checkDigest` whenever the pin is not "RECORD";
// `PhotonOrchardPinSetTests` fails while any pin reads "RECORD". `probeCompileTimeOfTheLargestLevel` prints
// `PROBE scene-compile-ms po-092 <ms>` (never asserted). `pinnedDigests`, `pinnedIndices` and
// `probeCompileTimeOfTheLargestLevel` never read `sweep` or `promisedProbeLines`.
//
// Explicit types, plain loops, no time assertion, no closure literals in arrays, no random draw.
import Foundation
import PhotonOrchardCore
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import PhotonOrchardScene

// MARK: - Fixtures

/// The literal levels of the scene tests (tasks.md §Fixtures): three of R03-G17-01's fixed levels, copied from
/// `PhotonOrchardTestFixtures.swift` (:64, :100, :161) with their pinned fingerprints
/// (`PhotonOrchardLevelTests.swift:34`, `:37`, `:42`), the cube's physical twin and fx-small's solution and witness
/// (`fxSolution`, `fxWitness`, :73, :76, renamed on purpose, analyze A17).
///
/// Every member is deterministic; cost O(objects) per level plus the level's own checks.
enum PhotonSceneFixtures {
    /// R03-G17-01's pinned fingerprint of `r03-g17-fx-small` (`PhotonOrchardLevelTests.swift:34`).
    static let fxSmallFingerprint: String = "4e4943a7e3048e99b89424398ae3c2c129167b402cd400fdf44708bc247ef220"
    /// R03-G17-01's pinned fingerprint of `r03-g17-cx-loop` (`PhotonOrchardLevelTests.swift:37`).
    static let cxLoopFingerprint: String = "ac9548bc36c6114e26094e8cc499dae4e18f658c970109e65dcfbffce8642aa1"
    /// R03-G17-01's pinned fingerprint of `r03-g17-cube` (`PhotonOrchardLevelTests.swift:42`).
    static let cubeFingerprint: String = "0e3555b628561749d7b6f66a07f21d10b33e53271bc944dc184b7922aab01dd7"

    /// `r03-g17-fx-small`: 4 × 3 × 2, two emitters, prisms 0, 1, 2 turnable and 3 pinned, two fruits, two leaves; the
    /// start reads `unripe:1:0:0`; only ``fxSmallSolution`` solves.
    static func fxSmall() throws(PhotonOrchardError) -> PhotonOrchardLevel {
        try PhotonOrchardLevel(id: "r03-g17-fx-small", size: [4, 3, 2], emitterCells: [[0, 0, 0], [1, 2, 1]],
                               emitterDirections: [0, 4], emitterHues: [0, 5],
                               prismCells: [[2, 0, 0], [2, 1, 0], [1, 1, 1], [1, 1, 0]], prismShifts: [3, 5, 2, 1],
                               prismDirections: [3, 0, 0, 3], pinned: [3], fruitCells: [[2, 1, 1], [0, 1, 0]],
                               fruitHues: [8, 8], leafCells: [[3, 0, 0], [1, 0, 1]], budget: 10)
    }

    /// `r03-g17-cx-loop`: 4 × 2 × 1, two emitters, prism 0 turnable (start −y), prism 1 pinned (−y), one fruit; the
    /// start reads `unripe:::0`.
    static func cxLoop() throws(PhotonOrchardError) -> PhotonOrchardLevel {
        try PhotonOrchardLevel(id: "r03-g17-cx-loop", size: [4, 2, 1], emitterCells: [[0, 0, 0], [3, 0, 0]],
                               emitterDirections: [0, 3], emitterHues: [0, 1], prismCells: [[1, 0, 0], [1, 1, 0]],
                               prismShifts: [1, 2], prismDirections: [4, 4], pinned: [1], fruitCells: [[2, 0, 0]],
                               fruitHues: [1], budget: 6)
    }

    /// `r03-g17-cube`, certified impossible: every object maximum at once (4 × 4 × 4, 4 emitters, 8 prisms with 4
    /// pinned, 6 fruits, 16 leaves); judgement `impossible`, physically `unripe:0,1,2,3,4,5::0,1,2,3`.
    static func cube() throws(PhotonOrchardError) -> PhotonOrchardLevel {
        try cubeLevel(certifiedImpossible: true)
    }

    /// `r03-g17-cube` without `certifiedImpossible`: the physical twin of ``cube()``.
    static func cubeTwin() throws(PhotonOrchardError) -> PhotonOrchardLevel {
        try cubeLevel(certifiedImpossible: false)
    }

    /// The 16 leaves of `r03-g17-cube`, in stored order.
    static let cubeLeaves: [[Int]] = [
        [3, 3, 2], [0, 2, 3], [2, 3, 3], [2, 2, 0], [0, 3, 3], [2, 1, 3], [3, 2, 0], [3, 2, 1],
        [2, 0, 0], [1, 1, 3], [3, 0, 1], [2, 2, 3], [1, 1, 1], [2, 3, 1], [2, 2, 2], [2, 0, 2],
    ]

    /// The literal of `r03-g17-cube` with the given flag.
    static func cubeLevel(certifiedImpossible: Bool) throws(PhotonOrchardError) -> PhotonOrchardLevel {
        let emitters: [[Int]] = [[1, 1, 2], [0, 3, 0], [3, 1, 0], [0, 0, 3]]
        let prisms: [[Int]] = [[1, 0, 3], [0, 1, 1], [3, 3, 0], [3, 2, 2], [0, 0, 2], [2, 0, 1], [0, 2, 2], [0, 2, 0]]
        let fruits: [[Int]] = [[1, 3, 1], [1, 2, 2], [1, 2, 1], [0, 2, 1], [2, 3, 0], [1, 0, 2]]
        return try PhotonOrchardLevel(id: "r03-g17-cube", size: [4, 4, 4], emitterCells: emitters,
                                      emitterDirections: [2, 4, 4, 4], emitterHues: [4, 7, 6, 0], prismCells: prisms,
                                      prismShifts: [7, 11, 6, 2, 8, 10, 5, 7],
                                      prismDirections: [1, 3, 5, 2, 5, 5, 0, 5], pinned: [0, 3, 5, 7],
                                      fruitCells: fruits, fruitHues: [8, 1, 2, 8, 6, 5],
                                      leafCells: cubeLeaves, budget: 60, certifiedImpossible: certifiedImpossible)
    }

    /// The unique solution of `r03-g17-fx-small`: prisms 0, 1, 2 = +y, +z, −z (prism 3 stays −x).
    static let fxSmallSolution: PhotonSetting = PhotonSetting(directions: [1, 2, 5, 3])

    /// The 5-turn witness of `r03-g17-fx-small`: prism 0 −1 twice, prism 1 +1 twice, prism 2 −1 once.
    static let fxSmallWitness: [DialTurn] = turns([0, 0, 1, 1, 2], [-1, -1, 1, 1, -1])

    /// The dial turns of `controls` and `directions` (equal lengths; every direction +1 or −1). Cost: O(turns).
    static func turns(_ controls: [Int], _ directions: [Int]) -> [DialTurn] {
        var result: [DialTurn] = []
        for index in 0..<min(controls.count, directions.count) {
            if let turn = DialTurn(control: controls[index], direction: directions[index]) { result.append(turn) }
        }
        return result
    }
}

// MARK: - Sweep rows

/// The mismatch lines of one inspection of a snapshot, by check (empty when the scene is as the spec says).
struct PhotonSceneInspection: Sendable {
    /// Part keys, per-part vertex and triangle counts against the builders' formulas, roles, totals and echoes.
    var keys: [String] = []
    /// The ground part (shape).
    var ground: [String] = []
    /// The foliage part (shape).
    var foliage: [String] = []
    /// The emitters part (shape: lanterns, badges, marks).
    var emitters: [String] = []
    /// The prism parts (shape: body and pointer).
    var prisms: [String] = []
    /// The fruits part (shape: crystals, badges, marks).
    var fruits: [String] = []
    /// The beam parts: drawn chains, tube points and shapes.
    var beams: [String] = []
    /// The flares part (shape: crowns).
    var flares: [String] = []
    /// The records, the structured records, the judgement and the records digest.
    var records: [String] = []
    /// The bounding sphere and the camera.
    var bounds: [String] = []

    /// Every mismatch line.
    var all: [String] { keys + ground + foliage + emitters + prisms + fruits + beams + flares + records + bounds }
}

/// What one compiled scene of the sweep showed, without its meshes (research D12): one row per (level, setting,
/// tier). Shared by the scene suite and the phase-2 probe (contract §6).
struct PhotonSweepRow: Sendable {
    /// The level id ("po-001" … "po-100", or a fixture id).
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
    let kinds: [PhotonPartKind]
    /// The part indices in order (prism and beam index, else 0).
    let indices: [Int]
    /// The vertices of every part, in order.
    let vertices: [Int]
    /// The triangles of every part, in order.
    let triangles: [Int]
    /// Per part: nil when the mesh validates closed with no problem (or an equal mesh key of the same level was already
    /// validated in the sweep), else the first problem.
    let closure: [String?]
    /// The componentwise least position over every part (x, y, z).
    let lowest: Vec3
    /// The componentwise greatest position over every part (x, y, z).
    let highest: Vec3
    /// The records text of every part, in order.
    let records: [String]
    /// The records text of research D3 ("<kind> <index> <records>\n" per part, "judgement <text>\n"), written here.
    let recordsText: String
    /// The judgement text.
    let judgement: String
    /// The snapshot's vertex and draw-call counts.
    let vertexCount: Int
    let drawCalls: Int
    /// The snapshot's records digest (research D3).
    let recordsDigest: String
    /// The snapshot's scene digest (research D3) at tier 3; empty at tiers 0 … 2 (`digest` hashes every mesh on read;
    /// the five pinned tier-0 digests are compiled and read by `digestsArePinned`).
    let digest: String
    /// The inspection of the snapshot.
    let inspection: PhotonSceneInspection

    /// The sum of the part triangles.
    var triangleCount: Int {
        var total: Int = 0
        for t in triangles { total += t }
        return total
    }
}

// MARK: - The scene suite

/// The scene compiler tests of Photon Orchard (R03-G17-04): counts, layout, parts, records, drawn chains, tier
/// budgets, closure, edge levels, pinned digests, the cache, the refusals and the promised probe lines.
@Suite("PhotonOrchardScene") struct PhotonOrchardSceneTests {
    typealias Compiler = PhotonOrchardSceneCompiler
    typealias Level = PhotonOrchardLevel
    typealias Snapshot = PhotonSceneSnapshot
    typealias SceneError = PhotonOrchardSceneError
    typealias Entry = PhotonCurriculumEntry
    typealias Field = PhotonOrchardField
    typealias Puzzle = PhotonOrchardPuzzle
    typealias Fixtures = PhotonSceneFixtures

    /// The scene reason code of every refusal.
    static let reasonCode: String = "r3-g17.scene"
    /// The pinned scene digests of po-001, po-021, po-041, po-061 and po-081 at their target settings, tier 0: the
    /// values printed by two agreeing host runs (tasks.md §RECORD rule); "RECORD" until they are written.
    static let pinnedDigests: [String: String] = [
        "po-001": "d184b58cf4d3be8565e9dc86d881c1a2f1f88d3147315d20f2dc898a2e810226",
        "po-021": "364b930dc5cf4e0bb9f20b6d56d57605e0e5ad1b1fb3f0961dbbddcae640d13e",
        "po-041": "e7168d443290e3da0251565cb09044d39bedc535680f56d98604a96e0bc4195e",
        "po-061": "af44a177de324976b74d6c90ae55fcb4ce395e0b198425634081ffd2ecfae147",
        "po-081": "f7d5e6f01811aa0fcdf6fdca060634f271f1ceae19f9d0be79d10593a9d8d973",
    ]
    /// The catalog indices of the pinned levels (the five still levels).
    static let pinnedIndices: [Int] = [0, 20, 40, 60, 80]
    /// The comparison tolerance of positions, 1e-9 world units (SC-R03G1704-004).
    static let tolerance: Double = 1e-9
    /// Half the model's printing unit (micrometres): the tolerance of the model's printed bounds.
    static let printed: Double = 5e-7
    /// The detail rows of research D6: tier, bevel segments, sphere segments, tube sides, elbow samples, crown steps.
    static let detailRows: [[Int]] = [[0, 3, 6, 10, 8, 3], [1, 2, 5, 8, 6, 2], [2, 2, 4, 6, 4, 2], [3, 1, 3, 4, 2, 1]]
    /// The "Chromatic logic" budgets (instances, draw calls, vertices) of tiers 0 … 3.
    static let budgets: [[Int]] = [[2_048, 64, 196_608], [1_228, 64, 117_964], [716, 64, 68_812], [409, 64, 39_321]]
    /// Glyph outline points by shape (circle, triangle, square, diamond).
    static let glyphPoints: [Int] = [12, 3, 4, 4]
    /// Glyph start angles by shape.
    static let glyphStarts: [Double] = [Double.pi / 2, Double.pi / 2, Double.pi / 4, Double.pi / 2]
    /// The unit steps of `LatticeAxis` raw 0 … 5 (lattice coordinates).
    static let steps: [[Int]] = [[1, 0, 0], [0, 1, 0], [0, 0, 1], [-1, 0, 0], [0, -1, 0], [0, 0, -1]]
    /// The world vectors of `LatticeAxis` raw 0 … 5 (research D1).
    static let worldAxes: [Vec3] = [Vec3(1, 0, 0), Vec3(0, 0, -1), Vec3(0, 1, 0), Vec3(-1, 0, 0), Vec3(0, 0, 1),
                                    Vec3(0, -1, 0)]
    /// The five still levels.
    static let stillIDs: [String] = ["po-001", "po-021", "po-041", "po-061", "po-081"]

    // MARK: Shared catalog, witnesses and sweep

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PhotonOrchardCurriculum, PhotonCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<PhotonOrchardCurriculum, PhotonCurriculumError> {
        do throws(PhotonCurriculumError) {
            return .success(try PhotonOrchardCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The 100 catalog entries, or the load error.
    static func entries() throws -> [Entry] {
        try loaded.get().entries
    }

    /// The catalog entry with `id`, or nil.
    static func entry(_ id: String) throws -> Entry? {
        for entry in try entries() where entry.level.id == id { return entry }
        return nil
    }

    /// The settings a turn list passes from `start` (the start first); stops at the first refused turn.
    static func walk(_ level: Level, from start: PhotonSetting, _ turns: [DialTurn]) -> [PhotonSetting] {
        let puzzle: Puzzle = Puzzle(level: level)
        var settings: [PhotonSetting] = [start]
        for turn in turns {
            guard let last = settings.last, let next = puzzle.apply(turn, to: last) else { break }
            settings.append(next)
        }
        return settings
    }

    /// The start and witness settings of every catalog entry, in catalog order (518 settings, 418 turns), once per
    /// process; empty when the catalog does not load.
    static let witnesses: [[PhotonSetting]] = buildWitnesses()

    /// Walks every entry's stored turns from its start.
    static func buildWitnesses() -> [[PhotonSetting]] {
        guard let curriculum = try? loaded.get() else { return [] }
        var result: [[PhotonSetting]] = []
        for entry in curriculum.entries {
            result.append(walk(entry.level, from: entry.level.startSetting, entry.turns))
        }
        return result
    }

    /// The 800 scenes, compiled once per process: catalog order, start then target, tiers 0 … 3 (row index
    /// entry · 8 + which · 4 + tier). Empty when the catalog does not load.
    static let sweep: [PhotonSweepRow] = buildSweep()

    /// Compiles the 800 scenes into rows, one job per level spread over the cores; shapes are rebuilt at tier 3.
    static func buildSweep() -> [PhotonSweepRow] {
        guard let curriculum = try? loaded.get() else { return [] }
        let all: [Entry] = curriculum.entries
        let box: RowBox = RowBox(count: all.count * 8)
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            let entry: Entry = all[index]
            let settings: [PhotonSetting] = [entry.level.startSetting, entry.target]
            let labels: [String] = ["start", "target"]
            var checked: Set<String> = []
            for which in 0..<2 {
                let truth: SceneTruth = Self.truth(entry.level, settings[which])
                for tier in 0...3 {
                    box.set(index * 8 + which * 4 + tier,
                            row(entry.level, setting: settings[which], label: labels[which], entryIndex: index,
                                tier: tier, truth: truth, shapes: tier == 3, checked: &checked))
                }
            }
        }
        return box.all()
    }

    /// The sweep's rows, written by index from the worker threads under a lock.
    final class RowBox: @unchecked Sendable {
        private let lock: NSLock = NSLock()
        private var slots: [PhotonSweepRow?]
        init(count: Int) { slots = [PhotonSweepRow?](repeating: nil, count: count) }
        func set(_ index: Int, _ row: PhotonSweepRow) {
            lock.lock()
            slots[index] = row
            lock.unlock()
        }
        func all() -> [PhotonSweepRow] {
            lock.lock()
            defer { lock.unlock() }
            var result: [PhotonSweepRow] = []
            for slot in slots { if let row = slot { result.append(row) } }
            return result
        }
    }

    /// The sweep row of one compile with its own closure set (used for the fixtures, entry index −1).
    static func row(_ level: Level, setting: PhotonSetting, label: String, entryIndex: Int, tier: Int,
                    shapes: Bool) -> PhotonSweepRow {
        var checked: Set<String> = []
        return row(level, setting: setting, label: label, entryIndex: entryIndex, tier: tier,
                   truth: truth(level, setting), shapes: shapes, checked: &checked)
    }

    /// The sweep row of one compile; closure is validated once per mesh key in `checked` (ground, foliage, emitters
    /// and fruits by row, a prism by row and direction, beams and flares by row and setting), the counts on every part.
    static func row(_ level: Level, setting: PhotonSetting, label: String, entryIndex: Int, tier: Int,
                    truth: SceneTruth, shapes: Bool, checked: inout Set<String>) -> PhotonSweepRow {
        let snapshot: Snapshot
        do throws(SceneError) {
            snapshot = try Compiler.compile(level, setting: setting, tier: tier)
        } catch {
            return PhotonSweepRow(id: level.id, label: label, entryIndex: entryIndex, tier: tier, detailRow: -1,
                                  failure: "\(error)", kinds: [], indices: [], vertices: [], triangles: [],
                                  closure: [], lowest: Vec3(0, 0, 0), highest: Vec3(0, 0, 0), records: [],
                                  recordsText: "", judgement: "", vertexCount: 0, drawCalls: 0, recordsDigest: "",
                                  digest: "", inspection: PhotonSceneInspection())
        }
        var kinds: [PhotonPartKind] = []
        var indices: [Int] = []
        var vertices: [Int] = []
        var triangles: [Int] = []
        var closure: [String?] = []
        var records: [String] = []
        var lo: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
        var hi: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
        for part in snapshot.parts {
            kinds.append(part.kind)
            indices.append(part.index)
            vertices.append(part.mesh.positions.count)
            triangles.append(part.mesh.triangleCount)
            var key: String = "\(part.kind.rawValue) \(part.index) row \(snapshot.detailTier)"
            switch part.kind {
            case .ground, .foliage, .emitters, .fruits:
                break
            case .prism:
                if part.index >= 0 && part.index < setting.directions.count {
                    key += " d\(setting.directions[part.index])"
                }
            case .beam, .flares:
                key += " " + setting.line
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
            }
        }
        return PhotonSweepRow(id: level.id, label: label, entryIndex: entryIndex, tier: tier,
                              detailRow: snapshot.detailTier, failure: nil, kinds: kinds, indices: indices,
                              vertices: vertices, triangles: triangles, closure: closure, lowest: lo, highest: hi,
                              records: records, recordsText: recordsText(of: snapshot),
                              judgement: snapshot.judgement, vertexCount: snapshot.vertexCount,
                              drawCalls: snapshot.drawCalls, recordsDigest: snapshot.recordsDigest,
                              digest: tier == 3 ? snapshot.digest : "",
                              inspection: inspect(level, truth, snapshot, tier: tier, shapes: shapes))
    }

    /// The sweep rows of one level and setting (tiers 0 … 3), or nil when the sweep is short.
    static func rows(entry index: Int, which: Int) -> [PhotonSweepRow]? {
        let first: Int = index * 8 + which * 4
        guard first + 3 < sweep.count else { return nil }
        return Array(sweep[first..<(first + 4)])
    }

    /// Every mismatch line of `pick` over the sweep.
    static func sweepLines(_ pick: (PhotonSceneInspection) -> [String]) -> [String] {
        var lines: [String] = []
        for row in sweep { lines += pick(row.inspection) }
        return lines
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

    static func near(_ a: Double, _ b: Double, _ tol: Double = PhotonOrchardSceneTests.tolerance) -> Bool {
        abs(a - b) <= tol
    }

    static func near(_ a: Vec3, _ b: Vec3, _ tol: Double = PhotonOrchardSceneTests.tolerance) -> Bool {
        abs(a.x - b.x) <= tol && abs(a.y - b.y) <= tol && abs(a.z - b.z) <= tol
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

    /// A raw direction reduced to 0 … 5.
    static func axisIndex(_ raw: Int) -> Int {
        ((raw % 6) + 6) % 6
    }

    /// The cell `cell` stepped once along axis `d`.
    static func step(_ cell: GridPoint, _ d: Int) -> GridPoint {
        let unit: [Int] = steps[axisIndex(d)]
        return GridPoint(x: cell.x + unit[0], y: cell.y + unit[1], z: cell.z + unit[2])
    }

    /// Whether `cell` lies inside the level's lattice.
    static func inside(_ level: Level, _ cell: GridPoint) -> Bool {
        cell.x >= 0 && cell.y >= 0 && cell.z >= 0 && cell.x < level.size[0] && cell.y < level.size[1]
            && cell.z < level.size[2]
    }

    /// The world centre of `cell` written again from research D1: (x − (s_x − 1) ÷ 2, 0.70 + z, (s_y − 1) ÷ 2 − y).
    static func centre(_ level: Level, _ cell: GridPoint) -> Vec3 {
        let sx: Int = level.size[0]
        let sy: Int = level.size[1]
        let x: Double = Double(cell.x) - Double(sx - 1) / 2
        let y: Double = 0.70 + Double(cell.z)
        let z: Double = Double(sy - 1) / 2 - Double(cell.y)
        return Vec3(x, y, z)
    }

    /// The part with `kind` and `index`, or nil.
    static func part(_ snapshot: Snapshot, _ kind: PhotonPartKind, _ index: Int) -> PhotonScenePart? {
        for part in snapshot.parts where part.kind == kind && part.index == index { return part }
        return nil
    }

    /// "<kind> <index>" for every part.
    static func partKeys(_ snapshot: Snapshot) -> [String] {
        var keys: [String] = []
        for part in snapshot.parts { keys.append("\(part.kind.rawValue) \(part.index)") }
        return keys
    }

    /// The model's kind code of a part: g ground, l foliage, e emitters, p<k> prism k, f fruits, b<e> beam e, c flares.
    static func code(_ kind: PhotonPartKind, _ index: Int) -> String {
        switch kind {
        case .ground: return "g"
        case .foliage: return "l"
        case .emitters: return "e"
        case .prism: return "p\(index)"
        case .fruits: return "f"
        case .beam: return "b\(index)"
        case .flares: return "c"
        }
    }

    /// The kind codes of a sweep row joined by ",".
    static func codes(_ row: PhotonSweepRow) -> String {
        var parts: [String] = []
        for (position, kind) in row.kinds.enumerated() { parts.append(code(kind, row.indices[position])) }
        return parts.joined(separator: ",")
    }

    /// The expected role of a part kind.
    static func role(_ kind: PhotonPartKind) -> PhotonColorRole {
        switch kind {
        case .ground: return .ground
        case .foliage: return .foliage
        case .emitters: return .emitter
        case .prism: return .prism
        case .fruits: return .fruit
        case .beam: return .beam
        case .flares: return .flare
        }
    }

    /// The compile refusal for these inputs, or nil when it succeeds.
    static func refusal(_ level: Level, _ setting: PhotonSetting, tier: Int) -> SceneError? {
        do throws(SceneError) {
            _ = try Compiler.compile(level, setting: setting, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The cache refusal for these inputs, or nil when it succeeds.
    static func cacheRefusal(_ level: Level, _ setting: PhotonSetting, tier: Int) -> SceneError? {
        let cache: PhotonSceneCache = PhotonSceneCache(level: level)
        do throws(SceneError) {
            _ = try cache.snapshot(setting: setting, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The compile refusal against an explicit budget, or nil when it succeeds.
    static func budgetRefusal(_ level: Level, _ setting: PhotonSetting, budget: FamilyBudget) -> SceneError? {
        do throws(SceneError) {
            _ = try Compiler.compile(level, setting: setting, tier: 0, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The compiled snapshot, or nil with its error added to `box`.
    static func compiled(_ level: Level, _ setting: PhotonSetting, tier: Int, into box: LineBox) -> Snapshot? {
        do throws(SceneError) {
            return try Compiler.compile(level, setting: setting, tier: tier)
        } catch {
            box.add("\(level.id) \(setting.line) tier \(tier): \(error)")
            return nil
        }
    }

    /// The drawn chain of `drawnChain`, or nil with its error added to `lines`.
    static func drawn(_ level: Level, _ setting: PhotonSetting, beam: Int,
                      into lines: inout [String]) -> PhotonDrawnChain? {
        do throws(SceneError) {
            return try Compiler.drawnChain(level, setting, beam: beam)
        } catch {
            lines.append("\(level.id) \(setting.line) beam \(beam): drawnChain \(error)")
            return nil
        }
    }

    /// The prism keys (k, direction) over `settings`.
    static func prismKeys(_ settings: [PhotonSetting]) -> Int {
        var keys: Set<Int> = []
        for setting in settings {
            for (k, d) in setting.directions.enumerated() { keys.insert(k * 6 + d) }
        }
        return keys.count
    }

    // MARK: Counts written again from the spec

    /// A vertex and triangle count.
    struct Count: Sendable, Equatable {
        let v: Int
        let t: Int
        static func + (a: Count, b: Count) -> Count { Count(v: a.v + b.v, t: a.t + b.t) }
        static func * (k: Int, a: Count) -> Count { Count(v: k * a.v, t: k * a.t) }
    }

    /// The shared builders' counts (spec §Clarifications).
    static func prismCount(_ p: Int) -> Count { Count(v: 6 * p, t: 4 * p - 4) }
    static func sphereCount(_ s: Int) -> Count { Count(v: 4 * s * s + 1, t: 8 * s * s - 4 * s) }
    static func cubeCount(_ b: Int) -> Count {
        Count(v: 6 * (2 * b + 2) * (2 * b + 2) - 4, t: 12 * (2 * b + 1) * (2 * b + 1))
    }
    static func tubeCount(points m: Int, sides n: Int) -> Count { Count(v: (m + 2) * (n + 1), t: 2 * n * m) }
    static func ringCount(sectors s: Int, steps a: Int) -> Count { Count(v: 6 * s * (2 * a + 2), t: s * (8 * a + 4)) }

    /// A hue badge: the glyph's flat prism and `marks` spheres of the row's sphere segments.
    static func badgeCount(_ hue: Int, row: Int) -> Count {
        let glyph: HueGlyph = HueStep(wrapping: hue).glyph
        return prismCount(glyphPoints[glyph.shape]) + glyph.marks * sphereCount(detailRows[row][2])
    }

    /// One expected part: its key and counts.
    struct PartCount: Sendable {
        let key: String
        let count: Count
    }

    /// The expected parts of a scene at detail row `row` (spec clarification 2): keys in order with the builders'
    /// counts (the model's `scene.part_counts`).
    static func expectedParts(_ level: Level, _ truth: SceneTruth, row: Int) -> [PartCount] {
        let d: [Int] = detailRows[row]
        var parts: [PartCount] = [PartCount(key: "ground 0", count: prismCount(4))]
        if !level.leafCells.isEmpty {
            parts.append(PartCount(key: "foliage 0", count: level.leafCells.count * prismCount(10)))
        }
        var emitters: Count = Count(v: 0, t: 0)
        for hue in level.emitterHues { emitters = emitters + cubeCount(d[1]) + badgeCount(hue, row: row) }
        parts.append(PartCount(key: "emitters 0", count: emitters))
        for k in 0..<level.prismCells.count {
            let mark: Count = level.pinned.contains(k) ? cubeCount(d[1]) : sphereCount(d[2])
            parts.append(PartCount(key: "prism \(k)", count: prismCount(3) + mark))
        }
        var fruits: Count = Count(v: 0, t: 0)
        for hue in level.fruitHues { fruits = fruits + sphereCount(3) + badgeCount(hue, row: row) }
        parts.append(PartCount(key: "fruits 0", count: fruits))
        for e in 0..<level.emitterCells.count {
            let bends: Int = e < truth.chains.count ? truth.chains[e].bends.count : 0
            parts.append(PartCount(key: "beam \(e)", count: tubeCount(points: 2 + bends * (d[4] + 1), sides: d[3])))
        }
        var reached: Int = 0
        for state in truth.states where state != "d" { reached += 1 }
        if reached > 0 {
            parts.append(PartCount(key: "flares 0", count: reached * ringCount(sectors: 6, steps: d[5])))
        }
        return parts
    }

    // MARK: The drawn chain written again (research D4, the model's scene.chain)

    /// The drawn chain of one beam, walked geometrically: legs from the emitter (then each bent prism) to the first
    /// object along the axis, or to the last inside cell; stop at the first leg whose undirected key repeats.
    struct ModelChain: Sendable, Equatable {
        /// The prisms bent at, in order.
        var bends: [Int] = []
        /// The incoming and outgoing axis of every bend.
        var bendAxes: [[Int]] = []
        /// The start cell, axis and end cell of every drawn leg.
        var legFrom: [GridPoint] = []
        var legAxis: [Int] = []
        var legEnd: [GridPoint] = []
        /// "object", "out" or "repeat".
        var endKind: String = ""
        /// The stop cell (the object, the last inside cell or the reversing prism) and the incoming axis.
        var endCell: GridPoint = GridPoint(x: 0, y: 0, z: 0)
        var endAxis: Int = 0
        /// The prism index of a repeat stop, else −1.
        var repeatPrism: Int = -1
        /// The cells the drawn legs cover (each leg's start excluded).
        var cells: Set<GridPoint> = []
    }

    /// The first object along axis `d` from `from`: (its cell, the object) or (the last inside cell, nil).
    static func nextStop(_ level: Level, _ from: GridPoint, _ d: Int) -> (cell: GridPoint, object: PhotonObject?) {
        var c: GridPoint = from
        for _ in 0..<8 {
            let n: GridPoint = step(c, d)
            if !inside(level, n) { return (c, nil) }
            if let object = level.object(at: n) { return (n, object) }
            c = n
        }
        return (c, nil)
    }

    /// The undirected key of a leg: the unordered pair of its end cells, or ("out", start, axis).
    static func legKey(_ a: GridPoint, _ b: GridPoint, _ d: Int, out: Bool) -> String {
        if out { return "out \(text(a)) \(d)" }
        let first: String = text(a)
        let second: String = text(b)
        return first < second ? "\(first)|\(second)" : "\(second)|\(first)"
    }

    /// The drawn chain of beam `e` at `setting`.
    static func modelChain(_ level: Level, _ setting: PhotonSetting, emitter e: Int) -> ModelChain {
        var chain: ModelChain = ModelChain()
        var a: GridPoint = point(level.emitterCells[e])
        var d: Int = axisIndex(level.emitterDirections[e])
        var drawn: Set<String> = []
        for _ in 0..<64 {
            let stop: (cell: GridPoint, object: PhotonObject?) = nextStop(level, a, d)
            let out: Bool = stop.object == nil
            drawn.insert(legKey(a, stop.cell, d, out: out))
            chain.legFrom.append(a)
            chain.legAxis.append(d)
            chain.legEnd.append(stop.cell)
            var c: GridPoint = a
            while c != stop.cell {
                c = step(c, d)
                chain.cells.insert(c)
            }
            chain.endCell = stop.cell
            chain.endAxis = d
            guard let object = stop.object else {
                chain.endKind = "out"
                return chain
            }
            guard case let .prism(k) = object else {
                chain.endKind = "object"
                return chain
            }
            let nd: Int = k < setting.directions.count ? axisIndex(setting.directions[k]) : 0
            let next: (cell: GridPoint, object: PhotonObject?) = nextStop(level, stop.cell, nd)
            if drawn.contains(legKey(stop.cell, next.cell, nd, out: next.object == nil)) {
                chain.endKind = "repeat"
                chain.repeatPrism = k
                return chain
            }
            chain.bends.append(k)
            chain.bendAxes.append([d, nd])
            a = stop.cell
            d = nd
        }
        return chain
    }

    /// The tube points of a drawn chain at `elbow` samples (research D4): S, per bend P − 0.30 a, the K − 1 Bézier
    /// samples, P + 0.30 b, then the end face B − 0.30 c or last cell + 0.50 c.
    static func modelPoints(_ level: Level, _ chain: ModelChain, emitter e: Int, elbow: Int) -> [Vec3] {
        let start: Vec3 = centre(level, point(level.emitterCells[e]))
        var points: [Vec3] = [start + worldAxes[axisIndex(level.emitterDirections[e])] * 0.30]
        for (position, k) in chain.bends.enumerated() {
            let c: Vec3 = centre(level, point(level.prismCells[k]))
            let a: Vec3 = worldAxes[chain.bendAxes[position][0]]
            let b: Vec3 = worldAxes[chain.bendAxes[position][1]]
            let b0: Vec3 = c - a * 0.30
            let b1: Vec3 = c - a * 0.10
            let b2: Vec3 = c + b * 0.10
            let b3: Vec3 = c + b * 0.30
            points.append(b0)
            if let curve = try? CubicBezierChain(points: [b0, b1, b2, b3], closed: false) {
                for q in 1..<max(elbow, 1) { points.append(curve.position(segment: 0, t: Double(q) / Double(elbow))) }
            }
            points.append(b3)
        }
        let end: Vec3 = centre(level, chain.endCell)
        if chain.endKind == "out" {
            points.append(end + worldAxes[chain.endAxis] * 0.50)
        } else {
            points.append(end - worldAxes[chain.endAxis] * 0.30)
        }
        return points
    }

    // MARK: Records written again (research D3)

    /// The field facts of one (level, setting), computed once and used on every tier.
    struct SceneTruth: Sendable {
        /// The field readout.
        let readout: PhotonReadout
        /// The drawn chain of every beam.
        let chains: [ModelChain]
        /// "<kind> <index>" of every expected part, in order.
        let keys: [String]
        /// The records of every expected part, in order.
        let records: [String]
        /// `judge(level, setting).canonicalText`.
        let judgement: String
        /// The state letter of every fruit: r ripe, d dark, b bruised.
        let states: [String]
        /// The beams' prism entries per prism (path cells equal to the prism's cell).
        let entries: [Int]
    }

    /// The state letter of a fruit.
    static func letter(_ state: FruitState) -> String {
        switch state {
        case .ripe: return "r"
        case .dark: return "d"
        case .bruised: return "b"
        }
    }

    /// The truth of `setting` on `level`: readout, chains and the records text of research D3.
    static func truth(_ level: Level, _ setting: PhotonSetting) -> SceneTruth {
        let shown: PhotonReadout = Field.readout(level, setting)
        var chains: [ModelChain] = []
        for e in 0..<level.emitterCells.count { chains.append(modelChain(level, setting, emitter: e)) }
        var keys: [String] = ["ground 0"]
        var records: [String] = ["\(level.size[0]),\(level.size[1]),\(level.size[2])"]
        if !level.leafCells.isEmpty {
            var leaves: [String] = []
            for cell in level.leafCells { leaves.append(text(point(cell))) }
            keys.append("foliage 0")
            records.append(leaves.joined(separator: ";"))
        }
        var emitters: [String] = []
        for e in 0..<level.emitterCells.count {
            emitters.append("\(e):\(text(point(level.emitterCells[e]))):d\(level.emitterDirections[e])"
                + "h\(level.emitterHues[e])")
        }
        keys.append("emitters 0")
        records.append(emitters.joined(separator: ";"))
        var entries: [Int] = Array(repeating: 0, count: level.prismCells.count)
        for k in 0..<level.prismCells.count {
            let cell: GridPoint = point(level.prismCells[k])
            for beam in shown.beams { for p in beam.path where p == cell { entries[k] += 1 } }
            let direction: Int = k < setting.directions.count ? setting.directions[k] : -1
            let pin: String = level.pinned.contains(k) ? "#" : ""
            keys.append("prism \(k)")
            records.append("\(text(cell)):d\(direction)s\(level.prismShifts[k])\(pin):\(entries[k])")
        }
        var states: [String] = []
        var fruits: [String] = []
        for (i, fruit) in shown.fruits.enumerated() {
            let state: String = letter(fruit.state)
            states.append(state)
            var arrivals: [String] = []
            for hue in fruit.arrivals { arrivals.append(String(hue.rawValue)) }
            fruits.append("\(i):h\(fruit.target.rawValue)\(state)[\(arrivals.joined(separator: ","))]")
        }
        keys.append("fruits 0")
        records.append(fruits.joined(separator: ";"))
        for (e, beam) in shown.beams.enumerated() {
            var bends: [String] = []
            if e < chains.count { for k in chains[e].bends { bends.append(String(k)) } }
            keys.append("beam \(e)")
            records.append("\(beam.path.count)>\(beam.end.text)h\(beam.finalHue.rawValue):"
                + bends.joined(separator: ","))
        }
        var reached: [String] = []
        for (i, state) in states.enumerated() where state != "d" { reached.append("\(i)\(state)") }
        if !reached.isEmpty {
            keys.append("flares 0")
            records.append(reached.joined(separator: ","))
        }
        return SceneTruth(readout: shown, chains: chains, keys: keys, records: records,
                          judgement: Field.judge(level, setting).canonicalText, states: states, entries: entries)
    }

    /// The records text of research D3 written here from a snapshot's parts and judgement.
    static func recordsText(of snapshot: Snapshot) -> String {
        var text: String = ""
        for part in snapshot.parts { text += "\(part.kind.rawValue) \(part.index) \(part.records)\n" }
        text += "judgement \(snapshot.judgement)\n"
        return text
    }

    /// The scene digest of research D3 written here from a snapshot.
    static func sceneDigest(of snapshot: Snapshot) -> String {
        var text: String = "po-scene 1\n\(snapshot.tier) \(snapshot.detailTier)\n"
        for part in snapshot.parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest) \(part.records)\n"
        }
        text += "judgement \(snapshot.judgement)\n"
        return sha(text)
    }

    // MARK: Shapes written again from the shared builders (spec clarification 2, research D2)

    /// One object of a merged part: its cell centre and its meshes in order.
    struct ObjectMeshes: Sendable {
        let centre: Vec3
        let meshes: [Mesh]
    }

    /// The badge of `hue` above `centre` by `lift`: the glyph's flat prism and its mark spheres.
    static func badgeMeshes(_ centre: Vec3, hue: Int, lift: Double, sphere: Int) throws(MeshError) -> [Mesh] {
        let glyph: HueGlyph = HueStep(wrapping: hue).glyph
        let outline: [Vec2] = try MeshOutline.hueGlyph(glyph, circumradius: 0.16)
        var meshes: [Mesh] = [try Mesh.flatPrism(outline: outline, depth: 0.04, centre: centre + Vec3(0, lift, 0))]
        let half: Double = Double(glyph.marks - 1) / 2
        for m in 0..<glyph.marks {
            let x: Double = centre.x + (Double(m) - half) * 0.09
            let y: Double = centre.y + lift + 0.02 + 0.01 + 0.03
            meshes.append(try Mesh.sphere(centre: Vec3(x, y, centre.z), radius: 0.03, segments: sphere))
        }
        return meshes
    }

    /// The objects of one part kind at detail row `row`, each with its meshes in the part's order.
    static func objectMeshes(_ level: Level, _ truth: SceneTruth, _ setting: PhotonSetting, kind: PhotonPartKind,
                             index: Int, row: Int) throws(MeshError) -> [ObjectMeshes] {
        let d: [Int] = detailRows[row]
        switch kind {
        case .ground:
            let gx: Double = Double(level.size[0]) / 2 + 0.30
            let gz: Double = Double(level.size[1]) / 2 + 0.30
            let outline: [Vec2] = [Vec2(-gx, -gz), Vec2(gx, -gz), Vec2(gx, gz), Vec2(-gx, gz)]
            let ground: Mesh = try Mesh.flatPrism(outline: outline, depth: 0.10, centre: Vec3(0, 0.05, 0))
            return [ObjectMeshes(centre: Vec3(0, 0.05, 0), meshes: [ground])]
        case .foliage:
            var radii: [Double] = []
            for _ in 0..<5 {
                radii.append(0.40)
                radii.append(0.18)
            }
            let outline: [Vec2] = try MeshOutline.polar(radii: radii, samples: 1, from: Double.pi / 2)
            var result: [ObjectMeshes] = []
            for cell in level.leafCells {
                let c: Vec3 = centre(level, point(cell))
                result.append(ObjectMeshes(centre: c, meshes: [try Mesh.flatPrism(outline: outline, depth: 0.30,
                                                                                   centre: c)]))
            }
            return result
        case .emitters:
            var result: [ObjectMeshes] = []
            for e in 0..<level.emitterCells.count {
                let c: Vec3 = centre(level, point(level.emitterCells[e]))
                let box: Mesh = try Mesh.bevelledBox(size: Vec3(0.44, 0.44, 0.44), radius: 0.08, segments: d[1])
                var meshes: [Mesh] = [box.translated(by: c)]
                meshes += try badgeMeshes(c, hue: level.emitterHues[e], lift: 0.27, sphere: d[2])
                result.append(ObjectMeshes(centre: c, meshes: meshes))
            }
            return result
        case .prism:
            let c: Vec3 = centre(level, point(level.prismCells[index]))
            let outline: [Vec2] = try MeshOutline.polar(radii: [0.30, 0.30, 0.30], samples: 1, from: Double.pi / 2)
            let body: Mesh = try Mesh.flatPrism(outline: outline, depth: 0.50, centre: c)
            let direction: Int = axisIndex(setting.directions[index])
            let pointer: Mesh = try Mesh.dialMark(at: c + worldAxes[direction] * 0.40,
                                                  adjustable: !level.pinned.contains(index), radius: 0.07,
                                                  cubeSize: 0.13, cubeBevel: 0.03, sphereSegments: d[2],
                                                  bevelSegments: d[1])
            return [ObjectMeshes(centre: c, meshes: [body, pointer])]
        case .fruits:
            var result: [ObjectMeshes] = []
            for i in 0..<level.fruitCells.count {
                let c: Vec3 = centre(level, point(level.fruitCells[i]))
                var meshes: [Mesh] = [try Mesh.sphere(centre: c, radius: 0.24, segments: 3)]
                meshes += try badgeMeshes(c, hue: level.fruitHues[i], lift: 0.30, sphere: d[2])
                result.append(ObjectMeshes(centre: c, meshes: meshes))
            }
            return result
        case .beam:
            let points: [Vec3] = modelPoints(level, truth.chains[index], emitter: index, elbow: d[4])
            let tube: Mesh = try Mesh.tube(path: points, radius: 0.05, sides: d[3], caps: true, closed: false)
            return [ObjectMeshes(centre: centre(level, point(level.emitterCells[index])), meshes: [tube])]
        case .flares:
            var result: [ObjectMeshes] = []
            for (i, state) in truth.states.enumerated() where state != "d" {
                let c: Vec3 = centre(level, point(level.fruitCells[i]))
                var heights: [Double] = []
                for j in 0..<6 { heights.append(state == "r" || j % 2 == 0 ? 0.14 : 0.05) }
                let crown: Mesh = try Mesh.sectorRing(around: c - Vec3(0, 0.07, 0), inner: 0.30, outer: 0.36,
                                                      heights: heights, share: 0.6, firstSpoke: 0, steps: d[5])
                result.append(ObjectMeshes(centre: c, meshes: [crown]))
            }
            return result
        }
    }

    /// The expected mesh of one part: its objects' meshes merged in order.
    static func expectedMesh(_ level: Level, _ truth: SceneTruth, _ setting: PhotonSetting, kind: PhotonPartKind,
                             index: Int, row: Int) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = []
        for object in try objectMeshes(level, truth, setting, kind: kind, index: index, row: row) {
            meshes += object.meshes
        }
        return try Mesh.merged(meshes)
    }

    /// The first difference between `actual` and `expected`: counts, indices, then positions within 1e-9.
    static func meshMismatch(_ actual: Mesh, _ expected: Mesh) -> String? {
        if actual.positions.count != expected.positions.count || actual.triangleCount != expected.triangleCount {
            return "\(actual.positions.count)/\(actual.triangleCount), expected "
                + "\(expected.positions.count)/\(expected.triangleCount)"
        }
        if actual.indices != expected.indices { return "indices differ" }
        for k in 0..<actual.positions.count where !near(actual.positions[k], expected.positions[k]) {
            return "vertex \(k) at \(actual.positions[k]), expected \(expected.positions[k])"
        }
        return nil
    }

    // MARK: Inspection

    /// Inspects one snapshot against the counts, records, drawn chains and (with `shapes`) the rebuilt shapes.
    static func inspect(_ level: Level, _ truth: SceneTruth, _ snapshot: Snapshot, tier: Int,
                        shapes: Bool) -> PhotonSceneInspection {
        var found: PhotonSceneInspection = PhotonSceneInspection()
        let setting: PhotonSetting = snapshot.setting
        let tag: String = "\(level.id) \(setting.line) tier \(tier)"
        let row: Int = snapshot.detailTier
        guard row >= 0, row < detailRows.count, row >= tier else {
            found.keys.append("\(tag): detail row \(row)")
            return found
        }
        if snapshot.tier != tier { found.keys.append("\(tag): tier echo \(snapshot.tier)") }
        if snapshot.levelFingerprint != level.fingerprint { found.keys.append("\(tag): level fingerprint") }
        let expected: [PartCount] = expectedParts(level, truth, row: row)
        var expectedKeys: [String] = []
        for item in expected { expectedKeys.append(item.key) }
        let keys: [String] = partKeys(snapshot)
        if keys != expectedKeys { found.keys.append("\(tag): parts \(keys), expected \(expectedKeys)") }
        if keys.count > 17 { found.keys.append("\(tag): \(keys.count) parts") }
        var total: Int = 0
        for (position, part) in snapshot.parts.enumerated() {
            total += part.mesh.positions.count
            if part.role != role(part.kind) { found.keys.append("\(tag): \(keys[position]) role \(part.role)") }
            if position < expected.count && keys[position] == expected[position].key {
                let want: Count = expected[position].count
                let got: Count = Count(v: part.mesh.positions.count, t: part.mesh.triangleCount)
                if got != want {
                    found.keys.append("\(tag): \(keys[position]) \(got.v)/\(got.t), expected \(want.v)/\(want.t)")
                }
            }
        }
        if snapshot.vertexCount != total {
            found.keys.append("\(tag): vertexCount \(snapshot.vertexCount) vs \(total)")
        }
        if snapshot.drawCalls != snapshot.parts.count {
            found.keys.append("\(tag): drawCalls \(snapshot.drawCalls) vs \(snapshot.parts.count) parts")
        }
        found.records += recordMismatches(level, truth, snapshot, tag: tag)
        found.beams += chainMismatches(level, truth, setting, row: row, tag: tag)
        if shapes && keys == expectedKeys {
            for part in snapshot.parts {
                let problem: String?
                do throws(MeshError) {
                    let want: Mesh = try expectedMesh(level, truth, setting, kind: part.kind, index: part.index,
                                                      row: row)
                    problem = meshMismatch(part.mesh, want)
                } catch {
                    problem = "rebuild \(error)"
                }
                guard let problem else { continue }
                let line: String = "\(tag): \(part.kind.rawValue) \(part.index) \(problem)"
                switch part.kind {
                case .ground: found.ground.append(line)
                case .foliage: found.foliage.append(line)
                case .emitters: found.emitters.append(line)
                case .prism: found.prisms.append(line)
                case .fruits: found.fruits.append(line)
                case .beam: found.beams.append(line)
                case .flares: found.flares.append(line)
                }
            }
        }
        found.bounds += boundsMismatches(snapshot, tag: tag)
        return found
    }

    /// The records against the truth: part records, structured records and their texts, judgement, records digest.
    static func recordMismatches(_ level: Level, _ truth: SceneTruth, _ snapshot: Snapshot,
                                 tag: String) -> [String] {
        var lines: [String] = []
        var byKey: [String: String] = [:]
        for (position, key) in truth.keys.enumerated() { byKey[key] = truth.records[position] }
        for part in snapshot.parts {
            let key: String = "\(part.kind.rawValue) \(part.index)"
            if byKey[key] != part.records {
                lines.append("\(tag): \(key) records \(part.records), expected \(byKey[key] ?? "none")")
            }
        }
        if snapshot.judgement != truth.judgement {
            lines.append("\(tag): judgement \(snapshot.judgement), expected \(truth.judgement)")
        }
        let shown: PhotonReadout = truth.readout
        if snapshot.beams.count != shown.beams.count {
            lines.append("\(tag): \(snapshot.beams.count) beam records")
        } else {
            for (e, record) in snapshot.beams.enumerated() {
                let beam: BeamReadout = shown.beams[e]
                let bends: [Int] = e < truth.chains.count ? truth.chains[e].bends : []
                let same: Bool = record.emitter == e && record.cells == beam.path.count && record.end == beam.end
                    && record.finalHue == beam.finalHue.rawValue && record.bends == bends
                if !same { lines.append("\(tag): beam record \(e) \(record.text)") }
                if let part = part(snapshot, .beam, e), part.records != record.text {
                    lines.append("\(tag): beam \(e) text \(record.text)")
                }
            }
        }
        if snapshot.prisms.count != level.prismCells.count {
            lines.append("\(tag): \(snapshot.prisms.count) prism records")
        } else {
            for (k, record) in snapshot.prisms.enumerated() {
                let same: Bool = record.prism == k && record.cell == point(level.prismCells[k])
                    && record.direction == snapshot.setting.directions[k] && record.shift == level.prismShifts[k]
                    && record.pinned == level.pinned.contains(k) && record.entries == truth.entries[k]
                if !same { lines.append("\(tag): prism record \(k) \(record.text)") }
                if let part = part(snapshot, .prism, k), part.records != record.text {
                    lines.append("\(tag): prism \(k) text \(record.text)")
                }
            }
        }
        if snapshot.fruits.count != shown.fruits.count {
            lines.append("\(tag): \(snapshot.fruits.count) fruit records")
        } else {
            var texts: [String] = []
            for (i, record) in snapshot.fruits.enumerated() {
                let fruit: FruitReadout = shown.fruits[i]
                var arrivals: [Int] = []
                for hue in fruit.arrivals { arrivals.append(hue.rawValue) }
                let same: Bool = record.fruit == i && record.target == fruit.target.rawValue
                    && record.state == fruit.state && record.arrivals == arrivals
                if !same { lines.append("\(tag): fruit record \(i) \(record.text)") }
                texts.append(record.text)
            }
            if let part = part(snapshot, .fruits, 0), part.records != texts.joined(separator: ";") {
                lines.append("\(tag): fruit texts \(texts)")
            }
        }
        let text: String = recordsText(of: snapshot)
        if snapshot.recordsText != text { lines.append("\(tag): recordsText differs from research D3's definition") }
        if snapshot.recordsDigest != sha(text) { lines.append("\(tag): recordsDigest differs from research D3") }
        return lines
    }

    /// The compiler's drawn chains and tube points against the chains and points written here.
    static func chainMismatches(_ level: Level, _ truth: SceneTruth, _ setting: PhotonSetting, row: Int,
                                tag: String) -> [String] {
        var lines: [String] = []
        let detail: PhotonSceneDetail = PhotonSceneDetail.table[row]
        for e in 0..<min(level.emitterCells.count, truth.chains.count) {
            let model: ModelChain = truth.chains[e]
            guard let chain = drawn(level, setting, beam: e, into: &lines) else { continue }
            lines += chainDifferences(level, model, chain, tag: "\(tag) beam \(e)")
            let points: [Vec3] = Compiler.tubePoints(level, setting, chain: chain, detail: detail)
            let want: [Vec3] = modelPoints(level, model, emitter: e, elbow: detailRows[row][4])
            if points.count != want.count {
                lines.append("\(tag) beam \(e): \(points.count) tube points, expected \(want.count)")
            } else {
                for k in 0..<points.count where !near(points[k], want[k]) {
                    lines.append("\(tag) beam \(e): point \(k) \(points[k]), expected \(want[k])")
                    break
                }
            }
        }
        return lines
    }

    /// The differences between the compiler's chain and the chain written here: bends, legs, stop.
    static func chainDifferences(_ level: Level, _ model: ModelChain, _ chain: PhotonDrawnChain,
                                 tag: String) -> [String] {
        var lines: [String] = []
        if chain.bends != model.bends { lines.append("\(tag): bends \(chain.bends), expected \(model.bends)") }
        if chain.legs.count != model.legFrom.count {
            lines.append("\(tag): \(chain.legs.count) legs, expected \(model.legFrom.count)")
        } else {
            for (k, leg) in chain.legs.enumerated() {
                if leg.from != model.legFrom[k] || leg.axis.rawValue != model.legAxis[k] {
                    lines.append("\(tag): leg \(k) from \(leg.from) along \(leg.axis)")
                }
                if let to = leg.to, to != model.legEnd[k] { lines.append("\(tag): leg \(k) to \(to)") }
            }
        }
        switch chain.stop {
        case let .object(cell):
            if model.endKind != "object" || cell != model.endCell { lines.append("\(tag): stop object \(cell)") }
        case let .out(cell, axis):
            if model.endKind != "out" || cell != model.endCell || axis.rawValue != model.endAxis {
                lines.append("\(tag): stop out \(cell) \(axis)")
            }
        case let .repeat(prism):
            if model.endKind != "repeat" || prism != model.repeatPrism { lines.append("\(tag): stop repeat \(prism)") }
        }
        return lines
    }

    /// The bounds against `MeshBounds.sphere(enclosing:)` and the camera against its authored framing.
    static func boundsMismatches(_ snapshot: Snapshot, tag: String) -> [String] {
        var meshes: [Mesh] = []
        for part in snapshot.parts { meshes.append(part.mesh) }
        let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
        var lines: [String] = []
        if !near(snapshot.boundsCentre, sphere.centre) || !near(snapshot.boundsRadius, sphere.radius) {
            lines.append("\(tag): bounds \(snapshot.boundsCentre) \(snapshot.boundsRadius)")
        }
        let framing: OrbitCamera = SphereFraming.authoredCamera(centre: snapshot.boundsCentre,
                                                                radius: snapshot.boundsRadius)
        if Compiler.camera(snapshot) != framing { lines.append("\(tag): the camera does not frame the bounds") }
        return lines
    }

    /// The farthest reach (per axis) of each object of `part` from its cell centre, using the object vertex counts
    /// written here to cut the merged positions.
    static func reaches(_ level: Level, _ truth: SceneTruth, _ setting: PhotonSetting, _ part: PhotonScenePart,
                        row: Int) throws(MeshError) -> [Double] {
        var result: [Double] = []
        var offset: Int = 0
        for object in try objectMeshes(level, truth, setting, kind: part.kind, index: part.index, row: row) {
            var count: Int = 0
            for mesh in object.meshes { count += mesh.positions.count }
            var reach: Double = 0
            let end: Int = min(offset + count, part.mesh.positions.count)
            for k in offset..<max(end, offset) {
                let p: Vec3 = part.mesh.positions[k]
                reach = max(reach, abs(p.x - object.centre.x), abs(p.y - object.centre.y),
                            abs(p.z - object.centre.z))
            }
            result.append(reach)
            offset += count
        }
        return result
    }

    // MARK: T-R03G1704-011 — every orchard becomes a scene (US1)

    /// The counts digest lines over the 200 curriculum scenes from the sweep (research D3).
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

    /// The concatenated records texts of the 200 curriculum scenes, start before target (research D3).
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
        let rows: [PhotonSweepRow] = Self.sweep
        #expect(rows.count == 800)
        var failures: [String] = []
        for row in rows where row.failure != nil || row.detailRow != row.tier {
            failures.append("\(row.id) \(row.label) tier \(row.tier): \(row.failure ?? "detail row \(row.detailRow)")")
        }
        #expect(failures.isEmpty, "\(failures.count) failures: \(failures.prefix(3))")
        let keys: [String] = Self.sweepLines { (found: PhotonSceneInspection) -> [String] in found.keys }
        #expect(keys.isEmpty, "\(keys.count) part, count or role mismatches: \(keys.prefix(3))")
        var sums: [Int] = [0, 0, 0, 0]
        var largest: [(Int, String)] = [(0, ""), (0, ""), (0, ""), (0, "")]
        var least: [(Int, String)] = [(Int.max, ""), (Int.max, ""), (Int.max, ""), (Int.max, "")]
        var fewest: Int = Int.max
        var most: Int = 0
        for index in 0..<all.count {
            for which in 0..<2 {
                guard let four = Self.rows(entry: index, which: which) else { continue }
                fewest = min(fewest, four[0].kinds.count)
                most = max(most, four[0].kinds.count)
                for tier in 0...3 {
                    let row: PhotonSweepRow = four[tier]
                    sums[tier] += row.vertexCount
                    let label: String = "\(row.id) \(row.label)"
                    if row.vertexCount > largest[tier].0 { largest[tier] = (row.vertexCount, label) }
                    if row.vertexCount < least[tier].0 { least[tier] = (row.vertexCount, label) }
                }
            }
        }
        let lines: String = Self.countLines()
        #expect(lines.hasPrefix("po-001 start g,e,p0,f,b0 1375 2232 943 1448 727 1048 439 552\n"), "first count line")
        #expect(Self.sha(lines) == "ee5a696d069926ee76c1df2097f586f094ff0c5f9b6225dcc95e83bd73bfead4",
                "counts digest (research D3)")
        #expect(sums == [656_410, 445_354, 370_506, 223_642], "row sums \(sums)")
        let largestCounts: [Int] = [7_486, 5_026, 4_294, 2_554]
        let leastCounts: [Int] = [974, 666, 550, 338]
        for tier in 0...3 {
            #expect(largest[tier].0 == largestCounts[tier] && largest[tier].1 == "po-092 target",
                    "largest at row \(tier): \(largest[tier])")
            #expect(least[tier].0 == leastCounts[tier] && least[tier].1 == "po-018 start",
                    "least at row \(tier): \(least[tier])")
        }
        #expect(fewest == 5 && most == 16, "5 … 16 parts: \(fewest) … \(most)")
        if let po092 = Self.rows(entry: 91, which: 1), let po018 = Self.rows(entry: 17, which: 0) {
            #expect(po092[0].kinds.count == 16 && po018[0].kinds.count == 5, "po-092 16 parts, po-018 5 parts")
            #expect(po092[0].triangleCount == 10_860 && po018[0].triangleCount == 1_516)
        }
    }

    @Test func layoutIsTheFixedLattice() throws {
        #expect(Compiler.cellPitch == 1.0 && Compiler.layerLift == 0.70)
        #expect(Compiler.groundMargin == 0.30 && Compiler.groundThickness == 0.10)
        for axis in LatticeAxis.allCases {
            #expect(Compiler.axisVector(axis) == Self.worldAxes[axis.rawValue], "axis \(axis.rawValue)")
        }
        var levels: [Level] = []
        for entry in try Self.entries() { levels.append(entry.level) }
        levels.append(try Fixtures.fxSmall())
        levels.append(try Fixtures.cxLoop())
        levels.append(try Fixtures.cube())
        var wrongCells: [String] = []
        var cells: Int = 0
        for level in levels {
            for x in 0..<level.size[0] {
                for y in 0..<level.size[1] {
                    for z in 0..<level.size[2] {
                        let cell: GridPoint = GridPoint(x: x, y: y, z: z)
                        cells += 1
                        let actual: Vec3 = Compiler.cellCentre(level, cell)
                        if !Self.near(actual, Self.centre(level, cell)) { wrongCells.append("\(level.id) \(cell)") }
                    }
                }
            }
        }
        #expect(wrongCells.isEmpty, "\(wrongCells.count): \(wrongCells.prefix(3))")
        // The model's curriculum sizes (3x3x1:6 … 5x5x1:14) hold 2,557 cells; fx-small 24, cx-loop 8, cube 64.
        #expect(cells == 2_653, "every cell of every level: \(cells)")
        // The box (FR-002): lowest y exactly 0, |x| ≤ s_x ÷ 2 + 0.30, |z| ≤ s_y ÷ 2 + 0.30 (the ground's rectangle);
        // highest y ≤ 3.25 over the curriculum scenes (the model's bound; the 4-layer cube fixture rises higher).
        var extremes: [(id: String, sx: Int, sy: Int, lo: Vec3, hi: Vec3)] = []
        let all: [Entry] = try Self.entries()
        for row in Self.sweep where row.failure == nil && row.entryIndex >= 0 && row.entryIndex < all.count {
            let level: Level = all[row.entryIndex].level
            extremes.append((row.id, level.size[0], level.size[1], row.lowest, row.highest))
        }
        let fixtureLevels: [Level] = [try Fixtures.fxSmall(), try Fixtures.cxLoop(), try Fixtures.cube()]
        for level in fixtureLevels {
            let found: PhotonSweepRow = Self.row(level, setting: level.startSetting, label: "start", entryIndex: -1,
                                                 tier: 0, shapes: false)
            extremes.append((level.id, level.size[0], level.size[1], found.lowest, found.highest))
        }
        var outside: [String] = []
        for item in extremes {
            let gx: Double = Double(item.sx) / 2 + 0.30
            let gz: Double = Double(item.sy) / 2 + 0.30
            let x: Double = max(abs(item.lo.x), abs(item.hi.x))
            let z: Double = max(abs(item.lo.z), abs(item.hi.z))
            if item.lo.y != 0 || x > gx + Self.tolerance || z > gz + Self.tolerance
                || !Self.near(x, gx) || !Self.near(z, gz)
                || (item.id.hasPrefix("po-") && item.hi.y > 3.25 + Self.printed) {
                outside.append("\(item.id): x \(x) z \(z) y \(item.lo.y) … \(item.hi.y)")
            }
        }
        #expect(outside.isEmpty, "\(outside.count) outside the box: \(outside.prefix(3))")
        #expect(extremes.count == 803)
        // The rules bound is not a level (synthetic placements of contract §3): its positions are finite.
        for row in 0...3 {
            var finite: Bool = true
            for part in try Compiler.rulesBoundParts(row: row) {
                for p in part.mesh.positions where !p.isFinite { finite = false }
            }
            #expect(finite, "rules bound row \(row) positions are finite")
        }
        // The five stills' boxes (research D1; model micrometres): x, y, z extremes at the target, tier 0.
        let boxes: [[Double]] = [[1.8, 1.09, 1.8], [2.3, 1.09, 1.8], [2.8, 1.165, 2.8], [2.3, 2.09, 1.8],
                                 [2.8, 3.09, 2.3]]
        for (position, index) in Self.pinnedIndices.enumerated() {
            guard let four = Self.rows(entry: index, which: 1) else { continue }
            let row: PhotonSweepRow = four[0]
            let box: [Double] = boxes[position]
            let same: Bool = Self.near(row.lowest.x, -box[0], Self.printed) && Self.near(row.highest.x, box[0],
                                                                                          Self.printed)
                && row.lowest.y == 0 && Self.near(row.highest.y, box[1], Self.printed)
                && Self.near(row.lowest.z, -box[2], Self.printed) && Self.near(row.highest.z, box[2], Self.printed)
            #expect(same, "\(row.id) box \(row.lowest) … \(row.highest)")
        }
        // Every object shape lies within 0.47 of its cell centre (the five stills and the three fixtures, row 0).
        var cases: [(level: Level, setting: PhotonSetting)] = []
        for index in Self.pinnedIndices where index < all.count { cases.append((all[index].level, all[index].target)) }
        for level in fixtureLevels { cases.append((level, level.startSetting)) }
        var far: [String] = []
        var widest: Double = 0
        for item in cases {
            let snapshot: Snapshot = try Compiler.compile(item.level, setting: item.setting, tier: 0)
            let truth: SceneTruth = Self.truth(item.level, item.setting)
            for part in snapshot.parts where part.kind != .ground && part.kind != .beam {
                for reach in try Self.reaches(item.level, truth, item.setting, part, row: 0) {
                    widest = max(widest, reach)
                    if reach > 0.47 + Self.tolerance { far.append("\(item.level.id) \(part.kind) \(reach)") }
                }
            }
        }
        #expect(far.isEmpty, "\(far.prefix(3))")
        #expect(Self.near(widest, 0.47), "the widest reach is a pointer's outer edge, 0.47: \(widest)")
    }

    @Test func groundAndFoliageFollowTheLevel() throws {
        let all: [Entry] = try Self.entries()
        let shapes: [String] = Self.sweepLines { (found: PhotonSceneInspection) -> [String] in
            found.ground + found.foliage
        }
        #expect(shapes.isEmpty, "\(shapes.count) ground or foliage shape mismatches: \(shapes.prefix(3))")
        var wrong: [String] = []
        var withLeaves: Int = 0
        for row in Self.sweep where row.failure == nil && row.entryIndex >= 0 && row.entryIndex < all.count {
            let level: Level = all[row.entryIndex].level
            let size: String = "\(level.size[0]),\(level.size[1]),\(level.size[2])"
            if row.kinds.first != .ground || row.vertices.first != 24 || row.triangles.first != 12
                || row.records.first != size {
                wrong.append("\(row.id) \(row.label) tier \(row.tier): ground")
            }
            let leaves: Int = level.leafCells.count
            let hasFoliage: Bool = row.kinds.count > 1 && row.kinds[1] == .foliage
            if hasFoliage != (leaves > 0) { wrong.append("\(row.id): foliage present \(hasFoliage)") }
            if hasFoliage {
                var cells: [String] = []
                for cell in level.leafCells { cells.append(Self.text(Self.point(cell))) }
                if row.vertices[1] != 60 * leaves || row.triangles[1] != 36 * leaves
                    || row.records[1] != cells.joined(separator: ";") {
                    wrong.append("\(row.id) \(row.label) tier \(row.tier): foliage")
                }
            }
            if row.tier == 0 && row.label == "start" && leaves > 0 { withLeaves += 1 }
        }
        #expect(wrong.isEmpty, "\(wrong.count): \(wrong.prefix(3))")
        #expect(withLeaves == 56, "56 levels hold leaves: \(withLeaves)")
    }

    @Test func emittersShowLanternsAndBadges() throws {
        let shapes: [String] = Self.sweepLines { (found: PhotonSceneInspection) -> [String] in found.emitters }
        #expect(shapes.isEmpty, "\(shapes.count) emitter shape mismatches: \(shapes.prefix(3))")
        // po-001 at its target, row 0: one emitter at (1, 1, 0) facing −y (d4), hue 7: lantern 380 / 588, a square
        // badge (hue 7: shape 2, 2 marks) 24 / 12 and two mark spheres 145 / 264 each, records `0:1,1,0:d4h7`.
        guard let entry = try Self.entry("po-001") else {
            Issue.record("po-001 missing")
            return
        }
        let snapshot: Snapshot = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
        guard let emitters = Self.part(snapshot, .emitters, 0) else {
            Issue.record("no emitters part")
            return
        }
        #expect(emitters.records == "0:1,1,0:d4h7")
        #expect(emitters.mesh.positions.count == 380 + 24 + 2 * 145 && emitters.mesh.triangleCount == 588 + 12 + 528)
        let c: Vec3 = Self.centre(entry.level, GridPoint(x: 1, y: 1, z: 0))
        let lantern: ArraySlice<Vec3> = emitters.mesh.positions[0..<380]
        var lo: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
        var hi: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
        for p in lantern {
            lo = Vec3(min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z))
            hi = Vec3(max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z))
        }
        #expect(Self.near(lo, c - Vec3(0.22, 0.22, 0.22)) && Self.near(hi, c + Vec3(0.22, 0.22, 0.22)),
                "the lantern is the 0.44 cube on the cell centre")
        // The marks: centres at x = c.x + (m − 0.5) · 0.09, y = c.y + 0.33 (sphere poles at ± 0.03 in y).
        var markTops: [Double] = []
        for m in 0..<2 {
            let first: Int = 380 + 24 + m * 145
            var top: Vec3 = Vec3(0, -Double.infinity, 0)
            var bottom: Double = Double.infinity
            var xs: Double = 0
            for p in emitters.mesh.positions[first..<(first + 145)] {
                if p.y > top.y { top = p }
                bottom = min(bottom, p.y)
                xs += p.x
            }
            markTops.append(top.y)
            let expectedX: Double = c.x + (Double(m) - 0.5) * 0.09
            #expect(Self.near(top.x, expectedX) && Self.near(top.z, c.z), "mark \(m) pole above its centre")
            #expect(Self.near(top.y, c.y + 0.36) && Self.near(bottom, c.y + 0.30), "mark \(m) height")
        }
        #expect(markTops.count == 2)
    }

    @Test func prismsShowTheirPointers() throws {
        let shapes: [String] = Self.sweepLines { (found: PhotonSceneInspection) -> [String] in found.prisms }
        #expect(shapes.isEmpty, "\(shapes.count) prism shape mismatches: \(shapes.prefix(3))")
        let all: [Entry] = try Self.entries()
        var pinned: Int = 0
        var turnable: Int = 0
        var wrong: [String] = []
        for index in 0..<all.count {
            let level: Level = all[index].level
            guard let four = Self.rows(entry: index, which: 0) else { continue }
            let row: PhotonSweepRow = four[0]
            for (position, kind) in row.kinds.enumerated() where kind == .prism {
                let k: Int = row.indices[position]
                let isPinned: Bool = level.pinned.contains(k)
                let want: Int = isPinned ? 18 + 380 : 18 + 145
                let wantT: Int = isPinned ? 8 + 588 : 8 + 264
                if row.vertices[position] != want || row.triangles[position] != wantT { wrong.append("\(row.id) \(k)") }
                if isPinned { pinned += 1 } else { turnable += 1 }
                if row.records[position].contains("#") != isPinned { wrong.append("\(row.id) \(k) pin mark") }
            }
        }
        #expect(wrong.isEmpty, "\(wrong.prefix(3))")
        #expect(pinned == 155 && turnable == 180, "155 pinned and 180 turnable prisms: \(pinned), \(turnable)")
        // The pointer of po-041's pinned prism 2 at the target (direction 2, +z): a cube centred 0.40 above the cell.
        guard let entry = try Self.entry("po-041") else {
            Issue.record("po-041 missing")
            return
        }
        let snapshot: Snapshot = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
        if let prism = Self.part(snapshot, .prism, 2) {
            #expect(prism.records == "1,3,0:d2s6#:0")
            let c: Vec3 = Self.centre(entry.level, GridPoint(x: 1, y: 3, z: 0))
            var lo: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
            var hi: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
            for p in prism.mesh.positions[18...] {
                lo = Vec3(min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z))
                hi = Vec3(max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z))
            }
            let pointer: Vec3 = c + Vec3(0, 0.40, 0)
            #expect(Self.near(lo, pointer - Vec3(0.065, 0.065, 0.065)) && Self.near(hi, pointer + Vec3(0.065, 0.065,
                                                                                                         0.065)),
                    "the cube pointer: \(lo) … \(hi)")
        } else {
            Issue.record("po-041 prism 2 missing")
        }
        // research D13: sphere 0.07 and crystal 0.24 radii > 0, ≥ 3 segments on every row; bevels 0.08 < 0.22 and
        // 0.03 < 0.065, so neither the sphere, the dial mark nor the bevel clamp can refuse or change a shape.
        for row in Self.detailRows {
            #expect(row[2] >= 3 && row[1] >= 1 && row[1] <= 16, "segments of row \(row[0])")
        }
        let lanternBevel: Double = 0.08
        let pointerBevel: Double = 0.03
        #expect(lanternBevel < 0.44 / 2 && pointerBevel < 0.13 / 2, "no bevel is clamped")
    }

    @Test func fruitsShowCrystalsAndBadges() throws {
        let shapes: [String] = Self.sweepLines { (found: PhotonSceneInspection) -> [String] in found.fruits }
        #expect(shapes.isEmpty, "\(shapes.count) fruit shape mismatches: \(shapes.prefix(3))")
        guard let entry = try Self.entry("po-001") else {
            Issue.record("po-001 missing")
            return
        }
        // po-001's fruit (target hue 7: a square, 2 marks) at every row: crystal 37 / 60, then the badge.
        for row in 0...3 {
            let snapshot: Snapshot = try Compiler.compile(entry.level, setting: entry.target, tier: row)
            guard let fruits = Self.part(snapshot, .fruits, 0) else {
                Issue.record("no fruits part")
                continue
            }
            let s: Int = Self.detailRows[row][2]
            #expect(fruits.mesh.positions.count == 37 + 24 + 2 * (4 * s * s + 1), "row \(row)")
            #expect(fruits.records == "0:h7r[7]")
            let c: Vec3 = Self.centre(entry.level, Self.point(entry.level.fruitCells[0]))
            var lo: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
            var hi: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
            for p in fruits.mesh.positions[0..<37] {
                lo = Vec3(min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z))
                hi = Vec3(max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z))
            }
            #expect(Self.near(lo.y, c.y - 0.24) && Self.near(hi.y, c.y + 0.24), "the crystal on the cell centre")
            var badgeLo: Double = Double.infinity
            var badgeHi: Double = -Double.infinity
            for p in fruits.mesh.positions[37..<61] {
                badgeLo = min(badgeLo, p.y)
                badgeHi = max(badgeHi, p.y)
            }
            #expect(Self.near(badgeLo, c.y + 0.28) && Self.near(badgeHi, c.y + 0.32), "the badge 0.30 above")
        }
    }

    @Test func badgesShowTheirGlyphs() throws {
        // Every emitter and fruit badge outline is MeshOutline.hueGlyph(HueStep(wrapping: hue).glyph, circumradius:
        // 0.16): the badge prisms of the rebuilt emitters and fruits parts match on every sweep scene at tier 3
        // (inspection) and here on every glyph directly.
        var counts: [Int] = []
        var marks: Set<Int> = []
        for hue in 0..<12 {
            let glyph: HueGlyph = HueStep(wrapping: hue).glyph
            let outline: [Vec2] = try MeshOutline.hueGlyph(glyph, circumradius: 0.16)
            counts.append(outline.count)
            marks.insert(glyph.marks)
            #expect(outline.count == Self.glyphPoints[glyph.shape], "hue \(hue) outline points")
            if let first = outline.first {
                #expect(Self.near(atan2(first.y, first.x), Self.glyphStarts[glyph.shape], 1e-12), "hue \(hue) start")
            }
            for p in outline { #expect(Self.near((p.x * p.x + p.y * p.y).squareRoot(), 0.16), "hue \(hue) radius") }
        }
        #expect(marks == [1, 2, 3])
        #expect(Set(counts) == [12, 3, 4])
        // The lift's refusal cannot fire: the circumradius 0.16 is finite and positive (research D13).
        let circumradius: Double = 0.16
        #expect(circumradius.isFinite && circumradius > 0)
        let all: [Entry] = try Self.entries()
        var badges: Int = 0
        var wrong: [String] = []
        for index in 0..<all.count {
            let level: Level = all[index].level
            guard let four = Self.rows(entry: index, which: 1) else { continue }
            let row: PhotonSweepRow = four[0]
            var want: Int = 0
            for hue in level.emitterHues { want += Self.cubeCount(3).v + Self.badgeCount(hue, row: 0).v }
            badges += level.emitterHues.count + level.fruitHues.count
            if let position = row.kinds.firstIndex(of: .emitters), row.vertices[position] != want {
                wrong.append("\(row.id) emitters \(row.vertices[position]) vs \(want)")
            }
        }
        #expect(wrong.isEmpty, "\(wrong.prefix(3))")
        #expect(badges > 200)
    }

    @Test func beamsFollowTheField() throws {
        let lines: [String] = Self.sweepLines { (found: PhotonSceneInspection) -> [String] in found.beams }
        #expect(lines.isEmpty, "\(lines.count) beam, chain or tube mismatches: \(lines.prefix(3))")
        let all: [Entry] = try Self.entries()
        #expect(Self.witnesses.count == 100)
        var ends: [String: Int] = [:]
        var settings: Int = 0
        var readings: Int = 0
        var twice: Int = 0
        var reversals: [String: Int] = [:]
        var mostBends: Int = 0
        var longest: Int = 0
        var uncovered: [String] = []
        var smallest: Double = Double.infinity
        var differences: [String] = []
        for (index, witness) in Self.witnesses.enumerated() where index < all.count {
            let level: Level = all[index].level
            for setting in witness {
                settings += 1
                for e in 0..<level.emitterCells.count {
                    let beam: BeamReadout = Field.trace(level, setting, emitter: e)
                    readings += 1
                    let key: String = beam.end.isLost ? beam.end.text : "fruit"
                    ends[key, default: 0] += 1
                    longest = max(longest, beam.path.count)
                    if Set(beam.path).count < beam.path.count { twice += 1 }
                    let model: ModelChain = Self.modelChain(level, setting, emitter: e)
                    mostBends = max(mostBends, model.bends.count)
                    if model.endKind == "repeat" { reversals[beam.end.text, default: 0] += 1 }
                    let covered: Set<GridPoint> = model.cells.union([Self.point(level.emitterCells[e])])
                    if !Set(beam.path).isSubset(of: covered) { uncovered.append("\(level.id) \(setting.line) \(e)") }
                    var keys: Set<String> = []
                    for k in 0..<model.legFrom.count {
                        let out: Bool = k == model.legFrom.count - 1 && model.endKind == "out"
                        keys.insert(Self.legKey(model.legFrom[k], model.legEnd[k], model.legAxis[k], out: out))
                    }
                    if keys.count != model.legFrom.count { uncovered.append("\(level.id) \(e): a leg drawn twice") }
                    if let chain = Self.drawn(level, setting, beam: e, into: &differences) {
                        differences += Self.chainDifferences(level, model, chain, tag: "\(level.id) \(setting.line)")
                        let points: [Vec3] = Compiler.tubePoints(level, setting, chain: chain,
                                                                 detail: PhotonSceneDetail.table[0])
                        for i in 0..<points.count {
                            for j in (i + 1)..<max(points.count, i + 1) {
                                let gap: Vec3 = points[i] - points[j]
                                smallest = min(smallest, (gap.x * gap.x + gap.y * gap.y + gap.z * gap.z).squareRoot())
                            }
                        }
                    }
                }
            }
        }
        #expect(settings == 518 && readings == 958, "\(settings) settings, \(readings) readings")
        #expect(ends == ["emitter": 100, "fruit": 383, "leaf": 23, "loop": 45, "out": 407], "beam ends \(ends)")
        #expect(twice == 71, "readings entering a cell twice: \(twice)")
        #expect(reversals == ["emitter": 86, "loop": 45], "chains ending at an undirected repeat: \(reversals)")
        #expect(mostBends == 3 && longest == 37, "at most 3 bends, longest path 37: \(mostBends), \(longest)")
        #expect(uncovered.isEmpty, "\(uncovered.prefix(3))")
        #expect(differences.isEmpty, "\(differences.count): \(differences.prefix(3))")
        #expect(Self.near(smallest, 0.053446, Self.printed), "smallest tube point gap \(smallest) (research D4)")
        // research D13: the tube radius 0.05 > 0 and ≥ 2 distinct points, 4 finite Bézier control points per bend.
        #expect(smallest > 0)
        // Counterexample 1: po-031's start, beam 0 enters 26 cells (end loop) but is drawn as 2 legs and 1 bend.
        if let po031 = try Self.entry("po-031") {
            let start: PhotonSetting = po031.level.startSetting
            let beam: BeamReadout = Field.trace(po031.level, start, emitter: 0)
            #expect(beam.path.count == 26 && beam.end == .loop && Set(beam.path).count == 3)
            let chain: PhotonDrawnChain = try Compiler.drawnChain(po031.level, start, beam: 0)
            #expect(chain.legs.count == 2 && chain.bends.count == 1, "\(chain.legs.count) legs, \(chain.bends)")
            let points: [Vec3] = Compiler.tubePoints(po031.level, start, chain: chain,
                                                     detail: PhotonSceneDetail.table[0])
            #expect(points.count == 11, "11 tube points: \(points.count)")
            let snapshot: Snapshot = try Compiler.compile(po031.level, setting: start, tier: 0)
            if let tube = Self.part(snapshot, .beam, 0) {
                #expect(tube.mesh.positions.count == 143 && tube.mesh.triangleCount == 220)
                #expect(tube.records.hasPrefix("26>looph"), "the records keep 26 cells and loop: \(tube.records)")
            }
        } else {
            Issue.record("po-031 missing")
        }
        // Counterexample 3: po-002's start, beam 0 returns to its emitter: 1 leg, no bend, 44 vertices (not 143).
        if let po002 = try Self.entry("po-002") {
            let start: PhotonSetting = po002.level.startSetting
            let beam: BeamReadout = Field.trace(po002.level, start, emitter: 0)
            let cells: [GridPoint] = [GridPoint(x: 1, y: 1, z: 0), GridPoint(x: 1, y: 2, z: 0),
                                      GridPoint(x: 1, y: 1, z: 0), GridPoint(x: 1, y: 0, z: 0)]
            #expect(beam.path == cells && beam.end == .emitter)
            let chain: PhotonDrawnChain = try Compiler.drawnChain(po002.level, start, beam: 0)
            #expect(chain.legs.count == 1 && chain.bends.isEmpty)
            let snapshot: Snapshot = try Compiler.compile(po002.level, setting: start, tier: 0)
            if let tube = Self.part(snapshot, .beam, 0) {
                #expect(tube.mesh.positions.count == 44 && tube.mesh.triangleCount == 40, "not 143 / 220")
            }
        } else {
            Issue.record("po-002 missing")
        }
    }

    @Test func crownsFollowTheFruits() throws {
        let shapes: [String] = Self.sweepLines { (found: PhotonSceneInspection) -> [String] in found.flares }
        #expect(shapes.isEmpty, "\(shapes.count) crown shape mismatches: \(shapes.prefix(3))")
        let all: [Entry] = try Self.entries()
        var withoutFlares: Int = 0
        var wrong: [String] = []
        for index in 0..<all.count {
            let level: Level = all[index].level
            guard let start = Self.rows(entry: index, which: 0), let target = Self.rows(entry: index, which: 1) else {
                continue
            }
            if !start[0].kinds.contains(.flares) { withoutFlares += 1 }
            var full: [String] = []
            for i in 0..<level.fruitCells.count { full.append("\(i)r") }
            if target[0].kinds.last != .flares || target[0].records.last != full.joined(separator: ",") {
                wrong.append("\(level.id): the target does not crown every fruit")
            }
            if let last = target[0].vertices.last, last != 288 * level.fruitCells.count {
                wrong.append("\(level.id): \(last) crown vertices")
            }
        }
        #expect(withoutFlares == 89, "89 starts reach no fruit: \(withoutFlares)")
        #expect(wrong.isEmpty, "\(wrong.prefix(3))")
        // Bruised readings over the witness settings: 13, 5 with the target hue among the arrivals.
        var bruised: Int = 0
        var withTarget: Int = 0
        for (index, witness) in Self.witnesses.enumerated() where index < all.count {
            for setting in witness {
                for fruit in Field.readout(all[index].level, setting).fruits where fruit.state == .bruised {
                    bruised += 1
                    if fruit.arrivals.contains(fruit.target) { withTarget += 1 }
                }
            }
        }
        #expect(bruised == 13 && withTarget == 5, "\(bruised) bruised, \(withTarget) with the target hue")
        // Counterexample 2: po-047's witness setting 2 (3, 1, 0): fruit 0 bruised wears a broken crown.
        guard let index = all.firstIndex(where: { (entry: Entry) -> Bool in entry.level.id == "po-047" }),
              index < Self.witnesses.count, Self.witnesses[index].count > 2 else {
            Issue.record("po-047 witness missing")
            return
        }
        let level: Level = all[index].level
        let setting: PhotonSetting = Self.witnesses[index][2]
        #expect(setting.directions == [3, 1, 0])
        let snapshot: Snapshot = try Compiler.compile(level, setting: setting, tier: 0)
        #expect(snapshot.judgement == "unripe:1:0:")
        #expect(snapshot.fruits.first?.state == .bruised)
        if let flares = Self.part(snapshot, .flares, 0) {
            #expect(flares.records.hasPrefix("0b"), "\(flares.records)")
            let truth: SceneTruth = Self.truth(level, setting)
            let broken: Mesh = try Self.expectedMesh(level, truth, setting, kind: .flares, index: 0, row: 0)
            #expect(Self.meshMismatch(flares.mesh, broken) == nil, "the broken crown: heights 0.14 / 0.05")
            var top: Double = -Double.infinity
            let c: Vec3 = Self.centre(level, Self.point(level.fruitCells[0]))
            for p in flares.mesh.positions[0..<288] { top = max(top, p.y) }
            #expect(Self.near(top, c.y - 0.07 + 0.14), "the tall sectors reach 0.14")
        } else {
            Issue.record("no flares part on po-047's witness setting 2")
        }
        // research D13: 6 sectors, share 0.6, first spoke 0, finite base, heights 0.14 and 0.05 > 0.
        let share: Double = 0.6
        let low: Double = 0.05
        #expect(share > 0 && share < 1 && low > 0)
    }

    @Test func recordsEqualTheField() throws {
        let lines: [String] = Self.sweepLines { (found: PhotonSceneInspection) -> [String] in found.records }
        #expect(lines.isEmpty, "\(lines.count) record mismatches: \(lines.prefix(3))")
        #expect(Self.sha(Self.recordTexts()) == "487de9e747ffc4a498ea288904071fd665dfd3eb88f6701f88b3ab4cc4036449",
                "records digest of the 200 scenes (SC-004)")
        let named: [(id: String, which: Int, digest: String)] = [
            ("po-001", 0, "fe87a4c475f12d45ac16dfa53e3ec9ebf34ea21c236c47e67234b2ea3c14f982"),
            ("po-001", 1, "a44c6f2bbfadc9a516dd43184ff40fe63130477804ac7cdbd2e69dc1843b4296"),
            ("po-021", 1, "3d8e3967b05d63879b44800cc6a4d344b4028610e6697456364f0abcf76dbb0c"),
            ("po-041", 1, "cb7ca98c2198945fa759c10b5a3156ecd6d8b809642aa8f9953064b4f378ad27"),
            ("po-061", 1, "463abafcf9d7d9d6d7d72c76b5360677aa03318fb6d5132c5fd9bf55c7f26bb4"),
            ("po-081", 1, "323f59127ea1e8d3b47c288fa529ad743b8ec82341cc3f05f2d0c410303b8a5a"),
            ("po-092", 1, "e7862decd05cad5e5d1b3f5226c3128d9b7f0c0de295009ce2aa8d3ed5ff6107"),
            ("po-018", 0, "ac63ef57e21b5b75b12488b9ff937b4f44a8072e53b4d52d5b2d590f8cd28e52"),
        ]
        for item in named {
            let index: Int = (Int(item.id.dropFirst(3)) ?? 1) - 1
            guard let four = Self.rows(entry: index, which: item.which) else { continue }
            for row in four { #expect(row.recordsDigest == item.digest, "\(item.id) \(row.label) tier \(row.tier)") }
        }
        // The still records of spec §Model predictions (the model's records text, research D3).
        let stills: [[String]] = [
            ["ground 0 3,3,1", "emitters 0 0:1,1,0:d4h7", "prism 0 1,0,0:d3s0:1", "fruits 0 0:h7r[7]",
             "beam 0 2>f0h7:0", "flares 0 0r", "judgement solved"],
            ["ground 0 4,3,1", "emitters 0 0:2,1,0:d3h11", "prism 0 0,1,0:d4s10:1", "prism 1 0,0,0:d0s7#:1",
             "prism 2 1,0,0:d0s1#:1", "prism 3 3,2,0:d5s4#:0", "fruits 0 0:h5r[5]", "beam 0 6>f0h5:0,1,2",
             "flares 0 0r", "judgement solved"],
            ["ground 0 5,5,1", "emitters 0 0:1,1,0:d0h11", "prism 0 2,1,0:d4s0:1", "prism 1 2,0,0:d3s5:1",
             "prism 2 1,3,0:d2s6#:0", "fruits 0 0:h4r[4]", "beam 0 4>f0h4:0,1", "flares 0 0r", "judgement solved"],
            ["ground 0 4,3,2", "foliage 0 2,2,0;0,0,0;2,1,1", "emitters 0 0:1,0,0:d2h4;1:0,2,1:d5h0",
             "prism 0 1,0,1:d1s6:1", "prism 1 1,1,1:d1s10:1", "prism 2 0,2,0:d0s3#:1", "prism 3 3,0,0:d1s9#:0",
             "fruits 0 0:h8r[8];1:h3r[3]", "beam 0 3>f0h8:0,1", "beam 1 2>f1h3:2", "flares 0 0r,1r",
             "judgement solved"],
            ["ground 0 5,4,3", "foliage 0 4,2,1;1,0,0;2,0,0;2,1,2", "emitters 0 0:3,0,0:d1h2;1:0,2,2:d5h6",
             "prism 0 3,3,0:d0s0#:1", "prism 1 4,3,0:d2s2:1", "prism 2 0,2,0:d0s1:1", "prism 3 1,2,0:d2s3:1",
             "fruits 0 0:h4r[4];1:h10r[10]", "beam 0 5>f0h4:0,1", "beam 1 5>f1h10:2,3", "flares 0 0r,1r",
             "judgement solved"],
        ]
        for (position, index) in Self.pinnedIndices.enumerated() {
            guard let four = Self.rows(entry: index, which: 1) else { continue }
            let want: String = stills[position].joined(separator: "\n") + "\n"
            #expect(four[0].recordsText == want, "\(four[0].id) still records")
        }
    }

    @Test func oneTurnChangesOnePrismKey() throws {
        // The field over all 418 witness turns: exactly one prism key changes; 421 drawn chains change in total.
        let all: [Entry] = try Self.entries()
        var turns: Int = 0
        var wrong: [String] = []
        var changed: Int = 0
        for (index, witness) in Self.witnesses.enumerated() where index < all.count {
            let level: Level = all[index].level
            for step in 1..<max(witness.count, 1) {
                turns += 1
                let before: PhotonSetting = witness[step - 1]
                let after: PhotonSetting = witness[step]
                var moved: Int = 0
                for k in 0..<before.directions.count where before.directions[k] != after.directions[k] { moved += 1 }
                if moved != 1 { wrong.append("\(level.id) turn \(step): \(moved) prisms moved") }
                for e in 0..<level.emitterCells.count
                where Self.modelChain(level, before, emitter: e) != Self.modelChain(level, after, emitter: e) {
                    changed += 1
                }
            }
        }
        #expect(turns == 418, "418 turns: \(turns)")
        #expect(wrong.isEmpty, "\(wrong.prefix(3))")
        #expect(changed == 421, "421 beam parts change: \(changed)")
        // The meshes over the 26 turns of the subset (the still levels' 21 and fx-small's 5), tier 0: only the turned
        // prism's part, the beams and the flares (and the records) may differ.
        var cases: [(level: Level, settings: [PhotonSetting])] = []
        for index in Self.pinnedIndices where index < Self.witnesses.count {
            cases.append((all[index].level, Self.witnesses[index]))
        }
        let small: Level = try Fixtures.fxSmall()
        cases.append((small, Self.walk(small, from: small.startSetting, Fixtures.fxSmallWitness)))
        var meshTurns: Int = 0
        var meshWrong: [String] = []
        for item in cases {
            var previous: Snapshot = try Compiler.compile(item.level, setting: item.settings[0], tier: 0)
            for step in 1..<max(item.settings.count, 1) {
                let next: Snapshot = try Compiler.compile(item.level, setting: item.settings[step], tier: 0)
                meshTurns += 1
                var turned: Int = -1
                for k in 0..<item.settings[step].directions.count
                where item.settings[step].directions[k] != item.settings[step - 1].directions[k] {
                    turned = k
                }
                for part in next.parts {
                    guard let old = Self.part(previous, part.kind, part.index) else { continue }
                    switch part.kind {
                    case .ground, .foliage, .emitters:
                        if old.mesh != part.mesh || old.records != part.records {
                            meshWrong.append("\(item.level.id) turn \(step): \(part.kind) changed")
                        }
                    case .fruits:
                        // The fruits' records (arrivals, states) follow the field; their mesh is the level's.
                        if old.mesh != part.mesh { meshWrong.append("\(item.level.id) turn \(step): fruits changed") }
                    case .prism:
                        if part.index == turned {
                            if old.mesh == part.mesh { meshWrong.append("\(item.level.id) turn \(step): same pointer") }
                        } else if old.mesh != part.mesh {
                            meshWrong.append("\(item.level.id) turn \(step): prism \(part.index) changed")
                        }
                    case .beam, .flares:
                        break
                    }
                }
                previous = next
            }
        }
        #expect(meshTurns == 26, "26 turns in the subset: \(meshTurns)")
        #expect(meshWrong.isEmpty, "\(meshWrong.prefix(3))")
    }

    @Test func fixturesAreR03G1701s() throws {
        let small: Level = try Fixtures.fxSmall()
        let loop: Level = try Fixtures.cxLoop()
        let cube: Level = try Fixtures.cube()
        #expect(small.fingerprint == Fixtures.fxSmallFingerprint)
        #expect(loop.fingerprint == Fixtures.cxLoopFingerprint)
        #expect(cube.fingerprint == Fixtures.cubeFingerprint)
        #expect(Self.walk(small, from: small.startSetting, Fixtures.fxSmallWitness).last == Fixtures.fxSmallSolution)
        struct Case {
            let level: Level
            let setting: PhotonSetting
            let parts: Int
            let row0: [Int]
            let row3: [Int]
            let records: String
            let judgement: String
        }
        let cases: [Case] = [
            Case(level: small, setting: small.startSetting, parts: 11, row0: [3_928, 5_936], row3: [1_384, 1_544],
                 records: "e6d819355f782a21020562536e770077b0b78fa765fc6d5ae8312142d8e8ca6b",
                 judgement: "unripe:1:0:0"),
            Case(level: small, setting: Fixtures.fxSmallSolution, parts: 11, row0: [4_513, 6_644],
                 row3: [1_573, 1_688], records: "cc694269f044e97645462a6eb52271fbe51a5be88f5ae45c800ba551ad0b5678",
                 judgement: "solved"),
            Case(level: loop, setting: loop.startSetting, parts: 8, row0: [2_798, 3_996], row3: [1_010, 1_032],
                 records: "ab6accbe0319bb3685776e91668dff23b0f6501915051f03bf88f291727519f9", judgement: "unripe:::0"),
            Case(level: cube, setting: cube.startSetting, parts: 16, row0: [8_662, 12_864], row3: [3_478, 3_672],
                 records: "936dadf564948ac527093494983ca5e50196a11c761c9c467200ecf22f2578aa", judgement: "impossible"),
        ]
        for item in cases {
            for tier in [0, 3] {
                let snapshot: Snapshot = try Compiler.compile(item.level, setting: item.setting, tier: tier)
                var triangles: Int = 0
                for part in snapshot.parts { triangles += part.mesh.triangleCount }
                let want: [Int] = tier == 0 ? item.row0 : item.row3
                #expect(snapshot.parts.count == item.parts && [snapshot.vertexCount, triangles] == want,
                        "\(item.level.id) \(item.setting.line) tier \(tier): \(snapshot.vertexCount) / \(triangles)")
                #expect(snapshot.recordsDigest == item.records && snapshot.judgement == item.judgement,
                        "\(item.level.id) \(item.setting.line) records")
            }
        }
    }

    // MARK: T-R03G1704-013 — bounded geometry on every tier (US2)

    @Test func everySceneFitsItsTier() throws {
        #expect(PhotonSceneDetail.table.count == 4)
        for (index, row) in Self.detailRows.enumerated() where index < PhotonSceneDetail.table.count {
            let detail: PhotonSceneDetail = PhotonSceneDetail.table[index]
            let actual: [Int] = [detail.tier, detail.bevelSegments, detail.sphereSegments, detail.tubeSides,
                                 detail.elbowSamples, detail.crownSteps]
            #expect(actual == row, "detail row \(index) (research D6)")
        }
        var budgets: [FamilyBudget] = []
        for tier in 0...3 { budgets.append(try FamilyBudget.round3(.chromaticLogic, tier: tier)) }
        let rows: [PhotonSweepRow] = Self.sweep
        #expect(rows.count == 800)
        var over: [String] = []
        for row in rows where row.failure == nil {
            let budget: FamilyBudget = budgets[row.tier]
            var sum: Int = 0
            for v in row.vertices { sum += v }
            if row.vertexCount > budget.maxVertices || row.drawCalls > budget.maxDrawCalls
                || row.drawCalls != row.kinds.count || row.kinds.count > 17 || row.vertexCount != sum {
                over.append("\(row.id) \(row.label) tier \(row.tier): \(row.vertexCount) / \(row.drawCalls)")
            }
        }
        #expect(over.isEmpty, "\(over.prefix(3))")
        // Each row strictly fewer vertices than the row before, with the same parts and records (so the same
        // lanterns, badges, marks, prisms, pointers, crystals, tubes, bends and crowns); ≤ 17 items, so the plan's
        // `cap` and `invalidItem` cannot fire (research D13).
        var group: Int = 0
        while group + 3 < rows.count {
            for tier in 1...3 {
                let finer: PhotonSweepRow = rows[group + tier - 1]
                let coarser: PhotonSweepRow = rows[group + tier]
                #expect(coarser.vertexCount < finer.vertexCount, "\(coarser.id) \(coarser.label) tier \(tier)")
                #expect(coarser.kinds == finer.kinds && coarser.indices == finer.indices
                        && coarser.records == finer.records, "\(coarser.id) \(coarser.label) tier \(tier) parts")
            }
            group += 4
        }
    }

    @Test func overBudgetStepsDown() throws {
        guard let entry = try Self.entry("po-092") else {
            Issue.record("po-092 missing")
            return
        }
        let full: Snapshot = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
        #expect(full.detailTier == 0 && full.vertexCount == 7_486)
        let standard: FamilyBudget = try FamilyBudget.round3(.chromaticLogic, tier: 0)
        let tight: FamilyBudget = try FamilyBudget(family: .chromaticLogic, tier: 0,
                                                   maxInstances: standard.maxInstances,
                                                   maxDrawCalls: standard.maxDrawCalls,
                                                   maxVertices: full.vertexCount - 1)
        let stepped: Snapshot = try Compiler.compile(entry.level, setting: entry.target, tier: 0, budget: tight)
        #expect(stepped.tier == 0 && stepped.detailTier == 1, "one vertex over the budget steps down one row")
        #expect(stepped.vertexCount <= tight.maxVertices && stepped.vertexCount == 5_026)
        #expect(Self.partKeys(stepped) == Self.partKeys(full), "no part is dropped")
        #expect(stepped.beams == full.beams && stepped.prisms == full.prisms && stepped.fruits == full.fruits
                && stepped.judgement == full.judgement, "the records are kept")
        #expect(stepped.recordsDigest == full.recordsDigest)
        #expect(stepped.digest != full.digest, "the detail row is part of the digest")
        let tier1: Snapshot = try Compiler.compile(entry.level, setting: entry.target, tier: 1)
        #expect(stepped.parts == tier1.parts, "detail row 1 gives tier 1's meshes")
    }

    @Test func tooSmallBudgetIsRefused() throws {
        guard let entry = try Self.entry("po-001") else {
            Issue.record("po-001 missing")
            return
        }
        let standard: FamilyBudget = try FamilyBudget.round3(.chromaticLogic, tier: 0)
        let tiny: FamilyBudget = try FamilyBudget(family: .chromaticLogic, tier: 0,
                                                  maxInstances: standard.maxInstances,
                                                  maxDrawCalls: standard.maxDrawCalls, maxVertices: 100)
        let refusal: SceneError? = Self.budgetRefusal(entry.level, entry.target, budget: tiny)
        #expect(refusal?.reasonCode == Self.reasonCode)
        var isBudget: Bool = false
        if case .budget(let tier, let vertices)? = refusal {
            isBudget = true
            #expect(tier == 0, "the refusal names the requested tier")
            #expect(vertices == 583, "the refusal names the coarsest row's vertex count: \(vertices)")
        }
        #expect(isBudget, "\(String(describing: refusal))")
    }

    @Test func rulesBoundFitsEveryTier() throws {
        let vertices: [Int] = [16_052, 11_100, 9_092, 5_708]
        let triangles: [Int] = [23_356, 14_884, 11_148, 5_812]
        let largestParts: [Int] = [3_548, 2_472, 1_916, 1_320]
        for row in 0...3 {
            let parts: [PhotonScenePart] = try Compiler.rulesBoundParts(row: row)
            #expect(parts.count == 17, "row \(row): 17 parts")
            var v: Int = 0
            var t: Int = 0
            var largest: Int = 0
            var open: [String] = []
            for part in parts {
                v += part.mesh.positions.count
                t += part.mesh.triangleCount
                largest = max(largest, part.mesh.positions.count)
                if let problem = Self.closureProblem(part.mesh) {
                    open.append("\(part.kind) \(part.index): \(problem)")
                }
            }
            #expect(v == vertices[row] && t == triangles[row], "rules bound row \(row): \(v) / \(t)")
            #expect(largest == largestParts[row], "largest part row \(row): \(largest)")
            #expect(largest < MeshBudget.default.maxVertices, "Mesh.merged's .budget cannot fire")
            #expect(open.isEmpty, "row \(row): \(open.prefix(3))")
        }
        #expect(vertices[0] < Self.budgets[3][2], "row 0 of the rules bound fits tier 3: no legal scene steps down")
        // The memory bounds of research D12 follow from three counts by arithmetic: the rules bound 16,052 / 23,356 at
        // row 0 (above), the cube's four level-only parts ≤ 7,796 / 11,660 and the largest prism part 398 / 596.
        let cube: Level = try Fixtures.cube()
        let snapshot: Snapshot = try Compiler.compile(cube, setting: cube.startSetting, tier: 0)
        var levelV: Int = 0
        var levelT: Int = 0
        var prismV: Int = 0
        var prismT: Int = 0
        for part in snapshot.parts {
            switch part.kind {
            case .ground, .foliage, .emitters, .fruits:
                levelV += part.mesh.positions.count
                levelT += part.mesh.triangleCount
            case .prism:
                prismV = max(prismV, part.mesh.positions.count)
                prismT = max(prismT, part.mesh.triangleCount)
            case .beam, .flares:
                break
            }
        }
        #expect(levelV <= 7_796 && levelT <= 11_660, "the cube's level-only parts \(levelV) / \(levelT)")
        #expect(prismV == 398 && prismT == 596, "the largest prism part (pinned, row 0): \(prismV) / \(prismT)")
        var sweepLargest: Int = 0
        for row in Self.sweep where row.tier == 0 {
            for (position, kind) in row.kinds.enumerated() where kind == .prism {
                sweepLargest = max(sweepLargest, row.vertices[position])
            }
        }
        #expect(sweepLargest == 398, "no curriculum prism part above 398 vertices: \(sweepLargest)")
        // Foliage and flares are built only when non-empty (no empty merge): the sweep's part keys equal the model's.
        let keys: [String] = Self.sweepLines { (found: PhotonSceneInspection) -> [String] in found.keys }
        #expect(keys.isEmpty)
    }

    @Test func budgetsExistForEveryTier() throws {
        for tier in 0...3 {
            let budget: FamilyBudget = try FamilyBudget.round3(.chromaticLogic, tier: tier)
            #expect([budget.maxInstances, budget.maxDrawCalls, budget.maxVertices] == Self.budgets[tier],
                    "tier \(tier) budget")
        }
        var unknown: Bool = false
        do throws(BatchPlanError) {
            _ = try FamilyBudget.round3(.chromaticLogic, tier: 4)
        } catch {
            unknown = true
        }
        #expect(unknown, "no budget beyond tier 3")
        if let entry = try Self.entry("po-001") {
            #expect(Self.refusal(entry.level, entry.target, tier: 4) == .tier(4), "tier is checked before a budget")
        }
    }

    // MARK: T-R03G1704-015 — well-formed meshes (US3)

    @Test func everyPartIsClosed() {
        let rows: [PhotonSweepRow] = Self.sweep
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
        #expect(parts >= 800 * 5)
    }

    @Test func edgeLevelsAreClosed() throws {
        let levels: [Level] = [try Fixtures.fxSmall(), try Fixtures.cxLoop(), try Fixtures.cube(),
                               try Fixtures.cubeTwin()]
        var jobs: [(level: Level, setting: PhotonSetting, tier: Int)] = []
        var pinnedPrisms: Int = 0
        for level in levels {
            let puzzle: Puzzle = Puzzle(level: level)
            var settings: [PhotonSetting] = [level.startSetting]
            if level.id == "r03-g17-fx-small" { settings.append(Fixtures.fxSmallSolution) }
            for move in puzzle.moves(in: level.startSetting) {
                if let next = puzzle.apply(move, to: level.startSetting) { settings.append(next) }
            }
            pinnedPrisms += level.pinned.count
            for setting in settings {
                for tier in 0...3 { jobs.append((level, setting, tier)) }
            }
        }
        let box: LineBox = LineBox()
        let work: [(level: Level, setting: PhotonSetting, tier: Int)] = jobs
        DispatchQueue.concurrentPerform(iterations: work.count) { (index: Int) in
            let job: (level: Level, setting: PhotonSetting, tier: Int) = work[index]
            let row: PhotonSweepRow = Self.row(job.level, setting: job.setting, label: job.setting.line,
                                               entryIndex: -1, tier: job.tier, shapes: true)
            let tag: String = "\(job.level.id) \(job.setting.line) \(job.tier)"
            if let failure = row.failure { box.add("\(tag): \(failure)") }
            if row.detailRow != job.tier { box.add("\(tag): detail row \(row.detailRow)") }
            for (position, problem) in row.closure.enumerated() {
                if let problem { box.add("\(tag) part \(position): \(problem)") }
            }
            for line in row.inspection.all { box.add(line) }
        }
        let lines: [String] = box.all()
        // fx-small: start, solution and 6 one-turn settings; cx-loop: start and 2; cube and its twin: start and 8.
        #expect(work.count == (8 + 3 + 9 + 9) * 4, "29 settings on 4 tiers: \(work.count)")
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(3))")
        #expect(pinnedPrisms == 1 + 1 + 4 + 4, "pinned prisms with cube pointers")
        // research D13: ≥ 3 positive radii per outline, finite centres, depths 0.04 … 0.50 > 0.
        let depths: [Double] = [0.04, 0.10, 0.30, 0.50]
        #expect(Self.glyphPoints.min() == 3 && (depths.min() ?? 0) > 0)
        let impossible: Snapshot = try Compiler.compile(levels[2], setting: levels[2].startSetting, tier: 0)
        #expect(impossible.judgement == "impossible")
        // The reversing beam of cx-loop at +y (prism 0 → direction 1): the chain stops, the scene stays closed.
        let reversing: PhotonSetting = PhotonSetting(directions: [1, 4])
        let looped: PhotonSweepRow = Self.row(levels[1], setting: reversing, label: "loop", entryIndex: -1, tier: 0,
                                              shapes: true)
        #expect(looped.failure == nil && looped.inspection.all.isEmpty, "\(looped.inspection.all.prefix(3))")
        var closed: Bool = true
        for problem in looped.closure where problem != nil { closed = false }
        #expect(closed)
    }

    // MARK: T-R03G1704-017 — the same scene everywhere, separate from the truth (US4)

    @Test func digestsArePinned() throws {
        let all: [Entry] = try Self.entries()
        var seen: Set<String> = []
        for index in Self.pinnedIndices {
            let entry: Entry = all[index]
            let id: String = entry.level.id
            #expect(id == String(format: "po-%03d", index + 1))
            let snapshot: Snapshot = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
            let again: Snapshot = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
            let digest: String = snapshot.digest
            print("PROBE scene-digest \(id) \(digest)")
            Self.checkDigest(id, digest)
            #expect(snapshot == again && digest == again.digest, "\(id): compiling twice gives an equal snapshot")
            #expect(digest == Self.sceneDigest(of: snapshot), "\(id): research D3's definition")
            seen.insert(digest)
        }
        #expect(seen.count == Self.pinnedIndices.count, "distinct digests")
        let entry: Entry = all[0]
        let target: Snapshot = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
        let coarse: Snapshot = try Compiler.compile(entry.level, setting: entry.target, tier: 3)
        let start: Snapshot = try Compiler.compile(entry.level, setting: entry.level.startSetting, tier: 0)
        #expect(target.digest != coarse.digest && target.digest != start.digest, "the digest names tier and setting")
    }

    /// The RECORD rule's non-failing helper (model `checkDigest`, ColorVaultsSceneTests.swift:1716): checks the form of
    /// `digest` and compares it with its pin only when the pin is not "RECORD".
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

    @Test func replayGivesOneDigestPerSetting() throws {
        // The 32-setting subset at tier 3 (spec §Replay strategy): the five still levels' witnesses (2, 4, 6, 6, 8
        // settings) and fx-small's 5-turn witness (6), each compiled twice and compared whole. The other 95
        // witnesses (492 settings) are bounded by research D14's arithmetic (see the file header).
        let all: [Entry] = try Self.entries()
        var cases: [(level: Level, settings: [PhotonSetting], target: PhotonSetting?)] = []
        for index in Self.pinnedIndices where index < all.count {
            cases.append((all[index].level, Self.walk(all[index].level, from: all[index].level.startSetting,
                                                      all[index].turns), all[index].target))
        }
        let small: Level = try Fixtures.fxSmall()
        cases.append((small, Self.walk(small, from: small.startSetting, Fixtures.fxSmallWitness),
                      Fixtures.fxSmallSolution))
        let box: LineBox = LineBox()
        let counted: LineBox = LineBox()
        let work: [(level: Level, settings: [PhotonSetting], target: PhotonSetting?)] = cases
        DispatchQueue.concurrentPerform(iterations: work.count) { (index: Int) in
            let item: (level: Level, settings: [PhotonSetting], target: PhotonSetting?) = work[index]
            if item.settings.last != item.target { box.add("\(item.level.id): the turns do not reach the target") }
            var digests: [String] = []
            for setting in item.settings {
                guard let first = Self.compiled(item.level, setting, tier: 3, into: box),
                      let second = Self.compiled(item.level, setting, tier: 3, into: box) else { continue }
                if first != second { box.add("\(item.level.id) \(setting.line): the second compile differs") }
                digests.append(first.digest)
            }
            if digests.count != item.settings.count { box.add("\(item.level.id): not one digest per setting") }
            if Set(digests).count != digests.count { box.add("\(item.level.id): two settings share a digest") }
            for digest in digests where digest.count != 64 { box.add("\(item.level.id): digest \(digest)") }
            counted.add("\(item.level.id) \(digests.count)")
        }
        let lines: [String] = box.all()
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(3))")
        var settings: [String: Int] = [:]
        for line in counted.all() {
            let fields: [Substring] = line.split(separator: " ")
            if fields.count == 2 { settings[String(fields[0])] = Int(fields[1]) ?? 0 }
        }
        #expect(settings == ["po-001": 2, "po-021": 4, "po-041": 6, "po-061": 6, "po-081": 8, "r03-g17-fx-small": 6],
                "the 32-setting subset: \(settings)")
    }

    @Test func cacheEqualsCompileAndCountsPrismBuilds() throws {
        // The prism keys (k, direction) of research D7 counted from the field: 753 per row over all 100 witnesses,
        // po-092 the most with 16.
        let all: [Entry] = try Self.entries()
        var keysTotal: Int = 0
        var most: (Int, String) = (0, "")
        for (index, witness) in Self.witnesses.enumerated() where index < all.count {
            let keys: Int = Self.prismKeys(witness)
            keysTotal += keys
            if keys > most.0 { most = (keys, all[index].level.id) }
        }
        #expect(keysTotal == 753 && most.0 == 16 && most.1 == "po-092", "\(keysTotal) keys, most \(most)")
        // One cache per level over the four rows: equal to compile at every setting; levelBuilds +1 per row; prism
        // builds the distinct keys of each row (still levels 2, 7, 8, 9, 11; the cube's start and its 8 one-turn
        // settings 8 + 8 = 16).
        var cases: [(level: Level, settings: [PhotonSetting], keys: Int)] = []
        let stillKeys: [Int] = [2, 7, 8, 9, 11]
        for (position, index) in Self.pinnedIndices.enumerated() where index < Self.witnesses.count {
            cases.append((all[index].level, Self.witnesses[index], stillKeys[position]))
        }
        let cube: Level = try Fixtures.cube()
        let puzzle: Puzzle = Puzzle(level: cube)
        var cubeSettings: [PhotonSetting] = [cube.startSetting]
        for move in puzzle.moves(in: cube.startSetting) {
            if let next = puzzle.apply(move, to: cube.startSetting) { cubeSettings.append(next) }
        }
        cases.append((cube, cubeSettings, 16))
        let box: LineBox = LineBox()
        let work: [(level: Level, settings: [PhotonSetting], keys: Int)] = cases
        DispatchQueue.concurrentPerform(iterations: work.count) { (index: Int) in
            let item: (level: Level, settings: [PhotonSetting], keys: Int) = work[index]
            if Self.prismKeys(item.settings) != item.keys {
                box.add("\(item.level.id): \(Self.prismKeys(item.settings)) keys, expected \(item.keys)")
            }
            let cache: PhotonSceneCache = PhotonSceneCache(level: item.level)
            for row in 0...3 {
                for setting in item.settings {
                    do throws(SceneError) {
                        let cached: Snapshot = try cache.snapshot(setting: setting, tier: row)
                        let compiled: Snapshot = try Compiler.compile(item.level, setting: setting, tier: row)
                        if cached != compiled {
                            box.add("\(item.level.id) \(setting.line) row \(row): cache != compile")
                        }
                    } catch {
                        box.add("\(item.level.id) \(setting.line) row \(row): \(error)")
                    }
                }
                if cache.levelBuilds != row + 1 {
                    box.add("\(item.level.id) row \(row): levelBuilds \(cache.levelBuilds)")
                }
                let builds: Int = (row + 1) * item.keys
                if cache.prismBuilds != builds {
                    box.add("\(item.level.id) row \(row): prismBuilds \(cache.prismBuilds), expected \(builds)")
                }
            }
        }
        let lines: [String] = box.all()
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(3))")
        #expect(cases.count == 6)
    }

    @Test func prismCacheEvictsOldestPastItsCap() throws {
        // Oldest first: fx-small's four prism keys fill a cache of 4; a turn of prism 0 adds a fifth key and drops the
        // least recently used (prism 0's old key), which the start then rebuilds.
        let small: Level = try Fixtures.fxSmall()
        guard let turn = DialTurn(control: 0, direction: 1),
              let turned = Puzzle(level: small).apply(turn, to: small.startSetting) else {
            Issue.record("the turn was refused")
            return
        }
        let capped: PhotonSceneCache = PhotonSceneCache(level: small, prismCap: 4)
        let roomy: PhotonSceneCache = PhotonSceneCache(level: small)
        var cappedBuilds: [Int] = []
        var roomyBuilds: [Int] = []
        for setting in [small.startSetting, turned, small.startSetting] {
            let a: Snapshot = try capped.snapshot(setting: setting, tier: 0)
            let b: Snapshot = try roomy.snapshot(setting: setting, tier: 0)
            let compiled: Snapshot = try Compiler.compile(small, setting: setting, tier: 0)
            #expect(a == compiled && b == compiled, "\(setting.line): the cache equals compile")
            cappedBuilds.append(capped.prismBuilds)
            roomyBuilds.append(roomy.prismBuilds)
        }
        #expect(cappedBuilds == [4, 5, 6], "the oldest key was dropped and is rebuilt: \(cappedBuilds)")
        #expect(roomyBuilds == [4, 5, 5], "the default cap keeps every key: \(roomyBuilds)")
        // The cube (8 prism keys per snapshot) through a cap of 4: every key rebuilt, still equal to compile.
        let cube: Level = try Fixtures.cube()
        let small4: PhotonSceneCache = PhotonSceneCache(level: cube, prismCap: 4)
        let first: Snapshot = try small4.snapshot(setting: cube.startSetting, tier: 0)
        #expect(small4.prismBuilds == 8)
        let second: Snapshot = try small4.snapshot(setting: cube.startSetting, tier: 0)
        #expect(small4.prismBuilds == 16, "at most 4 prism meshes held: \(small4.prismBuilds)")
        let compiled: Snapshot = try Compiler.compile(cube, setting: cube.startSetting, tier: 0)
        #expect(first == compiled && second == compiled, "the cache still equals compile")
        // research D13 last row: a real level has at most 8 × 6 = 48 keys per row, 192 over four rows.
        for item in try Self.entries() {
            #expect(item.level.prismCells.count * 6 <= 48 && 4 * 48 == 192, "\(item.level.id)")
        }
    }

    @Test func compilingLeavesThePlayStateUnchanged() throws {
        let all: [Entry] = try Self.entries()
        for index in Self.pinnedIndices where index < all.count {
            let entry: Entry = all[index]
            let play: PhotonOrchardPlay = PhotonOrchardPlay(level: entry.level)
            let before: PhotonOrchardPlay = play
            let fingerprint: String = play.fingerprint
            for tier in 0...3 { _ = try Compiler.compile(play.level, setting: entry.target, tier: tier) }
            let cache: PhotonSceneCache = PhotonSceneCache(level: play.level)
            _ = try cache.snapshot(setting: play.setting, tier: 0)
            _ = try cache.snapshot(setting: entry.target, tier: 0)
            _ = Self.refusal(play.level, play.setting, tier: 4)
            #expect(play == before && play.fingerprint == fingerprint, "\(entry.level.id): the play is unchanged")
            #expect(play.level == entry.level)
        }
    }

    @Test func impossibleLevelDigestsApart() throws {
        let impossible: Level = try Fixtures.cube()
        let twin: Level = try Fixtures.cubeTwin()
        #expect(impossible.certifiedImpossible && !twin.certifiedImpossible)
        let a: Snapshot = try Compiler.compile(impossible, setting: impossible.startSetting, tier: 0)
        let b: Snapshot = try Compiler.compile(twin, setting: twin.startSetting, tier: 0)
        #expect(a.parts == b.parts, "the orchard is physical: equal parts")
        #expect(a.beams == b.beams && a.prisms == b.prisms && a.fruits == b.fruits, "equal records")
        #expect(a.judgement == "impossible" && b.judgement == "unripe:0,1,2,3,4,5::0,1,2,3",
                "\(a.judgement) / \(b.judgement)")
        #expect(a.digest != b.digest && a.recordsDigest != b.recordsDigest, "the digests differ")
    }

    @Test func refusals() throws {
        let level: Level = try Fixtures.fxSmall()
        // fx-small: directions 3, 0, 0, 3; prism 3 pinned at −x.
        struct Case {
            let label: String
            let directions: [Int]
            let tier: Int
            let expected: PhotonOrchardSceneError
        }
        let count: PhotonOrchardSceneError = .setting(reason: "directions count")
        let start: [Int] = [3, 0, 0, 3]
        let cases: [Case] = [
            Case(label: "tier -1", directions: start, tier: -1, expected: .tier(-1)),
            Case(label: "tier 4", directions: start, tier: 4, expected: .tier(4)),
            Case(label: "tier before the setting", directions: [3], tier: 4, expected: .tier(4)),
            Case(label: "short directions", directions: [3, 0, 0], tier: 0, expected: count),
            Case(label: "long directions", directions: [3, 0, 0, 3, 0], tier: 0, expected: count),
            Case(label: "count before a direction", directions: [-1, 6], tier: 0, expected: count),
            Case(label: "a direction -1", directions: [-1, 0, 0, 3], tier: 0,
                 expected: .setting(reason: "direction 0")),
            Case(label: "a direction 6", directions: [3, 0, 6, 3], tier: 0, expected: .setting(reason: "direction 2")),
            Case(label: "the first bad direction", directions: [3, 7, -1, 3], tier: 0,
                 expected: .setting(reason: "direction 1")),
            Case(label: "a direction 6 on the pinned prism", directions: [3, 0, 0, 6], tier: 0,
                 expected: .setting(reason: "direction 3")),
            Case(label: "directions before pins", directions: [3, 6, 0, 0], tier: 0,
                 expected: .setting(reason: "direction 1")),
            Case(label: "a moved pinned prism", directions: [3, 0, 0, 0], tier: 0,
                 expected: .setting(reason: "pinned 3")),
        ]
        var mismatched: [String] = []
        for check in cases {
            let candidate: PhotonSetting = PhotonSetting(directions: check.directions)
            let refusal: SceneError? = Self.refusal(level, candidate, tier: check.tier)
            let cached: SceneError? = Self.cacheRefusal(level, candidate, tier: check.tier)
            #expect(refusal == check.expected, "\(check.label): \(String(describing: refusal))")
            #expect(refusal?.reasonCode == Self.reasonCode, "\(check.label): reason code")
            #expect(cached == refusal, "\(check.label): the cache refuses the same way")
            if check.tier >= 0 && check.tier <= 3 && Puzzle(level: level).isBoard(candidate) != (refusal == nil) {
                mismatched.append(check.label)
            }
        }
        #expect(cases.count >= 6)
        // The cube: prisms 0, 3, 5 and 7 pinned; the first moved pin in `level.pinned` order is named.
        let cube: Level = try Fixtures.cube()
        let moved: PhotonSetting = PhotonSetting(directions: [1, 3, 5, 2, 5, 0, 0, 0])
        #expect(Self.refusal(cube, moved, tier: 0) == .setting(reason: "pinned 5"), "the first moved pinned prism")
        // compile accepts exactly what isBoard accepts: every single-prism change of the 100 starts (each prism to
        // each other raw direction 0 … 5 and to −1 and 6) at tier 3.
        let all: [Entry] = try Self.entries()
        let box: LineBox = LineBox()
        let accepts: LineBox = LineBox()
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            let entry: Entry = all[index]
            let puzzle: Puzzle = Puzzle(level: entry.level)
            let start: [Int] = entry.level.prismDirections
            var accepted: Int = 0
            for k in 0..<start.count {
                for direction in -1...6 where direction != start[k] {
                    var directions: [Int] = start
                    directions[k] = direction
                    let candidate: PhotonSetting = PhotonSetting(directions: directions)
                    let refusal: SceneError? = Self.refusal(entry.level, candidate, tier: 3)
                    if puzzle.isBoard(candidate) != (refusal == nil) { box.add("\(entry.level.id) \(candidate.line)") }
                    if refusal == nil { accepted += 1 }
                    if let refusal, refusal.reasonCode != Self.reasonCode { box.add("\(refusal)") }
                }
            }
            accepts.add(String(accepted))
        }
        mismatched += box.all()
        var accepted: Int = 0
        for line in accepts.all() { accepted += Int(line) ?? 0 }
        #expect(mismatched.isEmpty, "compile versus isBoard: \(mismatched.prefix(3))")
        #expect(accepted == 900, "five other directions for each of the 180 turnable prisms: \(accepted)")
        let mesh: SceneError = .mesh(part: "prism 1", reason: "open")
        let budget: SceneError = .budget(tier: 3, vertices: 40_000)
        #expect(mesh.reasonCode == Self.reasonCode && budget.reasonCode == Self.reasonCode)
    }

    @Test func probeListsEveryPromisedField() throws {
        let lines: [String] = Self.promisedProbeLines
        #expect(lines.count == 336, "336 promised lines: \(lines.count)")
        let prefixes: [(String, Int)] = [
            ("PROBE piece ", 4), ("PROBE rules_bound ", 4), ("PROBE scene ", 204), ("PROBE rows_sum ", 4),
            ("PROBE largest ", 4), ("PROBE least ", 4), ("PROBE still_scene ", 5), ("PROBE counterexample ", 3),
            ("PROBE prism_builds ", 101), ("PROBE beam_ends ", 1), ("PROBE records_digest ", 1),
            ("PROBE counts_digest ", 1),
        ]
        var counted: Int = 0
        for (prefix, count) in prefixes {
            var found: Int = 0
            for line in lines where line.hasPrefix(prefix) { found += 1 }
            counted += found
            #expect(found == count, "\(prefix)lines: \(found), expected \(count)")
        }
        #expect(counted == lines.count, "no other line")
        var sceneFields: Bool = true
        for line in lines where line.hasPrefix("PROBE scene ") {
            for field in [" kinds=", " v0..v3=", " t0..t3=", " records=", " judgement="] where !line.contains(field) {
                sceneFields = false
            }
        }
        #expect(sceneFields, "every scene line carries kinds, v0..v3, t0..t3, records and judgement")
        let pieces: [String] = [
            "PROBE piece row=0 ground=24/12 leaf=60/36 lantern=380/588 prism-body=18/8 pointer-sphere=145/264 "
                + "pointer-cube=380/588 crystal=37/60 badge-min=163/272 badge-max=507/836 tube-p0=44/40 "
                + "tube-p1=143/220 tube-p8=836/1480 crown=288/168",
            "PROBE piece row=1 ground=24/12 leaf=60/36 lantern=212/300 prism-body=18/8 pointer-sphere=101/180 "
                + "pointer-cube=212/300 crystal=37/60 badge-min=119/188 badge-max=375/584 tube-p0=36/32 "
                + "tube-p1=99/144 tube-p8=540/928 crown=216/120",
            "PROBE piece row=2 ground=24/12 leaf=60/36 lantern=212/300 prism-body=18/8 pointer-sphere=65/112 "
                + "pointer-cube=212/300 crystal=37/60 badge-min=83/120 badge-max=267/380 tube-p0=28/24 "
                + "tube-p1=63/84 tube-p8=308/504 crown=216/120",
            "PROBE piece row=3 ground=24/12 leaf=60/36 lantern=92/108 prism-body=18/8 pointer-sphere=37/60 "
                + "pointer-cube=92/108 crystal=37/60 badge-min=55/68 badge-max=183/224 tube-p0=20/16 "
                + "tube-p1=35/40 tube-p8=140/208 crown=144/72",
        ]
        let asserted: [String] = pieces + [
            "PROBE rules_bound row=0 vertices=16052 triangles=23356 parts=17 largest=3548",
            "PROBE rules_bound row=1 vertices=11100 triangles=14884 parts=17 largest=2472",
            "PROBE rules_bound row=2 vertices=9092 triangles=11148 parts=17 largest=1916",
            "PROBE rules_bound row=3 vertices=5708 triangles=5812 parts=17 largest=1320",
            "PROBE scene po-001 start kinds=g,e,p0,f,b0 v0..v3=1375,943,727,439 t0..t3=2232,1448,1048,552 "
                + "records=fe87a4c475f12d45 judgement=unripe:0::0",
            "PROBE scene po-092 target kinds=g,l,e,p0,p1,p2,p3,p4,p5,p6,p7,f,b0,b1,b2,c v0..v3=7486,5026,4294,2554 "
                + "t0..t3=10860,6720,5364,2664 records=e7862decd05cad5e judgement=solved",
            "PROBE rows_sum row=0 vertices=656410", "PROBE rows_sum row=1 vertices=445354",
            "PROBE rows_sum row=2 vertices=370506", "PROBE rows_sum row=3 vertices=223642",
            "PROBE largest row=0 po-092 target vertices=7486", "PROBE largest row=1 po-092 target vertices=5026",
            "PROBE largest row=2 po-092 target vertices=4294", "PROBE largest row=3 po-092 target vertices=2554",
            "PROBE least row=0 po-018 start vertices=974", "PROBE least row=1 po-018 start vertices=666",
            "PROBE least row=2 po-018 start vertices=550", "PROBE least row=3 po-018 start vertices=338",
            "PROBE still_scene po-001 parts=6 vertices=1663 keys=2",
            "PROBE still_scene po-021 parts=9 vertices=3339 keys=7",
            "PROBE still_scene po-041 parts=8 vertices=2462 keys=8",
            "PROBE still_scene po-061 parts=11 vertices=4268 keys=9",
            "PROBE still_scene po-081 parts=11 vertices=4343 keys=11",
            "PROBE counterexample cx1 twice=71 po-031-cells=26 points=11",
            "PROBE counterexample cx2 bruised=13 with-target=5",
            "PROBE counterexample cx3 reversals=131 emitter=86 loop=45",
            "PROBE prism_builds po-092 16", "PROBE prism_builds total 753",
            "PROBE beam_ends emitter=100 fruit=383 leaf=23 loop=45 out=407",
            "PROBE records_digest 487de9e747ffc4a498ea288904071fd665dfd3eb88f6701f88b3ab4cc4036449",
            "PROBE counts_digest ee5a696d069926ee76c1df2097f586f094ff0c5f9b6225dcc95e83bd73bfead4",
        ]
        let present: Set<String> = Set(lines)
        for line in asserted { #expect(present.contains(line), "missing: \(line)") }
        // The four fixture scenes (model, rows 0 and 3) and the still levels' prism builds.
        let fixtures: [(String, String, String, String)] = [
            ("PROBE scene r03-g17-fx-small start kinds=g,l,e,p0,p1,p2,p3,f,b0,b1,c v0..v3=3928,", ",1384 t0..t3=5936,",
             ",1544 records=e6d819355f782a21", "judgement=unripe:1:0:0"),
            ("PROBE scene r03-g17-fx-small target kinds=g,l,e,p0,p1,p2,p3,f,b0,b1,c v0..v3=4513,",
             ",1573 t0..t3=6644,", ",1688 records=cc694269f044e976", "judgement=solved"),
            ("PROBE scene r03-g17-cx-loop start kinds=g,e,p0,p1,f,b0,b1,c v0..v3=2798,", ",1010 t0..t3=3996,",
             ",1032 records=ab6accbe0319bb36", "judgement=unripe:::0"),
            ("PROBE scene r03-g17-cube start kinds=g,l,e,p0,p1,p2,p3,p4,p5,p6,p7,f,b0,b1,b2,b3 v0..v3=8662,",
             ",3478 t0..t3=12864,", ",3672 records=936dadf564948ac5", "judgement=impossible"),
        ]
        for item in fixtures {
            var found: Bool = false
            for line in lines where line.hasPrefix(item.0) && line.contains(item.1) && line.contains(item.2)
                && line.hasSuffix(item.3) {
                found = true
            }
            #expect(found, "fixture line \(item.0)")
        }
        let stillBuilds: [String] = ["PROBE prism_builds po-001 2", "PROBE prism_builds po-021 7",
                                     "PROBE prism_builds po-041 8", "PROBE prism_builds po-061 9",
                                     "PROBE prism_builds po-081 11"]
        for line in stillBuilds { #expect(present.contains(line), "missing: \(line)") }
        // Every level's prism builds equal its witness's prism keys counted from the field.
        let all: [Entry] = try Self.entries()
        for (index, witness) in Self.witnesses.enumerated() where index < all.count {
            let line: String = "PROBE prism_builds \(all[index].level.id) \(Self.prismKeys(witness))"
            #expect(present.contains(line), "missing: \(line)")
        }
    }

    @Test func probeCompileTimeOfTheLargestLevel() throws {
        let entry: Entry = try Self.entries()[91]
        #expect(entry.level.id == "po-092")
        _ = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let snapshot: Snapshot = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
        let elapsed: Duration = clock.now - started
        print("PROBE scene-compile-ms \(entry.level.id) \(String(format: "%.3f", Self.milliseconds(elapsed)))")
        #expect(snapshot.parts.count == 16)
    }

    // MARK: The promised probe lines (contract §5, computed once per process)

    /// The 336 phase-2 probe lines of contract §5 in their printed order (4 + 4 + 204 + 4 + 4 + 4 + 5 + 3 + 100 + 1 +
    /// 1 + 1 + 1), computed once per process from the sweep, the fixtures, `pieceMeshes`, `rulesBoundParts` and one
    /// cache run per level over its start and witness settings at tier 3. A thrown error becomes a `PROBE error` line
    /// (so the count check fails). Shared by `probeListsEveryPromisedField` and the phase-2 probe.
    static let promisedProbeLines: [String] = buildProbeLines()

    /// "<v>/<t>" of a mesh.
    static func counts(_ mesh: Mesh) -> String {
        "\(mesh.positions.count)/\(mesh.triangleCount)"
    }

    /// The `PROBE scene` line of four rows (tiers 0 … 3) of one level and setting.
    static func sceneLine(_ four: [PhotonSweepRow], id: String, label: String) -> String {
        var vs: [String] = []
        var ts: [String] = []
        for row in four {
            vs.append(String(row.vertexCount))
            ts.append(String(row.triangleCount))
        }
        let first: PhotonSweepRow = four[0]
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
                let parts: [PhotonScenePart] = try Compiler.rulesBoundParts(row: row)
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
        do throws(PhotonOrchardError) {
            let small: Level = try Fixtures.fxSmall()
            let loop: Level = try Fixtures.cxLoop()
            let cube: Level = try Fixtures.cube()
            let fixtureCases: [(Level, PhotonSetting, String)] = [(small, small.startSetting, "start"),
                                                                  (small, Fixtures.fxSmallSolution, "target"),
                                                                  (loop, loop.startSetting, "start"),
                                                                  (cube, cube.startSetting, "start")]
            for (level, setting, label) in fixtureCases {
                var four: [PhotonSweepRow] = []
                for tier in 0...3 {
                    four.append(row(level, setting: setting, label: label, entryIndex: -1, tier: tier, shapes: false))
                }
                lines.append(sceneLine(four, id: level.id, label: label))
            }
        } catch {
            lines.append("PROBE error fixtures \(error.reasonCode)")
        }
        for tier in 0...3 { lines.append("PROBE rows_sum row=\(tier) vertices=\(sums[tier])") }
        for tier in 0...3 { lines.append("PROBE largest row=\(tier) \(largest[tier].1) vertices=\(largest[tier].0)") }
        for tier in 0...3 { lines.append("PROBE least row=\(tier) \(least[tier].1) vertices=\(least[tier].0)") }
        for index in pinnedIndices where index < all.count && index < witnesses.count {
            guard let four = rows(entry: index, which: 1) else { continue }
            lines.append("PROBE still_scene \(four[0].id) parts=\(four[0].kinds.count) vertices=\(four[0].vertexCount) "
                + "keys=\(prismKeys(witnesses[index]))")
        }
        lines += counterexampleLines(all)
        var ends: [String: Int] = ["emitter": 0, "fruit": 0, "leaf": 0, "loop": 0, "out": 0]
        var total: Int = 0
        for (index, witness) in witnesses.enumerated() where index < all.count {
            let level: Level = all[index].level
            let cache: PhotonSceneCache = PhotonSceneCache(level: level)
            for setting in witness {
                do throws(SceneError) {
                    _ = try cache.snapshot(setting: setting, tier: 3)
                } catch {
                    lines.append("PROBE error prism_builds \(level.id) \(setting.line) \(error)")
                }
                for e in 0..<level.emitterCells.count {
                    let end: BeamEnd = Field.trace(level, setting, emitter: e).end
                    ends[end.isLost ? end.text : "fruit", default: 0] += 1
                }
            }
            lines.append("PROBE prism_builds \(level.id) \(cache.prismBuilds)")
            total += cache.prismBuilds
        }
        lines.append("PROBE prism_builds total \(total)")
        lines.append("PROBE beam_ends emitter=\(ends["emitter"] ?? 0) fruit=\(ends["fruit"] ?? 0) "
            + "leaf=\(ends["leaf"] ?? 0) loop=\(ends["loop"] ?? 0) out=\(ends["out"] ?? 0)")
        lines.append("PROBE records_digest \(sha(recordTexts()))")
        lines.append("PROBE counts_digest \(sha(countLines()))")
        return lines
    }

    /// The three counterexample lines of contract §5, from the field and the compiler's drawn chains over the 518
    /// witness settings.
    static func counterexampleLines(_ all: [Entry]) -> [String] {
        var twice: Int = 0
        var bruised: Int = 0
        var withTarget: Int = 0
        var reversals: Int = 0
        var atEmitter: Int = 0
        var inLoop: Int = 0
        var errors: [String] = []
        for (index, witness) in witnesses.enumerated() where index < all.count {
            let level: Level = all[index].level
            for setting in witness {
                let shown: PhotonReadout = Field.readout(level, setting)
                for (e, beam) in shown.beams.enumerated() {
                    if Set(beam.path).count < beam.path.count { twice += 1 }
                    guard let chain = drawn(level, setting, beam: e, into: &errors) else { continue }
                    if case .repeat = chain.stop {
                        reversals += 1
                        if beam.end == .emitter { atEmitter += 1 }
                        if beam.end == .loop { inLoop += 1 }
                    }
                }
                for fruit in shown.fruits where fruit.state == .bruised {
                    bruised += 1
                    if fruit.arrivals.contains(fruit.target) { withTarget += 1 }
                }
            }
        }
        var cells: Int = -1
        var points: Int = -1
        if all.count > 30 {
            let level: Level = all[30].level
            let start: PhotonSetting = level.startSetting
            cells = Field.trace(level, start, emitter: 0).path.count
            if let chain = drawn(level, start, beam: 0, into: &errors) {
                points = Compiler.tubePoints(level, start, chain: chain, detail: PhotonSceneDetail.table[0]).count
            }
        }
        var lines: [String] = []
        for error in errors.prefix(3) { lines.append("PROBE error counterexample \(error)") }
        lines.append("PROBE counterexample cx1 twice=\(twice) po-031-cells=\(cells) points=\(points)")
        lines.append("PROBE counterexample cx2 bruised=\(bruised) with-target=\(withTarget)")
        lines.append("PROBE counterexample cx3 reversals=\(reversals) emitter=\(atEmitter) loop=\(inLoop)")
        return lines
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
/// with `--skip PhotonOrchardPinSetTests`).
@Suite struct PhotonOrchardPinSetTests {
    @Test func noDigestIsRecord() {
        let pins: [String: String] = PhotonOrchardSceneTests.pinnedDigests
        #expect(pins.count == 5)
        for id in ["po-001", "po-021", "po-041", "po-061", "po-081"] {
            let pin: String = pins[id] ?? "RECORD"
            #expect(pin != "RECORD", "\(id) is not pinned")
            var hex: Bool = pin.count == 64
            for character in pin where !"0123456789abcdef".contains(character) { hex = false }
            #expect(hex, "\(id): 64 lowercase hex digits")
        }
    }
}
