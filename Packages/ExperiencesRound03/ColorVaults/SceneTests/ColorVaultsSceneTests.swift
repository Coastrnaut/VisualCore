// ColorVaultsSceneTests — feature R03-G16-04 T-R03G1604-010, 012, 014 and 016 (agent C) (FR-R03G1604-001 … 012;
// SC-R03G1604-001 … 005, 007, 008; spec US1 … US4, edge cases and counterexamples 1 … 3; research D1 … D6, D10, D11;
// contracts/scene.md §3). The 100 curriculum levels are loaded once (`ColorVaultsCurriculum.load()`), and the 800
// scenes (100 levels × start and target settings × tiers 0 … 3) are compiled once per process, in parallel, with
// `ColorVaultsSceneCompiler.compile`, into the shared `sweep` of `VaultSweepRow`s: counts, closure results, position
// extremes, records, digests and the mismatch lines of one inspection per scene. No mesh is kept (research D12).
//
// Checked independently of the compiler, from the vertex positions alone (spec clarifications 1 and 2, research D1,
// D2), against a layout and counts written again here from the spec's formulas:
// - Rooms: chamber 0 at (0, 0) of radius 4.0; child j of c at 0.5 R toward φ = π/2 + 2π j ÷ c (x + off cos φ,
//   z − off sin φ), radius 0.38 R; floors 0.14 d … 0.14 d + 0.10.
// - vault 0: per chamber 36 vertices on its hexagon (polar from π/2, laid flat: (u, v) → (u, ·, −v)) at the floor's
//   bottom or top.
// - gate k: 12 tiles of 6 (2 a + 2) vertices; tile i spans the radii 1.04 r and 1.12 r around φ_i = π/2 − 2π i ÷ 12,
//   from the floor bottom up to 0.18 r (hue i on the gate's arc) or 0.06 r; then the pointer (a sphere when the gate
//   turns, a cube when pinned) whose box is centred on (x + 1.08 r cos φ_h, bottom + h_h + 0.07 r, z − 1.08 r sin φ_h)
//   with a half height of 0.06 r for the chamber's hue h.
// - lights 0: per lit inner chamber a tube of (Q + 3)(sides + 1) vertices whose two cap centres are P0 and P3.
// - targets 0: per targeted inner chamber a prism of the glyph's outline (circle 12 from π/2, triangle 3 from π/2,
//   square 4 from π/4, diamond 4 from π/2, radius 0.30 r; the dark star 8 points of radii 0.30 r and 0.12 r from π/2)
//   at top + 0.40 r ± 0.025 r, and `marks` spheres centred at x + (m − (marks − 1) ÷ 2) · 0.14 r,
//   top + 0.40 r + 0.085 r, z.
// - clashes 0: per clashing wall i a capsule within 0.03 of y = max(top_a, top_b) + 0.30 + 0.01 i whose poles are
//   the two room centres pushed out by 0.03.
// Records equal `readout`, `lit`, `hues` and `judge` (physical judgement for the clashes of a certified level).
//
// The five scene digests are pinned (tasks.md §RECORD rule, research D11; written 2026-12-25 from the two agreeing
// runs `host-scene` and `host-scene-a2`): `digestsArePinned` prints `PROBE scene-digest <id> <hex>` and requires each
// digest to equal its pin; `ColorVaultsPinSetTests` fails if a pin ever reads "RECORD" again.
// `probeCompileTimeOfTheLargestLevel` prints `PROBE scene-compile-ms cv-096 <ms>` (never asserted). `pinnedDigests`,
// `pinnedIndices` and `probeCompileTimeOfTheLargestLevel` never read `sweep`.
//
// Explicit types, plain loops, no time assertion, no closure literals in arrays, no random draw.
import ColorVaultsCore
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import ColorVaultsScene

// MARK: - Fixtures

/// The literal levels of the scene tests (tasks.md §Fixtures): three of R03-G16-01's fixed levels, copied with their
/// pinned fingerprints (`ColorVaultsLevelTests.swift:33`, `:34`, `:38`), and the rules maximum.
///
/// Every member is deterministic; cost O(chambers) per level plus the level's own checks.
enum VaultSceneFixtures {
    /// R03-G16-01's pinned fingerprint of `r03-g16-fx-small` (`ColorVaultsLevelTests.swift:33`).
    static let fxSmallFingerprint: String = "f3d2fc99498f2792d880a8101816aed37993ad6d4a0a9360633ea28b49e2fea4"
    /// R03-G16-01's pinned fingerprint of `r03-g16-cx-clash` (`ColorVaultsLevelTests.swift:34`).
    static let cxClashFingerprint: String = "c39e5c1d1ae2e8d7669f29741c695448b5f51476ad5f30aad75e3b387fde9707"
    /// R03-G16-01's pinned fingerprint of `r03-g16-dozen` (`ColorVaultsLevelTests.swift:38`).
    static let dozenFingerprint: String = "565a1d1a0e1f3523e387b648161f2ee89f1e47f744e72e10d5ec246ad43e8d6a"

    /// `r03-g16-fx-small`: 7 chambers, depth 3 (0 → 1 → 3 → 4, 5, 6), gates 1, 5, 6 pinned, a dark target on chamber
    /// 5. Literal copied from `ColorVaultsTestFixtures.swift` (`VaultFixtures.fxSmall()`).
    static func fxSmall() throws(ColorVaultsError) -> ColorVaultsLevel {
        try ColorVaultsLevel(id: "r03-g16-fx-small", parents: [-1, 0, 0, 1, 3, 3, 3], source: 9,
                             shifts: [0, 9, 5, 11, 8, 11, 1], filterStarts: [0, 2, 5, 5, 5, 1, 4],
                             filterWidths: [0, 4, 0, 0, 2, 2, 4], pinned: [1, 5, 6],
                             targets: [-1, -1, 0, 2, 10, 12, 3], budget: 10)
    }

    /// `r03-g16-cx-clash`: the certified-impossible fixture (judgement `impossible`, physically `unmatched:3::`).
    /// Literal copied from `ColorVaultsTestFixtures.swift` (`VaultFixtures.cxClash()`).
    static func cxClash() throws(ColorVaultsError) -> ColorVaultsLevel {
        try cxClashLevel(certifiedImpossible: true)
    }

    /// `r03-g16-cx-clash` without `certifiedImpossible`: the physical twin of ``cxClash()``.
    static func cxClashTwin() throws(ColorVaultsError) -> ColorVaultsLevel {
        try cxClashLevel(certifiedImpossible: false)
    }

    /// The literal of `r03-g16-cx-clash` with the given flag.
    static func cxClashLevel(certifiedImpossible: Bool) throws(ColorVaultsError) -> ColorVaultsLevel {
        try ColorVaultsLevel(id: "r03-g16-cx-clash", parents: [-1, 0, 0, 0, 3], source: 4, shifts: [0, 11, 6, 1, 7],
                             filterStarts: [0, 4, 7, 8, 3], filterWidths: [0, 3, 0, 2, 0], pinned: [1, 2, 4],
                             targets: [-1, -1, 10, 4, -1], budget: 6, certifiedImpossible: certifiedImpossible)
    }

    /// `r03-g16-dozen`: 12 chambers (1, 2, 3 in the vault; 4, 5, 6 in 1; 7, 8, 9 in 2; 10, 11 in 3), depth 2, gates 1
    /// and 7 turnable. Literal copied from `ColorVaultsTestFixtures.swift` (`VaultFixtures.dozen()`).
    static func dozen() throws(ColorVaultsError) -> ColorVaultsLevel {
        try ColorVaultsLevel(id: "r03-g16-dozen", parents: [-1, 0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3], source: 7,
                             shifts: [0, 7, 5, 4, 10, 7, 4, 7, 9, 11, 11, 5],
                             filterStarts: [0, 0, 2, 3, 11, 1, 6, 8, 2, 10, 9, 8],
                             filterWidths: [0, 0, 2, 0, 0, 4, 2, 0, 0, 4, 2, 4],
                             pinned: [2, 3, 4, 5, 6, 8, 9, 10, 11],
                             targets: [-1, 4, 0, -1, -1, -1, -1, 2, 9, 12, -1, -1], budget: 12)
    }

    /// The rules maximum (tasks.md §Fixtures): parents [−1, 0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3], source 2, every shift 0,
    /// every filter width 0, gates 2 … 11 pinned, target 2 (a circle with three marks) on every inner chamber: every
    /// chamber lit with hue 2, so all 21 walls clash; 15 parts.
    static func rulesMaximum() throws(ColorVaultsError) -> ColorVaultsLevel {
        var targets: [Int] = [-1]
        var pinned: [Int] = []
        for chamber in 1..<12 {
            targets.append(2)
            if chamber >= 2 { pinned.append(chamber) }
        }
        return try ColorVaultsLevel(id: "r03-g16-rules-max", parents: [-1, 0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3],
                                    source: 2, shifts: Array(repeating: 0, count: 12),
                                    filterStarts: Array(repeating: 0, count: 12),
                                    filterWidths: Array(repeating: 0, count: 12), pinned: pinned, targets: targets,
                                    budget: 12)
    }
}

// MARK: - Sweep rows

/// The mismatch lines of one inspection of a snapshot, by check (empty when the scene is as the spec says).
struct VaultSceneInspection: Sendable {
    /// Part keys, per-part vertex and triangle counts against the builders' formulas, roles and totals.
    var keys: [String] = []
    /// The vault's floors.
    var vault: [String] = []
    /// The gate wheels and pointers.
    var gates: [String] = []
    /// The light tubes.
    var lights: [String] = []
    /// The target beacons.
    var targets: [String] = []
    /// The clash bars.
    var clashes: [String] = []
    /// The records, the judgement, the echoed inputs and the records digest.
    var records: [String] = []
    /// The bounding sphere and the camera.
    var bounds: [String] = []

    /// Every mismatch line.
    var all: [String] { keys + vault + gates + lights + targets + clashes + records + bounds }
}

/// What one compiled scene of the sweep showed, without its meshes (research D12): one row per (level, setting,
/// tier). Shared by the scene suite and, from phase 2, the probe.
struct VaultSweepRow: Sendable {
    /// The level id ("cv-001" … "cv-100").
    let id: String
    /// "start" or "target".
    let label: String
    /// The catalog index of the level, 0 … 99.
    let entryIndex: Int
    /// The requested tier, 0 … 3.
    let tier: Int
    /// The detail row used (`detailTier`), or −1 when the compile failed.
    let detailRow: Int
    /// The compile error, or nil.
    let failure: String?
    /// The part kinds in order.
    let kinds: [VaultPartKind]
    /// The part indices in order (the chamber for gates, else 0).
    let indices: [Int]
    /// The vertices of every part, in order.
    let vertices: [Int]
    /// The triangles of every part, in order.
    let triangles: [Int]
    /// Per part: nil when the mesh validates closed with no problem (or an equal mesh key of the same level was
    /// already validated in the sweep), else the first problem.
    let closure: [String?]
    /// The componentwise least position over every part (x, y, z).
    let lowest: Vec3
    /// The componentwise greatest position over every part (x, y, z).
    let highest: Vec3
    /// The records text of every part, in order.
    let records: [String]
    /// The judgement text.
    let judgement: String
    /// The snapshot's vertex and draw-call counts.
    let vertexCount: Int
    let drawCalls: Int
    /// The snapshot's records digest (research D3).
    let recordsDigest: String
    /// The snapshot's scene digest (research D3) at tier 3; empty at tiers 0 … 2. `digest` is computed on read and
    /// hashes every mesh (debug SHA-256: about two thirds of the sweep's time when read on every tier); the five
    /// pinned tier-0 digests are compiled and read by `digestsArePinned`. No test or probe line reads it.
    let digest: String
    /// The inspection of the snapshot.
    let inspection: VaultSceneInspection
}

// MARK: - The scene suite

/// The scene compiler tests of Color Vaults (R03-G16-04): counts, layout, parts, records, tier budgets, closure, edge
/// levels, pinned digests, the cache and the refusals.
@Suite("ColorVaultsScene") struct ColorVaultsSceneTests {
    typealias Compiler = ColorVaultsSceneCompiler
    typealias Level = ColorVaultsLevel
    typealias Snapshot = VaultSceneSnapshot
    typealias SceneError = ColorVaultsSceneError
    typealias Entry = VaultCurriculumEntry
    typealias Field = ColorVaultsField
    typealias Puzzle = ColorVaultsPuzzle
    typealias Fixtures = VaultSceneFixtures

    /// The scene reason code of every refusal.
    static let reasonCode: String = "r3-g16.scene"
    /// The pinned scene digests of cv-001, cv-021, cv-041, cv-061 and cv-081 at their target settings, tier 0: the
    /// values printed by two agreeing host runs (tasks.md §RECORD rule), equal on iOS 27.2 and 26.5.
    static let pinnedDigests: [String: String] = [
        "cv-001": "bbbc9c02d18b679b6dd72f7de6f6a2c9bca2dc7f544f9d7c736ae5b590e3e2a4",
        "cv-021": "af5b9e60e4ca0239a755ea2ee18ddeb019cf018bf62cc21e7c81788cc2940c8f",
        "cv-041": "5b2234356db10e4e25045a8b40f179049d3c31761a6dbf1a585c48b2aa66f436",
        "cv-061": "9ef3f5d43af247664ae146ff8814dc2ef5f2b3c9185a956a039a07ab77278c43",
        "cv-081": "7eb2e3bf234bfe9e7eed8cdfb819a35dfbe55122c9becd25db8e2f973db80d27",
    ]
    /// The catalog indices of the pinned levels.
    static let pinnedIndices: [Int] = [0, 20, 40, 60, 80]
    /// The comparison tolerance of positions, 1e-9 world units (SC-R03G1604-004).
    static let tolerance: Double = 1e-9
    /// Half the model's printing unit (micrometres): the tolerance of the printed y bounds (spec §Model predictions).
    static let printed: Double = 5e-7
    /// The detail rows of research D4: tier, arc steps, sphere, capsule, bevel segments, tube sides, path samples.
    static let detailRows: [[Int]] = [[0, 4, 6, 4, 3, 10, 16], [1, 3, 5, 3, 2, 8, 12], [2, 2, 4, 3, 2, 6, 8],
                                      [3, 1, 3, 2, 1, 4, 6]]
    /// The "Chromatic logic" budgets (instances, draw calls, vertices) of tiers 0 … 3.
    static let budgets: [[Int]] = [[2_048, 64, 196_608], [1_228, 64, 117_964], [716, 64, 68_812], [409, 64, 39_321]]
    /// Glyph outlines by shape (circle, triangle, square, diamond): points and start angle (research D2).
    static let glyphPoints: [Int] = [12, 3, 4, 4]
    static let glyphStarts: [Double] = [Double.pi / 2, Double.pi / 2, Double.pi / 4, Double.pi / 2]

    // MARK: Shared catalog and sweep

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<ColorVaultsCurriculum, VaultCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<ColorVaultsCurriculum, VaultCurriculumError> {
        do throws(VaultCurriculumError) {
            return .success(try ColorVaultsCurriculum.load())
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

    /// The 800 scenes, compiled once per process: catalog order, start then target, tiers 0 … 3 (row index
    /// entry · 8 + which · 4 + tier). Empty when the catalog does not load.
    static let sweep: [VaultSweepRow] = buildSweep()

    /// Compiles the 800 scenes into rows, one job per level spread over the cores.
    static func buildSweep() -> [VaultSweepRow] {
        guard let curriculum = try? loaded.get() else { return [] }
        let all: [Entry] = curriculum.entries
        let box: RowBox = RowBox(count: all.count * 8)
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            let entry: Entry = all[index]
            let settings: [VaultSetting] = [entry.level.startSetting, entry.target]
            let labels: [String] = ["start", "target"]
            var checked: Set<String> = []
            for which in 0..<2 {
                for tier in 0...3 {
                    box.set(index * 8 + which * 4 + tier,
                            row(entry.level, setting: settings[which], label: labels[which], entryIndex: index,
                                tier: tier, checked: &checked))
                }
            }
        }
        return box.all()
    }

    /// The sweep's rows, written by index from the worker threads under a lock.
    final class RowBox: @unchecked Sendable {
        private let lock: NSLock = NSLock()
        private var slots: [VaultSweepRow?]
        init(count: Int) { slots = [VaultSweepRow?](repeating: nil, count: count) }
        func set(_ index: Int, _ row: VaultSweepRow) {
            lock.lock()
            slots[index] = row
            lock.unlock()
        }
        func all() -> [VaultSweepRow] {
            lock.lock()
            defer { lock.unlock() }
            var result: [VaultSweepRow] = []
            for slot in slots { if let row = slot { result.append(row) } }
            return result
        }
    }

    /// The sweep row of one compile (also used for the fixtures, with entry index −1).
    static func row(_ level: Level, setting: VaultSetting, label: String, entryIndex: Int,
                    tier: Int) -> VaultSweepRow {
        var checked: Set<String> = []
        return row(level, setting: setting, label: label, entryIndex: entryIndex, tier: tier, checked: &checked)
    }

    /// The sweep row of one compile; closure is validated once per mesh key in `checked` (vault and targets by row,
    /// a gate by row and its chamber's hue, lights and clashes by row and setting), the counts on every part.
    static func row(_ level: Level, setting: VaultSetting, label: String, entryIndex: Int, tier: Int,
                    checked: inout Set<String>) -> VaultSweepRow {
        let snapshot: Snapshot
        do throws(SceneError) {
            snapshot = try Compiler.compile(level, setting: setting, tier: tier)
        } catch {
            return VaultSweepRow(id: level.id, label: label, entryIndex: entryIndex, tier: tier, detailRow: -1,
                                 failure: "\(error)", kinds: [], indices: [], vertices: [], triangles: [],
                                 closure: [], lowest: Vec3(0, 0, 0), highest: Vec3(0, 0, 0), records: [],
                                 judgement: "", vertexCount: 0, drawCalls: 0, recordsDigest: "", digest: "",
                                 inspection: VaultSceneInspection())
        }
        var kinds: [VaultPartKind] = []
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
            case .vault, .targets:
                break
            case .gate:
                if part.index < snapshot.chambers.count { key += " hue \(snapshot.chambers[part.index].hue)" }
            case .lights, .clashes:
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
        return VaultSweepRow(id: level.id, label: label, entryIndex: entryIndex, tier: tier,
                             detailRow: snapshot.detailTier, failure: nil, kinds: kinds, indices: indices,
                             vertices: vertices, triangles: triangles, closure: closure, lowest: lo, highest: hi,
                             records: records, judgement: snapshot.judgement, vertexCount: snapshot.vertexCount,
                             drawCalls: snapshot.drawCalls, recordsDigest: snapshot.recordsDigest,
                             digest: tier == 3 ? snapshot.digest : "",
                             inspection: inspect(level, snapshot, tier: tier))
    }

    /// The sweep rows of one level and setting (tiers 0 … 3), or nil when the sweep is short.
    static func rows(entry index: Int, which: Int) -> [VaultSweepRow]? {
        let first: Int = index * 8 + which * 4
        guard first + 3 < sweep.count else { return nil }
        return Array(sweep[first..<(first + 4)])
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

    static func near(_ a: Double, _ b: Double, _ tol: Double = ColorVaultsSceneTests.tolerance) -> Bool {
        abs(a - b) <= tol
    }

    static func near(_ a: Vec3, _ b: Vec3, _ tol: Double = ColorVaultsSceneTests.tolerance) -> Bool {
        abs(a.x - b.x) <= tol && abs(a.y - b.y) <= tol && abs(a.z - b.z) <= tol
    }

    /// Whether some point of `points` lies within the tolerance of `target`.
    static func present(_ points: ArraySlice<Vec3>, _ target: Vec3) -> Bool {
        for p in points where near(p, target) { return true }
        return false
    }

    /// The componentwise least and greatest positions of `points`.
    static func box(_ points: ArraySlice<Vec3>) -> (lo: Vec3, hi: Vec3) {
        var lo: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
        var hi: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
        for p in points {
            lo = Vec3(min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z))
            hi = Vec3(max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z))
        }
        return (lo, hi)
    }

    /// An angle reduced to (−π, π].
    static func reduced(_ angle: Double) -> Double {
        var a: Double = angle.truncatingRemainder(dividingBy: 2 * Double.pi)
        if a > Double.pi { a -= 2 * Double.pi }
        if a <= -Double.pi { a += 2 * Double.pi }
        return a
    }

    /// The tile angle of hue `hue`: π/2 − 2π hue ÷ 12 (hue 0 north, clockwise seen from above).
    static func tileAngle(_ hue: Int) -> Double {
        Double.pi / 2 - 2 * Double.pi * Double(hue) / 12
    }

    /// The expected role of a part kind.
    static func role(_ kind: VaultPartKind) -> VaultColorRole {
        switch kind {
        case .vault: return .vault
        case .gate: return .gate
        case .lights: return .light
        case .targets: return .target
        case .clashes: return .clash
        }
    }

    /// The part with `kind` and `index`, or nil.
    static func part(_ snapshot: Snapshot, _ kind: VaultPartKind, _ index: Int) -> VaultScenePart? {
        for part in snapshot.parts where part.kind == kind && part.index == index { return part }
        return nil
    }

    /// "<kind> <index>" for every part.
    static func partKeys(_ snapshot: Snapshot) -> [String] {
        var keys: [String] = []
        for part in snapshot.parts { keys.append("\(part.kind.rawValue) \(part.index)") }
        return keys
    }

    /// The compile refusal for these inputs, or nil when it succeeds.
    static func refusal(_ level: Level, _ setting: VaultSetting, tier: Int) -> SceneError? {
        do throws(SceneError) {
            _ = try Compiler.compile(level, setting: setting, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The cache refusal for these inputs, or nil when it succeeds.
    static func cacheRefusal(_ level: Level, _ setting: VaultSetting, tier: Int) -> SceneError? {
        var cache: VaultSceneCache = VaultSceneCache(level: level)
        do throws(SceneError) {
            _ = try cache.snapshot(setting: setting, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The compile refusal against an explicit budget, or nil when it succeeds.
    static func budgetRefusal(_ level: Level, _ setting: VaultSetting, budget: FamilyBudget) -> SceneError? {
        do throws(SceneError) {
            _ = try Compiler.compile(level, setting: setting, tier: 0, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The chambers of the subtree of `gate` (the gate itself included).
    static func subtree(_ level: Level, _ gate: Int) -> Set<Int> {
        var result: Set<Int> = [gate]
        for chamber in (gate + 1)..<max(level.chamberCount, gate + 1) where result.contains(level.parents[chamber]) {
            result.insert(chamber)
        }
        return result
    }

    /// The clashing walls of the physical judgement (research D3), in its order.
    static func clashingWalls(_ level: Level, _ setting: VaultSetting) -> [[Int]] {
        if case let .unmatched(_, _, clashes) = Field.physicalJudge(level, setting) { return clashes }
        return []
    }

    // MARK: Layout and counts written again from the spec

    /// A room of research D1, computed here.
    struct Room: Sendable {
        let x: Double
        let z: Double
        let r: Double
        let depth: Int
        let bottom: Double
        let top: Double
    }

    /// The rooms of research D1 in chamber order: children of each chamber in chamber order at
    /// φ = π/2 + 2π j ÷ c, offset 0.5 R, radius 0.38 R; floors 0.14 d … 0.14 d + 0.10.
    static func rooms(_ level: Level) -> [Room] {
        let n: Int = level.chamberCount
        var xs: [Double] = Array(repeating: 0, count: n)
        var zs: [Double] = Array(repeating: 0, count: n)
        var rs: [Double] = Array(repeating: 4.0, count: n)
        var depths: [Int] = Array(repeating: 0, count: n)
        for k in 0..<n {
            var kids: [Int] = []
            for chamber in 1..<n where level.parents[chamber] == k { kids.append(chamber) }
            let c: Int = kids.count
            for j in 0..<c {
                let child: Int = kids[j]
                let phi: Double = Double.pi / 2 + 2 * Double.pi * Double(j) / Double(c)
                let offset: Double = 0.5 * rs[k]
                xs[child] = xs[k] + offset * cos(phi)
                zs[child] = zs[k] - offset * sin(phi)
                rs[child] = 0.38 * rs[k]
                depths[child] = depths[k] + 1
            }
        }
        var result: [Room] = []
        for k in 0..<n {
            let bottom: Double = 0.14 * Double(depths[k])
            result.append(Room(x: xs[k], z: zs[k], r: rs[k], depth: depths[k], bottom: bottom, top: bottom + 0.10))
        }
        return result
    }

    /// A vertex and triangle count.
    struct Count: Sendable, Equatable {
        let v: Int
        let t: Int
        static func + (a: Count, b: Count) -> Count { Count(v: a.v + b.v, t: a.t + b.t) }
        static func * (k: Int, a: Count) -> Count { Count(v: k * a.v, t: k * a.t) }
    }

    /// The shared builders' counts (spec §Clarifications): sphere 4 s² + 1 / 8 s² − 4 s; capsule 4 s² + 2 s + 2 /
    /// 8 s²; bevelled cube 6 (2 b + 2)² − 4 (the box welds 4 vertices; lead correction 2026-12-25, measured at
    /// PhasePrismLookTests.swift:124) / 12 (2 b + 1)²; flat prism of p points 6 p / 4 p − 4; capped open tube through
    /// m points with n sides (m + 2)(n + 1) / 2 n m.
    static func sphere(_ s: Int) -> Count { Count(v: 4 * s * s + 1, t: 8 * s * s - 4 * s) }
    static func capsule(_ s: Int) -> Count { Count(v: 4 * s * s + 2 * s + 2, t: 8 * s * s) }
    static func cube(_ b: Int) -> Count {
        Count(v: 6 * (2 * b + 2) * (2 * b + 2) - 4, t: 12 * (2 * b + 1) * (2 * b + 1))
    }
    static func prism(_ p: Int) -> Count { Count(v: 6 * p, t: 4 * p - 4) }
    static func tube(points m: Int, sides n: Int) -> Count { Count(v: (m + 2) * (n + 1), t: 2 * n * m) }

    /// One expected part: its key and counts.
    struct PartCount: Sendable {
        let key: String
        let count: Count
    }

    /// The expected parts of a scene at detail row `row` (spec clarification 2, research D2): keys in order with the
    /// builders' counts.
    static func expectedParts(_ level: Level, _ setting: VaultSetting, row: Int) -> [PartCount] {
        let d: [Int] = detailRows[row]
        let n: Int = level.chamberCount
        let lit: [Bool] = Field.lit(level, setting)
        var parts: [PartCount] = [PartCount(key: "vault 0", count: n * prism(6))]
        let tile: Count = prism(2 * d[1] + 2)
        for k in 1..<n {
            let mark: Count = level.pinned.contains(k) ? cube(d[4]) : sphere(d[2])
            parts.append(PartCount(key: "gate \(k)", count: 12 * tile + mark))
        }
        var litInner: Int = 0
        for k in 1..<n where lit[k] { litInner += 1 }
        if litInner > 0 {
            parts.append(PartCount(key: "lights 0", count: litInner * tube(points: d[6] + 1, sides: d[5])))
        }
        var beacons: Count = Count(v: 0, t: 0)
        for k in 1..<n where level.targets[k] != ColorVaultsLevel.noTarget {
            let stored: Int = level.targets[k]
            if stored == ColorVaultsLevel.darkTarget {
                beacons = beacons + prism(8)
            } else {
                let glyph: HueGlyph = HueStep(wrapping: stored).glyph
                beacons = beacons + prism(glyphPoints[glyph.shape]) + glyph.marks * sphere(d[2])
            }
        }
        parts.append(PartCount(key: "targets 0", count: beacons))
        let walls: [[Int]] = clashingWalls(level, setting)
        if !walls.isEmpty {
            parts.append(PartCount(key: "clashes 0", count: walls.count * capsule(d[3])))
        }
        return parts
    }

    /// The record texts of research D3, written here from the field.
    static func expectedRecords(_ level: Level, _ setting: VaultSetting) -> [String: String] {
        let n: Int = level.chamberCount
        let hues: [HueStep] = Field.hues(level, setting)
        let lit: [Bool] = Field.lit(level, setting)
        let shown: VaultReadout = Field.readout(level, setting)
        var result: [String: String] = [:]
        var chambers: [String] = []
        for k in 0..<n {
            let parent: String = k == 0 ? "-" : String(level.parents[k])
            chambers.append("\(k):\(parent):\(shown.chambers[k].depth):\(hues[k].rawValue):\(lit[k] ? "l" : "d")")
        }
        result["vault 0"] = chambers.joined(separator: ";")
        for k in 1..<n {
            let onArc: Bool = hues[k].isOnArc(from: HueStep(wrapping: level.filterStarts[k]),
                                              width: level.filterWidths[k])
            let blocked: Bool = lit[level.parents[k]] && onArc
            let pinned: Bool = level.pinned.contains(k)
            result["gate \(k)"] = "\(setting.shifts[k]),\(level.filterStarts[k]),\(level.filterWidths[k]),"
                + "\(pinned ? 1 : 0),\(blocked ? 1 : 0)"
        }
        var lights: [String] = []
        for k in 1..<n where lit[k] { lights.append(String(k)) }
        if !lights.isEmpty { result["lights 0"] = lights.joined(separator: ",") }
        var targets: [String] = []
        for k in 1..<n where level.targets[k] != ColorVaultsLevel.noTarget {
            let holds: Bool = shown.chambers[k].targetHolds == true
            targets.append("\(k):\(level.targets[k]):\(holds ? 1 : 0)")
        }
        result["targets 0"] = targets.joined(separator: ";")
        var walls: [String] = []
        for wall in clashingWalls(level, setting) where wall.count == 2 { walls.append("\(wall[0])-\(wall[1])") }
        if !walls.isEmpty { result["clashes 0"] = walls.joined(separator: ",") }
        return result
    }

    /// The records digest of research D3 rebuilt here from a snapshot's parts and judgement.
    static func recordsDigest(of snapshot: Snapshot) -> String {
        var text: String = ""
        for part in snapshot.parts { text += "\(part.kind.rawValue) \(part.index) \(part.records)\n" }
        text += "judgement \(snapshot.judgement)\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The scene digest of research D3 rebuilt here from a snapshot.
    static func sceneDigest(of snapshot: Snapshot) -> String {
        var text: String = "cv-scene 1\n\(snapshot.tier) \(snapshot.detailTier)\n"
        for part in snapshot.parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest) \(part.records)\n"
        }
        text += "judgement \(snapshot.judgement)\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    // MARK: Inspection

    /// Inspects one snapshot against the layout, counts, shapes and records written here (see the file header).
    static func inspect(_ level: Level, _ snapshot: Snapshot, tier: Int) -> VaultSceneInspection {
        var found: VaultSceneInspection = VaultSceneInspection()
        let tag: String = "\(level.id) \(snapshot.setting.line) tier \(tier)"
        let row: Int = snapshot.detailTier
        guard row >= 0, row < detailRows.count, row >= tier else {
            found.keys.append("\(tag): detail row \(row)")
            return found
        }
        let expected: [PartCount] = expectedParts(level, snapshot.setting, row: row)
        var expectedKeys: [String] = []
        for item in expected { expectedKeys.append(item.key) }
        let keys: [String] = partKeys(snapshot)
        if keys != expectedKeys { found.keys.append("\(tag): parts \(keys), expected \(expectedKeys)") }
        let room: [Room] = rooms(level)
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
            let positions: [Vec3] = part.mesh.positions
            switch part.kind {
            case .vault:
                found.vault += inspectVault(level, room, positions, tag: tag)
            case .gate:
                found.gates += inspectGate(level, room, snapshot.setting, gate: part.index, row: row, positions,
                                           tag: tag)
            case .lights:
                found.lights += inspectLights(level, room, snapshot.setting, row: row, positions, tag: tag)
            case .targets:
                found.targets += inspectTargets(level, room, row: row, positions, tag: tag)
            case .clashes:
                found.clashes += inspectClashes(level, room, snapshot.setting, row: row, positions, tag: tag)
            }
        }
        if snapshot.vertexCount != total {
            found.keys.append("\(tag): vertexCount \(snapshot.vertexCount) vs \(total)")
        }
        if snapshot.drawCalls != snapshot.parts.count {
            found.keys.append("\(tag): drawCalls \(snapshot.drawCalls) vs \(snapshot.parts.count) parts")
        }
        found.records += recordMismatches(level, snapshot, tier: tier, tag: tag)
        found.bounds += boundsMismatches(snapshot, tag: tag)
        return found
    }

    /// The vault: 36 vertices per chamber on its hexagon, at its floor's bottom or top.
    static func inspectVault(_ level: Level, _ room: [Room], _ positions: [Vec3], tag: String) -> [String] {
        var lines: [String] = []
        let n: Int = level.chamberCount
        if positions.count != 36 * n { return ["\(tag): vault \(positions.count) vertices for \(n) chambers"] }
        for k in 0..<n {
            let r: Room = room[k]
            for v in (36 * k)..<(36 * k + 36) {
                let p: Vec3 = positions[v]
                var onOutline: Bool = false
                for j in 0..<6 {
                    let a: Double = Double.pi / 2 + 2 * Double.pi * Double(j) / 6
                    if near(p.x, r.x + r.r * cos(a)) && near(p.z, r.z - r.r * sin(a)) { onOutline = true }
                }
                let onFloor: Bool = near(p.y, r.bottom) || near(p.y, r.top)
                if !onOutline || !onFloor {
                    lines.append("\(tag): vault chamber \(k) vertex \(v) at \(p)")
                    break
                }
            }
        }
        return lines
    }

    /// Gate k: 12 tiles (radii, angle, floor bottom, filter or open height) and the pointer (shape, centre, size).
    static func inspectGate(_ level: Level, _ room: [Room], _ setting: VaultSetting, gate k: Int, row: Int,
                            _ positions: [Vec3], tag: String) -> [String] {
        guard k >= 1, k < level.chamberCount else { return ["\(tag): gate \(k) is not a gate"] }
        let d: [Int] = detailRows[row]
        let r: Room = room[k]
        let tileV: Int = 6 * (2 * d[1] + 2)
        let mark: Count = level.pinned.contains(k) ? cube(d[4]) : sphere(d[2])
        guard positions.count == 12 * tileV + mark.v else {
            return ["\(tag): gate \(k) \(positions.count) vertices, expected \(12 * tileV + mark.v)"]
        }
        let start: HueStep = HueStep(wrapping: level.filterStarts[k])
        let width: Int = level.filterWidths[k]
        var heights: [Double] = []
        for i in 0..<12 {
            heights.append(HueStep(wrapping: i).isOnArc(from: start, width: width) ? 0.18 * r.r : 0.06 * r.r)
        }
        var lines: [String] = []
        for i in 0..<12 {
            let slice: ArraySlice<Vec3> = positions[(i * tileV)..<((i + 1) * tileV)]
            let extent: (lo: Vec3, hi: Vec3) = box(slice)
            if !near(extent.lo.y, r.bottom) || !near(extent.hi.y, r.bottom + heights[i]) {
                lines.append("\(tag): gate \(k) tile \(i) spans y \(extent.lo.y) … \(extent.hi.y)")
            }
            var sumX: Double = 0
            var sumZ: Double = 0
            for p in slice {
                let dx: Double = p.x - r.x
                let dz: Double = p.z - r.z
                let radius: Double = (dx * dx + dz * dz).squareRoot()
                if !near(radius, 1.04 * r.r) && !near(radius, 1.12 * r.r) {
                    lines.append("\(tag): gate \(k) tile \(i) vertex at plan radius \(radius)")
                    break
                }
                sumX += dx
                sumZ += dz
            }
            let angle: Double = atan2(-sumZ, sumX)
            if abs(reduced(angle - tileAngle(i))) > tolerance {
                lines.append("\(tag): gate \(k) tile \(i) at angle \(angle), expected \(tileAngle(i))")
            }
        }
        let hue: Int = Field.hues(level, setting)[k].rawValue
        let phi: Double = tileAngle(hue)
        let centre: Vec3 = Vec3(r.x + 1.08 * r.r * cos(phi), r.bottom + heights[hue] + 0.07 * r.r,
                                r.z - 1.08 * r.r * sin(phi))
        let pointer: (lo: Vec3, hi: Vec3) = box(positions[(12 * tileV)...])
        let middle: Vec3 = Vec3((pointer.lo.x + pointer.hi.x) / 2, (pointer.lo.y + pointer.hi.y) / 2,
                                (pointer.lo.z + pointer.hi.z) / 2)
        if !near(middle, centre) { lines.append("\(tag): gate \(k) pointer at \(middle), expected \(centre)") }
        if !near((pointer.hi.y - pointer.lo.y) / 2, 0.06 * r.r) {
            lines.append("\(tag): gate \(k) pointer half height \((pointer.hi.y - pointer.lo.y) / 2)")
        }
        return lines
    }

    /// The control points of the light tube into chamber k (research D2): P0, P0 + (0, H, 0), P3 + (0, H, 0), P3.
    static func arch(_ level: Level, _ room: [Room], chamber k: Int) -> [Vec3] {
        let p: Room = room[level.parents[k]]
        let c: Room = room[k]
        let dx: Double = c.x - p.x
        let dz: Double = c.z - p.z
        let distance: Double = (dx * dx + dz * dz).squareRoot()
        let ux: Double = dx / distance
        let uz: Double = dz / distance
        let p0: Vec3 = Vec3(p.x + 0.04 * p.r * ux, p.top + 0.02, p.z + 0.04 * p.r * uz)
        let p3: Vec3 = Vec3(c.x, c.top + 0.02, c.z)
        let lift: Double = 0.25 + 0.5 * distance
        return [p0, Vec3(p0.x, p0.y + lift, p0.z), Vec3(p3.x, p3.y + lift, p3.z), p3]
    }

    /// The lights: one capped tube per lit inner chamber in chamber order whose cap centres are P0 and P3.
    static func inspectLights(_ level: Level, _ room: [Room], _ setting: VaultSetting, row: Int,
                              _ positions: [Vec3], tag: String) -> [String] {
        let d: [Int] = detailRows[row]
        let lit: [Bool] = Field.lit(level, setting)
        var litInner: [Int] = []
        for k in 1..<level.chamberCount where lit[k] { litInner.append(k) }
        let samples: Int = d[6]
        let sides: Int = d[5]
        let tubeV: Int = (samples + 3) * (sides + 1)
        guard positions.count == litInner.count * tubeV else {
            return ["\(tag): lights \(positions.count) vertices for \(litInner.count) tubes"]
        }
        var lines: [String] = []
        for (j, k) in litInner.enumerated() {
            let points: [Vec3] = arch(level, room, chamber: k)
            let first: Int = j * tubeV + (samples + 1) * (sides + 1)
            let last: Int = first + sides + 1
            if !near(positions[first], points[0]) || !near(positions[last], points[3]) {
                lines.append("\(tag): tube \(k) ends \(positions[first]) \(positions[last]), expected "
                             + "\(points[0]) \(points[3])")
            }
        }
        return lines
    }

    /// The targets: per targeted inner chamber the glyph or star prism and its marks.
    static func inspectTargets(_ level: Level, _ room: [Room], row: Int, _ positions: [Vec3],
                               tag: String) -> [String] {
        let d: [Int] = detailRows[row]
        let markV: Int = sphere(d[2]).v
        var lines: [String] = []
        var offset: Int = 0
        for k in 1..<level.chamberCount where level.targets[k] != ColorVaultsLevel.noTarget {
            let r: Room = room[k]
            let stored: Int = level.targets[k]
            var radii: [Double] = []
            var from: Double = Double.pi / 2
            var marks: Int = 0
            if stored == ColorVaultsLevel.darkTarget {
                for _ in 0..<4 {
                    radii.append(0.30 * r.r)
                    radii.append(0.12 * r.r)
                }
            } else {
                let glyph: HueGlyph = HueStep(wrapping: stored).glyph
                for _ in 0..<glyphPoints[glyph.shape] { radii.append(0.30 * r.r) }
                from = glyphStarts[glyph.shape]
                marks = glyph.marks
            }
            let prismV: Int = 6 * radii.count
            guard offset + prismV + marks * markV <= positions.count else {
                return lines + ["\(tag): targets too few vertices at chamber \(k)"]
            }
            let middle: Double = r.top + 0.40 * r.r
            for v in offset..<(offset + prismV) {
                let p: Vec3 = positions[v]
                var onOutline: Bool = false
                for j in 0..<radii.count {
                    let a: Double = from + 2 * Double.pi * Double(j) / Double(radii.count)
                    if near(p.x, r.x + radii[j] * cos(a)) && near(p.z, r.z - radii[j] * sin(a)) { onOutline = true }
                }
                let onFace: Bool = near(p.y, middle - 0.025 * r.r) || near(p.y, middle + 0.025 * r.r)
                if !onOutline || !onFace {
                    lines.append("\(tag): beacon \(k) target \(stored) vertex at \(p)")
                    break
                }
            }
            offset += prismV
            for m in 0..<marks {
                let slice: ArraySlice<Vec3> = positions[offset..<(offset + markV)]
                let extent: (lo: Vec3, hi: Vec3) = box(slice)
                let centre: Vec3 = Vec3((extent.lo.x + extent.hi.x) / 2, (extent.lo.y + extent.hi.y) / 2,
                                        (extent.lo.z + extent.hi.z) / 2)
                let x: Double = r.x + (Double(m) - Double(marks - 1) / 2) * 0.14 * r.r
                let y: Double = r.top + 0.40 * r.r + 0.025 * r.r + 0.01 * r.r + 0.05 * r.r
                if !near(centre, Vec3(x, y, r.z)) || !near((extent.hi.y - extent.lo.y) / 2, 0.05 * r.r) {
                    lines.append("\(tag): beacon \(k) mark \(m) at \(centre), expected \(Vec3(x, y, r.z))")
                }
                offset += markV
            }
        }
        if offset != positions.count { lines.append("\(tag): targets \(positions.count) vertices, used \(offset)") }
        return lines
    }

    /// The clashes: one capsule per clashing wall in the judgement's order, at its height, poles beyond the centres.
    static func inspectClashes(_ level: Level, _ room: [Room], _ setting: VaultSetting, row: Int,
                               _ positions: [Vec3], tag: String) -> [String] {
        let walls: [[Int]] = clashingWalls(level, setting)
        let barV: Int = capsule(detailRows[row][3]).v
        guard positions.count == walls.count * barV else {
            return ["\(tag): clashes \(positions.count) vertices for \(walls.count) bars"]
        }
        var lines: [String] = []
        for (i, wall) in walls.enumerated() where wall.count == 2 {
            let a: Room = room[wall[0]]
            let b: Room = room[wall[1]]
            let y: Double = max(a.top, b.top) + 0.30 + 0.01 * Double(i)
            let slice: ArraySlice<Vec3> = positions[(i * barV)..<((i + 1) * barV)]
            for p in slice where abs(p.y - y) > 0.03 + tolerance {
                lines.append("\(tag): bar \(i) vertex at y \(p.y), expected \(y) ± 0.03")
                break
            }
            let dx: Double = b.x - a.x
            let dz: Double = b.z - a.z
            let length: Double = (dx * dx + dz * dz).squareRoot()
            let poleA: Vec3 = Vec3(a.x - 0.03 * dx / length, y, a.z - 0.03 * dz / length)
            let poleB: Vec3 = Vec3(b.x + 0.03 * dx / length, y, b.z + 0.03 * dz / length)
            if !present(slice, poleA) || !present(slice, poleB) {
                lines.append("\(tag): bar \(i) \(wall[0])-\(wall[1]) has no pole at \(poleA) or \(poleB)")
            }
        }
        return lines
    }

    /// The records against the field, the echoed inputs and the records digest.
    static func recordMismatches(_ level: Level, _ snapshot: Snapshot, tier: Int, tag: String) -> [String] {
        var lines: [String] = []
        let setting: VaultSetting = snapshot.setting
        let n: Int = level.chamberCount
        let hues: [HueStep] = Field.hues(level, setting)
        let lit: [Bool] = Field.lit(level, setting)
        let shown: VaultReadout = Field.readout(level, setting)
        if snapshot.levelFingerprint != level.fingerprint || snapshot.tier != tier {
            lines.append("\(tag): inputs not echoed")
        }
        if snapshot.chambers.count != n {
            lines.append("\(tag): \(snapshot.chambers.count) chamber records")
        } else {
            for k in 0..<n {
                let record: VaultChamberRecord = snapshot.chambers[k]
                let parent: Int? = k == 0 ? nil : level.parents[k]
                if record.chamber != k || record.parent != parent || record.depth != shown.chambers[k].depth
                    || record.hue != hues[k].rawValue || record.lit != lit[k] {
                    lines.append("\(tag): chamber record \(k) \(record.text)")
                }
                let text: String = "\(k):\(parent.map { String($0) } ?? "-"):\(record.depth):\(record.hue):"
                    + (record.lit ? "l" : "d")
                if record.text != text { lines.append("\(tag): chamber text \(record.text), expected \(text)") }
            }
        }
        if snapshot.gates.count != n - 1 {
            lines.append("\(tag): \(snapshot.gates.count) gate records")
        } else {
            for k in 1..<n {
                let record: VaultGateRecord = snapshot.gates[k - 1]
                let onArc: Bool = hues[k].isOnArc(from: HueStep(wrapping: level.filterStarts[k]),
                                                  width: level.filterWidths[k])
                let blocked: Bool = lit[level.parents[k]] && onArc
                if record.gate != k || record.shift != setting.shifts[k]
                    || record.filterStart != level.filterStarts[k] || record.filterWidth != level.filterWidths[k]
                    || record.pinned != level.pinned.contains(k) || record.blocked != blocked {
                    lines.append("\(tag): gate record \(k) \(record.text)")
                }
                let text: String = "\(record.shift),\(record.filterStart),\(record.filterWidth),"
                    + "\(record.pinned ? 1 : 0),\(record.blocked ? 1 : 0)"
                if record.text != text { lines.append("\(tag): gate text \(record.text), expected \(text)") }
            }
        }
        var litInner: [Int] = []
        for k in 1..<n where lit[k] { litInner.append(k) }
        if snapshot.lights != litInner { lines.append("\(tag): lights \(snapshot.lights), expected \(litInner)") }
        var targeted: Int = 0
        for k in 1..<n where level.targets[k] != ColorVaultsLevel.noTarget { targeted += 1 }
        var targetIndex: Int = 0
        if snapshot.targets.count != targeted { lines.append("\(tag): \(snapshot.targets.count) target records") }
        for k in 1..<n where level.targets[k] != ColorVaultsLevel.noTarget && targetIndex < snapshot.targets.count {
            let record: VaultTargetRecord = snapshot.targets[targetIndex]
            targetIndex += 1
            let holds: Bool = shown.chambers[k].targetHolds == true
            if record.chamber != k || record.target != level.targets[k] || record.holds != holds {
                lines.append("\(tag): target record \(record.text)")
            }
            let text: String = "\(record.chamber):\(record.target):\(record.holds ? 1 : 0)"
            if record.text != text { lines.append("\(tag): target text \(record.text), expected \(text)") }
        }
        let walls: [[Int]] = clashingWalls(level, setting)
        if snapshot.clashes != walls { lines.append("\(tag): clashes \(snapshot.clashes), expected \(walls)") }
        let judgement: String = Field.judge(level, setting).canonicalText
        if snapshot.judgement != judgement {
            lines.append("\(tag): judgement \(snapshot.judgement), expected \(judgement)")
        }
        let records: [String: String] = expectedRecords(level, setting)
        for part in snapshot.parts {
            let key: String = "\(part.kind.rawValue) \(part.index)"
            if records[key] != part.records {
                lines.append("\(tag): \(key) records \(part.records), expected \(records[key] ?? "none")")
            }
        }
        if snapshot.recordsDigest != recordsDigest(of: snapshot) {
            lines.append("\(tag): recordsDigest differs from research D3's definition")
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

    /// Every mismatch line of `pick` over the sweep.
    static func sweepLines(_ pick: (VaultSceneInspection) -> [String]) -> [String] {
        var lines: [String] = []
        for row in sweep { lines += pick(row.inspection) }
        return lines
    }

    // MARK: T-R03G1604-010 — every vault becomes a scene (US1)

    @Test func everyCurriculumLevelCompiles() throws {
        let all: [Entry] = try Self.entries()
        #expect(all.count == 100)
        let rows: [VaultSweepRow] = Self.sweep
        #expect(rows.count == 800)
        var failures: [String] = []
        for row in rows where row.failure != nil || row.detailRow != row.tier {
            failures.append("\(row.id) \(row.label) tier \(row.tier): \(row.failure ?? "detail row \(row.detailRow)")")
        }
        #expect(failures.isEmpty, "\(failures.count) failures: \(failures.prefix(3))")
        let keys: [String] = Self.sweepLines { (found: VaultSceneInspection) -> [String] in found.keys }
        #expect(keys.isEmpty, "\(keys.count) part, count or role mismatches: \(keys.prefix(3))")
        var countLines: String = ""
        var sums: [Int] = [0, 0, 0, 0]
        var largest: [(Int, String)] = [(0, ""), (0, ""), (0, ""), (0, "")]
        var least: [(Int, String)] = [(Int.max, ""), (Int.max, ""), (Int.max, ""), (Int.max, "")]
        for index in 0..<all.count {
            for which in 0..<2 {
                guard let four = Self.rows(entry: index, which: which) else { continue }
                let first: VaultSweepRow = four[0]
                #expect(first.kinds.count >= 3 && first.kinds.count <= 15, "\(first.id) \(first.label) parts")
                var kinds: [String] = []
                for (position, kind) in first.kinds.enumerated() {
                    kinds.append(String(kind.rawValue.prefix(1)) + String(first.indices[position]))
                }
                var line: String = "\(first.id) \(first.label) " + kinds.joined(separator: ",")
                for tier in 0...3 {
                    let row: VaultSweepRow = four[tier]
                    var triangles: Int = 0
                    for t in row.triangles { triangles += t }
                    line += " \(row.vertexCount) \(triangles)"
                    sums[tier] += row.vertexCount
                    let label: String = "\(row.id) \(row.label)"
                    if row.vertexCount > largest[tier].0 { largest[tier] = (row.vertexCount, label) }
                    if row.vertexCount < least[tier].0 { least[tier] = (row.vertexCount, label) }
                }
                countLines += line + "\n"
            }
        }
        #expect(StableHash.sha256Hex(Array(countLines.utf8))
                == "8de3a57387640a931e72ddabd3c8e650e8bc7cbdc4c018203991225e89890dd7", "counts digest (research D3)")
        #expect(sums == [1_276_758, 938_586, 715_558, 456_606], "row sums \(sums)")
        let largestCounts: [Int] = [15_721, 11_421, 8_767, 5_513]
        let leastCounts: [Int] = [1_106, 874, 658, 458]
        for tier in 0...3 {
            #expect(largest[tier].0 == largestCounts[tier] && largest[tier].1 == "cv-096 start",
                    "largest at row \(tier): \(largest[tier])")
            #expect(least[tier].0 == leastCounts[tier] && least[tier].1 == "cv-019 start",
                    "least at row \(tier): \(least[tier])")
        }
        if let cv019 = Self.rows(entry: 18, which: 0) {
            #expect(cv019[0].id == "cv-019" && cv019[0].kinds.count == 3, "cv-019's start has 3 parts")
        }
    }

    @Test func layoutIsTheFixedNest() throws {
        #expect(Compiler.vaultRadius == 4.0 && Compiler.childShare == 0.38 && Compiler.childOffset == 0.5)
        #expect(Compiler.floorStep == 0.14 && Compiler.floorThickness == 0.10)
        var levels: [Level] = []
        for entry in try Self.entries() { levels.append(entry.level) }
        levels.append(try Fixtures.fxSmall())
        levels.append(try Fixtures.cxClash())
        levels.append(try Fixtures.dozen())
        levels.append(try Fixtures.rulesMaximum())
        let radii: [Double] = [4.0, 1.52, 0.5776, 0.219488]
        var byDepth: [Int] = [0, 0, 0, 0]
        var deepLevels: Int = 0
        var mismatches: [String] = []
        for (position, level) in levels.enumerated() {
            let expected: [Room] = Self.rooms(level)
            let actual: [VaultRoom] = Compiler.layout(level)
            guard actual.count == expected.count else {
                mismatches.append("\(level.id): \(actual.count) rooms")
                continue
            }
            var deepest: Int = 0
            for k in 0..<actual.count {
                let a: VaultRoom = actual[k]
                let e: Room = expected[k]
                let same: Bool = a.chamber == k && a.depth == e.depth && Self.near(a.x, e.x) && Self.near(a.z, e.z)
                    && Self.near(a.radius, e.r) && Self.near(a.bottom, e.bottom) && Self.near(a.top, e.top)
                if !same { mismatches.append("\(level.id) room \(k): \(a)") }
                if !(e.depth >= 0 && e.depth < 4 && Self.near(e.r, radii[e.depth])) {
                    mismatches.append("\(level.id) room \(k) radius \(e.r) at depth \(e.depth)")
                }
                if position < 100 && e.depth < 4 { byDepth[e.depth] += 1 }
                deepest = max(deepest, e.depth)
            }
            if position < 100 && deepest == 3 { deepLevels += 1 }
        }
        #expect(mismatches.isEmpty, "\(mismatches.count): \(mismatches.prefix(3))")
        #expect(byDepth == [100, 191, 172, 90], "rooms by depth \(byDepth)")
        #expect(deepLevels == 46, "levels reaching depth 3: \(deepLevels)")
        for chamber in 0..<4 {
            #expect(abs(Compiler.hueAngle(chamber * 3) - Self.tileAngle(chamber * 3)) <= Self.tolerance)
        }
        // The plan box (CHK015): every vertex within x ±3.464851, z ±4 (+1e-12), y ≥ 0 with the lowest y exactly 0.
        let bound: Double = 2 * cos(Double.pi / 6) + 1.52 * 1.14
        #expect(bound <= 3.464851)
        var extremes: [(id: String, lo: Vec3, hi: Vec3, lit: Bool)] = []
        for row in Self.sweep where row.failure == nil {
            extremes.append((row.id, row.lowest, row.highest, row.kinds.contains(.lights)))
        }
        for tier0 in [try Fixtures.fxSmall(), try Fixtures.cxClash(), try Fixtures.dozen(),
                      try Fixtures.rulesMaximum()] {
            let snapshot: Snapshot = try Compiler.compile(tier0, setting: tier0.startSetting, tier: 0)
            var lo: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
            var hi: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
            for part in snapshot.parts {
                let extent: (lo: Vec3, hi: Vec3) = Self.box(part.mesh.positions[...])
                lo = Vec3(min(lo.x, extent.lo.x), min(lo.y, extent.lo.y), min(lo.z, extent.lo.z))
                hi = Vec3(max(hi.x, extent.hi.x), max(hi.y, extent.hi.y), max(hi.z, extent.hi.z))
            }
            extremes.append((tier0.id, lo, hi, snapshot.parts.contains { $0.kind == .lights }))
        }
        var outside: [String] = []
        var widest: Double = 0
        var reaching: Set<String> = []
        for item in extremes {
            let x: Double = max(abs(item.lo.x), abs(item.hi.x))
            let z: Double = max(abs(item.lo.z), abs(item.hi.z))
            if x > 3.464851 || z > 4.0 + 1e-12 || item.lo.y != 0 {
                outside.append("\(item.id): x \(x) z \(z) lowest y \(item.lo.y)")
            }
            let top: Double = item.lit ? 1.218700 : 1.053200
            if item.hi.y > top + Self.printed { outside.append("\(item.id): highest y \(item.hi.y) above \(top)") }
            if item.id.hasPrefix("cv-") {
                widest = max(widest, x)
                if Self.near(x, bound) { reaching.insert(item.id) }
            }
        }
        #expect(outside.isEmpty, "\(outside.count) outside the box: \(outside.prefix(3))")
        #expect(Self.near(widest, bound), "largest |x| \(widest), expected \(bound)")
        #expect(reaching == ["cv-034", "cv-082", "cv-086", "cv-089", "cv-097"], "reached at \(reaching.sorted())")
    }

    @Test func vaultHasOneFloorPerChamber() throws {
        let all: [Entry] = try Self.entries()
        let lines: [String] = Self.sweepLines { (found: VaultSceneInspection) -> [String] in found.vault }
        #expect(lines.isEmpty, "\(lines.count) floor mismatches: \(lines.prefix(3))")
        var wrong: [String] = []
        for row in Self.sweep where row.failure == nil && row.entryIndex >= 0 && row.entryIndex < all.count {
            let n: Int = all[row.entryIndex].level.chamberCount
            if row.kinds.first != .vault || row.vertices.first != 36 * n || row.triangles.first != 20 * n {
                wrong.append("\(row.id) \(row.label) tier \(row.tier)")
            }
        }
        #expect(wrong.isEmpty, "vault counts 36 n / 20 n on every row: \(wrong.prefix(3))")
    }

    @Test func gatesShowTheirFilterAndPointer() throws {
        let all: [Entry] = try Self.entries()
        let lines: [String] = Self.sweepLines { (found: VaultSceneInspection) -> [String] in found.gates }
        #expect(lines.isEmpty, "\(lines.count) gate mismatches: \(lines.prefix(3))")
        // Row 0: 865 vertices per turning gate (sphere pointer), 1,100 per pinned gate (cube pointer).
        var wrong: [String] = []
        for row in Self.sweep where row.failure == nil && row.tier == 0 && row.entryIndex >= 0 {
            let level: Level = all[row.entryIndex].level
            for (position, kind) in row.kinds.enumerated() where kind == .gate {
                let expected: Int = level.pinned.contains(row.indices[position]) ? 1_100 : 865
                if row.vertices[position] != expected { wrong.append("\(row.id) gate \(row.indices[position])") }
            }
        }
        #expect(wrong.isEmpty, "\(wrong.prefix(3))")
        // Counterexample 1: the pointer marks the chamber's hue, not the gate's shift.
        let cases: [(id: String, gate: Int, hue: Int, shift: Int)] = [("cv-011", 1, 2, 9), ("cv-081", 2, 4, 9)]
        for check in cases {
            guard let entry = try Self.entry(check.id) else {
                Issue.record("\(check.id) missing")
                continue
            }
            #expect(entry.target.shifts[check.gate] == check.shift, "\(check.id) gate \(check.gate) shift")
            #expect(Field.hues(entry.level, entry.target)[check.gate].rawValue == check.hue)
            let snapshot: Snapshot = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
            guard let gate = Self.part(snapshot, .gate, check.gate) else {
                Issue.record("\(check.id): no gate \(check.gate)")
                continue
            }
            let r: Room = Self.rooms(entry.level)[check.gate]
            let pointer: (lo: Vec3, hi: Vec3) = Self.box(gate.mesh.positions[(12 * 60)...])
            let dx: Double = (pointer.lo.x + pointer.hi.x) / 2 - r.x
            let dz: Double = (pointer.lo.z + pointer.hi.z) / 2 - r.z
            let angle: Double = atan2(-dz, dx)
            #expect(abs(Self.reduced(angle - Self.tileAngle(check.hue))) <= Self.tolerance,
                    "\(check.id): pointer on tile \(check.hue)")
            #expect(abs(Self.reduced(angle - Self.tileAngle(check.shift))) > 0.1,
                    "\(check.id): pointer not on tile \(check.shift)")
        }
        // research D10: the ring's and the dial mark's refusals cannot fire (finite room centres, radius 0.06 r > 0).
        var smallest: Double = Double.infinity
        for entry in all {
            for room in Self.rooms(entry.level) {
                #expect(room.x.isFinite && room.z.isFinite && room.bottom.isFinite)
                smallest = min(smallest, room.r)
            }
        }
        #expect(0.06 * smallest > 0 && 1.04 * smallest < 1.12 * smallest)
    }

    @Test func lightsFollowTheField() throws {
        let all: [Entry] = try Self.entries()
        let lines: [String] = Self.sweepLines { (found: VaultSceneInspection) -> [String] in found.lights }
        #expect(lines.isEmpty, "\(lines.count) light mismatches: \(lines.prefix(3))")
        var dark: [String] = []
        for row in Self.sweep where row.failure == nil && row.tier == 0 && row.label == "start" {
            if !row.kinds.contains(.lights) { dark.append(row.id) }
        }
        #expect(dark.count == 9 && dark.contains("cv-008") && dark.contains("cv-019"), "all-dark starts \(dark)")
        // Counterexample 2: no tube into cv-081's chamber 3 at its target.
        if let entry = try Self.entry("cv-081") {
            let snapshot: Snapshot = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
            #expect(snapshot.lights == [1, 4, 6, 7], "cv-081 lights \(snapshot.lights)")
            #expect(!snapshot.lights.contains(3))
            #expect(Self.part(snapshot, .lights, 0)?.mesh.positions.count == 4 * 209)
        } else {
            Issue.record("cv-081 missing")
        }
        // research D10: the Bézier chain's 4 points are finite, and the tube's samples are distinct on every row.
        var refused: [String] = []
        for entry in all {
            let level: Level = entry.level
            let room: [Room] = Self.rooms(level)
            for k in 1..<level.chamberCount {
                let points: [Vec3] = Self.arch(level, room, chamber: k)
                do throws(MeshError) {
                    let chain: CubicBezierChain = try CubicBezierChain(points: points, closed: false)
                    for samples in [16, 12, 8, 6] {
                        var previous: Double = -1
                        for q in 0...samples {
                            let p: Vec3 = chain.position(segment: 0, t: Double(q) / Double(samples))
                            let dx: Double = p.x - points[0].x
                            let dz: Double = p.z - points[0].z
                            let along: Double = (dx * dx + dz * dz).squareRoot()
                            if along <= previous { refused.append("\(level.id) tube \(k) sample \(q) of \(samples)") }
                            previous = along
                        }
                    }
                } catch {
                    refused.append("\(level.id) tube \(k): \(error)")
                }
                #expect(0.06 * room[k].r > 0)
            }
        }
        #expect(refused.isEmpty, "\(refused.prefix(3))")
    }

    @Test func targetsShowTheirGlyphs() throws {
        let all: [Entry] = try Self.entries()
        let lines: [String] = Self.sweepLines { (found: VaultSceneInspection) -> [String] in found.targets }
        #expect(lines.isEmpty, "\(lines.count) beacon mismatches: \(lines.prefix(3))")
        var hueTargets: Int = 0
        var darkTargets: Int = 0
        var shapes: [Int] = [0, 0, 0, 0]
        for entry in all {
            for k in 1..<entry.level.chamberCount {
                let stored: Int = entry.level.targets[k]
                if stored == ColorVaultsLevel.darkTarget {
                    darkTargets += 1
                } else if stored != ColorVaultsLevel.noTarget {
                    hueTargets += 1
                    shapes[HueStep(wrapping: stored).glyph.shape] += 1
                }
            }
        }
        #expect(hueTargets == 264 && darkTargets == 24, "\(hueTargets) hue, \(darkTargets) dark targets")
        #expect(shapes == [66, 59, 61, 78], "glyph shapes \(shapes)")
        // The targets part depends on the level and the row only (clarify 2): equal at start and target.
        for index in 0..<all.count {
            guard let start = Self.rows(entry: index, which: 0), let target = Self.rows(entry: index, which: 1) else {
                continue
            }
            for tier in 0...3 {
                let a: Int? = start[tier].kinds.firstIndex(of: .targets)
                let b: Int? = target[tier].kinds.firstIndex(of: .targets)
                if let a, let b {
                    #expect(start[tier].vertices[a] == target[tier].vertices[b], "\(start[tier].id) targets")
                }
            }
        }
        if let entry = try Self.entry("cv-001") {
            let a: Snapshot = try Compiler.compile(entry.level, setting: entry.level.startSetting, tier: 0)
            let b: Snapshot = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
            #expect(Self.part(a, .targets, 0)?.mesh.digest == Self.part(b, .targets, 0)?.mesh.digest)
            #expect(Self.part(b, .targets, 0)?.mesh.positions.count == 169, "cv-001's target beacon")
        }
    }

    @Test func clashesFollowTheJudgement() throws {
        let all: [Entry] = try Self.entries()
        let lines: [String] = Self.sweepLines { (found: VaultSceneInspection) -> [String] in found.clashes }
        #expect(lines.isEmpty, "\(lines.count) bar mismatches: \(lines.prefix(3))")
        var startsWithBars: Int = 0
        var targetsWithBars: Int = 0
        for row in Self.sweep where row.failure == nil && row.tier == 0 && row.kinds.contains(.clashes) {
            if row.label == "start" { startsWithBars += 1 } else { targetsWithBars += 1 }
        }
        #expect(startsWithBars == 20 && targetsWithBars == 0, "\(startsWithBars) starts, \(targetsWithBars) targets")
        // Counterexample 3: cv-027's target has no bar although chambers 0/3 and 2/4 share hues.
        if let entry = try Self.entry("cv-027") {
            let hues: [HueStep] = Field.hues(entry.level, entry.target)
            let lit: [Bool] = Field.lit(entry.level, entry.target)
            #expect(hues[0] == hues[3] && hues[2] == hues[4] && lit[0] && lit[2] && lit[3] && lit[4])
            let snapshot: Snapshot = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
            #expect(snapshot.judgement == "solved")
            #expect(Self.part(snapshot, .clashes, 0) == nil && snapshot.clashes.isEmpty, "no clash bar")
        } else {
            Issue.record("cv-027 missing")
        }
        // research D10: every wall joins two distinct room centres (the capsule's refusal cannot fire).
        var touching: [String] = []
        for entry in all {
            let room: [Room] = Self.rooms(entry.level)
            for wall in Field.walls(entry.level) where wall.count == 2 {
                let dx: Double = room[wall[1]].x - room[wall[0]].x
                let dz: Double = room[wall[1]].z - room[wall[0]].z
                if (dx * dx + dz * dz).squareRoot() <= Self.tolerance { touching.append("\(entry.level.id) \(wall)") }
            }
        }
        #expect(touching.isEmpty, "\(touching.prefix(3))")
    }

    @Test func recordsEqualTheField() throws {
        let all: [Entry] = try Self.entries()
        let lines: [String] = Self.sweepLines { (found: VaultSceneInspection) -> [String] in found.records }
        #expect(lines.isEmpty, "\(lines.count) record mismatches: \(lines.prefix(3))")
        let bounds: [String] = Self.sweepLines { (found: VaultSceneInspection) -> [String] in found.bounds }
        #expect(bounds.isEmpty, "\(bounds.count) bounds mismatches: \(bounds.prefix(3))")
        var text: String = ""
        var blocked: [Int] = [0, 0]
        for index in 0..<all.count {
            for which in 0..<2 {
                guard let four = Self.rows(entry: index, which: which) else { continue }
                text += "\(four[0].id) \(four[0].label) \(four[0].recordsDigest)\n"
                for tier in 1...3 {
                    #expect(four[tier].records == four[0].records && four[tier].judgement == four[0].judgement,
                            "\(four[0].id) \(four[0].label): records equal on every tier")
                }
                for (position, kind) in four[0].kinds.enumerated() where kind == .gate {
                    if four[0].records[position].hasSuffix(",1") { blocked[which] += 1 }
                }
            }
        }
        #expect(StableHash.sha256Hex(Array(text.utf8))
                == "aae02070dc576c04d9c994a0e43ac13d00fd311cf7b0572fcfbde2c76603d161", "records digest (research D3)")
        #expect(blocked == [76, 50], "blocked gate readings at the starts and targets: \(blocked)")
        if let first = Self.rows(entry: 0, which: 0), let second = Self.rows(entry: 0, which: 1) {
            #expect(first[0].recordsDigest.hasPrefix("a611647d7118de3a"), "cv-001 start \(first[0].recordsDigest)")
            #expect(second[0].recordsDigest.hasPrefix("675045207d36bced"), "cv-001 target \(second[0].recordsDigest)")
            #expect(second[0].records == ["0:-:0:3:l;1:0:1:6:l", "3,11,3,0,0", "1", "1:6:1"], "\(second[0].records)")
            #expect(second[0].judgement == "solved")
        }
        if let still = Self.rows(entry: 80, which: 1) {
            let row: VaultSweepRow = still[0]
            #expect(row.id == "cv-081")
            #expect(row.records.first == "0:-:0:3:l;1:0:1:7:l;2:1:2:4:d;3:2:3:1:d;4:1:2:6:l;5:4:3:5:d;6:4:3:10:l;"
                    + "7:0:1:1:l;8:4:3:2:d")
            var blockedGates: [Int] = []
            for (position, kind) in row.kinds.enumerated() where kind == .gate {
                if row.records[position].hasSuffix(",1") { blockedGates.append(row.indices[position]) }
            }
            #expect(blockedGates == [2, 5, 8], "cv-081 blocked gates \(blockedGates)")
            if let lights = row.kinds.firstIndex(of: .lights) { #expect(row.records[lights] == "1,4,6,7") }
            if let targets = row.kinds.firstIndex(of: .targets) {
                #expect(row.records[targets] == "3:12:1;4:6:1;6:10:1;7:1:1")
            }
        }
    }

    @Test func oneTurnChangesOnlyItsSubtree() throws {
        let all: [Entry] = try Self.entries()
        // The field, over all 751 witness turns (no mesh): a turn changes exactly the hues of the turned gate's
        // subtree (1 … 8 gates), and a gate mesh depends on (row, gate, hue) only (research D6).
        var turns: Int = 0
        var wrong: [String] = []
        for entry in all {
            let level: Level = entry.level
            let puzzle: Puzzle = Puzzle(level: level)
            var setting: VaultSetting = level.startSetting
            for turn in entry.turns {
                guard let next = puzzle.apply(turn, to: setting) else {
                    wrong.append("\(level.id): turn \(turn) refused")
                    break
                }
                let before: [HueStep] = Field.hues(level, setting)
                let after: [HueStep] = Field.hues(level, next)
                var changed: Set<Int> = []
                for k in 1..<level.chamberCount where before[k] != after[k] { changed.insert(k) }
                let expected: Set<Int> = Self.subtree(level, turn.control)
                if changed != expected || expected.count > 8 { wrong.append("\(level.id) turn \(turn): \(changed)") }
                turns += 1
                setting = next
            }
            if setting != entry.target { wrong.append("\(level.id): the turns do not reach the target") }
        }
        #expect(wrong.isEmpty, "\(wrong.prefix(3))")
        #expect(turns == 751, "witness turns \(turns)")
        // The meshes, on the five still levels and the three fixtures at tier 3 (51 turns; test time, tasks.md
        // §Test time): vault and targets meshes equal, gates outside the subtree equal, gates inside it differ.
        // The other 700 turns are bounded by the field check above: they move only the hues of their subtrees, and
        // the gate keys of the cache count (1,732 per row) are exactly those hues.
        let cases: [WitnessCase] = try Self.witnessCases()
        let box: LineBox = LineBox()
        DispatchQueue.concurrentPerform(iterations: cases.count) { (index: Int) in
            let item: WitnessCase = cases[index]
            let level: Level = item.level
            guard var previous = Self.compiled(level, item.settings[0], tier: 3, into: box) else { return }
            for step in 0..<item.turns.count {
                guard let after = Self.compiled(level, item.settings[step + 1], tier: 3, into: box) else { return }
                let changed: Set<Int> = Self.subtree(level, item.turns[step].control)
                for part in after.parts {
                    let old: VaultScenePart? = Self.part(previous, part.kind, part.index)
                    switch part.kind {
                    case .vault, .targets:
                        // The meshes depend on the level and row only; their records follow the field.
                        if old?.mesh != part.mesh {
                            box.add("\(level.id) \(part.kind.rawValue) mesh changed on a turn")
                        }
                    case .gate:
                        let inside: Bool = changed.contains(part.index)
                        if inside && old?.mesh == part.mesh {
                            box.add("\(level.id) gate \(part.index) unchanged inside the turned subtree")
                        }
                        if !inside && old != part { box.add("\(level.id) gate \(part.index) changed outside") }
                    case .lights, .clashes:
                        break
                    }
                }
                previous = after
            }
        }
        let lines: [String] = box.all()
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(3))")
    }

    @Test func fixturesAreR03G1601s() throws {
        let fx: Level = try Fixtures.fxSmall()
        let cx: Level = try Fixtures.cxClash()
        let dozen: Level = try Fixtures.dozen()
        #expect(fx.fingerprint == Fixtures.fxSmallFingerprint)
        #expect(cx.fingerprint == Fixtures.cxClashFingerprint)
        #expect(dozen.fingerprint == Fixtures.dozenFingerprint)
        let levels: [Level] = [fx, cx, dozen]
        let counts: [[Int]] = [[8_441, 8_972, 6_263, 6_032, 4_749, 4_276, 3_085, 2_344],
                               [5_803, 6_292, 4_207, 4_096, 3_219, 2_972, 2_015, 1_544],
                               [14_983, 15_516, 10_899, 10_056, 8_527, 7_588, 5_355, 3_920]]
        let kinds: [String] = ["v0,g1,g2,g3,g4,g5,g6,l0,t0", "v0,g1,g2,g3,g4,l0,t0",
                               "v0,g1,g2,g3,g4,g5,g6,g7,g8,g9,g10,g11,l0,t0"]
        let judgements: [String] = ["unmatched:2,3,4,6:5:", "impossible", "unmatched:1,7::"]
        for (position, level) in levels.enumerated() {
            var actual: [Int] = []
            var parts: String = ""
            for tier in 0...3 {
                let row: VaultSweepRow = Self.row(level, setting: level.startSetting, label: "start", entryIndex: -1,
                                                  tier: tier)
                #expect(row.failure == nil, "\(level.id) tier \(tier): \(row.failure ?? "")")
                #expect(row.inspection.all.isEmpty, "\(level.id) tier \(tier): \(row.inspection.all.prefix(3))")
                var triangles: Int = 0
                for t in row.triangles { triangles += t }
                actual += [row.vertexCount, triangles]
                if tier == 0 {
                    var names: [String] = []
                    for (index, kind) in row.kinds.enumerated() {
                        names.append(String(kind.rawValue.prefix(1)) + String(row.indices[index]))
                    }
                    parts = names.joined(separator: ",")
                    #expect(row.judgement == judgements[position], "\(level.id): \(row.judgement)")
                }
            }
            #expect(actual == counts[position], "\(level.id) counts \(actual)")
            #expect(parts == kinds[position], "\(level.id) parts \(parts)")
        }
    }

    // MARK: T-R03G1604-012 — bounded geometry on every tier (US2)

    @Test func everySceneFitsItsTier() throws {
        #expect(VaultSceneDetail.table.count == 4)
        for (index, row) in Self.detailRows.enumerated() where index < VaultSceneDetail.table.count {
            let detail: VaultSceneDetail = VaultSceneDetail.table[index]
            let actual: [Int] = [detail.tier, detail.arcSteps, detail.sphereSegments, detail.capsuleSegments,
                                 detail.bevelSegments, detail.tubeSides, detail.pathSamples]
            #expect(actual == row, "detail row \(index) (research D4)")
        }
        var budgets: [FamilyBudget] = []
        for tier in 0...3 { budgets.append(try FamilyBudget.round3(.chromaticLogic, tier: tier)) }
        let rows: [VaultSweepRow] = Self.sweep
        #expect(rows.count == 800)
        var over: [String] = []
        for row in rows where row.failure == nil {
            let budget: FamilyBudget = budgets[row.tier]
            var sum: Int = 0
            for v in row.vertices { sum += v }
            if row.vertexCount > budget.maxVertices || row.drawCalls > budget.maxDrawCalls
                || row.drawCalls != row.kinds.count || row.kinds.count > 15 || row.vertexCount != sum {
                over.append("\(row.id) \(row.label) tier \(row.tier): \(row.vertexCount) / \(row.drawCalls)")
            }
        }
        #expect(over.isEmpty, "\(over.prefix(3))")
        // Each row strictly fewer vertices than the row before, with the same parts and records (so the same tiles,
        // pointers, tubes, beacons, marks and bars, whose counts the part counts pin per row).
        var group: Int = 0
        while group + 3 < rows.count {
            for tier in 1...3 {
                let finer: VaultSweepRow = rows[group + tier - 1]
                let coarser: VaultSweepRow = rows[group + tier]
                #expect(coarser.vertexCount < finer.vertexCount, "\(coarser.id) \(coarser.label) tier \(tier)")
                #expect(coarser.kinds == finer.kinds && coarser.indices == finer.indices
                        && coarser.records == finer.records, "\(coarser.id) \(coarser.label) tier \(tier) parts")
            }
            group += 4
        }
    }

    @Test func overBudgetStepsDown() throws {
        guard let entry = try Self.entry("cv-096") else {
            Issue.record("cv-096 missing")
            return
        }
        let start: VaultSetting = entry.level.startSetting
        let full: Snapshot = try Compiler.compile(entry.level, setting: start, tier: 0)
        #expect(full.detailTier == 0 && full.vertexCount == 15_721)
        let standard: FamilyBudget = try FamilyBudget.round3(.chromaticLogic, tier: 0)
        let tight: FamilyBudget = try FamilyBudget(family: .chromaticLogic, tier: 0,
                                                   maxInstances: standard.maxInstances,
                                                   maxDrawCalls: standard.maxDrawCalls,
                                                   maxVertices: full.vertexCount - 1)
        let stepped: Snapshot = try Compiler.compile(entry.level, setting: start, tier: 0, budget: tight)
        #expect(stepped.tier == 0 && stepped.detailTier == 1, "one vertex over the budget steps down one row")
        #expect(stepped.vertexCount <= tight.maxVertices && stepped.vertexCount == 11_421)
        #expect(Self.partKeys(stepped) == Self.partKeys(full), "no part is dropped")
        #expect(stepped.chambers == full.chambers && stepped.gates == full.gates && stepped.lights == full.lights
                && stepped.targets == full.targets && stepped.clashes == full.clashes
                && stepped.judgement == full.judgement, "the records are kept")
        #expect(stepped.recordsDigest == full.recordsDigest)
        #expect(stepped.digest != full.digest, "the detail row is part of the digest")
        let tier1: Snapshot = try Compiler.compile(entry.level, setting: start, tier: 1)
        #expect(stepped.parts == tier1.parts, "detail row 1 gives tier 1's meshes")
        let found: VaultSceneInspection = Self.inspect(entry.level, stepped, tier: 0)
        #expect(found.all.isEmpty, "\(found.all.prefix(3))")
    }

    @Test func tooSmallBudgetIsRefused() throws {
        guard let entry = try Self.entry("cv-001") else {
            Issue.record("cv-001 missing")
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
            #expect(vertices == 503, "the refusal names the coarsest row's vertex count: \(vertices)")
        }
        #expect(isBudget, "\(String(describing: refusal))")
    }

    @Test func rulesMaximumFitsEveryTier() throws {
        let level: Level = try Fixtures.rulesMaximum()
        #expect(Field.walls(level).count == 21)
        #expect(Self.clashingWalls(level, level.startSetting).count == 21, "every wall clashes")
        let expected: [Int] = [21_727, 15_523, 12_077, 7_527]
        for tier in 0...3 {
            let snapshot: Snapshot = try Compiler.compile(level, setting: level.startSetting, tier: tier)
            #expect(snapshot.detailTier == tier && snapshot.parts.count == 15, "tier \(tier)")
            #expect(snapshot.vertexCount == expected[tier], "rules maximum tier \(tier): \(snapshot.vertexCount)")
            let found: VaultSceneInspection = Self.inspect(level, snapshot, tier: tier)
            #expect(found.all.isEmpty, "tier \(tier): \(found.all.prefix(3))")
            if tier == 0 {
                var largest: Int = 0
                for part in snapshot.parts { largest = max(largest, part.mesh.positions.count) }
                #expect(largest == 5_577, "largest part \(largest)")
                #expect(largest < MeshBudget.default.maxVertices, "Mesh.merged's .budget cannot fire")
            }
        }
        #expect(expected[0] < Self.budgets[3][2], "row 0 of the rules maximum fits tier 3: no legal scene steps down")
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
        if let entry = try Self.entry("cv-001") {
            #expect(Self.refusal(entry.level, entry.target, tier: 4) == .tier(4), "tier is checked before a budget")
        }
    }

    // MARK: T-R03G1604-014 — well-formed meshes (US3)

    @Test func everyPartIsClosed() {
        let rows: [VaultSweepRow] = Self.sweep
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
        #expect(parts > 800 * 3)
    }

    @Test func edgeLevelsAreClosed() throws {
        let levels: [Level] = [try Fixtures.fxSmall(), try Fixtures.cxClash(), try Fixtures.dozen(),
                               try Fixtures.rulesMaximum()]
        var lines: [String] = []
        var darkHolds: Int = 0
        var smallestRoom: Double = Double.infinity
        var pinnedGates: Int = 0
        var openGates: Int = 0
        var jobs: [(level: Level, setting: VaultSetting, tier: Int)] = []
        for level in levels {
            let puzzle: Puzzle = Puzzle(level: level)
            var settings: [VaultSetting] = [level.startSetting]
            for move in puzzle.moves(in: level.startSetting) {
                if let next = puzzle.apply(move, to: level.startSetting) { settings.append(next) }
            }
            for room in Self.rooms(level) { smallestRoom = min(smallestRoom, room.r) }
            pinnedGates += level.pinned.count
            for k in 1..<level.chamberCount where level.filterWidths[k] == 0 { openGates += 1 }
            for setting in settings {
                let shown: VaultReadout = Field.readout(level, setting)
                for k in 0..<level.chamberCount where level.targets[k] == ColorVaultsLevel.darkTarget {
                    if shown.chambers[k].targetHolds == true { darkHolds += 1 }
                }
                for tier in 0...3 { jobs.append((level, setting, tier)) }
            }
        }
        let box: LineBox = LineBox()
        let work: [(level: Level, setting: VaultSetting, tier: Int)] = jobs
        DispatchQueue.concurrentPerform(iterations: work.count) { (index: Int) in
            let job: (level: Level, setting: VaultSetting, tier: Int) = work[index]
            let row: VaultSweepRow = Self.row(job.level, setting: job.setting, label: job.setting.line,
                                              entryIndex: -1, tier: job.tier)
            let tag: String = "\(job.level.id) \(job.setting.line) \(job.tier)"
            if let failure = row.failure { box.add("\(tag): \(failure)") }
            for (position, problem) in row.closure.enumerated() {
                if let problem { box.add("\(tag) part \(position): \(problem)") }
            }
            for line in row.inspection.all { box.add(line) }
        }
        lines += box.all()
        #expect(work.count == 72, "18 settings on 4 tiers: \(work.count)")
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(3))")
        #expect(abs(smallestRoom - 0.219488) <= Self.tolerance, "depth-3 rooms present: \(smallestRoom)")
        #expect(1.04 * smallestRoom > 0 && 1.04 * smallestRoom < 1.12 * smallestRoom,
                "the polar and annularSector refusals cannot fire")
        #expect(pinnedGates > 0 && openGates > 0, "pinned and width-0 gates")
        #expect(darkHolds > 0, "a dark target that holds")
        let impossible: Snapshot = try Compiler.compile(levels[1], setting: levels[1].startSetting, tier: 0)
        #expect(impossible.judgement == "impossible")
    }

    // MARK: T-R03G1604-016 — the same scene everywhere, separate from the truth (US4)

    @Test func digestsArePinned() throws {
        let all: [Entry] = try Self.entries()
        var seen: Set<String> = []
        for index in Self.pinnedIndices {
            let entry: Entry = all[index]
            let id: String = entry.level.id
            #expect(id == String(format: "cv-%03d", index + 1))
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

    /// The RECORD rule's non-failing helper: checks the form of `digest` and compares it with its pin only when the
    /// pin is not "RECORD" (model `digestIsPinned`, WavefrontWeaverCurriculumTests.swift:874 … :886).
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

    /// A level with a turn list and the settings it passes (the start first).
    struct WitnessCase: Sendable {
        let level: ColorVaultsLevel
        let turns: [DialTurn]
        let settings: [VaultSetting]
        /// The catalog index, or −1 for a fixture.
        let entryIndex: Int
    }

    /// The witness cases of the time-bounded tests: the five still levels (cv-001, cv-021, cv-041, cv-061, cv-081)
    /// with their stored turns, then the fixtures: fx-small's 5-step witness (gate 2 −1 twice, gate 3 −1 three times,
    /// R03-G16-01's `fxWitness`), cx-clash's gate 3 +1 three times and dozen's gate 1 +1, gate 7 +1, gate 1 −1.
    static func witnessCases() throws -> [WitnessCase] {
        let all: [Entry] = try entries()
        var cases: [WitnessCase] = []
        for index in pinnedIndices where index < all.count {
            cases.append(witnessCase(all[index].level, all[index].turns, entryIndex: index))
        }
        let fixtureTurns: [[[Int]]] = [[[2, -1], [2, -1], [3, -1], [3, -1], [3, -1]], [[3, 1], [3, 1], [3, 1]],
                                       [[1, 1], [7, 1], [1, -1]]]
        let fixtures: [Level] = [try Fixtures.fxSmall(), try Fixtures.cxClash(), try Fixtures.dozen()]
        for (position, level) in fixtures.enumerated() {
            var turns: [DialTurn] = []
            for pair in fixtureTurns[position] {
                if let turn = DialTurn(control: pair[0], direction: pair[1]) { turns.append(turn) }
            }
            cases.append(witnessCase(level, turns, entryIndex: -1))
        }
        return cases
    }

    /// The case of `level` and `turns`; the settings stop at the first refused turn.
    static func witnessCase(_ level: Level, _ turns: [DialTurn], entryIndex: Int) -> WitnessCase {
        let puzzle: Puzzle = Puzzle(level: level)
        var settings: [VaultSetting] = [level.startSetting]
        for turn in turns {
            guard let last = settings.last, let next = puzzle.apply(turn, to: last) else { break }
            settings.append(next)
        }
        return WitnessCase(level: level, turns: turns, settings: settings, entryIndex: entryIndex)
    }

    @Test func replayGivesOneDigestPerSetting() throws {
        // The five still levels and the three fixtures at tier 3: 40 + 11 turns, 59 settings, each compiled twice
        // (test time, tasks.md §Test time). The other 95 curriculum witnesses (711 turns) replay through the same
        // `ColorVaultsPuzzle.apply` (checked for all 751 turns by oneTurnChangesOnlyItsSubtree), and a digest is a
        // pure function of (level, setting, tier): digestsArePinned shows a second compile equal at tier 0.
        // The second pass compares whole snapshots, so its digests are equal without hashing every mesh again.
        let cases: [WitnessCase] = try Self.witnessCases()
        let all: [Entry] = try Self.entries()
        let box: LineBox = LineBox()
        let counted: LineBox = LineBox()
        DispatchQueue.concurrentPerform(iterations: cases.count) { (index: Int) in
            let item: WitnessCase = cases[index]
            if item.settings.count != item.turns.count + 1 { box.add("\(item.level.id): a turn was refused") }
            if item.entryIndex >= 0 && item.settings.last != all[item.entryIndex].target {
                box.add("\(item.level.id): the turns do not reach the target")
            }
            var digests: [String] = []
            for setting in item.settings {
                guard let first = Self.compiled(item.level, setting, tier: 3, into: box),
                      let second = Self.compiled(item.level, setting, tier: 3, into: box) else { continue }
                if first != second { box.add("\(item.level.id) \(setting.line): the second compile differs") }
                digests.append(first.digest)
            }
            if digests.count != item.settings.count { box.add("\(item.level.id): not one digest per setting") }
            for digest in digests where digest.count != 64 { box.add("\(item.level.id): digest \(digest)") }
            counted.add(String(digests.count))
        }
        let lines: [String] = box.all()
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(3))")
        var settings: Int = 0
        for count in counted.all() { settings += Int(count) ?? 0 }
        #expect(settings == 59, "45 still-level settings and 14 fixture settings: \(settings)")
    }

    @Test func cacheEqualsCompileAndCountsGateBuilds() throws {
        // The gate keys of research D6 counted from the field alone (no mesh): over the start and every witness
        // setting, 1,732 distinct (gate, hue) keys in total per row, cv-081 the most with 56.
        var keysTotal: Int = 0
        var most: (Int, String) = (0, "")
        for entry in try Self.entries() {
            let item: WitnessCase = Self.witnessCase(entry.level, entry.turns, entryIndex: entry.index)
            var keys: Set<Int> = []
            for setting in item.settings {
                let hues: [HueStep] = Field.hues(entry.level, setting)
                for k in 1..<entry.level.chamberCount { keys.insert(k * 12 + hues[k].rawValue) }
            }
            keysTotal += keys.count
            if keys.count > most.0 { most = (keys.count, entry.level.id) }
        }
        #expect(keysTotal == 1_732 && most.0 == 56 && most.1 == "cv-081", "\(keysTotal) keys, most \(most)")
        // The cache itself on the five still levels and the rules maximum, one cache per (level, row): equal to
        // compile at every setting, one level build, and the model's gate builds (cv-001 4, cv-021 24, cv-041 23,
        // cv-061 21, cv-081 56; the rules maximum's gate 1 at 4 hues: 11 + 3 × 4 = 23).
        var levels: [WitnessCase] = []
        for item in try Self.witnessCases() where item.entryIndex >= 0 { levels.append(item) }
        let maximum: Level = try Fixtures.rulesMaximum()
        var turns: [DialTurn] = []
        for _ in 0..<3 { if let turn = DialTurn(control: 1, direction: 1) { turns.append(turn) } }
        levels.append(Self.witnessCase(maximum, turns, entryIndex: -1))
        let boards: [WitnessCase] = levels
        let expected: [Int] = [4, 24, 23, 21, 56, 23]
        let box: LineBox = LineBox()
        let builds: LineBox = LineBox()
        DispatchQueue.concurrentPerform(iterations: boards.count * 4) { (job: Int) in
            let item: WitnessCase = boards[job / 4]
            let row: Int = job % 4
            var cache: VaultSceneCache = VaultSceneCache(level: item.level)
            for setting in item.settings {
                do throws(SceneError) {
                    let cached: Snapshot = try cache.snapshot(setting: setting, tier: row)
                    let compiled: Snapshot = try Compiler.compile(item.level, setting: setting, tier: row)
                    if cached != compiled { box.add("\(item.level.id) \(setting.line) row \(row): cache != compile") }
                } catch {
                    box.add("\(item.level.id) \(setting.line) row \(row): \(error)")
                }
            }
            if cache.levelBuilds != 1 { box.add("\(item.level.id) row \(row): levelBuilds \(cache.levelBuilds)") }
            if cache.gateBuilds != expected[job / 4] {
                box.add("\(item.level.id) row \(row): gateBuilds \(cache.gateBuilds), expected \(expected[job / 4])")
            }
            builds.add("\(item.level.id) \(row) \(cache.gateBuilds)")
        }
        let lines: [String] = box.all()
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(3))")
        #expect(builds.all().count == 24)
    }

    @Test func gateCacheEvictsOldestPastItsCap() throws {
        // Oldest first: cv-001's one gate at 5 hues through a cache of 4 gate meshes.
        guard let entry = try Self.entry("cv-001") else {
            Issue.record("cv-001 missing")
            return
        }
        let level: Level = entry.level
        var settings: [VaultSetting] = []
        for shift in 0..<5 { settings.append(VaultSetting(shifts: [0, shift])) }
        var cache: VaultSceneCache = VaultSceneCache(level: level, gateCap: 4)
        for setting in settings {
            let cached: Snapshot = try cache.snapshot(setting: setting, tier: 0)
            #expect(cached == (try Compiler.compile(level, setting: setting, tier: 0)), "\(setting.line)")
        }
        #expect(cache.gateBuilds == 5, "five keys built: \(cache.gateBuilds)")
        _ = try cache.snapshot(setting: settings[1], tier: 0)
        #expect(cache.gateBuilds == 5, "a newer key stays cached")
        let oldest: Snapshot = try cache.snapshot(setting: settings[0], tier: 0)
        #expect(cache.gateBuilds == 6, "the oldest key was dropped and is rebuilt")
        #expect(oldest == (try Compiler.compile(level, setting: settings[0], tier: 0)))
        var roomy: VaultSceneCache = VaultSceneCache(level: level)
        for setting in settings { _ = try roomy.snapshot(setting: setting, tier: 0) }
        _ = try roomy.snapshot(setting: settings[0], tier: 0)
        #expect(roomy.gateBuilds == 5, "the default cap keeps every key")
        // The rules maximum (11 gate keys per snapshot) through a cap of 4: rebuilt, still equal to compile.
        let maximum: Level = try Fixtures.rulesMaximum()
        var small: VaultSceneCache = VaultSceneCache(level: maximum, gateCap: 4)
        let first: Snapshot = try small.snapshot(setting: maximum.startSetting, tier: 0)
        #expect(small.gateBuilds == 11)
        let second: Snapshot = try small.snapshot(setting: maximum.startSetting, tier: 0)
        #expect(small.gateBuilds >= 11 + 7, "at most 4 gate meshes held: \(small.gateBuilds)")
        let compiled: Snapshot = try Compiler.compile(maximum, setting: maximum.startSetting, tier: 0)
        #expect(first == compiled && second == compiled, "the cache still equals compile")
        // research D10 row 12: a real level has at most 11 × 12 = 132 gate keys per row, below the cap of 256.
        for item in try Self.entries() {
            #expect((item.level.chamberCount - 1) * 12 <= 132 && 132 < 256, "\(item.level.id)")
        }
    }

    @Test func compilingLeavesThePlayStateUnchanged() throws {
        guard let entry = try Self.entry("cv-001") else {
            Issue.record("cv-001 missing")
            return
        }
        var play: ColorVaultsPlay = ColorVaultsPlay(level: entry.level)
        if let turn = entry.turns.first, let gate = Field.gateID(entry.level, control: turn.control) {
            _ = play.apply(.turn(gate: gate, direction: turn.direction, tick: 1))
        }
        #expect(play.moves == 1, "the turn was taken")
        let before: ColorVaultsPlay = play
        let fingerprint: String = play.fingerprint
        for tier in 0...3 { _ = try Compiler.compile(play.level, setting: play.setting, tier: tier) }
        var cache: VaultSceneCache = VaultSceneCache(level: play.level)
        _ = try cache.snapshot(setting: play.setting, tier: 0)
        _ = try cache.snapshot(setting: entry.target, tier: 0)
        _ = Self.refusal(play.level, play.setting, tier: 4)
        #expect(play == before && play.fingerprint == fingerprint, "the play is unchanged")
        #expect(play.level == entry.level)
    }

    @Test func impossibleLevelDigestsApart() throws {
        let impossible: Level = try Fixtures.cxClash()
        let twin: Level = try Fixtures.cxClashTwin()
        #expect(impossible.certifiedImpossible && !twin.certifiedImpossible)
        let a: Snapshot = try Compiler.compile(impossible, setting: impossible.startSetting, tier: 0)
        let b: Snapshot = try Compiler.compile(twin, setting: twin.startSetting, tier: 0)
        #expect(a.parts == b.parts, "the vault is physical: equal parts")
        #expect(a.chambers == b.chambers && a.gates == b.gates && a.lights == b.lights && a.targets == b.targets
                && a.clashes == b.clashes, "equal records")
        #expect(a.judgement == "impossible" && b.judgement == "unmatched:3::", "\(a.judgement) / \(b.judgement)")
        #expect(a.digest != b.digest, "the digests differ")
    }

    @Test func refusals() throws {
        let level: Level = try Fixtures.fxSmall()
        // fx-small: shifts 0, 9, 5, 11, 8, 11, 1; gates 1, 5, 6 pinned.
        struct Case {
            let label: String
            let shifts: [Int]
            let tier: Int
            let expected: ColorVaultsSceneError
        }
        let count: ColorVaultsSceneError = .setting(reason: "shifts count")
        let start: [Int] = [0, 9, 5, 11, 8, 11, 1]
        let cases: [Case] = [
            Case(label: "tier -1", shifts: start, tier: -1, expected: .tier(-1)),
            Case(label: "tier 4", shifts: start, tier: 4, expected: .tier(4)),
            Case(label: "tier before the setting", shifts: [0], tier: 4, expected: .tier(4)),
            Case(label: "short shifts", shifts: [0, 9, 5, 11, 8, 11], tier: 0, expected: count),
            Case(label: "long shifts", shifts: start + [0], tier: 0, expected: count),
            Case(label: "count before outer shift", shifts: [1, 9], tier: 0, expected: count),
            Case(label: "outer shift 1", shifts: [1, 9, 5, 11, 8, 11, 1], tier: 0,
                 expected: .setting(reason: "shift 0")),
            Case(label: "outer shift before a shift 12", shifts: [1, 9, 12, 11, 8, 11, 1], tier: 0,
                 expected: .setting(reason: "shift 0")),
            Case(label: "a shift 12", shifts: [0, 9, 12, 11, 8, 11, 1], tier: 0,
                 expected: .setting(reason: "shift 2")),
            Case(label: "a negative shift", shifts: [0, 9, 5, -1, 8, 11, 1], tier: 0,
                 expected: .setting(reason: "shift 3")),
            Case(label: "a shift 12 on a pinned gate", shifts: [0, 9, 5, 11, 8, 12, 1], tier: 0,
                 expected: .setting(reason: "shift 5")),
            Case(label: "shifts before pins", shifts: [0, 8, 12, 11, 8, 11, 1], tier: 0,
                 expected: .setting(reason: "shift 2")),
            Case(label: "a moved pinned gate", shifts: [0, 9, 5, 11, 8, 10, 1], tier: 0,
                 expected: .setting(reason: "pinned 5")),
            Case(label: "the first moved pinned gate", shifts: [0, 8, 5, 11, 8, 10, 1], tier: 0,
                 expected: .setting(reason: "pinned 1")),
        ]
        var accepted: Int = 0
        var mismatched: [String] = []
        for check in cases {
            let candidate: VaultSetting = VaultSetting(shifts: check.shifts)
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
        // compile accepts exactly what isBoard accepts: every one-step change of one shift of the 100 starts.
        let all: [Entry] = try Self.entries()
        let box: LineBox = LineBox()
        let accepts: LineBox = LineBox()
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            let entry: Entry = all[index]
            let puzzle: Puzzle = Puzzle(level: entry.level)
            for chamber in 0..<entry.level.chamberCount {
                for step in [1, -1] {
                    var shifts: [Int] = entry.level.shifts
                    shifts[chamber] = (shifts[chamber] + step + 12) % 12
                    let candidate: VaultSetting = VaultSetting(shifts: shifts)
                    let refusal: SceneError? = Self.refusal(entry.level, candidate, tier: 3)
                    if puzzle.isBoard(candidate) != (refusal == nil) { box.add("\(entry.level.id) \(candidate.line)") }
                    if refusal == nil { accepts.add(entry.level.id) }
                    if let refusal, refusal.reasonCode != Self.reasonCode { box.add("\(refusal)") }
                }
            }
        }
        mismatched += box.all()
        accepted = accepts.all().count
        #expect(mismatched.isEmpty, "compile versus isBoard: \(mismatched.prefix(3))")
        #expect(accepted == 360, "two turns per turnable gate of the 100 starts: \(accepted)")
        let mesh: SceneError = .mesh(part: "gate 1", reason: "open")
        let budget: SceneError = .budget(tier: 3, vertices: 40_000)
        #expect(mesh.reasonCode == Self.reasonCode && budget.reasonCode == Self.reasonCode)
    }

    @Test func probeCompileTimeOfTheLargestLevel() throws {
        let entry: Entry = try Self.entries()[95]
        #expect(entry.level.id == "cv-096")
        _ = try Compiler.compile(entry.level, setting: entry.level.startSetting, tier: 0)
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let snapshot: Snapshot = try Compiler.compile(entry.level, setting: entry.level.startSetting, tier: 0)
        let elapsed: Duration = clock.now - started
        print("PROBE scene-compile-ms \(entry.level.id) \(String(format: "%.3f", Self.milliseconds(elapsed)))")
        #expect(snapshot.parts.count == 15)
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

    /// The compiled snapshot, or nil with its error added to `box`.
    static func compiled(_ level: Level, _ setting: VaultSetting, tier: Int, into box: LineBox) -> Snapshot? {
        do throws(SceneError) {
            return try Compiler.compile(level, setting: setting, tier: tier)
        } catch {
            box.add("\(level.id) \(setting.line) tier \(tier): \(error)")
            return nil
        }
    }
}

// MARK: - The pin set

/// Fails while any pinned scene digest still reads "RECORD" (tasks.md §RECORD rule; skipped by the two RECORD runs
/// with `--skip ColorVaultsPinSetTests`).
@Suite struct ColorVaultsPinSetTests {
    @Test func noDigestIsRecord() {
        let pins: [String: String] = ColorVaultsSceneTests.pinnedDigests
        #expect(pins.count == 5)
        for id in ["cv-001", "cv-021", "cv-041", "cv-061", "cv-081"] {
            let pin: String = pins[id] ?? "RECORD"
            #expect(pin != "RECORD", "\(id) is not pinned")
            var hex: Bool = pin.count == 64
            for character in pin where !"0123456789abcdef".contains(character) { hex = false }
            #expect(hex, "\(id): 64 lowercase hex digits")
        }
    }
}
