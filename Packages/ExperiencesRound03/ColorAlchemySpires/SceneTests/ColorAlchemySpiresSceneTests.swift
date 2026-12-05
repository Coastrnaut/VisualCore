// ColorAlchemySpiresSceneTests — feature R03-G05-04 T-R03G0504-005, 007, 009 and 011 (agent C) (FR-R03G0504-001 …
// 010, 012; SC-R03G0504-001 … 005, 007, 008; spec US1 … US4 and edge cases; research D1 … D7, D9; analyze A3;
// contracts/scene.md). The 100 curriculum levels are loaded once (`SpireCurriculum.load()`), and the 800 scenes
// (100 levels × start and target stacks × tiers 0 … 3) are compiled once per process, in parallel, one
// `SpireSceneCache` per level (research D9), into a shared static of compact records (kinds, indices, roles, totals,
// detail tier, closure problems, geometry and hue mismatches) that the count, glyph, beam, budget, closure and timing
// tests reuse.
//
// Checked independently of the compiler (research D1 … D4): cell (r, c) centred at x = c − (C − 1) ÷ 2,
// z = r − (R − 1) ÷ 2; a plinth or fixed part is the cut-square base (48 vertices, y 0 … 0.10), then its discs bottom
// first, disc slot i spanning y 0.12 + 0.20 i … 0.28 + 0.20 i with k + 3 distinct outline positions for kind k at
// circumradius 0.34 − 0.04 i, vertex 0 toward −z; a fixed part ends with the tip revolution 0.02 above its top disc; a
// rock is the rock revolution at the cell; a beam's tube ring centres are the emitter 0.75 before the first cell
// centre, every centre of its line and the receiver 0.75 past the last, at y 0.20 + 0.20 h, every vertex within 0.10 of
// that segment, followed by the two end spheres; a beam's hues are `[source.rawValue] + trace.map(\.rawValue)`; the
// tray holds per kind a pad (y 0 … 0.04, circumradius 0.36) and `trayLeft` discs (circumradius 0.28, disc j spanning
// y 0.06 + 0.07 j … 0.11 + 0.07 j) at x = (k − (K − 1) ÷ 2) · 0.90, z = (R − 1) ÷ 2 + 1.10. Budgets: every scene fits
// `FamilyBudget.round3(.chromaticLogic, tier:)`, tier 3 strictly below tier 0 (`PROBE tier3-ratio`); a budget one
// vertex below the tier-0 count steps down one detail row; 100 vertices are refused with `.budget`. Every part
// validates closed, also on hand-built edge levels. Five digests are pinned ("RECORD" until two host runs agree: then
// the test only prints `PROBE scene-digest <id> <hex>`) and recomputed here per research D6; cas-021's witness gives
// the same digest list twice; compiling leaves the play fingerprint unchanged; the cache equals `compile` and rebuilds
// per FR-009; ≥ 7 refusals carry "r3-g05.scene" in the order of research D7; `PROBE scene-compile-ms` for the
// curriculum level with the most tier-0 vertices (printed only, never asserted).
//
// Layout facts this file relies on (VisualCoreScenes, read 2026-12-05):
// - `Mesh.extrusion` of n outline points gives 4n wall vertices, then n top and n bottom cap vertices (6n in all).
// - `Mesh.tube` lays out ring i of (sides + 1) vertices at i · (sides + 1), one ring per distinct path point, then
//   2 · (sides + 1) cap vertices; sides are clamped to 3 … 256. A ring's centre is the mean of its first `sides`
//   vertices.
// - `Mesh.merged` concatenates in order.
// Explicit types, plain loops, no time assertion.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import ColorAlchemySpiresCore
@testable import ColorAlchemySpiresScene

/// The scene compiler tests of Color Alchemy Spires (R03-G05-04): counts, world mapping, glyphs, beams, hues, tray,
/// tier budgets, closure, edge levels, pinned digests, the cache and the refusals.
@Suite struct ColorAlchemySpiresSceneTests {
    typealias SceneCompiler = ColorAlchemySpiresSceneCompiler
    typealias Level = ColorAlchemySpiresLevel
    typealias Snapshot = SpireSceneSnapshot
    typealias SceneError = ColorAlchemySpiresSceneError
    typealias Entry = SpireCurriculumEntry

    /// The scene reason code of every refusal.
    static let reasonCode: String = "r3-g05.scene"
    /// The pinned scene digests of cas-001, cas-021, cas-041, cas-061 and cas-081 at the target stacks, tier 0
    /// (pinned by T-R03G0504-013 after host-scene and host-scene-2 agreed).
    static let pinnedDigests: [String: String] = [
        "cas-001": "492559b169f9caa2240b83f4fa8b38ba253fdbecf246ebd77ea1248d31d910c1",
        "cas-021": "d0e8d8c09adfe4f6768dc89a1625586c6d2389ea85575a56efe34a7bc80c9239",
        "cas-041": "4f9cbead0a50eb6bf85519ea1064b08e13bf8a30da5e00f98f07f409abda24ff",
        "cas-061": "4f9e87c722d84f2456589929c330d515ab359d6defe386b66768f9c0ac10136e",
        "cas-081": "b7e2939f976ecbf428ca943200ab493b4649a7350806e25038008536b4f40b73",
    ]
    /// The catalog indices of the pinned levels.
    static let pinnedIndices: [Int] = [0, 20, 40, 60, 80]
    /// The comparison tolerance of positions, 1e-9 world units.
    static let tolerance: Double = 1e-9
    /// The vertices of the cut-square base: 8 outline points, 6 · 8.
    static let baseVertices: Int = 48
    /// The rock profile of research D2 (radius, height).
    static let rockProfile: [Vec2] = [Vec2(0, 0), Vec2(0.40, 0), Vec2(0.42, 0.10), Vec2(0.30, 0.26), Vec2(0, 0.34)]
    /// The fixed spire's tip profile of research D2 (radius, height).
    static let tipProfile: [Vec2] = [Vec2(0, 0), Vec2(0.18, 0), Vec2(0, 0.30)]
    /// The beam tube radius, the end sphere radius and the emitter and receiver offset (research D3).
    static let tubeRadius: Double = 0.045
    static let endRadius: Double = 0.10
    static let endOffset: Double = 0.75
    /// The tray layout of research D4.
    static let traySpacing: Double = 0.90
    static let trayGap: Double = 1.10
    static let padRadius: Double = 0.36
    static let trayDiscRadius: Double = 0.28
    /// The detail rows of research D5: (tier, tube sides, revolution segments, sphere segments).
    static let detailRows: [[Int]] = [[0, 12, 12, 6], [1, 10, 10, 5], [2, 8, 8, 4], [3, 6, 6, 3]]

    // MARK: Shared catalog and sweep

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<SpireCurriculum, SpireCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<SpireCurriculum, SpireCurriculumError> {
        do {
            return .success(try SpireCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum, or its load error.
    static func catalog() throws -> SpireCurriculum {
        try loaded.get()
    }

    /// What one compiled scene of the sweep showed, without its meshes.
    struct SceneRecord: Sendable {
        /// "<id> <start|target> tier <k>".
        let label: String
        /// The catalog index of the level.
        let entryIndex: Int
        /// The requested tier.
        let tier: Int
        /// The compile error, or nil.
        let failure: String?
        /// The part kinds and indices in order, and the expected ones.
        let kinds: [SpirePartKind]
        let indices: [Int]
        let expectedKinds: [SpirePartKind]
        let expectedIndices: [Int]
        /// Whether every part's colour role matches its kind and only beams carry hues.
        let rolesMatch: Bool
        /// The snapshot's totals and detail tier.
        let vertexCount: Int
        let drawCalls: Int
        let detailTier: Int
        /// The summed vertex count of the part meshes.
        let meshVertices: Int
        /// The parts whose mesh does not validate closed, with the first problem.
        let openParts: [String]
        /// Cell, glyph, beam, tray and bounds mismatches.
        let geometry: [String]
        /// Beam hue mismatches against the judge's trace.
        let hues: [String]
        /// The largest beam ring-centre deviation from its expected path point.
        let worst: Double
        /// Whether the snapshot echoes its inputs (fingerprint, stacks, tier).
        let echoesInputs: Bool
    }

    /// The 800 scenes, compiled once per process (catalog order; start then target; tiers 0 … 3).
    static let sweep: [SceneRecord] = buildSweep()

    /// Compiles the 800 scenes into records, one job per level spread over the cores. Each job uses one
    /// `SpireSceneCache` for its 8 scenes (`cacheEqualsCompileAndReuses` proves a cache snapshot equals `compile`);
    /// closure is checked once per distinct mesh. Empty when the catalog does not load.
    static func buildSweep() -> [SceneRecord] {
        guard let curriculum = try? loaded.get() else { return [] }
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let entries: [Entry] = curriculum.entries
        let box: RecordBox = RecordBox(count: entries.count * 8)
        DispatchQueue.concurrentPerform(iterations: entries.count) { (index: Int) in
            let entry: Entry = entries[index]
            let level: Level = entry.level
            let fingerprint: String = level.fingerprint
            var cache: SpireSceneCache = SpireSceneCache(level: level)
            var checked: Set<String> = []
            let stackings: [(String, SpireStacks)] = [("start", level.startStacks), ("target", entry.target)]
            for (offset, stacking) in stackings.enumerated() {
                for tier in 0...3 {
                    let label: String = "\(level.id) \(stacking.0) tier \(tier)"
                    box.set(index * 8 + offset * 4 + tier,
                            record(entry, fingerprint: fingerprint, stacks: stacking.1, tier: tier, label: label,
                                   cache: &cache, checked: &checked))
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

    /// The record of one cached compile.
    static func record(_ entry: Entry, fingerprint: String, stacks: SpireStacks, tier: Int, label: String,
                       cache: inout SpireSceneCache, checked: inout Set<String>) -> SceneRecord {
        let level: Level = entry.level
        let expected: ([SpirePartKind], [Int]) = expectedParts(level)
        let snapshot: Snapshot
        do {
            snapshot = try cache.snapshot(stacks: stacks, tier: tier)
        } catch {
            return SceneRecord(label: label, entryIndex: entry.index, tier: tier, failure: "\(error)", kinds: [],
                               indices: [], expectedKinds: expected.0, expectedIndices: expected.1, rolesMatch: false,
                               vertexCount: 0, drawCalls: 0, detailTier: -1, meshVertices: 0, openParts: [],
                               geometry: [], hues: [], worst: 0, echoesInputs: false)
        }
        let actual: ([SpirePartKind], [Int]) = actualParts(snapshot)
        var meshVertices: Int = 0
        var openParts: [String] = []
        for part in snapshot.parts {
            meshVertices += part.mesh.positions.count
            // The compiler refuses any open mesh; the test checks again independently, once per distinct mesh.
            let key: String = meshKey(level, part: part, stacks: stacks, row: snapshot.detailTier)
            if checked.contains(key) { continue }
            checked.insert(key)
            if let problem = closureProblem(part.mesh) {
                openParts.append("\(part.kind.rawValue) \(part.index): \(problem)")
            }
        }
        var worst: Double = 0
        let geometry: [String] = sceneMismatches(level, snapshot, label: label, worst: &worst)
        let hues: [String] = hueMismatches(level, snapshot, label: label)
        let echoes: Bool = snapshot.levelFingerprint == fingerprint && snapshot.stacks == stacks
            && snapshot.tier == tier
        return SceneRecord(label: label, entryIndex: entry.index, tier: tier, failure: nil, kinds: actual.0,
                           indices: actual.1, expectedKinds: expected.0, expectedIndices: expected.1,
                           rolesMatch: rolesMatch(snapshot), vertexCount: snapshot.vertexCount,
                           drawCalls: snapshot.drawCalls, detailTier: snapshot.detailTier, meshVertices: meshVertices,
                           openParts: openParts, geometry: geometry, hues: hues, worst: worst, echoesInputs: echoes)
    }

    /// The key of a part's mesh as a cache would share it: rocks, fixed spires and beams per row; a plinth per (row,
    /// cell, stack); the tray per (row, tray left).
    static func meshKey(_ level: Level, part: SpireScenePart, stacks: SpireStacks, row: Int) -> String {
        var key: String = "\(part.kind.rawValue) \(part.index) row \(row)"
        switch part.kind {
        case .plinth:
            if part.index >= 0 && part.index < stacks.cells.count { key += " \(stacks.cells[part.index])" }
        case .tray:
            key += " \(ColorAlchemySpiresField.trayLeft(level, stacks: stacks))"
        case .rock, .fixed, .beam:
            break
        }
        return key
    }

    // MARK: Helpers

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.3f", value)
    }

    /// The part kind of a cell of `kind`.
    static func partKind(_ kind: SpireCellKind) -> SpirePartKind {
        switch kind {
        case .plinth: return .plinth
        case .rock: return .rock
        case .fixed: return .fixed
        }
    }

    /// The colour role of a part of `kind` (one role per kind).
    static func expectedRole(_ kind: SpirePartKind) -> SpireColorRole {
        switch kind {
        case .plinth: return .plinth
        case .rock: return .rock
        case .fixed: return .fixed
        case .beam: return .beam
        case .tray: return .tray
        }
    }

    /// Whether every part has its kind's colour role and only beams carry hues.
    static func rolesMatch(_ snapshot: Snapshot) -> Bool {
        for part in snapshot.parts {
            if part.role != expectedRole(part.kind) { return false }
            if part.kind != .beam && !part.hues.isEmpty { return false }
        }
        return true
    }

    /// The expected kinds and indices of `level`: R · C cells row-major by cell kind, B beams in level order, one tray
    /// (index 0).
    static func expectedParts(_ level: Level) -> ([SpirePartKind], [Int]) {
        var kinds: [SpirePartKind] = []
        var indices: [Int] = []
        for cell in 0..<level.cells.count {
            kinds.append(partKind(level.cells[cell].kind))
            indices.append(cell)
        }
        for beam in 0..<level.beams.count {
            kinds.append(.beam)
            indices.append(beam)
        }
        kinds.append(.tray)
        indices.append(0)
        return (kinds, indices)
    }

    /// The kinds and indices of `snapshot`.
    static func actualParts(_ snapshot: Snapshot) -> ([SpirePartKind], [Int]) {
        var kinds: [SpirePartKind] = []
        var indices: [Int] = []
        for part in snapshot.parts {
            kinds.append(part.kind)
            indices.append(part.index)
        }
        return (kinds, indices)
    }

    /// The (kind, index) pairs of `snapshot` as "kind index" strings.
    static func partKeys(_ snapshot: Snapshot) -> [String] {
        var keys: [String] = []
        for part in snapshot.parts { keys.append("\(part.kind.rawValue) \(part.index)") }
        return keys
    }

    /// The part of `kind` and `index` in `snapshot`, or nil.
    static func part(_ snapshot: Snapshot, _ kind: SpirePartKind, _ index: Int) -> SpireScenePart? {
        for candidate in snapshot.parts where candidate.kind == kind && candidate.index == index {
            return candidate
        }
        return nil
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

    /// The detail row `row` of the table, or row 0 when it is missing.
    static func detail(_ row: Int) -> SpireSceneDetail {
        let table: [SpireSceneDetail] = SpireSceneDetail.table
        return row >= 0 && row < table.count ? table[row] : table[0]
    }

    /// Whether `a` and `b` agree within `tol` in every coordinate.
    static func near(_ a: Vec3, _ b: Vec3, _ tol: Double = ColorAlchemySpiresSceneTests.tolerance) -> Bool {
        abs(a.x - b.x) <= tol && abs(a.y - b.y) <= tol && abs(a.z - b.z) <= tol
    }

    /// The largest coordinate difference of `a` and `b`.
    static func deviation(_ a: Vec3, _ b: Vec3) -> Double {
        max(abs(a.x - b.x), abs(a.y - b.y), abs(a.z - b.z))
    }

    /// The centre of `cell` computed here (research D1): x = c − (C − 1) ÷ 2, y = 0, z = r − (R − 1) ÷ 2.
    static func centre(_ level: Level, cell: Int) -> Vec3 {
        let r: Int = cell / level.columns
        let c: Int = cell % level.columns
        return Vec3(Double(c) - Double(level.columns - 1) / 2, 0, Double(r) - Double(level.rows - 1) / 2)
    }

    /// The bottom and top of disc slot `slot`: 0.12 + 0.20 slot and 0.28 + 0.20 slot.
    static func slotSpan(_ slot: Int) -> (Double, Double) {
        (0.12 + 0.20 * Double(slot), 0.28 + 0.20 * Double(slot))
    }

    /// The cells of beam `beam`'s line in travel order (rows west to east, columns north to south).
    static func lineCells(_ level: Level, beam: Int) -> [Int] {
        let light: SpireBeam = level.beams[beam]
        var cells: [Int] = []
        if light.axis == .row {
            for c in 0..<level.columns { cells.append(light.index * level.columns + c) }
        } else {
            for r in 0..<level.rows { cells.append(r * level.columns + light.index) }
        }
        return cells
    }

    /// The tube path of beam `beam` computed here (research D3): emitter, cell centres, receiver at its height.
    static func beamPath(_ level: Level, beam: Int) -> [Vec3] {
        let light: SpireBeam = level.beams[beam]
        let y: Double = 0.20 + 0.20 * Double(light.height)
        let d: Vec3 = light.axis == .row ? Vec3(1, 0, 0) : Vec3(0, 0, 1)
        var centres: [Vec3] = []
        for cell in lineCells(level, beam: beam) {
            let c: Vec3 = centre(level, cell: cell)
            centres.append(Vec3(c.x, y, c.z))
        }
        var path: [Vec3] = []
        if let first = centres.first { path.append(first - d * endOffset) }
        path += centres
        if let last = centres.last { path.append(last + d * endOffset) }
        return path
    }

    /// The expected hues of beam `beam` at `stacks`: the source, then the trace (raw values; analyze A3).
    static func expectedHues(_ level: Level, stacks: SpireStacks, beam: Int) -> [Int] {
        var hues: [Int] = [level.beams[beam].source.rawValue]
        let trace: [HueStep] = ColorAlchemySpiresField.trace(level, stacks: stacks, beam: beam)
        hues += trace.map(\.rawValue)
        return hues
    }

    /// The distinct (x, z) positions of `points` (y set to 0), first seen first, within 1e-7.
    static func distinctPlan(_ points: [Vec3]) -> [Vec3] {
        var result: [Vec3] = []
        for p in points {
            let flat: Vec3 = Vec3(p.x, 0, p.z)
            var seen: Bool = false
            for q in result where near(q, flat, 1e-7) {
                seen = true
                break
            }
            if !seen { result.append(flat) }
        }
        return result
    }

    /// Why `points` (distinct plan positions) are not the regular `sides`-gon of `radius` about `centre` with vertex
    /// 0 toward −z, or nil.
    static func polygonProblem(_ points: [Vec3], centre: Vec3, sides: Int, radius: Double) -> String? {
        if points.count != sides { return "\(points.count) outline positions, expected \(sides)" }
        let north: Vec3 = Vec3(centre.x, 0, centre.z - radius)
        var hasNorth: Bool = false
        for p in points {
            let dx: Double = p.x - centre.x
            let dz: Double = p.z - centre.z
            let distance: Double = (dx * dx + dz * dz).squareRoot()
            if abs(distance - radius) > tolerance { return "circumradius \(distance), expected \(radius)" }
            if near(p, north) { hasNorth = true }
            let turns: Double = (atan2(dz, dx) + Double.pi / 2) * Double(sides) / (2 * Double.pi)
            if abs(turns - turns.rounded()) > 1e-6 { return "vertex at \(p) is off the \(sides)-gon" }
        }
        if !hasNorth { return "no vertex toward −z" }
        return nil
    }

    /// Why `points` do not span exactly `low` … `high` in y, or nil.
    static func spanProblem(_ points: [Vec3], low: Double, high: Double) -> String? {
        guard var lowest = points.first?.y else { return "no vertex" }
        var highest: Double = lowest
        for p in points {
            lowest = min(lowest, p.y)
            highest = max(highest, p.y)
        }
        if abs(lowest - low) > tolerance || abs(highest - high) > tolerance {
            return "y \(lowest) … \(highest), expected \(low) … \(high)"
        }
        return nil
    }

    /// The cell-part mismatches of a plinth or fixed part: the base (48 vertices, y 0 … 0.10, the cut square), each
    /// disc bottom first (6 (k + 3) vertices in its slot, a (k + 3)-gon of circumradius 0.34 − 0.04 i, vertex 0 to
    /// −z), and for a fixed spire the tip revolution 0.02 above its top disc.
    static func stackMismatches(_ level: Level, part: SpireScenePart, stack: [Int], row: Int,
                                label: String) -> [String] {
        let name: String = "\(label) \(part.kind.rawValue) \(part.index)"
        let positions: [Vec3] = part.mesh.positions
        let at: Vec3 = centre(level, cell: part.index)
        var tip: Mesh? = nil
        if part.kind == .fixed {
            let top: Double = slotSpan(max(stack.count - 1, 0)).1 + 0.02
            do {
                let shape: Mesh = try Mesh.revolution(profile: tipProfile, segments: detail(row).revolutionSegments)
                tip = shape.translated(by: Vec3(at.x, top, at.z))
            } catch {
                return ["\(name): the reference tip does not build: \(error)"]
            }
        }
        var expectedCount: Int = baseVertices
        for kind in stack { expectedCount += 6 * (kind + 3) }
        expectedCount += tip?.positions.count ?? 0
        if positions.count != expectedCount {
            return ["\(name): \(positions.count) vertices, expected \(expectedCount)"]
        }
        var lines: [String] = []
        let base: [Vec3] = Array(positions[0..<baseVertices])
        if let problem = spanProblem(base, low: 0, high: 0.10) { lines.append("\(name) base: \(problem)") }
        let outline: [Vec3] = distinctPlan(base)
        if outline.count != 8 { lines.append("\(name) base: \(outline.count) outline positions, expected 8") }
        for p in outline {
            let dx: Double = abs(p.x - at.x)
            let dz: Double = abs(p.z - at.z)
            if abs(max(dx, dz) - 0.42) > tolerance || abs(min(dx, dz) - 0.34) > tolerance {
                lines.append("\(name) base: outline vertex \(p) is not on the cut square")
                break
            }
        }
        var offset: Int = baseVertices
        for slot in 0..<stack.count {
            let sides: Int = stack[slot] + 3
            let disc: [Vec3] = Array(positions[offset..<(offset + 6 * sides)])
            offset += 6 * sides
            let span: (Double, Double) = slotSpan(slot)
            if let problem = spanProblem(disc, low: span.0, high: span.1) {
                lines.append("\(name) disc \(slot): \(problem)")
            }
            let radius: Double = 0.34 - 0.04 * Double(slot)
            if let problem = polygonProblem(distinctPlan(disc), centre: at, sides: sides, radius: radius) {
                lines.append("\(name) disc \(slot) kind \(stack[slot]): \(problem)")
            }
        }
        if let tip {
            for k in 0..<tip.positions.count where !near(positions[offset + k], tip.positions[k]) {
                lines.append("\(name) tip vertex \(k) at \(positions[offset + k]), expected \(tip.positions[k])")
                break
            }
        }
        return lines
    }

    /// The rock mismatches: the rock revolution of research D2 at the cell centre.
    static func rockMismatches(_ level: Level, part: SpireScenePart, row: Int, label: String) -> [String] {
        let name: String = "\(label) rock \(part.index)"
        let reference: Mesh
        do {
            let shape: Mesh = try Mesh.revolution(profile: rockProfile, segments: detail(row).revolutionSegments)
            reference = shape.translated(by: centre(level, cell: part.index))
        } catch {
            return ["\(name): the reference rock does not build: \(error)"]
        }
        let positions: [Vec3] = part.mesh.positions
        if positions.count != reference.positions.count {
            return ["\(name): \(positions.count) vertices, expected \(reference.positions.count)"]
        }
        for k in 0..<positions.count where !near(positions[k], reference.positions[k]) {
            return ["\(name): vertex \(k) at \(positions[k]), expected \(reference.positions[k])"]
        }
        return []
    }

    /// The beam mismatches: the vertex count, every ring centre on the path computed here (within 1e-9), every
    /// vertex within 0.10 of the straight segment from emitter to receiver and along it, and the two end spheres.
    static func beamMismatches(_ level: Level, part: SpireScenePart, row: Int, label: String,
                               worst: inout Double) -> [String] {
        let name: String = "\(label) beam \(part.index)"
        let path: [Vec3] = beamPath(level, beam: part.index)
        guard let start = path.first, let end = path.last else { return ["\(name): empty line"] }
        let sides: Int = min(max(detail(row).tubeSides, 3), 256)
        let emitter: Mesh
        let receiver: Mesh
        do {
            emitter = try Mesh.sphere(centre: start, radius: endRadius, segments: detail(row).sphereSegments)
            receiver = try Mesh.sphere(centre: end, radius: endRadius, segments: detail(row).sphereSegments)
        } catch {
            return ["\(name): the reference spheres do not build: \(error)"]
        }
        let positions: [Vec3] = part.mesh.positions
        let tubeCount: Int = (path.count + 2) * (sides + 1)
        let expectedCount: Int = tubeCount + emitter.positions.count + receiver.positions.count
        if positions.count != expectedCount {
            return ["\(name): \(positions.count) vertices, expected \(expectedCount)"]
        }
        var lines: [String] = []
        let ringStride: Int = sides + 1
        for ring in 0..<path.count {
            var sum: Vec3 = Vec3.zero
            for k in 0..<sides { sum = sum + positions[ring * ringStride + k] }
            let ringCentre: Vec3 = sum * (1 / Double(sides))
            let d: Double = deviation(ringCentre, path[ring])
            worst = max(worst, d)
            if d > tolerance {
                lines.append("\(name) ring \(ring): centre \(ringCentre), expected \(path[ring])")
                break
            }
        }
        let axis: Vec3 = (end - start).normalized
        let length: Double = (end - start).length
        for p in positions {
            let along: Double = (p - start).dot(axis)
            let clamped: Double = min(max(along, 0), length)
            let off: Double = (p - (start + axis * clamped)).length
            if off > endRadius + tolerance || along < -endRadius - tolerance || along > length + endRadius + tolerance {
                lines.append("\(name): vertex \(p) off the beam segment (\(off) across, \(along) along)")
                break
            }
        }
        for k in 0..<emitter.positions.count where !near(positions[tubeCount + k], emitter.positions[k]) {
            lines.append("\(name): emitter vertex \(k) at \(positions[tubeCount + k])")
            break
        }
        let last: Int = tubeCount + emitter.positions.count
        for k in 0..<receiver.positions.count where !near(positions[last + k], receiver.positions[k]) {
            lines.append("\(name): receiver vertex \(k) at \(positions[last + k])")
            break
        }
        return lines
    }

    /// The tray mismatches: per kind k a pad (y 0 … 0.04, a (k + 3)-gon of circumradius 0.36) and `trayLeft[k]` discs
    /// (disc j spanning y 0.06 + 0.07 j … 0.11 + 0.07 j, circumradius 0.28) at x = (k − (K − 1) ÷ 2) · 0.90,
    /// z = (R − 1) ÷ 2 + 1.10; nothing else.
    static func trayMismatches(_ level: Level, part: SpireScenePart, stacks: SpireStacks,
                               label: String) -> [String] {
        let name: String = "\(label) tray"
        let left: [Int] = ColorAlchemySpiresField.trayLeft(level, stacks: stacks)
        let kinds: Int = level.tray.count
        let z: Double = Double(level.rows - 1) / 2 + trayGap
        var expectedCount: Int = 0
        for k in 0..<kinds { expectedCount += 6 * (k + 3) * (1 + max(left[k], 0)) }
        let positions: [Vec3] = part.mesh.positions
        if positions.count != expectedCount {
            return ["\(name): \(positions.count) vertices, expected \(expectedCount) (tray left \(left))"]
        }
        // groups[k][0] is the pad of kind k, groups[k][j + 1] its disc j (at most 9 discs).
        var groups: [[[Vec3]]] = []
        for _ in 0..<kinds { groups.append([[Vec3]](repeating: [], count: 10)) }
        for p in positions {
            let slotValue: Double = p.x / traySpacing + Double(kinds - 1) / 2
            let slot: Int = Int(slotValue.rounded())
            guard slot >= 0, slot < kinds else { return ["\(name): vertex \(p) outside every slot"] }
            let x: Double = (Double(slot) - Double(kinds - 1) / 2) * traySpacing
            guard abs(p.x - x) <= padRadius + tolerance, abs(p.z - z) <= padRadius + tolerance else {
                return ["\(name): vertex \(p) outside slot \(slot)"]
            }
            if p.y <= 0.04 + tolerance {
                groups[slot][0].append(p)
                continue
            }
            let band: Double = (p.y - 0.06) / 0.07
            let disc: Int = Int((band + 1e-7).rounded(.down))
            guard disc >= 0, disc < 9, band - Double(disc) <= 0.05 / 0.07 + 1e-7 else {
                return ["\(name): vertex \(p) between disc bands"]
            }
            groups[slot][disc + 1].append(p)
        }
        var lines: [String] = []
        for k in 0..<kinds {
            let sides: Int = k + 3
            let at: Vec3 = Vec3((Double(k) - Double(kinds - 1) / 2) * traySpacing, 0, z)
            let discs: Int = max(left[k], 0)
            for group in 0..<10 {
                let points: [Vec3] = groups[k][group]
                let wanted: Bool = group == 0 || group <= discs
                if !wanted {
                    if !points.isEmpty { lines.append("\(name) kind \(k): an extra disc \(group - 1)") }
                    continue
                }
                let what: String = group == 0 ? "pad" : "disc \(group - 1)"
                if points.count != 6 * sides {
                    lines.append("\(name) kind \(k) \(what): \(points.count) vertices, expected \(6 * sides)")
                    continue
                }
                let low: Double = group == 0 ? 0 : 0.06 + 0.07 * Double(group - 1)
                let high: Double = group == 0 ? 0.04 : 0.11 + 0.07 * Double(group - 1)
                if let problem = spanProblem(points, low: low, high: high) {
                    lines.append("\(name) kind \(k) \(what): \(problem)")
                }
                let radius: Double = group == 0 ? padRadius : trayDiscRadius
                if let problem = polygonProblem(distinctPlan(points), centre: at, sides: sides, radius: radius) {
                    lines.append("\(name) kind \(k) \(what): \(problem)")
                }
            }
        }
        return lines
    }

    /// Why the bounding sphere is not the midpoint of the joint box and the largest distance from it (research D8),
    /// or does not hold every vertex; nil when it is.
    static func boundsMismatch(_ snapshot: Snapshot) -> String? {
        var low: Vec3? = nil
        var high: Vec3? = nil
        for part in snapshot.parts {
            for p in part.mesh.positions {
                if let l = low, let h = high {
                    low = Vec3(min(l.x, p.x), min(l.y, p.y), min(l.z, p.z))
                    high = Vec3(max(h.x, p.x), max(h.y, p.y), max(h.z, p.z))
                } else {
                    low = p
                    high = p
                }
            }
        }
        guard let lowest = low, let highest = high else { return "no vertex" }
        let mid: Vec3 = (lowest + highest) * 0.5
        var radius: Double = 0
        for part in snapshot.parts {
            for p in part.mesh.positions { radius = max(radius, (p - mid).length) }
        }
        if !near(snapshot.boundsCentre, mid) { return "centre \(snapshot.boundsCentre), expected \(mid)" }
        if abs(snapshot.boundsRadius - radius) > tolerance {
            return "radius \(snapshot.boundsRadius), expected \(radius)"
        }
        return nil
    }

    /// Every geometry mismatch of `snapshot`: each cell, beam and tray part and the bounds.
    static func sceneMismatches(_ level: Level, _ snapshot: Snapshot, label: String,
                                worst: inout Double) -> [String] {
        var lines: [String] = []
        let row: Int = snapshot.detailTier
        for part in snapshot.parts {
            switch part.kind {
            case .plinth, .fixed:
                guard part.index >= 0, part.index < snapshot.stacks.cells.count else {
                    lines.append("\(label) \(part.kind.rawValue) \(part.index): no such cell")
                    continue
                }
                lines += stackMismatches(level, part: part, stack: snapshot.stacks.cells[part.index], row: row,
                                         label: label)
            case .rock:
                lines += rockMismatches(level, part: part, row: row, label: label)
            case .beam:
                guard part.index >= 0, part.index < level.beams.count else {
                    lines.append("\(label) beam \(part.index): no such beam")
                    continue
                }
                lines += beamMismatches(level, part: part, row: row, label: label, worst: &worst)
            case .tray:
                lines += trayMismatches(level, part: part, stacks: snapshot.stacks, label: label)
            }
        }
        if let mismatch = boundsMismatch(snapshot) { lines.append("\(label) bounds: \(mismatch)") }
        return lines
    }

    /// The hue mismatches of every beam part against `[source] + trace` at the snapshot's stacks (SC-004).
    static func hueMismatches(_ level: Level, _ snapshot: Snapshot, label: String) -> [String] {
        var lines: [String] = []
        for beam in 0..<level.beams.count {
            guard let found = part(snapshot, .beam, beam) else {
                lines.append("\(label) beam \(beam): missing")
                continue
            }
            let expected: [Int] = expectedHues(level, stacks: snapshot.stacks, beam: beam)
            if found.hues != expected { lines.append("\(label) beam \(beam): hues \(found.hues), trace \(expected)") }
            if expected.count != lineCells(level, beam: beam).count + 1 {
                lines.append("\(label) beam \(beam): \(expected.count) hues for its line")
            }
        }
        return lines
    }

    /// The digest of `snapshot` recomputed here (research D6).
    static func expectedDigest(_ snapshot: Snapshot) -> String {
        var text: String = "cas-scene 1\n\(snapshot.tier) \(snapshot.detailTier)\n"
        for part in snapshot.parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest)"
            if part.kind == .beam {
                var hues: [String] = []
                for hue in part.hues { hues.append(String(hue)) }
                text += " hues " + hues.joined(separator: ",")
            }
            text += "\n"
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The refusal of `compile` with these inputs, or nil when it succeeds.
    static func compileRefusal(_ level: Level, stacks: SpireStacks, tier: Int) -> SceneError? {
        do {
            _ = try SceneCompiler.compile(level, stacks: stacks, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `compile` against an explicit budget, or nil when it succeeds.
    static func budgetRefusal(_ level: Level, stacks: SpireStacks, budget: FamilyBudget) -> SceneError? {
        do {
            _ = try SceneCompiler.compile(level, stacks: stacks, tier: 0, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of a cache snapshot with these inputs, or nil when it succeeds.
    static func cacheRefusal(_ level: Level, stacks: SpireStacks, tier: Int) -> SceneError? {
        var cache: SpireSceneCache = SpireSceneCache(level: level)
        do {
            _ = try cache.snapshot(stacks: stacks, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The case name of a refusal: "tier", "stacks", "budget" or "mesh"; "none" for nil.
    static func caseName(_ error: SceneError?) -> String {
        switch error {
        case .tier?: "tier"
        case .stacks?: "stacks"
        case .budget?: "budget"
        case .mesh?: "mesh"
        case nil: "none"
        }
    }

    // MARK: Hand-built levels (each validates under ColorAlchemySpiresLevel's rules)

    /// A plinth with no disc.
    static let plinth: SpireCell = SpireCell(kind: .plinth, stack: [])
    /// A rock.
    static let rock: SpireCell = SpireCell(kind: .rock, stack: [])

    /// A beam along `axis` line `index` at `height`, from hue `source` to hue `target` (both 0 … 11).
    static func beam(_ axis: BeamAxis, _ index: Int, _ height: Int, _ source: Int, _ target: Int) -> SpireBeam {
        SpireBeam(axis: axis, index: index, height: height, source: HueStep(wrapping: source),
                  target: HueStep(wrapping: target))
    }

    /// The six tray kinds with ascending transfers 1, 2, 3, 5, 7, 11 and `count` discs each.
    static func sixKinds(count: Int) -> [DiscKind] {
        let transfers: [Int] = [1, 2, 3, 5, 7, 11]
        var tray: [DiscKind] = []
        for transfer in transfers { tray.append(DiscKind(transfer: transfer, count: count)) }
        return tray
    }

    /// A 3 × 4 board of plinths, 3 heights, one kind of 3 discs, one row beam (the world-mapping board).
    static func mappingLevel() throws -> Level {
        let cells: [SpireCell] = [SpireCell](repeating: plinth, count: 12)
        return try Level(id: "cas-edge-mapping", rows: 3, columns: 4, heights: 3, cells: cells,
                         tray: [DiscKind(transfer: 1, count: 3)], beams: [beam(.row, 0, 0, 0, 1)], budget: 10)
    }

    /// The smallest board: 2 × 2 plinths, 1 height, one kind of 2 discs, one row beam of 2 cells (4 path points).
    static func smallestLevel() throws -> Level {
        let cells: [SpireCell] = [plinth, plinth, plinth, plinth]
        return try Level(id: "cas-edge-smallest", rows: 2, columns: 2, heights: 1, cells: cells,
                         tray: [DiscKind(transfer: 1, count: 2)], beams: [beam(.row, 0, 0, 0, 2)], budget: 10)
    }

    /// The smallest level's stacks with both cells of row 0 holding kind 0 (hues 0, 1, 2).
    static func smallestStacks() -> SpireStacks {
        SpireStacks(cells: [[0], [0], [], []])
    }

    /// The largest board: 6 × 6, 3 heights, six kinds of 9 discs, plinths where r + c is even and fixed spires
    /// [1, 2, 4] where it is odd (no two fixed spires are neighbours), 6 row beams at height 0 and 6 column beams at
    /// height 2 (12 beams).
    static func largestLevel() throws -> Level {
        var cells: [SpireCell] = []
        for r in 0..<6 {
            for c in 0..<6 {
                cells.append((r + c) % 2 == 0 ? plinth : SpireCell(kind: .fixed, stack: [1, 2, 4]))
            }
        }
        var beams: [SpireBeam] = []
        for index in 0..<6 { beams.append(beam(.row, index, 0, 0, 0)) }
        for index in 0..<6 { beams.append(beam(.column, index, 2, 3, 3)) }
        return try Level(id: "cas-edge-largest", rows: 6, columns: 6, heights: 3, cells: cells,
                         tray: sixKinds(count: 9), beams: beams, budget: 50)
    }

    /// The largest level with every plinth 3 discs high: plinth p (row-major among plinths) holds kinds
    /// (3p + h) mod 6 at height h, so all 54 discs are used (9 per kind, the tray left empty).
    static func fullStacks(_ level: Level) -> SpireStacks {
        var stacks: SpireStacks = level.startStacks
        var p: Int = 0
        for cell in 0..<level.cells.count where level.cells[cell].kind == .plinth {
            var stack: [Int] = []
            for h in 0..<3 { stack.append((3 * p + h) % 6) }
            stacks.cells[cell] = stack
            p += 1
        }
        return stacks
    }

    /// A rock on a beam's line: 2 × 3, 2 heights, a rock at cell 1, one kind (transfer 3) of 4 discs, a row beam at
    /// height 1 (y 0.40, above the rock's top 0.34).
    static func rockLevel() throws -> Level {
        let cells: [SpireCell] = [plinth, rock, plinth, plinth, plinth, plinth]
        return try Level(id: "cas-edge-rock", rows: 2, columns: 3, heights: 2, cells: cells,
                         tray: [DiscKind(transfer: 3, count: 4)], beams: [beam(.row, 0, 1, 0, 6)], budget: 10)
    }

    /// The rock level with cells 0 and 2 holding two discs (the beam turns at both, not at the rock: 0, 3, 3, 6).
    static func rockStacks() -> SpireStacks {
        SpireStacks(cells: [[0, 0], [], [0, 0], [], [], []])
    }

    /// Fixed spires with tips: 2 × 2, 3 heights, fixed [0, 1] at cell 0 and fixed [2] at cell 3 (diagonal), three
    /// kinds of 2 discs, a column beam at height 0.
    static func fixedLevel() throws -> Level {
        let cells: [SpireCell] = [SpireCell(kind: .fixed, stack: [0, 1]), plinth, plinth,
                                  SpireCell(kind: .fixed, stack: [2])]
        let tray: [DiscKind] = [DiscKind(transfer: 1, count: 2), DiscKind(transfer: 4, count: 2),
                                DiscKind(transfer: 11, count: 2)]
        return try Level(id: "cas-edge-fixed", rows: 2, columns: 2, heights: 3, cells: cells, tray: tray,
                         beams: [beam(.column, 0, 0, 0, 5)], budget: 10)
    }

    /// An exhausted tray kind: 2 × 2, 1 height, kinds (transfer 2, 1 disc) and (transfer 5, 2 discs).
    static func exhaustedLevel() throws -> Level {
        let cells: [SpireCell] = [plinth, plinth, plinth, plinth]
        let tray: [DiscKind] = [DiscKind(transfer: 2, count: 1), DiscKind(transfer: 5, count: 2)]
        return try Level(id: "cas-edge-exhausted", rows: 2, columns: 2, heights: 1, cells: cells, tray: tray,
                         beams: [beam(.row, 0, 0, 0, 7)], budget: 10)
    }

    /// The exhausted level's stacks: kind 0 on cell 0, kind 1 on cell 1 (tray left [0, 1]).
    static func exhaustedStacks() -> SpireStacks {
        SpireStacks(cells: [[0], [1], [], []])
    }

    /// Six kinds: 2 × 3 plinths, 1 height, six kinds of 2 discs, one row beam.
    static func sixKindsLevel() throws -> Level {
        let cells: [SpireCell] = [SpireCell](repeating: plinth, count: 6)
        return try Level(id: "cas-edge-six-kinds", rows: 2, columns: 3, heights: 1, cells: cells,
                         tray: sixKinds(count: 2), beams: [beam(.row, 0, 0, 0, 1), beam(.column, 2, 0, 4, 9)],
                         budget: 10)
    }

    /// The six-kinds level's stacks: cell k holds kind k.
    static func sixKindsStacks() -> SpireStacks {
        SpireStacks(cells: [[0], [1], [2], [3], [4], [5]])
    }

    /// The refusal level (the play tests' script board): 2 × 3, 3 heights, plinths at 0, 1, 4, 5, a rock at 2, the
    /// fixed spire [2] at 3, three kinds.
    static func refusalLevel() throws -> Level {
        let cells: [SpireCell] = [plinth, plinth, rock, SpireCell(kind: .fixed, stack: [2]), plinth, plinth]
        let tray: [DiscKind] = [DiscKind(transfer: 1, count: 2), DiscKind(transfer: 4, count: 3),
                                DiscKind(transfer: 11, count: 1)]
        let beams: [SpireBeam] = [beam(.row, 0, 0, 0, 5), beam(.row, 1, 0, 1, 0), beam(.column, 1, 1, 2, 6)]
        return try Level(id: "cas-edge-refusal", rows: 2, columns: 3, heights: 3, cells: cells, tray: tray,
                         beams: beams, budget: 14)
    }

    /// The edge levels with the stackings each is compiled at, in a fixed order.
    static func edgeCases() throws -> [(Level, [SpireStacks])] {
        let largest: Level = try largestLevel()
        let rockBoard: Level = try rockLevel()
        let fixedBoard: Level = try fixedLevel()
        let exhausted: Level = try exhaustedLevel()
        let six: Level = try sixKindsLevel()
        let smallest: Level = try smallestLevel()
        let mapping: Level = try mappingLevel()
        var mappingStacks: SpireStacks = mapping.startStacks
        mappingStacks.cells[0] = [0, 0, 0]
        var fixedStacks: SpireStacks = fixedBoard.startStacks
        fixedStacks.cells[1] = [1, 2, 0]
        fixedStacks.cells[2] = [2]
        return [
            (smallest, [smallest.startStacks, smallestStacks()]),
            (largest, [largest.startStacks, fullStacks(largest)]),
            (rockBoard, [rockBoard.startStacks, rockStacks()]),
            (fixedBoard, [fixedBoard.startStacks, fixedStacks]),
            (exhausted, [exhausted.startStacks, exhaustedStacks()]),
            (six, [six.startStacks, sixKindsStacks()]),
            (mapping, [mapping.startStacks, mappingStacks]),
        ]
    }

    // MARK: T-R03G0504-005 — every level becomes a scene (US1)

    @Test func everyCurriculumLevelCompiles() throws {
        let curriculum: SpireCurriculum = try Self.catalog()
        #expect(curriculum.entries.count == 100)
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800, "100 levels × 2 stackings × 4 tiers")
        for record in records {
            #expect(record.failure == nil, "\(record.label): \(record.failure ?? "")")
            if record.failure != nil { continue }
            #expect(record.kinds == record.expectedKinds, "\(record.label): part kinds in order")
            #expect(record.indices == record.expectedIndices, "\(record.label): part indices in order")
            #expect(record.rolesMatch, "\(record.label): colour roles, hues only on beams")
            #expect(record.echoesInputs, "\(record.label): the snapshot echoes its inputs")
            #expect(record.detailTier == record.tier, "\(record.label): no step-down on a curriculum level")
        }
        let kinds: [SpirePartKind] = SpirePartKind.allCases
        let expectedKinds: [SpirePartKind] = [.plinth, .rock, .fixed, .beam, .tray]
        #expect(kinds == expectedKinds)
        let raw: [String] = ["plinth", "rock", "fixed", "beam", "tray"]
        for (offset, kind) in kinds.enumerated() where offset < raw.count {
            #expect(kind.rawValue == raw[offset], "the digest names kind \(offset)")
        }
    }

    @Test func worldMappingIsExact() throws {
        let level: Level = try Self.mappingLevel()
        #expect(SceneCompiler.cellCentre(level, cell: 0) == Vec3(-1.5, 0, -1))
        #expect(SceneCompiler.cellCentre(level, cell: 11) == Vec3(1.5, 0, 1))
        for cell in 0..<level.cells.count {
            #expect(SceneCompiler.cellCentre(level, cell: cell) == Self.centre(level, cell: cell), "cell \(cell)")
        }
        for slot in 0..<3 {
            let expected: Double = 0.20 + 0.20 * Double(slot)
            #expect(abs(SceneCompiler.slotCentre(slot) - expected) <= 1e-12, "slot \(slot) centre")
        }
        for kind in 0..<6 { #expect(SceneCompiler.sides(kind: kind) == kind + 3, "kind \(kind)") }
        // Cell (0, 0) holding three discs: the base and each slot span exactly their heights.
        var stacks: SpireStacks = level.startStacks
        stacks.cells[0] = [0, 0, 0]
        let snapshot: Snapshot = try SceneCompiler.compile(level, stacks: stacks, tier: 0)
        guard let corner = Self.part(snapshot, .plinth, 0) else {
            Issue.record("cell 0 has no plinth part")
            return
        }
        let positions: [Vec3] = corner.mesh.positions
        #expect(positions.count == Self.baseVertices + 3 * 18, "a base and three triangle discs")
        var offset: Int = Self.baseVertices
        for slot in 0..<3 where offset + 18 <= positions.count {
            let disc: [Vec3] = Array(positions[offset..<(offset + 18)])
            offset += 18
            let span: (Double, Double) = Self.slotSpan(slot)
            #expect(Self.spanProblem(disc, low: span.0, high: span.1) == nil, "slot \(slot) spans \(span)")
        }
        var worst: Double = 0
        let lines: [String] = Self.sceneMismatches(level, snapshot, label: "mapping", worst: &worst)
        #expect(lines.isEmpty, "\(lines.prefix(5))")
    }

    @Test func discGlyphsHaveKPlusThreeSides() throws {
        // Every disc of every curriculum scene was checked in the sweep (sceneMismatches); here the six kinds side by
        // side on every tier, each disc a (k + 3)-gon at circumradius 0.34, vertex 0 toward −z.
        let level: Level = try Self.sixKindsLevel()
        let stacks: SpireStacks = Self.sixKindsStacks()
        for tier in 0...3 {
            let snapshot: Snapshot = try SceneCompiler.compile(level, stacks: stacks, tier: tier)
            for cell in 0..<6 {
                guard let found = Self.part(snapshot, .plinth, cell) else {
                    Issue.record("tier \(tier): cell \(cell) has no plinth part")
                    continue
                }
                let sides: Int = cell + 3
                let positions: [Vec3] = found.mesh.positions
                #expect(positions.count == Self.baseVertices + 6 * sides, "tier \(tier) cell \(cell): vertices")
                if positions.count != Self.baseVertices + 6 * sides { continue }
                let disc: [Vec3] = Array(positions[Self.baseVertices..<positions.count])
                let at: Vec3 = Self.centre(level, cell: cell)
                let problem: String? = Self.polygonProblem(Self.distinctPlan(disc), centre: at, sides: sides,
                                                           radius: 0.34)
                #expect(problem == nil, "tier \(tier) kind \(cell): \(problem ?? "")")
            }
        }
        // The taper: slot i has circumradius 0.34 − 0.04 i (checked in the sweep for every disc; here three slots).
        let mapping: Level = try Self.mappingLevel()
        var tall: SpireStacks = mapping.startStacks
        tall.cells[5] = [0, 0, 0]
        let snapshot: Snapshot = try SceneCompiler.compile(mapping, stacks: tall, tier: 3)
        if let found = Self.part(snapshot, .plinth, 5) {
            let lines: [String] = Self.stackMismatches(mapping, part: found, stack: [0, 0, 0], row: 3, label: "taper")
            #expect(lines.isEmpty, "\(lines)")
        } else {
            Issue.record("cell 5 has no plinth part")
        }
    }

    @Test func beamsAreStraightThroughCellCentres() {
        var mismatches: [String] = []
        var worst: Double = 0
        for record in Self.sweep {
            mismatches += record.geometry
            worst = max(worst, record.worst)
        }
        #expect(Self.sweep.count == 800)
        #expect(mismatches.isEmpty, "\(mismatches.count): \(mismatches.prefix(5))")
        print("PROBE beam-ring-max-deviation \(worst)")
    }

    @Test func beamHuesEqualTheTrace() throws {
        let curriculum: SpireCurriculum = try Self.catalog()
        var mismatches: [String] = []
        for record in Self.sweep { mismatches += record.hues }
        #expect(Self.sweep.count == 800)
        #expect(mismatches.isEmpty, "\(mismatches.count): \(mismatches.prefix(5))")
        // At the target stacks the last hue of every beam is its target (each catalog level is solved there).
        for entry in curriculum.entries {
            let snapshot: Snapshot = try SceneCompiler.compile(entry.level, stacks: entry.target, tier: 3)
            for beam in 0..<entry.level.beams.count {
                let last: Int? = Self.part(snapshot, .beam, beam)?.hues.last
                #expect(last == entry.level.beams[beam].target.rawValue, "\(entry.level.id) beam \(beam) arrives")
            }
        }
    }

    @Test func trayShowsTrayLeft() throws {
        let level: Level = try Self.exhaustedLevel()
        let stacks: SpireStacks = Self.exhaustedStacks()
        let left: [Int] = ColorAlchemySpiresField.trayLeft(level, stacks: stacks)
        #expect(left == [0, 1])
        let snapshot: Snapshot = try SceneCompiler.compile(level, stacks: stacks, tier: 0)
        guard let tray = Self.part(snapshot, .tray, 0) else {
            Issue.record("no tray part")
            return
        }
        // Kind 0 (a triangle): its pad only; kind 1 (a square): its pad and one disc.
        #expect(tray.mesh.positions.count == 6 * 3 + 6 * 4 * 2, "pad 0, pad 1 and one disc of kind 1")
        let lines: [String] = Self.trayMismatches(level, part: tray, stacks: stacks, label: "exhausted")
        #expect(lines.isEmpty, "\(lines)")
        // The full tray at the start: one disc of kind 0, two of kind 1.
        let start: Snapshot = try SceneCompiler.compile(level, stacks: level.startStacks, tier: 0)
        if let full = Self.part(start, .tray, 0) {
            #expect(full.mesh.positions.count == 6 * 3 * 2 + 6 * 4 * 3)
            #expect(Self.trayMismatches(level, part: full, stacks: level.startStacks, label: "start").isEmpty)
        } else {
            Issue.record("no tray part at the start")
        }
    }

    // MARK: T-R03G0504-007 — bounded geometry on every tier (US2)

    @Test func everySceneFitsItsTier() throws {
        #expect(SpireSceneDetail.table.count == 4)
        for (index, row) in Self.detailRows.enumerated() where index < SpireSceneDetail.table.count {
            let detail: SpireSceneDetail = SpireSceneDetail.table[index]
            let actual: [Int] = [detail.tier, detail.tubeSides, detail.revolutionSegments, detail.sphereSegments]
            #expect(actual == row, "detail row \(index) (research D5)")
        }
        var budgets: [FamilyBudget] = []
        for tier in 0...3 { budgets.append(try FamilyBudget.round3(.chromaticLogic, tier: tier)) }
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800)
        for record in records where record.failure == nil {
            let budget: FamilyBudget = budgets[record.tier]
            #expect(record.vertexCount <= budget.maxVertices, "\(record.label): \(record.vertexCount) vertices")
            #expect(record.drawCalls <= budget.maxDrawCalls, "\(record.label): \(record.drawCalls) draw calls")
            #expect(record.drawCalls == record.kinds.count, "\(record.label): one draw call per part")
            #expect(record.vertexCount == record.meshVertices, "\(record.label): the plan counts every mesh vertex")
        }
        // Disc, base and pad vertices are the same on every tier: sceneMismatches checked every plinth, fixed and
        // tray part against counts that do not depend on the tier.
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
            #expect(tier3.kinds == tier0.kinds && tier3.indices == tier0.indices, "\(tier3.label): same parts")
        }
        print("PROBE tier3-ratio \(String(format: "%.3f", largestRatio))")
    }

    @Test func overBudgetStepsDown() throws {
        let entry: Entry = try Self.catalog().entries[0]
        let full: Snapshot = try SceneCompiler.compile(entry.level, stacks: entry.target, tier: 0)
        #expect(full.detailTier == 0)
        let standard: FamilyBudget = try FamilyBudget.round3(.chromaticLogic, tier: 0)
        let tight: FamilyBudget = try FamilyBudget(family: .chromaticLogic, tier: 0,
                                                   maxInstances: standard.maxInstances,
                                                   maxDrawCalls: standard.maxDrawCalls,
                                                   maxVertices: full.vertexCount - 1)
        let stepped: Snapshot = try SceneCompiler.compile(entry.level, stacks: entry.target, tier: 0, budget: tight)
        #expect(stepped.tier == 0)
        #expect(stepped.detailTier == 1, "one vertex over the budget steps down one detail row")
        #expect(stepped.vertexCount <= tight.maxVertices)
        #expect(stepped.vertexCount < full.vertexCount)
        #expect(Self.partKeys(stepped) == Self.partKeys(full), "no part is dropped")
        #expect(stepped.digest != full.digest, "the detail tier is part of the digest")
        for index in 0..<min(stepped.parts.count, full.parts.count) {
            let a: SpireScenePart = stepped.parts[index]
            let b: SpireScenePart = full.parts[index]
            #expect(a.hues == b.hues, "\(a.kind.rawValue) \(a.index): the hues are never reduced")
            if a.kind == .plinth || a.kind == .tray {
                #expect(a.mesh == b.mesh, "\(a.kind.rawValue) \(a.index): the glyphs are never reduced")
            }
        }
        var worst: Double = 0
        let lines: [String] = Self.sceneMismatches(entry.level, stepped, label: "stepped", worst: &worst)
        #expect(lines.isEmpty, "\(lines.prefix(3))")
        let tier1: Snapshot = try SceneCompiler.compile(entry.level, stacks: entry.target, tier: 1)
        #expect(stepped.vertexCount == tier1.vertexCount, "detail row 1 has tier 1's vertex count")
        #expect(stepped.parts == tier1.parts, "detail row 1 gives tier 1's meshes")
    }

    @Test func tooSmallBudgetIsRefused() throws {
        let entry: Entry = try Self.catalog().entries[0]
        let standard: FamilyBudget = try FamilyBudget.round3(.chromaticLogic, tier: 0)
        let tiny: FamilyBudget = try FamilyBudget(family: .chromaticLogic, tier: 0,
                                                  maxInstances: standard.maxInstances,
                                                  maxDrawCalls: standard.maxDrawCalls, maxVertices: 100)
        let refusal: SceneError? = Self.budgetRefusal(entry.level, stacks: entry.target, budget: tiny)
        #expect(refusal?.reasonCode == Self.reasonCode)
        var isBudget: Bool = false
        if case .budget(_, let vertices)? = refusal {
            isBudget = true
            #expect(vertices > 100, "the refusal names the smallest detail's vertex count")
        }
        #expect(isBudget, "\(String(describing: refusal))")
    }

    // MARK: T-R03G0504-009 — well-formed meshes (US3)

    @Test func everyPartIsClosed() {
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800)
        var open: [String] = []
        var parts: Int = 0
        for record in records {
            parts += record.kinds.count
            for line in record.openParts { open.append("\(record.label) \(line)") }
        }
        #expect(open.isEmpty, "\(open.count) open meshes: \(open.prefix(5))")
        print("PROBE scene-closed-parts \(parts)")
    }

    @Test func edgeCaseLevelsAreClosed() throws {
        var open: [String] = []
        var mismatches: [String] = []
        var worst: Double = 0
        var largestTier3: Int = 0
        let tier3: FamilyBudget = try FamilyBudget.round3(.chromaticLogic, tier: 3)
        for (level, stackings) in try Self.edgeCases() {
            var cache: SpireSceneCache = SpireSceneCache(level: level)
            let expected: ([SpirePartKind], [Int]) = Self.expectedParts(level)
            for (which, stacks) in stackings.enumerated() {
                for tier in 0...3 {
                    let label: String = "\(level.id) stacking \(which) tier \(tier)"
                    let snapshot: Snapshot = try cache.snapshot(stacks: stacks, tier: tier)
                    let actual: ([SpirePartKind], [Int]) = Self.actualParts(snapshot)
                    #expect(actual.0 == expected.0 && actual.1 == expected.1, "\(label): parts")
                    let budget: FamilyBudget = try FamilyBudget.round3(.chromaticLogic, tier: tier)
                    #expect(snapshot.vertexCount <= budget.maxVertices, "\(label): \(snapshot.vertexCount) vertices")
                    #expect(snapshot.drawCalls == snapshot.parts.count, "\(label): one draw call per part")
                    #expect(snapshot.detailTier == tier, "\(label): fits its own detail row")
                    open += Self.openParts(snapshot, label: label)
                    mismatches += Self.sceneMismatches(level, snapshot, label: label, worst: &worst)
                    mismatches += Self.hueMismatches(level, snapshot, label: label)
                    if level.id == "cas-edge-largest" && tier == 3 {
                        largestTier3 = max(largestTier3, snapshot.vertexCount)
                    }
                }
            }
        }
        #expect(open.isEmpty, "\(open.prefix(5))")
        #expect(mismatches.isEmpty, "\(mismatches.count): \(mismatches.prefix(5))")
        // The smallest board: one beam of 2 cells, 4 path points (3 segments), hues source, after cell 0, after cell 1.
        let smallest: Level = try Self.smallestLevel()
        let small: Snapshot = try SceneCompiler.compile(smallest, stacks: Self.smallestStacks(), tier: 0)
        #expect(Self.beamPath(smallest, beam: 0).count == 4)
        #expect(Self.part(small, .beam, 0)?.hues == [0, 1, 2])
        #expect(small.parts.count == 4 + 1 + 1, "4 plinths, 1 beam, 1 tray")
        // The largest board: 36 + 12 + 1 = 49 parts within tier 3's budget at its own row.
        let largest: Level = try Self.largestLevel()
        #expect(largest.beams.count == 12)
        #expect(Self.expectedParts(largest).0.count == 49, "36 cells, 12 beams, 1 tray")
        var tall: Int = 0
        for stack in Self.fullStacks(largest).cells where stack.count == 3 { tall += 1 }
        #expect(tall == 36, "every plinth and fixed spire 3 discs high")
        #expect(ColorAlchemySpiresField.trayLeft(largest, stacks: Self.fullStacks(largest)) == [0, 0, 0, 0, 0, 0])
        #expect(largestTier3 > 0 && largestTier3 <= tier3.maxVertices, "\(largestTier3) vertices at tier 3")
        // A rock on a beam's line: the beam passes over its centre above its top and keeps its hue there.
        let rockBoard: Level = try Self.rockLevel()
        let rocky: Snapshot = try SceneCompiler.compile(rockBoard, stacks: Self.rockStacks(), tier: 0)
        #expect(Self.part(rocky, .rock, 1) != nil, "the rock is drawn")
        #expect(Self.part(rocky, .beam, 0)?.hues == [0, 3, 3, 6], "the rock never turns the hue")
        var rockTop: Double = -1
        for p in Self.part(rocky, .rock, 1)?.mesh.positions ?? [] { rockTop = max(rockTop, p.y) }
        #expect(abs(rockTop - 0.34) <= Self.tolerance, "the rock's top")
        #expect(rockTop < 0.20 + 0.20 * 1 - Self.tubeRadius, "the beam at height 1 runs above the rock")
        // Fixed spires: the tip apex 0.02 + 0.30 above the top disc (0.80 for two discs, 0.60 for one).
        let fixedBoard: Level = try Self.fixedLevel()
        let fixedScene: Snapshot = try SceneCompiler.compile(fixedBoard, stacks: fixedBoard.startStacks, tier: 0)
        let apexes: [(Int, Double)] = [(0, 0.80), (3, 0.60)]
        for (cell, apex) in apexes {
            var highest: Double = -1
            for p in Self.part(fixedScene, .fixed, cell)?.mesh.positions ?? [] { highest = max(highest, p.y) }
            #expect(abs(highest - apex) <= Self.tolerance, "fixed \(cell): apex \(highest), expected \(apex)")
        }
        // An exhausted kind keeps its pad.
        let exhausted: Level = try Self.exhaustedLevel()
        let empty: Snapshot = try SceneCompiler.compile(exhausted, stacks: Self.exhaustedStacks(), tier: 0)
        #expect(Self.part(empty, .tray, 0)?.mesh.positions.count == 18 + 48, "kind 0: pad only; kind 1: pad, disc")
        print("PROBE scene-largest-shape-vertices tier3 \(largestTier3)")
    }

    // MARK: T-R03G0504-011 — the same scene everywhere, separate from the truth (US4)

    @Test func digestsArePinned() throws {
        let curriculum: SpireCurriculum = try Self.catalog()
        var seen: Set<String> = []
        for index in Self.pinnedIndices {
            let entry: Entry = curriculum.entries[index]
            let id: String = entry.level.id
            #expect(id == String(format: "cas-%03d", index + 1))
            let snapshot: Snapshot = try SceneCompiler.compile(entry.level, stacks: entry.target, tier: 0)
            let again: Snapshot = try SceneCompiler.compile(entry.level, stacks: entry.target, tier: 0)
            let digest: String = snapshot.digest
            print("PROBE scene-digest \(id) \(digest)")
            #expect(digest.count == 64)
            #expect(snapshot == again, "\(id): compiling twice gives an equal snapshot")
            #expect(digest == again.digest)
            #expect(digest == Self.expectedDigest(snapshot), "\(id): the digest of research D6")
            let framing: OrbitCamera = SphereFraming.authoredCamera(centre: snapshot.boundsCentre,
                                                                    radius: snapshot.boundsRadius)
            #expect(SceneCompiler.camera(snapshot) == framing, "\(id): the camera frames the bounds")
            seen.insert(digest)
            let pinned: String = Self.pinnedDigests[id] ?? "RECORD"
            if pinned != "RECORD" {
                #expect(digest == pinned, "\(id): pinned scene digest")
            }
        }
        #expect(seen.count == Self.pinnedIndices.count, "distinct digests")
    }

    @Test func replayGivesOneDigestPerStep() throws {
        let entry: Entry = try Self.catalog().entries[20]
        #expect(entry.level.id == "cas-021")
        var passes: [[String]] = []
        for _ in 0..<2 {
            var stacks: SpireStacks = entry.level.startStacks
            var digests: [String] = []
            for move in entry.moves {
                guard let next = ColorAlchemySpiresField.apply(move, to: stacks, in: entry.level) else {
                    Issue.record("cas-021 move \(move) refused")
                    break
                }
                stacks = next
                let snapshot: Snapshot = try SceneCompiler.compile(entry.level, stacks: stacks, tier: 0)
                digests.append(snapshot.digest)
            }
            #expect(stacks == entry.target, "cas-021's witness reaches its target")
            passes.append(digests)
        }
        #expect(passes[0].count == entry.moves.count, "one digest per step")
        #expect(passes[0] == passes[1], "the replay gives the same digest list twice")
        print("PROBE scene-replay-steps \(passes[0].count)")
    }

    @Test func compilingLeavesThePlayStateUnchanged() throws {
        let entry: Entry = try Self.catalog().entries[0]
        var play: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: entry.level)
        if let move = entry.moves.first {
            switch move {
            case let .place(cell, kind):
                _ = play.apply(.place(cell: cell, kind: kind, tick: 1))
            case let .lift(cell):
                _ = play.apply(.lift(cell: cell, tick: 1))
            }
        }
        let before: ColorAlchemySpiresState = play.state
        let fingerprint: String = play.state.fingerprint
        let levelFingerprint: String = play.level.fingerprint
        for tier in 0...3 {
            _ = try SceneCompiler.compile(play.level, stacks: play.state.stacks, tier: tier)
        }
        var cache: SpireSceneCache = SpireSceneCache(level: play.level)
        _ = try cache.snapshot(stacks: play.state.stacks, tier: 0)
        _ = try cache.snapshot(stacks: entry.target, tier: 0)
        _ = Self.compileRefusal(play.level, stacks: play.state.stacks, tier: 4)
        #expect(play.state == before, "the state is unchanged")
        #expect(play.state.fingerprint == fingerprint, "the state fingerprint is unchanged")
        #expect(play.level == entry.level, "the level is unchanged")
        #expect(play.level.fingerprint == levelFingerprint, "the level fingerprint is unchanged")
    }

    @Test func cacheEqualsCompileAndReuses() throws {
        let curriculum: SpireCurriculum = try Self.catalog()
        // cas-021, or the first later level whose witness has at least 3 moves.
        var chosen: Entry? = nil
        for entry in curriculum.entries where entry.index >= 20 && entry.moves.count >= 3 {
            chosen = entry
            break
        }
        guard let entry = chosen else {
            Issue.record("no curriculum level from cas-021 on has a witness of 3 or more moves")
            return
        }
        let level: Level = entry.level
        var plinths: [Int] = []
        for cell in 0..<level.cells.count where level.cells[cell].kind == .plinth { plinths.append(cell) }
        // The build keys of the data model: a plinth per (row, cell, stack), the tray per (row, tray left).
        var plinthKeys: Set<String> = []
        var trayKeys: Set<String> = []
        func note(_ stacks: SpireStacks, row: Int) {
            for cell in plinths { plinthKeys.insert("\(row) \(cell) \(stacks.cells[cell])") }
            trayKeys.insert("\(row) \(ColorAlchemySpiresField.trayLeft(level, stacks: stacks))")
        }
        var cache: SpireSceneCache = SpireSceneCache(level: level)
        var stacks: SpireStacks = level.startStacks
        let first: Snapshot = try cache.snapshot(stacks: stacks, tier: 0)
        note(stacks, row: 0)
        let compiledFirst: Snapshot = try SceneCompiler.compile(level, stacks: stacks, tier: 0)
        #expect(first == compiledFirst, "the cache equals compile")
        #expect(cache.levelBuilds == 1, "one level build for row 0")
        #expect(cache.plinthBuilds == plinths.count, "one part per plinth")
        #expect(cache.trayBuilds == 1, "one tray")
        let again: Snapshot = try cache.snapshot(stacks: stacks, tier: 0)
        #expect(again == first)
        #expect(cache.levelBuilds == 1 && cache.plinthBuilds == plinths.count && cache.trayBuilds == 1,
                "a repeat builds nothing")
        var previous: Snapshot = first
        for change in 0..<3 {
            let move: SpireMove = entry.moves[change]
            guard let next = ColorAlchemySpiresField.apply(move, to: stacks, in: level) else {
                Issue.record("\(level.id) move \(change) refused")
                return
            }
            stacks = next
            note(stacks, row: 0)
            let cached: Snapshot = try cache.snapshot(stacks: stacks, tier: 0)
            let compiled: Snapshot = try SceneCompiler.compile(level, stacks: stacks, tier: 0)
            #expect(cached == compiled, "change \(change): the cache equals compile")
            #expect(cached.digest == compiled.digest)
            #expect(cache.levelBuilds == 1, "change \(change): the level parts are reused")
            #expect(cache.plinthBuilds == plinthKeys.count, "change \(change): only the changed plinth is rebuilt")
            #expect(cache.trayBuilds == trayKeys.count, "change \(change): the tray follows the tray left")
            for index in 0..<min(previous.parts.count, cached.parts.count) {
                let old: SpireScenePart = previous.parts[index]
                let new: SpireScenePart = cached.parts[index]
                let name: String = "change \(change): \(old.kind.rawValue) \(old.index)"
                switch old.kind {
                case .plinth:
                    let moved: Bool = previous.stacks.cells[old.index] != stacks.cells[old.index]
                    #expect((old.mesh != new.mesh) == moved, "\(name) changes only with its stack")
                case .rock, .fixed, .beam:
                    #expect(old.mesh == new.mesh, "\(name) keeps its mesh")
                case .tray:
                    break
                }
            }
            previous = cached
        }
        // Back to the start stacks: everything is cached already.
        let plinthCount: Int = cache.plinthBuilds
        let trayCount: Int = cache.trayBuilds
        let back: Snapshot = try cache.snapshot(stacks: level.startStacks, tier: 0)
        #expect(back == first, "back at the start stacks")
        #expect(cache.plinthBuilds == plinthCount && cache.trayBuilds == trayCount, "stacks seen before are reused")
        // Each further row builds its level parts once.
        for tier in 1...3 {
            note(entry.target, row: tier)
            let cached: Snapshot = try cache.snapshot(stacks: entry.target, tier: tier)
            let compiled: Snapshot = try SceneCompiler.compile(level, stacks: entry.target, tier: tier)
            #expect(cached == compiled, "tier \(tier): the cache equals compile")
            #expect(cache.levelBuilds == 1 + tier, "tier \(tier): one level build per row")
            #expect(cache.plinthBuilds == plinthKeys.count && cache.trayBuilds == trayKeys.count,
                    "tier \(tier): plinths and tray per row")
        }
        print("PROBE scene-cache \(level.id) levelBuilds \(cache.levelBuilds) plinthBuilds \(cache.plinthBuilds) "
              + "trayBuilds \(cache.trayBuilds)")
    }

    @Test func refusals() throws {
        let level: Level = try Self.refusalLevel()
        let good: SpireStacks = level.startStacks
        struct Case {
            let label: String
            let cells: [[Int]]
            let tier: Int
            let expected: ColorAlchemySpiresSceneError
        }
        // Start: [] [] rock [2]fixed [] [].
        let cases: [Case] = [
            Case(label: "tier -1", cells: good.cells, tier: -1, expected: .tier(-1)),
            Case(label: "tier 4", cells: good.cells, tier: 4, expected: .tier(4)),
            Case(label: "tier before stacks", cells: [[], []], tier: 4, expected: .tier(4)),
            Case(label: "too few cells", cells: [[], [], [], [2], []], tier: 0,
                 expected: .stacks(cell: -1, reason: "count")),
            Case(label: "too many cells", cells: [[], [], [], [2], [], [], []], tier: 0,
                 expected: .stacks(cell: -1, reason: "count")),
            Case(label: "count before cells", cells: [[0, 0, 0, 0], [], [1], [2], []], tier: 0,
                 expected: .stacks(cell: -1, reason: "count")),
            Case(label: "disc on a rock", cells: [[], [], [0], [2], [], []], tier: 0,
                 expected: .stacks(cell: 2, reason: "rock")),
            Case(label: "changed fixed spire", cells: [[], [], [], [1], [], []], tier: 0,
                 expected: .stacks(cell: 3, reason: "fixed")),
            Case(label: "emptied fixed spire", cells: [[], [], [], [], [], []], tier: 0,
                 expected: .stacks(cell: 3, reason: "fixed")),
            Case(label: "fixed before height", cells: [[], [], [], [2, 0, 0, 0], [], []], tier: 0,
                 expected: .stacks(cell: 3, reason: "fixed")),
            Case(label: "stack above the heights", cells: [[0, 1, 0, 1], [], [], [2], [], []], tier: 0,
                 expected: .stacks(cell: 0, reason: "height")),
            Case(label: "height before kind", cells: [[], [0, 1, 2, 3], [], [2], [], []], tier: 0,
                 expected: .stacks(cell: 1, reason: "height")),
            Case(label: "kind outside the tray", cells: [[], [], [], [2], [3], []], tier: 0,
                 expected: .stacks(cell: 4, reason: "kind")),
            Case(label: "negative kind", cells: [[], [], [], [2], [], [-1]], tier: 0,
                 expected: .stacks(cell: 5, reason: "kind")),
            Case(label: "cells in order", cells: [[0, 0, 0, 0], [], [1], [2], [], []], tier: 0,
                 expected: .stacks(cell: 0, reason: "height")),
            Case(label: "rock before a later kind", cells: [[], [], [1], [2], [], [7]], tier: 0,
                 expected: .stacks(cell: 2, reason: "rock")),
            // Beyond research D7 the compiler also refuses an overdrawn tray kind, after every cell check.
            Case(label: "overdrawn tray kind", cells: [[2], [2], [], [2], [], []], tier: 0,
                 expected: .stacks(cell: -1, reason: "tray")),
            Case(label: "cells before the tray", cells: [[2], [2], [], [2], [5], []], tier: 0,
                 expected: .stacks(cell: 4, reason: "kind")),
        ]
        for check in cases {
            let stacks: SpireStacks = SpireStacks(cells: check.cells)
            let refusal: SceneError? = Self.compileRefusal(level, stacks: stacks, tier: check.tier)
            let cached: SceneError? = Self.cacheRefusal(level, stacks: stacks, tier: check.tier)
            #expect(refusal == check.expected, "\(check.label): \(String(describing: refusal))")
            #expect(refusal?.reasonCode == Self.reasonCode, "\(check.label): reason code")
            #expect(cached == refusal, "\(check.label): the cache refuses the same way")
            #expect(cached?.reasonCode == Self.reasonCode, "\(check.label): cache reason code")
        }
        #expect(cases.count >= 7)
        let accepted: SceneError? = Self.compileRefusal(level, stacks: good, tier: 0)
        #expect(accepted == nil, "the start stacks compile: \(String(describing: accepted))")
    }

    @Test func probeCompileTimeOfTheLargestLevel() throws {
        let curriculum: SpireCurriculum = try Self.catalog()
        var largestIndex: Int = 0
        var largestVertices: Int = -1
        for record in Self.sweep where record.tier == 0 && record.failure == nil {
            if record.vertexCount > largestVertices {
                largestVertices = record.vertexCount
                largestIndex = record.entryIndex
            }
        }
        let entry: Entry = curriculum.entries[largestIndex]
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let snapshot: Snapshot = try SceneCompiler.compile(entry.level, stacks: entry.target, tier: 0)
        let elapsed: Duration = clock.now - started
        let milliseconds: Double = (Double(elapsed.components.seconds)
            + Double(elapsed.components.attoseconds) / 1e18) * 1_000
        print("PROBE scene-compile-ms \(entry.level.id) \(String(format: "%.3f", milliseconds)) "
              + "vertices \(snapshot.vertexCount)")
        #expect(snapshot.parts.count == Self.expectedParts(entry.level).0.count)
    }
}
