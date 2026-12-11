// PolarWaveglassSceneTests — feature R03-G09-04 T-R03G0904-008, 010, 012 and 014 (agent B) (FR-R03G0904-001 … 012;
// SC-R03G0904-001 … 005, 007, 008; spec US1 … US4, edge cases and counterexamples 1 … 3; research D2 … D7;
// contracts/scene.md). The 100 curriculum levels are loaded once (`PolarCurriculum.load()`), and the 800 scenes
// (100 levels × start and target settings × tiers 0 … 3) are compiled once per process, in parallel, with
// `PolarWaveglassSceneCompiler.compile`, into a shared static of compact records (part keys, totals, the counted crest
// beads, petal marks, amplitude marks, posts and bands, closure problems and the mismatch lists of every check) that
// the count, mapping, outline, crest, lens, place, record, budget and closure tests reuse.
//
// Checked independently of the compiler, from the vertex positions alone (spec clarifications 1 and 2, research D2 and
// D3). One radius unit is 1/64 world unit; spoke j points at 2π j ÷ 24 counter-clockwise from +x; R = (base + 16 ·
// Σ largest allowed amplitude) ÷ 64; lens i of L sits at H = (0.9 (i − (L − 1) ÷ 2), −(R + 0.9), 0).
// - Frame: a hub sphere (radius 0.10) at (0, 0, 0.10), whose poles lie at (0, ±0.10, 0.10), and per spoke a capsule
//   (radius 0.02) from R + 0.25 to R + 0.45, whose poles lie at R + 0.23 and R + 0.47 on the spoke at z = 0.
// - Disk: every vertex at z = ±0.05; the front cap holds each spoke point (r ÷ 64 on its spoke) within 1e-9; every
//   vertex's radius lies in its sector's exact sweep ÷ 64 within 1e-9 (counterexample 1).
// - Rim: the vertex count is the shared closed tube's (24 · samples points) plus one bead sphere per crest. The tube
//   (radius 0.035 at z = 0.05) never rises above z = 0.085, so every rim vertex above z = 0.0851 is a bead vertex:
//   their number is the crest count times the vertices of a reference bead above that height, each lies within 0.08
//   of a crest's spoke point at z = 0.12, and each crest's bead has both poles (the shared sphere's poles lie on its
//   y axis at ± its radius) at that spoke point ± (0, 0.08, 0) within 1e-9 (counterexample 3).
// - Lens: the part splits at y = H.y − 0.33 into the amplitude column below (marks from y − 0.38, spacing 0.10) and
//   the rest above (the centre, the pointer reaching at most y − 0.31 and the petal ring reaching at most y − 0.26).
//   Both halves are checked by vertex-count arithmetic with the shared shapes of the detail row (sphere, bevelled
//   cube, capsule). Mark shapes are found in the xy plane only (z is not asserted): a sphere mark by both its y poles,
//   a cube mark by vertices on its two x (petals) or y (amplitude) face planes. The centre is a sphere (both poles at
//   H ± (0, 0.10)) when the twist may turn, else a lock cube (face planes at H.x ± 0.09, no 0.10 poles). The pointer
//   is found by its reach: the largest projection of (p − H) on the direction 15° · twist is 0.28 + 0.03 within 1e-9,
//   and every other of the 24 spoke directions reaches less than 0.305 (a neighbouring direction reaches about 0.30).
// - Gates: the part splits into runs of one capsule's vertex count; a run's bounding-box midpoint (a capsule is
//   centrally symmetric) lies at radius (lo + hi) ÷ 128 on its gate's spoke at z = 0.14, and its reach along the spoke
//   is h + 0.035 with h = max((hi − lo) ÷ 128, 0.06) (counterexample 2).
// - Shards: the part splits into runs of one band's vertex count; a run's z midpoint names its shard index
//   (0.09 + 0.0005 · shard, half depth 0.02); its radii span max(c − w, 0) … c + w with c = (lo + hi) ÷ 128 and
//   w = max((hi − lo) ÷ 128, 0.03), and every vertex lies within the sector's 15° (1e-9).
// Records equal `radii`, `readout`, the setting and `judge`. Budgets: every scene fits
// `FamilyBudget.round3(.waveMathematics, tier:)`, tier 3 strictly below tier 0 with the same counts
// (`PROBE tier3-ratio`); a budget one vertex below the tier-0 count steps down one row; 100 vertices are refused with
// `.budget`. Every part validates closed, also on hand-built edge levels (pw-001's shape, a constant rim with no crest,
// a lo = hi gate with touching bands, fixed and adjustable lenses, a `certifiedImpossible` level, the rules maximum).
// Five digests are pinned ("RECORD" until two host runs agree; the test always prints
// `PROBE scene-digest <id> <hex>`); pw-061's moves give the same digest list twice; compiling leaves the play
// fingerprint unchanged; the cache equals `compile`, rebuilds per research D7 and holds at most 256 lens parts per
// row; refusals carry "r3-g09.scene" in the order of research D6; `PROBE scene-compile-ms` for the largest curriculum
// scene (printed only, never asserted).
//
// Explicit types, plain loops, no time assertion, no closure literals in arrays, no random draw.
import Foundation
import PolarWaveglassCore
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import PolarWaveglassScene

/// The scene compiler tests of Polar Waveglass (R03-G09-04): counts, world mapping, the outline, crest beads, lenses,
/// posts and bands, records, tier budgets, closure, edge levels, pinned digests, the cache and the refusals.
@Suite("PolarWaveglassScene")
struct PolarWaveglassSceneTests {
    typealias SceneCompiler = PolarWaveglassSceneCompiler
    typealias Level = PolarWaveglassLevel
    typealias Lens = PolarWaveglassLevel.Lens
    typealias Gate = PolarWaveglassLevel.Gate
    typealias Shard = PolarWaveglassLevel.Shard
    typealias Snapshot = PolarSceneSnapshot
    typealias SceneError = PolarWaveglassSceneError
    typealias Entry = PolarCurriculumEntry
    typealias Rim = PolarWaveglassRim
    typealias Puzzle = PolarWaveglassPuzzle

    /// The scene reason code of every refusal.
    static let reasonCode: String = "r3-g09.scene"
    /// The pinned scene digests of pw-001, pw-021, pw-041, pw-061 and pw-081 at their target settings, tier 0
    /// ("RECORD" until T-R03G0904-016 pins them after two agreeing host runs).
    static let pinnedDigests: [String: String] = [
        "pw-001": "a346d02a1e46daa7cd673435d593b9e646564a75715c00e15a525c3e1a1e5df6",
        "pw-021": "cc8e6675b1b978a43ad78fe2607318e7acb07a7da0bb69cb94d487ec6d76c0ac",
        "pw-041": "ecdec35044b86cc49ba2a5add08142e8fb1751351cb35b0879091be424740843",
        "pw-061": "b511b24f7277f0592223e0f22a234a17b9c01b504320f6d0cf626566db70a537",
        "pw-081": "8e3364332551ef2ae5b2bfba70786685ac92291478250c25def0f45b6be74e76",
    ]
    /// The catalog indices of the pinned levels.
    static let pinnedIndices: [Int] = [0, 20, 40, 60, 80]
    /// The comparison tolerance of positions and radii, 1e-9 world units.
    static let tolerance: Double = 1e-9
    /// The detail rows of research D5: (tier, samples per sector, tube sides, sphere, capsule, bevel segments).
    static let detailRows: [[Int]] = [[0, 8, 12, 6, 4, 3], [1, 6, 10, 5, 3, 2], [2, 4, 8, 4, 3, 2], [3, 2, 6, 3, 2, 1]]
    /// The world layout of spec clarification 1 (research D2).
    static let unitsPerWorld: Double = 64
    static let spokes: Int = 24
    static let lensSpacing: Double = 0.9
    static let hubDrop: Double = 0.9
    /// The frame of spec clarification 2.
    static let frameHubRadius: Double = 0.10
    static let frameHubZ: Double = 0.10
    static let spokeMarkFrom: Double = 0.25
    static let spokeMarkTo: Double = 0.45
    static let spokeMarkRadius: Double = 0.02
    /// The disk, the rim and the crest beads of spec clarification 2.
    static let diskHalfDepth: Double = 0.05
    static let tubeRadius: Double = 0.035
    static let tubeZ: Double = 0.05
    static let beadRadius: Double = 0.08
    static let beadZ: Double = 0.12
    /// Above this height a rim vertex belongs to a bead (the tube tops out at 0.05 + 0.035).
    static let beadCut: Double = 0.0851
    /// The lens of spec clarification 2.
    static let centreRadius: Double = 0.10
    static let lockSize: Double = 0.18
    static let lockBevel: Double = 0.03
    static let pointerLength: Double = 0.28
    static let pointerRadius: Double = 0.03
    static let petalRing: Double = 0.22
    static let markRadius: Double = 0.04
    static let markCube: Double = 0.07
    /// The mark cube's bevel is not fixed by the spec; the vertex count of a bevelled box does not depend on it while
    /// 0 < bevel < 0.035 (the probe of T-R03G0904-002 uses 0.02).
    static let markBevel: Double = 0.02
    static let amplitudeTop: Double = 0.38
    static let amplitudeStep: Double = 0.10
    /// Lens vertices below H.y − 0.33 belong to the amplitude column.
    static let columnCut: Double = 0.33
    /// The gate posts and shard bands of spec clarification 2 and research D3.
    static let postRadius: Double = 0.035
    static let postZ: Double = 0.14
    static let postHalfMinimum: Double = 0.06
    static let bandHalfDepth: Double = 0.02
    static let bandZ: Double = 0.09
    static let bandZStep: Double = 0.0005
    static let bandHalfMinimum: Double = 0.03

    // MARK: Shared catalog, references and sweep

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PolarCurriculum, PolarCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<PolarCurriculum, PolarCurriculumError> {
        do throws(PolarCurriculumError) {
            return .success(try PolarCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum, or its load error.
    static func catalog() throws -> PolarCurriculum {
        try loaded.get()
    }

    /// The catalog entry with `id`, or nil.
    static func entry(_ id: String) throws -> Entry? {
        for entry in try catalog().entries where entry.level.id == id { return entry }
        return nil
    }

    /// The vertex counts of one detail row's shapes, built here with the shared builders: a sphere (one count for
    /// every radius), the lock cube, a mark cube, a capsule (one count for every length and radius), the closed rim
    /// tube and the disk of 24 · samples outline points, one shard band, and the vertices of a bead (radius 0.08 at
    /// z = 0.12) above the bead cut.
    struct RowCounts: Sendable {
        let sphere: Int
        let lock: Int
        let markCube: Int
        let capsule: Int
        let tube: Int
        let disk: Int
        let band: Int
        let beadAbove: Int
    }

    /// The counts per detail row (empty when a reference shape does not build).
    static let rowCounts: [RowCounts] = buildRowCounts()

    /// Builds the reference counts of every detail row.
    static func buildRowCounts() -> [RowCounts] {
        var result: [RowCounts] = []
        for row in detailRows {
            let samples: Int = row[1]
            var outline: [Vec2] = []
            var path: [Vec3] = []
            let count: Int = spokes * samples
            for k in 0..<count {
                let angle: Double = 2 * Double.pi * Double(k) / Double(count)
                outline.append(Vec2(2 * cos(angle), 2 * sin(angle)))
                path.append(Vec3(2 * cos(angle), 2 * sin(angle), tubeZ))
            }
            let span: Double = 2 * Double.pi / Double(spokes)
            guard let bead = try? Mesh.sphere(centre: Vec3(0, 0, beadZ), radius: beadRadius, segments: row[3]),
                  let lock = try? Mesh.bevelledBox(size: Vec3(lockSize, lockSize, lockSize), radius: lockBevel,
                                                   segments: row[5]),
                  let cube = try? Mesh.bevelledBox(size: Vec3(markCube, markCube, markCube), radius: markBevel,
                                                   segments: row[5]),
                  let capsule = try? Mesh.capsule(from: Vec3.zero, to: Vec3(pointerLength, 0, 0),
                                                  radius: pointerRadius, segments: row[4]),
                  let tube = try? Mesh.tube(path: path, radius: tubeRadius, sides: row[2], caps: false, closed: true),
                  let disk = try? Mesh.extrusion(outline: outline, depth: 2 * diskHalfDepth, caps: true),
                  let sector = try? MeshOutline.annularSector(inner: 1.0, outer: 1.2, from: 0, to: span,
                                                              steps: samples),
                  let band = try? Mesh.extrusion(outline: sector, depth: 2 * bandHalfDepth, caps: true) else {
                return []
            }
            var above: Int = 0
            for p in bead.positions where p.z > beadCut { above += 1 }
            result.append(RowCounts(sphere: bead.positions.count, lock: lock.positions.count,
                                    markCube: cube.positions.count, capsule: capsule.positions.count,
                                    tube: tube.positions.count, disk: disk.positions.count,
                                    band: band.positions.count, beadAbove: above))
        }
        return result
    }

    /// Everything one inspection of a snapshot found, by check.
    struct Inspection: Sendable {
        /// World mapping and frame mismatches.
        var mapping: [String] = []
        /// Outline mismatches (disk depth, spoke points, sector sweeps).
        var outline: [String] = []
        /// Crest bead mismatches.
        var crests: [String] = []
        /// Lens mismatches (centre, pointer, petal and amplitude marks).
        var lenses: [String] = []
        /// Gate post and shard band mismatches.
        var places: [String] = []
        /// Record mismatches against the rim, the setting and the judge, and roles.
        var records: [String] = []
        /// Bounds and camera mismatches.
        var bounds: [String] = []
        /// Counted crest beads, petal marks, amplitude marks, posts and bands.
        var counts: [Int] = [0, 0, 0, 0, 0]

        /// Every mismatch line.
        var all: [String] { mapping + outline + crests + lenses + places + records + bounds }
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
        /// The expected crest beads, petal marks, amplitude marks, posts and bands.
        let expectedCounts: [Int]
    }

    /// The 800 scenes, compiled once per process (catalog order; start then target; tiers 0 … 3).
    static let sweep: [SceneRecord] = buildSweep()

    /// Compiles the 800 scenes into records, one job per level spread over the cores. Closure is checked once per
    /// distinct mesh key (the frame, gates and shards depend on the level and row only, a lens on its dials, the disk
    /// and rim on the setting). Empty when the catalog does not load.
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
            let settings: [PolarSetting] = [level.startSetting, entry.target]
            let names: [String] = ["start", "target"]
            for which in 0..<2 {
                for tier in 0...3 {
                    let label: String = "\(level.id) \(names[which]) tier \(tier)"
                    box.set(index * 8 + which * 4 + tier,
                            record(entry, setting: settings[which], which: which, tier: tier, label: label,
                                   checked: &checked))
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
    static func record(_ entry: Entry, setting: PolarSetting, which: Int, tier: Int, label: String,
                       checked: inout Set<String>) -> SceneRecord {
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
                           inspection: inspect(level, snapshot, label: label), expectedCounts: counts)
    }

    /// The key of a part's mesh for the closure check: the frame, gates and shards by row; a lens by its dials; the
    /// disk and rim by the whole setting.
    static func meshKey(_ part: PolarScenePart, setting: PolarSetting, row: Int) -> String {
        var key: String = "\(part.kind.rawValue) \(part.index) row \(row)"
        switch part.kind {
        case .frame, .gates, .shards:
            break
        case .lens:
            let i: Int = part.index
            if i >= 0 && i < setting.petals.count && i < setting.amplitudes.count && i < setting.twists.count {
                key += " dials \(setting.petals[i]) \(setting.amplitudes[i]) \(setting.twists[i])"
            }
        case .disk, .rim:
            key += " " + setting.line
        }
        return key
    }

    /// The closure problems of the parts of `snapshot` whose mesh key was not checked yet.
    static func keyedOpenParts(_ snapshot: Snapshot, label: String, checked: inout Set<String>) -> [String] {
        var lines: [String] = []
        for part in snapshot.parts {
            let key: String = meshKey(part, setting: snapshot.setting, row: snapshot.detailTier)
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

    /// The angle of spoke `spoke` computed here: 2π · spoke ÷ 24.
    static func spokeAngle(_ spoke: Int) -> Double {
        2 * Double.pi * Double(spoke) / Double(spokes)
    }

    /// The unit direction of spoke `spoke` in the disk plane.
    static func spokeDirection(_ spoke: Int) -> Vec3 {
        let angle: Double = spokeAngle(spoke)
        return Vec3(cos(angle), sin(angle), 0)
    }

    /// The point at `radius` units (÷ 64) on spoke `spoke` at height `z`, computed here.
    static func spokePoint(_ spoke: Int, radius: Int, z: Double) -> Vec3 {
        let r: Double = Double(radius) / unitsPerWorld
        let angle: Double = spokeAngle(spoke)
        return Vec3(r * cos(angle), r * sin(angle), z)
    }

    /// R computed here: (base + 16 · Σ largest allowed amplitude) ÷ 64.
    static func reach(_ level: Level) -> Double {
        var units: Int = level.base
        for lens in level.lenses { units += Level.tableScale * lens.largestAmplitude }
        return Double(units) / unitsPerWorld
    }

    /// The hub of lens `lens` of `lenses` computed here: (0.9 (i − (L − 1) ÷ 2), −(R + 0.9), 0).
    static func hub(_ lens: Int, lenses: Int, reach: Double) -> Vec3 {
        Vec3(lensSpacing * (Double(lens) - Double(lenses - 1) / 2), -(reach + hubDrop), 0)
    }

    /// The colour role of a part of `kind` (one role per kind).
    static func expectedRole(_ kind: PolarPartKind) -> PolarColorRole {
        switch kind {
        case .frame: return .frame
        case .disk: return .disk
        case .rim: return .rim
        case .lens: return .lens
        case .gates: return .gates
        case .shards: return .shards
        }
    }

    /// The expected part keys of `level`: frame, disk, rim, lenses, gates, shards (only with shards).
    static func expectedKeys(_ level: Level) -> [String] {
        var keys: [String] = ["frame 0", "disk 0", "rim 0"]
        for lens in 0..<level.lenses.count { keys.append("lens \(lens)") }
        keys.append("gates 0")
        if !level.shards.isEmpty { keys.append("shards 0") }
        return keys
    }

    /// The expected crest beads (the readout's crests), petal marks (Σ petals), amplitude marks (Σ amplitudes),
    /// posts (gates) and bands (shards).
    static func expectedCounts(_ level: Level, setting: PolarSetting) -> [Int] {
        var petals: Int = 0
        for value in setting.petals { petals += value }
        var amplitudes: Int = 0
        for value in setting.amplitudes { amplitudes += value }
        let crests: Int = Rim.readout(level, setting).crests.count
        return [crests, petals, amplitudes, level.gates.count, level.shards.count]
    }

    /// The (kind, index) pairs of `snapshot` as "kind index" strings.
    static func partKeys(_ snapshot: Snapshot) -> [String] {
        var keys: [String] = []
        for part in snapshot.parts { keys.append("\(part.kind.rawValue) \(part.index)") }
        return keys
    }

    /// The part of `kind` and `index` in `snapshot`, or nil.
    static func part(_ snapshot: Snapshot, _ kind: PolarPartKind, _ index: Int) -> PolarScenePart? {
        for candidate in snapshot.parts where candidate.kind == kind && candidate.index == index {
            return candidate
        }
        return nil
    }

    /// The positions of the part of `kind` and `index` (empty when it is missing).
    static func positions(_ snapshot: Snapshot, _ kind: PolarPartKind, _ index: Int) -> [Vec3] {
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
    static func near(_ a: Double, _ b: Double, _ tol: Double = PolarWaveglassSceneTests.tolerance) -> Bool {
        abs(a - b) <= tol
    }

    /// Whether `a` and `b` agree within `tol` in every coordinate.
    static func near(_ a: Vec3, _ b: Vec3, _ tol: Double = PolarWaveglassSceneTests.tolerance) -> Bool {
        abs(a.x - b.x) <= tol && abs(a.y - b.y) <= tol && abs(a.z - b.z) <= tol
    }

    /// Whether some position equals `target` within the tolerance.
    static func present(_ points: [Vec3], _ target: Vec3) -> Bool {
        for p in points where near(p, target) { return true }
        return false
    }

    /// Whether some position has the x and y of the target within the tolerance (z not compared).
    static func presentXY(_ points: [Vec3], x: Double, y: Double) -> Bool {
        for p in points where near(p.x, x) && near(p.y, y) { return true }
        return false
    }

    /// Whether some position lies on the plane x = `plane` (when `onX`, else y = `plane`) within the tolerance, with
    /// its other in-plane coordinate within `half` of `across`.
    static func onFace(_ points: [Vec3], onX: Bool, plane: Double, across: Double, half: Double) -> Bool {
        for p in points {
            let along: Double = onX ? p.x : p.y
            let side: Double = onX ? p.y : p.x
            if near(along, plane) && abs(side - across) <= half + 1e-6 { return true }
        }
        return false
    }

    /// The distance of `p` from the z axis.
    static func radial(_ p: Vec3) -> Double {
        (p.x * p.x + p.y * p.y).squareRoot()
    }

    /// An angle wrapped into (−π, π].
    static func wrapped(_ angle: Double) -> Double {
        var a: Double = angle
        while a > Double.pi { a -= 2 * Double.pi }
        while a <= -Double.pi { a += 2 * Double.pi }
        return a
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

    /// The bounding box of `points`.
    static func box(_ points: [Vec3]) -> Box {
        var result: Box = Box()
        for p in points { result.add(p) }
        return result
    }

    /// The smallest and largest distance from the z axis among `points`.
    static func radialRange(_ points: [Vec3]) -> (low: Double, high: Double) {
        var low: Double = Double.infinity
        var high: Double = 0
        for p in points {
            let r: Double = radial(p)
            low = min(low, r)
            high = max(high, r)
        }
        return (low, high)
    }

    // MARK: Inspection (independent of the compiler)

    /// Inspects every part of `snapshot` and its records and bounds.
    static func inspect(_ level: Level, _ snapshot: Snapshot, label: String) -> Inspection {
        var found: Inspection = Inspection()
        let row: Int = snapshot.detailTier
        guard let reference = counts(row), row < detailRows.count else {
            found.mapping.append("\(label): no reference counts for row \(row)")
            return found
        }
        let setting: PolarSetting = snapshot.setting
        let shown: PolarReadout = Rim.readout(level, setting)
        let r: Double = reach(level)
        for part in snapshot.parts {
            let name: String = "\(label) \(part.kind.rawValue) \(part.index)"
            if part.role != expectedRole(part.kind) { found.records.append("\(name): role \(part.role)") }
            switch part.kind {
            case .frame:
                inspectFrame(part, reach: r, reference: reference, label: name, into: &found)
            case .disk:
                inspectDisk(part, readout: shown, reference: reference, label: name, into: &found)
            case .rim:
                inspectRim(part, readout: shown, reference: reference, label: name, into: &found)
            case .lens:
                guard part.index >= 0, part.index < level.lenses.count, part.index < setting.petals.count,
                      part.index < setting.amplitudes.count, part.index < setting.twists.count else {
                    found.lenses.append("\(name): no such lens")
                    continue
                }
                inspectLens(level, part: part, setting: setting, reach: r, reference: reference, label: name,
                            into: &found)
            case .gates:
                inspectGates(level, part: part, capsule: reference.capsule, label: name, into: &found)
            case .shards:
                inspectShards(level, part: part, band: reference.band, label: name, into: &found)
            }
        }
        found.records += recordMismatches(level, snapshot, readout: shown, label: label)
        if let mismatch = boundsMismatch(snapshot) { found.bounds.append("\(label): \(mismatch)") }
        return found
    }

    /// The frame: the hub sphere's poles at (0, ±0.10, 0.10) and each spoke mark's poles at R + 0.23 and R + 0.47 on
    /// its spoke at z = 0.
    static func inspectFrame(_ part: PolarScenePart, reach: Double, reference: RowCounts, label: String,
                             into found: inout Inspection) {
        let positions: [Vec3] = part.mesh.positions
        let wanted: Int = reference.sphere + spokes * reference.capsule
        if positions.count != wanted {
            found.mapping.append("\(label): \(positions.count) vertices, expected \(wanted)")
        }
        let top: Vec3 = Vec3(0, frameHubRadius, frameHubZ)
        let bottom: Vec3 = Vec3(0, -frameHubRadius, frameHubZ)
        if !present(positions, top) || !present(positions, bottom) {
            found.mapping.append("\(label): no hub sphere of radius 0.10 at (0, 0, 0.10)")
        }
        let inner: Double = reach + spokeMarkFrom - spokeMarkRadius
        let outer: Double = reach + spokeMarkTo + spokeMarkRadius
        for spoke in 0..<spokes {
            let d: Vec3 = spokeDirection(spoke)
            if !present(positions, d * inner) || !present(positions, d * outer) {
                found.mapping.append("\(label): spoke \(spoke) mark not from R + 0.25 to R + 0.45")
            }
        }
    }

    /// The disk: every vertex at z = ±0.05, each spoke point on the front cap, every vertex within its sector's sweep
    /// (FR-004, SC-004, counterexample 1).
    static func inspectDisk(_ part: PolarScenePart, readout: PolarReadout, reference: RowCounts, label: String,
                            into found: inout Inspection) {
        let positions: [Vec3] = part.mesh.positions
        if positions.count != reference.disk {
            found.outline.append("\(label): \(positions.count) vertices, expected \(reference.disk)")
        }
        let radii: [Int] = readout.radii
        guard radii.count == spokes else {
            found.outline.append("\(label): \(radii.count) radii")
            return
        }
        var off: Int = 0
        for p in positions where !near(abs(p.z), diskHalfDepth) { off += 1 }
        if off > 0 { found.outline.append("\(label): \(off) vertices off z = ±0.05") }
        for spoke in 0..<spokes where !present(positions, spokePoint(spoke, radius: radii[spoke], z: diskHalfDepth)) {
            found.outline.append("\(label): spoke \(spoke) point (radius \(radii[spoke])) missing")
        }
        let step: Double = 2 * Double.pi / Double(spokes)
        var outside: Int = 0
        var example: String = ""
        for p in positions {
            var angle: Double = atan2(p.y, p.x)
            if angle < 0 { angle += 2 * Double.pi }
            let f: Double = angle / step
            let base: Int = Int(f.rounded(.down))
            var sectors: [Int] = [((base % spokes) + spokes) % spokes]
            let fraction: Double = f - Double(base)
            if fraction < 1e-7 { sectors.append(((base - 1) % spokes + spokes) % spokes) }
            if fraction > 1 - 1e-7 { sectors.append((base + 1) % spokes) }
            let rho: Double = radial(p)
            var inside: Bool = false
            for sector in sectors {
                let a: Int = radii[sector]
                let b: Int = radii[(sector + 1) % spokes]
                let low: Double = Double(min(a, b)) / unitsPerWorld
                let high: Double = Double(max(a, b)) / unitsPerWorld
                if rho >= low - tolerance && rho <= high + tolerance { inside = true }
            }
            if !inside {
                outside += 1
                if example.isEmpty { example = "radius \(rho * unitsPerWorld) at sector \(sectors[0])" }
            }
        }
        if outside > 0 { found.outline.append("\(label): \(outside) outline points outside the sweep, \(example)") }
    }

    /// The rim: the tube and one bead per crest, centred on the crest's spoke point at z = 0.12; none elsewhere.
    static func inspectRim(_ part: PolarScenePart, readout: PolarReadout, reference: RowCounts, label: String,
                           into found: inout Inspection) {
        let positions: [Vec3] = part.mesh.positions
        let crests: [Int] = readout.crests
        let wanted: Int = reference.tube + crests.count * reference.sphere
        if positions.count != wanted {
            found.crests.append("\(label): \(positions.count) vertices, expected tube + \(crests.count) beads")
        }
        var centres: [Vec3] = []
        for spoke in crests {
            guard spoke >= 0, spoke < readout.radii.count else { continue }
            centres.append(spokePoint(spoke, radius: readout.radii[spoke], z: beadZ))
        }
        var above: [Vec3] = []
        for p in positions where p.z > beadCut { above.append(p) }
        if reference.beadAbove > 0 { found.counts[0] += above.count / reference.beadAbove }
        if above.count != crests.count * reference.beadAbove {
            found.crests.append("\(label): \(above.count) bead vertices for \(crests.count) crests")
        }
        for (index, centre) in centres.enumerated() {
            let up: Vec3 = centre + Vec3(0, beadRadius, 0)
            let down: Vec3 = centre - Vec3(0, beadRadius, 0)
            if !present(above, up) || !present(above, down) {
                found.crests.append("\(label): no bead on crest spoke \(crests[index])")
            }
        }
        var stray: Int = 0
        for p in above {
            var onBead: Bool = false
            for centre in centres where (p - centre).length <= beadRadius + 1e-6 { onBead = true }
            if !onBead { stray += 1 }
        }
        if stray > 0 { found.crests.append("\(label): \(stray) bead vertices away from every crest") }
    }

    /// A lens: the centre (sphere or lock), the pointer at 15° · twist, `petals` petal marks on the ring of 0.22 at
    /// 90° + 60° · k and `amplitude` marks in a column from y − 0.38 (spheres when adjustable, cubes when fixed).
    static func inspectLens(_ level: Level, part: PolarScenePart, setting: PolarSetting, reach: Double,
                            reference: RowCounts, label: String, into found: inout Inspection) {
        let index: Int = part.index
        let lens: Lens = level.lenses[index]
        let petals: Int = setting.petals[index]
        let amplitude: Int = setting.amplitudes[index]
        let twist: Int = setting.twists[index]
        let h: Vec3 = hub(index, lenses: level.lenses.count, reach: reach)
        let centreCount: Int = lens.twistAdjustable ? reference.sphere : reference.lock
        let petalShape: Int = lens.petalsAdjustable ? reference.sphere : reference.markCube
        let amplitudeShape: Int = lens.amplitudeAdjustable ? reference.sphere : reference.markCube
        var upper: [Vec3] = []
        var column: [Vec3] = []
        for p in part.mesh.positions {
            if p.y < h.y - columnCut { column.append(p) } else { upper.append(p) }
        }
        let wantedUpper: Int = centreCount + reference.capsule + petals * petalShape
        if upper.count != wantedUpper {
            found.lenses.append("\(label): \(upper.count) vertices above the column, expected \(wantedUpper)")
        }
        if column.count != amplitude * amplitudeShape {
            found.lenses.append("\(label): \(column.count) column vertices for amplitude \(amplitude)")
        }
        let petalVertices: Int = upper.count - centreCount - reference.capsule
        if petalShape > 0 && petalVertices >= 0 { found.counts[1] += petalVertices / petalShape }
        if amplitudeShape > 0 { found.counts[2] += column.count / amplitudeShape }
        // The centre: a sphere (both y poles at 0.10) when the twist may turn, else a lock cube (x faces at ±0.09).
        let sphereCentre: Bool = presentXY(upper, x: h.x, y: h.y + centreRadius)
            && presentXY(upper, x: h.x, y: h.y - centreRadius)
        let lockHalf: Double = lockSize / 2
        let lockCentre: Bool = onFace(upper, onX: true, plane: h.x + lockHalf, across: h.y, half: lockHalf)
            && onFace(upper, onX: true, plane: h.x - lockHalf, across: h.y, half: lockHalf)
        if lens.twistAdjustable && !sphereCentre {
            found.lenses.append("\(label): an adjustable twist without a centre sphere")
        }
        if !lens.twistAdjustable && (sphereCentre || !lockCentre) {
            found.lenses.append("\(label): a fixed twist without a lock cube")
        }
        // The pointer: its far pole 0.28 + 0.03 from the hub on the twist's spoke direction, the only one that far.
        if twist >= 0 && twist < spokes {
            var reaches: [Double] = [Double](repeating: -Double.infinity, count: spokes)
            for spoke in 0..<spokes {
                let d: Vec3 = spokeDirection(spoke)
                for p in upper { reaches[spoke] = max(reaches[spoke], (p.x - h.x) * d.x + (p.y - h.y) * d.y) }
            }
            if !near(reaches[twist], pointerLength + pointerRadius) {
                found.lenses.append("\(label): twist \(twist) pointer reaches \(reaches[twist])")
            }
            for spoke in 0..<spokes where spoke != twist && reaches[spoke] >= 0.305 {
                found.lenses.append("\(label): twist \(twist) also reaches \(reaches[spoke]) towards spoke \(spoke)")
            }
        } else {
            found.lenses.append("\(label): twist \(twist) outside 0 … 23")
        }
        // The petal marks on the ring of 0.22 at 90° + 60° · k.
        let cubeHalf: Double = markCube / 2
        for k in 0..<max(petals, 0) {
            let angle: Double = Double.pi / 2 + Double(k) * Double.pi / 3
            let cx: Double = h.x + petalRing * cos(angle)
            let cy: Double = h.y + petalRing * sin(angle)
            let shown: Bool
            if lens.petalsAdjustable {
                shown = presentXY(upper, x: cx, y: cy + markRadius) && presentXY(upper, x: cx, y: cy - markRadius)
            } else {
                shown = onFace(upper, onX: true, plane: cx + cubeHalf, across: cy, half: cubeHalf)
                    && onFace(upper, onX: true, plane: cx - cubeHalf, across: cy, half: cubeHalf)
            }
            if !shown { found.lenses.append("\(label): petal mark \(k) missing at 90° + 60° · \(k)") }
        }
        // The amplitude marks from y − 0.38 down in steps of 0.10.
        for k in 0..<max(amplitude, 0) {
            let cy: Double = h.y - amplitudeTop - amplitudeStep * Double(k)
            let shown: Bool
            if lens.amplitudeAdjustable {
                shown = presentXY(column, x: h.x, y: cy + markRadius) && presentXY(column, x: h.x, y: cy - markRadius)
            } else {
                shown = onFace(column, onX: false, plane: cy + cubeHalf, across: h.x, half: cubeHalf)
                    && onFace(column, onX: false, plane: cy - cubeHalf, across: h.x, half: cubeHalf)
            }
            if !shown { found.lenses.append("\(label): amplitude mark \(k) missing") }
        }
        if !column.isEmpty && !near(box(column).mid.x, h.x) {
            found.lenses.append("\(label): the amplitude column is not under the hub")
        }
    }

    /// The gate posts: one capsule per gate on its spoke at z = 0.14, centred on (lo + hi) ÷ 128 and reaching
    /// h + 0.035 along the spoke with h = max((hi − lo) ÷ 128, 0.06).
    static func inspectGates(_ level: Level, part: PolarScenePart, capsule: Int, label: String,
                             into found: inout Inspection) {
        let positions: [Vec3] = part.mesh.positions
        guard positions.count == level.gates.count * capsule else {
            found.places.append("\(label): \(positions.count) vertices for \(level.gates.count) posts of \(capsule)")
            return
        }
        var used: [Bool] = [Bool](repeating: false, count: level.gates.count)
        for (run, points) in runs(positions, size: capsule).enumerated() {
            let mid: Vec3 = box(points).mid
            var angle: Double = atan2(mid.y, mid.x)
            if angle < 0 { angle += 2 * Double.pi }
            let spoke: Int = Int((angle / (2 * Double.pi / Double(spokes))).rounded()) % spokes
            var gate: Int = -1
            for (index, item) in level.gates.enumerated() where item.spoke == spoke && !used[index] { gate = index }
            guard gate >= 0 else {
                found.places.append("\(label) post \(run): on spoke \(spoke), no gate there")
                continue
            }
            used[gate] = true
            found.counts[3] += 1
            let item: Gate = level.gates[gate]
            let c: Double = Double(item.lo + item.hi) / (2 * unitsPerWorld)
            let half: Double = max(Double(item.hi - item.lo) / (2 * unitsPerWorld), postHalfMinimum)
            let d: Vec3 = spokeDirection(item.spoke)
            let centre: Vec3 = Vec3(c * d.x, c * d.y, postZ)
            if !near(mid, centre) { found.places.append("\(label) gate \(gate): post centre \(mid), \(centre)") }
            var far: Double = -Double.infinity
            var near0: Double = Double.infinity
            var side: Double = 0
            for p in points {
                let q: Vec3 = p - centre
                let along: Double = q.x * d.x + q.y * d.y
                far = max(far, along)
                near0 = min(near0, along)
                side = max(side, abs(q.x * -d.y + q.y * d.x), abs(q.z))
            }
            if !near(far, half + postRadius) || !near(near0, -(half + postRadius)) {
                found.places.append("\(label) gate \(gate): post spans \(near0) … \(far), half \(half)")
            }
            if side > postRadius + tolerance { found.places.append("\(label) gate \(gate): post thicker \(side)") }
        }
    }

    /// The shard bands: one band per shard over its sector between max(c − w, 0) and c + w, at depth
    /// 0.09 + 0.0005 · shard (half depth 0.02).
    static func inspectShards(_ level: Level, part: PolarScenePart, band: Int, label: String,
                              into found: inout Inspection) {
        let positions: [Vec3] = part.mesh.positions
        guard positions.count == level.shards.count * band else {
            found.places.append("\(label): \(positions.count) vertices for \(level.shards.count) bands of \(band)")
            return
        }
        var used: [Bool] = [Bool](repeating: false, count: level.shards.count)
        let span: Double = Double.pi / Double(spokes)
        for (run, points) in runs(positions, size: band).enumerated() {
            let b: Box = box(points)
            let shard: Int = Int(((b.mid.z - bandZ) / bandZStep).rounded())
            guard shard >= 0, shard < level.shards.count, !used[shard] else {
                found.places.append("\(label) band \(run): depth \(b.mid.z) names no free shard")
                continue
            }
            used[shard] = true
            found.counts[4] += 1
            let item: Shard = level.shards[shard]
            let zMid: Double = bandZ + bandZStep * Double(shard)
            if !near(b.mid.z, zMid) || !near(b.hi.z - b.lo.z, 2 * bandHalfDepth) {
                found.places.append("\(label) shard \(shard): depth \(b.lo.z) … \(b.hi.z)")
            }
            let c: Double = Double(item.lo + item.hi) / (2 * unitsPerWorld)
            let w: Double = max(Double(item.hi - item.lo) / (2 * unitsPerWorld), bandHalfMinimum)
            let range: (low: Double, high: Double) = radialRange(points)
            if !near(range.low, max(c - w, 0)) || !near(range.high, c + w) {
                found.places.append("\(label) shard \(shard): radii \(range.low) … \(range.high), c \(c) w \(w)")
            }
            let middle: Double = 2 * Double.pi * (Double(item.sector) + 0.5) / Double(spokes)
            var outside: Int = 0
            for p in points where radial(p) > tolerance {
                if abs(wrapped(atan2(p.y, p.x) - middle)) > span + tolerance { outside += 1 }
            }
            if outside > 0 { found.places.append("\(label) shard \(shard): \(outside) vertices off sector") }
        }
    }

    /// The record mismatches against `radii`, `readout`, the setting and `judge` (US4 AC3).
    static func recordMismatches(_ level: Level, _ snapshot: Snapshot, readout shown: PolarReadout,
                                 label: String) -> [String] {
        var lines: [String] = []
        let setting: PolarSetting = snapshot.setting
        let radii: [Int] = Rim.radii(level, setting)
        if radii != shown.radii { lines.append("\(label): radii and readout differ") }
        if snapshot.rim.radii != radii { lines.append("\(label): rim radii \(snapshot.rim.radii), \(radii)") }
        if snapshot.rim.crests != shown.crests {
            lines.append("\(label): rim crests \(snapshot.rim.crests), \(shown.crests)")
        }
        let judgement: String = Rim.judge(level, setting).canonicalText
        if snapshot.judgement != judgement { lines.append("\(label): judgement \(snapshot.judgement), \(judgement)") }
        if snapshot.lenses.count != level.lenses.count {
            lines.append("\(label): \(snapshot.lenses.count) lens records for \(level.lenses.count)")
        } else {
            for index in 0..<level.lenses.count {
                let record: PolarLensRecord = snapshot.lenses[index]
                let lens: Lens = level.lenses[index]
                let dials: Bool = record.lens == index && record.petals == setting.petals[index]
                    && record.amplitude == setting.amplitudes[index] && record.twist == setting.twists[index]
                let flags: Bool = record.petalsAdjustable == (lens.allowedPetals.count > 1)
                    && record.amplitudeAdjustable == (lens.allowedAmplitudes.count > 1)
                    && record.twistAdjustable == lens.twistAdjustable
                if !dials || !flags { lines.append("\(label) lens \(index): record \(record)") }
            }
        }
        if snapshot.gates.count != level.gates.count {
            lines.append("\(label): \(snapshot.gates.count) gate records for \(level.gates.count)")
        } else {
            for index in 0..<level.gates.count {
                let record: PolarGateRecord = snapshot.gates[index]
                let gate: Gate = level.gates[index]
                let radius: Int = radii[gate.spoke]
                let crest: Bool = shown.crests.contains(gate.spoke)
                let holds: Bool = crest && gate.lo <= radius && radius <= gate.hi
                let place: Bool = record.gate == index && record.spoke == gate.spoke && record.lo == gate.lo
                    && record.hi == gate.hi
                let state: Bool = record.radius == radius && record.crest == crest && record.holds == holds
                if !place || !state { lines.append("\(label) gate \(index): record \(record)") }
            }
        }
        if snapshot.shards.count != level.shards.count || shown.sweeps.count != level.shards.count {
            lines.append("\(label): \(snapshot.shards.count) shard records for \(level.shards.count)")
        } else {
            for index in 0..<level.shards.count {
                let record: PolarShardRecord = snapshot.shards[index]
                let shard: Shard = level.shards[index]
                let swept: ClosedRange<Int> = shown.sweeps[index]
                let crossed: Bool = swept.lowerBound <= shard.hi && shard.lo <= swept.upperBound
                let place: Bool = record.shard == index && record.sector == shard.sector && record.lo == shard.lo
                    && record.hi == shard.hi
                let state: Bool = record.low == swept.lowerBound && record.high == swept.upperBound
                    && record.crossed == crossed
                if !place || !state { lines.append("\(label) shard \(index): record \(record)") }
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
    static func compileRefusal(_ level: Level, setting: PolarSetting, tier: Int) -> SceneError? {
        do throws(SceneError) {
            _ = try SceneCompiler.compile(level, setting: setting, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `compile` against an explicit budget, or nil when it succeeds.
    static func budgetRefusal(_ level: Level, setting: PolarSetting, budget: FamilyBudget) -> SceneError? {
        do throws(SceneError) {
            _ = try SceneCompiler.compile(level, setting: setting, tier: 0, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of a cache snapshot with these inputs, or nil when it succeeds.
    static func cacheRefusal(_ level: Level, setting: PolarSetting, tier: Int) -> SceneError? {
        var cache: PolarSceneCache = PolarSceneCache(level: level)
        do throws(SceneError) {
            _ = try cache.snapshot(setting: setting, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    // MARK: Hand-built levels (each valid under PolarWaveglassLevel's rules)

    /// A lens with its start dials and allowed lists.
    static func lens(_ petals: Int, _ allowedPetals: [Int], _ amplitude: Int, _ allowedAmplitudes: [Int],
                     twist: Int, turns: Bool) -> Lens {
        Lens(petals: petals, allowedPetals: allowedPetals, amplitude: amplitude, allowedAmplitudes: allowedAmplitudes,
             twist: twist, twistAdjustable: turns)
    }

    /// The smallest level, pw-001's shape: base 48, one lens (petals 1, amplitude 2, twist 2 adjustable), one gate
    /// on spoke 0 at 78 … 82, no shard: 5 parts. Radius floor 48 − 32 = 16.
    static func smallestLevel() throws(PolarWaveglassError) -> Level {
        try Level(id: "pw-edge-smallest", base: 48, lenses: [lens(1, [1], 2, [2], twist: 2, turns: true)],
                  gates: [Gate(spoke: 0, lo: 78, hi: 82)], shards: [], budget: 6)
    }

    /// A constant rim: two lenses of petals 1 and amplitude 2 with twists 0 and 12 (C[k − 12] = −C[k], so the two
    /// terms cancel at every spoke): the rim is the base 100 everywhere and has no crest. Both twists turn; one gate.
    /// Radius floor 100 − 64 = 36.
    static func constantLevel() throws(PolarWaveglassError) -> Level {
        try Level(id: "pw-edge-constant", base: 100,
                  lenses: [lens(1, [1], 2, [2], twist: 0, turns: true), lens(1, [1], 2, [2], twist: 12, turns: true)],
                  gates: [Gate(spoke: 0, lo: 100, hi: 140)], shards: [], budget: 6)
    }

    /// A gate window of one radius (spoke 3 at 108 … 108) and two shards on sector 5 with touching bands 10 … 20 and
    /// 20 … 30 (outer 20 ÷ 64 of band 0 equals inner 20 ÷ 64 of band 1). One lens over petals [1, 2], twist fixed.
    /// Radius floor 100 − 16 = 84.
    static func windowLevel() throws(PolarWaveglassError) -> Level {
        try Level(id: "pw-edge-window", base: 100, lenses: [lens(2, [1, 2], 1, [1], twist: 0, turns: false)],
                  gates: [Gate(spoke: 3, lo: 108, hi: 108)],
                  shards: [Shard(sector: 5, lo: 10, hi: 20), Shard(sector: 5, lo: 20, hi: 30)], budget: 6)
    }

    /// Fixed and adjustable lenses: lens 0 fixed (petals 2 over [2], amplitude 1 over [1], twist 3 fixed), lens 1
    /// adjustable (petals 1 over [1, 2, 3], amplitude 1 over [1, 2], twist 0 turning); a gate on spoke 0 at
    /// 120 … 140 and a shard on sector 6 at 60 … 70. Radius floor 100 − 48 = 52. Also the refusal level.
    static func kindsLevel() throws(PolarWaveglassError) -> Level {
        try Level(id: "pw-edge-kinds", base: 100,
                  lenses: [lens(2, [2], 1, [1], twist: 3, turns: false),
                           lens(1, [1, 2, 3], 1, [1, 2], twist: 0, turns: true)],
                  gates: [Gate(spoke: 0, lo: 120, hi: 140)], shards: [Shard(sector: 6, lo: 60, hi: 70)], budget: 10)
    }

    /// The `certifiedImpossible` level: base 80, one lens (petals 2, amplitude 1 over [1, 2], twist turning), a gate
    /// on spoke 0 at 1 … 2. Radius floor 80 − 32 = 48. `certifiedImpossible: true` (`certifiedImpossible` asks for
    /// at least one adjustable dial).
    static func impossibleLevel(flag: Bool = true) throws(PolarWaveglassError) -> Level {
        try Level(id: "pw-edge-impossible", base: 80, lenses: [lens(2, [2], 1, [1, 2], twist: 0, turns: true)],
                  gates: [Gate(spoke: 0, lo: 1, hi: 2)], shards: [], budget: 6, certifiedImpossible: flag)
    }

    /// The rules maximum (analysis A1): base 255; 4 lenses of 6 petals with amplitudes 4, 4, 4 and 3 (Σ 15, so the
    /// radius floor is 255 − 240 = 15); lens 0 adjustable in petals 1 … 6, amplitude 1 … 4 and twist, lens 1 in twist,
    /// lens 2 in petals, lens 3 fixed (576 · 24 · 6 = 82,944 settings); 12 gates on the even spokes at 200 … 300;
    /// 24 shards, one per sector, at 400 … 410. 9 parts.
    static func maximumLevel() throws(PolarWaveglassError) -> Level {
        let all: [Int] = [1, 2, 3, 4, 5, 6]
        let lenses: [Lens] = [lens(6, all, 4, [1, 2, 3, 4], twist: 0, turns: true),
                              lens(6, [6], 4, [4], twist: 6, turns: true),
                              lens(6, all, 4, [4], twist: 12, turns: false),
                              lens(6, [6], 3, [3], twist: 18, turns: false)]
        var gates: [Gate] = []
        for g in 0..<12 { gates.append(Gate(spoke: 2 * g, lo: 200, hi: 300)) }
        var shards: [Shard] = []
        for s in 0..<24 { shards.append(Shard(sector: s, lo: 400, hi: 410)) }
        return try Level(id: "pw-edge-maximum", base: 255, lenses: lenses, gates: gates, shards: shards, budget: 60)
    }

    /// One edge level with the settings it is compiled at.
    struct EdgeCase {
        let level: Level
        let settings: [PolarSetting]
    }

    /// The edge levels with the settings each is compiled at: the start, then every distinct setting one legal move
    /// away, in move order.
    static func edgeCases() throws -> [EdgeCase] {
        let levels: [Level] = [try smallestLevel(), try constantLevel(), try windowLevel(), try kindsLevel(),
                               try impossibleLevel(), try maximumLevel()]
        var result: [EdgeCase] = []
        for level in levels {
            let puzzle: Puzzle = Puzzle(level: level)
            var settings: [PolarSetting] = [level.startSetting]
            for move in puzzle.moves(in: level.startSetting) {
                if let next = puzzle.apply(move, to: level.startSetting), !settings.contains(next) {
                    settings.append(next)
                }
            }
            result.append(EdgeCase(level: level, settings: settings))
        }
        return result
    }

    // MARK: T-R03G0904-008 — every level becomes a scene (US1)

    @Test func everyCurriculumLevelCompiles() throws {
        let curriculum: PolarCurriculum = try Self.catalog()
        #expect(curriculum.entries.count == 100)
        #expect(Self.rowCounts.count == 4, "the reference shapes build")
        for row in Self.rowCounts {
            #expect(row.sphere != row.markCube && row.sphere != row.lock, "spheres and cubes count apart")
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
                    "\(record.label): beads, petal marks, amplitude marks, posts, bands \(record.inspection.counts)")
            #expect(record.inspection.bounds.isEmpty, "\(record.inspection.bounds.prefix(2))")
        }
        let kinds: [PolarPartKind] = PolarPartKind.allCases
        let expectedKinds: [PolarPartKind] = [.frame, .disk, .rim, .lens, .gates, .shards]
        #expect(kinds == expectedKinds)
        let raw: [String] = ["frame", "disk", "rim", "lens", "gates", "shards"]
        for (offset, kind) in kinds.enumerated() where offset < raw.count {
            #expect(kind.rawValue == raw[offset], "the digest names kind \(offset)")
        }
        var withoutShards: Int = 0
        for entry in curriculum.entries where entry.level.shards.isEmpty { withoutShards += 1 }
        print("PROBE scene-levels-without-shards \(withoutShards)")
    }

    @Test func worldMappingIsExact() throws {
        #expect(SceneCompiler.unitsPerWorld == 64)
        var levels: [Level] = []
        for entry in try Self.catalog().entries { levels.append(entry.level) }
        for edge in try Self.edgeCases() { levels.append(edge.level) }
        for level in levels {
            #expect(Self.near(SceneCompiler.reach(level), Self.reach(level), 1e-12), "\(level.id): R")
        }
        let maximum: Level = try Self.maximumLevel()
        #expect(Self.near(SceneCompiler.reach(maximum), 495.0 / 64, 1e-12), "the rules maximum reaches 495 ÷ 64")
        for lenses in 1...4 {
            for lens in 0..<lenses {
                for reach in [0.5, 2.0, 7.734375] {
                    let actual: Vec3 = SceneCompiler.hubCentre(lens, lenses: lenses, reach: reach)
                    let wanted: Vec3 = Self.hub(lens, lenses: lenses, reach: reach)
                    #expect(Self.near(actual, wanted, 1e-12), "lens \(lens) of \(lenses), R \(reach): \(actual)")
                }
            }
        }
        for spoke in 0..<Self.spokes {
            for radius in [1, 64, 108, 255, 511] {
                for z in [0.0, 0.05, 0.12] {
                    let actual: Vec3 = SceneCompiler.spokePoint(spoke, radius: radius, z: z)
                    let wanted: Vec3 = Self.spokePoint(spoke, radius: radius, z: z)
                    #expect(Self.near(actual, wanted, 1e-12), "spoke \(spoke) radius \(radius) z \(z): \(actual)")
                }
            }
        }
        #expect(Self.near(SceneCompiler.spokePoint(6, radius: 64, z: 0), Vec3(0, 1, 0), 1e-12), "spoke 6 points up")
        var lines: [String] = []
        for record in Self.sweep { lines += record.inspection.mapping }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
    }

    @Test func outlinePassesThroughEverySpokePoint() throws {
        var lines: [String] = []
        for record in Self.sweep where record.failure == nil { lines += record.inspection.outline }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        // Counterexample 1: at pw-026's target, shard 0 (sector 12, band 145 … 150) sweeps 116 … 144; the drawn
        // outline never reaches 145 ÷ 64 inside sector 12 (the smooth cosine sum would reach about 145.8).
        guard let entry = try Self.entry("pw-026") else {
            Issue.record("pw-026 is missing")
            return
        }
        let level: Level = entry.level
        #expect(level.shards.first?.sector == 12 && level.shards.first?.lo == 145)
        let shown: PolarReadout = Rim.readout(level, entry.target)
        #expect(shown.sweeps.first == 116...144, "pw-026 shard 0 sweeps \(String(describing: shown.sweeps.first))")
        for tier in 0...3 {
            let snapshot: Snapshot = try SceneCompiler.compile(level, setting: entry.target, tier: tier)
            let low: Double = 2 * Double.pi * 12 / 24
            let high: Double = 2 * Double.pi * 13 / 24
            var highest: Double = 0
            var inSector: Int = 0
            for p in Self.positions(snapshot, .disk, 0) {
                var angle: Double = atan2(p.y, p.x)
                if angle < 0 { angle += 2 * Double.pi }
                if angle >= low - 1e-12 && angle <= high + 1e-12 {
                    inSector += 1
                    highest = max(highest, Self.radial(p))
                }
            }
            #expect(inSector > 0, "tier \(tier): outline points in sector 12")
            #expect(highest * 64 < 145, "tier \(tier): the outline reaches \(highest * 64) in sector 12")
            #expect(Self.near(highest, 144.0 / 64), "tier \(tier): the sector's highest point is spoke 13's 144")
            if let shard = snapshot.shards.first { #expect(!shard.crossed, "tier \(tier): shard 0 is clear") }
        }
    }

    @Test func crestBeadsSitOnCrestsOnly() throws {
        var lines: [String] = []
        var beads: Int = 0
        for record in Self.sweep where record.failure == nil {
            lines += record.inspection.crests
            beads += record.inspection.counts[0]
        }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        #expect(beads > 0, "the curriculum shows crest beads")
        // Counterexample 3: at pw-033's start, gate 0's spoke 1 has radius 73 beside 73 and 59: a plateau, no crest,
        // no bead, and the gate does not hold.
        guard let entry = try Self.entry("pw-033"), let reference = Self.counts(0) else {
            Issue.record("pw-033 or the reference counts are missing")
            return
        }
        let level: Level = entry.level
        let start: PolarSetting = level.startSetting
        let shown: PolarReadout = Rim.readout(level, start)
        #expect(level.gates.first?.spoke == 1)
        #expect(shown.radii[0] == 73 && shown.radii[1] == 73 && shown.radii[2] == 59, "\(shown.radii.prefix(3))")
        #expect(!shown.crests.contains(1), "spoke 1 is a plateau, not a crest")
        let snapshot: Snapshot = try SceneCompiler.compile(level, setting: start, tier: 0)
        let point: Vec3 = Self.spokePoint(1, radius: 73, z: Self.beadZ)
        var plateau: Int = 0
        for p in Self.positions(snapshot, .rim, 0) where p.z > Self.beadCut && (p - point).length <= 0.0801 {
            plateau += 1
        }
        #expect(plateau == 0, "no bead on the plateau spoke 1: \(plateau) vertices")
        #expect(Self.positions(snapshot, .rim, 0).count == reference.tube + shown.crests.count * reference.sphere)
        if let gate = snapshot.gates.first {
            #expect(!gate.crest && !gate.holds && gate.radius == 73, "gate 0 record \(gate)")
        }
        print("PROBE scene-crest-beads \(beads)")
    }

    @Test func lensesShowTheirDials() throws {
        var lines: [String] = []
        var petals: Int = 0
        var amplitudes: Int = 0
        for record in Self.sweep where record.failure == nil {
            lines += record.inspection.lenses
            petals += record.inspection.counts[1]
            amplitudes += record.inspection.counts[2]
        }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        // Every twist and petal count of the adjustable lens beside the fixed one (a lock, cube marks).
        let level: Level = try Self.kindsLevel()
        guard let reference = Self.counts(0) else {
            Issue.record("no reference counts")
            return
        }
        for twist in 0..<24 {
            for petalCount in 1...3 {
                let board: PolarSetting = PolarSetting(petals: [2, petalCount], amplitudes: [1, 2], twists: [3, twist])
                let snapshot: Snapshot = try SceneCompiler.compile(level, setting: board, tier: 0)
                let inspection: Inspection = Self.inspect(level, snapshot, label: "kinds t\(twist) p\(petalCount)")
                #expect(inspection.lenses.isEmpty, "\(inspection.lenses.prefix(3))")
                #expect(inspection.counts[1] == 2 + petalCount && inspection.counts[2] == 1 + 2)
                #expect(Self.positions(snapshot, .lens, 0).count
                        == reference.lock + reference.capsule + 3 * reference.markCube,
                        "fixed: lock, pointer, two petal cubes and one amplitude cube")
                #expect(Self.positions(snapshot, .lens, 1).count
                        == reference.sphere * (1 + petalCount + 2) + reference.capsule,
                        "adjustable: centre sphere, pointer, petal and amplitude spheres")
                if snapshot.lenses.count == 2 { #expect(snapshot.lenses[1].twist == twist) }
            }
        }
        print("PROBE scene-lens-marks petals \(petals) amplitudes \(amplitudes)")
    }

    @Test func postsAndBandsSitOnTheirPlaces() throws {
        var lines: [String] = []
        var posts: Int = 0
        var bands: Int = 0
        for record in Self.sweep where record.failure == nil {
            lines += record.inspection.places
            posts += record.inspection.counts[3]
            bands += record.inspection.counts[4]
        }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        #expect(posts > 0 && bands > 0)
        // Counterexample 2: pw-007's one-radius window gets a post of the minimum length 0.12 (poles 0.19 apart).
        if let entry = try Self.entry("pw-007") {
            var found: Bool = false
            for (index, gate) in entry.level.gates.enumerated() where gate.lo == gate.hi {
                found = true
                let snapshot: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
                let capsule: Int = Self.counts(0)?.capsule ?? -1
                let pieces: [[Vec3]] = Self.runs(Self.positions(snapshot, .gates, 0), size: capsule)
                let d: Vec3 = Self.spokeDirection(gate.spoke)
                var matched: Int = 0
                for points in pieces {
                    let mid: Vec3 = Self.box(points).mid
                    guard Self.near(mid, Self.spokePoint(gate.spoke, radius: gate.lo, z: Self.postZ)) else { continue }
                    matched += 1
                    var far: Double = -Double.infinity
                    var near0: Double = Double.infinity
                    for p in points {
                        far = max(far, p.x * d.x + p.y * d.y)
                        near0 = min(near0, p.x * d.x + p.y * d.y)
                    }
                    #expect(Self.near(far - near0, 0.12 + 2 * Self.postRadius), "gate \(index): \(far - near0)")
                }
                #expect(matched == 1, "pw-007 gate \(index): one post at its window \(gate.lo)")
                if index < snapshot.gates.count {
                    #expect(snapshot.gates[index].lo == gate.lo && snapshot.gates[index].hi == gate.hi)
                }
            }
            #expect(found, "pw-007 has a one-radius window")
        } else {
            Issue.record("pw-007 is missing")
        }
        print("PROBE scene-posts \(posts) bands \(bands)")
    }

    @Test func recordsEqualTheRim() throws {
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
        let curriculum: PolarCurriculum = try Self.catalog()
        var steps: Int = 0
        for entry in curriculum.entries {
            let level: Level = entry.level
            let puzzle: Puzzle = Puzzle(level: level)
            var setting: PolarSetting = level.startSetting
            var previous: Snapshot = try SceneCompiler.compile(level, setting: setting, tier: 3)
            for move in entry.moves {
                guard let next = puzzle.apply(move, to: setting) else {
                    Issue.record("\(level.id) move \(move) refused")
                    break
                }
                setting = next
                let current: Snapshot = try SceneCompiler.compile(level, setting: setting, tier: 3)
                steps += 1
                #expect(Self.partKeys(previous) == Self.partKeys(current))
                let stepped: Int = move.variable.lens
                for index in 0..<min(previous.parts.count, current.parts.count) {
                    let before: PolarScenePart = previous.parts[index]
                    let after: PolarScenePart = current.parts[index]
                    let name: String = "\(level.id) move \(steps): \(before.kind.rawValue) \(before.index)"
                    switch before.kind {
                    case .frame, .gates, .shards:
                        #expect(before.mesh == after.mesh, "\(name) keeps its mesh")
                    case .lens:
                        #expect((before.mesh != after.mesh) == (before.index == stepped),
                                "\(name) changes only when its dial turns")
                    case .disk, .rim:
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

    // MARK: T-R03G0904-010 — bounded geometry on every tier (US2)

    @Test func everySceneFitsItsTier() throws {
        #expect(PolarSceneDetail.table.count == 4)
        for (index, row) in Self.detailRows.enumerated() where index < PolarSceneDetail.table.count {
            let detail: PolarSceneDetail = PolarSceneDetail.table[index]
            let actual: [Int] = [detail.tier, detail.samples, detail.tubeSides, detail.sphereSegments,
                                 detail.capsuleSegments, detail.bevelSegments]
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
        // Tier 3 against tier 0 of the same level and setting: fewer vertices, the same parts, beads, marks, posts and
        // bands; both outlines pass through the same 24 spoke points (the outline inspection of every record).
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
                    "\(tier3.label): same beads, petal and amplitude marks, posts and bands")
            #expect(tier3.inspection.outline.isEmpty && tier0.inspection.outline.isEmpty,
                    "\(tier3.label): both outlines pass through the 24 spoke points")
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
        #expect(stepped.rim == full.rim && stepped.lenses == full.lenses, "the records are kept")
        #expect(stepped.gates == full.gates && stepped.shards == full.shards && stepped.judgement == full.judgement)
        #expect(stepped.digest != full.digest, "the detail tier is part of the digest")
        let inspection: Inspection = Self.inspect(entry.level, stepped, label: "stepped")
        #expect(inspection.all.isEmpty, "\(inspection.all.prefix(3))")
        #expect(inspection.counts == Self.expectedCounts(entry.level, setting: entry.target),
                "no bead, mark, post or band dropped")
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

    // MARK: T-R03G0904-012 — well-formed meshes (US3)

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
                    let inspection: Inspection = Self.inspect(level, snapshot, label: label)
                    mismatches += inspection.all
                    #expect(inspection.counts == Self.expectedCounts(level, setting: board),
                            "\(label): \(inspection.counts)")
                    if level.id == "pw-edge-maximum" && tier == 3 {
                        maximumTier3 = max(maximumTier3, snapshot.vertexCount)
                    }
                    if level.id == "pw-edge-impossible" {
                        #expect(snapshot.judgement == "impossible", "\(label): \(snapshot.judgement)")
                    }
                }
            }
        }
        #expect(open.isEmpty, "\(open.prefix(5))")
        #expect(mismatches.isEmpty, "\(mismatches.count): \(mismatches.prefix(5))")
        // The smallest level: 5 parts. The rules maximum: 9 parts within tier 3's budget.
        let smallest: Level = try Self.smallestLevel()
        #expect(Self.expectedKeys(smallest) == ["frame 0", "disk 0", "rim 0", "lens 0", "gates 0"])
        let maximum: Level = try Self.maximumLevel()
        #expect(Self.expectedKeys(maximum).count == 9)
        #expect(maximum.lenses.count == 4 && maximum.gates.count == 12 && maximum.shards.count == 24)
        #expect(maximum.settingCount == 82_944)
        #expect(maximumTier3 > 0 && maximumTier3 <= tier3.maxVertices, "\(maximumTier3) vertices at tier 3")
        guard let reference = Self.counts(0) else {
            Issue.record("no reference counts")
            return
        }
        // The constant rim (computed here, not assumed): base everywhere, no crest, no bead; crest list empty.
        let constant: Level = try Self.constantLevel()
        let flat: PolarReadout = Rim.readout(constant, constant.startSetting)
        #expect(flat.radii == [Int](repeating: 100, count: 24), "\(flat.radii)")
        #expect(flat.crests.isEmpty)
        let flatScene: Snapshot = try SceneCompiler.compile(constant, setting: constant.startSetting, tier: 0)
        #expect(Self.positions(flatScene, .rim, 0).count == reference.tube, "the rim is its tube only")
        #expect(flatScene.rim.crests.isEmpty && flatScene.judgement == "gateMissed:0")
        // The one-radius window: a post of length 0.12 (poles 0.19 apart) on spoke 3 centred on 108 ÷ 64; the
        // record keeps lo = hi. The touching bands: band 0's outer radius equals band 1's inner (20 ÷ 64), on depth
        // planes 0.0005 apart.
        let window: Level = try Self.windowLevel()
        let windowScene: Snapshot = try SceneCompiler.compile(window, setting: window.startSetting, tier: 0)
        let post: [Vec3] = Self.positions(windowScene, .gates, 0)
        let d: Vec3 = Self.spokeDirection(3)
        var far: Double = -Double.infinity
        var close: Double = Double.infinity
        for p in post {
            far = max(far, p.x * d.x + p.y * d.y)
            close = min(close, p.x * d.x + p.y * d.y)
        }
        #expect(Self.near(far - close, 0.12 + 2 * Self.postRadius), "the lo = hi post spans \(far - close)")
        #expect(Self.near((far + close) / 2, 108.0 / 64), "the post is centred on its window")
        if let gate = windowScene.gates.first { #expect(gate.lo == 108 && gate.hi == 108) }
        let bands: [[Vec3]] = Self.runs(Self.positions(windowScene, .shards, 0), size: reference.band)
        #expect(bands.count == 2)
        if bands.count == 2 {
            let first: Box = Self.box(bands[0])
            let second: Box = Self.box(bands[1])
            let lower: [Vec3] = first.mid.z < second.mid.z ? bands[0] : bands[1]
            let upper: [Vec3] = first.mid.z < second.mid.z ? bands[1] : bands[0]
            #expect(Self.near(abs(first.mid.z - second.mid.z), Self.bandZStep), "two depth planes")
            #expect(Self.near(Self.radialRange(lower).high, 20.0 / 64), "band 0 ends at 20")
            #expect(Self.near(Self.radialRange(upper).low, 20.0 / 64), "band 1 starts at 20")
        }
        print("PROBE scene-maximum-vertices tier3 \(maximumTier3)")
    }

    // MARK: T-R03G0904-014 — the same scene everywhere, separate from the truth (US4)

    @Test func digestsArePinned() throws {
        let curriculum: PolarCurriculum = try Self.catalog()
        var seen: Set<String> = []
        for index in Self.pinnedIndices {
            let entry: Entry = curriculum.entries[index]
            let id: String = entry.level.id
            #expect(id == String(format: "pw-%03d", index + 1))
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
        #expect(entry.level.id == "pw-061")
        let puzzle: Puzzle = Puzzle(level: entry.level)
        var passes: [[String]] = []
        for _ in 0..<2 {
            var setting: PolarSetting = puzzle.start
            var digests: [String] = []
            for move in entry.moves {
                guard let next = puzzle.apply(move, to: setting) else {
                    Issue.record("pw-061 move \(move) refused")
                    break
                }
                setting = next
                let snapshot: Snapshot = try SceneCompiler.compile(entry.level, setting: setting, tier: 0)
                digests.append(snapshot.digest)
            }
            #expect(setting == entry.target, "pw-061's moves reach its target")
            passes.append(digests)
        }
        #expect(!entry.moves.isEmpty)
        #expect(passes[0].count == entry.moves.count, "one digest per move")
        #expect(passes[0] == passes[1], "the replay gives the same digest list twice")
        print("PROBE scene-replay-moves \(passes[0].count)")
    }

    @Test func compilingLeavesThePlayStateUnchanged() throws {
        let entry: Entry = try Self.catalog().entries[0]
        var play: PolarWaveglassPlay = PolarWaveglassPlay(level: entry.level)
        if let move = entry.moves.first {
            _ = play.apply(.step(control: move.variable.controlID, direction: move.direction, tick: 1))
        }
        let before: PolarWaveglassPlay = play
        let fingerprint: String = play.fingerprint
        let levelFingerprint: String = play.level.fingerprint
        #expect(play.moves == (entry.moves.isEmpty ? 0 : 1), "the move was taken")
        for tier in 0...3 {
            _ = try SceneCompiler.compile(play.level, setting: play.setting, tier: tier)
        }
        var cache: PolarSceneCache = PolarSceneCache(level: play.level)
        _ = try cache.snapshot(setting: play.setting, tier: 0)
        _ = try cache.snapshot(setting: entry.target, tier: 0)
        _ = Self.compileRefusal(play.level, setting: play.setting, tier: 4)
        #expect(play == before, "the play is unchanged")
        #expect(play.fingerprint == fingerprint, "the play fingerprint is unchanged")
        #expect(play.level == entry.level, "the level is unchanged")
        #expect(play.level.fingerprint == levelFingerprint, "the level fingerprint is unchanged")
    }

    @Test func cacheEqualsCompileAndReuses() throws {
        let curriculum: PolarCurriculum = try Self.catalog()
        // pw-061, or the first later level whose moves number at least 3.
        var chosen: Entry? = nil
        for entry in curriculum.entries where entry.index >= 60 && entry.moves.count >= 3 {
            chosen = entry
            break
        }
        guard let entry = chosen else {
            Issue.record("no curriculum level from pw-061 on has 3 or more moves")
            return
        }
        let level: Level = entry.level
        let puzzle: Puzzle = Puzzle(level: level)
        // The build keys of research D7: a lens part per (row, lens, petals, amplitude, twist), the disk and rim per
        // snapshot, the frame, gates and shards once per row.
        var lensKeys: Set<String> = []
        var snapshots: Int = 0
        func note(_ setting: PolarSetting, row: Int) {
            for lens in 0..<setting.petals.count {
                let dials: String = "\(setting.petals[lens]) \(setting.amplitudes[lens]) \(setting.twists[lens])"
                lensKeys.insert("\(row) \(lens) " + dials)
            }
            snapshots += 1
        }
        var cache: PolarSceneCache = PolarSceneCache(level: level)
        var setting: PolarSetting = level.startSetting
        let first: Snapshot = try cache.snapshot(setting: setting, tier: 0)
        note(setting, row: 0)
        let compiledFirst: Snapshot = try SceneCompiler.compile(level, setting: setting, tier: 0)
        #expect(first == compiledFirst, "the cache equals compile")
        #expect(cache.levelBuilds == 1, "one level build for row 0")
        #expect(cache.lensBuilds == level.lenses.count, "one lens part per lens")
        #expect(cache.rimBuilds == 1, "the disk and rim of one snapshot")
        let again: Snapshot = try cache.snapshot(setting: setting, tier: 0)
        note(setting, row: 0)
        #expect(again == first)
        #expect(cache.levelBuilds == 1 && cache.lensBuilds == level.lenses.count,
                "a repeat builds no level or lens part")
        #expect(cache.rimBuilds == snapshots, "the disk and rim are built per snapshot")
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
            #expect(cache.lensBuilds == lensKeys.count, "change \(change): only new (lens, dials) keys")
            #expect(cache.rimBuilds == snapshots, "change \(change): one disk and rim per snapshot")
            for index in 0..<min(previous.parts.count, cached.parts.count) {
                let before: PolarScenePart = previous.parts[index]
                let after: PolarScenePart = cached.parts[index]
                if before.kind == .frame || before.kind == .gates || before.kind == .shards {
                    #expect(before.mesh == after.mesh, "change \(change): \(before.kind.rawValue) keeps its mesh")
                }
            }
            previous = cached
        }
        // Back to the start setting: every lens part is cached already.
        let lenses: Int = cache.lensBuilds
        let back: Snapshot = try cache.snapshot(setting: level.startSetting, tier: 0)
        note(level.startSetting, row: 0)
        #expect(back == first, "back at the start setting")
        #expect(cache.lensBuilds == lenses && cache.levelBuilds == 1, "settings seen before are reused")
        // Each further row builds its level parts once.
        for tier in 1...3 {
            note(entry.target, row: tier)
            let cached: Snapshot = try cache.snapshot(setting: entry.target, tier: tier)
            let compiled: Snapshot = try SceneCompiler.compile(level, setting: entry.target, tier: tier)
            #expect(cached == compiled, "tier \(tier): the cache equals compile")
            #expect(cache.levelBuilds == 1 + tier, "tier \(tier): one level build per row")
            #expect(cache.lensBuilds == lensKeys.count, "tier \(tier): lens parts per row")
            #expect(cache.rimBuilds == snapshots, "tier \(tier): one disk and rim per snapshot")
        }
        print("PROBE scene-cache \(level.id) levelBuilds \(cache.levelBuilds) lensBuilds \(cache.lensBuilds) "
              + "rimBuilds \(cache.rimBuilds)")
    }

    /// FR-R03G0904-010, research D7 (the R03-G08-04 lesson): after one dial step of the first adjustable dial of
    /// pw-061, the cache builds exactly one lens part (the new key) and every other lens part keeps its mesh digest.
    @Test func unchangedLensPartIsReused() throws {
        guard let entry = try Self.entry("pw-061") else {
            Issue.record("pw-061 is missing")
            return
        }
        let level: Level = entry.level
        let start: PolarSetting = level.startSetting
        guard let variable = Rim.variables(level).first,
              let stepped = Rim.stepped(level, start, variable: variable, direction: 1) else {
            Issue.record("pw-061 has no adjustable dial")
            return
        }
        var cache: PolarSceneCache = PolarSceneCache(level: level)
        let before: Snapshot = try cache.snapshot(setting: start, tier: 0)
        let builds: Int = cache.lensBuilds
        let after: Snapshot = try cache.snapshot(setting: stepped, tier: 0)
        #expect(cache.lensBuilds == builds + 1, "exactly one new lens part")
        var compared: Int = 0
        for index in 0..<min(before.parts.count, after.parts.count) {
            let old: PolarScenePart = before.parts[index]
            let new: PolarScenePart = after.parts[index]
            guard old.kind == .lens, new.kind == .lens else { continue }
            if old.index == variable.lens {
                #expect(old.mesh.digest != new.mesh.digest, "the stepped lens shows its new dial")
            } else {
                #expect(old.mesh.digest == new.mesh.digest, "lens \(old.index) keeps its mesh")
                compared += 1
            }
        }
        #expect(compared == level.lenses.count - 1)
        #expect(level.lenses.count >= 2, "pw-061 has a lens that does not turn in this step")
    }

    /// Research D7 and spec §Memory: at most 256 lens parts per detail row, the oldest dropped first. 300 distinct
    /// keys of lens 0 on the rules maximum (tier 3): snapshots still equal `compile`; the newest keys stay cached;
    /// the oldest is rebuilt; and a second pass over the 303 keys (300 of lens 0, one of each other lens) must build
    /// at least 303 − 256 of them again, which an uncapped cache would not.
    @Test func lensCacheIsCapped() throws {
        let level: Level = try Self.maximumLevel()
        let start: PolarSetting = level.startSetting
        let allowedPetals: [Int] = level.lenses[0].allowedPetals
        let allowedAmplitudes: [Int] = level.lenses[0].allowedAmplitudes
        var settings: [PolarSetting] = []
        for i in 0..<300 {
            var board: PolarSetting = start
            board.twists[0] = i % 24
            board.amplitudes[0] = allowedAmplitudes[(i / 24) % allowedAmplitudes.count]
            board.petals[0] = allowedPetals[(i / 96) % allowedPetals.count]
            settings.append(board)
        }
        #expect(Set(settings).count == 300, "300 distinct lens-0 keys")
        var cache: PolarSceneCache = PolarSceneCache(level: level)
        for (i, board) in settings.enumerated() {
            let cached: Snapshot = try cache.snapshot(setting: board, tier: 3)
            if i % 50 == 0 || i == settings.count - 1 {
                let compiled: Snapshot = try SceneCompiler.compile(level, setting: board, tier: 3)
                #expect(cached == compiled, "key \(i): the cache equals compile")
            }
        }
        let firstPass: Int = cache.lensBuilds
        #expect(firstPass >= 303, "every key built at least once: \(firstPass)")
        if let last = settings.last {
            _ = try cache.snapshot(setting: last, tier: 3)
            #expect(cache.lensBuilds == firstPass, "the newest keys stay cached")
        }
        let beforeOldest: Int = cache.lensBuilds
        let oldest: Snapshot = try cache.snapshot(setting: settings[0], tier: 3)
        #expect(cache.lensBuilds == beforeOldest + 1, "the oldest lens part was dropped and is rebuilt once")
        let oldestCompiled: Snapshot = try SceneCompiler.compile(level, setting: settings[0], tier: 3)
        #expect(oldest == oldestCompiled, "the rebuilt oldest key equals compile")
        let beforeSecond: Int = cache.lensBuilds
        for board in settings { _ = try cache.snapshot(setting: board, tier: 3) }
        let rebuilt: Int = cache.lensBuilds - beforeSecond
        #expect(rebuilt >= 303 - 256, "at most 256 lens parts held per row: \(rebuilt) rebuilt")
        #expect(cache.levelBuilds == 1, "one row used")
        print("PROBE scene-lens-cache first \(firstPass) second-pass \(rebuilt)")
    }

    /// The R03-G08-04 lesson (FR-R03G0904-011): the closing judgement line of the digest separates a
    /// `certifiedImpossible` level from its physical twin, whose parts are equal.
    @Test func impossibleLevelDigestsApart() throws {
        let impossible: Level = try Self.impossibleLevel()
        let twin: Level = try Self.impossibleLevel(flag: false)
        #expect(impossible.certifiedImpossible && !twin.certifiedImpossible)
        let setting: PolarSetting = impossible.startSetting
        let a: Snapshot = try SceneCompiler.compile(impossible, setting: setting, tier: 0)
        let b: Snapshot = try SceneCompiler.compile(twin, setting: setting, tier: 0)
        #expect(a.parts == b.parts, "the rim is physical: equal parts")
        #expect(a.rim == b.rim && a.lenses == b.lenses && a.gates == b.gates && a.shards == b.shards,
                "equal records")
        #expect(a.judgement == "impossible", "\(a.judgement)")
        #expect(a.judgement != b.judgement, "the judgements differ")
        #expect(a.digest != b.digest, "the digests differ")
        print("PROBE scene-judgement impossible \(a.judgement) twin \(b.judgement)")
    }

    @Test func refusals() throws {
        let level: Level = try Self.kindsLevel()
        // Lens 0 fixed (petals 2, amplitude 1, twist 3); lens 1 over petals [1, 2, 3], amplitudes [1, 2], twist turns.
        let petals: [Int] = [2, 1]
        let amplitudes: [Int] = [1, 1]
        let twists: [Int] = [3, 0]
        struct Case {
            let label: String
            let petals: [Int]
            let amplitudes: [Int]
            let twists: [Int]
            let tier: Int
            let expected: PolarWaveglassSceneError
        }
        let petalCount: PolarWaveglassSceneError = .setting(reason: "petals count")
        let amplitudeCount: PolarWaveglassSceneError = .setting(reason: "amplitude count")
        let twistCount: PolarWaveglassSceneError = .setting(reason: "twist count")
        let cases: [Case] = [
            Case(label: "tier -1", petals: petals, amplitudes: amplitudes, twists: twists, tier: -1,
                 expected: .tier(-1)),
            Case(label: "tier 4", petals: petals, amplitudes: amplitudes, twists: twists, tier: 4, expected: .tier(4)),
            Case(label: "tier before the setting", petals: [2], amplitudes: amplitudes, twists: twists, tier: 4,
                 expected: .tier(4)),
            Case(label: "too few petals", petals: [2], amplitudes: amplitudes, twists: twists, tier: 0,
                 expected: petalCount),
            Case(label: "too many petals", petals: [2, 1, 1], amplitudes: amplitudes, twists: twists, tier: 0,
                 expected: petalCount),
            Case(label: "too few amplitudes", petals: petals, amplitudes: [1], twists: twists, tier: 0,
                 expected: amplitudeCount),
            Case(label: "too few twists", petals: petals, amplitudes: amplitudes, twists: [3], tier: 0,
                 expected: twistCount),
            Case(label: "petals count before amplitude count", petals: [2], amplitudes: [1], twists: [3], tier: 0,
                 expected: petalCount),
            Case(label: "counts before values", petals: [5, 1], amplitudes: [1], twists: twists, tier: 0,
                 expected: amplitudeCount),
            Case(label: "fixed petals moved", petals: [3, 1], amplitudes: amplitudes, twists: twists, tier: 0,
                 expected: .setting(reason: "petals 0")),
            Case(label: "petals outside the allowed list", petals: [2, 4], amplitudes: amplitudes, twists: twists,
                 tier: 0, expected: .setting(reason: "petals 1")),
            Case(label: "amplitude outside the allowed list", petals: petals, amplitudes: [1, 3], twists: twists,
                 tier: 0, expected: .setting(reason: "amplitude 1")),
            Case(label: "fixed amplitude moved", petals: petals, amplitudes: [2, 1], twists: twists, tier: 0,
                 expected: .setting(reason: "amplitude 0")),
            Case(label: "twist 24", petals: petals, amplitudes: amplitudes, twists: [3, 24], tier: 0,
                 expected: .setting(reason: "twist 1")),
            Case(label: "twist -1", petals: petals, amplitudes: amplitudes, twists: [3, -1], tier: 0,
                 expected: .setting(reason: "twist 1")),
            Case(label: "fixed twist moved", petals: petals, amplitudes: amplitudes, twists: [4, 0], tier: 0,
                 expected: .setting(reason: "twist 0")),
            Case(label: "lens 0 before lens 1", petals: [2, 4], amplitudes: amplitudes, twists: [4, 0], tier: 0,
                 expected: .setting(reason: "twist 0")),
            Case(label: "petals before amplitude in a lens", petals: [2, 4], amplitudes: [1, 3], twists: twists,
                 tier: 0, expected: .setting(reason: "petals 1")),
            Case(label: "amplitude before twist in a lens", petals: petals, amplitudes: [1, 3], twists: [3, 24],
                 tier: 0, expected: .setting(reason: "amplitude 1")),
        ]
        for check in cases {
            let candidate: PolarSetting = PolarSetting(petals: check.petals, amplitudes: check.amplitudes,
                                                       twists: check.twists)
            let refusal: SceneError? = Self.compileRefusal(level, setting: candidate, tier: check.tier)
            let cached: SceneError? = Self.cacheRefusal(level, setting: candidate, tier: check.tier)
            #expect(refusal == check.expected, "\(check.label): \(String(describing: refusal))")
            #expect(refusal?.reasonCode == Self.reasonCode, "\(check.label): reason code")
            #expect(cached == refusal, "\(check.label): the cache refuses the same way")
            #expect(cached?.reasonCode == Self.reasonCode, "\(check.label): cache reason code")
        }
        #expect(cases.count >= 5)
        let turnedBoard: PolarSetting = PolarSetting(petals: [2, 3], amplitudes: [1, 2], twists: [3, 23])
        let turned: SceneError? = Self.compileRefusal(level, setting: turnedBoard, tier: 0)
        #expect(turned == nil, "a board with every adjustable dial turned compiles: \(String(describing: turned))")
        let start: SceneError? = Self.compileRefusal(level, setting: level.startSetting, tier: 3)
        #expect(start == nil, "the start setting compiles: \(String(describing: start))")
        let mesh: SceneError = .mesh(part: "lens 0", reason: "open")
        #expect(mesh.reasonCode == Self.reasonCode)
        let budget: SceneError = .budget(tier: 3, vertices: 60_000)
        #expect(budget.reasonCode == Self.reasonCode)
    }

    @Test func probeCompileTimeOfTheLargestLevel() throws {
        let curriculum: PolarCurriculum = try Self.catalog()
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
              + "vertices \(snapshot.vertexCount) lenses \(entry.level.lenses.count) gates \(entry.level.gates.count) "
              + "shards \(entry.level.shards.count)")
        #expect(snapshot.parts.count == Self.expectedKeys(entry.level).count)
    }
}
