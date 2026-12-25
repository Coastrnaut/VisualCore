// StandingWaveGardenSceneTests — feature R03-G10-04 T-R03G1004-009, 011, 013 and 015 (agent B) (FR-R03G1004-001 …
// 012; SC-R03G1004-001 … 005, 007, 008; spec US1 … US4, edge cases and counterexamples 1 … 3; research D2 … D7;
// contracts/scene.md). The 100 curriculum levels are loaded once (`StandingWaveGardenCurriculum.load()`), and the 800
// scenes (100 levels × start and target settings × tiers 0 … 3) are compiled once per process, in parallel, with
// `StandingWaveGardenSceneCompiler.compile`, into a shared static of compact records (part keys, totals, the counted
// beads, rises, posts, bands, mode marks and wall marks, closure problems and the mismatch lists of every check) that
// the count, mapping, membrane, mark, wall, seed, place, record, budget and closure tests reuse.
//
// Checked independently of the compiler, from the vertex positions alone (spec clarifications 1 and 2, research D2 and
// D3). One cell is 1/8 world unit and one height unit 1/32; position X at height h is (X ÷ 8, h ÷ 32, z).
// - Frame: two end posts (bevelled boxes 0.08 × 4.20 × 0.08 centred at x = 0 and width ÷ 8: the vertices within 0.04
//   of the post in x and z span exactly x ± 0.04, y ± 2.10, z ± 0.04), the ground line (a capsule of radius 0.01 from
//   (0, 0, −0.30) to (width ÷ 8, 0, −0.30), whose poles lie at x = −0.01 and width ÷ 8 + 0.01) and one wall mark per
//   allowed position p of every adjustable wall (a sphere of radius 0.03 at (p ÷ 8, −2.20, 0); the shared sphere's
//   poles lie on its y axis at ± its radius).
// - Membrane of bed a … e: the vertices below y = −2.2 are its mode column (the strip never leaves −2.02 … 2.02, the
//   column's top mark reaches −2.315), `mode` marks from y = −2.35 down, spacing 0.10, under x = (a + e) ÷ 16: spheres
//   (both y poles at ± 0.035) when the mode may change, cubes (faces at x ± 0.03) when fixed. The rest is the strip:
//   its vertex count is the shared strip's for length + 1 points; its widest vertices (|z| = 0.20, the θ = 0 and
//   θ = π rings: side = normalize(T × up) is ±z for a path advancing in +x, analysis S1) lie exactly on the cell points
//   (X ÷ 8, profile[X − a] ÷ 32) and every cell X in a … e has one within 1e-12 (counterexample 1).
// - Wall at position p: a capsule of radius 0.04 (poles at (p ÷ 8, ±2.14, 0)) when it may move, else a bevelled box
//   spanning exactly p ÷ 8 ± 0.04, ±2.10, ±0.04.
// - Seeds: per seed a bead (sphere of radius 0.05 at (X ÷ 8, h ÷ 32, 0.30): both poles within 1e-12) and, when h ≠ 0,
//   a rise (a capsule of radius 0.015 from the ground line to the bead: poles at y = −sign(h) · 0.015 and
//   h ÷ 32 + sign(h) · 0.015); when h = 0 no vertex at (X ÷ 8, ±0.015, 0.30) (counterexample 3).
// - Sockets: per seed a capsule of radius 0.03 at z = −0.30 on the seed's column, centred on (lo + hi) ÷ 64 with half
//   length max((hi − lo) ÷ 64, 0.04): poles at the centre ± (half + 0.03) (counterexample 2).
// - Thorns: the part splits into runs of one band's vertex count; a run's z midpoint names its thorn
//   (0.30 + 0.001 · t); it spans exactly its seed's column ± 0.06 in x, (lo + hi) ÷ 64 ± max((hi − lo) ÷ 64, 0.03)
//   in y and ± 0.03 in z.
// Records equal `readout`, the setting, the level and `judge`. Budgets: every scene fits
// `FamilyBudget.round3(.waveMathematics, tier:)`, tier 3 strictly below tier 0 with the same counts
// (`PROBE tier3-ratio`); a budget one vertex below the tier-0 count steps down one row; 100 vertices are refused with
// `.budget`. Every part validates closed, also on hand-built edge levels (swg-001's shape, seeds on a wall and at a
// node, a negative seed snagged below the ground line, a lo = hi socket and thorn with touching bands, fixed and
// adjustable dials, a `certifiedImpossible` level, the rules maximum). Five digests are pinned ("RECORD" until two host
// runs agree; the test always prints `PROBE scene-digest <id> <hex>`); swg-061's moves give the same digest list
// twice; compiling leaves the play fingerprint unchanged; the cache equals `compile`, rebuilds per research D7 and
// holds at most 256 membrane and wall parts per row; refusals carry "r3-g10.scene" in the order of research D6;
// `PROBE scene-compile-ms` for the largest curriculum scene (printed only, never asserted).
//
// Explicit types, plain loops, no time assertion, no closure literals in arrays, no random draw.
import Foundation
import StandingWaveGardenCore
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import StandingWaveGardenScene

/// The scene compiler tests of Standing Wave Garden (R03-G10-04): counts, world mapping, membranes, mode marks, walls,
/// seeds, posts and bands, records, tier budgets, closure, edge levels, pinned digests, the cache and the refusals.
@Suite("StandingWaveGardenScene")
struct StandingWaveGardenSceneTests {
    typealias SceneCompiler = StandingWaveGardenSceneCompiler
    typealias Level = StandingWaveGardenLevel
    typealias Wall = StandingWaveGardenLevel.Wall
    typealias Bed = StandingWaveGardenLevel.Bed
    typealias Seed = StandingWaveGardenLevel.Seed
    typealias Thorn = StandingWaveGardenLevel.Thorn
    typealias Snapshot = GardenSceneSnapshot
    typealias SceneError = StandingWaveGardenSceneError
    typealias Entry = GardenCurriculumEntry
    typealias Field = StandingWaveGardenField
    typealias Puzzle = StandingWaveGardenPuzzle

    /// The scene reason code of every refusal.
    static let reasonCode: String = "r3-g10.scene"
    /// The pinned scene digests of swg-001, swg-021, swg-041, swg-061 and swg-081 at their target settings, tier 0
    /// (pinned 2026-12-25 by T-R03G1004-017 after two agreeing host runs).
    static let pinnedDigests: [String: String] = [
        "swg-001": "9f6f79e0f84c9ae8ac48881ab6e8badb82eca542bcfc1997d2971974c7acfb12",
        "swg-021": "6dd6c9f04d6c42607625d289f99d3dd95a37e9c3947f14c73478bb59c495990b",
        "swg-041": "128bfbfa7a880b39e6877b04ba702d57821b35ce8ecb22b7ff7cff98c5190021",
        "swg-061": "b27e0d252aa377599c45991add5484dbfcb7fc46c589916f2a713e1e10e1fee6",
        "swg-081": "ea8ae110eea03d80797c9d4b38c66e4792f6877ff16cc0074ec4db890d632373",
    ]
    /// The catalog indices of the pinned levels.
    static let pinnedIndices: [Int] = [0, 20, 40, 60, 80]
    /// The comparison tolerance of positions, 1e-9 world units.
    static let tolerance: Double = 1e-9
    /// The tolerance of cell points and bead centres, 1e-12 world units (exact arithmetic over powers of two).
    static let exact: Double = 1e-12
    /// The detail rows of research D5: (tier, strip sides, sphere, capsule, bevel segments).
    static let detailRows: [[Int]] = [[0, 12, 6, 4, 3], [1, 10, 5, 3, 2], [2, 8, 4, 3, 2], [3, 6, 3, 2, 1]]
    /// The world layout of spec clarification 1 (research D2).
    static let cellsPerWorld: Double = 8
    static let heightsPerWorld: Double = 32
    /// The frame of spec clarification 2.
    static let postSize: Vec3 = Vec3(0.08, 4.20, 0.08)
    static let postBevel: Double = 0.02
    static let groundRadius: Double = 0.01
    static let groundZ: Double = -0.30
    static let wallMarkRadius: Double = 0.03
    static let wallMarkY: Double = -2.20
    /// The membranes of spec clarification 2.
    static let membraneHalfWidth: Double = 0.20
    static let membraneThickness: Double = 0.04
    static let modeTop: Double = -2.35
    static let modeStep: Double = 0.10
    static let modeRadius: Double = 0.035
    static let modeCube: Double = 0.06
    static let modeBevel: Double = 0.015
    /// Membrane vertices below this height belong to the mode column.
    static let columnCut: Double = -2.2
    /// The walls of spec clarification 2.
    static let wallHalfHeight: Double = 2.10
    static let wallRadius: Double = 0.04
    /// The seeds, sockets and thorns of spec clarification 2 and research D3.
    static let beadRadius: Double = 0.05
    static let seedZ: Double = 0.30
    static let riseRadius: Double = 0.015
    static let socketRadius: Double = 0.03
    static let socketZ: Double = -0.30
    static let socketHalfMinimum: Double = 0.04
    static let thornWidth: Double = 0.12
    static let thornDepth: Double = 0.06
    static let thornBevel: Double = 0.01
    static let thornHalfMinimum: Double = 0.03
    static let thornZStep: Double = 0.001

    // MARK: Shared catalog, references and sweep

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<StandingWaveGardenCurriculum, GardenCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<StandingWaveGardenCurriculum, GardenCurriculumError> {
        do throws(GardenCurriculumError) {
            return .success(try StandingWaveGardenCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum, or its load error.
    static func catalog() throws -> StandingWaveGardenCurriculum {
        try loaded.get()
    }

    /// The catalog entry with `id`, or nil.
    static func entry(_ id: String) throws -> Entry? {
        for entry in try catalog().entries where entry.level.id == id { return entry }
        return nil
    }

    /// The vertex counts of one detail row's shapes, built here with the shared builders: a sphere (one count for
    /// every radius), a capsule (one count for every length and radius), a bevelled box (one count for every size and
    /// bevel while every inner half-extent stays positive), and the strip as base + points · perPoint.
    struct RowCounts: Sendable {
        let sphere: Int
        let capsule: Int
        let box: Int
        let stripBase: Int
        let stripPerPoint: Int

        /// The vertices of a capped strip through `points` distinct points.
        func strip(_ points: Int) -> Int { stripBase + points * stripPerPoint }
    }

    /// The counts per detail row (empty when a reference shape does not build).
    static let rowCounts: [RowCounts] = buildRowCounts()

    /// Builds the reference counts of every detail row.
    static func buildRowCounts() -> [RowCounts] {
        var result: [RowCounts] = []
        let up: Vec3 = Vec3(0, 1, 0)
        for row in detailRows {
            let three: [Vec3] = [Vec3(0, 0, 0), Vec3(0.125, 0.25, 0), Vec3(0.25, -0.5, 0)]
            let four: [Vec3] = three + [Vec3(0.375, 0.125, 0)]
            guard let sphere = try? Mesh.sphere(centre: Vec3.zero, radius: modeRadius, segments: row[2]),
                  let capsule = try? Mesh.capsule(from: Vec3.zero, to: Vec3(0, 1, 0), radius: socketRadius,
                                                  segments: row[3]),
                  let box = try? Mesh.bevelledBox(size: Vec3(thornWidth, 0.5, thornDepth), radius: thornBevel,
                                                  segments: row[4]),
                  let strip3 = try? Mesh.strip(path: three, width: 2 * membraneHalfWidth, thickness: membraneThickness,
                                               up: up, sides: row[1], caps: true),
                  let strip4 = try? Mesh.strip(path: four, width: 2 * membraneHalfWidth, thickness: membraneThickness,
                                               up: up, sides: row[1], caps: true) else {
                return []
            }
            let perPoint: Int = strip4.positions.count - strip3.positions.count
            result.append(RowCounts(sphere: sphere.positions.count, capsule: capsule.positions.count,
                                    box: box.positions.count, stripBase: strip3.positions.count - 3 * perPoint,
                                    stripPerPoint: perPoint))
        }
        return result
    }

    /// Everything one inspection of a snapshot found, by check.
    struct Inspection: Sendable {
        /// World mapping and frame mismatches.
        var mapping: [String] = []
        /// Membrane strip mismatches (counts, cell points).
        var membranes: [String] = []
        /// Mode mark and wall mark mismatches.
        var marks: [String] = []
        /// Wall part mismatches.
        var walls: [String] = []
        /// Bead and rise mismatches.
        var seeds: [String] = []
        /// Socket post and thorn band mismatches.
        var places: [String] = []
        /// Record mismatches against the readout, the setting, the level and the judge, and roles.
        var records: [String] = []
        /// Bounds and camera mismatches.
        var bounds: [String] = []
        /// Counted beads, rises, posts, bands, mode marks and wall marks.
        var counts: [Int] = [0, 0, 0, 0, 0, 0]

        /// Every mismatch line.
        var all: [String] { mapping + membranes + marks + walls + seeds + places + records + bounds }
    }

    /// What one compiled scene of the sweep showed, without its meshes.
    struct SceneRecord: Sendable {
        /// "<id> <start|target> tier <k>".
        let label: String
        /// The catalog index of the level.
        let entryIndex: Int
        /// 0 for the start setting, 1 for the target.
        let which: Int
        /// The requested tier.
        let tier: Int
        /// The compile error, or nil.
        let failure: String?
        /// The part keys ("<kind> <index>") in order, and the expected ones.
        let keys: [String]
        let expectedKeys: [String]
        /// Whether the snapshot echoes its inputs (fingerprint, setting, tier).
        let echoesInputs: Bool
        /// The snapshot's totals and detail tier.
        let vertexCount: Int
        let drawCalls: Int
        let detailTier: Int
        /// The summed vertex count of the part meshes.
        let meshVertices: Int
        /// The parts whose mesh does not validate closed, with the first problem.
        let openParts: [String]
        /// The inspection of the snapshot.
        let inspection: Inspection
        /// The expected beads, rises, posts, bands, mode marks and wall marks.
        let expectedCounts: [Int]
    }

    /// The 800 scenes, compiled once per process (catalog order; start then target; tiers 0 … 3).
    static let sweep: [SceneRecord] = buildSweep()

    /// Compiles the 800 scenes into records, one job per level spread over the cores. Closure and the position checks
    /// run once per distinct mesh key (the frame, sockets and thorns depend on the level and row only, a membrane on
    /// its row, bounds and mode, a wall on its row and position, the seeds on the setting); the vertex-count checks
    /// run on every part. Empty when the catalog does not load.
    static func buildSweep() -> [SceneRecord] {
        guard let curriculum = try? loaded.get() else { return [] }
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let entries: [Entry] = curriculum.entries
        let box: RecordBox = RecordBox(count: entries.count * 8)
        DispatchQueue.concurrentPerform(iterations: entries.count) { (index: Int) in
            let entry: Entry = entries[index]
            let level: Level = entry.level
            var checked: Set<String> = []
            var inspected: Set<String> = []
            let settings: [GardenSetting] = [level.startSetting, entry.target]
            let names: [String] = ["start", "target"]
            for which in 0..<2 {
                for tier in 0...3 {
                    let label: String = "\(level.id) \(names[which]) tier \(tier)"
                    box.set(index * 8 + which * 4 + tier,
                            record(entry, setting: settings[which], which: which, tier: tier, label: label,
                                   checked: &checked, inspected: &inspected))
                }
            }
        }
        let records: [SceneRecord] = box.all()
        print("PROBE scene-sweep-seconds \(seconds(clock.now - started)) scenes \(records.count)")
        return records
    }

    /// The sweep's results, written by index from the worker threads under a lock.
    final class RecordBox: @unchecked Sendable {
        private let lock: NSLock = NSLock()
        private var slots: [SceneRecord?]
        init(count: Int) { slots = [SceneRecord?](repeating: nil, count: count) }
        func set(_ index: Int, _ record: SceneRecord) {
            lock.lock()
            slots[index] = record
            lock.unlock()
        }
        func all() -> [SceneRecord] {
            lock.lock()
            defer { lock.unlock() }
            var result: [SceneRecord] = []
            for slot in slots { if let record = slot { result.append(record) } }
            return result
        }
    }

    /// The record of one compile.
    static func record(_ entry: Entry, setting: GardenSetting, which: Int, tier: Int, label: String,
                       checked: inout Set<String>, inspected: inout Set<String>) -> SceneRecord {
        let level: Level = entry.level
        let expected: [String] = expectedKeys(level)
        let counts: [Int] = expectedCounts(level, setting: setting)
        let snapshot: Snapshot
        do throws(SceneError) {
            snapshot = try SceneCompiler.compile(level, setting: setting, tier: tier)
        } catch {
            return SceneRecord(label: label, entryIndex: entry.index, which: which, tier: tier,
                               failure: "\(error)", keys: [], expectedKeys: expected, echoesInputs: false,
                               vertexCount: 0, drawCalls: 0, detailTier: -1, meshVertices: 0, openParts: [],
                               inspection: Inspection(), expectedCounts: counts)
        }
        var meshVertices: Int = 0
        for part in snapshot.parts { meshVertices += part.mesh.positions.count }
        let openParts: [String] = keyedOpenParts(snapshot, label: label, checked: &checked)
        let echoes: Bool = snapshot.levelFingerprint == level.fingerprint && snapshot.setting == setting
            && snapshot.tier == tier
        return SceneRecord(label: label, entryIndex: entry.index, which: which, tier: tier, failure: nil,
                           keys: partKeys(snapshot), expectedKeys: expected, echoesInputs: echoes,
                           vertexCount: snapshot.vertexCount, drawCalls: snapshot.drawCalls,
                           detailTier: snapshot.detailTier, meshVertices: meshVertices, openParts: openParts,
                           inspection: inspect(level, snapshot, label: label, seen: &inspected),
                           expectedCounts: counts)
    }

    /// The key of a part's mesh: the frame, sockets and thorns by row; a membrane by row, bounds and mode; a wall by
    /// row and position; the seeds by the whole setting (research D7).
    static func meshKey(_ part: GardenScenePart, level: Level, setting: GardenSetting, row: Int) -> String {
        var key: String = "\(part.kind.rawValue) \(part.index) row \(row)"
        switch part.kind {
        case .frame, .sockets, .thorns:
            break
        case .membrane:
            let beds: [GardenBed] = Field.beds(level, setting)
            if part.index >= 0 && part.index < beds.count {
                let bed: GardenBed = beds[part.index]
                key += " bed \(bed.left) \(bed.right) \(bed.mode)"
            }
        case .wall:
            if part.index >= 0 && part.index < setting.walls.count { key += " at \(setting.walls[part.index])" }
        case .seeds:
            key += " " + setting.line
        }
        return key
    }

    /// The closure problems of the parts of `snapshot` whose mesh key was not checked yet (the keys of ``meshKey``,
    /// membranes keyed by their recorded beds).
    static func keyedOpenParts(_ snapshot: Snapshot, label: String, checked: inout Set<String>) -> [String] {
        var lines: [String] = []
        for part in snapshot.parts {
            var key: String = "\(part.kind.rawValue) \(part.index) row \(snapshot.detailTier)"
            switch part.kind {
            case .frame, .sockets, .thorns:
                break
            case .membrane:
                if part.index >= 0 && part.index < snapshot.beds.count {
                    let bed: GardenBedRecord = snapshot.beds[part.index]
                    key += " bed \(bed.left) \(bed.right) \(bed.mode)"
                }
            case .wall:
                if part.index >= 0 && part.index < snapshot.setting.walls.count {
                    key += " at \(snapshot.setting.walls[part.index])"
                }
            case .seeds:
                key += " " + snapshot.setting.line
            }
            if checked.contains(key) { continue }
            checked.insert(key)
            if let problem = closureProblem(part.mesh) {
                lines.append("\(label) \(part.kind.rawValue) \(part.index): \(problem)")
            }
        }
        return lines
    }

    // MARK: Helpers

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        String(format: "%.3f", milliseconds(duration) / 1_000)
    }

    /// A duration in milliseconds.
    static func milliseconds(_ duration: Duration) -> Double {
        (Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18) * 1_000
    }

    /// The world x of cell position `position`, computed here: X ÷ 8.
    static func worldX(_ position: Int) -> Double {
        Double(position) / cellsPerWorld
    }

    /// The world y of height `height`, computed here: h ÷ 32.
    static func worldY(_ height: Int) -> Double {
        Double(height) / heightsPerWorld
    }

    /// The colour role of a part of `kind` (one role per kind).
    static func expectedRole(_ kind: GardenPartKind) -> GardenColorRole {
        switch kind {
        case .frame: return .frame
        case .membrane: return .membrane
        case .wall: return .wall
        case .seeds: return .seed
        case .sockets: return .socket
        case .thorns: return .thorn
        }
    }

    /// The expected part keys of `level`: frame, membranes, walls, seeds, sockets, thorns (only with thorns).
    static func expectedKeys(_ level: Level) -> [String] {
        var keys: [String] = ["frame 0"]
        for bed in 0..<level.beds.count { keys.append("membrane \(bed)") }
        for wall in 0..<level.walls.count { keys.append("wall \(wall)") }
        keys.append("seeds 0")
        keys.append("sockets 0")
        if !level.thorns.isEmpty { keys.append("thorns 0") }
        return keys
    }

    /// The expected beads (seeds), rises (seeds of height ≠ 0), posts (seeds), bands (thorns), mode marks (Σ modes)
    /// and wall marks (Σ allowed positions of the adjustable walls).
    static func expectedCounts(_ level: Level, setting: GardenSetting) -> [Int] {
        let shown: GardenReadout = Field.readout(level, setting)
        var rises: Int = 0
        for height in shown.heights where height != 0 { rises += 1 }
        var modes: Int = 0
        for bed in shown.beds { modes += bed.mode }
        var marks: Int = 0
        for wall in level.walls where wall.allowedPositions.count > 1 { marks += wall.allowedPositions.count }
        return [level.seeds.count, rises, level.seeds.count, level.thorns.count, modes, marks]
    }

    /// The (kind, index) pairs of `snapshot` as "kind index" strings.
    static func partKeys(_ snapshot: Snapshot) -> [String] {
        var keys: [String] = []
        for part in snapshot.parts { keys.append("\(part.kind.rawValue) \(part.index)") }
        return keys
    }

    /// The part of `kind` and `index` in `snapshot`, or nil.
    static func part(_ snapshot: Snapshot, _ kind: GardenPartKind, _ index: Int) -> GardenScenePart? {
        for candidate in snapshot.parts where candidate.kind == kind && candidate.index == index {
            return candidate
        }
        return nil
    }

    /// The positions of the part of `kind` and `index` (empty when it is missing).
    static func positions(_ snapshot: Snapshot, _ kind: GardenPartKind, _ index: Int) -> [Vec3] {
        part(snapshot, kind, index)?.mesh.positions ?? []
    }

    /// The first problem of `mesh` validated with closure required, or nil when it is valid and closed.
    static func closureProblem(_ mesh: Mesh) -> String? {
        let report: MeshReport = mesh.validate(requireClosed: true)
        if !report.isValid {
            if let problem = report.problems.first { return "\(problem)" }
            return "\(report.moreProblems) problems"
        }
        if !report.summary.isClosed { return "not closed" }
        return nil
    }

    /// The reference counts of row `row`, or nil when they are missing.
    static func counts(_ row: Int) -> RowCounts? {
        row >= 0 && row < rowCounts.count ? rowCounts[row] : nil
    }

    /// Whether `a` and `b` agree within `tol`.
    static func near(_ a: Double, _ b: Double, _ tol: Double = StandingWaveGardenSceneTests.tolerance) -> Bool {
        abs(a - b) <= tol
    }

    /// Whether `a` and `b` agree within `tol` in every coordinate.
    static func near(_ a: Vec3, _ b: Vec3, _ tol: Double = StandingWaveGardenSceneTests.tolerance) -> Bool {
        abs(a.x - b.x) <= tol && abs(a.y - b.y) <= tol && abs(a.z - b.z) <= tol
    }

    /// Whether some position equals `target` within `tol`.
    static func present(_ points: [Vec3], _ target: Vec3,
                        _ tol: Double = StandingWaveGardenSceneTests.tolerance) -> Bool {
        for p in points where near(p, target, tol) { return true }
        return false
    }

    /// Whether some position has the x and y of the target within the tolerance (z not compared).
    static func presentXY(_ points: [Vec3], x: Double, y: Double) -> Bool {
        for p in points where near(p.x, x) && near(p.y, y) { return true }
        return false
    }

    /// Whether some position lies on the plane x = `plane` within the tolerance with its y within `half` of `across`.
    static func onXFace(_ points: [Vec3], plane: Double, across: Double, half: Double) -> Bool {
        for p in points where near(p.x, plane) && abs(p.y - across) <= half + 1e-6 { return true }
        return false
    }

    /// An axis-aligned bounding box.
    struct Box: Sendable {
        var lo: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
        var hi: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)

        /// Grows the box to hold `p`.
        mutating func add(_ p: Vec3) {
            lo = Vec3(min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z))
            hi = Vec3(max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z))
        }

        /// The midpoint of the box (the centre of a centrally symmetric piece).
        var mid: Vec3 { Vec3((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, (lo.z + hi.z) / 2) }
    }

    /// The bounding box of `points`.
    static func box(_ points: [Vec3]) -> Box {
        var result: Box = Box()
        for p in points { result.add(p) }
        return result
    }

    /// The consecutive runs of `size` positions; empty when `size` does not divide the count.
    static func runs(_ positions: [Vec3], size: Int) -> [[Vec3]] {
        guard size > 0, positions.count % size == 0 else { return [] }
        var result: [[Vec3]] = []
        var start: Int = 0
        while start < positions.count {
            result.append(Array(positions[start..<(start + size)]))
            start += size
        }
        return result
    }

    /// The socket post's centre and half length of a window lo … hi, computed here: (lo + hi) ÷ 64 and
    /// max((hi − lo) ÷ 64, 0.04).
    static func socketSpan(lo: Int, hi: Int) -> (centre: Double, half: Double) {
        (Double(lo + hi) / (2 * heightsPerWorld), max(Double(hi - lo) / (2 * heightsPerWorld), socketHalfMinimum))
    }

    /// The thorn band's centre and half height of a band lo … hi, computed here: (lo + hi) ÷ 64 and
    /// max((hi − lo) ÷ 64, 0.03).
    static func thornSpan(lo: Int, hi: Int) -> (centre: Double, half: Double) {
        (Double(lo + hi) / (2 * heightsPerWorld), max(Double(hi - lo) / (2 * heightsPerWorld), thornHalfMinimum))
    }

    // MARK: Inspection (independent of the compiler)

    /// Inspects every part of `snapshot`, its records and bounds. Position checks of a part whose mesh key is in
    /// `seen` are skipped (they passed or failed once already); vertex counts are checked on every part.
    static func inspect(_ level: Level, _ snapshot: Snapshot, label: String, seen: inout Set<String>) -> Inspection {
        var found: Inspection = Inspection()
        let row: Int = snapshot.detailTier
        guard let reference = counts(row), row < detailRows.count else {
            found.mapping.append("\(label): no reference counts for row \(row)")
            return found
        }
        let setting: GardenSetting = snapshot.setting
        let shown: GardenReadout = Field.readout(level, setting)
        for part in snapshot.parts {
            let name: String = "\(label) \(part.kind.rawValue) \(part.index)"
            if part.role != expectedRole(part.kind) { found.records.append("\(name): role \(part.role)") }
            let key: String = meshKey(part, level: level, setting: setting, row: row)
            let heavy: Bool = !seen.contains(key)
            seen.insert(key)
            switch part.kind {
            case .frame:
                inspectFrame(level, part: part, reference: reference, label: name, heavy: heavy, into: &found)
            case .membrane:
                guard part.index >= 0, part.index < shown.beds.count, part.index < level.beds.count else {
                    found.membranes.append("\(name): no such bed")
                    continue
                }
                inspectMembrane(shown.beds[part.index], adjustable: level.beds[part.index].allowedModes.count > 1,
                                part: part, reference: reference, label: name, heavy: heavy, into: &found)
            case .wall:
                guard part.index >= 0, part.index < level.walls.count, part.index < setting.walls.count else {
                    found.walls.append("\(name): no such wall")
                    continue
                }
                inspectWall(level.walls[part.index], position: setting.walls[part.index], part: part,
                            reference: reference, label: name, heavy: heavy, into: &found)
            case .seeds:
                inspectSeeds(level, readout: shown, part: part, reference: reference, label: name, into: &found)
            case .sockets:
                inspectSockets(level, part: part, reference: reference, label: name, heavy: heavy, into: &found)
            case .thorns:
                inspectThorns(level, part: part, reference: reference, label: name, heavy: heavy, into: &found)
            }
        }
        found.records += recordMismatches(level, snapshot, readout: shown, label: label)
        if let mismatch = boundsMismatch(snapshot) { found.bounds.append("\(label): \(mismatch)") }
        return found
    }

    /// The frame: two end posts, the ground line and one wall mark per allowed position of every adjustable wall.
    static func inspectFrame(_ level: Level, part: GardenScenePart, reference: RowCounts, label: String, heavy: Bool,
                             into found: inout Inspection) {
        let points: [Vec3] = part.mesh.positions
        var marks: [Int] = []
        for wall in level.walls where wall.allowedPositions.count > 1 { marks += wall.allowedPositions }
        let fixedPart: Int = 2 * reference.box + reference.capsule
        let wanted: Int = fixedPart + marks.count * reference.sphere
        if points.count != wanted { found.mapping.append("\(label): \(points.count) vertices, expected \(wanted)") }
        if reference.sphere > 0 && points.count >= fixedPart && (points.count - fixedPart) % reference.sphere == 0 {
            found.counts[5] += (points.count - fixedPart) / reference.sphere
        }
        guard heavy else { return }
        let far: Double = worldX(level.width)
        if !present(points, Vec3(-groundRadius, 0, groundZ)) || !present(points, Vec3(far + groundRadius, 0, groundZ)) {
            found.mapping.append("\(label): no ground line from 0 to width ÷ 8 at z −0.30")
        }
        for (index, centre) in [0.0, far].enumerated() {
            var post: [Vec3] = []
            for p in points where abs(p.x - centre) <= postSize.x / 2 + 1e-6 && abs(p.z) <= postSize.z / 2 + 1e-6 {
                post.append(p)
            }
            let b: Box = box(post)
            let lo: Vec3 = Vec3(centre - postSize.x / 2, -postSize.y / 2, -postSize.z / 2)
            let hi: Vec3 = Vec3(centre + postSize.x / 2, postSize.y / 2, postSize.z / 2)
            if post.count != reference.box || !near(b.lo, lo) || !near(b.hi, hi) {
                found.mapping.append("\(label): end post \(index) has \(post.count) vertices in \(b.lo) … \(b.hi)")
            }
        }
        for position in marks {
            let x: Double = worldX(position)
            if !present(points, Vec3(x, wallMarkY + wallMarkRadius, 0))
                || !present(points, Vec3(x, wallMarkY - wallMarkRadius, 0)) {
                found.marks.append("\(label): no wall mark at position \(position)")
            }
        }
    }

    /// A membrane: the strip through the bed's cell points and `mode` marks under the bed's middle.
    static func inspectMembrane(_ bed: GardenBed, adjustable: Bool, part: GardenScenePart, reference: RowCounts,
                                label: String, heavy: Bool, into found: inout Inspection) {
        var upper: [Vec3] = []
        var column: [Vec3] = []
        for p in part.mesh.positions {
            if p.y < columnCut { column.append(p) } else { upper.append(p) }
        }
        let wantedStrip: Int = reference.strip(bed.length + 1)
        if upper.count != wantedStrip {
            found.membranes.append("\(label): \(upper.count) strip vertices, expected \(wantedStrip)")
        }
        let shape: Int = adjustable ? reference.sphere : reference.box
        if column.count != bed.mode * shape {
            found.marks.append("\(label): \(column.count) column vertices for mode \(bed.mode)")
        }
        if shape > 0 && column.count % shape == 0 { found.counts[4] += column.count / shape }
        guard heavy else { return }
        // The cell points: the widest strip vertices (|z| = 0.20) lie exactly on them, and every cell has one.
        let profile: [Int] = Field.profile(bed)
        guard profile.count == bed.length + 1, profile.first == 0, profile.last == 0 else {
            found.membranes.append("\(label): profile \(profile) is not 0 at both bounds")
            return
        }
        var hit: [Bool] = [Bool](repeating: false, count: profile.count)
        var off: Int = 0
        var example: String = ""
        for p in upper where near(abs(p.z), membraneHalfWidth) {
            let cell: Int = Int((p.x * cellsPerWorld).rounded())
            let offset: Int = cell - bed.left
            let onCell: Bool = offset >= 0 && offset < profile.count && near(p.x, worldX(cell), exact)
                && near(p.y, worldY(profile[offset]), exact)
            if onCell {
                hit[offset] = true
            } else {
                off += 1
                if example.isEmpty { example = "\(p)" }
            }
        }
        if off > 0 { found.membranes.append("\(label): \(off) widest vertices off the cell points, \(example)") }
        for offset in 0..<hit.count where !hit[offset] {
            found.membranes.append("\(label): cell \(bed.left + offset) at height \(profile[offset]) missing")
        }
        // The mode marks: spheres (both y poles) when adjustable, cubes (both x faces) when fixed.
        let cx: Double = Double(bed.left + bed.right) / (2 * cellsPerWorld)
        for k in 0..<max(bed.mode, 0) {
            let cy: Double = modeTop - modeStep * Double(k)
            let sphere: Bool = presentXY(column, x: cx, y: cy + modeRadius)
                && presentXY(column, x: cx, y: cy - modeRadius)
            let cube: Bool = onXFace(column, plane: cx + modeCube / 2, across: cy, half: modeCube / 2)
                && onXFace(column, plane: cx - modeCube / 2, across: cy, half: modeCube / 2)
            if adjustable && !sphere { found.marks.append("\(label): mode mark \(k) is not a sphere at \(cy)") }
            if !adjustable && (sphere || !cube) {
                found.marks.append("\(label): mode mark \(k) is not a cube at \(cy)")
            }
        }
    }

    /// A wall: a capsule (poles at ±2.14) when it may move, else a bevelled box spanning ±0.04, ±2.10, ±0.04.
    static func inspectWall(_ wall: Wall, position: Int, part: GardenScenePart, reference: RowCounts, label: String,
                            heavy: Bool, into found: inout Inspection) {
        let points: [Vec3] = part.mesh.positions
        let adjustable: Bool = wall.allowedPositions.count > 1
        let wanted: Int = adjustable ? reference.capsule : reference.box
        if points.count != wanted { found.walls.append("\(label): \(points.count) vertices, expected \(wanted)") }
        guard heavy else { return }
        let x: Double = worldX(position)
        let b: Box = box(points)
        if adjustable {
            let reach: Double = wallHalfHeight + wallRadius
            if !present(points, Vec3(x, reach, 0)) || !present(points, Vec3(x, -reach, 0)) || !near(b.mid.x, x)
                || !near(b.lo.y, -reach) || !near(b.hi.y, reach) {
                found.walls.append("\(label): no capsule from −2.10 to 2.10 at x \(x): \(b.lo) … \(b.hi)")
            }
        } else {
            let lo: Vec3 = Vec3(x - postSize.x / 2, -wallHalfHeight, -postSize.z / 2)
            let hi: Vec3 = Vec3(x + postSize.x / 2, wallHalfHeight, postSize.z / 2)
            if !near(b.lo, lo) || !near(b.hi, hi) {
                found.walls.append("\(label): no lock box at x \(x): \(b.lo) … \(b.hi)")
            }
        }
    }

    /// The seeds: a bead per seed at (X ÷ 8, h ÷ 32, 0.30) and a rise from the ground line when h ≠ 0.
    static func inspectSeeds(_ level: Level, readout: GardenReadout, part: GardenScenePart, reference: RowCounts,
                             label: String, into found: inout Inspection) {
        let points: [Vec3] = part.mesh.positions
        guard readout.heights.count == level.seeds.count else {
            found.seeds.append("\(label): \(readout.heights.count) heights")
            return
        }
        var rises: Int = 0
        var beads: Int = 0
        for (index, seed) in level.seeds.enumerated() {
            let height: Int = readout.heights[index]
            let x: Double = worldX(seed.position)
            let y: Double = worldY(height)
            if present(points, Vec3(x, y + beadRadius, seedZ), exact)
                && present(points, Vec3(x, y - beadRadius, seedZ), exact) {
                beads += 1
            } else {
                found.seeds.append("\(label) seed \(index): no bead at position \(seed.position) height \(height)")
            }
            if height != 0 {
                rises += 1
                let sign: Double = height > 0 ? 1 : -1
                if !present(points, Vec3(x, -sign * riseRadius, seedZ))
                    || !present(points, Vec3(x, y + sign * riseRadius, seedZ)) {
                    found.seeds.append("\(label) seed \(index): no rise from 0 to \(height)")
                }
            } else if present(points, Vec3(x, riseRadius, seedZ)) || present(points, Vec3(x, -riseRadius, seedZ)) {
                found.seeds.append("\(label) seed \(index): a rise at height 0")
            }
        }
        let wanted: Int = level.seeds.count * reference.sphere + rises * reference.capsule
        if points.count != wanted {
            found.seeds.append("\(label): \(points.count) vertices, expected \(wanted) (\(rises) rises)")
        }
        found.counts[0] += beads
        let rest: Int = points.count - beads * reference.sphere
        if reference.capsule > 0 && rest >= 0 && rest % reference.capsule == 0 {
            found.counts[1] += rest / reference.capsule
        }
    }

    /// The sockets: one post per seed on its column at z = −0.30 from lo to hi, at least 0.08 long.
    static func inspectSockets(_ level: Level, part: GardenScenePart, reference: RowCounts, label: String,
                               heavy: Bool, into found: inout Inspection) {
        let points: [Vec3] = part.mesh.positions
        let wanted: Int = level.seeds.count * reference.capsule
        if points.count != wanted { found.places.append("\(label): \(points.count) vertices, expected \(wanted)") }
        if reference.capsule > 0 && points.count % reference.capsule == 0 {
            found.counts[2] += points.count / reference.capsule
        }
        guard heavy else { return }
        for (index, seed) in level.seeds.enumerated() {
            let span: (centre: Double, half: Double) = socketSpan(lo: seed.lo, hi: seed.hi)
            let x: Double = worldX(seed.position)
            let reach: Double = span.half + socketRadius
            if !present(points, Vec3(x, span.centre + reach, socketZ))
                || !present(points, Vec3(x, span.centre - reach, socketZ)) {
                found.places.append("\(label) seed \(index): no post over \(seed.lo) … \(seed.hi)")
            }
        }
    }

    /// The thorns: one band per thorn on its seed's column, at depth 0.30 + 0.001 · thorn.
    static func inspectThorns(_ level: Level, part: GardenScenePart, reference: RowCounts, label: String,
                              heavy: Bool, into found: inout Inspection) {
        let points: [Vec3] = part.mesh.positions
        guard points.count == level.thorns.count * reference.box else {
            found.places.append("\(label): \(points.count) vertices for \(level.thorns.count) bands")
            return
        }
        found.counts[3] += level.thorns.count
        guard heavy else { return }
        var used: [Bool] = [Bool](repeating: false, count: level.thorns.count)
        for (run, piece) in runs(points, size: reference.box).enumerated() {
            let b: Box = box(piece)
            let thorn: Int = Int(((b.mid.z - seedZ) / thornZStep).rounded())
            guard thorn >= 0, thorn < level.thorns.count, !used[thorn] else {
                found.places.append("\(label) band \(run): depth \(b.mid.z) names no free thorn")
                continue
            }
            used[thorn] = true
            let item: Thorn = level.thorns[thorn]
            guard item.seed >= 0, item.seed < level.seeds.count else { continue }
            let span: (centre: Double, half: Double) = thornSpan(lo: item.lo, hi: item.hi)
            let centre: Vec3 = Vec3(worldX(level.seeds[item.seed].position), span.centre,
                                    seedZ + thornZStep * Double(thorn))
            let size: Vec3 = b.hi - b.lo
            if !near(b.mid, centre) || !near(size, Vec3(thornWidth, 2 * span.half, thornDepth)) {
                found.places.append("\(label) thorn \(thorn): band \(b.lo) … \(b.hi), centre \(centre)")
            }
        }
    }

    /// The record mismatches against `readout`, the setting, the level and `judge` (US4 AC3).
    static func recordMismatches(_ level: Level, _ snapshot: Snapshot, readout shown: GardenReadout,
                                 label: String) -> [String] {
        var lines: [String] = []
        let setting: GardenSetting = snapshot.setting
        let judgement: String = Field.judge(level, setting).canonicalText
        if snapshot.judgement != judgement { lines.append("\(label): judgement \(snapshot.judgement), \(judgement)") }
        if snapshot.beds.count != shown.beds.count || shown.beds.count != level.beds.count {
            lines.append("\(label): \(snapshot.beds.count) bed records for \(shown.beds.count)")
        } else {
            for index in 0..<shown.beds.count {
                let record: GardenBedRecord = snapshot.beds[index]
                let bed: GardenBed = shown.beds[index]
                let same: Bool = record.bed == index && record.left == bed.left && record.right == bed.right
                    && record.mode == bed.mode && record.amplitude == bed.amplitude
                    && record.modeAdjustable == (level.beds[index].allowedModes.count > 1)
                if !same { lines.append("\(label) bed \(index): record \(record)") }
            }
        }
        if snapshot.walls.count != level.walls.count || setting.walls.count != level.walls.count {
            lines.append("\(label): \(snapshot.walls.count) wall records for \(level.walls.count)")
        } else {
            for index in 0..<level.walls.count {
                let record: GardenWallRecord = snapshot.walls[index]
                let same: Bool = record.wall == index && record.position == setting.walls[index]
                    && record.adjustable == (level.walls[index].allowedPositions.count > 1)
                if !same { lines.append("\(label) wall \(index): record \(record)") }
            }
        }
        if snapshot.seeds.count != level.seeds.count || shown.heights.count != level.seeds.count {
            lines.append("\(label): \(snapshot.seeds.count) seed records for \(level.seeds.count)")
        } else {
            for index in 0..<level.seeds.count {
                let record: GardenSeedRecord = snapshot.seeds[index]
                let seed: Seed = level.seeds[index]
                let height: Int = shown.heights[index]
                let inSocket: Bool = seed.lo <= height && height <= seed.hi
                let place: Bool = record.seed == index && record.position == seed.position
                    && record.place == shown.places[index].text && record.lo == seed.lo && record.hi == seed.hi
                if !place || record.height != height || record.inSocket != inSocket {
                    lines.append("\(label) seed \(index): record \(record)")
                }
            }
        }
        if snapshot.thorns.count != level.thorns.count || shown.sweeps.count != level.thorns.count {
            lines.append("\(label): \(snapshot.thorns.count) thorn records for \(level.thorns.count)")
        } else {
            for index in 0..<level.thorns.count {
                let record: GardenThornRecord = snapshot.thorns[index]
                let thorn: Thorn = level.thorns[index]
                let swept: ClosedRange<Int> = shown.sweeps[index]
                let snagged: Bool = swept.lowerBound <= thorn.hi && thorn.lo <= swept.upperBound
                let place: Bool = record.thorn == index && record.seed == thorn.seed && record.lo == thorn.lo
                    && record.hi == thorn.hi
                let state: Bool = record.low == swept.lowerBound && record.high == swept.upperBound
                    && record.snagged == snagged
                if !place || !state { lines.append("\(label) thorn \(index): record \(record)") }
            }
        }
        return lines
    }

    /// Why the bounds are not `MeshBounds.sphere(enclosing:)` of the parts or the camera not their authored framing;
    /// nil when both are.
    static func boundsMismatch(_ snapshot: Snapshot) -> String? {
        var meshes: [Mesh] = []
        for part in snapshot.parts { meshes.append(part.mesh) }
        let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
        if !near(snapshot.boundsCentre, sphere.centre) { return "centre \(snapshot.boundsCentre), \(sphere.centre)" }
        if abs(snapshot.boundsRadius - sphere.radius) > tolerance {
            return "radius \(snapshot.boundsRadius), expected \(sphere.radius)"
        }
        let framing: OrbitCamera = SphereFraming.authoredCamera(centre: snapshot.boundsCentre,
                                                                radius: snapshot.boundsRadius)
        if SceneCompiler.camera(snapshot) != framing { return "the camera does not frame the bounds" }
        return nil
    }

    /// The refusal of `compile` with these inputs, or nil when it succeeds.
    static func compileRefusal(_ level: Level, setting: GardenSetting, tier: Int) -> SceneError? {
        do throws(SceneError) {
            _ = try SceneCompiler.compile(level, setting: setting, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `compile` against an explicit budget, or nil when it succeeds.
    static func budgetRefusal(_ level: Level, setting: GardenSetting, budget: FamilyBudget) -> SceneError? {
        do throws(SceneError) {
            _ = try SceneCompiler.compile(level, setting: setting, tier: 0, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of a cache snapshot with these inputs, or nil when it succeeds.
    static func cacheRefusal(_ level: Level, setting: GardenSetting, tier: Int) -> SceneError? {
        var cache: GardenSceneCache = GardenSceneCache(level: level)
        do throws(SceneError) {
            _ = try cache.snapshot(setting: setting, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    // MARK: Hand-built levels (each valid under StandingWaveGardenLevel's rules)

    /// The smallest level, swg-001's shape: width 19, one wall over [4, 5, 6] at 5, beds of mode 1 and 2 (fixed) at
    /// amplitude 3, one seed at 7 with socket 22 … 26, no thorn: 6 parts.
    static func smallestLevel() throws(StandingWaveGardenError) -> Level {
        try Level(id: "swg-edge-smallest", width: 19, walls: [Wall(position: 5, allowedPositions: [4, 5, 6])],
                  beds: [Bed(mode: 1, allowedModes: [1], amplitude: 3), Bed(mode: 2, allowedModes: [2], amplitude: 3)],
                  seeds: [Seed(position: 7, lo: 22, hi: 26)], budget: 5)
    }

    /// Seeds of height 0: width 24, one wall over [8, 10] at 8; bed 0 mode 2 (fixed, amplitude 2), bed 1 mode 2 over
    /// [1, 2] (amplitude 3). At the start, seed 0 (position 8) stands on wall 0 and seed 1 (position 16) sits on a
    /// node of bed 1 (8 … 24 in mode 2: q = 24, S[24] = 0); both are beads only. A thorn 1 … 4 on seed 1 is clear.
    static func restLevel() throws(StandingWaveGardenError) -> Level {
        try Level(id: "swg-edge-rest", width: 24, walls: [Wall(position: 8, allowedPositions: [8, 10])],
                  beds: [Bed(mode: 2, allowedModes: [2], amplitude: 2),
                         Bed(mode: 2, allowedModes: [1, 2], amplitude: 3)],
                  seeds: [Seed(position: 8, lo: -2, hi: 2), Seed(position: 16, lo: -1, hi: 1)],
                  thorns: [Thorn(seed: 1, lo: 1, hi: 4)], budget: 5)
    }

    /// A seed below the ground line: width 16, a fixed wall at 8; bed 1 (8 … 16) in mode 3 over [1, 3] at amplitude 2,
    /// so seed 0 at 12 has height −32 (q = 36, S[36] = −16), in its socket −40 … −30; the thorn −20 … −10 below the
    /// ground line meets its rise −32 … 0: snagged.
    static func negativeLevel() throws(StandingWaveGardenError) -> Level {
        try Level(id: "swg-edge-negative", width: 16, walls: [Wall(position: 8, allowedPositions: [8])],
                  beds: [Bed(mode: 1, allowedModes: [1], amplitude: 2),
                         Bed(mode: 3, allowedModes: [1, 3], amplitude: 2)],
                  seeds: [Seed(position: 12, lo: -40, hi: -30)], thorns: [Thorn(seed: 0, lo: -20, hi: -10)],
                  budget: 5)
    }

    /// One-height windows and touching bands: width 20, a fixed wall at 10; seed 0 at 5 (height 16) with the socket
    /// 13 … 13 and the one-height thorn 40 … 40 (thorn 2); seed 1 at 15 (height 32 in mode 1) with the touching thorns
    /// 10 … 20 (thorn 0) and 20 … 30 (thorn 1).
    static func windowLevel() throws(StandingWaveGardenError) -> Level {
        try Level(id: "swg-edge-window", width: 20, walls: [Wall(position: 10, allowedPositions: [10])],
                  beds: [Bed(mode: 1, allowedModes: [1], amplitude: 1),
                         Bed(mode: 1, allowedModes: [1, 2], amplitude: 2)],
                  seeds: [Seed(position: 5, lo: 13, hi: 13), Seed(position: 15, lo: 30, hi: 34)],
                  thorns: [Thorn(seed: 1, lo: 10, hi: 20), Thorn(seed: 1, lo: 20, hi: 30),
                           Thorn(seed: 0, lo: 40, hi: 40)],
                  budget: 5)
    }

    /// Fixed and adjustable dials: width 30; wall 0 fixed at 10, wall 1 over [18, 20, 22] at 20; bed 0 fixed in mode
    /// 2, bed 1 over modes [1, 2, 3] at 1, bed 2 fixed in mode 3; seeds at 5, 15 and 25 with full sockets. Also the
    /// refusal level.
    static func kindsLevel() throws(StandingWaveGardenError) -> Level {
        try Level(id: "swg-edge-kinds", width: 30,
                  walls: [Wall(position: 10, allowedPositions: [10]),
                          Wall(position: 20, allowedPositions: [18, 20, 22])],
                  beds: [Bed(mode: 2, allowedModes: [2], amplitude: 1),
                         Bed(mode: 1, allowedModes: [1, 2, 3], amplitude: 2),
                         Bed(mode: 3, allowedModes: [3], amplitude: 1)],
                  seeds: [Seed(position: 5, lo: -64, hi: 64), Seed(position: 15, lo: -64, hi: 64),
                          Seed(position: 25, lo: -64, hi: 64)],
                  budget: 10)
    }

    /// The `certifiedImpossible` level: width 16, one wall over [6, 8] at 8, two fixed beds in mode 1 at amplitude 1,
    /// one seed at 4 with the unreachable socket 60 … 64.
    static func impossibleLevel(flag: Bool = true) throws(StandingWaveGardenError) -> Level {
        try Level(id: "swg-edge-impossible", width: 16, walls: [Wall(position: 8, allowedPositions: [6, 8])],
                  beds: [Bed(mode: 1, allowedModes: [1], amplitude: 1), Bed(mode: 1, allowedModes: [1], amplitude: 1)],
                  seeds: [Seed(position: 4, lo: 60, hi: 64)], budget: 6, certifiedImpossible: flag)
    }

    /// The allowed positions of wall `index` of the rules maximum: 8 consecutive positions from 10, 29, 48 or 67.
    static func maximumWallList(_ index: Int) -> [Int] {
        let first: Int = 10 + 19 * index
        var list: [Int] = []
        for k in 0..<8 { list.append(first + k) }
        return list
    }

    /// The rules maximum (tasks.md fixtures): width 96; 4 walls of 8 allowed positions (10 … 17, 29 … 36, 48 … 55,
    /// 67 … 74; starts 14, 32, 51, 70); 5 beds at mode 6 and amplitude 4, beds 0 … 2 adjustable over 1 … 6, beds 3
    /// and 4 fixed (8⁴ · 6³ = 884,736 settings); 12 seeds with full sockets; 12 thorns, one per seed at 20 … 30.
    /// 13 parts.
    static func maximumLevel() throws(StandingWaveGardenError) -> Level {
        var walls: [Wall] = []
        let starts: [Int] = [14, 32, 51, 70]
        for index in 0..<4 { walls.append(Wall(position: starts[index], allowedPositions: maximumWallList(index))) }
        var beds: [Bed] = []
        for index in 0..<5 {
            beds.append(Bed(mode: 6, allowedModes: index < 3 ? [1, 2, 3, 4, 5, 6] : [6], amplitude: 4))
        }
        let positions: [Int] = [3, 11, 20, 25, 40, 44, 58, 63, 77, 82, 88, 93]
        var seeds: [Seed] = []
        var thorns: [Thorn] = []
        for (index, position) in positions.enumerated() {
            seeds.append(Seed(position: position, lo: -64, hi: 64))
            thorns.append(Thorn(seed: index, lo: 20, hi: 30))
        }
        return try Level(id: "swg-edge-maximum", width: 96, walls: walls, beds: beds, seeds: seeds, thorns: thorns,
                         budget: 60)
    }

    /// One edge level with the settings it is compiled at.
    struct EdgeCase {
        let level: Level
        let settings: [GardenSetting]
    }

    /// The edge levels with the settings each is compiled at: the start, then every distinct setting one legal move
    /// away, in move order.
    static func edgeCases() throws -> [EdgeCase] {
        let levels: [Level] = [try smallestLevel(), try restLevel(), try negativeLevel(), try windowLevel(),
                               try kindsLevel(), try impossibleLevel(), try maximumLevel()]
        var result: [EdgeCase] = []
        for level in levels {
            let puzzle: Puzzle = Puzzle(level: level)
            var settings: [GardenSetting] = [level.startSetting]
            for move in puzzle.moves(in: level.startSetting) {
                if let next = puzzle.apply(move, to: level.startSetting), !settings.contains(next) {
                    settings.append(next)
                }
            }
            result.append(EdgeCase(level: level, settings: settings))
        }
        return result
    }

    // MARK: T-R03G1004-009 — every level becomes a scene (US1)

    @Test func everyCurriculumLevelCompiles() throws {
        let curriculum: StandingWaveGardenCurriculum = try Self.catalog()
        #expect(curriculum.entries.count == 100)
        #expect(Self.rowCounts.count == 4, "the reference shapes build")
        for row in Self.rowCounts {
            #expect(row.sphere != row.box && row.sphere != row.capsule && row.capsule != row.box,
                    "spheres, capsules and boxes count apart")
            #expect(row.stripPerPoint > 0)
        }
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800, "100 levels × 2 settings × 4 tiers")
        for record in records {
            #expect(record.failure == nil, "\(record.label): \(record.failure ?? "")")
            if record.failure != nil { continue }
            #expect(record.keys == record.expectedKeys, "\(record.label): parts \(record.keys)")
            #expect(record.echoesInputs, "\(record.label): the snapshot echoes its inputs")
            #expect(record.detailTier == record.tier, "\(record.label): no step-down on a curriculum level")
            #expect(record.inspection.counts == record.expectedCounts,
                    "\(record.label): beads, rises, posts, bands, mode and wall marks \(record.inspection.counts)")
            #expect(record.inspection.bounds.isEmpty, "\(record.inspection.bounds.prefix(2))")
        }
        let kinds: [GardenPartKind] = GardenPartKind.allCases
        #expect(kinds == [.frame, .membrane, .wall, .seeds, .sockets, .thorns])
        let raw: [String] = ["frame", "membrane", "wall", "seeds", "sockets", "thorns"]
        for (offset, kind) in kinds.enumerated() where offset < raw.count {
            #expect(kind.rawValue == raw[offset], "the digest names kind \(offset)")
        }
        #expect(GardenColorRole.allCases == [.frame, .membrane, .wall, .seed, .socket, .thorn])
        var withoutThorns: Int = 0
        for entry in curriculum.entries where entry.level.thorns.isEmpty { withoutThorns += 1 }
        print("PROBE scene-levels-without-thorns \(withoutThorns)")
    }

    @Test func worldMappingIsExact() throws {
        #expect(SceneCompiler.cellsPerWorld == 8)
        #expect(SceneCompiler.heightsPerWorld == 32)
        var off: Int = 0
        var example: String = ""
        let depths: [Double] = [0, 0.30, -0.30, 0.311]
        for position in 0...96 {
            for height in -64...64 {
                for z in depths {
                    let actual: Vec3 = SceneCompiler.world(position: position, height: height, z: z)
                    let wanted: Vec3 = Vec3(Double(position) / 8, Double(height) / 32, z)
                    if !Self.near(actual, wanted, Self.exact) {
                        off += 1
                        if example.isEmpty { example = "(\(position), \(height), \(z)) → \(actual)" }
                    }
                }
            }
        }
        #expect(off == 0, "\(off) world points off (X ÷ 8, h ÷ 32, z): \(example)")
        #expect(Self.near(SceneCompiler.world(position: 96, height: -64, z: 0.30), Vec3(12, -2, 0.30), 0),
                "width 96 is 12 world units; height −64 is −2")
        var lines: [String] = []
        for record in Self.sweep { lines += record.inspection.mapping }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
    }

    @Test func membranePassesThroughEveryCellHeight() throws {
        var lines: [String] = []
        for record in Self.sweep where record.failure == nil { lines += record.inspection.membranes }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        // Counterexample 1: at swg-002's target, seed 0 (position 12) lies in bed 1 (4 … 13, mode 1, amplitude 2)
        // at the table height 12 (q = 21, S[21] = 6), in its socket 12 … 14; the smooth sine would give about 10.94.
        guard let entry = try Self.entry("swg-002") else {
            Issue.record("swg-002 is missing")
            return
        }
        let level: Level = entry.level
        let shown: GardenReadout = Field.readout(level, entry.target)
        #expect(level.seeds.first?.position == 12 && level.seeds.first?.lo == 12 && level.seeds.first?.hi == 14)
        #expect(shown.heights == [12], "swg-002's target height \(shown.heights)")
        guard shown.beds.count == 2 else {
            Issue.record("swg-002 has \(shown.beds.count) beds")
            return
        }
        #expect(shown.beds[1].left == 4 && shown.beds[1].right == 13)
        #expect(shown.beds[1].mode == 1 && shown.beds[1].amplitude == 2, "\(shown.beds)")
        let profile: [Int] = Field.profile(shown.beds[1])
        #expect(profile.count == 10 && profile.first == 0 && profile.last == 0, "\(profile)")
        if profile.count == 10 { #expect(profile[8] == 12, "the profile at position 12 is the seed's height") }
        for tier in 0...3 {
            let snapshot: Snapshot = try SceneCompiler.compile(level, setting: entry.target, tier: tier)
            let membrane: [Vec3] = Self.positions(snapshot, .membrane, 1)
            let x: Double = 12.0 / 8
            var atCell: Bool = false
            var smooth: Bool = false
            for p in membrane where Self.near(abs(p.z), Self.membraneHalfWidth) && Self.near(p.x, x, Self.exact) {
                if Self.near(p.y, 12.0 / 32, Self.exact) { atCell = true }
                if abs(p.y - 10.94 / 32) < 0.01 / 32 { smooth = true }
            }
            #expect(atCell, "tier \(tier): the membrane passes through (12 ÷ 8, 12 ÷ 32)")
            #expect(!smooth, "tier \(tier): no smooth-sine point at position 12")
            if let seed = snapshot.seeds.first { #expect(seed.height == 12 && seed.inSocket, "\(seed)") }
            #expect(snapshot.judgement == "solved")
        }
        print("PROBE scene-membrane-cells swg-002 position 12 height 12")
    }

    @Test func modeMarksShowTheDial() throws {
        var lines: [String] = []
        var marks: Int = 0
        for record in Self.sweep where record.failure == nil {
            lines += record.inspection.marks
            marks += record.inspection.counts[4]
        }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        // Every mode of the adjustable bed beside the fixed ones (cubes) of the kinds level.
        let level: Level = try Self.kindsLevel()
        guard let reference = Self.counts(0) else {
            Issue.record("no reference counts")
            return
        }
        for mode in 1...3 {
            let board: GardenSetting = GardenSetting(walls: [10, 20], modes: [2, mode, 3])
            let snapshot: Snapshot = try SceneCompiler.compile(level, setting: board, tier: 0)
            var seen: Set<String> = []
            let inspection: Inspection = Self.inspect(level, snapshot, label: "kinds mode \(mode)", seen: &seen)
            #expect(inspection.marks.isEmpty && inspection.membranes.isEmpty, "\(inspection.all.prefix(3))")
            #expect(inspection.counts[4] == 2 + mode + 3, "mode marks \(inspection.counts[4])")
            var column0: Int = 0
            for p in Self.positions(snapshot, .membrane, 0) where p.y < Self.columnCut { column0 += 1 }
            var column1: Int = 0
            for p in Self.positions(snapshot, .membrane, 1) where p.y < Self.columnCut { column1 += 1 }
            #expect(column0 == 2 * reference.box, "the fixed bed shows 2 cubes")
            #expect(column1 == mode * reference.sphere, "the adjustable bed shows \(mode) spheres")
            if snapshot.beds.count == 3 {
                #expect(snapshot.beds[1].mode == mode && snapshot.beds[1].modeAdjustable)
                #expect(!snapshot.beds[0].modeAdjustable && !snapshot.beds[2].modeAdjustable)
            }
        }
        print("PROBE scene-mode-marks \(marks)")
    }

    @Test func wallsShowTheirState() throws {
        var lines: [String] = []
        var wallMarks: Int = 0
        for record in Self.sweep where record.failure == nil {
            lines += record.inspection.walls
            wallMarks += record.inspection.counts[5]
        }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        // The kinds level: wall 0 fixed (a lock box), wall 1 over [18, 20, 22] (a capsule); 3 wall marks.
        let level: Level = try Self.kindsLevel()
        guard let reference = Self.counts(0) else {
            Issue.record("no reference counts")
            return
        }
        for position in [18, 20, 22] {
            let board: GardenSetting = GardenSetting(walls: [10, position], modes: [2, 1, 3])
            let snapshot: Snapshot = try SceneCompiler.compile(level, setting: board, tier: 0)
            var seen: Set<String> = []
            let inspection: Inspection = Self.inspect(level, snapshot, label: "kinds wall \(position)", seen: &seen)
            #expect(inspection.walls.isEmpty && inspection.mapping.isEmpty, "\(inspection.all.prefix(3))")
            #expect(inspection.counts[5] == 3, "one mark per allowed position of the adjustable wall")
            #expect(Self.positions(snapshot, .wall, 0).count == reference.box, "the fixed wall is a lock box")
            #expect(Self.positions(snapshot, .wall, 1).count == reference.capsule, "the adjustable wall is a capsule")
            let frame: Snapshot = try SceneCompiler.compile(level, setting: level.startSetting, tier: 0)
            #expect(Self.part(snapshot, .frame, 0)?.mesh == Self.part(frame, .frame, 0)?.mesh,
                    "the frame does not depend on the setting")
            if snapshot.walls.count == 2 {
                #expect(snapshot.walls[1].position == position && snapshot.walls[1].adjustable)
                #expect(snapshot.walls[0].position == 10 && !snapshot.walls[0].adjustable)
            }
        }
        print("PROBE scene-wall-marks \(wallMarks)")
    }

    @Test func seedsRiseToTheirHeights() throws {
        var lines: [String] = []
        var beads: Int = 0
        var rises: Int = 0
        for record in Self.sweep where record.failure == nil {
            lines += record.inspection.seeds
            beads += record.inspection.counts[0]
            rises += record.inspection.counts[1]
        }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        #expect(beads > rises && rises > 0)
        guard let reference = Self.counts(0) else {
            Issue.record("no reference counts")
            return
        }
        // Counterexample 3: at swg-098's start, seed 4 (position 75) has height 30, above thorn 0's band 19 … 26,
        // yet its rise 0 … 30 meets the band: snagged.
        if let entry = try Self.entry("swg-098") {
            let level: Level = entry.level
            let start: GardenSetting = level.startSetting
            let shown: GardenReadout = Field.readout(level, start)
            guard level.seeds.count == 5, shown.heights.count == 5 else {
                Issue.record("swg-098 has \(level.seeds.count) seeds")
                return
            }
            #expect(level.seeds[4].position == 75 && shown.heights[4] == 30, "\(shown.heights)")
            #expect(level.thorns.first?.seed == 4 && level.thorns.first?.lo == 19 && level.thorns.first?.hi == 26)
            let snapshot: Snapshot = try SceneCompiler.compile(level, setting: start, tier: 0)
            let seeds: [Vec3] = Self.positions(snapshot, .seeds, 0)
            let x: Double = 75.0 / 8
            #expect(Self.present(seeds, Vec3(x, -Self.riseRadius, Self.seedZ)), "the rise starts on the ground line")
            #expect(Self.present(seeds, Vec3(x, 30.0 / 32 + Self.riseRadius, Self.seedZ)), "the rise reaches 30")
            #expect(Self.present(seeds, Vec3(x, 30.0 / 32 + Self.beadRadius, Self.seedZ), Self.exact))
            if let thorn = snapshot.thorns.first {
                #expect(thorn.seed == 4 && thorn.low == 0 && thorn.high == 30 && thorn.snagged, "\(thorn)")
            }
            // Seed 0 (position 9) stands on wall 0 at the start: a bead on the ground line, no rise.
            if let seed = snapshot.seeds.first { #expect(seed.place == "wall0" && seed.height == 0, "\(seed)") }
        } else {
            Issue.record("swg-098 is missing")
        }
        // swg-064's target: seed 0 on wall 0 (position 10) and seed 5 at a node of bed 3 (position 43, mode 4): two
        // beads with no rise among six seeds.
        if let entry = try Self.entry("swg-064") {
            let snapshot: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
            let shown: GardenReadout = Field.readout(entry.level, entry.target)
            #expect(shown.heights.count == 6 && shown.heights[0] == 0 && shown.heights[5] == 0, "\(shown.heights)")
            #expect(shown.places.first == GardenPlace.wall(0) && shown.places.last == GardenPlace.bed(3),
                    "\(shown.places)")
            var risen: Int = 0
            for height in shown.heights where height != 0 { risen += 1 }
            #expect(risen == 4)
            #expect(Self.positions(snapshot, .seeds, 0).count == 6 * reference.sphere + 4 * reference.capsule)
        } else {
            Issue.record("swg-064 is missing")
        }
        print("PROBE scene-seeds beads \(beads) rises \(rises)")
    }

    @Test func postsAndBandsSitOnTheirPlaces() throws {
        var lines: [String] = []
        var posts: Int = 0
        var bands: Int = 0
        for record in Self.sweep where record.failure == nil {
            lines += record.inspection.places
            posts += record.inspection.counts[2]
            bands += record.inspection.counts[3]
        }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        #expect(posts > 0 && bands > 0)
        // Counterexample 2: swg-015's seed 0 (position 2) has the socket 13 … 13: a post of the minimum length 0.08
        // centred on 13 ÷ 32 (poles 0.08 + 2 · 0.03 apart); the record keeps lo = hi.
        if let entry = try Self.entry("swg-015") {
            let seed: Seed? = entry.level.seeds.first
            #expect(seed?.position == 2 && seed?.lo == 13 && seed?.hi == 13)
            let snapshot: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
            let postPoints: [Vec3] = Self.positions(snapshot, .sockets, 0)
            let x: Double = 2.0 / 8
            let centre: Double = 13.0 / 32
            let reach: Double = 0.04 + Self.socketRadius
            #expect(Self.present(postPoints, Vec3(x, centre + reach, Self.socketZ)), "the post's top pole")
            #expect(Self.present(postPoints, Vec3(x, centre - reach, Self.socketZ)), "the post's bottom pole")
            if let record = snapshot.seeds.first { #expect(record.lo == 13 && record.hi == 13 && record.height == 13) }
        } else {
            Issue.record("swg-015 is missing")
        }
        // swg-062's thorn 0 (on seed 2, position 36) has the band −28 … −28: a band 0.06 high centred on −28 ÷ 32.
        if let entry = try Self.entry("swg-062"), let reference = Self.counts(0) {
            let thorn: Thorn? = entry.level.thorns.first
            #expect(thorn?.seed == 2 && thorn?.lo == -28 && thorn?.hi == -28)
            #expect(entry.level.seeds.count > 2 && entry.level.seeds[2].position == 36)
            let snapshot: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
            let band: [Vec3] = Self.positions(snapshot, .thorns, 0)
            #expect(band.count == reference.box, "one band")
            let b: Box = Self.box(band)
            #expect(Self.near(b.mid, Vec3(36.0 / 8, -28.0 / 32, Self.seedZ)), "\(b.mid)")
            #expect(Self.near(b.hi.y - b.lo.y, 0.06), "the band is 0.06 high: \(b.hi.y - b.lo.y)")
            if let record = snapshot.thorns.first { #expect(record.lo == -28 && record.hi == -28) }
        } else {
            Issue.record("swg-062 is missing")
        }
        print("PROBE scene-posts \(posts) bands \(bands)")
    }

    @Test func recordsEqualTheField() throws {
        var lines: [String] = []
        var checked: Int = 0
        for record in Self.sweep where record.failure == nil {
            lines += record.inspection.records
            checked += 1
        }
        #expect(checked == 800)
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
    }

    @Test func oneStepChangesOnlyItsParts() throws {
        let curriculum: StandingWaveGardenCurriculum = try Self.catalog()
        var steps: Int = 0
        for entry in curriculum.entries {
            let level: Level = entry.level
            let puzzle: Puzzle = Puzzle(level: level)
            var setting: GardenSetting = level.startSetting
            var previous: Snapshot = try SceneCompiler.compile(level, setting: setting, tier: 3)
            for move in entry.moves {
                guard let next = puzzle.apply(move, to: setting) else {
                    Issue.record("\(level.id) move \(move) refused")
                    break
                }
                let bedsBefore: [GardenBed] = Field.beds(level, setting)
                let bedsAfter: [GardenBed] = Field.beds(level, next)
                let wallsBefore: [Int] = setting.walls
                setting = next
                let current: Snapshot = try SceneCompiler.compile(level, setting: setting, tier: 3)
                steps += 1
                #expect(Self.partKeys(previous) == Self.partKeys(current))
                for index in 0..<min(previous.parts.count, current.parts.count) {
                    let before: GardenScenePart = previous.parts[index]
                    let after: GardenScenePart = current.parts[index]
                    let name: String = "\(level.id) move \(steps): \(before.kind.rawValue) \(before.index)"
                    switch before.kind {
                    case .frame, .sockets, .thorns:
                        #expect(before.mesh == after.mesh, "\(name) keeps its mesh")
                    case .membrane:
                        guard before.index < bedsBefore.count, before.index < bedsAfter.count else { continue }
                        let changed: Bool = bedsBefore[before.index] != bedsAfter[before.index]
                        #expect((before.mesh != after.mesh) == changed, "\(name) changes only with its bounds or mode")
                    case .wall:
                        guard before.index < wallsBefore.count, before.index < setting.walls.count else { continue }
                        let moved: Bool = wallsBefore[before.index] != setting.walls[before.index]
                        #expect((before.mesh != after.mesh) == moved, "\(name) changes only when it moves")
                    case .seeds:
                        break
                    }
                }
                previous = current
            }
            #expect(setting == entry.target, "\(level.id): the moves reach the target")
        }
        #expect(steps > 0)
        print("PROBE scene-one-step \(steps)")
    }

    // MARK: T-R03G1004-011 — bounded geometry on every tier (US2)

    @Test func everySceneFitsItsTier() throws {
        #expect(GardenSceneDetail.table.count == 4)
        for (index, row) in Self.detailRows.enumerated() where index < GardenSceneDetail.table.count {
            let detail: GardenSceneDetail = GardenSceneDetail.table[index]
            let actual: [Int] = [detail.tier, detail.stripSides, detail.sphereSegments, detail.capsuleSegments,
                                 detail.bevelSegments]
            #expect(actual == row, "detail row \(index) (research D5)")
        }
        var budgets: [FamilyBudget] = []
        for tier in 0...3 { budgets.append(try FamilyBudget.round3(.waveMathematics, tier: tier)) }
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800)
        for record in records where record.failure == nil {
            let budget: FamilyBudget = budgets[record.tier]
            #expect(record.vertexCount <= budget.maxVertices, "\(record.label): \(record.vertexCount) vertices")
            #expect(record.drawCalls <= budget.maxDrawCalls, "\(record.label): \(record.drawCalls) draw calls")
            #expect(record.drawCalls == record.keys.count, "\(record.label): one draw call per part")
            #expect(record.vertexCount == record.meshVertices, "\(record.label): the plan counts every mesh vertex")
        }
        // Tier 3 against tier 0 of the same level and setting: fewer vertices, the same parts, beads, rises, posts,
        // bands and marks; both membranes pass through the same cell points (the membrane inspection of each record).
        var largestRatio: Double = 0
        var group: Int = 0
        while group + 3 < records.count {
            let tier0: SceneRecord = records[group]
            let tier3: SceneRecord = records[group + 3]
            group += 4
            guard tier0.failure == nil, tier3.failure == nil, tier0.vertexCount > 0 else { continue }
            #expect(tier0.tier == 0 && tier3.tier == 3)
            let ratio: Double = Double(tier3.vertexCount) / Double(tier0.vertexCount)
            largestRatio = max(largestRatio, ratio)
            #expect(tier3.vertexCount < tier0.vertexCount,
                    "\(tier3.label): \(tier3.vertexCount) vs \(tier0.vertexCount) at tier 0")
            #expect(tier3.keys == tier0.keys, "\(tier3.label): same parts")
            #expect(tier3.inspection.counts == tier0.inspection.counts,
                    "\(tier3.label): same beads, rises, posts, bands and marks")
            #expect(tier3.inspection.membranes.isEmpty && tier0.inspection.membranes.isEmpty,
                    "\(tier3.label): both pass through every cell point")
        }
        print("PROBE tier3-ratio \(String(format: "%.3f", largestRatio))")
    }

    @Test func overBudgetStepsDown() throws {
        let entry: Entry = try Self.catalog().entries[0]
        let full: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
        #expect(full.detailTier == 0)
        let standard: FamilyBudget = try FamilyBudget.round3(.waveMathematics, tier: 0)
        let tight: FamilyBudget = try FamilyBudget(family: .waveMathematics, tier: 0,
                                                   maxInstances: standard.maxInstances,
                                                   maxDrawCalls: standard.maxDrawCalls,
                                                   maxVertices: full.vertexCount - 1)
        let stepped: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 0, budget: tight)
        #expect(stepped.tier == 0)
        #expect(stepped.detailTier == 1, "one vertex over the budget steps down one detail row")
        #expect(stepped.vertexCount <= tight.maxVertices)
        #expect(stepped.vertexCount < full.vertexCount)
        #expect(Self.partKeys(stepped) == Self.partKeys(full), "no part is dropped")
        #expect(stepped.beds == full.beds && stepped.walls == full.walls, "the records are kept")
        #expect(stepped.seeds == full.seeds && stepped.thorns == full.thorns && stepped.judgement == full.judgement)
        #expect(stepped.digest != full.digest, "the detail tier is part of the digest")
        var seen: Set<String> = []
        let inspection: Inspection = Self.inspect(entry.level, stepped, label: "stepped", seen: &seen)
        #expect(inspection.all.isEmpty, "\(inspection.all.prefix(3))")
        #expect(inspection.counts == Self.expectedCounts(entry.level, setting: entry.target),
                "no bead, rise, post, band or mark dropped")
        let tier1: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 1)
        #expect(stepped.vertexCount == tier1.vertexCount, "detail row 1 has tier 1's vertex count")
        #expect(stepped.parts == tier1.parts, "detail row 1 gives tier 1's meshes")
    }

    @Test func tooSmallBudgetIsRefused() throws {
        let entry: Entry = try Self.catalog().entries[0]
        let standard: FamilyBudget = try FamilyBudget.round3(.waveMathematics, tier: 0)
        let tiny: FamilyBudget = try FamilyBudget(family: .waveMathematics, tier: 0,
                                                  maxInstances: standard.maxInstances,
                                                  maxDrawCalls: standard.maxDrawCalls, maxVertices: 100)
        let refusal: SceneError? = Self.budgetRefusal(entry.level, setting: entry.target, budget: tiny)
        #expect(refusal?.reasonCode == Self.reasonCode)
        var isBudget: Bool = false
        if case .budget(let tier, let vertices)? = refusal {
            isBudget = true
            #expect(tier == 0, "the refusal names the requested tier")
            #expect(vertices > 100, "the refusal names the smallest detail's vertex count")
        }
        #expect(isBudget, "\(String(describing: refusal))")
    }

    // MARK: T-R03G1004-013 — well-formed meshes (US3)

    @Test func everyPartIsClosed() {
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800)
        var open: [String] = []
        var parts: Int = 0
        for record in records {
            parts += record.keys.count
            for line in record.openParts { open.append(line) }
        }
        #expect(open.isEmpty, "\(open.count) open meshes: \(open.prefix(5))")
        print("PROBE scene-closed-parts \(parts)")
    }

    @Test func edgeLevelsAreClosed() throws {
        var open: [String] = []
        var mismatches: [String] = []
        var maximumTier3: Int = 0
        let tier3: FamilyBudget = try FamilyBudget.round3(.waveMathematics, tier: 3)
        for edge in try Self.edgeCases() {
            let level: Level = edge.level
            #expect(edge.settings.count >= 2, "\(level.id): a legal move exists")
            var checked: Set<String> = []
            for (which, board) in edge.settings.enumerated() {
                for tier in 0...3 {
                    let label: String = "\(level.id) setting \(which) tier \(tier)"
                    let snapshot: Snapshot = try SceneCompiler.compile(level, setting: board, tier: tier)
                    #expect(Self.partKeys(snapshot) == Self.expectedKeys(level), "\(label): parts")
                    let budget: FamilyBudget = try FamilyBudget.round3(.waveMathematics, tier: tier)
                    #expect(snapshot.vertexCount <= budget.maxVertices, "\(label): \(snapshot.vertexCount) vertices")
                    #expect(snapshot.drawCalls == snapshot.parts.count, "\(label): one draw call per part")
                    #expect(snapshot.detailTier == tier, "\(label): fits its own detail row")
                    open += Self.keyedOpenParts(snapshot, label: label, checked: &checked)
                    var seen: Set<String> = []
                    let inspection: Inspection = Self.inspect(level, snapshot, label: label, seen: &seen)
                    mismatches += inspection.all
                    #expect(inspection.counts == Self.expectedCounts(level, setting: board),
                            "\(label): \(inspection.counts)")
                    if level.id == "swg-edge-maximum" && tier == 3 {
                        maximumTier3 = max(maximumTier3, snapshot.vertexCount)
                    }
                    if level.id == "swg-edge-impossible" {
                        #expect(snapshot.judgement == "impossible", "\(label): \(snapshot.judgement)")
                    }
                }
            }
        }
        #expect(open.isEmpty, "\(open.prefix(5))")
        #expect(mismatches.isEmpty, "\(mismatches.count): \(mismatches.prefix(5))")
        // The smallest level: 6 parts. The rules maximum: 13 parts within tier 3's budget.
        let smallest: Level = try Self.smallestLevel()
        let smallestKeys: [String] = ["frame 0", "membrane 0", "membrane 1", "wall 0", "seeds 0", "sockets 0"]
        #expect(Self.expectedKeys(smallest) == smallestKeys)
        let maximum: Level = try Self.maximumLevel()
        #expect(Self.expectedKeys(maximum).count == 13)
        #expect(maximum.walls.count == 4 && maximum.beds.count == 5 && maximum.seeds.count == 12)
        #expect(maximum.thorns.count == 12 && maximum.width == 96)
        #expect(maximum.settingCount == 884_736)
        #expect(maximumTier3 > 0 && maximumTier3 <= tier3.maxVertices, "\(maximumTier3) vertices at tier 3")
        guard let reference = Self.counts(0) else {
            Issue.record("no reference counts")
            return
        }
        // Seeds of height 0 (computed here, not assumed): on wall 0 and at a node of bed 1: beads only.
        let rest: Level = try Self.restLevel()
        let still: GardenReadout = Field.readout(rest, rest.startSetting)
        #expect(still.places == [.wall(0), .bed(1)] && still.heights == [0, 0], "\(still.places) \(still.heights)")
        let restScene: Snapshot = try SceneCompiler.compile(rest, setting: rest.startSetting, tier: 0)
        #expect(Self.positions(restScene, .seeds, 0).count == 2 * reference.sphere, "two beads, no rise")
        if restScene.thorns.count == 1 { #expect(!restScene.thorns[0].snagged, "a rise of 0 … 0 meets nothing") }
        // The negative seed: height −32, its rise runs down from the ground line through the thorn −20 … −10.
        let negative: Level = try Self.negativeLevel()
        let negativeScene: Snapshot = try SceneCompiler.compile(negative, setting: negative.startSetting, tier: 0)
        #expect(Field.readout(negative, negative.startSetting).heights == [-32])
        let column: [Vec3] = Self.positions(negativeScene, .seeds, 0)
        #expect(Self.present(column, Vec3(1.5, Self.riseRadius, Self.seedZ)), "the rise starts at the ground line")
        #expect(Self.present(column, Vec3(1.5, -1 - Self.riseRadius, Self.seedZ)), "the rise reaches −32 ÷ 32")
        let below: Box = Self.box(Self.positions(negativeScene, .thorns, 0))
        #expect(below.hi.y < 0 && Self.near(below.lo.y, -20.0 / 32) && Self.near(below.hi.y, -10.0 / 32))
        if let thorn = negativeScene.thorns.first {
            #expect(thorn.low == -32 && thorn.high == 0 && thorn.snagged, "\(thorn)")
        }
        #expect(negativeScene.judgement == "thornSnagged:0,-32,0", "\(negativeScene.judgement)")
        // The one-height windows and the touching bands: the lo = hi post spans 0.08 between its ends (poles 0.14
        // apart) centred on 13 ÷ 32; the one-height band is 0.06 high on 40 ÷ 32; band 0's top equals band 1's
        // bottom (20 ÷ 32), on depth planes 0.001 apart.
        let window: Level = try Self.windowLevel()
        let windowScene: Snapshot = try SceneCompiler.compile(window, setting: window.startSetting, tier: 0)
        let post: [Vec3] = Self.positions(windowScene, .sockets, 0)
        #expect(Self.present(post, Vec3(5.0 / 8, 13.0 / 32 + 0.07, Self.socketZ)))
        #expect(Self.present(post, Vec3(5.0 / 8, 13.0 / 32 - 0.07, Self.socketZ)))
        if windowScene.seeds.count == 2 { #expect(windowScene.seeds[0].lo == 13 && windowScene.seeds[0].hi == 13) }
        let bands: [[Vec3]] = Self.runs(Self.positions(windowScene, .thorns, 0), size: reference.box)
        #expect(bands.count == 3)
        if bands.count == 3 {
            var byThorn: [Int: Box] = [:]
            for piece in bands {
                let b: Box = Self.box(piece)
                byThorn[Int(((b.mid.z - Self.seedZ) / Self.thornZStep).rounded())] = b
            }
            if let first = byThorn[0], let second = byThorn[1], let third = byThorn[2] {
                #expect(Self.near(first.hi.y, 20.0 / 32) && Self.near(second.lo.y, 20.0 / 32), "the bands touch")
                #expect(Self.near(second.mid.z - first.mid.z, Self.thornZStep), "two depth planes")
                #expect(Self.near(third.hi.y - third.lo.y, 0.06) && Self.near(third.mid.y, 40.0 / 32))
            } else {
                Issue.record("the bands do not name thorns 0, 1 and 2")
            }
        }
        print("PROBE scene-maximum-vertices tier3 \(maximumTier3)")
    }

    // MARK: T-R03G1004-015 — the same scene everywhere, separate from the truth (US4)

    @Test func digestsArePinned() throws {
        let curriculum: StandingWaveGardenCurriculum = try Self.catalog()
        var seen: Set<String> = []
        for index in Self.pinnedIndices {
            let entry: Entry = curriculum.entries[index]
            let id: String = entry.level.id
            #expect(id == String(format: "swg-%03d", index + 1))
            let snapshot: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
            let again: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
            let digest: String = snapshot.digest
            print("PROBE scene-digest \(id) \(digest)")
            #expect(digest.count == 64)
            var hex: Bool = true
            for character in digest where !"0123456789abcdef".contains(character) { hex = false }
            #expect(hex, "\(id): lowercase hex")
            #expect(snapshot == again, "\(id): compiling twice gives an equal snapshot")
            #expect(digest == again.digest)
            seen.insert(digest)
            let pinned: String = Self.pinnedDigests[id] ?? "RECORD"
            if pinned != "RECORD" {
                #expect(digest == pinned, "\(id): pinned scene digest")
            }
        }
        #expect(seen.count == Self.pinnedIndices.count, "distinct digests")
        // The digest names the tier and the setting.
        let entry: Entry = curriculum.entries[0]
        let target: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
        let coarse: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 3)
        let start: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.level.startSetting, tier: 0)
        #expect(target.digest != coarse.digest && target.digest != start.digest)
    }

    @Test func replayGivesOneDigestPerMove() throws {
        let entry: Entry = try Self.catalog().entries[60]
        #expect(entry.level.id == "swg-061")
        let puzzle: Puzzle = Puzzle(level: entry.level)
        var passes: [[String]] = []
        for _ in 0..<2 {
            var setting: GardenSetting = puzzle.start
            var digests: [String] = []
            for move in entry.moves {
                guard let next = puzzle.apply(move, to: setting) else {
                    Issue.record("swg-061 move \(move) refused")
                    break
                }
                setting = next
                let snapshot: Snapshot = try SceneCompiler.compile(entry.level, setting: setting, tier: 0)
                digests.append(snapshot.digest)
            }
            #expect(setting == entry.target, "swg-061's moves reach its target")
            passes.append(digests)
        }
        #expect(!entry.moves.isEmpty)
        #expect(passes[0].count == entry.moves.count, "one digest per move")
        #expect(passes[0] == passes[1], "the replay gives the same digest list twice")
        print("PROBE scene-replay-moves \(passes[0].count)")
    }

    @Test func compilingLeavesThePlayStateUnchanged() throws {
        let entry: Entry = try Self.catalog().entries[0]
        var play: StandingWaveGardenPlay = StandingWaveGardenPlay(level: entry.level)
        if let move = entry.moves.first {
            _ = play.apply(.step(control: move.dial.controlID, direction: move.direction, tick: 1))
        }
        let before: StandingWaveGardenPlay = play
        let fingerprint: String = play.fingerprint
        let levelFingerprint: String = play.level.fingerprint
        #expect(play.moves == (entry.moves.isEmpty ? 0 : 1), "the move was taken")
        for tier in 0...3 {
            _ = try SceneCompiler.compile(play.level, setting: play.setting, tier: tier)
        }
        var cache: GardenSceneCache = GardenSceneCache(level: play.level)
        _ = try cache.snapshot(setting: play.setting, tier: 0)
        _ = try cache.snapshot(setting: entry.target, tier: 0)
        _ = Self.compileRefusal(play.level, setting: play.setting, tier: 4)
        #expect(play == before, "the play is unchanged")
        #expect(play.fingerprint == fingerprint, "the play fingerprint is unchanged")
        #expect(play.level == entry.level, "the level is unchanged")
        #expect(play.level.fingerprint == levelFingerprint, "the level fingerprint is unchanged")
    }

    @Test func cacheEqualsCompileAndReuses() throws {
        let curriculum: StandingWaveGardenCurriculum = try Self.catalog()
        // swg-061, or the first later level whose moves number at least 3.
        var chosen: Entry? = nil
        for entry in curriculum.entries where entry.index >= 60 && entry.moves.count >= 3 {
            chosen = entry
            break
        }
        guard let entry = chosen else {
            Issue.record("no curriculum level from swg-061 on has 3 or more moves")
            return
        }
        let level: Level = entry.level
        let puzzle: Puzzle = Puzzle(level: level)
        // The build keys of research D7: a membrane part per (row, bed, left, right, mode), a wall part per (row,
        // wall, position), the frame, sockets and thorns once per row.
        var membraneKeys: Set<String> = []
        var wallKeys: Set<String> = []
        func note(_ setting: GardenSetting, row: Int) {
            for (index, bed) in Field.beds(level, setting).enumerated() {
                membraneKeys.insert("\(row) \(index) \(bed.left) \(bed.right) \(bed.mode)")
            }
            for (index, position) in setting.walls.enumerated() { wallKeys.insert("\(row) \(index) \(position)") }
        }
        var cache: GardenSceneCache = GardenSceneCache(level: level)
        var setting: GardenSetting = level.startSetting
        let first: Snapshot = try cache.snapshot(setting: setting, tier: 0)
        note(setting, row: 0)
        let compiledFirst: Snapshot = try SceneCompiler.compile(level, setting: setting, tier: 0)
        #expect(first == compiledFirst, "the cache equals compile")
        #expect(cache.levelBuilds == 1, "one level build for row 0")
        #expect(cache.membraneBuilds == level.beds.count, "one membrane part per bed")
        #expect(cache.wallBuilds == level.walls.count, "one wall part per wall")
        let again: Snapshot = try cache.snapshot(setting: setting, tier: 0)
        #expect(again == first)
        #expect(cache.levelBuilds == 1 && cache.membraneBuilds == level.beds.count
                    && cache.wallBuilds == level.walls.count, "a repeat builds no level, membrane or wall part")
        var previous: Snapshot = first
        for change in 0..<3 {
            let move: Puzzle.Move = entry.moves[change]
            guard let next = puzzle.apply(move, to: setting) else {
                Issue.record("\(level.id) move \(change) refused")
                return
            }
            setting = next
            note(setting, row: 0)
            let cached: Snapshot = try cache.snapshot(setting: setting, tier: 0)
            let compiled: Snapshot = try SceneCompiler.compile(level, setting: setting, tier: 0)
            #expect(cached == compiled, "change \(change): the cache equals compile")
            #expect(cached.digest == compiled.digest)
            #expect(cache.levelBuilds == 1, "change \(change): the level parts are reused")
            #expect(cache.membraneBuilds == membraneKeys.count, "change \(change): only new membrane keys")
            #expect(cache.wallBuilds == wallKeys.count, "change \(change): only new wall keys")
            for index in 0..<min(previous.parts.count, cached.parts.count) {
                let before: GardenScenePart = previous.parts[index]
                let after: GardenScenePart = cached.parts[index]
                if before.kind == .frame || before.kind == .sockets || before.kind == .thorns {
                    #expect(before.mesh == after.mesh, "change \(change): \(before.kind.rawValue) keeps its mesh")
                }
            }
            previous = cached
        }
        // Back to the start setting: every membrane and wall part is cached already.
        let membranes: Int = cache.membraneBuilds
        let wallParts: Int = cache.wallBuilds
        let back: Snapshot = try cache.snapshot(setting: level.startSetting, tier: 0)
        #expect(back == first, "back at the start setting")
        #expect(cache.membraneBuilds == membranes && cache.wallBuilds == wallParts && cache.levelBuilds == 1,
                "settings seen before are reused")
        // Each further row builds its level parts once.
        for tier in 1...3 {
            note(entry.target, row: tier)
            let cached: Snapshot = try cache.snapshot(setting: entry.target, tier: tier)
            let compiled: Snapshot = try SceneCompiler.compile(level, setting: entry.target, tier: tier)
            #expect(cached == compiled, "tier \(tier): the cache equals compile")
            #expect(cache.levelBuilds == 1 + tier, "tier \(tier): one level build per row")
            #expect(cache.membraneBuilds == membraneKeys.count, "tier \(tier): membrane parts per row")
            #expect(cache.wallBuilds == wallKeys.count, "tier \(tier): wall parts per row")
        }
        print("PROBE scene-cache \(level.id) levelBuilds \(cache.levelBuilds) membraneBuilds \(cache.membraneBuilds) "
              + "wallBuilds \(cache.wallBuilds)")
    }

    /// FR-R03G1004-010, research D7 (the R03-G08-04 lesson): after one mode step of bed 0 of swg-061, the cache builds
    /// exactly one membrane part (the new key), no wall part, and every other membrane and every wall keeps its mesh
    /// digest.
    @Test func unchangedPartsAreReused() throws {
        guard let entry = try Self.entry("swg-061") else {
            Issue.record("swg-061 is missing")
            return
        }
        let level: Level = entry.level
        let start: GardenSetting = level.startSetting
        #expect((level.beds.first?.allowedModes.count ?? 0) > 1, "swg-061's bed 0 turns")
        guard let stepped = Field.stepped(level, start, dial: .mode(bed: 0), direction: 1) else {
            Issue.record("swg-061's bed 0 does not step")
            return
        }
        var cache: GardenSceneCache = GardenSceneCache(level: level)
        let before: Snapshot = try cache.snapshot(setting: start, tier: 0)
        let membranes: Int = cache.membraneBuilds
        let wallParts: Int = cache.wallBuilds
        let after: Snapshot = try cache.snapshot(setting: stepped, tier: 0)
        #expect(cache.membraneBuilds == membranes + 1, "exactly one new membrane part")
        #expect(cache.wallBuilds == wallParts, "no new wall part")
        var compared: Int = 0
        for index in 0..<min(before.parts.count, after.parts.count) {
            let old: GardenScenePart = before.parts[index]
            let new: GardenScenePart = after.parts[index]
            guard old.kind == new.kind, old.kind == .membrane || old.kind == .wall else { continue }
            if old.kind == .membrane && old.index == 0 {
                #expect(old.mesh.digest != new.mesh.digest, "the stepped bed shows its new mode")
            } else {
                #expect(old.mesh.digest == new.mesh.digest, "\(old.kind.rawValue) \(old.index) keeps its mesh")
                compared += 1
            }
        }
        #expect(compared == level.beds.count - 1 + level.walls.count)
        #expect(level.beds.count >= 2, "swg-061 has a bed that does not change in this step")
    }

    /// Research D7 and spec §Memory: at most 256 membrane and wall parts per detail row, the oldest dropped first.
    /// 300 settings of the rules maximum (tier 3) turning bed 1's mode fastest, then wall 1, then wall 0: 300
    /// distinct bed-1 keys, 317 membrane keys and 17 wall keys in all. Snapshots still equal `compile`; a second pass
    /// over the same settings must build at least 317 − 256 membrane parts again, which an uncapped cache would not.
    @Test func partCacheIsCapped() throws {
        let level: Level = try Self.maximumLevel()
        let start: GardenSetting = level.startSetting
        let list0: [Int] = Self.maximumWallList(0)
        let list1: [Int] = Self.maximumWallList(1)
        var settings: [GardenSetting] = []
        var membraneKeys: Set<String> = []
        var wallKeys: Set<String> = []
        for i in 0..<300 {
            var board: GardenSetting = start
            board.modes[1] = i % 6 + 1
            board.walls[1] = list1[(i / 6) % 8]
            board.walls[0] = list0[(i / 48) % 8]
            settings.append(board)
            for (index, bed) in Field.beds(level, board).enumerated() {
                membraneKeys.insert("\(index) \(bed.left) \(bed.right) \(bed.mode)")
            }
            for (index, position) in board.walls.enumerated() { wallKeys.insert("\(index) \(position)") }
        }
        #expect(Set(settings).count == 300, "300 distinct settings")
        #expect(membraneKeys.count == 317 && wallKeys.count == 17, "\(membraneKeys.count) \(wallKeys.count)")
        var cache: GardenSceneCache = GardenSceneCache(level: level)
        for (i, board) in settings.enumerated() {
            let cached: Snapshot = try cache.snapshot(setting: board, tier: 3)
            if i % 50 == 0 || i == settings.count - 1 {
                let compiled: Snapshot = try SceneCompiler.compile(level, setting: board, tier: 3)
                #expect(cached == compiled, "key \(i): the cache equals compile")
            }
        }
        let firstPass: Int = cache.membraneBuilds
        #expect(firstPass >= membraneKeys.count, "every membrane key built at least once: \(firstPass)")
        #expect(cache.wallBuilds >= wallKeys.count, "every wall key built at least once: \(cache.wallBuilds)")
        if let last = settings.last {
            let builds: Int = cache.membraneBuilds
            _ = try cache.snapshot(setting: last, tier: 3)
            #expect(cache.membraneBuilds == builds, "the newest keys stay cached")
        }
        let beforeSecond: Int = cache.membraneBuilds
        for board in settings { _ = try cache.snapshot(setting: board, tier: 3) }
        let rebuilt: Int = cache.membraneBuilds - beforeSecond
        #expect(rebuilt >= membraneKeys.count - 256, "at most 256 parts held per row: \(rebuilt) rebuilt")
        let oldest: Snapshot = try cache.snapshot(setting: settings[0], tier: 3)
        let oldestCompiled: Snapshot = try SceneCompiler.compile(level, setting: settings[0], tier: 3)
        #expect(oldest == oldestCompiled, "after the evictions the cache still equals compile")
        #expect(cache.levelBuilds == 1, "one row used")
        print("PROBE scene-part-cache first \(firstPass) second-pass \(rebuilt) walls \(cache.wallBuilds)")
    }

    /// The R03-G08-04 lesson (FR-R03G1004-011): the closing judgement line of the digest separates a
    /// `certifiedImpossible` level from its physical twin, whose parts are equal.
    @Test func impossibleLevelDigestsApart() throws {
        let impossible: Level = try Self.impossibleLevel()
        let twin: Level = try Self.impossibleLevel(flag: false)
        #expect(impossible.certifiedImpossible && !twin.certifiedImpossible)
        let setting: GardenSetting = impossible.startSetting
        let a: Snapshot = try SceneCompiler.compile(impossible, setting: setting, tier: 0)
        let b: Snapshot = try SceneCompiler.compile(twin, setting: setting, tier: 0)
        #expect(a.parts == b.parts, "the garden is physical: equal parts")
        #expect(a.beds == b.beds && a.walls == b.walls && a.seeds == b.seeds && a.thorns == b.thorns,
                "equal records")
        #expect(a.judgement == "impossible", "\(a.judgement)")
        #expect(b.judgement == Field.physicalJudge(twin, setting).canonicalText, "\(b.judgement)")
        #expect(a.judgement != b.judgement, "the judgements differ")
        #expect(a.digest != b.digest, "the digests differ")
        print("PROBE scene-judgement impossible \(a.judgement) twin \(b.judgement)")
    }

    @Test func refusals() throws {
        let level: Level = try Self.kindsLevel()
        // Wall 0 fixed at 10, wall 1 over [18, 20, 22]; bed 0 fixed in mode 2, bed 1 over [1, 2, 3], bed 2 fixed in 3.
        let walls: [Int] = [10, 20]
        let modes: [Int] = [2, 1, 3]
        struct Case {
            let label: String
            let walls: [Int]
            let modes: [Int]
            let tier: Int
            let expected: StandingWaveGardenSceneError
        }
        let wallCount: StandingWaveGardenSceneError = .setting(reason: "walls count")
        let modeCount: StandingWaveGardenSceneError = .setting(reason: "modes count")
        let cases: [Case] = [
            Case(label: "tier -1", walls: walls, modes: modes, tier: -1, expected: .tier(-1)),
            Case(label: "tier 4", walls: walls, modes: modes, tier: 4, expected: .tier(4)),
            Case(label: "tier before the setting", walls: [10], modes: modes, tier: 4, expected: .tier(4)),
            Case(label: "too few walls", walls: [10], modes: modes, tier: 0, expected: wallCount),
            Case(label: "too many walls", walls: [10, 20, 22], modes: modes, tier: 0, expected: wallCount),
            Case(label: "too few modes", walls: walls, modes: [2, 1], tier: 0, expected: modeCount),
            Case(label: "too many modes", walls: walls, modes: [2, 1, 3, 3], tier: 0, expected: modeCount),
            Case(label: "walls count before modes count", walls: [10], modes: [2], tier: 0, expected: wallCount),
            Case(label: "counts before values", walls: [11, 20], modes: [2, 1], tier: 0, expected: modeCount),
            Case(label: "wall outside its allowed list", walls: [10, 21], modes: modes, tier: 0,
                 expected: .setting(reason: "wall 1")),
            Case(label: "fixed wall moved", walls: [12, 20], modes: modes, tier: 0,
                 expected: .setting(reason: "wall 0")),
            Case(label: "wall 0 before wall 1", walls: [12, 21], modes: modes, tier: 0,
                 expected: .setting(reason: "wall 0")),
            Case(label: "mode outside its allowed list", walls: walls, modes: [2, 4, 3], tier: 0,
                 expected: .setting(reason: "mode 1")),
            Case(label: "mode 0", walls: walls, modes: [2, 0, 3], tier: 0, expected: .setting(reason: "mode 1")),
            Case(label: "fixed mode moved", walls: walls, modes: [3, 1, 3], tier: 0,
                 expected: .setting(reason: "mode 0")),
            Case(label: "last fixed mode moved", walls: walls, modes: [2, 1, 4], tier: 0,
                 expected: .setting(reason: "mode 2")),
            Case(label: "walls before modes", walls: [10, 21], modes: [3, 1, 3], tier: 0,
                 expected: .setting(reason: "wall 1")),
            Case(label: "bed 0 before bed 1", walls: walls, modes: [3, 4, 3], tier: 0,
                 expected: .setting(reason: "mode 0")),
        ]
        for check in cases {
            let candidate: GardenSetting = GardenSetting(walls: check.walls, modes: check.modes)
            let refusal: SceneError? = Self.compileRefusal(level, setting: candidate, tier: check.tier)
            let cached: SceneError? = Self.cacheRefusal(level, setting: candidate, tier: check.tier)
            #expect(refusal == check.expected, "\(check.label): \(String(describing: refusal))")
            #expect(refusal?.reasonCode == Self.reasonCode, "\(check.label): reason code")
            #expect(cached == refusal, "\(check.label): the cache refuses the same way")
            #expect(cached?.reasonCode == Self.reasonCode, "\(check.label): cache reason code")
        }
        #expect(cases.count >= 5)
        let turnedBoard: GardenSetting = GardenSetting(walls: [10, 22], modes: [2, 3, 3])
        let turned: SceneError? = Self.compileRefusal(level, setting: turnedBoard, tier: 0)
        #expect(turned == nil, "a board with every adjustable dial turned compiles: \(String(describing: turned))")
        let start: SceneError? = Self.compileRefusal(level, setting: level.startSetting, tier: 3)
        #expect(start == nil, "the start setting compiles: \(String(describing: start))")
        let mesh: SceneError = .mesh(part: "membrane 0", reason: "open")
        #expect(mesh.reasonCode == Self.reasonCode)
        let budget: SceneError = .budget(tier: 3, vertices: 60_000)
        #expect(budget.reasonCode == Self.reasonCode)
    }

    @Test func probeCompileTimeOfTheLargestLevel() throws {
        let curriculum: StandingWaveGardenCurriculum = try Self.catalog()
        // The largest scene: the most tier-0 vertices at a target setting in the sweep (the first on a tie).
        var largest: Int = 0
        var most: Int = -1
        for record in Self.sweep where record.failure == nil && record.which == 1 && record.tier == 0 {
            if record.vertexCount > most {
                most = record.vertexCount
                largest = record.entryIndex
            }
        }
        let entry: Entry = curriculum.entries[largest]
        _ = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let snapshot: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
        let elapsed: Duration = clock.now - started
        print("PROBE scene-compile-ms \(entry.level.id) \(String(format: "%.3f", Self.milliseconds(elapsed))) "
              + "vertices \(snapshot.vertexCount) walls \(entry.level.walls.count) seeds \(entry.level.seeds.count) "
              + "thorns \(entry.level.thorns.count)")
        #expect(snapshot.parts.count == Self.expectedKeys(entry.level).count)
    }
}
