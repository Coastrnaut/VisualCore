// CrystalQuarrySceneGeometryTests — feature 533 (R02-G24-03) T-R02G2403-003 (FR-R02G2403-001, 002, 003, 006, 010;
// SC-R02G2403-001, 003; clarifications Q1–Q3, Q5; research R1, R3–R10, R14, R15). The slab geometry: the fit rule,
// front-face cell centres and the lift; every vertex, normal and uv finite and every board vertex but the backdrop's
// inside the fitted box for the 12 × 10 extreme (12 seeds, 3 bedrock seeds, 16 planes of every direction, 16 nodes,
// 24 seams, energy 99 and 1, budget 24, plans of 24 steps or 20 splits and 4 lifts) at f = 0 and f = 1 at every tier,
// with the streams the shaders decode and the vertex budgets of research R14 (40 000, 20 000 and 10 000 board
// vertices, at most 3 000 glow vertices, draw calls 2, 2 and 1); catalog levels 1, 21, 41, 61 and 81 at opening and
// after their certified plan's commit; the painter's order of the elements; the reference points equal to element
// centres and inside the view; the camera holding the box with a margin of at least 5 % for aspects 0.4 … 2.5 and a
// zero-size view handled; tiers differing only in bevels, sparkle, dust and glow; the ghost and the committed lift;
// each failure marked on a failed play only; seam fracture proximity; the fallback and the glow. Explicit types,
// plain loops, short runs, no wall-clock asserts.
//
// Feature 536 (R02-G24-06) T-R02G2406-004 (FR-R02G2406-004; SC-R02G2406-003; clarification Q3; research R4) adds: nil
// shell levels, the settled lights' levels and levels above 1 give today's glow mesh bit for bit (every extreme
// snapshot, every tier); `glowKeys` lists gem i, then each exposed seam i, then after a commit fracture i (the first
// 64) in the drawing order of the glow elements; fractional levels scale each shell's factor (ring factor × level) and
// change nothing else; a fading seam or fracture is drawn at its element's place after today's items, ascending; a
// shell at level 0 or a non-finite level is not drawn, a missing key keeps today's level, a key the snapshot cannot
// place is ignored; every shell of a level fading at once stays under the 3 000 glow vertices; a fade-out draws every
// step until the shells drop.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import CrystalQuarryCore

@Suite struct CrystalQuarrySceneGeometryTests {
    typealias G = CrystalQuarrySceneGeometry
    typealias Snapshot = CrystalQuarrySceneSnapshot
    typealias Material = CrystalQuarryMaterial
    typealias Cell = CrystalQuarryCell
    typealias Element = CrystalQuarryElement

    /// The seven aspects checked.
    static let aspects: [Double] = [0.4, 0.6, 0.8, 1.0, 1.5, 2.0, 2.5]

    /// The materials whose geometry, uv or presence depends on the tier.
    static let tiered: Set<Material> = [.slate, .bevel, .bedrock, .sparkle, .dust]

    /// The board vertex limits by tier (research R14).
    static let limits: [Int] = [40_000, 20_000, 10_000]

    /// The glow vertex limit (research R14).
    static let glowLimit: Int = 3_000

    /// The catalog levels drawn (clarification Q5).
    static let catalogNumbers: [Int] = [1, 21, 41, 61, 81]

    // MARK: Fixtures

    /// The 12 × 10 extreme level: 12 seeds (the last three bedrock, on the bed), 16 planes (4 horizontal, 5 vertical,
    /// 3 rising, 4 falling), 16 nodes in rows 1, 2, 4 and 5 (8 targets below row 0, 4 critical, 4 plain), 24 seams of
    /// reach 1 … 3 (every fifth critical), the given energy and budget 24.
    static func extremeLevel(energy: Int) throws -> CrystalQuarryLevel {
        let seeds: [Cell] = [Cell(column: 1, row: 1), Cell(column: 5, row: 1), Cell(column: 9, row: 1),
                             Cell(column: 3, row: 3), Cell(column: 7, row: 3), Cell(column: 11, row: 3),
                             Cell(column: 1, row: 5), Cell(column: 5, row: 5), Cell(column: 9, row: 5),
                             Cell(column: 1, row: 9), Cell(column: 6, row: 9), Cell(column: 10, row: 9)]
        let rows: [(row: Int, columns: [Int])] = [(1, [1, 4, 7, 10]), (2, [2, 5, 8, 11]), (4, [0, 3, 6, 9]),
                                                  (5, [1, 4, 7, 10])]
        var nodes: [CrystalQuarryNode] = []
        for line in rows {
            for column in line.columns {
                let index: Int = nodes.count
                let kind: CrystalQuarryNode.Kind
                if index >= 4 && index <= 11 {
                    kind = .target
                } else if index == 0 || index == 2 || index == 13 || index == 15 {
                    kind = .critical
                } else {
                    kind = .plain
                }
                nodes.append(CrystalQuarryNode(cell: Cell(column: column, row: line.row), kind: kind))
            }
        }
        let pairs: [(Int, Int)] = [(0, 1), (0, 4), (0, 8), (0, 9), (1, 2), (1, 4), (1, 5), (1, 9), (1, 10), (2, 3),
                                   (2, 5), (2, 6), (2, 10), (2, 11), (3, 6), (3, 7), (3, 11), (4, 5), (4, 8), (4, 9),
                                   (4, 12), (4, 13), (5, 6), (5, 9)]
        var seams: [CrystalQuarrySeam] = []
        for (index, pair) in pairs.enumerated() {
            seams.append(CrystalQuarrySeam(a: pair.0, b: pair.1, critical: index % 5 == 0))
        }
        var planes: [CrystalQuarryPlane] = []
        for k in [2, 4, 6, 8] { planes.append(CrystalQuarryPlane(direction: .horizontal, offset: k)) }
        for k in [2, 4, 6, 8, 10] { planes.append(CrystalQuarryPlane(direction: .vertical, offset: k)) }
        for k in [5, 10, 15] { planes.append(CrystalQuarryPlane(direction: .rising, offset: k)) }
        for k in [-4, 0, 4, 8] { planes.append(CrystalQuarryPlane(direction: .falling, offset: k)) }
        return try CrystalQuarryLevel(id: "geometry-extreme", seed: 2_533, difficulty: 5, width: 12, height: 10,
                                      seeds: seeds, bedrock: [9, 10, 11], nodes: nodes, seams: seams, planes: planes,
                                      energy: energy, budget: 24, tutorial: false)
    }

    /// A playing play of `level` with `splits` splits (greedy: every plane in order, every cell in (row, column)
    /// order, each accepted split kept) and then `lifts` lifts (cells in (row, column) order).
    static func planned(_ level: CrystalQuarryLevel, splits: Int, lifts: Int) throws -> CrystalQuarryPlay {
        var play: CrystalQuarryPlay = CrystalQuarryPlay(level: level)
        try play.handle(.begin)
        if play.stage == .tutorial { try play.handle(.dismissTutorial) }
        var done: Int = 0
        for plane in level.planes {
            if done >= splits { break }
            if plane != play.selected { _ = try? play.apply(.select(plane), expecting: play.fingerprint) }
            for row in 0..<level.height {
                for column in 0..<level.width where done < splits {
                    if (try? play.apply(.split(Cell(column: column, row: row)), expecting: play.fingerprint)) != nil {
                        done += 1
                    }
                }
            }
        }
        var lifted: Int = 0
        for row in 0..<level.height {
            for column in 0..<level.width where lifted < lifts {
                if (try? play.apply(.lift(Cell(column: column, row: row)), expecting: play.fingerprint)) != nil {
                    lifted += 1
                }
            }
        }
        try #require(done == splits && lifted == lifts)
        return play
    }

    /// `play` committed.
    static func committed(_ play: CrystalQuarryPlay) throws -> CrystalQuarryPlay {
        var done: CrystalQuarryPlay = play
        try done.apply(.commit, expecting: done.fingerprint)
        return done
    }

    /// The snapshot of `play` at lift fraction `f`.
    static func snapshot(_ play: CrystalQuarryPlay, f: Double) -> Snapshot {
        Snapshot(play: play, liftFraction: f, levelNumber: 1, time: 0)
    }

    /// The extreme snapshots: 20 splits and 4 lifts planned (f = 0), the same committed at f = 0 and f = 1, 24 splits
    /// committed at f = 1 with energy 99, and 24 splits committed with energy 1 (a failed `energy` commit).
    static func extremes() throws -> [Snapshot] {
        let level: CrystalQuarryLevel = try extremeLevel(energy: 99)
        let planning: CrystalQuarryPlay = try planned(level, splits: 20, lifts: 4)
        let done: CrystalQuarryPlay = try committed(planning)
        let full: CrystalQuarryPlay = try committed(try planned(level, splits: 24, lifts: 0))
        let starved: CrystalQuarryPlay = try committed(try planned(try extremeLevel(energy: 1), splits: 24, lifts: 0))
        return [snapshot(planning, f: 0), snapshot(done, f: 0), snapshot(done, f: 1), snapshot(full, f: 1),
                snapshot(starved, f: 1)]
    }

    /// Catalog level `number`'s play at opening and after its certified plan's commit.
    static func catalogPlays(_ number: Int) throws -> (opening: CrystalQuarryPlay, won: CrystalQuarryPlay) {
        let generated: CrystalQuarryGeneratedLevel = try CrystalQuarryCatalog.levels()[number - 1]
        var play: CrystalQuarryPlay = CrystalQuarryPlay(level: generated.level)
        try play.handle(.begin)
        if play.stage == .tutorial { try play.handle(.dismissTutorial) }
        let opening: CrystalQuarryPlay = play
        for action in generated.solution.actions { try play.apply(action, expecting: play.fingerprint) }
        return (opening, play)
    }

    /// The decoded a_uv.x of vertex `k` of a board mesh.
    static func decoded(_ mesh: Mesh, _ k: Int) -> (material: Material, value: Double, broken: Bool) {
        Material.decode(mesh.uvs[k].x)
    }

    /// The vertex indices of `mesh` whose material is in `materials`.
    static func vertices(_ mesh: Mesh, _ materials: Set<Material>) -> [Int] {
        var result: [Int] = []
        for k in mesh.positions.indices where materials.contains(decoded(mesh, k).material) { result.append(k) }
        return result
    }

    /// The vertices of `mesh` whose material is not in `excluded`, as a sorted set of rounded strings.
    static func key(_ mesh: Mesh, excluding excluded: Set<Material>) -> [String] {
        var keys: [String] = []
        for k in mesh.positions.indices where !excluded.contains(decoded(mesh, k).material) {
            let p: Vec3 = mesh.positions[k]
            let n: Vec3 = mesh.normals[k]
            let uv: Vec2 = mesh.uvs[k]
            keys.append(String(format: "%.9f %.9f %.9f %.6f %.6f %.6f %.9f %.9f", p.x, p.y, p.z, n.x, n.y, n.z,
                               uv.x, uv.y))
        }
        return Set(keys).sorted()
    }

    /// Whether `point` lies in the fitted box.
    static func inBox(_ point: SIMD3<Double>) -> Bool {
        let tolerance: Double = 1e-9
        return point.x >= G.boxLow.x - tolerance && point.x <= G.boxHigh.x + tolerance
            && point.y >= G.boxLow.y - tolerance && point.y <= G.boxHigh.y + tolerance
            && point.z >= G.boxLow.z - tolerance && point.z <= G.boxHigh.z + tolerance
    }

    /// Whether `point` projects inside the view with a margin of at least `margin` on each side.
    static func inView(_ point: SIMD3<Double>, _ camera: CrystalQuarryCamera, margin: Double = 0.05) -> Bool {
        guard let p = G.project(point, camera: camera) else { return false }
        return p.x >= margin && p.x <= 1 - margin && p.y >= margin && p.y <= 1 - margin
    }

    /// Whether `a` and `b` are within `tolerance` (default 1e-12) of each other.
    static func near(_ a: SIMD3<Double>, _ b: SIMD3<Double>, tolerance: Double = 1e-12) -> Bool {
        let d: SIMD3<Double> = a - b
        return (d * d).sum().squareRoot() < tolerance
    }

    /// The number of board vertices off the streams or outside the box (0 for a good mesh); −1 for bad indices.
    static func badBoardVertices(_ mesh: Mesh) -> Int {
        guard indicesAreGood(mesh) else { return -1 }
        var bad: Int = 0
        for k in mesh.positions.indices {
            let p: Vec3 = mesh.positions[k]
            let n: Vec3 = mesh.normals[k]
            let uv: Vec2 = mesh.uvs[k]
            var finite: Bool = true
            for v in [p.x, p.y, p.z, n.x, n.y, n.z, uv.x, uv.y] where !v.isFinite { finite = false }
            let d = decoded(mesh, k)
            var ok: Bool = finite && abs(uv.x - Material.encode(d.material, value: d.value, broken: d.broken)) < 1e-9
            let length: Double = (n.x * n.x + n.y * n.y + n.z * n.z).squareRoot()
            if d.material == .backdrop {
                ok = ok && n.z == 0 && uv.y >= 0 && uv.y <= 1
            } else {
                if d.material.isSolid {
                    ok = ok && abs(length - 1) < 1e-9 && uv.y >= 0 && uv.y <= 30
                } else if d.material.isLine {
                    let seam: Bool = d.material == .seam || d.material == .seamCore
                    ok = ok && abs(n.x) == 1 && n.y == 0 && uv.y >= 0 && uv.y <= 20
                    ok = ok && (seam ? n.z >= 0 && n.z <= 1 : n.z == 0)
                } else {
                    ok = ok && abs(abs(n.x) - 1) < 1e-12 && abs(abs(n.y) - 1) < 1e-12 && n.z == 0 && uv.y == 0
                }
                ok = ok && inBox(SIMD3(p.x, p.y, p.z))
            }
            if !ok { bad += 1 }
        }
        return bad
    }

    /// The number of glow vertices off the glow stream or outside the box; −1 for bad indices.
    static func badGlowVertices(_ mesh: Mesh) -> Int {
        guard indicesAreGood(mesh) else { return -1 }
        var bad: Int = 0
        for k in mesh.positions.indices {
            let n: Vec3 = mesh.normals[k]
            let uv: Vec2 = mesh.uvs[k]
            let p: Vec3 = mesh.positions[k]
            let ok: Bool = n.x >= 0 && n.x <= 1 && n.y >= 0 && n.y <= 1 && n.z >= 0 && n.z <= 1
                && uv.x > 0 && uv.x <= 1 && uv.y >= 0 && uv.y <= 1 && inBox(SIMD3(p.x, p.y, p.z))
            if !ok { bad += 1 }
        }
        return bad
    }

    /// Whether the index list of `mesh` is whole triangles over its vertices.
    static func indicesAreGood(_ mesh: Mesh) -> Bool {
        guard mesh.indices.count % 3 == 0, mesh.normals.count == mesh.positions.count,
              mesh.uvs.count == mesh.positions.count else { return false }
        for index in mesh.indices where Int(index) >= mesh.positions.count { return false }
        return true
    }

    // MARK: Streams and places

    @Test func materialCodesAreTheSharedTableAndRoundTrip() {
        let names: [Material] = [.backdrop, .floor, .floorEdge, .slate, .bevel, .bedrock, .chunkEdge, .fracture,
                                 .fractureGhost, .groove, .seam, .seamCore, .target, .targetFacet, .criticalDisc,
                                 .criticalRing, .plainGem, .planeLine, .selectedPlane, .liftOutline, .sparkle, .dust,
                                 .gaugePlate, .energySpent, .energyLeft, .tick, .pipFilled, .pipHollow, .actionsLit,
                                 .actionsUnlit]
        #expect(Material.allCases == names && names.count == 30)
        for (code, material) in names.enumerated() {
            #expect(material.rawValue == code)
            for value in [0.0, 0.3, 1.0] {
                for broken in [false, true] {
                    let x: Double = Material.encode(material, value: value, broken: broken)
                    let d = Material.decode(x)
                    #expect(d.material == material && d.broken == broken)
                    #expect(abs(d.value - (material.isValued ? value : 0)) < 1e-9)
                    #expect(Int((x + 0.001).rounded(.down)) == code)
                    #expect((x - Double(code) >= 0.375) == broken)
                }
            }
        }
        let valued: Set<Material> = [.slate, .bevel, .seam, .seamCore, .target, .targetFacet, .criticalDisc,
                                     .criticalRing, .plainGem, .liftOutline, .sparkle, .dust, .energySpent,
                                     .energyLeft]
        for material in names { #expect(material.isValued == valued.contains(material)) }
        #expect(Material.decode(Double.nan).material == .backdrop && Material.decode(99.2).material == .backdrop)
    }

    @Test func fitRuleCentresAndTheLift() throws {
        #expect(G.fitScale(width: 12, height: 10) == 0.15 && G.fitScale(width: 4, height: 4) == 0.375)
        #expect(G.fitScale(width: 12, height: 4) == 1.9 / 12)
        let s: Double = G.fitScale(width: 6, height: 5)
        let c: SIMD3<Double> = G.centre(Cell(column: 1, row: 2), width: 6, height: 5, scale: s)
        #expect(Self.near(c, SIMD3((1 + 0.5 - 3) * s, -0.2, 0.1 + (5 - 2 - 0.5) * s)))
        let corner: SIMD3<Double> = G.centre(Cell(column: 0, row: 0), width: 12, height: 10, scale: 0.15)
        #expect(abs(corner.x - (-0.9 + 0.075)) < 1e-12 && abs(corner.z - (1.6 - 0.075)) < 1e-12)
        #expect(G.slabWidth == 1.9 && G.slabHeight == 1.5 && G.ghostLift == 0.05 && G.fullLift == 0.45)
        #expect(G.eye == SIMD3(0, -3.2, 1.6) && G.lookAt == SIMD3(0, 0, 0.75))
        // The cell order: rows bottom to top, outer columns first, ties west first.
        let order: [Cell] = G.cellOrder(width: 5, height: 2)
        let columns: [Int] = [0, 4, 1, 3, 2]
        for (k, cell) in order.enumerated() {
            #expect(cell.row == 1 - k / 5 && cell.column == columns[k % 5])
        }
        #expect(G.cellOrder(width: 12, height: 10).count == 120)
        // The lift: 0.05 while planning (any f), 0.45 · f after the commit.
        let level: CrystalQuarryLevel = try Self.extremeLevel(energy: 99)
        let play: CrystalQuarryPlay = try Self.planned(level, splits: 2, lifts: 1)
        #expect(G.lift(Self.snapshot(play, f: 0)) == 0.05 && G.lift(Self.snapshot(play, f: 1)) == 0.05)
        let done: CrystalQuarryPlay = try Self.committed(play)
        #expect(G.lift(Self.snapshot(done, f: 0)) == 0)
        #expect(abs(G.lift(Self.snapshot(done, f: 0.5)) - 0.225) < 1e-12)
        #expect(G.lift(Self.snapshot(done, f: 1)) == 0.45 && G.lift(Self.snapshot(done, f: 3)) == 0.45)
        #expect(G.lift(Self.snapshot(done, f: Double.nan)) == 0)
    }

    @Test func referencePointsAgreeWithTheElementsAndLieInTheView() throws {
        var snapshots: [Snapshot] = try Self.extremes()
        for number in [1, 41] {
            let plays = try Self.catalogPlays(number)
            snapshots.append(Self.snapshot(plays.opening, f: 0))
            snapshots.append(Self.snapshot(plays.won, f: 1))
        }
        for snapshot in snapshots {
            let points: [CrystalQuarryReferencePoint] = G.referencePoints(snapshot)
            let order: [Element] = G.paintOrder(snapshot)
            let s: Double = snapshot.fitScale
            var kinds: [CrystalQuarryReferencePoint.Kind] = []
            for point in points { kinds.append(point.kind) }
            var criticals: Int = 0
            for node in snapshot.level.nodes where node.kind == .critical { criticals += 1 }
            #expect(kinds.first == .largestChunk)
            #expect(kinds.filter { $0 == .gem }.count == snapshot.level.nodes.count)
            #expect(kinds.filter { $0 == .criticalRing }.count == criticals)
            #expect(kinds.filter { $0 == .selectedPlane }.count == 1)
            #expect(kinds.filter { $0 == .fracture }.count == (snapshot.fractureEdges.isEmpty ? 0 : 1))
            #expect(kinds.filter { $0 == .lifted }.count == snapshot.report.lifted.count)
            for point in points {
                switch point.kind {
                case .largestChunk:
                    #expect(order.contains { $0.kind == .front && Self.near($0.centre, point.centre) })
                    let cell: Cell? = order.first { $0.kind == .front && Self.near($0.centre, point.centre) }?.cell
                    if let cell { #expect(snapshot.report.chunks[cell.row][cell.column] == snapshot.largestChunk) }
                case .gem:
                    #expect(order.contains { $0.kind == .gem && $0.item == point.index
                        && Self.near($0.centre, point.centre) })
                case .criticalRing:
                    let gem: Element? = order.first { $0.kind == .gem && $0.item == point.index }
                    #expect(gem != nil && Self.near(point.centre, (gem?.centre ?? SIMD3(9, 9, 9))
                        + SIMD3(0.27 * s, 0, 0)))
                case .selectedPlane:
                    let index: Int = try #require(snapshot.level.planes.firstIndex(of: snapshot.selected))
                    #expect(order.contains { $0.kind == .plane && $0.item == index
                        && Self.near($0.centre, point.centre) })
                case .fracture:
                    #expect(order.contains { $0.kind == .fracture && $0.item == 0
                        && Self.near($0.centre, point.centre) })
                case .lifted:
                    let name: Cell = snapshot.report.lifted[point.index]
                    let place: SIMD3<Double> = G.centre(name, width: snapshot.level.width,
                                                        height: snapshot.level.height, scale: s)
                    #expect(Self.near(point.centre, place + SIMD3(0, 0, G.lift(snapshot))))
                    #expect(order.contains { $0.kind == .liftOutline && $0.cell == name && $0.lifted
                        && Self.near($0.centre, point.centre) })
                case .gaugeMargin:
                    #expect(Self.near(point.centre, SIMD3(-0.925, -0.34, -0.08)))
                case .actionsBar:
                    #expect(order.contains { $0.kind == .actionsBar && $0.item == 0
                        && Self.near($0.centre, point.centre) })
                    #expect(Self.near(point.centre, SIMD3(-0.95 + 0.5 * 1.9 / Double(snapshot.budget), -0.342, -0.3)))
                }
                #expect(Self.inBox(point.centre))
                for aspect in Self.aspects {
                    let camera: CrystalQuarryCamera = G.camera(aspect: aspect)
                    #expect(Self.inView(point.centre, camera), "\(point.kind) at \(aspect)")
                    let clip: Vec4 = camera.viewProjection * Vec4(point.centre.x, point.centre.y, point.centre.z, 1)
                    let projected: SIMD2<Double> = try #require(G.project(point.centre, camera: camera))
                    #expect(abs(projected.x - (clip.x / clip.w + 1) / 2) < 1e-9)
                    #expect(abs(projected.y - (1 - clip.y / clip.w) / 2) < 1e-9)
                }
            }
        }
    }

    // MARK: Bounds and budgets

    @Test func extremeSnapshotsAreFiniteInsideTheBoxAndWithinTheBudgets() throws {
        let snapshots: [Snapshot] = try Self.extremes()
        #expect(!snapshots[0].isCommitted && snapshots[0].report.lifted.count == 4)
        #expect(snapshots[2].isCommitted && snapshots[4].stage == .failed)
        #expect(snapshots[3].report.steps.count == 24 && snapshots[3].actionsLeft == 0)
        for snapshot in snapshots {
            #expect(snapshot.level.width == 12 && snapshot.level.height == 10)
            for tier in CrystalQuarryTier.all {
                let part: CrystalQuarryColouredMesh = G.boardPart(snapshot, tier: tier)
                #expect(part.colours.count == part.mesh.positions.count && !part.mesh.indices.isEmpty)
                #expect(part.mesh == G.board(snapshot, tier: tier))
                #expect(Self.badBoardVertices(part.mesh) == 0, "\(tier.name)")
                for colour in part.colours {
                    #expect(colour.x >= 0 && colour.x <= 1 && colour.y >= 0 && colour.y <= 1 && colour.w == 1)
                }
                let glow: Mesh = G.glow(snapshot, tier: tier)
                #expect(Self.badGlowVertices(glow) == 0)
                #expect(glow.positions.isEmpty == (tier.glowShells == 0))
                #expect(part.mesh.positions.count <= Self.limits[tier.index], "\(tier.name)")
                #expect(glow.positions.count <= Self.glowLimit, "\(tier.name)")
            }
        }
        for tier in CrystalQuarryTier.all { #expect(G.drawCalls(tier) == [2, 2, 1][tier.index]) }
    }

    @Test func catalogLevelsAreFiniteAndInsideTheBoxAtEveryTier() throws {
        for number in Self.catalogNumbers {
            let plays = try Self.catalogPlays(number)
            #expect(plays.opening.stage == .playing && plays.won.stage == .won)
            for snapshot in [Self.snapshot(plays.opening, f: 0), Self.snapshot(plays.won, f: 1)] {
                for tier in CrystalQuarryTier.all {
                    let mesh: Mesh = G.board(snapshot, tier: tier)
                    #expect(Self.badBoardVertices(mesh) == 0 && !mesh.indices.isEmpty, "level \(number) \(tier.name)")
                    #expect(mesh.positions.count <= Self.limits[tier.index])
                    let glow: Mesh = G.glow(snapshot, tier: tier)
                    #expect(Self.badGlowVertices(glow) == 0 && glow.positions.count <= Self.glowLimit)
                }
            }
        }
    }

    @Test func cameraHoldsTheBoxWithAFivePercentMarginAndHandlesAZeroSizeView() {
        for aspect in Self.aspects {
            let camera: CrystalQuarryCamera = G.camera(aspect: aspect)
            #expect(camera.eye == SIMD3(0, -3.2, 1.6) && camera.target == SIMD3(0, 0, 0.75))
            for index in 0..<8 { #expect(Self.inView(G.corner(index), camera), "corner \(index) at \(aspect)") }
            // The slab's corners, the highest lift and the gauge's corners.
            let points: [SIMD3<Double>] = [SIMD3(-0.95, -0.2, 0.1), SIMD3(0.95, -0.2, 1.6), SIMD3(0.95, -0.2, 2.05),
                                           SIMD3(-0.95, -0.34, -0.36), SIMD3(0.95, -0.34, 0)]
            for point in points { #expect(Self.inView(point, camera), "\(point) at \(aspect)") }
            #expect(camera.fovY > 0 && camera.fovY < Double.pi && camera.near > 0 && camera.far > camera.near)
            #expect(camera.viewProjection == camera.projection * camera.view)
        }
        #expect(G.boxLow == SIMD3(-1.05, -0.36, -0.38) && G.boxHigh == SIMD3(1.05, 0.32, 2.1))
        #expect(G.aspectRange == 0.4...2.5)
        for aspect in [0.0, -1.0, Double.nan, Double.infinity] {
            let camera: CrystalQuarryCamera = G.camera(aspect: aspect)
            #expect(camera.aspect == 1 && camera.fovY.isFinite)
            var finite: Bool = true
            for column in [camera.viewProjection.c0, camera.viewProjection.c1, camera.viewProjection.c2,
                           camera.viewProjection.c3] {
                for v in [column.x, column.y, column.z, column.w] where !v.isFinite { finite = false }
            }
            #expect(finite)
            #expect(G.project(SIMD3(0, -0.2, 0.85), camera: camera) != nil)
        }
        #expect(G.camera(aspect: 100).aspect == 10)
        #expect(G.project(SIMD3(.nan, 0, 0), camera: G.camera(aspect: 1)) == nil)
    }

    @Test func dustStaysOutOfTheOuterTenthOfTheFrameAndCountsFollowTheTier() throws {
        let snapshots: [Snapshot] = try Self.extremes()
        let reach: Double = G.dustDrift + G.dustHalf
        for snapshot in [snapshots[0], snapshots[2]] {
            let rich = G.decorationPoints(snapshot, tier: CrystalQuarryTier.of(0))
            let middle = G.decorationPoints(snapshot, tier: CrystalQuarryTier.of(1))
            let plain = G.decorationPoints(snapshot, tier: CrystalQuarryTier.of(2))
            #expect(rich.dust.count == 64 && middle.dust.count == 32 && plain.dust.isEmpty)
            #expect(plain.sparkle.isEmpty && rich.sparkle.count == (snapshot.report.exposedNodes.isEmpty
                && snapshot.report.exposedSeams.isEmpty ? 0 : 48))
            for aspect in Self.aspects {
                let camera: CrystalQuarryCamera = G.camera(aspect: aspect)
                for mote in rich.dust {
                    for dx in [-reach, reach] {
                        for dz in [-reach, reach] {
                            #expect(Self.inView(mote.centre + SIMD3(dx, 0, dz), camera, margin: 0.1))
                        }
                    }
                }
            }
        }
        let won: Snapshot = Self.snapshot(try Self.catalogPlays(1).won, f: 1)
        #expect(G.decorationPoints(won, tier: CrystalQuarryTier.of(0)).sparkle.count == 48)
        #expect(G.decorationPoints(won, tier: CrystalQuarryTier.of(1)).sparkle.count == 24)
    }

    @Test func backdropFillsTheViewAndCarriesItsGradient() throws {
        let mesh: Mesh = G.board(try Self.extremes()[0], tier: CrystalQuarryTier.of(0))
        var heights: [Double] = []
        var corners: [SIMD3<Double>] = []
        for k in Self.vertices(mesh, [.backdrop]) {
            heights.append(mesh.uvs[k].y)
            let p: Vec3 = mesh.positions[k]
            corners.append(SIMD3(p.x, p.y, p.z))
        }
        #expect(heights.count == 4 && heights.contains(0) && heights.contains(1))
        for aspect in [0.25, 1.0, 4.0] {
            let camera: CrystalQuarryCamera = G.camera(aspect: aspect)
            var low: SIMD2<Double> = SIMD2(1, 1)
            var high: SIMD2<Double> = SIMD2(0, 0)
            for corner in corners {
                let p: SIMD2<Double> = try #require(G.project(corner, camera: camera))
                low = SIMD2(min(low.x, p.x), min(low.y, p.y))
                high = SIMD2(max(high.x, p.x), max(high.y, p.y))
            }
            #expect(low.x <= 0 && low.y <= 0 && high.x >= 1 && high.y >= 1, "aspect \(aspect)")
            let top: Double = G.backdropHeight(view: SIMD2(0.02, 0.02), camera: camera)
            let bottom: Double = G.backdropHeight(view: SIMD2(0.5, 0.98), camera: camera)
            #expect(top > 0.5 && top < 1 && bottom > 0 && bottom < 0.5)
        }
        let low: Vec4 = G.backdropColour(height: 0)
        let high: Vec4 = G.backdropColour(height: 1)
        #expect(abs(low.x - CrystalQuarryPalette.quarryLow.x) < 1e-12)
        #expect(abs(high.z - CrystalQuarryPalette.quarryHigh.z) < 1e-12)
        let half: Vec4 = G.backdropColour(height: 0.5)
        #expect(abs(half.y - (low.y + high.y) / 2) < 1e-12 && G.backdropColour(height: Double.nan) == low)
    }

    // MARK: Order

    /// The phase of an element kind in the drawing order (the per-cell kinds share phase 2, lifted elements phase 7).
    static func phase(_ element: Element) -> Int {
        if element.lifted && element.kind != .glow { return 7 }
        switch element.kind {
        case .backdrop: return 0
        case .floor: return 1
        case .groove: return 1
        case .side, .top, .bevel, .front, .chunkEdge, .fracture: return 2
        case .seam: return 3
        case .gem: return 4
        case .plane: return 5
        case .liftOutline: return 6
        case .sparkle: return 8
        case .dust: return 9
        case .gauge: return 10
        case .pip: return 11
        case .actionsBar: return 12
        case .glow: return 13
        }
    }

    /// The rank of a per-cell kind within its cell.
    static func cellStep(_ kind: Element.Kind) -> Int {
        switch kind {
        case .side: return 0
        case .top: return 1
        case .bevel: return 2
        case .front: return 3
        case .chunkEdge: return 4
        default: return 5
        }
    }

    @Test func elementsFollowThePaintersOrder() throws {
        for snapshot in try Self.extremes() {
            let order: [Element] = G.paintOrder(snapshot)
            let w: Int = snapshot.level.width
            #expect(order[0].kind == .backdrop && order[1].kind == .floor)
            let cells: [Cell] = G.cellOrder(width: w, height: snapshot.level.height)
            var rank: [Cell: Int] = [:]
            for (k, cell) in cells.enumerated() { rank[cell] = k }
            var lastPhase: Int = 0
            var last: (cell: Int, step: Int) = (-1, 0)
            var counts: [Int] = Array(repeating: 0, count: Element.Kind.allCases.count)
            var liftedSeen: [Cell] = []
            for element in order {
                #expect(element.index == counts[element.kind.rawValue])
                counts[element.kind.rawValue] += 1
                let phase: Int = Self.phase(element)
                #expect(phase >= lastPhase, "\(element.kind) after phase \(lastPhase)")
                lastPhase = phase
                if phase == 2 {
                    let cell: Cell = try #require(element.cell)
                    let r: Int = try #require(rank[cell])
                    let step: Int = Self.cellStep(element.kind)
                    #expect(r > last.cell || (r == last.cell && step >= last.step))
                    #expect(snapshot.report.lifted.contains(snapshot.pieceOf(cell)) == false)
                    last = (r, step)
                }
                if element.lifted && element.kind == .liftOutline, let name = element.cell { liftedSeen.append(name) }
            }
            // One front per cell; grooves only after the commit, one per fracture edge.
            #expect(counts[Element.Kind.front.rawValue] == cells.count)
            #expect(counts[Element.Kind.side.rawValue] == cells.count)
            #expect(counts[Element.Kind.groove.rawValue] == (snapshot.isCommitted ? snapshot.fractureEdges.count : 0))
            #expect(counts[Element.Kind.fracture.rawValue] == snapshot.fractureEdges.count)
            #expect(counts[Element.Kind.chunkEdge.rawValue] == snapshot.chunkEdges.count)
            #expect(counts[Element.Kind.seam.rawValue] == snapshot.level.seams.count)
            #expect(counts[Element.Kind.gem.rawValue] == snapshot.level.nodes.count)
            #expect(counts[Element.Kind.plane.rawValue] == snapshot.level.planes.count)
            #expect(counts[Element.Kind.actionsBar.rawValue] == snapshot.budget)
            // The lifted pieces by lowest row from H − 1 up.
            #expect(liftedSeen.count == snapshot.report.lifted.count)
            var previous: Int = Int.max
            for name in liftedSeen {
                var lowest: Int = 0
                for row in 0..<snapshot.level.height {
                    for column in 0..<w where snapshot.report.pieces[row][column] == name { lowest = max(lowest, row) }
                }
                #expect(lowest <= previous)
                previous = lowest
            }
            #expect(order.last?.kind == .glow)
        }
    }

    // MARK: Tiers, lift, failures

    @Test func tiersDifferOnlyInBevelsSparkleDustAndGlow() throws {
        let snapshots: [Snapshot] = try Self.extremes()
        for snapshot in [snapshots[0], snapshots[2]] {
            let order: [Element] = G.paintOrder(snapshot)
            let reference: [String] = Self.key(G.board(snapshot, tier: CrystalQuarryTier.of(0)),
                                               excluding: Self.tiered)
            for tier in CrystalQuarryTier.all {
                let mesh: Mesh = G.board(snapshot, tier: tier)
                #expect(Self.key(mesh, excluding: Self.tiered) == reference, "\(tier.name)")
                #expect(Self.vertices(mesh, [.bevel]).isEmpty == (tier.bevelSegments == 0))
                #expect(Self.vertices(mesh, [.dust]).isEmpty == (tier.dust == 0))
            }
            #expect(G.paintOrder(snapshot) == order)
        }
        // Bevels are 0.06·s wide on every boundary side at the bevelled tiers; the parted insets are 0.02·s.
        for snapshot in [snapshots[0], snapshots[3]] {
            let layout: G.Layout = G.Layout(snapshot)
            let s: Double = snapshot.fitScale
            for tier in CrystalQuarryTier.all {
                for cell in layout.order {
                    let frame: G.Frame = G.frame(cell, layout, tier: tier)
                    var insets: Double = 0
                    var bevels: Double = 0
                    for direction in [CrystalQuarryDirection.east, .west] {
                        let n: Cell = cell.moved(direction)
                        let chunks: [[Int]] = snapshot.report.chunks
                        if snapshot.isCommitted && frame.otherPiece[direction.rawValue]
                            && chunks[n.row][n.column] == chunks[cell.row][cell.column] {
                            insets += 0.02 * s
                        }
                        let boundary: Bool = n.column < 0 || n.column >= 12 || frame.otherPiece[direction.rawValue]
                        if tier.bevelSegments > 0 && boundary { bevels += 0.06 * s }
                    }
                    #expect(abs(frame.x1 - frame.x0 - (s - insets)) < 1e-12)
                    #expect(abs(frame.inner(.east) - frame.inner(.west) - (s - insets - bevels)) < 1e-12)
                }
            }
        }
    }

    @Test func theGhostAndTheCommittedLift() throws {
        let snapshots: [Snapshot] = try Self.extremes()
        for (snapshot, lift) in [(snapshots[0], 0.05), (snapshots[1], 0.0), (snapshots[2], 0.45)] {
            let s: Double = snapshot.fitScale
            for element in G.paintOrder(snapshot) where element.kind == .front {
                let cell: Cell = try #require(element.cell)
                let place: SIMD3<Double> = G.centre(cell, width: 12, height: 10, scale: s)
                let lifted: Bool = snapshot.isLifted(snapshot.pieceOf(cell))
                #expect(element.lifted == lifted)
                #expect(Self.near(element.centre, place + SIMD3(0, 0, lifted ? lift : 0)))
            }
            let mesh: Mesh = G.board(snapshot, tier: CrystalQuarryTier.of(1))
            let committed: Bool = snapshot.isCommitted
            #expect(Self.vertices(mesh, [.fractureGhost]).isEmpty == committed)
            #expect(Self.vertices(mesh, [.fracture]).isEmpty == !committed)
            #expect(Self.vertices(mesh, [.groove]).isEmpty == !committed)
            for k in Self.vertices(mesh, [.liftOutline]) where !Self.decoded(mesh, k).broken {
                #expect(Self.decoded(mesh, k).value == (committed ? 1 : 0))
            }
        }
    }

    @Test func eachFailureIsMarkedOnAFailedPlayOnly() throws {
        let snapshots: [Snapshot] = try Self.extremes()
        // Planning (a predicted failure exists) and a won level: nothing broken.
        let won: Snapshot = Self.snapshot(try Self.catalogPlays(21).won, f: 1)
        for snapshot in [snapshots[0], won] {
            let mesh: Mesh = G.board(snapshot, tier: CrystalQuarryTier.of(0))
            var broken: Int = 0
            for k in mesh.positions.indices where Self.decoded(mesh, k).broken { broken += 1 }
            #expect(broken == 0)
        }
        // Energy: the failing step's fracture lines and the split piece's outline.
        let starved: Snapshot = snapshots[4]
        let failure: CrystalQuarryFailure = try #require(starved.failure)
        #expect(failure.code == "energy")
        let mesh: Mesh = G.board(starved, tier: CrystalQuarryTier.of(2))
        var brokenMaterials: Set<Material> = []
        for k in mesh.positions.indices where Self.decoded(mesh, k).broken {
            brokenMaterials.insert(Self.decoded(mesh, k).material)
        }
        #expect(brokenMaterials == [.fracture, .liftOutline])
        // Buried: the start plan's commit of a catalog level marks the buried target's star.
        var play: CrystalQuarryPlay = try Self.catalogPlays(1).opening
        try play.apply(.commit, expecting: play.fingerprint)
        let buried: Snapshot = Self.snapshot(play, f: 1)
        #expect(buried.failure?.code == "buried")
        let star: Mesh = G.board(buried, tier: CrystalQuarryTier.of(0))
        var marked: Set<Material> = []
        for k in star.positions.indices where Self.decoded(star, k).broken {
            marked.insert(Self.decoded(star, k).material)
        }
        #expect(marked == [.target])
    }

    @Test func seamsCarryTheirExposureAndFractureProximity() throws {
        let snapshot: Snapshot = try Self.extremes()[2]
        let mesh: Mesh = G.board(snapshot, tier: CrystalQuarryTier.of(0))
        var crossing: Bool = false
        for seam in snapshot.level.seams {
            let samples: [(t: Double, proximity: Double)] = G.seamSamples(seam, G.Layout(snapshot))
            #expect(samples.first?.t == 0 && samples.last?.t == 1)
            for k in 1..<samples.count { #expect(samples[k].t > samples[k - 1].t) }
            for sample in samples where sample.proximity == 1 { crossing = true }
        }
        var top: Double = 0
        for k in Self.vertices(mesh, [.seam, .seamCore]) { top = max(top, mesh.normals[k].z) }
        #expect(top == (crossing ? 1 : 0))
        for k in Self.vertices(mesh, [.seam]) {
            let value: Double = Self.decoded(mesh, k).value
            #expect(value == 0 || value == 0.5 || value == 1)
        }
    }

    @Test func theFallbackIsTheLevel2BoardInPaletteColours() throws {
        let snapshot: Snapshot = try Self.extremes()[2]
        let fallback: CrystalQuarryColouredMesh = G.fallback(snapshot)
        #expect(fallback.mesh == G.board(snapshot, tier: CrystalQuarryTier.of(2)))
        #expect(fallback.colours.count == fallback.mesh.positions.count)
        let slate: Vec4 = CrystalQuarryPalette.slate
        for k in Self.vertices(fallback.mesh, [.slate]) {
            let c: Vec4 = fallback.colours[k]
            #expect(abs(c.x - slate.x) < 0.1 && abs(c.y - slate.y) < 0.1 && abs(c.z - slate.z) < 0.1)
        }
        for k in Self.vertices(fallback.mesh, [.actionsLit, .actionsUnlit, .gaugePlate]) {
            let expected: Vec4 = Self.decoded(fallback.mesh, k).material.colour()
            #expect(fallback.colours[k] == expected)
        }
    }

    @Test func glowShellsPerTierAroundGemsSeamsAndCommittedFractures() throws {
        let snapshots: [Snapshot] = try Self.extremes()
        let planning: Snapshot = snapshots[0]
        let committed: Snapshot = snapshots[2]
        #expect(G.glow(planning, tier: CrystalQuarryTier.of(2)).positions.isEmpty)
        let one: Mesh = G.glow(committed, tier: CrystalQuarryTier.of(1))
        let two: Mesh = G.glow(committed, tier: CrystalQuarryTier.of(0))
        #expect(two.positions.count > one.positions.count && !one.positions.isEmpty)
        let fracture: SIMD3<Double> = CrystalQuarryGlowKind.fracture.slot
        var committedFractures: Int = 0
        for n in two.normals where Self.near(SIMD3(n.x, n.y, n.z), fracture, tolerance: 1e-6) {
            committedFractures += 1
        }
        var planningFractures: Int = 0
        for n in G.glow(planning, tier: CrystalQuarryTier.of(0)).normals
        where Self.near(SIMD3(n.x, n.y, n.z), fracture, tolerance: 1e-6) {
            planningFractures += 1
        }
        #expect(planningFractures == 0 && committedFractures > 0)
        // The gem annuli lie within 0.32 … 0.5·s of their gem.
        let s: Double = committed.fitScale
        for element in G.paintOrder(committed) where element.kind == .glow && element.cell != nil {
            #expect(element.item <= CrystalQuarryGlowKind.plain.rawValue)
        }
        var items: Int = 0
        for item in G.glowItems(G.Layout(committed)) where !item.band {
            #expect(abs(item.radius - 0.32 * s) < 1e-12 && item.radius + 2 * 0.09 * s <= 0.5 * s + 1e-12)
            items += 1
        }
        #expect(items == committed.level.nodes.count)
    }

    // MARK: Eased shell levels (feature 536, R02-G24-06, T-R02G2406-004; FR-R02G2406-004; research R4)

    /// The glow kind a shell key draws in `snapshot`: the node's kind for a gem, `.seam` or `.fracture`.
    static func kind(_ key: CrystalQuarryShellKey, _ snapshot: Snapshot) -> CrystalQuarryGlowKind {
        switch key {
        case .gem(let index):
            let node: CrystalQuarryNode = snapshot.level.nodes[index]
            return node.kind == .target ? .target : (node.kind == .critical ? .critical : .plain)
        case .seam:
            return .seam
        case .fracture:
            return .fracture
        }
    }

    @Test func nilShellLevelsAndTodaysLevelsGiveTodaysMesh() throws {
        let snapshots: [Snapshot] = try Self.extremes()
        for (index, snapshot) in snapshots.enumerated() {
            var lights: CrystalQuarryLights = CrystalQuarryLights(reducedFlash: false)
            lights.settle(to: snapshot)
            let keys: [CrystalQuarryShellKey] = G.glowKeys(snapshot)
            #expect(lights.shells.count == keys.count, "snapshot \(index)")
            for tier in CrystalQuarryTier.all {
                let today: CrystalQuarryColouredMesh = G.glowPart(snapshot, tier: tier)
                #expect(G.glowPart(snapshot, tier: tier, shells: nil) == today, "snapshot \(index)")
                #expect(G.glow(snapshot, tier: tier, shells: nil) == today.mesh, "snapshot \(index)")
                // The settled lights' levels are today's factors: the same mesh, bit for bit.
                #expect(G.glowPart(snapshot, tier: tier, shells: lights.shells) == today, "snapshot \(index)")
                #expect(G.glowPart(snapshot, tier: tier, shells: [:]) == today, "snapshot \(index)")
                // Levels above 1 clamp to 1: today's mesh.
                var high: [CrystalQuarryShellKey: Double] = [:]
                for key in keys { high[key] = 7 }
                #expect(G.glowPart(snapshot, tier: tier, shells: high) == today, "snapshot \(index)")
            }
        }
    }

    @Test func glowKeysFollowTheDrawingOrderOfTheGlowElements() throws {
        var snapshots: [Snapshot] = try Self.extremes()
        for number in Self.catalogNumbers {
            let plays: (opening: CrystalQuarryPlay, won: CrystalQuarryPlay) = try Self.catalogPlays(number)
            snapshots.append(Self.snapshot(plays.opening, f: 0))
            snapshots.append(Self.snapshot(plays.won, f: 1))
        }
        var fractures: Int = 0
        for (index, snapshot) in snapshots.enumerated() {
            let keys: [CrystalQuarryShellKey] = G.glowKeys(snapshot)
            var elements: [Element] = []
            for element in G.paintOrder(snapshot) where element.kind == .glow { elements.append(element) }
            #expect(keys.count == elements.count, "snapshot \(index)")
            // Expected independently: every gem, every exposed seam, then after a commit the first 64 fractures.
            var expected: [CrystalQuarryShellKey] = []
            for node in snapshot.level.nodes.indices { expected.append(.gem(node)) }
            for seam in snapshot.level.seams.indices where snapshot.report.exposedSeams.contains(seam) {
                expected.append(.seam(seam))
            }
            if snapshot.isCommitted {
                for edge in 0..<min(snapshot.fractureEdges.count, 64) { expected.append(.fracture(edge)) }
            }
            #expect(keys == expected, "snapshot \(index)")
            for (k, key) in keys.enumerated() where k < elements.count {
                #expect(elements[k].item == Self.kind(key, snapshot).rawValue, "snapshot \(index), key \(k)")
                if case .fracture = key { fractures += 1 }
            }
        }
        #expect(fractures > 0)
    }

    @Test func fractionalShellLevelsScaleTheShellFactor() throws {
        let snapshots: [Snapshot] = try Self.extremes()
        let committed: Snapshot = snapshots[2]
        let keys: [CrystalQuarryShellKey] = G.glowKeys(committed)
        for tier in CrystalQuarryTier.all {
            let today: Mesh = G.glow(committed, tier: tier)
            // A uniform level scales every factor and changes nothing else.
            for level in [0.25, 0.5, 0.75] {
                var levels: [CrystalQuarryShellKey: Double] = [:]
                for key in keys { levels[key] = level }
                let eased: Mesh = G.glow(committed, tier: tier, shells: levels)
                #expect(G.glowPart(committed, tier: tier, shells: levels).mesh == eased)
                #expect(eased.positions == today.positions && eased.normals == today.normals)
                #expect(eased.indices == today.indices)
                for k in eased.uvs.indices {
                    #expect(eased.uvs[k].y == today.uvs[k].y)
                    #expect(abs(eased.uvs[k].x - today.uvs[k].x * level) < 1e-6, "tier \(tier.index), \(level)")
                }
                #expect(Self.badGlowVertices(eased) == 0)
            }
            guard tier.glowShells > 0 else {
                #expect(today.positions.isEmpty)
                continue
            }
            // One gem at half its level: only its annuli change, each factor halved.
            let gem: CrystalQuarryShellKey = .gem(0)
            let eased: Mesh = G.glow(committed, tier: tier, shells: [gem: 0.5])
            #expect(eased.positions == today.positions && eased.indices == today.indices)
            let layout: G.Layout = G.Layout(committed)
            let centre: SIMD3<Double> = layout.gemCentre(0)
            let outer: Double = (G.targetRadius + G.gemGlowGrowth * Double(tier.glowShells)) * committed.fitScale
            var changed: Int = 0
            for k in eased.uvs.indices where eased.uvs[k].x != today.uvs[k].x {
                #expect(abs(eased.uvs[k].x - today.uvs[k].x * 0.5) < 1e-6)
                let p: Vec3 = eased.positions[k]
                let d: SIMD3<Double> = SIMD3(p.x, p.y, p.z) - centre
                #expect((d * d).sum().squareRoot() <= outer + 1e-4, "a changed vertex lies on gem 0's annuli")
                changed += 1
            }
            #expect(changed > 0)
        }
    }

    @Test func fadingShellsAreDrawnAndShellsAtZeroAreNot() throws {
        let tier: CrystalQuarryTier = CrystalQuarryTier.of(0)
        let snapshots: [Snapshot] = try Self.extremes()
        let planning: Snapshot = snapshots[0]
        let committed: Snapshot = snapshots[1]
        let committedKeys: [CrystalQuarryShellKey] = G.glowKeys(committed)
        let planningKeys: [CrystalQuarryShellKey] = G.glowKeys(planning)
        var fractureKeys: [CrystalQuarryShellKey] = []
        for key in committedKeys {
            if case .fracture = key { fractureKeys.append(key) }
        }
        #expect(!fractureKeys.isEmpty && fractureKeys.count <= G.glowFractureLimit)
        // The committed fractures fading out over the planning snapshot (the same plan) are drawn after today's items,
        // ascending, at the planning snapshot's fracture lines.
        var fading: [CrystalQuarryShellKey: Double] = [:]
        for key in committedKeys { fading[key] = 1 }
        let items: [(item: G.GlowItem, level: Double)] = G.shellItems(G.Layout(planning), fading)
        var drawn: [CrystalQuarryShellKey] = []
        for entry in items { drawn.append(entry.item.key) }
        #expect(drawn == planningKeys + fractureKeys)
        let withFading: Mesh = G.glow(planning, tier: tier, shells: fading)
        #expect(withFading.positions.count > G.glow(planning, tier: tier).positions.count)
        #expect(Self.badGlowVertices(withFading) == 0)
        // Half-faded fractures: the same vertices, their factors halved.
        var half: [CrystalQuarryShellKey: Double] = [:]
        for key in fractureKeys { half[key] = 0.5 }
        let halfMesh: Mesh = G.glow(planning, tier: tier, shells: half)
        #expect(halfMesh.positions == withFading.positions)
        // A shell at level 0 (or a non-finite level) is not drawn; a missing key keeps today's level.
        let today: Mesh = G.glow(planning, tier: tier)
        #expect(G.glow(planning, tier: tier, shells: [.gem(0): 0]).positions.count < today.positions.count)
        #expect(G.glow(planning, tier: tier, shells: [.gem(0): .nan]) == G.glow(planning, tier: tier,
                                                                                shells: [.gem(0): 0]))
        #expect(G.glow(planning, tier: tier, shells: [.gem(0): -1]) == G.glow(planning, tier: tier,
                                                                              shells: [.gem(0): 0]))
        var dark: [CrystalQuarryShellKey: Double] = [:]
        for key in planningKeys { dark[key] = 0 }
        #expect(G.glow(planning, tier: tier, shells: dark).positions.isEmpty)
        // Keys the snapshot cannot place are ignored; level-2 stays empty.
        let ignored: [CrystalQuarryShellKey: Double] = [.gem(99): 1, .gem(-1): 1, .seam(99): 1, .fracture(-1): 1,
                                                        .fracture(4_096): 1]
        #expect(G.glow(planning, tier: tier, shells: ignored) == today)
        #expect(G.glow(committed, tier: CrystalQuarryTier.of(2), shells: fading).positions.isEmpty)
        // The lights fading out of the commit into the planning snapshot draw every step between.
        for reduced in [false, true] {
            var lights: CrystalQuarryLights = CrystalQuarryLights(reducedFlash: reduced)
            lights.settle(to: committed)
            var frames: Int = 0
            while lights.shells.count > planningKeys.count && frames < 60 {
                lights.step(toward: planning, elapsed: 1.0 / 60)
                let mesh: Mesh = G.glow(planning, tier: tier, shells: lights.shells)
                let expected: Int = lights.shells.count == planningKeys.count ? today.positions.count
                    : withFading.positions.count
                #expect(mesh.positions.count == expected)
                frames += 1
            }
            #expect(frames == (reduced ? 27 : 9))
            #expect(G.glow(planning, tier: tier, shells: lights.shells) == today)
        }
    }

    @Test func everyShellOfALevelFadingAtOnceStaysWithinTheGlowBudget() throws {
        let snapshots: [Snapshot] = try Self.extremes()
        for (index, snapshot) in snapshots.enumerated() {
            // Every gem, every seam and the first 64 fracture keys at once, drawn where the snapshot can place them.
            var levels: [CrystalQuarryShellKey: Double] = [:]
            for node in snapshot.level.nodes.indices { levels[.gem(node)] = 1 }
            for seam in snapshot.level.seams.indices { levels[.seam(seam)] = 1 }
            for edge in 0..<G.glowFractureLimit { levels[.fracture(edge)] = 1 }
            for tier in CrystalQuarryTier.all {
                let glow: Mesh = G.glow(snapshot, tier: tier, shells: levels)
                #expect(glow.positions.count <= Self.glowLimit, "snapshot \(index), \(tier.name)")
                #expect(Self.badGlowVertices(glow) == 0, "snapshot \(index), \(tier.name)")
                #expect(glow.positions.count >= G.glow(snapshot, tier: tier).positions.count)
            }
        }
    }
}
