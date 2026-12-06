// BesselFountainSceneTests — feature R03-G07-04 T-R03G0704-005, 007, 009 and 011 (agent C) (FR-R03G0704-001 …
// 012; SC-R03G0704-001 … 005, 007, 008; spec US1 … US4, edge cases and counterexamples 1 … 3; research D1 … D10;
// contracts/scene.md). The 100 curriculum levels are loaded once (`FountainCurriculum.load()`), and the 800 scenes
// (100 levels × start and target settings × tiers 0 … 3) are compiled once per process, in parallel, with
// `BesselFountainSceneCompiler.compile`, into a shared static of compact records (part keys, totals, the counted
// sleeves, slabs, mode beads, level beads and tiles, closure problems and the mismatch lists of every check) that the
// count, mapping, sheet, sleeve, emitter, pump, record, budget and closure tests reuse.
//
// Checked independently of the compiler, from the vertex positions alone (research D1 … D6): ring k at radius
// 0.25 k, a height of h units at y = h · 2⁻¹². The fountain's vertices all lie at ring radii (or on the axis) at
// y(h(k)) or y(h(k)) − 0.04, and every ring has a vertex at (r_k, y(h(k))), with 2R (s + 1) + 2 vertices. The rim
// band spans r_R + 0.05 … r_R + 0.25 × −0.20 … 0.20. The crown part is the crown sleeves in crown order (r_k ± 0.05,
// a column 0 … 0.05 on ring 0, y(low) − 0.01 … y(high) + 0.01), the lid part one slab per lid, lids of one ceiling with
// overlapping spans sharing one slab over their union (research D4; bf-064 and bf-085 have such pairs) (r_first −
// 0.10 or the axis … r_last + 0.10, y(c) … y(c) + 0.05). An emitter, relative to its slot centre (radius
// 4.80, θ = π/4 + i π/2): the plinth's outer wall (radius 0.36) at heights 0 and b (fixed 0.10, amplitude 0.16, full
// 0.28); a column (radius 0.03, from b to b + 0.14 L + 0.08) for amplitude and full slots, a lock (top b + 0.24) for
// fixed ones; m mode-bead spheres between radii 0.18 and 0.30 at heights b … b + 0.12; above the top |ℓ| level beads,
// spheres for ℓ > 0 (top + 0.14 |ℓ| + 0.06) and discs for ℓ < 0 (top + 0.14 |ℓ| + 0.015). The pump part is P tiles in
// tile order, each centred at radius 5.60, θ = (j − (P − 1) ÷ 2) · 0.09, the first `pumpUsed` 0.40 high, the rest
// 0.12. Records equal `BesselFountainBasin.heights` and `judge`. Budgets: every scene fits
// `FamilyBudget.round3(.waveMathematics, tier:)`, tier 3 strictly below tier 0 with the same counts
// (`PROBE tier3-ratio`); a budget one vertex below the tier-0 count steps down one row; 100 vertices are refused with
// `.budget`. Every part validates closed, also on hand-built edge levels. Five digests are pinned ("RECORD" until two
// host runs agree; the test always prints `PROBE scene-digest <id> <hex>`) and recomputed here per research D8;
// bf-021's witness gives the same digest list twice; compiling leaves the play fingerprint unchanged; the cache equals
// `compile` and rebuilds per research D10; refusals carry "r3-g07.scene" in the order of research D9;
// `PROBE scene-compile-ms` for the largest curriculum scene (printed only, never asserted).
//
// Explicit types, plain loops, no time assertion, no closure literals in arrays, no random draw.
import BesselFountainCore
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import BesselFountainScene

/// The scene compiler tests of Bessel Fountain (R03-G07-04): counts, world mapping, the exact sheet, sleeves and slabs,
/// emitters, the pump, records, tier budgets, closure, edge levels, pinned digests, the cache and the refusals.
@Suite("BesselFountainScene")
struct BesselFountainSceneTests {
    typealias SceneCompiler = BesselFountainSceneCompiler
    typealias Level = BesselFountainLevel
    typealias Snapshot = FountainSceneSnapshot
    typealias SceneError = BesselFountainSceneError
    typealias Entry = FountainCurriculumEntry
    typealias Basin = BesselFountainBasin
    typealias Puzzle = BesselFountainPuzzle

    /// The scene reason code of every refusal.
    static let reasonCode: String = "r3-g07.scene"
    /// The pinned scene digests of bf-001, bf-021, bf-041, bf-061 and bf-081 at their target settings, tier 0
    /// ("RECORD" until T-R03G0704-013 pins them after two agreeing host runs).
    static let pinnedDigests: [String: String] = [
        "bf-001": "0b443e41e964eac0cfdb33765d03c8b55b9dbd125d4ddc5abcd647b1b3001369",
        "bf-021": "433619a644e05b270f9ca3562587e0a215d96898b4f707ee5cedad88fc03ee46",
        "bf-041": "9b0fc6f8e0cfa49a2a8b076fc7c58f1b4251cf1fbe07fbd5c992a3c931c9a155",
        "bf-061": "4734e0256aca9b6694509f0219ff8b6c9877b18c99a7834ef5bcc52aa6af26d9",
        "bf-081": "dde5eb41a3ad31bd80f1729bf21507b6f64dfdc4ea02f2a18887f176e0920485",
    ]
    /// The catalog indices of the pinned levels.
    static let pinnedIndices: [Int] = [0, 20, 40, 60, 80]
    /// The comparison tolerance of positions, 1e-9 world units.
    static let tolerance: Double = 1e-9
    /// The world height of one table unit: 0.25 ÷ 1,024 = 2⁻¹² (exact in binary floating point).
    static let heightUnit: Double = 0.000244140625
    /// The detail rows of research D7: (tier, revolution segments, sphere segments, bevel segments).
    static let detailRows: [[Int]] = [[0, 64, 6, 3], [1, 48, 5, 2], [2, 32, 4, 2], [3, 24, 3, 1]]
    /// The sheet thickness, crown half-width and margin, lid overhang and thickness (research D3, D4).
    static let sheetThickness: Double = 0.04
    static let sleeveHalfWidth: Double = 0.05
    static let sleeveMargin: Double = 0.01
    static let lidOverhang: Double = 0.10
    static let lidThickness: Double = 0.05
    /// The emitter dimensions of research D5.
    static let slotRadius: Double = 4.80
    static let plinthRadius: Double = 0.36
    static let columnRadius: Double = 0.03
    static let beadRadius: Double = 0.06
    static let discRadius: Double = 0.09
    static let discHalfHeight: Double = 0.015
    static let beadCircle: Double = 0.24
    static let beadStep: Double = 0.14
    /// The pump dimensions of research D6.
    static let pumpRadius: Double = 5.60
    static let pumpStep: Double = 0.09
    static let usedTile: Double = 0.40
    static let unusedTile: Double = 0.12

    // MARK: Shared catalog, references and sweep

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<FountainCurriculum, FountainCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<FountainCurriculum, FountainCurriculumError> {
        do {
            return .success(try FountainCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum, or its load error.
    static func catalog() throws -> FountainCurriculum {
        try loaded.get()
    }

    /// The vertex counts of one detail row's shapes, computed here: a solid cylinder 2 (s + 1) + 2, a closed band
    /// 5 (s + 1) (research D2), and the shared sphere and bevelled boxes built with the row's segments.
    struct RowCounts: Sendable {
        let column: Int
        let band: Int
        let sphere: Int
        let lock: Int
        let tallTile: Int
        let lowTile: Int
    }

    /// The counts per detail row (empty when a reference shape does not build).
    static let rowCounts: [RowCounts] = buildRowCounts()

    /// Builds the reference counts of every detail row.
    static func buildRowCounts() -> [RowCounts] {
        var result: [RowCounts] = []
        for row in detailRows {
            let s: Int = row[1]
            guard let sphere = try? Mesh.sphere(centre: Vec3.zero, radius: beadRadius, segments: row[2]),
                  let lock = try? Mesh.bevelledBox(size: Vec3(0.24, 0.24, 0.24), radius: 0.04, segments: row[3]),
                  let tall = try? Mesh.bevelledBox(size: Vec3(0.30, usedTile, 0.30), radius: 0.04, segments: row[3]),
                  let low = try? Mesh.bevelledBox(size: Vec3(0.30, unusedTile, 0.30), radius: 0.04,
                                                  segments: row[3]) else { return [] }
            result.append(RowCounts(column: 2 * (s + 1) + 2, band: 5 * (s + 1), sphere: sphere.positions.count,
                                    lock: lock.positions.count, tallTile: tall.positions.count,
                                    lowTile: low.positions.count))
        }
        return result
    }

    /// Everything one inspection of a snapshot found, by check.
    struct Inspection: Sendable {
        /// World mapping mismatches (rim, slot and tile centres).
        var mapping: [String] = []
        /// Fountain sheet mismatches (ring radii, ring heights, vertex count).
        var sheet: [String] = []
        /// Crown sleeve and lid slab mismatches.
        var sleeves: [String] = []
        /// Emitter mismatches (plinth, lock or column, mode beads, level beads).
        var emitters: [String] = []
        /// Pump tile mismatches.
        var pump: [String] = []
        /// Record mismatches against `heights` and `judge`, and roles.
        var records: [String] = []
        /// Bounds and camera mismatches.
        var bounds: [String] = []
        /// Counted sleeves, slabs, mode beads, level beads and tiles.
        var counts: [Int] = [0, 0, 0, 0, 0]
        /// The lowest and highest fountain vertex heights.
        var sheetLow: Double = Double.infinity
        var sheetHigh: Double = -Double.infinity

        /// Every mismatch line.
        var all: [String] { mapping + sheet + sleeves + emitters + pump + records + bounds }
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
        /// The expected sleeves, slabs, mode beads, level beads and tiles.
        let expectedCounts: [Int]
    }

    /// The 800 scenes, compiled once per process (catalog order; start then target; tiers 0 … 3).
    static let sweep: [SceneRecord] = buildSweep()

    /// Compiles the 800 scenes into records, one job per level spread over the cores. Closure is checked once per
    /// distinct mesh key (the basin, crown and lid parts depend on the level and row only). Empty when the catalog
    /// does not load.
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
            let settings: [FountainSetting] = [level.startSetting, entry.target]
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
    static func record(_ entry: Entry, setting: FountainSetting, which: Int, tier: Int, label: String,
                       checked: inout Set<String>) -> SceneRecord {
        let level: Level = entry.level
        let expected: [String] = expectedKeys(level)
        let counts: [Int] = expectedCounts(level, setting: setting)
        let snapshot: Snapshot
        do {
            snapshot = try SceneCompiler.compile(level, setting: setting, tier: tier)
        } catch {
            return SceneRecord(label: label, entryIndex: entry.index, which: which, tier: tier,
                               failure: "\(error)", keys: [], expectedKeys: expected, echoesInputs: false,
                               vertexCount: 0, drawCalls: 0, detailTier: -1, meshVertices: 0, openParts: [],
                               inspection: Inspection(), expectedCounts: counts)
        }
        var meshVertices: Int = 0
        var openParts: [String] = []
        for part in snapshot.parts {
            meshVertices += part.mesh.positions.count
            let key: String = meshKey(part, setting: snapshot.setting, row: snapshot.detailTier)
            if checked.contains(key) { continue }
            checked.insert(key)
            if let problem = closureProblem(part.mesh) {
                openParts.append("\(part.kind.rawValue) \(part.index): \(problem)")
            }
        }
        let echoes: Bool = snapshot.levelFingerprint == level.fingerprint && snapshot.setting == setting
            && snapshot.tier == tier
        return SceneRecord(label: label, entryIndex: entry.index, which: which, tier: tier, failure: nil,
                           keys: partKeys(snapshot), expectedKeys: expected, echoesInputs: echoes,
                           vertexCount: snapshot.vertexCount, drawCalls: snapshot.drawCalls,
                           detailTier: snapshot.detailTier, meshVertices: meshVertices, openParts: openParts,
                           inspection: inspect(level, snapshot, label: label), expectedCounts: counts)
    }

    /// The key of a part's mesh for the closure check: level-only parts by row; an emitter by its term; the pump by
    /// its use; the fountain by its setting.
    static func meshKey(_ part: FountainScenePart, setting: FountainSetting, row: Int) -> String {
        var key: String = "\(part.kind.rawValue) \(part.index) row \(row)"
        switch part.kind {
        case .basin, .crowns, .lids:
            break
        case .fountain:
            for term in setting.slots { key += " \(term.mode).\(term.level)" }
        case .emitter:
            if part.index >= 0 && part.index < setting.slots.count {
                key += " \(setting.slots[part.index].mode).\(setting.slots[part.index].level)"
            }
        case .pump:
            var used: Int = 0
            for term in setting.slots { used += abs(term.level) }
            key += " used \(used)"
        }
        return key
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

    /// The world height of `units` computed here: units · 2⁻¹².
    static func y(_ units: Int) -> Double {
        Double(units) * heightUnit
    }

    /// The radius of ring `k` computed here: 0.25 k.
    static func ring(_ k: Int) -> Double {
        0.25 * Double(k)
    }

    /// The world point at radius `r` and clockwise angle `theta` from −z, at height `y`.
    static func point(radius r: Double, angle theta: Double, y: Double) -> Vec3 {
        Vec3(r * sin(theta), y, -r * cos(theta))
    }

    /// The centre of slot `slot` computed here: radius 4.80, θ = π/4 + slot π/2, y 0.
    static func slotCentre(_ slot: Int) -> Vec3 {
        point(radius: slotRadius, angle: Double.pi / 4 + Double(slot) * Double.pi / 2, y: 0)
    }

    /// The centre of pump tile `tile` of `pump` computed here: radius 5.60, θ = (tile − (P − 1) ÷ 2) · 0.09, y 0.
    static func tileCentre(_ tile: Int, pump: Int) -> Vec3 {
        point(radius: pumpRadius, angle: (Double(tile) - Double(pump - 1) / 2) * pumpStep, y: 0)
    }

    /// The plinth height of `kind` computed here: fixed 0.10, amplitude 0.16, full 0.28.
    static func plinth(_ kind: SlotKind) -> Double {
        switch kind {
        case .fixed: return 0.10
        case .amplitude: return 0.16
        case .full: return 0.28
        }
    }

    /// The top of slot `kind`'s stand at limit `limit`: the lock top b + 0.24 for fixed slots, else the column top
    /// b + 0.14 L + 0.08.
    static func standTop(_ kind: SlotKind, limit: Int) -> Double {
        let b: Double = plinth(kind)
        return kind == .fixed ? b + 0.24 : b + beadStep * Double(limit) + 0.08
    }

    /// The colour role of a part of `kind` (one role per kind).
    static func expectedRole(_ kind: FountainPartKind) -> FountainColorRole {
        switch kind {
        case .basin: return .rim
        case .fountain: return .fountain
        case .crowns: return .crowns
        case .lids: return .lids
        case .emitter: return .emitter
        case .pump: return .pump
        }
    }

    /// The expected part keys of `level`: basin, fountain, crowns, lids (only with lids), emitters 0 … N − 1, pump.
    static func expectedKeys(_ level: Level) -> [String] {
        var keys: [String] = ["basin 0", "fountain 0", "crowns 0"]
        if !level.lids.isEmpty { keys.append("lids 0") }
        for slot in 0..<level.slots.count { keys.append("emitter \(slot)") }
        keys.append("pump 0")
        return keys
    }

    /// The slabs of `level` (research D4, implement-log I1): lids of one ceiling whose ring spans overlap share one
    /// slab over the union of their spans, placed where the first of them stands; other lids get a slab each.
    static func distinctLids(_ level: Level) -> [FountainLid] {
        var spans: [(first: Int, last: Int, ceiling: Int)] = []
        for lid in level.lids {
            var first: Int = lid.first
            var last: Int = lid.last
            var position: Int = spans.count
            var index: Int = 0
            while index < spans.count {
                let span = spans[index]
                if span.ceiling == lid.ceiling && span.first <= last && first <= span.last {
                    first = min(first, span.first)
                    last = max(last, span.last)
                    position = min(position, index)
                    spans.remove(at: index)
                    index = 0
                } else {
                    index += 1
                }
            }
            spans.insert((first: first, last: last, ceiling: lid.ceiling), at: min(position, spans.count))
        }
        var result: [FountainLid] = []
        for span in spans { result.append(FountainLid(first: span.first, last: span.last, ceiling: span.ceiling)) }
        return result
    }

    /// The expected sleeves (C), slabs (distinct lids), mode beads (Σ mode), level beads (Σ |level|) and tiles (P).
    static func expectedCounts(_ level: Level, setting: FountainSetting) -> [Int] {
        var modes: Int = 0
        var levels: Int = 0
        for term in setting.slots {
            modes += term.mode
            levels += abs(term.level)
        }
        return [level.crowns.count, distinctLids(level).count, modes, levels, level.pump]
    }

    /// The (kind, index) pairs of `snapshot` as "kind index" strings.
    static func partKeys(_ snapshot: Snapshot) -> [String] {
        var keys: [String] = []
        for part in snapshot.parts { keys.append("\(part.kind.rawValue) \(part.index)") }
        return keys
    }

    /// The part of `kind` and `index` in `snapshot`, or nil.
    static func part(_ snapshot: Snapshot, _ kind: FountainPartKind, _ index: Int) -> FountainScenePart? {
        for candidate in snapshot.parts where candidate.kind == kind && candidate.index == index {
            return candidate
        }
        return nil
    }

    /// The positions of the part of `kind` and `index` (empty when it is missing).
    static func positions(_ snapshot: Snapshot, _ kind: FountainPartKind, _ index: Int) -> [Vec3] {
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

    /// The labelled closure problems of every part of `snapshot`.
    static func openParts(_ snapshot: Snapshot, label: String) -> [String] {
        var lines: [String] = []
        for part in snapshot.parts {
            if let problem = closureProblem(part.mesh) {
                lines.append("\(label) \(part.kind.rawValue) \(part.index): \(problem)")
            }
        }
        return lines
    }

    /// The detail row `row` of the research table, or row 0 when it is missing.
    static func detail(_ row: Int) -> [Int] {
        row >= 0 && row < detailRows.count ? detailRows[row] : detailRows[0]
    }

    /// The reference counts of row `row`, or nil when they are missing.
    static func counts(_ row: Int) -> RowCounts? {
        row >= 0 && row < rowCounts.count ? rowCounts[row] : nil
    }

    /// Whether `a` and `b` agree within `tol` in every coordinate.
    static func near(_ a: Vec3, _ b: Vec3, _ tol: Double = BesselFountainSceneTests.tolerance) -> Bool {
        abs(a.x - b.x) <= tol && abs(a.y - b.y) <= tol && abs(a.z - b.z) <= tol
    }

    /// The horizontal distance of `p` from the y axis.
    static func radial(_ p: Vec3) -> Double {
        (p.x * p.x + p.z * p.z).squareRoot()
    }

    /// The horizontal distance of `p` from the vertical line through `centre`.
    static func across(_ p: Vec3, from centre: Vec3) -> Double {
        let dx: Double = p.x - centre.x
        let dz: Double = p.z - centre.z
        return (dx * dx + dz * dz).squareRoot()
    }

    /// The lowest and highest y of `positions` (infinities for none).
    static func heightRange(_ positions: [Vec3]) -> (low: Double, high: Double) {
        var low: Double = Double.infinity
        var high: Double = -Double.infinity
        for p in positions {
            low = min(low, p.y)
            high = max(high, p.y)
        }
        return (low, high)
    }

    /// Why `positions` are not the closed band inner … outer × bottom … top (every radius inner or outer, every
    /// height bottom or top, both extremes reached); nil when they are.
    static func bandMismatch(_ positions: ArraySlice<Vec3>, inner: Double, outer: Double, bottom: Double,
                             top: Double) -> String? {
        let tol: Double = tolerance
        var stray: Int = 0
        var low: Double = Double.infinity
        var high: Double = -Double.infinity
        var widest: Double = 0
        for p in positions {
            let r: Double = radial(p)
            widest = max(widest, r)
            low = min(low, p.y)
            high = max(high, p.y)
            let onWall: Bool = abs(r - inner) <= tol || abs(r - outer) <= tol
            let onFace: Bool = abs(p.y - bottom) <= tol || abs(p.y - top) <= tol
            if !onWall || !onFace { stray += 1 }
        }
        if stray > 0 { return "\(stray) vertices off radii \(inner), \(outer) and heights \(bottom), \(top)" }
        if abs(low - bottom) > tol || abs(high - top) > tol {
            return "spans y \(low) … \(high), not \(bottom) … \(top)"
        }
        if abs(widest - outer) > tol { return "reaches radius \(widest), not \(outer)" }
        return nil
    }

    // MARK: Inspection (independent of the compiler)

    /// Inspects every part of `snapshot` and its records and bounds.
    static func inspect(_ level: Level, _ snapshot: Snapshot, label: String) -> Inspection {
        var found: Inspection = Inspection()
        let row: Int = snapshot.detailTier
        guard let reference = counts(row) else {
            found.mapping.append("\(label): no reference counts for row \(row)")
            return found
        }
        for part in snapshot.parts where part.role != expectedRole(part.kind) {
            found.records.append("\(label) \(part.kind.rawValue) \(part.index): role \(part.role)")
        }
        let setting: FountainSetting = snapshot.setting
        let judgement: FountainJudgement = Basin.judge(level, setting: setting)
        if let basin = part(snapshot, .basin, 0) {
            let rim: Double = ring(level.rings)
            if basin.mesh.positions.count != reference.band {
                found.mapping.append("\(label) basin: \(basin.mesh.positions.count) vertices, not \(reference.band)")
            }
            if let problem = bandMismatch(basin.mesh.positions[...], inner: rim + 0.05, outer: rim + 0.25,
                                          bottom: -0.20, top: 0.20) {
                found.mapping.append("\(label) basin: \(problem)")
            }
        } else {
            found.mapping.append("\(label) basin: missing")
        }
        if let fountain = part(snapshot, .fountain, 0) {
            inspectSheet(level, part: fountain, heights: Basin.heights(level, setting: setting), row: row,
                         label: label, into: &found)
        } else {
            found.sheet.append("\(label) fountain: missing")
        }
        if let crowns = part(snapshot, .crowns, 0) {
            inspectCrowns(level, part: crowns, reference: reference, label: label, into: &found)
        } else {
            found.sleeves.append("\(label) crowns: missing")
        }
        if !level.lids.isEmpty {
            if let lids = part(snapshot, .lids, 0) {
                inspectLids(level, part: lids, reference: reference, label: label, into: &found)
            } else {
                found.sleeves.append("\(label) lids: missing")
            }
        }
        for slot in 0..<level.slots.count {
            guard let emitter = part(snapshot, .emitter, slot), slot < setting.slots.count else {
                found.emitters.append("\(label) emitter \(slot): missing")
                continue
            }
            inspectEmitter(level, part: emitter, term: setting.slots[slot], reference: reference, label: label,
                           into: &found)
        }
        if let pump = part(snapshot, .pump, 0) {
            inspectPump(level, part: pump, used: judgement.pumpUsed, reference: reference, label: label,
                        into: &found)
        } else {
            found.pump.append("\(label) pump: missing")
        }
        found.records += recordMismatches(level, snapshot, judgement: judgement, label: label)
        if let mismatch = boundsMismatch(snapshot) { found.bounds.append("\(label) bounds: \(mismatch)") }
        return found
    }

    /// Checks the fountain sheet (research D3, FR-003, SC-004): 2R (s + 1) + 2 vertices, every one at a ring's
    /// radius (the axis for ring 0) and at that ring's height or 0.04 below, and every ring with a vertex exactly at
    /// (r_k, y(h(k))). So no vertex lies between two rings and the sheet is straight between them.
    static func inspectSheet(_ level: Level, part: FountainScenePart, heights: [Int], row: Int, label: String,
                             into found: inout Inspection) {
        let name: String = "\(label) fountain"
        let rings: Int = level.rings
        guard heights.count == rings + 1 else {
            found.sheet.append("\(name): \(heights.count) heights for \(rings) rings")
            return
        }
        let positions: [Vec3] = part.mesh.positions
        let expected: Int = 2 * rings * (detail(row)[1] + 1) + 2
        if positions.count != expected {
            found.sheet.append("\(name): \(positions.count) vertices, expected \(expected)")
        }
        let tol: Double = tolerance
        var hit: [Bool] = [Bool](repeating: false, count: rings + 1)
        var offRing: Int = 0
        var offHeight: Int = 0
        for p in positions {
            found.sheetLow = min(found.sheetLow, p.y)
            found.sheetHigh = max(found.sheetHigh, p.y)
            let r: Double = radial(p)
            let k: Int = Int((r / 0.25).rounded())
            if k < 0 || k > rings || abs(r - ring(k)) > tol {
                offRing += 1
                continue
            }
            let top: Double = y(heights[k])
            if abs(p.y - top) <= tol {
                hit[k] = true
            } else if abs(p.y - (top - sheetThickness)) > tol {
                offHeight += 1
            }
        }
        if offRing > 0 { found.sheet.append("\(name): \(offRing) vertices between rings") }
        if offHeight > 0 { found.sheet.append("\(name): \(offHeight) vertices off their ring's heights") }
        for k in 0...rings where !hit[k] {
            found.sheet.append("\(name): no vertex at ring \(k) (\(ring(k)), \(y(heights[k])))")
        }
    }

    /// Checks the crown part: the sleeves in crown order, each r_k ± 0.05 (a column 0 … 0.05 on ring 0) and
    /// y(low) − 0.01 … y(high) + 0.01 (research D4, FR-004).
    static func inspectCrowns(_ level: Level, part: FountainScenePart, reference: RowCounts, label: String,
                              into found: inout Inspection) {
        let positions: [Vec3] = part.mesh.positions
        var offset: Int = 0
        for (index, crown) in level.crowns.enumerated() {
            let count: Int = crown.ring == 0 ? reference.column : reference.band
            guard offset + count <= positions.count else {
                found.sleeves.append("\(label) crown \(index): the part ends at vertex \(positions.count)")
                return
            }
            let r: Double = ring(crown.ring)
            let inner: Double = crown.ring == 0 ? 0 : r - sleeveHalfWidth
            let outer: Double = crown.ring == 0 ? sleeveHalfWidth : r + sleeveHalfWidth
            if let problem = bandMismatch(positions[offset..<(offset + count)], inner: inner, outer: outer,
                                          bottom: y(crown.low) - sleeveMargin, top: y(crown.high) + sleeveMargin) {
                found.sleeves.append("\(label) crown \(index) (ring \(crown.ring)): \(problem)")
            } else {
                found.counts[0] += 1
            }
            offset += count
        }
        if offset != positions.count {
            found.sleeves.append("\(label) crowns: \(positions.count) vertices, the sleeves hold \(offset)")
        }
    }

    /// Checks the lid part: one slab per distinct lid in lid order, r_first − 0.10 (the axis when first = 0) …
    /// r_last + 0.10 and y(c) … y(c) + 0.05 (research D4, FR-005).
    static func inspectLids(_ level: Level, part: FountainScenePart, reference: RowCounts, label: String,
                            into found: inout Inspection) {
        let positions: [Vec3] = part.mesh.positions
        var offset: Int = 0
        for (index, lid) in distinctLids(level).enumerated() {
            let count: Int = lid.first == 0 ? reference.column : reference.band
            guard offset + count <= positions.count else {
                found.sleeves.append("\(label) slab \(index): the part ends at vertex \(positions.count)")
                return
            }
            let inner: Double = lid.first == 0 ? 0 : ring(lid.first) - lidOverhang
            if let problem = bandMismatch(positions[offset..<(offset + count)], inner: inner,
                                          outer: ring(lid.last) + lidOverhang, bottom: y(lid.ceiling),
                                          top: y(lid.ceiling) + lidThickness) {
                found.sleeves.append("\(label) slab \(index) (\(lid.first) … \(lid.last) at \(lid.ceiling)): "
                                     + problem)
            } else {
                found.counts[1] += 1
            }
            offset += count
        }
        if offset != positions.count {
            found.sleeves.append("\(label) lids: \(positions.count) vertices, the slabs hold \(offset)")
        }
    }

    /// Checks one emitter relative to its slot centre (research D5, FR-006, counterexample 2): the vertex count of
    /// plinth, lock or column and beads; the plinth wall at heights 0 and b; the column (none for a fixed slot); m
    /// mode-bead spheres; |ℓ| level beads above the top, spheres for ℓ > 0 and discs for ℓ < 0; the top height.
    static func inspectEmitter(_ level: Level, part: FountainScenePart, term: DrumTerm, reference: RowCounts,
                               label: String, into found: inout Inspection) {
        let slot: Int = part.index
        let kind: SlotKind = level.slots[slot].kind
        let name: String = "\(label) emitter \(slot) (\(kind.rawValue), \(term.mode).\(term.level))"
        let tol: Double = tolerance
        let centre: Vec3 = slotCentre(slot)
        let b: Double = plinth(kind)
        let top: Double = standTop(kind, limit: level.limit)
        let beads: Int = abs(term.level)
        let perBead: Int = term.level > 0 ? reference.sphere : reference.column
        let stand: Int = reference.column + (kind == .fixed ? reference.lock : reference.column)
        let expected: Int = stand + term.mode * reference.sphere + beads * perBead
        let positions: [Vec3] = part.mesh.positions
        if positions.count != expected {
            found.emitters.append("\(name): \(positions.count) vertices, expected \(expected)")
        }
        var wall: Int = 0
        var wallTop: Int = 0
        var wallStray: Int = 0
        var column: Int = 0
        var modeVertices: Int = 0
        var levelVertices: Int = 0
        var levelStray: Int = 0
        var outside: Int = 0
        var low: Double = Double.infinity
        var high: Double = -Double.infinity
        let beadReach: Double = term.level > 0 ? beadRadius : discRadius
        for p in positions {
            let d: Double = across(p, from: centre)
            low = min(low, p.y)
            high = max(high, p.y)
            if d > plinthRadius + tol { outside += 1 }
            if abs(d - plinthRadius) <= tol {
                wall += 1
                if abs(p.y - b) <= tol {
                    wallTop += 1
                } else if abs(p.y) > tol {
                    wallStray += 1
                }
            }
            if abs(d - columnRadius) <= tol && (abs(p.y - b) <= tol || abs(p.y - top) <= tol) { column += 1 }
            if p.y >= b - tol && p.y <= b + 2 * beadRadius + tol && d >= beadCircle - beadRadius - tol
                && d <= beadCircle + beadRadius + tol {
                modeVertices += 1
            }
            if p.y > top + 1e-6 {
                levelVertices += 1
                if d > beadReach + tol { levelStray += 1 }
            }
        }
        if outside > 0 { found.emitters.append("\(name): \(outside) vertices beyond the plinth") }
        if abs(low) > tol { found.emitters.append("\(name): lowest vertex \(low), not 0") }
        // The plinth's outer wall: s + 1 vertices at y = 0 and s + 1 at y = b (a solid cylinder less its two poles).
        let wallVertices: Int = reference.column - 2
        if wall != wallVertices || wallTop * 2 != wall || wallStray > 0 {
            found.emitters.append("\(name): plinth wall \(wall) vertices (expected \(wallVertices)), \(wallTop) at b "
                                  + "\(b), \(wallStray) stray")
        }
        let wantedColumn: Int = kind == .fixed ? 0 : wallVertices
        if column != wantedColumn {
            found.emitters.append("\(name): \(column) column wall vertices at b and top, expected \(wantedColumn)")
        }
        if modeVertices == term.mode * reference.sphere {
            found.counts[2] += term.mode
        } else {
            found.emitters.append("\(name): \(modeVertices) mode-bead vertices, expected \(term.mode) spheres")
        }
        if levelVertices == beads * perBead && levelStray == 0 {
            found.counts[3] += beads
        } else {
            found.emitters.append("\(name): \(levelVertices) level-bead vertices (\(levelStray) too wide), "
                                  + "expected \(beads) \(term.level > 0 ? "spheres" : "discs")")
        }
        var wantedHigh: Double = top
        if term.level > 0 { wantedHigh = top + beadStep * Double(beads) + beadRadius }
        if term.level < 0 { wantedHigh = top + beadStep * Double(beads) + discHalfHeight }
        if abs(high - wantedHigh) > tol {
            found.emitters.append("\(name): top \(high), expected \(wantedHigh)")
        }
    }

    /// Checks the pump part: P tiles in tile order, tile j's box midpoint at its place, 0.40 high for j < used, else
    /// 0.12,
    /// standing on y = 0 (research D6, FR-007).
    static func inspectPump(_ level: Level, part: FountainScenePart, used: Int, reference: RowCounts, label: String,
                            into found: inout Inspection) {
        let positions: [Vec3] = part.mesh.positions
        let tol: Double = tolerance
        var offset: Int = 0
        for tile in 0..<level.pump {
            let tall: Bool = tile < used
            let count: Int = tall ? reference.tallTile : reference.lowTile
            guard offset + count <= positions.count else {
                found.pump.append("\(label) tile \(tile): the part ends at vertex \(positions.count)")
                return
            }
            var lowest: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
            var highest: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
            for p in positions[offset..<(offset + count)] {
                lowest = Vec3(min(lowest.x, p.x), min(lowest.y, p.y), min(lowest.z, p.z))
                highest = Vec3(max(highest.x, p.x), max(highest.y, p.y), max(highest.z, p.z))
            }
            let low: Double = lowest.y
            let high: Double = highest.y
            let mean: Vec3 = (lowest + highest) * 0.5
            let centre: Vec3 = tileCentre(tile, pump: level.pump)
            let wanted: Double = tall ? usedTile : unusedTile
            var good: Bool = true
            if abs(mean.x - centre.x) > tol || abs(mean.z - centre.z) > tol {
                found.pump.append("\(label) tile \(tile): centred at \(mean), expected \(centre)")
                good = false
            }
            if abs(low) > tol || abs(high - wanted) > tol {
                found.pump.append("\(label) tile \(tile): y \(low) … \(high), expected 0 … \(wanted)")
                good = false
            }
            if good { found.counts[4] += 1 }
            offset += count
        }
        if offset != positions.count {
            found.pump.append("\(label) pump: \(positions.count) vertices, the tiles hold \(offset)")
        }
    }

    /// The record mismatches against `heights` and `judge` (US4 AC3, SC-004).
    static func recordMismatches(_ level: Level, _ snapshot: Snapshot, judgement: FountainJudgement,
                                 label: String) -> [String] {
        var lines: [String] = []
        if snapshot.heights != Basin.heights(level, setting: snapshot.setting) {
            lines.append("\(label): heights \(snapshot.heights) differ from the basin")
        }
        if snapshot.heights != judgement.heights { lines.append("\(label): heights differ from the judge") }
        if snapshot.pump != level.pump { lines.append("\(label): pump \(snapshot.pump), level \(level.pump)") }
        if snapshot.pumpUsed != judgement.pumpUsed {
            lines.append("\(label): pump used \(snapshot.pumpUsed), judge \(judgement.pumpUsed)")
        }
        if snapshot.crowns.count != level.crowns.count || judgement.crowns.count != level.crowns.count {
            lines.append("\(label): \(snapshot.crowns.count) crown records for \(level.crowns.count) crowns")
        } else {
            for (index, crown) in level.crowns.enumerated() {
                let record: FountainCrownRecord = snapshot.crowns[index]
                let state: FountainCrownState = judgement.crowns[index]
                if record.crown != index || record.ring != crown.ring || record.low != crown.low
                    || record.high != crown.high || record.height != state.height || record.passed != state.passed {
                    lines.append("\(label) crown \(index): record \(record), judge \(state)")
                }
            }
        }
        if snapshot.lids.count != level.lids.count {
            lines.append("\(label): \(snapshot.lids.count) lid records for \(level.lids.count) lids")
        } else {
            for (index, lid) in level.lids.enumerated() {
                let record: FountainLidRecord = snapshot.lids[index]
                var touched: Bool = false
                for contact in judgement.lidContacts {
                    if case .lidContact(let touchedLid, _) = contact, touchedLid == index { touched = true }
                }
                if record.lid != index || record.first != lid.first || record.last != lid.last
                    || record.ceiling != lid.ceiling || record.touched != touched {
                    lines.append("\(label) lid \(index): record \(record), touched \(touched)")
                }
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

    /// The digest of `snapshot` recomputed here (research D8).
    static func expectedDigest(_ level: Level, _ snapshot: Snapshot) -> String {
        var text: String = "bf-scene 1\n\(snapshot.tier) \(snapshot.detailTier)\n"
        for part in snapshot.parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest)"
            switch part.kind {
            case .basin:
                break
            case .fountain:
                var heights: [String] = []
                for h in snapshot.heights { heights.append(String(h)) }
                text += " heights " + heights.joined(separator: ",")
            case .crowns:
                var crowns: [String] = []
                for c in snapshot.crowns {
                    crowns.append("\(c.ring):\(c.low):\(c.high):\(c.height):\(c.passed ? 1 : 0)")
                }
                text += " crowns " + crowns.joined(separator: ";")
            case .lids:
                var lids: [String] = []
                for l in snapshot.lids { lids.append("\(l.first):\(l.last):\(l.ceiling):\(l.touched ? 1 : 0)") }
                text += " lids " + lids.joined(separator: ";")
            case .emitter:
                if part.index >= 0 && part.index < snapshot.setting.slots.count && part.index < level.slots.count {
                    let term: DrumTerm = snapshot.setting.slots[part.index]
                    text += " term \(level.slots[part.index].kind.rawValue):\(term.mode):\(term.level)"
                }
            case .pump:
                text += " pump \(snapshot.pump):\(snapshot.pumpUsed)"
            }
            text += "\n"
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The refusal of `compile` with these inputs, or nil when it succeeds.
    static func compileRefusal(_ level: Level, setting: FountainSetting, tier: Int) -> SceneError? {
        do {
            _ = try SceneCompiler.compile(level, setting: setting, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `compile` against an explicit budget, or nil when it succeeds.
    static func budgetRefusal(_ level: Level, setting: FountainSetting, budget: FamilyBudget) -> SceneError? {
        do {
            _ = try SceneCompiler.compile(level, setting: setting, tier: 0, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of a cache snapshot with these inputs, or nil when it succeeds.
    static func cacheRefusal(_ level: Level, setting: FountainSetting, tier: Int) -> SceneError? {
        var cache: FountainSceneCache = FountainSceneCache(level: level)
        do {
            _ = try cache.snapshot(setting: setting, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    // MARK: Hand-built levels (each valid under BesselFountainLevel's rules; the start never rises)

    /// A slot of `kind` with the allowed `modes`, starting at `mode` and `level`.
    static func slot(_ kind: SlotKind, _ modes: [Int], _ mode: Int, _ level: Int) -> FountainSlot {
        FountainSlot(kind: kind, modes: modes, mode: mode, level: level)
    }

    /// The setting of (mode, level) pairs.
    static func setting(_ pairs: [[Int]]) -> FountainSetting {
        var terms: [DrumTerm] = []
        for pair in pairs where pair.count == 2 { terms.append(DrumTerm(mode: pair[0], level: pair[1])) }
        return FountainSetting(slots: terms)
    }

    /// The smallest level: 8 rings, 1 amplitude slot (mode 1, level 0, L 1), 1 crown (ring 2, 900 … 1,000; h = 0 at
    /// the start, 934 at level +1), no lid, pump 1: 5 parts; level 0 shows no level bead.
    static func smallestLevel() throws -> Level {
        try Level(id: "bf-edge-smallest", rings: 8, limit: 1, pump: 1, slots: [slot(.amplitude, [1], 1, 0)],
                  crowns: [FountainCrown(ring: 2, low: 900, high: 1_000)], lids: [], budget: 6)
    }

    /// The rules maximum: 16 rings, L 2, pump 12, 4 full slots of modes 1 … 5 ((5 · 5)⁴ = 390,625 settings; L 3
    /// would give 1,500,625, over the limit), starting at (5, +2), (4, −2), (3, +1), (1, 0); 17 crowns, one per ring
    /// (ring 0 at −12,288 … 0 misses the start's 1,024; ring 16 at −50 … 50 holds the rim's 0); 8 lids at ceilings
    /// 9,000 … 12,288, never reached (|h| ≤ 8 · 1,024). 9 parts.
    static func maximumLevel() throws -> Level {
        let modes: [Int] = [1, 2, 3, 4, 5]
        let slots: [FountainSlot] = [slot(.full, modes, 5, 2), slot(.full, modes, 4, -2), slot(.full, modes, 3, 1),
                                     slot(.full, modes, 1, 0)]
        var crowns: [FountainCrown] = []
        for k in 0...16 {
            if k == 0 {
                crowns.append(FountainCrown(ring: 0, low: -12_288, high: 0))
            } else if k == 16 {
                crowns.append(FountainCrown(ring: 16, low: -50, high: 50))
            } else {
                crowns.append(FountainCrown(ring: k, low: -2_000 - 10 * k, high: 2_000 + 10 * k))
            }
        }
        let spans: [[Int]] = [[0, 1, 9_000], [1, 3, 9_500], [2, 5, 10_000], [3, 6, 10_500], [4, 8, 11_000],
                              [6, 10, 11_500], [8, 12, 12_000], [10, 15, 12_288]]
        var lids: [FountainLid] = []
        for span in spans { lids.append(FountainLid(first: span[0], last: span[1], ceiling: span[2])) }
        return try Level(id: "bf-edge-maximum", rings: 16, limit: 2, pump: 12, slots: slots, crowns: crowns,
                         lids: lids, budget: 60)
    }

    /// An exact crown, a crown and a lid on ring 0: 12 rings, L 2, pump 4, amplitude (2, +1) and full [1, 3] at
    /// (1, −1); crowns ring 0 at 0 … 2,048 (a column; h = 0 at the start), ring 3 exactly 500 (h = 592 − 934 = −342 at
    /// the start, so unmet), ring 12 exactly 0; one lid over rings 0 … 2 at 3,000 (a disc from the axis).
    static func exactLevel() throws -> Level {
        let crowns: [FountainCrown] = [FountainCrown(ring: 0, low: 0, high: 2_048),
                                       FountainCrown(ring: 3, low: 500, high: 500),
                                       FountainCrown(ring: 12, low: 0, high: 0)]
        return try Level(id: "bf-edge-exact", rings: 12, limit: 2, pump: 4,
                         slots: [slot(.amplitude, [2], 2, 1), slot(.full, [1, 3], 1, -1)], crowns: crowns,
                         lids: [FountainLid(first: 0, last: 2, ceiling: 3_000)], budget: 10)
    }

    /// A trough: 16 rings, L 3, pump 6, full [1, 2] at (1, −3) and amplitude (3, 0); the crown over ring 4 at
    /// −3,000 … −2,000 holds −2,802, the crown over ring 8 at −100 … 100 misses −2,058; the jet stands at −3,072
    /// (y −0.75), so the sheet lies below the rest plane.
    static func troughLevel() throws -> Level {
        let crowns: [FountainCrown] = [FountainCrown(ring: 4, low: -3_000, high: -2_000),
                                       FountainCrown(ring: 8, low: -100, high: 100)]
        return try Level(id: "bf-edge-trough", rings: 16, limit: 3, pump: 6,
                         slots: [slot(.full, [1, 2], 1, -3), slot(.amplitude, [3], 3, 0)], crowns: crowns,
                         lids: [], budget: 10)
    }

    /// Overlapping and equal lids, and a fixed slot: 8 rings, L 1, pump 2, amplitude (1, 0) and fixed (2, +1); the
    /// crown over ring 1 at 0 … 500 misses 906; lids (1 … 4 at 2,000), (2 … 6 at 2,100) overlapping 100 units apart,
    /// and (3 … 5 at 1,500) twice: 3 slabs and 4 records.
    static func lidsLevel() throws -> Level {
        let lids: [FountainLid] = [FountainLid(first: 1, last: 4, ceiling: 2_000),
                                   FountainLid(first: 2, last: 6, ceiling: 2_100),
                                   FountainLid(first: 3, last: 5, ceiling: 1_500),
                                   FountainLid(first: 3, last: 5, ceiling: 1_500)]
        return try Level(id: "bf-edge-lids", rings: 8, limit: 1, pump: 2,
                         slots: [slot(.amplitude, [1], 1, 0), slot(.fixed, [2], 2, 1)],
                         crowns: [FountainCrown(ring: 1, low: 0, high: 500)], lids: lids, budget: 6)
    }

    /// Every slot kind: 8 rings, L 2, pump 3, fixed (2, +1), amplitude (1, 0) and full [1, 3] at (3, 0); the crown
    /// over ring 1 at 0 … 500 misses 906. Also the refusal level.
    static func kindsLevel() throws -> Level {
        try Level(id: "bf-edge-kinds", rings: 8, limit: 2, pump: 3,
                  slots: [slot(.fixed, [2], 2, 1), slot(.amplitude, [1], 1, 0), slot(.full, [1, 3], 3, 0)],
                  crowns: [FountainCrown(ring: 1, low: 0, high: 500)], lids: [], budget: 10)
    }

    /// The edge levels with the settings each is compiled at: the start, then every distinct setting one legal move
    /// away (a positive and a negative level on every adjustable slot), in move order.
    static func edgeCases() throws -> [(Level, [FountainSetting])] {
        let levels: [Level] = [try smallestLevel(), try maximumLevel(), try exactLevel(), try troughLevel(),
                               try lidsLevel(), try kindsLevel()]
        var result: [(Level, [FountainSetting])] = []
        for level in levels {
            let puzzle: Puzzle = Puzzle(level: level)
            var settings: [FountainSetting] = [level.startSetting]
            for move in puzzle.moves(in: level.startSetting) {
                if let next = puzzle.apply(move, to: level.startSetting), !settings.contains(next) {
                    settings.append(next)
                }
            }
            result.append((level, settings))
        }
        return result
    }

    // MARK: T-R03G0704-005 — every level becomes a scene (US1)

    @Test func everyCurriculumLevelCompiles() throws {
        let curriculum: FountainCurriculum = try Self.catalog()
        #expect(curriculum.entries.count == 100)
        #expect(Self.rowCounts.count == 4, "the reference shapes build")
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800, "100 levels × 2 settings × 4 tiers")
        for record in records {
            #expect(record.failure == nil, "\(record.label): \(record.failure ?? "")")
            if record.failure != nil { continue }
            #expect(record.keys == record.expectedKeys, "\(record.label): parts \(record.keys)")
            #expect(record.echoesInputs, "\(record.label): the snapshot echoes its inputs")
            #expect(record.detailTier == record.tier, "\(record.label): no step-down on a curriculum level")
            #expect(record.inspection.counts == record.expectedCounts,
                    "\(record.label): sleeves, slabs, mode beads, level beads, tiles \(record.inspection.counts)")
            #expect(record.inspection.bounds.isEmpty, "\(record.inspection.bounds.prefix(2))")
        }
        let kinds: [FountainPartKind] = FountainPartKind.allCases
        let expectedKinds: [FountainPartKind] = [.basin, .fountain, .crowns, .lids, .emitter, .pump]
        #expect(kinds == expectedKinds)
        let raw: [String] = ["basin", "fountain", "crowns", "lids", "emitter", "pump"]
        for (offset, kind) in kinds.enumerated() where offset < raw.count {
            #expect(kind.rawValue == raw[offset], "the digest names kind \(offset)")
        }
        var withLids: Int = 0
        for entry in curriculum.entries where !entry.level.lids.isEmpty { withLids += 1 }
        print("PROBE scene-levels-with-lids \(withLids)")
    }

    @Test func worldMappingIsExact() throws {
        for k in 0...16 {
            #expect(abs(SceneCompiler.ringRadius(k) - Self.ring(k)) <= 1e-12, "ring \(k)")
        }
        #expect(SceneCompiler.ringRadius(16) == 4.0, "ring 16 at 4.00")
        let units: [Int] = [0, 1, -1, 1_023, 1_024, -1_024, 4_085, 7_296, -7_264, 12_288, -12_288]
        for h in units {
            #expect(SceneCompiler.worldHeight(h) == Double(h) * Self.heightUnit, "height \(h) is exact")
        }
        #expect(SceneCompiler.worldHeight(12_288) == 3.0 && SceneCompiler.worldHeight(-12_288) == -3.0)
        for slot in 0..<4 {
            let centre: Vec3 = SceneCompiler.slotCentre(slot)
            #expect(Self.near(centre, Self.slotCentre(slot), 1e-12), "slot \(slot) at \(centre)")
            #expect(centre.y == 0)
            #expect(abs(Self.radial(centre) - Self.slotRadius) <= 1e-12)
        }
        // Slot 0 stands north-east (+x, −z), slot 1 south-east, slot 2 south-west, slot 3 north-west.
        let signs: [[Double]] = [[1, -1], [1, 1], [-1, 1], [-1, -1]]
        for slot in 0..<4 {
            let centre: Vec3 = SceneCompiler.slotCentre(slot)
            #expect(centre.x * signs[slot][0] > 3 && centre.z * signs[slot][1] > 3, "slot \(slot) quadrant")
        }
        for pump in 1...12 {
            for tile in 0..<pump {
                let centre: Vec3 = SceneCompiler.pumpTileCentre(tile, pump: pump)
                #expect(Self.near(centre, Self.tileCentre(tile, pump: pump), 1e-12), "tile \(tile) of \(pump)")
                #expect(abs(Self.radial(centre) - Self.pumpRadius) <= 1e-12)
            }
        }
        var lines: [String] = []
        for record in Self.sweep { lines += record.inspection.mapping }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
    }

    @Test func sheetPassesTheExactRingHeights() throws {
        var lines: [String] = []
        var lowest: Double = Double.infinity
        var highest: Double = -Double.infinity
        for record in Self.sweep where record.failure == nil {
            lines += record.inspection.sheet
            lowest = min(lowest, record.inspection.sheetLow)
            highest = max(highest, record.inspection.sheetHigh)
        }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        print("PROBE scene-sheet-range \(lowest) \(highest)")
        // Counterexample 1 on hand-built levels: the trough's jet at −3,072 units (y −0.75), its sheet below the rest
        // plane down to −0.79; the maximum's start fold.
        let trough: Level = try Self.troughLevel()
        for tier in 0...3 {
            let snapshot: Snapshot = try SceneCompiler.compile(trough, setting: trough.startSetting, tier: tier)
            let inspection: Inspection = Self.inspect(trough, snapshot, label: "trough tier \(tier)")
            #expect(inspection.sheet.isEmpty, "\(inspection.sheet.prefix(3))")
            #expect(snapshot.heights.first == -3_072)
            #expect(abs(inspection.sheetLow - (Self.y(-3_072) - Self.sheetThickness)) <= Self.tolerance,
                    "the trough's lowest vertex \(inspection.sheetLow)")
            #expect(inspection.sheetLow < 0, "the sheet goes below the rest plane")
        }
        let maximum: Level = try Self.maximumLevel()
        let snapshot: Snapshot = try SceneCompiler.compile(maximum, setting: maximum.startSetting, tier: 0)
        #expect(Self.inspect(maximum, snapshot, label: "maximum").sheet.isEmpty)
    }

    @Test func sleevesAndSlabsSitOnTheirRings() throws {
        var lines: [String] = []
        for record in Self.sweep { lines += record.inspection.sleeves }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        // Equal neighbouring lids give one slab and two records; overlapping lids of two ceilings two slabs.
        let level: Level = try Self.lidsLevel()
        #expect(Self.distinctLids(level).count == 3)
        for tier in 0...3 {
            let snapshot: Snapshot = try SceneCompiler.compile(level, setting: level.startSetting, tier: tier)
            let reference: RowCounts? = Self.counts(tier)
            #expect(Self.positions(snapshot, .lids, 0).count == 3 * (reference?.band ?? -1), "tier \(tier): 3 slabs")
            #expect(snapshot.lids.count == 4, "tier \(tier): 4 lid records")
            if snapshot.lids.count == 4 {
                let a: FountainLidRecord = snapshot.lids[2]
                let b: FountainLidRecord = snapshot.lids[3]
                #expect(a.first == b.first && a.last == b.last && a.ceiling == b.ceiling && a.lid == 2 && b.lid == 3)
            }
            let inspection: Inspection = Self.inspect(level, snapshot, label: "lids tier \(tier)")
            #expect(inspection.sleeves.isEmpty, "\(inspection.sleeves.prefix(3))")
            #expect(inspection.counts[1] == 3)
        }
    }

    @Test func emittersShowKindModeAndLevel() throws {
        #expect(abs(SceneCompiler.plinthHeight(.fixed) - 0.10) <= 1e-12)
        #expect(abs(SceneCompiler.plinthHeight(.amplitude) - 0.16) <= 1e-12)
        #expect(abs(SceneCompiler.plinthHeight(.full) - 0.28) <= 1e-12)
        var lines: [String] = []
        var beads: Int = 0
        for record in Self.sweep where record.failure == nil {
            lines += record.inspection.emitters
            beads += record.inspection.counts[3]
        }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        #expect(beads > 0, "the curriculum shows level beads")
        // Every kind: the plinth wall's top at b, the lock's or the column's top, mode beads by count.
        let kinds: Level = try Self.kindsLevel()
        let snapshot: Snapshot = try SceneCompiler.compile(kinds, setting: kinds.startSetting, tier: 0)
        let inspection: Inspection = Self.inspect(kinds, snapshot, label: "kinds")
        #expect(inspection.emitters.isEmpty, "\(inspection.emitters.prefix(3))")
        #expect(inspection.counts[2] == 2 + 1 + 3 && inspection.counts[3] == 1)
        let wanted: [Double] = [0.10, 0.16, 0.28]
        for slot in 0..<3 {
            var plinthTop: Double = -1
            for p in Self.positions(snapshot, .emitter, slot)
            where abs(Self.across(p, from: Self.slotCentre(slot)) - Self.plinthRadius) <= Self.tolerance {
                plinthTop = max(plinthTop, p.y)
            }
            #expect(abs(plinthTop - wanted[slot]) <= Self.tolerance, "slot \(slot): plinth top \(plinthTop)")
        }
        // The smallest level's one amplitude slot (L 1, column top 0.16 + 0.14 + 0.08 = 0.38): no bead at level 0,
        // a sphere up to 0.58 at +1, a disc up to 0.535 at −1.
        let smallest: Level = try Self.smallestLevel()
        let reference: RowCounts? = Self.counts(0)
        let cases: [(Int, Double, Int)] = [(0, 0.38, 0), (1, 0.58, reference?.sphere ?? -1),
                                           (-1, 0.535, reference?.column ?? -1)]
        for (level, top, extra) in cases {
            let board: FountainSetting = Self.setting([[1, level]])
            let compiled: Snapshot = try SceneCompiler.compile(smallest, setting: board, tier: 0)
            let positions: [Vec3] = Self.positions(compiled, .emitter, 0)
            let stand: Int = 2 * (reference?.column ?? -1) + (reference?.sphere ?? -1)
            #expect(positions.count == stand + extra, "level \(level): \(positions.count) vertices")
            #expect(abs(Self.heightRange(positions).high - top) <= Self.tolerance, "level \(level): top")
        }
    }

    @Test func pumpShowsItsUse() throws {
        var lines: [String] = []
        var tiles: Int = 0
        for record in Self.sweep where record.failure == nil {
            lines += record.inspection.pump
            tiles += record.inspection.counts[4]
        }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        #expect(tiles > 0)
        // The maximum: 12 tiles, 5 used at the start (|2| + |−2| + |1| + 0).
        let maximum: Level = try Self.maximumLevel()
        for tier in 0...3 {
            let snapshot: Snapshot = try SceneCompiler.compile(maximum, setting: maximum.startSetting, tier: tier)
            #expect(snapshot.pump == 12 && snapshot.pumpUsed == 5)
            let reference: RowCounts? = Self.counts(tier)
            let wanted: Int = 5 * (reference?.tallTile ?? -1) + 7 * (reference?.lowTile ?? -1)
            let positions: [Vec3] = Self.positions(snapshot, .pump, 0)
            #expect(positions.count == wanted, "tier \(tier): \(positions.count) pump vertices")
            #expect(abs(Self.heightRange(positions).high - Self.usedTile) <= Self.tolerance)
        }
        // A pump in no use: every tile low (the smallest level at level 0).
        let smallest: Level = try Self.smallestLevel()
        let idle: Snapshot = try SceneCompiler.compile(smallest, setting: smallest.startSetting, tier: 0)
        #expect(idle.pumpUsed == 0)
        #expect(abs(Self.heightRange(Self.positions(idle, .pump, 0)).high - Self.unusedTile) <= Self.tolerance)
    }

    @Test func recordsEqualTheJudge() throws {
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
        let curriculum: FountainCurriculum = try Self.catalog()
        var steps: Int = 0
        var pumpChanges: Int = 0
        for entry in curriculum.entries {
            let level: Level = entry.level
            let puzzle: Puzzle = Puzzle(level: level)
            var setting: FountainSetting = level.startSetting
            var previous: Snapshot = try SceneCompiler.compile(level, setting: setting, tier: 3)
            for move in entry.steps {
                guard let next = puzzle.apply(move, to: setting) else {
                    Issue.record("\(level.id) step \(move) refused")
                    break
                }
                setting = next
                let current: Snapshot = try SceneCompiler.compile(level, setting: setting, tier: 3)
                steps += 1
                #expect(Self.partKeys(previous) == Self.partKeys(current))
                for index in 0..<min(previous.parts.count, current.parts.count) {
                    let before: FountainScenePart = previous.parts[index]
                    let after: FountainScenePart = current.parts[index]
                    let name: String = "\(level.id) step \(steps): \(before.kind.rawValue) \(before.index)"
                    switch before.kind {
                    case .basin, .crowns, .lids:
                        #expect(before.mesh == after.mesh, "\(name) keeps its mesh")
                    case .emitter:
                        let moved: Bool = before.index == move.slot
                        #expect((before.mesh != after.mesh) == moved, "\(name) changes only when stepped")
                    case .pump:
                        let changed: Bool = previous.pumpUsed != current.pumpUsed
                        if changed { pumpChanges += 1 }
                        #expect((before.mesh != after.mesh) == changed, "\(name) changes only with the pump use")
                    case .fountain:
                        break
                    }
                }
                previous = current
            }
            #expect(setting == entry.target, "\(level.id): the witness reaches its target")
        }
        #expect(steps > 0)
        print("PROBE scene-one-step \(steps) pump-changes \(pumpChanges)")
    }

    // MARK: T-R03G0704-007 — bounded geometry on every tier (US2)

    @Test func everySceneFitsItsTier() throws {
        #expect(FountainSceneDetail.table.count == 4)
        for (index, row) in Self.detailRows.enumerated() where index < FountainSceneDetail.table.count {
            let detail: FountainSceneDetail = FountainSceneDetail.table[index]
            let actual: [Int] = [detail.tier, detail.revolutionSegments, detail.sphereSegments, detail.bevelSegments]
            #expect(actual == row, "detail row \(index) (research D7)")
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
                    "\(tier3.label): same sleeves, slabs, beads and tiles")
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
        #expect(stepped.heights == full.heights, "the ring heights are kept")
        #expect(stepped.crowns == full.crowns && stepped.lids == full.lids, "the crown and lid records are kept")
        #expect(stepped.pump == full.pump && stepped.pumpUsed == full.pumpUsed, "the pump record is kept")
        #expect(stepped.digest != full.digest, "the detail tier is part of the digest")
        let inspection: Inspection = Self.inspect(entry.level, stepped, label: "stepped")
        #expect(inspection.all.isEmpty, "\(inspection.all.prefix(3))")
        #expect(inspection.counts == Self.expectedCounts(entry.level, setting: entry.target),
                "no sleeve, slab, bead or tile dropped")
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

    // MARK: T-R03G0704-009 — well-formed meshes (US3)

    @Test func everyPartIsClosed() {
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800)
        var open: [String] = []
        var parts: Int = 0
        for record in records {
            parts += record.keys.count
            for line in record.openParts { open.append("\(record.label) \(line)") }
        }
        #expect(open.isEmpty, "\(open.count) open meshes: \(open.prefix(5))")
        print("PROBE scene-closed-parts \(parts)")
    }

    @Test func edgeLevelsAreClosed() throws {
        var open: [String] = []
        var mismatches: [String] = []
        var maximumTier3: Int = 0
        let tier3: FamilyBudget = try FamilyBudget.round3(.waveMathematics, tier: 3)
        for (level, settings) in try Self.edgeCases() {
            #expect(settings.count >= 2, "\(level.id): a legal move exists")
            for (which, board) in settings.enumerated() {
                for tier in 0...3 {
                    let label: String = "\(level.id) setting \(which) tier \(tier)"
                    let snapshot: Snapshot = try SceneCompiler.compile(level, setting: board, tier: tier)
                    #expect(Self.partKeys(snapshot) == Self.expectedKeys(level), "\(label): parts")
                    let budget: FamilyBudget = try FamilyBudget.round3(.waveMathematics, tier: tier)
                    #expect(snapshot.vertexCount <= budget.maxVertices, "\(label): \(snapshot.vertexCount) vertices")
                    #expect(snapshot.drawCalls == snapshot.parts.count, "\(label): one draw call per part")
                    #expect(snapshot.detailTier == tier, "\(label): fits its own detail row")
                    open += Self.openParts(snapshot, label: label)
                    let inspection: Inspection = Self.inspect(level, snapshot, label: label)
                    mismatches += inspection.all
                    #expect(inspection.counts == Self.expectedCounts(level, setting: board),
                            "\(label): \(inspection.counts)")
                    if level.id == "bf-edge-maximum" && tier == 3 {
                        maximumTier3 = max(maximumTier3, snapshot.vertexCount)
                    }
                }
            }
        }
        #expect(open.isEmpty, "\(open.prefix(5))")
        #expect(mismatches.isEmpty, "\(mismatches.count): \(mismatches.prefix(5))")
        // The smallest level: 5 parts. The rules maximum: 9 parts within tier 3's 52,428 vertices.
        let smallest: Level = try Self.smallestLevel()
        #expect(Self.expectedKeys(smallest) == ["basin 0", "fountain 0", "crowns 0", "emitter 0", "pump 0"])
        let maximum: Level = try Self.maximumLevel()
        #expect(Self.expectedKeys(maximum).count == 9)
        #expect(maximum.crowns.count == 17 && maximum.lids.count == 8 && maximum.pump == 12)
        #expect(maximumTier3 > 0 && maximumTier3 <= tier3.maxVertices, "\(maximumTier3) vertices at tier 3")
        // An exact crown: a closed sleeve 0.02 high; ring 0: a column for the crown and a disc for the lid.
        let exact: Level = try Self.exactLevel()
        for tier in 0...3 {
            let snapshot: Snapshot = try SceneCompiler.compile(exact, setting: exact.startSetting, tier: tier)
            guard let reference = Self.counts(tier) else { continue }
            let crowns: [Vec3] = Self.positions(snapshot, .crowns, 0)
            // Ring 0: a column; ring 3 (exact): a sleeve; ring 12 (exactly 0 at the rim): a sleeve.
            #expect(crowns.count == reference.column + 2 * reference.band, "tier \(tier): column and two sleeves")
            if crowns.count == reference.column + 2 * reference.band {
                let column: [Vec3] = Array(crowns[0..<reference.column])
                let sleeve: [Vec3] = Array(crowns[reference.column..<(reference.column + reference.band)])
                var onAxis: Int = 0
                for p in column where Self.radial(p) <= Self.tolerance { onAxis += 1 }
                #expect(onAxis == 2, "tier \(tier): the ring-0 column has its two poles on the axis")
                let span: (low: Double, high: Double) = Self.heightRange(sleeve)
                #expect(abs(span.high - span.low - 0.02) <= Self.tolerance,
                        "tier \(tier): the exact crown is 0.02 high")
                #expect(abs(span.low - (Self.y(500) - 0.01)) <= Self.tolerance)
            }
            let lids: [Vec3] = Self.positions(snapshot, .lids, 0)
            #expect(lids.count == reference.column, "tier \(tier): the ring-0 lid is a disc")
            var onAxis: Int = 0
            for p in lids where Self.radial(p) <= Self.tolerance { onAxis += 1 }
            #expect(onAxis == 2, "tier \(tier): the disc is closed at the axis")
            #expect(snapshot.crowns.count == 3 && snapshot.crowns[1].low == 500 && snapshot.crowns[1].high == 500,
                    "the record keeps the exact window")
        }
        // Level 0: no level bead (the smallest level's start).
        let start: Snapshot = try SceneCompiler.compile(smallest, setting: smallest.startSetting, tier: 0)
        let reference: RowCounts? = Self.counts(0)
        let bare: Int = 2 * (reference?.column ?? -1) + (reference?.sphere ?? -1)
        #expect(Self.positions(start, .emitter, 0).count == bare, "level 0: plinth, column and one mode bead")
        print("PROBE scene-maximum-vertices tier3 \(maximumTier3)")
    }

    // MARK: T-R03G0704-011 — the same scene everywhere, separate from the truth (US4)

    @Test func digestsArePinned() throws {
        let curriculum: FountainCurriculum = try Self.catalog()
        var seen: Set<String> = []
        for index in Self.pinnedIndices {
            let entry: Entry = curriculum.entries[index]
            let id: String = entry.level.id
            #expect(id == String(format: "bf-%03d", index + 1))
            let snapshot: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
            let again: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
            let digest: String = snapshot.digest
            print("PROBE scene-digest \(id) \(digest)")
            #expect(digest.count == 64)
            #expect(snapshot == again, "\(id): compiling twice gives an equal snapshot")
            #expect(digest == again.digest)
            #expect(digest == Self.expectedDigest(entry.level, snapshot), "\(id): the digest of research D8")
            seen.insert(digest)
            let pinned: String = Self.pinnedDigests[id] ?? "RECORD"
            if pinned != "RECORD" {
                #expect(digest == pinned, "\(id): pinned scene digest")
            }
        }
        #expect(seen.count == Self.pinnedIndices.count, "distinct digests")
        // The digest scheme also holds on the edge levels (lids, a fixed slot, negative levels).
        for (level, settings) in try Self.edgeCases() {
            let snapshot: Snapshot = try SceneCompiler.compile(level, setting: settings[settings.count - 1], tier: 2)
            #expect(snapshot.digest == Self.expectedDigest(level, snapshot), "\(level.id): the digest of D8")
        }
    }

    @Test func replayGivesOneDigestPerStep() throws {
        let entry: Entry = try Self.catalog().entries[20]
        #expect(entry.level.id == "bf-021")
        let puzzle: Puzzle = Puzzle(level: entry.level)
        var passes: [[String]] = []
        for _ in 0..<2 {
            var setting: FountainSetting = puzzle.start
            var digests: [String] = []
            for move in entry.steps {
                guard let next = puzzle.apply(move, to: setting) else {
                    Issue.record("bf-021 step \(move) refused")
                    break
                }
                setting = next
                let snapshot: Snapshot = try SceneCompiler.compile(entry.level, setting: setting, tier: 0)
                digests.append(snapshot.digest)
            }
            #expect(setting == entry.target, "bf-021's witness reaches its target")
            passes.append(digests)
        }
        #expect(!entry.steps.isEmpty)
        #expect(passes[0].count == entry.steps.count, "one digest per step")
        #expect(passes[0] == passes[1], "the replay gives the same digest list twice")
        print("PROBE scene-replay-steps \(passes[0].count)")
    }

    @Test func compilingLeavesThePlayStateUnchanged() throws {
        let entry: Entry = try Self.catalog().entries[0]
        var play: BesselFountainPlay = BesselFountainPlay(level: entry.level)
        if let move = entry.steps.first {
            _ = play.apply(.step(slot: move.slot, dial: move.dial, direction: move.direction,
                                 control: BesselFountainAction.controlID(slot: move.slot, dial: move.dial), tick: 1))
        }
        let before: BesselFountainState = play.state
        let fingerprint: String = play.state.fingerprint
        let levelFingerprint: String = play.level.fingerprint
        #expect(play.state.movesSpent == (entry.steps.isEmpty ? 0 : 1), "the step was taken")
        for tier in 0...3 {
            _ = try SceneCompiler.compile(play.level, setting: play.state.setting, tier: tier)
        }
        var cache: FountainSceneCache = FountainSceneCache(level: play.level)
        _ = try cache.snapshot(setting: play.state.setting, tier: 0)
        _ = try cache.snapshot(setting: entry.target, tier: 0)
        _ = Self.compileRefusal(play.level, setting: play.state.setting, tier: 4)
        #expect(play.state == before, "the state is unchanged")
        #expect(play.state.fingerprint == fingerprint, "the state fingerprint is unchanged")
        #expect(play.level == entry.level, "the level is unchanged")
        #expect(play.level.fingerprint == levelFingerprint, "the level fingerprint is unchanged")
    }

    @Test func cacheEqualsCompileAndReuses() throws {
        let curriculum: FountainCurriculum = try Self.catalog()
        // bf-021, or the first later level whose witness has at least 3 steps.
        var chosen: Entry? = nil
        for entry in curriculum.entries where entry.index >= 20 && entry.steps.count >= 3 {
            chosen = entry
            break
        }
        guard let entry = chosen else {
            Issue.record("no curriculum level from bf-021 on has a witness of 3 or more steps")
            return
        }
        let level: Level = entry.level
        let puzzle: Puzzle = Puzzle(level: level)
        // The build keys of research D10: an emitter per (row, slot, term), a pump per (row, use).
        var emitterKeys: Set<String> = []
        var pumpKeys: Set<String> = []
        var snapshots: Int = 0
        func note(_ setting: FountainSetting, row: Int) {
            var used: Int = 0
            for (slot, term) in setting.slots.enumerated() {
                emitterKeys.insert("\(row) \(slot) \(term.mode) \(term.level)")
                used += abs(term.level)
            }
            pumpKeys.insert("\(row) \(used)")
            snapshots += 1
        }
        var cache: FountainSceneCache = FountainSceneCache(level: level)
        var setting: FountainSetting = level.startSetting
        let first: Snapshot = try cache.snapshot(setting: setting, tier: 0)
        note(setting, row: 0)
        let compiledFirst: Snapshot = try SceneCompiler.compile(level, setting: setting, tier: 0)
        #expect(first == compiledFirst, "the cache equals compile")
        #expect(cache.levelBuilds == 1, "one level build for row 0")
        #expect(cache.emitterBuilds == level.slots.count, "one emitter per slot")
        #expect(cache.pumpBuilds == 1 && cache.fountainBuilds == 1)
        let again: Snapshot = try cache.snapshot(setting: setting, tier: 0)
        note(setting, row: 0)
        #expect(again == first)
        #expect(cache.levelBuilds == 1 && cache.emitterBuilds == level.slots.count && cache.pumpBuilds == 1,
                "a repeat builds no level part, emitter or pump")
        #expect(cache.fountainBuilds == snapshots, "the fountain is built per snapshot")
        var previous: Snapshot = first
        for change in 0..<3 {
            let move: FountainMove = entry.steps[change]
            guard let next = puzzle.apply(move, to: setting) else {
                Issue.record("\(level.id) step \(change) refused")
                return
            }
            setting = next
            note(setting, row: 0)
            let cached: Snapshot = try cache.snapshot(setting: setting, tier: 0)
            let compiled: Snapshot = try SceneCompiler.compile(level, setting: setting, tier: 0)
            #expect(cached == compiled, "change \(change): the cache equals compile")
            #expect(cached.digest == compiled.digest)
            #expect(cache.levelBuilds == 1, "change \(change): the level parts are reused")
            #expect(cache.emitterBuilds == emitterKeys.count, "change \(change): only new (slot, term) emitters")
            #expect(cache.pumpBuilds == pumpKeys.count, "change \(change): only new pump uses")
            #expect(cache.fountainBuilds == snapshots, "change \(change): one fountain per snapshot")
            for index in 0..<min(previous.parts.count, cached.parts.count) {
                let before: FountainScenePart = previous.parts[index]
                let after: FountainScenePart = cached.parts[index]
                if before.kind == .basin || before.kind == .crowns || before.kind == .lids {
                    #expect(before.mesh == after.mesh, "change \(change): \(before.kind.rawValue) keeps its mesh")
                }
            }
            previous = cached
        }
        // Back to the start setting: every emitter and pump is cached already.
        let emitters: Int = cache.emitterBuilds
        let pumps: Int = cache.pumpBuilds
        let back: Snapshot = try cache.snapshot(setting: level.startSetting, tier: 0)
        note(level.startSetting, row: 0)
        #expect(back == first, "back at the start setting")
        #expect(cache.emitterBuilds == emitters && cache.pumpBuilds == pumps && cache.levelBuilds == 1,
                "settings seen before are reused")
        // Each further row builds its level parts once.
        for tier in 1...3 {
            note(entry.target, row: tier)
            let cached: Snapshot = try cache.snapshot(setting: entry.target, tier: tier)
            let compiled: Snapshot = try SceneCompiler.compile(level, setting: entry.target, tier: tier)
            #expect(cached == compiled, "tier \(tier): the cache equals compile")
            #expect(cache.levelBuilds == 1 + tier, "tier \(tier): one level build per row")
            #expect(cache.emitterBuilds == emitterKeys.count, "tier \(tier): emitters per row")
            #expect(cache.pumpBuilds == pumpKeys.count, "tier \(tier): pumps per row")
            #expect(cache.fountainBuilds == snapshots, "tier \(tier): one fountain per snapshot")
        }
        print("PROBE scene-cache \(level.id) levelBuilds \(cache.levelBuilds) emitterBuilds \(cache.emitterBuilds) "
              + "pumpBuilds \(cache.pumpBuilds) fountainBuilds \(cache.fountainBuilds)")
    }

    @Test func refusals() throws {
        let level: Level = try Self.kindsLevel()
        // Slots: 0 fixed (2, +1), 1 amplitude mode 1, 2 full [1, 3]; L 2, pump 3.
        let valid: [[Int]] = [[2, 1], [1, 0], [3, 0]]
        struct Case {
            let label: String
            let pairs: [[Int]]
            let tier: Int
            let expected: BesselFountainSceneError
        }
        let count: BesselFountainSceneError = .setting(reason: "count")
        let board: BesselFountainSceneError = .setting(reason: "board")
        let cases: [Case] = [
            Case(label: "tier -1", pairs: valid, tier: -1, expected: .tier(-1)),
            Case(label: "tier 4", pairs: valid, tier: 4, expected: .tier(4)),
            Case(label: "tier before count", pairs: [[2, 1]], tier: 4, expected: .tier(4)),
            Case(label: "too few slots", pairs: [[2, 1], [1, 0]], tier: 0, expected: count),
            Case(label: "too many slots", pairs: [[2, 1], [1, 0], [3, 0], [1, 0]], tier: 0, expected: count),
            Case(label: "count before board", pairs: [[2, 0], [9, 9]], tier: 0, expected: count),
            Case(label: "moved fixed level", pairs: [[2, 0], [1, 0], [3, 0]], tier: 0, expected: board),
            Case(label: "moved fixed mode", pairs: [[1, 1], [1, 0], [3, 0]], tier: 0, expected: board),
            Case(label: "amplitude off its mode", pairs: [[2, 1], [2, 0], [3, 0]], tier: 0, expected: board),
            Case(label: "full mode outside its list", pairs: [[2, 1], [1, 0], [2, 0]], tier: 0, expected: board),
            Case(label: "level beyond L", pairs: [[2, 1], [1, 3], [3, 0]], tier: 0, expected: board),
            Case(label: "pump overrun", pairs: [[2, 1], [1, 2], [3, -1]], tier: 0, expected: board),
            Case(label: "mode outside the table", pairs: [[2, 1], [1, 0], [9, 0]], tier: 0, expected: board),
        ]
        for check in cases {
            let candidate: FountainSetting = Self.setting(check.pairs)
            let refusal: SceneError? = Self.compileRefusal(level, setting: candidate, tier: check.tier)
            let cached: SceneError? = Self.cacheRefusal(level, setting: candidate, tier: check.tier)
            #expect(refusal == check.expected, "\(check.label): \(String(describing: refusal))")
            #expect(refusal?.reasonCode == Self.reasonCode, "\(check.label): reason code")
            #expect(cached == refusal, "\(check.label): the cache refuses the same way")
            #expect(cached?.reasonCode == Self.reasonCode, "\(check.label): cache reason code")
        }
        #expect(cases.count >= 8)
        let full: SceneError? = Self.compileRefusal(level, setting: Self.setting([[2, 1], [1, 2], [3, 0]]), tier: 0)
        #expect(full == nil, "a board using the whole pump compiles: \(String(describing: full))")
        let start: SceneError? = Self.compileRefusal(level, setting: level.startSetting, tier: 3)
        #expect(start == nil, "the start setting compiles: \(String(describing: start))")
        let mesh: SceneError = .mesh(part: "emitter 0", reason: "open")
        #expect(mesh.reasonCode == Self.reasonCode)
        let budget: SceneError = .budget(tier: 3, vertices: 60_000)
        #expect(budget.reasonCode == Self.reasonCode)
    }

    @Test func probeCompileTimeOfTheLargestLevel() throws {
        let curriculum: FountainCurriculum = try Self.catalog()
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
              + "vertices \(snapshot.vertexCount) rings \(entry.level.rings) slots \(entry.level.slots.count)")
        #expect(snapshot.parts.count == Self.expectedKeys(entry.level).count)
    }
}
