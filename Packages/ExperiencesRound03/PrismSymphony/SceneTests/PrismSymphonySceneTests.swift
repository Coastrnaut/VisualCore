// PrismSymphonySceneTests — feature R03-G03-04 T-R03G0304-006, 008, 010 and 012 (agent D) (FR-R03G0304-001 … 010,
// 012; SC-R03G0304-001 … 005, 007, 008; spec US1 … US4, edge cases, counterexamples 1 … 3; research D1 … D5;
// contracts/scene.md). The 100 curriculum levels are loaded once (`PrismCurriculum.load()`), and the 800 scenes
// (100 levels × start and target setting × tiers 0 … 3) are compiled once per process, in parallel, one
// `PrismSceneCache` per level, into a shared static of compact records (kinds, indices, roles, vertex and draw-call
// totals, detail tier, closure problems) that the count, budget, closure and timing tests reuse.
//
// Checked independently of the compiler: the layout of research D1 recomputed here (gaps, widths, columns X_j,
// occurrence centres, position segments and midpoints) equals `PrismSceneLayout`, and for every junction j and voice v
// the occurrences of path indices 0 ..< k_v lie left of X_j and the rest right of it; every voice tube is a capped tube
// of radius 0.06 whose ring centroids at sample index c · samples are exactly the control points (start, wave points at
// z = +0.3 / −0.3 on even / odd spans, prism centres, end) within 1e-9, and whose centre line crosses every junction
// column within 1.35 of (X_j, 0, 0); every ring is a closed tube of radius 0.05 through (X_j, 1.4 cos θ, 1.4 sin θ);
// every prism part is its polygons (6n vertices each, centroid 0.08 ÷ n from the occurrence towards the key vertex, key
// vertex (radius 0.36) at the turn 2π i ÷ n, n distinct flat side normals, ±x caps) and its capped bridges of radius
// 0.03 (A–B, B–C, inset 0.1); the link part is one capped tube of radius 0.025 per pair between the two segment
// midpoints (inset 0.06; an A–C link bent through its middle lifted by 0.2 in z); the bounding sphere is the box
// midpoint and the largest distance from it. Budgets: every scene fits `FamilyBudget.round3(.chromaticLogic, tier:)`
// with one draw call per part, tier 3 at most 60 % of tier 0 (`PROBE tier3-ratio`); an internal budget one vertex below
// the tier-0 count steps down one detail row, 100 vertices are refused with `.budget`. Every part validates closed,
// also on six hand-built edge levels (no shared prism; a prism on all three paths; a first junction at (0, 0, 0); two
// junctions sharing a position; 32 pairs; the largest shape). Five digests are pinned ("RECORD" until two host runs
// agree; `PROBE scene-digest <id> <hex>`); ps-021's turns give the same digest list twice; compiling leaves the play
// fingerprint unchanged; the cache equals `compile` and rebuilds one prism per fresh index; ≥ 6 refusals carry
// "r3-g03.scene" in the order tier, settings; `PROBE scene-compile-ms` for the curriculum level with the most tier-0
// vertices (printed only, never asserted).
//
// Layout facts this file relies on (shared code, read 2026-12-03): `MeshShapes.tube` lays out (points [+ 1 when
// closed]) rings of (sides + 1) vertices, the last of each ring repeating its first, ring i around point i, then for a
// capped open tube two end fans of (sides + 1) vertices; sides are clamped to 3 … 256. `MeshShapes.extrusion` with
// caps gives 4n side vertices (edge k: p(−h), q(−h), q(+h), p(+h), normal (e.y, −e.x, 0)) then n top and n bottom cap
// vertices, outline order kept for a counter-clockwise outline. `Mesh.merged` concatenates in order.
// Explicit types, plain loops, no time assertion.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import PrismSymphonyCore
@testable import PrismSymphonyScene

@Suite struct PrismSymphonySceneTests {
    typealias SceneCompiler = PrismSymphonySceneCompiler
    typealias Level = PrismSymphonyLevel
    typealias Snapshot = PrismSceneSnapshot
    typealias SceneError = PrismSymphonySceneError
    typealias Entry = PrismCurriculumEntry

    /// The scene reason code of every refusal.
    static let reasonCode: String = "r3-g03.scene"
    /// The pinned scene digests of ps-001, ps-021, ps-041, ps-061 and ps-081 at the target setting, tier 0
    /// ("RECORD" until two host runs agree; T-R03G0304-014 pins them).
    static let pinnedDigests: [String: String] = [
        "ps-001": "ce2b33294856e7615f17b1f0fcb12f1545ea7ed4dced67aa193dade69e605402",
        "ps-021": "e2a8543ee652c09c6b9ef0876af479288bcc9dcba9d31fc01ebc2d3138e41246",
        "ps-041": "2c482f181c838c55c10f3f321697886cf852769a37f97fb44e860eff5157bbdc",
        "ps-061": "4897718510e761119c718fa871f50ebbe91154fd9dfd34a73732a954bf9249b3",
        "ps-081": "f5e6f71352f2948fac33fcbe21f07dd64eddebdafa4ea1a81f80cf0da490b221",
    ]
    /// The catalog indices of the pinned levels.
    static let pinnedIndices: [Int] = [0, 20, 40, 60, 80]
    /// The comparison tolerance of positions, 1e-9 world units (SC-004).
    static let tolerance: Double = 1e-9
    /// Lane heights of voices A, B and C (clarification 1).
    static let lanes: [Double] = [1, 0, -1]
    /// The prism pitch (clarification 1).
    static let pitch: Double = 0.8
    /// The largest centre-line distance from a ring's axis at its column: 1.4 − 0.05 (FR-003).
    static let ringClearance: Double = 1.35

    // MARK: Shared catalog and sweep

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PrismCurriculum, PrismCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<PrismCurriculum, PrismCurriculumError> {
        do {
            return .success(try PrismCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum, or its load error.
    static func catalog() throws -> PrismCurriculum {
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
        /// The level's prism, junction and listed-pair counts.
        let prisms: Int
        let junctions: Int
        let pairs: Int
        /// The compile error, or nil.
        let failure: String?
        /// The part kinds and indices in order.
        let kinds: [PrismPartKind]
        let indices: [Int]
        /// Whether every part's colour role matches its kind and index.
        let rolesMatch: Bool
        /// The snapshot's totals and detail tier.
        let vertexCount: Int
        let drawCalls: Int
        let detailTier: Int
        /// The summed vertex count of the part meshes.
        let meshVertices: Int
        /// The parts whose mesh does not validate closed, with the first problem.
        let openParts: [String]
        /// Whether the snapshot echoes its inputs (fingerprint, settings, tier); the digest is not read here.
        let echoesInputs: Bool
    }

    /// The 800 scenes, compiled once per process (catalog order; start then target; tiers 0 … 3).
    static let sweep: [SceneRecord] = buildSweep()

    /// Compiles the 800 scenes into records, one job per level spread over the cores. Each job uses one
    /// `PrismSceneCache` for its 8 scenes (`cacheEqualsCompileAndReuses` proves a cache snapshot equals `compile`), so
    /// the level-only meshes are built and checked once per detail row; the records keep the input order. Empty when
    /// the catalog does not load.
    static func buildSweep() -> [SceneRecord] {
        guard let curriculum = try? loaded.get() else { return [] }
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let entries: [Entry] = curriculum.entries
        let box: RecordBox = RecordBox(count: entries.count * 8)
        DispatchQueue.concurrentPerform(iterations: entries.count) { (index: Int) in
            let level: Level = entries[index].level
            let fingerprint: String = level.fingerprint
            var cache: PrismSceneCache = PrismSceneCache(level: level)
            var checked: Set<String> = []
            let target: PrismSettings = entries[index].target
            let settings: [(String, PrismSettings)] = [("start", level.startSettings), ("target", target)]
            for (offset, setting) in settings.enumerated() {
                for tier in 0...3 {
                    let label: String = "\(level.id) \(setting.0) tier \(tier)"
                    box.set(index * 8 + offset * 4 + tier,
                            record(level, fingerprint: fingerprint, entryIndex: index, settings: setting.1,
                                   tier: tier, label: label, cache: &cache, checked: &checked))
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
    static func record(_ level: Level, fingerprint: String, entryIndex: Int, settings: PrismSettings, tier: Int,
                       label: String, cache: inout PrismSceneCache, checked: inout Set<String>) -> SceneRecord {
        let snapshot: Snapshot
        do {
            snapshot = try cache.snapshot(settings: settings, tier: tier)
        } catch {
            return SceneRecord(label: label, entryIndex: entryIndex, tier: tier, prisms: level.prisms.count,
                               junctions: level.junctions.count, pairs: level.neighbours.count,
                               failure: "\(error)", kinds: [], indices: [], rolesMatch: false, vertexCount: 0,
                               drawCalls: 0, detailTier: -1, meshVertices: 0, openParts: [], echoesInputs: false)
        }
        var kinds: [PrismPartKind] = []
        var indices: [Int] = []
        var rolesMatch: Bool = true
        var meshVertices: Int = 0
        var openParts: [String] = []
        for part in snapshot.parts {
            kinds.append(part.kind)
            indices.append(part.index)
            if part.role != expectedRole(part.kind, index: part.index) { rolesMatch = false }
            meshVertices += part.mesh.positions.count
            // The compiler refuses any mesh that does not validate closed; the test checks again independently, once
            // per distinct mesh: level-only parts once per detail row, a prism once per (row, index).
            var key: String = "\(part.kind.rawValue) \(part.index) row \(snapshot.detailTier)"
            if part.kind == .prism, part.index < settings.indices.count {
                key += " index \(settings.indices[part.index])"
            }
            if checked.contains(key) { continue }
            checked.insert(key)
            if let problem = closureProblem(part.mesh) {
                openParts.append("\(part.kind.rawValue) \(part.index): \(problem)")
            }
        }
        let echoes: Bool = snapshot.levelFingerprint == fingerprint && snapshot.settings == settings
            && snapshot.tier == tier
        return SceneRecord(label: label, entryIndex: entryIndex, tier: tier, prisms: level.prisms.count,
                           junctions: level.junctions.count, pairs: level.neighbours.count, failure: nil,
                           kinds: kinds, indices: indices, rolesMatch: rolesMatch,
                           vertexCount: snapshot.vertexCount, drawCalls: snapshot.drawCalls,
                           detailTier: snapshot.detailTier, meshVertices: meshVertices, openParts: openParts,
                           echoesInputs: echoes)
    }

    // MARK: Helpers

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.3f", value)
    }

    /// The colour role of part `index` of `kind`: voices A, B, C by index, then prism, ring and link.
    static func expectedRole(_ kind: PrismPartKind, index: Int) -> PrismColorRole {
        switch kind {
        case .voice:
            if index == 0 { return .voiceA }
            return index == 1 ? .voiceB : .voiceC
        case .prism: return .prism
        case .ring: return .ring
        case .links: return .link
        }
    }

    /// The expected kinds and indices: 3 voices, `prisms` prisms, `junctions` rings, one link part iff pairs > 0.
    static func expectedParts(prisms: Int, junctions: Int, pairs: Int) -> ([PrismPartKind], [Int]) {
        var kinds: [PrismPartKind] = []
        var indices: [Int] = []
        let counts: [(PrismPartKind, Int)] = [(.voice, 3), (.prism, prisms), (.ring, junctions),
                                              (.links, pairs > 0 ? 1 : 0)]
        for (kind, count) in counts {
            for index in 0..<count {
                kinds.append(kind)
                indices.append(index)
            }
        }
        return (kinds, indices)
    }

    /// The expected kinds and indices of `level`.
    static func expectedParts(_ level: Level) -> ([PrismPartKind], [Int]) {
        expectedParts(prisms: level.prisms.count, junctions: level.junctions.count, pairs: level.neighbours.count)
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

    /// The part of `kind` and `index` in `snapshot`, or nil.
    static func part(_ snapshot: Snapshot, _ kind: PrismPartKind, _ index: Int) -> PrismScenePart? {
        for candidate in snapshot.parts where candidate.kind == kind && candidate.index == index {
            return candidate
        }
        return nil
    }

    /// The (kind, index) pairs of `snapshot` as "kind index" strings.
    static func partKeys(_ snapshot: Snapshot) -> [String] {
        var keys: [String] = []
        for part in snapshot.parts { keys.append("\(part.kind.rawValue) \(part.index)") }
        return keys
    }

    /// The sides `MeshShapes.tube` uses for `sides` (clamped to 3 … 256).
    static func clampedSides(_ sides: Int) -> Int {
        min(max(sides, 3), 256)
    }

    /// The first curriculum entry of each band 0 … 4, in band order.
    static func firstOfEachBand(_ curriculum: PrismCurriculum) -> [Entry] {
        var result: [Entry] = []
        var seen: Set<Int> = []
        for entry in curriculum.entries where !seen.contains(entry.band) {
            seen.insert(entry.band)
            result.append(entry)
        }
        return result
    }

    /// Whether `a` and `b` agree within `tol` in every coordinate.
    static func near(_ a: Vec3, _ b: Vec3, _ tol: Double = PrismSymphonySceneTests.tolerance) -> Bool {
        abs(a.x - b.x) <= tol && abs(a.y - b.y) <= tol && abs(a.z - b.z) <= tol
    }

    /// The distance of `p` from the x axis through (·, 0, 0).
    static func axisDistance(_ p: Vec3) -> Double {
        (p.y * p.y + p.z * p.z).squareRoot()
    }

    // MARK: Expected layout (research D1, recomputed independently)

    /// The layout of clarification 1 computed here from the level alone.
    struct ExpectedLayout {
        /// X_0 … X_{J−1}.
        let columns: [Double]
        /// Per voice, per path index, the occurrence centre.
        let centres: [[Vec3]]
        /// −0.4 and X_{J−1} + 0.4.
        let startX: Double
        let endX: Double
        /// Per voice, per path index, the gap (the number of junctions with k_v < k).
        let gaps: [[Int]]

        /// The lane segment of position (voice, k): from occurrence k (the start for k = 0) to occurrence k + 1
        /// (the end for k = path length).
        func segment(voice: Int, k: Int) -> (x0: Double, x1: Double) {
            let row: [Vec3] = centres[voice]
            let x0: Double = k == 0 ? startX : row[k - 1].x
            let x1: Double = k == row.count ? endX : row[k].x
            return (x0, x1)
        }

        /// The midpoint of the lane segment of (voice, k), on the voice's lane at z = 0.
        func midpoint(voice: Int, k: Int) -> Vec3 {
            let span: (x0: Double, x1: Double) = segment(voice: voice, k: k)
            return Vec3((span.x0 + span.x1) / 2, PrismSymphonySceneTests.lanes[voice], 0)
        }
    }

    /// Computes the layout: gap g of voice v holds its prisms k with #{j : k_v(j) < k} = g; gap width
    /// (m_g + 1) · 0.8, m_g the largest per-voice count; X_{−1} = 0; voice v's m prisms in gap g sit at
    /// X_{g−1} + width · i ÷ (m + 1), i = 1 … m, on lane y_v at z = 0.
    static func expectedLayout(_ level: Level) -> ExpectedLayout {
        let junctionCount: Int = level.junctions.count
        var gaps: [[Int]] = []
        var counts: [[Int]] = [[Int]](repeating: [0, 0, 0], count: junctionCount)
        for v in 0..<3 {
            var row: [Int] = []
            for i in 0..<level.voices[v].path.count {
                let k: Int = i + 1
                var g: Int = 0
                for junction in level.junctions where junction.at[v] < k { g += 1 }
                row.append(g)
                if g < junctionCount { counts[g][v] += 1 }
            }
            gaps.append(row)
        }
        var columns: [Double] = []
        var lefts: [Double] = []
        var widths: [Double] = []
        var previous: Double = 0
        for g in 0..<junctionCount {
            let m: Int = max(counts[g][0], counts[g][1], counts[g][2])
            let width: Double = Double(m + 1) * pitch
            lefts.append(previous)
            widths.append(width)
            previous += width
            columns.append(previous)
        }
        var centres: [[Vec3]] = []
        for v in 0..<3 {
            var row: [Vec3] = []
            var placed: [Int] = [Int](repeating: 0, count: junctionCount)
            for i in 0..<gaps[v].count {
                let g: Int = min(gaps[v][i], junctionCount - 1)
                placed[g] += 1
                let m: Int = counts[g][v]
                let x: Double = lefts[g] + widths[g] * Double(placed[g]) / Double(m + 1)
                row.append(Vec3(x, lanes[v], 0))
            }
            centres.append(row)
        }
        let last: Double = columns.last ?? 0
        return ExpectedLayout(columns: columns, centres: centres, startX: -0.4, endX: last + 0.4, gaps: gaps)
    }

    /// The layout mismatches of `level`: `PrismSceneLayout` against the recomputed layout (columns, centres, ends,
    /// segments, midpoints), columns strictly increasing, and the side rule of every junction and voice.
    static func layoutMismatches(_ level: Level) -> [String] {
        let label: String = level.id
        let expected: ExpectedLayout = expectedLayout(level)
        let layout: PrismSceneLayout = PrismSceneLayout(level: level)
        var lines: [String] = []
        if layout.columns.count != expected.columns.count {
            return ["\(label): \(layout.columns.count) columns, expected \(expected.columns.count)"]
        }
        for j in 0..<expected.columns.count where abs(layout.columns[j] - expected.columns[j]) > tolerance {
            lines.append("\(label): column \(j) at \(layout.columns[j]), expected \(expected.columns[j])")
        }
        for j in 1..<max(layout.columns.count, 1) where layout.columns[j] <= layout.columns[j - 1] {
            lines.append("\(label): column \(j) does not increase")
        }
        if abs(layout.startX - expected.startX) > tolerance || abs(layout.endX - expected.endX) > tolerance {
            lines.append("\(label): ends \(layout.startX) … \(layout.endX)")
        }
        guard layout.centres.count == 3 else { return lines + ["\(label): \(layout.centres.count) voice rows"] }
        for v in 0..<3 {
            let path: [Int] = level.voices[v].path
            guard layout.centres[v].count == path.count else {
                lines.append("\(label): voice \(v) has \(layout.centres[v].count) centres")
                continue
            }
            for i in 0..<path.count where !near(layout.centres[v][i], expected.centres[v][i]) {
                lines.append("\(label): voice \(v) index \(i) at \(layout.centres[v][i])")
            }
            for k in 0...path.count {
                let position: VoicePosition = VoicePosition(voice: v, k: k)
                let span: (x0: Double, x1: Double) = layout.segment(position)
                let want: (x0: Double, x1: Double) = expected.segment(voice: v, k: k)
                if abs(span.x0 - want.x0) > tolerance || abs(span.x1 - want.x1) > tolerance {
                    lines.append("\(label): segment (\(v), \(k)) \(span.x0) … \(span.x1)")
                }
                if !near(layout.midpoint(position), expected.midpoint(voice: v, k: k)) {
                    lines.append("\(label): midpoint (\(v), \(k)) \(layout.midpoint(position))")
                }
            }
            // Side rule (FR-002): occurrences 1 … k_v left of X_j, the rest right; the segment of (v, k_v) spans X_j.
            for j in 0..<level.junctions.count {
                let column: Double = layout.columns[j]
                let k: Int = level.junctions[j].at[v]
                for i in 0..<path.count {
                    let x: Double = layout.centres[v][i].x
                    let left: Bool = i < k
                    if left && !(x < column) { lines.append("\(label): voice \(v) index \(i) not left of X_\(j)") }
                    if !left && !(x > column) {
                        lines.append("\(label): voice \(v) index \(i) not right of X_\(j)")
                    }
                }
                let span: (x0: Double, x1: Double) = layout.segment(VoicePosition(voice: v, k: k))
                if !(span.x0 < column && column < span.x1) {
                    lines.append("\(label): segment (\(v), \(k)) does not span X_\(j)")
                }
            }
        }
        return lines
    }

    // MARK: Tube geometry

    /// The ring centroids of `rings` consecutive tube rings of (sides + 1) vertices starting at vertex `start`, and the
    /// largest deviation of a ring vertex's distance from its centroid from `radius`.
    static func ringCentres(_ positions: [Vec3], from start: Int, rings: Int, sides: Int,
                            radius: Double) -> (centres: [Vec3], radiusError: Double) {
        var centres: [Vec3] = []
        var worst: Double = 0
        let stride: Int = sides + 1
        for r in 0..<rings {
            var sum: Vec3 = .zero
            for k in 0..<sides { sum += positions[start + r * stride + k] }
            let centre: Vec3 = sum / Double(sides)
            centres.append(centre)
            for k in 0..<sides {
                let distance: Double = (positions[start + r * stride + k] - centre).length
                worst = max(worst, abs(distance - radius))
            }
        }
        return (centres, worst)
    }

    /// The segment from `a` to `b` shortened by `amount` at both ends (plan amendment I3), recomputed here.
    static func inset(_ a: Vec3, _ b: Vec3, by amount: Double) -> (Vec3, Vec3) {
        let d: Vec3 = b - a
        let unit: Vec3 = d / (d.x * d.x + d.y * d.y + d.z * d.z).squareRoot()
        return (a + unit * amount, b - unit * amount)
    }

    /// Checks a capped two-point tube of `radius` with `sides` sides from `a` to `b` at vertex `start` of `positions`
    /// (2 rings, then 2 end fans: 4 (sides + 1) vertices). Returns the first mismatch, or nil.
    static func segmentTubeMismatch(_ positions: [Vec3], from start: Int, sides: Int, radius: Double, a: Vec3,
                                    b: Vec3) -> String? {
        let rings: (centres: [Vec3], radiusError: Double) = ringCentres(positions, from: start, rings: 2,
                                                                        sides: sides, radius: radius)
        if rings.radiusError > tolerance { return "radius off by \(rings.radiusError)" }
        if !near(rings.centres[0], a) { return "starts at \(rings.centres[0]), expected \(a)" }
        if !near(rings.centres[1], b) { return "ends at \(rings.centres[1]), expected \(b)" }
        return nil
    }

    /// The control points of voice `v`'s spline: start, each prism centre, end, with a wave point between each two
    /// consecutive ones at their midpoint lifted to z = +0.3 on even spans and −0.3 on odd spans (research D2).
    static func controlPoints(_ layout: ExpectedLayout, voice v: Int) -> [Vec3] {
        var main: [Vec3] = [Vec3(layout.startX, lanes[v], 0)]
        main += layout.centres[v]
        main.append(Vec3(layout.endX, lanes[v], 0))
        var points: [Vec3] = []
        for s in 0..<main.count {
            points.append(main[s])
            if s + 1 < main.count {
                let lift: Double = s % 2 == 0 ? 0.3 : -0.3
                points.append(Vec3((main[s].x + main[s + 1].x) / 2, (main[s].y + main[s + 1].y) / 2, lift))
            }
        }
        return points
    }

    /// The voice-tube mismatches of `snapshot`: each voice is a capped tube of radius 0.06 whose centre line is the
    /// fixed samples of its spline (control point c at sample c · samples, within 1e-9), and whose centre line crosses
    /// every junction column within 1.35 of (X_j, 0, 0). `worst` gathers the largest such distance.
    static func voiceMismatches(_ level: Level, _ snapshot: Snapshot, label: String,
                                worst: inout Double) -> [String] {
        let layout: ExpectedLayout = expectedLayout(level)
        let detail: PrismSceneDetail = PrismSceneDetail.table[snapshot.detailTier]
        let sides: Int = clampedSides(detail.voiceSides)
        let samples: Int = detail.samples
        var lines: [String] = []
        for v in 0..<3 {
            let name: String = "\(label) voice \(v)"
            guard let tube = part(snapshot, .voice, v) else {
                lines.append("\(name): missing")
                continue
            }
            let controls: [Vec3] = controlPoints(layout, voice: v)
            let points: Int = (controls.count - 1) * samples + 1
            let expected: Int = (points + 2) * (sides + 1)
            guard tube.mesh.positions.count == expected else {
                lines.append("\(name): \(tube.mesh.positions.count) vertices, expected \(expected)")
                continue
            }
            let rings: (centres: [Vec3], radiusError: Double) = ringCentres(tube.mesh.positions, from: 0,
                                                                            rings: points, sides: sides,
                                                                            radius: 0.06)
            if rings.radiusError > tolerance { lines.append("\(name): radius off by \(rings.radiusError)") }
            for c in 0..<controls.count where !near(rings.centres[c * samples], controls[c]) {
                lines.append("\(name): control \(c) at \(rings.centres[c * samples]), expected \(controls[c])")
            }
            for j in 0..<layout.columns.count {
                let column: Double = layout.columns[j]
                var crossings: Int = 0
                for q in 1..<rings.centres.count {
                    let a: Vec3 = rings.centres[q - 1]
                    let b: Vec3 = rings.centres[q]
                    guard (a.x - column) * (b.x - column) <= 0, a.x != b.x else { continue }
                    let t: Double = (column - a.x) / (b.x - a.x)
                    let crossing: Vec3 = Vec3(column, a.y + (b.y - a.y) * t, a.z + (b.z - a.z) * t)
                    let distance: Double = max(axisDistance(crossing), axisDistance(a), axisDistance(b))
                    worst = max(worst, distance)
                    if distance > ringClearance { lines.append("\(name): \(distance) from ring \(j)'s axis") }
                    crossings += 1
                }
                if crossings == 0 { lines.append("\(name): never crosses column \(j)") }
            }
        }
        return lines
    }

    /// The ring mismatches of `snapshot`: ring j is a closed tube of radius 0.05 through (X_j, 1.4 cos θ, 1.4 sin θ),
    /// θ = 2πk ÷ ring segments, the seam ring repeating point 0.
    static func ringMismatches(_ level: Level, _ snapshot: Snapshot, label: String) -> [String] {
        let layout: ExpectedLayout = expectedLayout(level)
        let detail: PrismSceneDetail = PrismSceneDetail.table[snapshot.detailTier]
        let sides: Int = clampedSides(detail.ringSides)
        let segments: Int = detail.ringSegments
        var lines: [String] = []
        for j in 0..<level.junctions.count {
            let name: String = "\(label) ring \(j)"
            guard let ring = part(snapshot, .ring, j) else {
                lines.append("\(name): missing")
                continue
            }
            let expected: Int = (segments + 1) * (sides + 1)
            guard ring.mesh.positions.count == expected else {
                lines.append("\(name): \(ring.mesh.positions.count) vertices, expected \(expected)")
                continue
            }
            let rings: (centres: [Vec3], radiusError: Double) = ringCentres(ring.mesh.positions, from: 0,
                                                                            rings: segments + 1, sides: sides,
                                                                            radius: 0.05)
            if rings.radiusError > tolerance { lines.append("\(name): radius off by \(rings.radiusError)") }
            for k in 0...segments {
                let theta: Double = 2 * Double.pi * Double(k % segments) / Double(segments)
                let point: Vec3 = Vec3(layout.columns[j], 1.4 * cos(theta), 1.4 * sin(theta))
                if !near(rings.centres[k], point) {
                    lines.append("\(name): point \(k) at \(rings.centres[k]), expected \(point)")
                    break
                }
            }
        }
        return lines
    }

    /// The occurrences of prism `p`: (voice, path index) in voice order.
    static func occurrences(_ level: Level, prism p: Int) -> [(voice: Int, index: Int)] {
        var result: [(voice: Int, index: Int)] = []
        for v in 0..<3 {
            if let i = level.voices[v].path.firstIndex(of: p) { result.append((v, i)) }
        }
        return result
    }

    /// The facet count n = max(3, allowed count) of prism `p`.
    static func facets(_ level: Level, prism p: Int) -> Int {
        max(3, level.prisms[p].allowed.count)
    }

    /// The distinct side normals of the polygon at vertex `start` (its 4n side vertices), as rounded (y, z) keys.
    static func sideNormalCount(_ mesh: Mesh, from start: Int, n: Int) -> Int {
        var keys: Set<String> = []
        for k in 0..<(4 * n) {
            let normal: Vec3 = mesh.normals[start + k]
            keys.insert("\(Int((normal.y * 1e6).rounded())) \(Int((normal.z * 1e6).rounded()))")
        }
        return keys.count
    }

    /// The prism mismatches of `snapshot`: prism p is, in order, one polygon per occurrence (6n vertices, centroid on
    /// the outline mean (0.08 ÷ n towards the key), key vertex at centre + (−0.15, 0.36 cos 2πi/n, 0.36 sin 2πi/n),
    /// side normals with x = 0 in n directions, caps ±x, every vertex within 0.15 of the centre along x and 0.36 from
    /// its axis), then a capped bridge of radius 0.03 between each two consecutive occurrences (A–B, B–C), inset 0.1
    /// at both ends.
    static func prismMismatches(_ level: Level, _ snapshot: Snapshot, label: String) -> [String] {
        let layout: ExpectedLayout = expectedLayout(level)
        let detail: PrismSceneDetail = PrismSceneDetail.table[snapshot.detailTier]
        let thin: Int = clampedSides(detail.thinSides)
        var lines: [String] = []
        for p in 0..<level.prisms.count {
            let name: String = "\(label) prism \(p)"
            guard let prism = part(snapshot, .prism, p) else {
                lines.append("\(name): missing")
                continue
            }
            let n: Int = facets(level, prism: p)
            let places: [(voice: Int, index: Int)] = occurrences(level, prism: p)
            let bridges: Int = max(0, places.count - 1)
            let expected: Int = places.count * 6 * n + bridges * 4 * (thin + 1)
            let mesh: Mesh = prism.mesh
            guard mesh.positions.count == expected, mesh.normals.count == expected else {
                lines.append("\(name): \(mesh.positions.count) vertices, expected \(expected)")
                continue
            }
            let index: Int = p < snapshot.settings.indices.count ? snapshot.settings.indices[p] : 0
            let turn: Double = 2 * Double.pi * Double(index) / Double(n)
            for (o, place) in places.enumerated() {
                let start: Int = o * 6 * n
                let centre: Vec3 = layout.centres[place.voice][place.index]
                var sum: Vec3 = .zero
                for k in 0..<(6 * n) {
                    let vertex: Vec3 = mesh.positions[start + k]
                    sum += vertex
                    let offset: Vec3 = vertex - centre
                    if abs(offset.x) > 0.15 + tolerance || axisDistance(offset) > 0.36 + tolerance {
                        lines.append("\(name) polygon \(o): vertex \(k) outside the prism")
                        break
                    }
                }
                let keyShift: Vec3 = Vec3(0, 0.08 * cos(turn), 0.08 * sin(turn)) / Double(n)
                if !near(sum / Double(6 * n), centre + keyShift) {
                    lines.append("\(name) polygon \(o): centroid off")
                }
                let first: Vec3 = centre + Vec3(-0.15, 0.36 * cos(turn), 0.36 * sin(turn))
                if !near(mesh.positions[start], first) {
                    lines.append("\(name) polygon \(o): first vertex \(mesh.positions[start]), expected \(first)")
                }
                if sideNormalCount(mesh, from: start, n: n) != n { lines.append("\(name) polygon \(o): facets") }
                for k in 0..<(4 * n) where abs(mesh.normals[start + k].x) > tolerance {
                    lines.append("\(name) polygon \(o): side normal \(k) leaves the yz plane")
                    break
                }
                for k in (4 * n)..<(6 * n) where abs(abs(mesh.normals[start + k].x) - 1) > tolerance {
                    lines.append("\(name) polygon \(o): cap normal \(k) is not ±x")
                    break
                }
            }
            for bridge in 0..<bridges {
                let ends: (Vec3, Vec3) = inset(layout.centres[places[bridge].voice][places[bridge].index],
                                               layout.centres[places[bridge + 1].voice][places[bridge + 1].index],
                                               by: 0.1)
                let start: Int = places.count * 6 * n + bridge * 4 * (thin + 1)
                if let mismatch = segmentTubeMismatch(mesh.positions, from: start, sides: thin, radius: 0.03,
                                                      a: ends.0, b: ends.1) {
                    lines.append("\(name) bridge \(bridge): \(mismatch)")
                }
            }
        }
        return lines
    }

    /// The link mismatches of `snapshot`: no link part without listed pairs; otherwise one capped tube of radius
    /// 0.025 per pair in stored order between the midpoints of the two positions' lane segments, inset 0.06 at both
    /// ends, an A–C link through its middle lifted to z + 0.2 (amendment I3).
    static func linkMismatches(_ level: Level, _ snapshot: Snapshot, label: String) -> [String] {
        let name: String = "\(label) links"
        guard !level.neighbours.isEmpty else {
            return part(snapshot, .links, 0) == nil ? [] : ["\(name): present without pairs"]
        }
        guard let links = part(snapshot, .links, 0) else { return ["\(name): missing"] }
        let layout: ExpectedLayout = expectedLayout(level)
        let thin: Int = clampedSides(PrismSceneDetail.table[snapshot.detailTier].thinSides)
        var expected: Int = 0
        for pair in level.neighbours { expected += (abs(pair.a.voice - pair.b.voice) == 2 ? 5 : 4) * (thin + 1) }
        guard links.mesh.positions.count == expected else {
            return ["\(name): \(links.mesh.positions.count) vertices, expected \(expected)"]
        }
        var lines: [String] = []
        var start: Int = 0
        for (t, pair) in level.neighbours.enumerated() {
            let a: Vec3 = layout.midpoint(voice: pair.a.voice, k: pair.a.k)
            let b: Vec3 = layout.midpoint(voice: pair.b.voice, k: pair.b.k)
            let ends: (Vec3, Vec3) = inset(a, b, by: 0.06)
            var points: [Vec3] = [ends.0, ends.1]
            if abs(pair.a.voice - pair.b.voice) == 2 {
                let middle: Vec3 = (a + b) * 0.5 + Vec3(0, 0, 0.2)
                points = [inset(a, middle, by: 0.06).0, middle, inset(middle, b, by: 0.06).1]
            }
            let rings: (centres: [Vec3], radiusError: Double) = ringCentres(links.mesh.positions, from: start,
                                                                            rings: points.count, sides: thin,
                                                                            radius: 0.025)
            if rings.radiusError > tolerance { lines.append("\(name) \(t): radius off by \(rings.radiusError)") }
            for (r, point) in points.enumerated() where !near(rings.centres[r], point) {
                lines.append("\(name) \(t): ring \(r) at \(rings.centres[r]), expected \(point)")
            }
            start += (points.count + 2) * (thin + 1)
        }
        return lines
    }

    /// The bounding-sphere mismatch of `snapshot`: the centre is the midpoint of the axis-aligned box of every part
    /// position and the radius the largest distance from it (second pass Q3); nil when both hold.
    static func boundsMismatch(_ snapshot: Snapshot) -> String? {
        var low: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
        var high: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
        for part in snapshot.parts {
            for p in part.mesh.positions {
                low = Vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
                high = Vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
            }
        }
        let centre: Vec3 = (low + high) * 0.5
        var radius: Double = 0
        for part in snapshot.parts {
            for p in part.mesh.positions { radius = max(radius, (p - centre).length) }
        }
        if !near(snapshot.boundsCentre, centre) { return "centre \(snapshot.boundsCentre), expected \(centre)" }
        if abs(snapshot.boundsRadius - radius) > tolerance {
            return "radius \(snapshot.boundsRadius), expected \(radius)"
        }
        return nil
    }

    /// Every geometric mismatch of `snapshot` (voices, rings, prisms, links, bounds).
    static func geometryMismatches(_ level: Level, _ snapshot: Snapshot, label: String,
                                   worst: inout Double) -> [String] {
        var lines: [String] = voiceMismatches(level, snapshot, label: label, worst: &worst)
        lines += ringMismatches(level, snapshot, label: label)
        lines += prismMismatches(level, snapshot, label: label)
        lines += linkMismatches(level, snapshot, label: label)
        if let mismatch = boundsMismatch(snapshot) { lines.append("\(label) bounds: \(mismatch)") }
        return lines
    }

    /// The refusal of `compile` with these inputs, or nil when it succeeds.
    static func compileRefusal(_ level: Level, settings: PrismSettings, tier: Int) -> SceneError? {
        do {
            _ = try SceneCompiler.compile(level, settings: settings, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `compile` against an explicit budget, or nil when it succeeds.
    static func budgetRefusal(_ level: Level, settings: PrismSettings, budget: FamilyBudget) -> SceneError? {
        do {
            _ = try SceneCompiler.compile(level, settings: settings, tier: 0, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of a cache snapshot with these inputs, or nil when it succeeds.
    static func cacheRefusal(_ level: Level, settings: PrismSettings, tier: Int) -> SceneError? {
        var cache: PrismSceneCache = PrismSceneCache(level: level)
        do {
            _ = try cache.snapshot(settings: settings, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The case name of a refusal: "settings", "tier", "budget" or "mesh"; "none" for nil.
    static func caseName(_ error: SceneError?) -> String {
        switch error {
        case .settings?: "settings"
        case .tier?: "tier"
        case .budget?: "budget"
        case .mesh?: "mesh"
        case nil: "none"
        }
    }

    // MARK: Hand-built levels

    /// A level with one major junction per `junctions` entry (any root), budget 10.
    static func handLevel(id: String, prisms: [SpectralPrism], paths: [[Int]], junctions: [[Int]],
                          neighbours: [NeighbourPair] = []) throws -> Level {
        var voices: [SpectralVoice] = []
        for (v, path) in paths.enumerated() { voices.append(SpectralVoice(source: 2 * v, path: path)) }
        var stops: [ChordJunction] = []
        for at in junctions { stops.append(ChordJunction(at: at, kind: .major, root: nil)) }
        return try Level(id: id, prisms: prisms, voices: voices, junctions: stops, neighbours: neighbours,
                         budget: 10)
    }

    /// An adjustable prism of `count` transfers 1 … count starting at index 0.
    static func adjustable(_ count: Int) -> SpectralPrism {
        var allowed: [Int] = []
        for t in 1...count { allowed.append(t) }
        return SpectralPrism(allowed: allowed, start: 0)
    }

    /// No shared prism: A [0], B [1], C [2], one junction at the ends (no bridges, no links).
    static func unsharedLevel() throws -> Level {
        try handLevel(id: "ps-edge-unshared", prisms: [adjustable(2), adjustable(3), SpectralPrism(allowed: [5],
                      start: 0)], paths: [[0], [1], [2]], junctions: [[1, 1, 1]])
    }

    /// One prism on all three paths: three polygons and two chained bridges.
    static func tripleLevel() throws -> Level {
        try handLevel(id: "ps-edge-triple", prisms: [SpectralPrism(allowed: [2, 5, 7], start: 1)],
                      paths: [[0], [0], [0]], junctions: [[1, 1, 1]])
    }

    /// A first junction at (0, 0, 0): gap 0 is empty and keeps width 0.8 (columns 0.8 and 2.4).
    static func zeroJunctionLevel() throws -> Level {
        try handLevel(id: "ps-edge-zero", prisms: [adjustable(4), adjustable(2), adjustable(3)],
                      paths: [[0], [1], [2]], junctions: [[0, 0, 0], [1, 1, 1]])
    }

    /// Junctions (2, 1, 3) and (2, 2, 3) share voice A's position 2 (counterexample 2; columns 3.2 and 4.8).
    static func sharedPositionLevel() throws -> Level {
        var prisms: [SpectralPrism] = []
        for p in 0..<7 { prisms.append(adjustable(2 + p % 3)) }
        return try handLevel(id: "ps-edge-shared-position", prisms: prisms, paths: [[0, 1], [2, 3], [4, 5, 6]],
                             junctions: [[2, 1, 3], [2, 2, 3]])
    }

    /// 32 listed pairs (all A–B and A–C positions of three 3-prism paths): one link part of 32 tubes.
    static func pairsLevel() throws -> Level {
        var prisms: [SpectralPrism] = []
        for p in 0..<9 { prisms.append(adjustable(2 + p % 4)) }
        var pairs: [NeighbourPair] = []
        for other in [1, 2] {
            for a in 0...3 {
                for b in 0...3 {
                    pairs.append(NeighbourPair(a: VoicePosition(voice: 0, k: a), b: VoicePosition(voice: other, k: b)))
                }
            }
        }
        return try handLevel(id: "ps-edge-pairs", prisms: prisms, paths: [[0, 1, 2], [3, 4, 5], [6, 7, 8]],
                             junctions: [[3, 3, 3]], neighbours: pairs)
    }

    /// The largest shape: 24 prisms of 11 transfers, 12 per voice (C shares 6 of A's and 6 of B's, interleaved), 6
    /// junctions every 2 prisms and 32 A–B pairs.
    static func largestLevel() throws -> Level {
        var prisms: [SpectralPrism] = []
        for _ in 0..<24 { prisms.append(adjustable(11)) }
        var pathA: [Int] = []
        var pathB: [Int] = []
        var pathC: [Int] = []
        for i in 0..<12 {
            pathA.append(i)
            pathB.append(12 + i)
        }
        for i in 0..<6 {
            pathC.append(i)
            pathC.append(12 + i)
        }
        var junctions: [[Int]] = []
        for j in 1...6 { junctions.append([2 * j, 2 * j, 2 * j]) }
        var pairs: [NeighbourPair] = []
        for a in 0...12 {
            for b in 0...12 where pairs.count < 32 {
                pairs.append(NeighbourPair(a: VoicePosition(voice: 0, k: a), b: VoicePosition(voice: 1, k: b)))
            }
        }
        return try handLevel(id: "ps-edge-largest", prisms: prisms, paths: [pathA, pathB, pathC],
                             junctions: junctions, neighbours: pairs)
    }

    /// The six edge levels in a fixed order.
    static func edgeLevels() throws -> [Level] {
        [try unsharedLevel(), try tripleLevel(), try zeroJunctionLevel(), try sharedPositionLevel(),
         try pairsLevel(), try largestLevel()]
    }

    // MARK: T-R03G0304-006 — every level becomes a scene (US1)

    @Test func everyCurriculumLevelCompiles() throws {
        let curriculum: PrismCurriculum = try Self.catalog()
        #expect(curriculum.entries.count == 100)
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800, "100 levels × 2 settings × 4 tiers")
        for record in records {
            #expect(record.failure == nil, "\(record.label): \(record.failure ?? "")")
            if record.failure != nil { continue }
            let expected: ([PrismPartKind], [Int]) = Self.expectedParts(prisms: record.prisms,
                                                                        junctions: record.junctions,
                                                                        pairs: record.pairs)
            #expect(record.kinds == expected.0, "\(record.label): part kinds in order")
            #expect(record.indices == expected.1, "\(record.label): part indices in order")
            #expect(record.rolesMatch, "\(record.label): colour roles")
            #expect(record.echoesInputs, "\(record.label): the snapshot echoes its inputs")
            #expect(record.detailTier == record.tier, "\(record.label): no step-down on a curriculum level")
        }
    }

    @Test func detailTableAndLayoutConstants() {
        let rows: [[Int]] = [[0, 12, 12, 64, 8, 8], [1, 10, 10, 48, 8, 8], [2, 8, 8, 40, 6, 6], [3, 6, 6, 32, 6, 6]]
        #expect(PrismSceneDetail.table.count == 4)
        for (index, row) in rows.enumerated() where index < PrismSceneDetail.table.count {
            let detail: PrismSceneDetail = PrismSceneDetail.table[index]
            let actual: [Int] = [detail.tier, detail.samples, detail.voiceSides, detail.ringSegments, detail.ringSides,
                                 detail.thinSides]
            #expect(actual == row, "detail row \(index) (research D3)")
        }
        let lanes: [Double] = PrismSceneLayout.lanes
        #expect(lanes == Self.lanes)
        #expect(PrismSceneLayout.pitch == Self.pitch)
        let kinds: [PrismPartKind] = PrismPartKind.allCases
        let expectedKinds: [PrismPartKind] = [.voice, .prism, .ring, .links]
        #expect(kinds == expectedKinds)
    }

    @Test func layoutSidesHold() throws {
        let curriculum: PrismCurriculum = try Self.catalog()
        var mismatches: [String] = []
        var checks: Int = 0
        for entry in curriculum.entries {
            mismatches += Self.layoutMismatches(entry.level)
            checks += entry.level.junctions.count * 3
        }
        for level in try Self.edgeLevels() { mismatches += Self.layoutMismatches(level) }
        #expect(mismatches.isEmpty, "\(mismatches.count): \(mismatches.prefix(5))")
        // Hand-computed columns of the edge levels (clarification 1).
        let zero: PrismSceneLayout = PrismSceneLayout(level: try Self.zeroJunctionLevel())
        let zeroColumns: [Double] = [0.8, 2.4]
        #expect(zero.columns.count == 2 && abs(zero.columns[0] - zeroColumns[0]) <= Self.tolerance
                && abs(zero.columns[1] - zeroColumns[1]) <= Self.tolerance, "\(zero.columns)")
        #expect(abs(zero.centres[0][0].x - 1.6) <= Self.tolerance, "gap 1 of width 1.6 centres its prism")
        let shared: PrismSceneLayout = PrismSceneLayout(level: try Self.sharedPositionLevel())
        #expect(shared.columns.count == 2 && abs(shared.columns[0] - 3.2) <= Self.tolerance
                && abs(shared.columns[1] - 4.8) <= Self.tolerance, "\(shared.columns)")
        let spanA: (x0: Double, x1: Double) = shared.segment(VoicePosition(voice: 0, k: 2))
        #expect(spanA.x0 < 3.2 && spanA.x1 > 4.8, "A's position 2 spans both columns (counterexample 2)")
        print("PROBE scene-layout-sides \(checks)")
    }

    @Test func voiceTubesPassEveryPrismCentre() throws {
        let curriculum: PrismCurriculum = try Self.catalog()
        let entries: [Entry] = Self.firstOfEachBand(curriculum)
        #expect(entries.count == 5, "one level per band")
        var mismatches: [String] = []
        var worst: Double = 0
        for entry in entries {
            var cache: PrismSceneCache = PrismSceneCache(level: entry.level)
            for tier in [0, 3] {
                let label: String = "\(entry.level.id) tier \(tier)"
                let snapshot: Snapshot = try cache.snapshot(settings: entry.target, tier: tier)
                mismatches += Self.voiceMismatches(entry.level, snapshot, label: label, worst: &worst)
            }
        }
        #expect(mismatches.isEmpty, "\(mismatches.prefix(5))")
        print("PROBE scene-ring-clearance \(String(format: "%.4f", worst))")
    }

    @Test func ringsPrismsAndLinksFollowTheLayout() throws {
        let curriculum: PrismCurriculum = try Self.catalog()
        var mismatches: [String] = []
        for entry in Self.firstOfEachBand(curriculum) {
            var cache: PrismSceneCache = PrismSceneCache(level: entry.level)
            let settings: [(String, PrismSettings)] = [("start", entry.level.startSettings), ("target", entry.target)]
            for setting in settings {
                let label: String = "\(entry.level.id) \(setting.0)"
                let snapshot: Snapshot = try cache.snapshot(settings: setting.1, tier: 0)
                mismatches += Self.ringMismatches(entry.level, snapshot, label: label)
                mismatches += Self.prismMismatches(entry.level, snapshot, label: label)
                mismatches += Self.linkMismatches(entry.level, snapshot, label: label)
                if let mismatch = Self.boundsMismatch(snapshot) { mismatches.append("\(label) bounds: \(mismatch)") }
            }
        }
        #expect(mismatches.isEmpty, "\(mismatches.prefix(5))")
    }

    @Test func oneIndexChangesOnePrism() throws {
        let curriculum: PrismCurriculum = try Self.catalog()
        var changes: Int = 0
        for entry in Self.firstOfEachBand(curriculum) {
            let level: Level = entry.level
            var cache: PrismSceneCache = PrismSceneCache(level: level)
            let base: Snapshot = try cache.snapshot(settings: level.startSettings, tier: 0)
            for prism in level.adjustablePrisms {
                var settings: PrismSettings = level.startSettings
                settings.indices[prism] = (settings.indices[prism] + 1) % level.prisms[prism].allowed.count
                let changed: Snapshot = try cache.snapshot(settings: settings, tier: 0)
                let label: String = "\(level.id) prism \(prism)"
                #expect(Self.partKeys(changed) == Self.partKeys(base), "\(label): same parts")
                for index in 0..<min(base.parts.count, changed.parts.count) {
                    let old: PrismScenePart = base.parts[index]
                    let new: PrismScenePart = changed.parts[index]
                    let isTurned: Bool = old.kind == .prism && old.index == prism
                    if isTurned {
                        #expect(old.mesh != new.mesh, "\(label): the turned prism's mesh changes")
                    } else {
                        #expect(old.mesh == new.mesh, "\(label): \(old.kind.rawValue) \(old.index) is unchanged")
                    }
                }
                #expect(changed.digest != base.digest, "\(label): the digest changes")
                changes += 1
            }
        }
        #expect(changes >= 5, "at least one adjustable prism per checked level")
        print("PROBE scene-single-prism-changes \(changes)")
    }

    // MARK: T-R03G0304-008 — bounded geometry on every tier (US2)

    @Test func everySceneFitsItsTier() throws {
        var budgets: [FamilyBudget] = []
        for tier in 0...3 { budgets.append(try FamilyBudget.round3(.chromaticLogic, tier: tier)) }
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800)
        for record in records where record.failure == nil {
            let budget: FamilyBudget = budgets[record.tier]
            #expect(record.vertexCount <= budget.maxVertices, "\(record.label): \(record.vertexCount) vertices")
            #expect(record.drawCalls <= budget.maxDrawCalls, "\(record.label): \(record.drawCalls) draw calls")
            #expect(record.drawCalls == record.kinds.count, "\(record.label): one draw call per part")
            #expect(record.kinds.count <= 34, "\(record.label): at most 34 parts")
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
            #expect(ratio <= 0.6, "\(tier3.label): \(tier3.vertexCount) vs \(tier0.vertexCount) at tier 0")
            #expect(tier3.kinds == tier0.kinds && tier3.indices == tier0.indices, "\(tier3.label): same parts")
            #expect(tier3.vertexCount < tier0.vertexCount, "\(tier3.label): fewer vertices than tier 0")
        }
        print("PROBE tier3-ratio \(String(format: "%.3f", largestRatio))")
    }

    @Test func overBudgetStepsDown() throws {
        let entry: Entry = try Self.catalog().entries[0]
        let full: Snapshot = try SceneCompiler.compile(entry.level, settings: entry.target, tier: 0)
        #expect(full.detailTier == 0)
        let standard: FamilyBudget = try FamilyBudget.round3(.chromaticLogic, tier: 0)
        let tight: FamilyBudget = try FamilyBudget(family: .chromaticLogic, tier: 0,
                                                   maxInstances: standard.maxInstances,
                                                   maxDrawCalls: standard.maxDrawCalls,
                                                   maxVertices: full.vertexCount - 1)
        let stepped: Snapshot = try SceneCompiler.compile(entry.level, settings: entry.target, tier: 0, budget: tight)
        #expect(stepped.tier == 0)
        #expect(stepped.detailTier == 1, "one vertex over the budget steps down one detail row")
        #expect(stepped.vertexCount <= tight.maxVertices)
        #expect(stepped.vertexCount < full.vertexCount)
        #expect(Self.partKeys(stepped) == Self.partKeys(full), "no part is dropped")
        #expect(stepped.digest != full.digest, "the detail tier is part of the digest")
        let tier1: Snapshot = try SceneCompiler.compile(entry.level, settings: entry.target, tier: 1)
        #expect(stepped.vertexCount == tier1.vertexCount, "detail row 1 has tier 1's vertex count")
        #expect(stepped.parts == tier1.parts, "detail row 1 gives tier 1's meshes")
    }

    @Test func tooSmallBudgetIsRefused() throws {
        let entry: Entry = try Self.catalog().entries[0]
        let standard: FamilyBudget = try FamilyBudget.round3(.chromaticLogic, tier: 0)
        let tiny: FamilyBudget = try FamilyBudget(family: .chromaticLogic, tier: 0,
                                                  maxInstances: standard.maxInstances,
                                                  maxDrawCalls: standard.maxDrawCalls, maxVertices: 100)
        let refusal: SceneError? = Self.budgetRefusal(entry.level, settings: entry.target, budget: tiny)
        #expect(refusal?.reasonCode == Self.reasonCode)
        var isBudget: Bool = false
        if case .budget(let tier, let vertices)? = refusal {
            isBudget = true
            #expect(tier == 0)
            #expect(vertices > 100, "the refusal names the smallest detail's vertex count")
        }
        #expect(isBudget, "\(String(describing: refusal))")
    }

    // MARK: T-R03G0304-010 — well-formed meshes (US3)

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
        let levels: [Level] = try Self.edgeLevels()
        var open: [String] = []
        var mismatches: [String] = []
        var worst: Double = 0
        var largestVertices: Int = 0
        for level in levels {
            var cache: PrismSceneCache = PrismSceneCache(level: level)
            for tier in 0...3 {
                let label: String = "\(level.id) tier \(tier)"
                let snapshot: Snapshot = try cache.snapshot(settings: level.startSettings, tier: tier)
                let expected: ([PrismPartKind], [Int]) = Self.expectedParts(level)
                var kinds: [PrismPartKind] = []
                var indices: [Int] = []
                for part in snapshot.parts {
                    kinds.append(part.kind)
                    indices.append(part.index)
                }
                #expect(kinds == expected.0 && indices == expected.1, "\(label): parts")
                let budget: FamilyBudget = try FamilyBudget.round3(.chromaticLogic, tier: tier)
                #expect(snapshot.vertexCount <= budget.maxVertices, "\(label): \(snapshot.vertexCount) vertices")
                #expect(snapshot.drawCalls == snapshot.parts.count, "\(label): one draw call per part")
                #expect(snapshot.detailTier == tier, "\(label): fits its own detail row")
                open += Self.openParts(snapshot, label: label)
                mismatches += Self.geometryMismatches(level, snapshot, label: label, worst: &worst)
                if level.id == "ps-edge-largest" && tier == 0 { largestVertices = snapshot.vertexCount }
            }
        }
        #expect(open.isEmpty, "\(open.prefix(5))")
        #expect(mismatches.isEmpty, "\(mismatches.count): \(mismatches.prefix(5))")
        // The shapes the edge cases promise.
        let tripleLevel: Level = try Self.tripleLevel()
        let triple: Snapshot = try SceneCompiler.compile(tripleLevel, settings: tripleLevel.startSettings, tier: 0)
        let thin: Int = Self.clampedSides(PrismSceneDetail.table[0].thinSides)
        let tripleVertices: Int = Self.part(triple, .prism, 0)?.mesh.positions.count ?? 0
        #expect(tripleVertices == 3 * 6 * 3 + 2 * 4 * (thin + 1), "three polygons and two chained bridges")
        let unshared: Level = try Self.unsharedLevel()
        let alone: Snapshot = try SceneCompiler.compile(unshared, settings: unshared.startSettings, tier: 0)
        for p in 0..<unshared.prisms.count {
            let count: Int = Self.part(alone, .prism, p)?.mesh.positions.count ?? 0
            #expect(count == 6 * Self.facets(unshared, prism: p), "unshared prism \(p): one polygon, no bridge")
        }
        #expect(Self.part(alone, .links, 0) == nil, "no pairs, no link part")
        let pairs: Level = try Self.pairsLevel()
        #expect(pairs.neighbours.count == 32)
        let linked: Snapshot = try SceneCompiler.compile(pairs, settings: pairs.startSettings, tier: 0)
        let linkVertices: Int = Self.part(linked, .links, 0)?.mesh.positions.count ?? 0
        #expect(linkVertices == (16 * 4 + 16 * 5) * (thin + 1), "one link part of 32 tubes, the 16 A–C ones bent")
        let largest: Level = try Self.largestLevel()
        #expect(largest.prisms.count == 24 && largest.junctions.count == 6 && largest.neighbours.count == 32)
        #expect(Self.expectedParts(largest).0.count == 34, "the largest shape has 34 parts")
        print("PROBE scene-largest-shape-vertices \(largestVertices) ring-clearance \(String(format: "%.4f", worst))")
    }

    @Test func polygonFacetCounts() throws {
        // A fixed prism (one transfer), an 11-transfer prism and a 2-transfer prism (counterexample 3).
        let level: Level = try Self.handLevel(id: "ps-edge-facets",
                                              prisms: [SpectralPrism(allowed: [4], start: 0),
                                                       SpectralPrism(allowed: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
                                                                     start: 5),
                                                       SpectralPrism(allowed: [3, 9], start: 0)],
                                              paths: [[0], [1], [2]], junctions: [[1, 1, 1]])
        let expectedFacets: [Int] = [3, 11, 3]
        let indexSets: [[Int]] = [[0, 5, 0], [0, 10, 1]]
        for indices in indexSets {
            let settings: PrismSettings = PrismSettings(indices: indices)
            let snapshot: Snapshot = try SceneCompiler.compile(level, settings: settings, tier: 0)
            let label: String = "facets \(indices)"
            for p in 0..<3 {
                let n: Int = Self.facets(level, prism: p)
                #expect(n == expectedFacets[p])
                guard let prism = Self.part(snapshot, .prism, p) else {
                    Issue.record("\(label) prism \(p): missing")
                    continue
                }
                #expect(prism.mesh.positions.count == 6 * n, "\(label) prism \(p): a closed \(n)-gon prism")
                if prism.mesh.normals.count == 6 * n {
                    #expect(Self.sideNormalCount(prism.mesh, from: 0, n: n) == n, "\(label) prism \(p): \(n) facets")
                }
                #expect(Self.closureProblem(prism.mesh) == nil, "\(label) prism \(p): closed")
            }
            let mismatches: [String] = Self.prismMismatches(level, snapshot, label: label)
            #expect(mismatches.isEmpty, "\(mismatches.prefix(5))")
        }
        // The two settings of the 2-transfer prism give different meshes (turned by a third of a turn).
        let first: Snapshot = try SceneCompiler.compile(level, settings: PrismSettings(indices: [0, 5, 0]), tier: 0)
        let second: Snapshot = try SceneCompiler.compile(level, settings: PrismSettings(indices: [0, 5, 1]), tier: 0)
        #expect(Self.part(first, .prism, 2)?.mesh != Self.part(second, .prism, 2)?.mesh)
    }

    // MARK: T-R03G0304-012 — the same scene everywhere, separate from the truth (US4)

    @Test func digestsArePinned() throws {
        let curriculum: PrismCurriculum = try Self.catalog()
        var seen: Set<String> = []
        for index in Self.pinnedIndices {
            let entry: Entry = curriculum.entries[index]
            let id: String = entry.level.id
            let snapshot: Snapshot = try SceneCompiler.compile(entry.level, settings: entry.target, tier: 0)
            let again: Snapshot = try SceneCompiler.compile(entry.level, settings: entry.target, tier: 0)
            print("PROBE scene-digest \(id) \(snapshot.digest)")
            #expect(snapshot.digest.count == 64)
            #expect(snapshot == again, "\(id): compiling twice gives an equal snapshot")
            #expect(snapshot.digest == again.digest)
            seen.insert(snapshot.digest)
            let pinned: String = Self.pinnedDigests[id] ?? "RECORD"
            if pinned == "RECORD" {
                Issue.record("scene digest of \(id) not pinned yet: \(snapshot.digest)")
            } else {
                #expect(snapshot.digest == pinned, "\(id): pinned scene digest")
            }
        }
        #expect(seen.count == Self.pinnedIndices.count, "distinct digests")
    }

    @Test func replayGivesOneDigestPerStep() throws {
        let entry: Entry = try Self.catalog().entries[20]
        #expect(entry.level.id == "ps-021")
        let puzzle: PrismSymphonyPuzzle = PrismSymphonyPuzzle(level: entry.level)
        var passes: [[String]] = []
        for _ in 0..<2 {
            var state: PrismSettings = entry.level.startSettings
            var digests: [String] = []
            for turn in entry.turns {
                guard let next = puzzle.apply(turn, to: state) else {
                    Issue.record("ps-021 turn \(turn) refused")
                    break
                }
                state = next
                let snapshot: Snapshot = try SceneCompiler.compile(entry.level, settings: state, tier: 0)
                digests.append(snapshot.digest)
            }
            #expect(state == entry.target, "ps-021's turns reach its target")
            passes.append(digests)
        }
        #expect(passes[0].count == entry.turns.count, "one digest per step")
        #expect(passes[0] == passes[1], "the replay gives the same digest list twice")
        print("PROBE scene-replay-steps \(passes[0].count)")
    }

    @Test func compilingLeavesThePlayStateUnchanged() throws {
        let entry: Entry = try Self.catalog().entries[0]
        var play: PrismSymphonyPlay = PrismSymphonyPlay(level: entry.level)
        if let turn = entry.turns.first {
            _ = play.apply(.turn(prism: turn.prism, by: turn.delta, tick: 0))
        }
        let before: PrismSymphonyState = play.state
        let fingerprint: String = before.fingerprint
        let levelFingerprint: String = play.level.fingerprint
        for tier in 0...3 {
            _ = try SceneCompiler.compile(play.level, settings: play.state.settings, tier: tier)
        }
        var cache: PrismSceneCache = PrismSceneCache(level: play.level)
        _ = try cache.snapshot(settings: play.state.settings, tier: 0)
        _ = try cache.snapshot(settings: entry.target, tier: 0)
        #expect(play.state == before, "the state is unchanged")
        #expect(play.state.fingerprint == fingerprint, "the state fingerprint is unchanged")
        #expect(play.level == entry.level, "the level is unchanged")
        #expect(play.level.fingerprint == levelFingerprint, "the level fingerprint is unchanged")
    }

    @Test func cacheEqualsCompileAndReuses() throws {
        let curriculum: PrismCurriculum = try Self.catalog()
        // ps-021, or the first later level with a prism of at least 4 transfers (3 fresh indices).
        var chosen: (Entry, Int)? = nil
        for entry in curriculum.entries where entry.index >= 20 {
            for prism in entry.level.adjustablePrisms where entry.level.prisms[prism].allowed.count >= 4 {
                chosen = (entry, prism)
                break
            }
            if chosen != nil { break }
        }
        guard let pick = chosen else {
            Issue.record("no curriculum level has a prism of 4 or more transfers")
            return
        }
        let entry: Entry = pick.0
        let prism: Int = pick.1
        let level: Level = entry.level
        let prismCount: Int = level.prisms.count
        var cache: PrismSceneCache = PrismSceneCache(level: level)
        var settings: PrismSettings = level.startSettings
        let first: Snapshot = try cache.snapshot(settings: settings, tier: 0)
        let compiledFirst: Snapshot = try SceneCompiler.compile(level, settings: settings, tier: 0)
        #expect(first == compiledFirst, "the cache equals compile")
        #expect(cache.levelBuilds == 1, "one level build for row 0")
        #expect(cache.prismBuilds == prismCount, "one build per prism")
        let again: Snapshot = try cache.snapshot(settings: settings, tier: 0)
        #expect(again == first)
        #expect(cache.levelBuilds == 1 && cache.prismBuilds == prismCount, "a repeat builds nothing")
        let count: Int = level.prisms[prism].allowed.count
        for change in 1...3 {
            settings.indices[prism] = (level.startSettings.indices[prism] + change) % count
            let cached: Snapshot = try cache.snapshot(settings: settings, tier: 0)
            let compiled: Snapshot = try SceneCompiler.compile(level, settings: settings, tier: 0)
            #expect(cached == compiled, "change \(change): the cache equals compile")
            #expect(cached.digest == compiled.digest)
            #expect(cache.levelBuilds == 1, "change \(change): the level parts are reused")
            #expect(cache.prismBuilds == prismCount + change, "change \(change): one prism rebuilt")
        }
        // Back to the start index: that prism part is cached already.
        settings.indices[prism] = level.startSettings.indices[prism]
        let back: Snapshot = try cache.snapshot(settings: settings, tier: 0)
        #expect(back == first, "back at the start setting")
        #expect(cache.prismBuilds == prismCount + 3, "an index seen before is not rebuilt")
        // Each further row builds its level parts once and every prism once.
        for tier in 1...3 {
            let cached: Snapshot = try cache.snapshot(settings: entry.target, tier: tier)
            let compiled: Snapshot = try SceneCompiler.compile(level, settings: entry.target, tier: tier)
            #expect(cached == compiled, "tier \(tier): the cache equals compile")
            #expect(cache.levelBuilds == 1 + tier, "tier \(tier): one level build per row")
        }
        print("PROBE scene-cache \(level.id) prism \(prism) levelBuilds \(cache.levelBuilds) "
              + "prismBuilds \(cache.prismBuilds)")
    }

    @Test func refusals() throws {
        let entry: Entry = try Self.catalog().entries[0]
        let level: Level = entry.level
        let good: PrismSettings = entry.target
        guard let prism = level.adjustablePrisms.first else {
            Issue.record("ps-001 has no adjustable prism")
            return
        }
        var tooFew: PrismSettings = good
        tooFew.indices.removeLast()
        var tooMany: PrismSettings = good
        tooMany.indices.append(0)
        let empty: PrismSettings = PrismSettings(indices: [])
        var past: PrismSettings = good
        past.indices[prism] = level.prisms[prism].allowed.count
        var negative: PrismSettings = good
        negative.indices[prism] = -1
        struct Case {
            let label: String
            let settings: PrismSettings
            let tier: Int
            let expected: PrismSymphonySceneError?
        }
        let cases: [Case] = [
            Case(label: "tier -1", settings: good, tier: -1, expected: .tier(-1)),
            Case(label: "tier 4", settings: good, tier: 4, expected: .tier(4)),
            Case(label: "too few indices", settings: tooFew, tier: 0, expected: nil),
            Case(label: "too many indices", settings: tooMany, tier: 0, expected: nil),
            Case(label: "no indices", settings: empty, tier: 0, expected: nil),
            Case(label: "index past its list", settings: past, tier: 0, expected: nil),
            Case(label: "negative index", settings: negative, tier: 0, expected: nil),
            Case(label: "tier before settings", settings: tooFew, tier: 4, expected: .tier(4)),
        ]
        for check in cases {
            let refusal: SceneError? = Self.compileRefusal(level, settings: check.settings, tier: check.tier)
            let cached: SceneError? = Self.cacheRefusal(level, settings: check.settings, tier: check.tier)
            #expect(refusal != nil, "\(level.id) \(check.label): refused")
            #expect(refusal?.reasonCode == Self.reasonCode, "\(check.label): reason code")
            #expect(Self.caseName(cached) == Self.caseName(refusal), "\(check.label): the cache refuses the same way")
            #expect(cached?.reasonCode == Self.reasonCode, "\(check.label): cache reason code")
            if let expected = check.expected {
                #expect(refusal == expected, "\(check.label): \(String(describing: refusal))")
            } else {
                #expect(Self.caseName(refusal) == "settings", "\(check.label): got \(String(describing: refusal))")
            }
        }
        #expect(cases.count >= 6)
    }

    @Test func probeCompileTimeOfTheLargestLevel() throws {
        let curriculum: PrismCurriculum = try Self.catalog()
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
        let snapshot: Snapshot = try SceneCompiler.compile(entry.level, settings: entry.target, tier: 0)
        let elapsed: Duration = clock.now - started
        let milliseconds: Double = (Double(elapsed.components.seconds)
            + Double(elapsed.components.attoseconds) / 1e18) * 1_000
        print("PROBE scene-compile-ms \(entry.level.id) \(String(format: "%.3f", milliseconds)) "
              + "vertices \(snapshot.vertexCount)")
        #expect(snapshot.parts.count == Self.expectedParts(entry.level).0.count)
    }
}
