// ErosionPainterSceneGeometryTests — feature 523 (R02-G23-03) T-R02G2303-003 (FR-R02G2303-001, 002, 003, 006;
// SC-R02G2303-003; clarifications Q1–Q3, Q5; research R4–R7, R10, R14). The terrain geometry: the fit rule, cell
// centres and heights to z; every vertex, normal and uv finite and every board vertex but the backdrop's inside the
// fitted box for the extreme snapshots (4 × 4 and 16 × 16 grids, heights 0 … 60 with deposits above the ceiling,
// epochs 1 and 32, 1 and 32 canyon cells, flows to 112, 14 clouds, every cell streaming) at every tier, with the
// streams the shaders decode and the vertex budgets of research R14 (48 000, 24 000 and 12 000 board vertices, at most
// 2 000 glow vertices, draw calls 2, 2 and 1); seeded snapshots (seeds 2_523 and 2_528) finite and bounded; the
// painter's order of the elements and of the emitted terrain; the reference points equal to element centres and inside
// the view; the camera holding the box with a margin of at least 5 % for aspects 0.4 … 2.5 and a zero-size view
// handled; tiers differing only in tessellation, rims, walls, dashes, rain, particles and glow; streak width, value and
// dashes by flow; the shown epoch; each failure marked on a failed play only; the fallback and the glow. Explicit
// types, plain loops.
//
// Feature 526 (R02-G23-06) T-R02G2306-004 (FR-R02G2306-004; SC-R02G2306-003; clarification Q2; research R3) adds: nil
// shell levels, and the settled lights' levels, give today's glow mesh bit for bit (every extreme snapshot, every
// tier); fractional levels set each shell's factor (ring factor × level) and change nothing else; a fading pool or
// canyon outline is drawn at its element's place, a shell at level 0 or a non-finite level is not, a missing key keeps
// today's level, levels above 1 clamp, an outlet the level lacks and a cell off the board are ignored; a fade-out draws
// every step until the shells drop.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import ErosionPainterCore

@Suite struct ErosionPainterSceneGeometryTests {
    typealias G = ErosionPainterSceneGeometry
    typealias Snapshot = ErosionPainterSceneSnapshot
    typealias Material = ErosionPainterMaterial
    typealias Cell = ErosionPainterCell
    typealias Drain = ErosionPainterDrain

    /// The seven aspects checked.
    static let aspects: [Double] = [0.4, 0.6, 0.8, 1.0, 1.5, 2.0, 2.5]

    /// The materials whose geometry, uv or presence depends on the tier.
    static let tiered: Set<Material> = [.top, .wall, .skirt, .water, .fall, .rain, .weather]

    /// The board vertex limits by tier (research R14).
    static let limits: [Int] = [48_000, 24_000, 12_000]

    /// A grid of `width` × `height` filled by `value(column, row)`.
    static func grid(_ width: Int, _ height: Int, _ value: (Int, Int) -> Int) -> [[Int]] {
        var rows: [[Int]] = []
        for row in 0..<height {
            var line: [Int] = []
            for column in 0..<width { line.append(value(column, row)) }
            rows.append(line)
        }
        return rows
    }

    /// A drain grid filled by `drain(column, row)`.
    static func drains(_ width: Int, _ height: Int, _ drain: (Int, Int) -> Drain) -> [[Drain]] {
        var rows: [[Drain]] = []
        for row in 0..<height {
            var line: [Drain] = []
            for column in 0..<width { line.append(drain(column, row)) }
            rows.append(line)
        }
        return rows
    }

    /// A checked level of the given shape (the "already won" rule off: a test level).
    static func level(width: Int, height: Int, heights: [[Int]], outlets: [Cell], ridges: [ErosionPainterRidge],
                      basin: [Cell], canyon: [ErosionPainterCanyonCell], editable: [Cell], fixedRain: [Cell],
                      epochs: Int, budget: Int) throws -> ErosionPainterLevel {
        try ErosionPainterLevel(id: "geometry-test", seed: 1, difficulty: 1, width: width, height: height,
                                heights: heights, floor: 0, ceiling: 60, outlets: outlets, ridges: ridges,
                                basin: basin, canyon: canyon, drainageTolerance: 0, depthTolerance: 0,
                                editable: editable, reserve: 64, maxClouds: 6, fixedRain: fixedRain, rainAmount: 8,
                                erosionRate: 4, capacity: 8, epochs: epochs, budget: budget, tutorial: false,
                                refusingAWin: false, rainSites: nil)
    }

    /// A report of `epochs` epochs over the given grids (each epoch the same drains and flow, its heights shifted by
    /// the epoch, one unit deposited on every third cell and 3 exported).
    static func report(width: Int, height: Int, start: [[Int]], final: [[Int]], drains: [[Drain]], flow: [[Int]],
                       epochs: Int, failure: ErosionPainterFailure?) -> ErosionPainterReport {
        var list: [ErosionPainterEpoch] = []
        let zero: [[Int]] = grid(width, height) { _, _ in 0 }
        let deposit: [[Int]] = grid(width, height) { c, r in (c + r) % 3 == 0 ? 1 : 0 }
        for e in 1...epochs {
            let heights: [[Int]] = e == 1 ? start : grid(width, height) { c, r in max(start[r][c] - (e % 3), 0) }
            list.append(ErosionPainterEpoch(index: e, heights: heights, drains: drains, flow: flow, eroded: zero,
                                            deposited: deposit, exported: 3))
        }
        var ground: Int = 0
        for line in final { for value in line { ground += value } }
        return ErosionPainterReport(startHeights: start, epochs: list, finalHeights: final, finalDrains: drains,
                                    ledger: ErosionPainterLedger(ground: ground, reserve: 12, exported: 3 * epochs),
                                    basinWater: 0, failure: failure)
    }

    /// A snapshot of the given parts (the unchecked initialiser).
    static func snapshot(_ level: ErosionPainterLevel, _ arrangement: ErosionPainterArrangement,
                         _ report: ErosionPainterReport, failure: ErosionPainterFailure? = nil,
                         stage: ErosionPainterStage = .playing, actionsLeft: Int = 0,
                         shownEpoch: Int = 32) -> Snapshot {
        Snapshot(level: level, arrangement: arrangement, report: report, failure: failure, stage: stage,
                 actionsLeft: actionsLeft, shownEpoch: shownEpoch, levelNumber: 1, time: 0)
    }

    /// The 16 × 16 extreme: heights 0 and 60 in a checkerboard (row 10 ends at 70, a deposit above the ceiling),
    /// 3 outlets on the bottom edge, 32 canyon cells, 8 fixed rain cells and 6 placed clouds (14 clouds), 32 epochs,
    /// every cell streaming (rows 0 … 14 south, row 15 east to an outlet) with flows 1 … 112, budget 24.
    static func large(failure: ErosionPainterFailure? = nil, stage: ErosionPainterStage = .won,
                      shownEpoch: Int = 32) throws -> Snapshot {
        let w: Int = 16
        let start: [[Int]] = grid(w, w) { c, r in (c + r) % 2 == 0 ? 60 : 0 }
        let final: [[Int]] = grid(w, w) { c, r in r == 10 ? 70 : start[r][c] }
        let outlets: [Cell] = [Cell(column: 3, row: 15), Cell(column: 8, row: 15), Cell(column: 15, row: 15)]
        var canyon: [ErosionPainterCanyonCell] = []
        for r in 5...6 {
            for c in 0..<w { canyon.append(ErosionPainterCanyonCell(cell: Cell(column: c, row: r), drain: .south,
                                                                    targetHeight: 10)) }
        }
        var fixed: [Cell] = []
        for c in 0..<8 { fixed.append(Cell(column: c, row: 2)) }
        var clouds: [Cell] = []
        for c in 8..<14 { clouds.append(Cell(column: c, row: 2)) }
        let level: ErosionPainterLevel = try level(
            width: w, height: w, heights: start, outlets: outlets,
            ridges: [ErosionPainterRidge(cell: Cell(column: 0, row: 0), guardHeight: 60),
                     ErosionPainterRidge(cell: Cell(column: 15, row: 0), guardHeight: 30)],
            basin: [Cell(column: 1, row: 0), Cell(column: 2, row: 0)], canyon: canyon,
            editable: [Cell(column: 4, row: 4), Cell(column: 5, row: 4)], fixedRain: fixed, epochs: 32, budget: 24)
        let field: [[Drain]] = drains(w, w) { c, r in
            if r < 15 { return .toward(.south) }
            if let index = outlets.firstIndex(of: Cell(column: c, row: r)) { return .outlet(index) }
            return .toward(.east)
        }
        let flow: [[Int]] = grid(w, w) { c, r in c == 0 && r == 0 ? 112 : (r * w + c) * 7 % 111 + 1 }
        let report = report(width: w, height: w, start: start, final: final, drains: field, flow: flow, epochs: 32,
                            failure: failure)
        return snapshot(level, ErosionPainterArrangement(edits: [], clouds: clouds), report, failure: failure,
                        stage: stage, actionsLeft: 24, shownEpoch: shownEpoch)
    }

    /// The 4 × 4 extreme: one epoch, outlets on the north edge (1, 0) and the south-east corner (3, 3), a ridge, a
    /// basin pit and another pit holding pools, one canyon cell, a fixed and a placed cloud, flows to 112, budget 1.
    static func small(failure: ErosionPainterFailure? = nil, stage: ErosionPainterStage = .playing,
                      shownEpoch: Int = 1) throws -> Snapshot {
        let w: Int = 4
        let start: [[Int]] = [[0, 10, 60, 55], [40, 30, 20, 50], [45, 25, 5, 35], [60, 15, 10, 0]]
        let final: [[Int]] = grid(w, w) { c, r in c == 2 && r == 1 ? 70 : start[r][c] }
        let outlets: [Cell] = [Cell(column: 1, row: 0), Cell(column: 3, row: 3)]
        let level: ErosionPainterLevel = try level(
            width: w, height: w, heights: start, outlets: outlets,
            ridges: [ErosionPainterRidge(cell: Cell(column: 3, row: 0), guardHeight: 58)],
            basin: [Cell(column: 2, row: 2)],
            canyon: [ErosionPainterCanyonCell(cell: Cell(column: 1, row: 2), drain: .west, targetHeight: 10)],
            editable: [Cell(column: 0, row: 2)], fixedRain: [Cell(column: 0, row: 1)], epochs: 1, budget: 1)
        let field: [[Drain]] = drains(w, w) { c, r in
            if c == 1 && r == 0 { return .outlet(0) }
            if c == 3 && r == 3 { return .outlet(1) }
            if (c == 2 && r == 2) || (c == 0 && r == 0) { return .pit }
            if r == 0 { return .toward(c == 0 ? .east : .west) }
            if r == 3 { return .toward(.east) }
            return .toward(.south)
        }
        let flow: [[Int]] = grid(w, w) { c, r in c == 2 && r == 2 ? 112 : 3 + c + 5 * r }
        let report = report(width: w, height: w, start: start, final: final, drains: field, flow: flow, epochs: 1,
                            failure: failure)
        return snapshot(level, ErosionPainterArrangement(edits: [], clouds: [Cell(column: 2, row: 1)]), report,
                        failure: failure, stage: stage, actionsLeft: 1, shownEpoch: shownEpoch)
    }

    /// A seeded snapshot of a W × H grid (4 … 16 each) from `random`: random heights 0 … 60 (final ones up to 70),
    /// drains toward random neighbours, outlets or pits, flows 0 … 112, 1 … 32 epochs and 1 … 32 canyon cells.
    static func seeded(_ random: inout SeededRandom) throws -> Snapshot {
        let w: Int = random.int(4...16)
        let h: Int = random.int(4...16)
        let start: [[Int]] = grid(w, h) { _, _ in random.int(0...60) }
        let final: [[Int]] = grid(w, h) { _, _ in random.int(0...70) }
        let outlet: Cell = Cell(column: random.int(0...(w - 1)), row: h - 1)
        var canyon: [ErosionPainterCanyonCell] = []
        let count: Int = random.int(1...min(32, w * (h - 1)))
        var k: Int = 0
        while canyon.count < count {
            let cell: Cell = Cell(column: k % w, row: k / w)
            canyon.append(ErosionPainterCanyonCell(cell: cell, drain: .south, targetHeight: random.int(0...60)))
            k += 1
        }
        let epochs: Int = random.int(1...32)
        let level: ErosionPainterLevel = try level(width: w, height: h, heights: start, outlets: [outlet], ridges: [],
                                                   basin: [], canyon: canyon, editable: [],
                                                   fixedRain: [Cell(column: 0, row: h - 1) == outlet
                                                       ? Cell(column: w - 1, row: h - 1) : Cell(column: 0, row: h - 1)],
                                                   epochs: epochs, budget: random.int(1...24))
        let field: [[Drain]] = drains(w, h) { c, r in
            if Cell(column: c, row: r) == outlet { return .outlet(0) }
            let pick: Int = random.int(0...4)
            if pick == 4 { return .pit }
            let d: ErosionPainterDirection = ErosionPainterDirection.allCases[pick]
            let n: Cell = Cell(column: c, row: r).moved(d)
            return n.column >= 0 && n.column < w && n.row >= 0 && n.row < h ? .toward(d) : .pit
        }
        let flow: [[Int]] = grid(w, h) { _, _ in random.int(0...112) }
        let report = report(width: w, height: h, start: start, final: final, drains: field, flow: flow,
                            epochs: epochs, failure: nil)
        return snapshot(level, ErosionPainterArrangement(edits: [], clouds: []), report,
                        shownEpoch: random.int(0...epochs))
    }

    /// The extreme snapshots of the task.
    static func extremes() throws -> [Snapshot] {
        [try small(), try large(), try large(shownEpoch: 0), try small(shownEpoch: 0),
         try small(failure: .flood(epoch: 1, cell: Cell(column: 2, row: 2), flow: 112), stage: .failed),
         try large(failure: .depth(cell: Cell(column: 0, row: 5), height: 0, target: 10, tolerance: 0),
                   stage: .result)]
    }

    /// The decoded a_uv.x of vertex `k` of a board mesh.
    static func decoded(_ mesh: Mesh, _ k: Int) -> (material: Material, value: Double, broken: Bool) {
        Material.decode(mesh.uvs[k].x)
    }

    /// The vertex positions of `mesh` whose material is in `materials` (and whose broken mark is `broken`, when given).
    static func positions(_ mesh: Mesh, _ materials: Set<Material>, broken: Bool? = nil) -> [SIMD3<Double>] {
        var result: [SIMD3<Double>] = []
        for k in mesh.positions.indices {
            let d = decoded(mesh, k)
            guard materials.contains(d.material) else { continue }
            if let broken, d.broken != broken { continue }
            let p: Vec3 = mesh.positions[k]
            result.append(SIMD3(p.x, p.y, p.z))
        }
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
    static func inView(_ point: SIMD3<Double>, _ camera: ErosionPainterCamera, margin: Double = 0.05) -> Bool {
        guard let p = G.project(point, camera: camera) else { return false }
        return p.x >= margin && p.x <= 1 - margin && p.y >= margin && p.y <= 1 - margin
    }

    /// Whether `a` and `b` are within 1e-12 of each other.
    static func near(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Bool {
        let d: SIMD3<Double> = a - b
        return (d * d).sum().squareRoot() < 1e-12
    }

    /// The number of board vertices off the streams or outside the box (0 for a good mesh); also checks the indices.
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
                    ok = ok && abs(length - 1) < 1e-9 && uv.y >= 0 && uv.y <= 1
                } else if d.material.isRibbon {
                    ok = ok && abs(n.x) == 1 && n.y == 0 && n.z == 0 && uv.y >= 0 && uv.y <= 6
                } else {
                    ok = ok && abs(abs(n.x) - 1) < 1e-12 && abs(abs(n.y) - 1) < 1e-12 && n.z == 0 && uv.y == 0
                }
                ok = ok && inBox(SIMD3(p.x, p.y, p.z))
            }
            if !ok { bad += 1 }
        }
        return bad
    }

    /// The number of glow vertices off the glow stream or outside the box.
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
        let names: [Material] = [.backdrop, .bedrock, .top, .wall, .skirt, .sediment, .basin, .canyonOutline,
                                 .canyonGhost, .chevron, .ridgeCrest, .guardLine, .water, .fall, .pool, .rain, .outlet,
                                 .cloud, .anchor, .weather, .gaugePlate, .ground, .reserve, .exported, .tick,
                                 .pipFilled, .pipHollow, .actionsLit, .actionsUnlit]
        #expect(Material.allCases == names && names.count == 29)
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
        let valued: Set<Material> = [.top, .wall, .skirt, .sediment, .canyonOutline, .ridgeCrest, .water, .fall,
                                     .pool, .rain, .weather, .ground, .reserve, .exported, .pipFilled, .pipHollow]
        for material in names { #expect(material.isValued == valued.contains(material)) }
    }

    @Test func fitRuleCentresAndHeightsToZ() {
        #expect(G.fitScale(width: 4, height: 4) == 1.9 / 4 && G.fitScale(width: 8, height: 16) == 1.9 / 16)
        let s: Double = G.fitScale(width: 4, height: 8)
        let c: SIMD3<Double> = G.centre(Cell(column: 1, row: 2), width: 4, height: 8, scale: s)
        #expect(Self.near(c, SIMD3((1 + 0.5 - 2) * s, 0.05 + (4 - 2 - 0.5) * s, 0)))
        let corner: SIMD3<Double> = G.centre(Cell(column: 0, row: 0), width: 16, height: 16, scale: 1.9 / 16)
        #expect(abs(corner.x - (-0.95 + 0.95 / 16)) < 1e-12 && abs(corner.y - (1.0 - 0.95 / 16)) < 1e-12)
        #expect(G.topZ(0, floor: 0) == 0.02 && abs(G.topZ(40, floor: 0) - 0.82) < 1e-12)
        #expect(abs(G.topZ(64, floor: 0) - 1.3) < 1e-12 && abs(G.topZ(70, floor: 0) - 1.3) < 1e-12)
        #expect(abs(G.topZ(17, floor: 5) - 0.26) < 1e-12 && G.topZ(3, floor: 5) == 0.02)
        #expect(G.boardSide == 1.9 && G.cloudAltitude == 1.42)
        #expect(G.eye == SIMD3(0, -2.3, 3.0) && G.lookAt == SIMD3(0, -0.2, 0.35))
        // The cell order: rows far to near, outer columns first, ties west first.
        let order: [Cell] = G.cellOrder(width: 5, height: 2)
        let columns: [Int] = [0, 4, 1, 3, 2]
        for (k, cell) in order.enumerated() {
            #expect(cell.row == k / 5 && cell.column == columns[k % 5])
        }
        #expect(G.cellOrder(width: 16, height: 16).count == 256)
    }

    @Test func referencePointsAgreeWithTheElementsAndLieInTheView() throws {
        var snapshots: [Snapshot] = try Self.extremes()
        snapshots.append(try ErosionPainterExperienceCore.opening(number: 1).snapshotForRendering)
        for snapshot in snapshots {
            let points: [ErosionPainterReferencePoint] = G.referencePoints(snapshot)
            let order: [ErosionPainterElement] = G.paintOrder(snapshot)
            let s: Double = snapshot.fitScale
            #expect(points.first?.kind == .gridCentre && Self.near(points[0].centre, SIMD3(0, 0.05, 0)))
            var kinds: [ErosionPainterReferencePoint.Kind] = []
            for point in points { kinds.append(point.kind) }
            #expect(kinds.filter { $0 == .outlet }.count == snapshot.level.outlets.count)
            #expect(kinds.filter { $0 == .ridge }.count == snapshot.level.ridges.count)
            #expect(kinds.filter { $0 == .basin }.count == snapshot.level.basin.count)
            #expect(kinds.filter { $0 == .cloud }.count == G.rainCells(snapshot).count)
            for point in points {
                switch point.kind {
                case .highestTop:
                    var best: Int = 0
                    for line in snapshot.shownHeights { for value in line { best = max(best, value) } }
                    #expect(abs(point.centre.z - G.topZ(best, floor: snapshot.level.floor)) < 1e-12)
                    #expect(order.contains { $0.kind == .top && Self.near($0.centre, point.centre) })
                case .outlet:
                    #expect(order.contains { $0.kind == .outlet && $0.item == point.index
                        && Self.near($0.centre, point.centre) })
                case .ridge:
                    let cell: Cell = snapshot.level.ridges[point.index].cell
                    let top: SIMD3<Double> = G.topCentre(cell, snapshot)
                    #expect(Self.near(point.centre, top + SIMD3(-0.2 * s, 0, 0.04 * s)))
                case .basin:
                    let cell: Cell = snapshot.level.basin[point.index]
                    #expect(order.contains { $0.kind == .basin && $0.cell == cell
                        && Self.near($0.centre, point.centre) })
                case .cloud:
                    let cell: Cell = G.rainCells(snapshot)[point.index].cell
                    let base: ErosionPainterElement? = order.first { $0.kind == .cloud && $0.cell == cell }
                    #expect(base != nil && abs(point.centre.x - (base?.centre.x ?? 9)) < 1e-12)
                    #expect(point.centre.z > G.cloudAltitude && point.centre.z < 1.6)
                case .streak:
                    #expect(order.contains { $0.kind == .streak && Self.near($0.centre, point.centre) })
                case .ledgerMargin:
                    #expect(Self.near(point.centre, SIMD3(-0.925, -1.12, 0)))
                case .actionsBar:
                    #expect(order.contains { $0.kind == .actionsBar && $0.item == 0
                        && Self.near($0.centre, point.centre) })
                    #expect(Self.near(point.centre, SIMD3(-0.95 + 0.5 * 1.9 / Double(snapshot.budget), -1.34, 0)))
                case .gridCentre:
                    break
                }
                for aspect in Self.aspects {
                    let camera: ErosionPainterCamera = G.camera(aspect: aspect)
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
        for snapshot in try Self.extremes() {
            for tier in ErosionPainterTier.all {
                let part: ErosionPainterColouredMesh = G.boardPart(snapshot, tier: tier)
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
                #expect(glow.positions.count <= 2_000)
            }
        }
        // The 16 × 16 extreme (won: every canyon outline glows) with its draw calls.
        let large: Snapshot = try Self.large()
        #expect(large.isWon && large.largestFlow == 112 && large.epochsRun == 32)
        for tier in ErosionPainterTier.all {
            #expect(G.drawCalls(tier) == [2, 2, 1][tier.index])
            #expect(G.board(large, tier: tier).positions.count <= Self.limits[tier.index])
        }
    }

    @Test func seededSnapshotsAreFiniteAndInsideTheBox() throws {
        for seed in [UInt64(2_523), UInt64(2_528)] {
            var random: SeededRandom = SeededRandom(seed: seed)
            for _ in 0..<8 {
                let snapshot: Snapshot = try Self.seeded(&random)
                for tier in ErosionPainterTier.all {
                    let mesh: Mesh = G.board(snapshot, tier: tier)
                    #expect(Self.badBoardVertices(mesh) == 0, "seed \(seed) \(tier.name)")
                    #expect(mesh.positions.count <= Self.limits[tier.index])
                    #expect(Self.badGlowVertices(G.glow(snapshot, tier: tier)) == 0)
                }
            }
        }
    }

    @Test func catalogLevelsAreFiniteAndInsideTheBoxAtEveryTier() throws {
        for number in [1, 21, 41, 61, 81] {
            let snapshot: Snapshot = try ErosionPainterExperienceCore.opening(number: number).snapshotForRendering
            for tier in ErosionPainterTier.all {
                let mesh: Mesh = G.board(snapshot, tier: tier)
                #expect(Self.badBoardVertices(mesh) == 0 && !mesh.indices.isEmpty, "level \(number) \(tier.name)")
                #expect(Self.badGlowVertices(G.glow(snapshot, tier: tier)) == 0)
            }
        }
    }

    @Test func cameraHoldsTheBoxWithAFivePercentMarginAndHandlesAZeroSizeView() {
        for aspect in Self.aspects {
            let camera: ErosionPainterCamera = G.camera(aspect: aspect)
            #expect(camera.eye == SIMD3(0, -2.3, 3.0) && camera.target == SIMD3(0, -0.2, 0.35))
            for index in 0..<8 { #expect(Self.inView(G.corner(index), camera), "corner \(index) at \(aspect)") }
            #expect(camera.fovY > 0 && camera.fovY < Double.pi && camera.near > 0 && camera.far > camera.near)
        }
        #expect(G.boxLow == SIMD3(-1.05, -1.45, 0) && G.boxHigh == SIMD3(1.05, 1.05, 1.6))
        #expect(G.aspectRange == 0.4...2.5)
        for aspect in [0.0, -1.0, Double.nan, Double.infinity] {
            let camera: ErosionPainterCamera = G.camera(aspect: aspect)
            #expect(camera.aspect == 1 && camera.fovY.isFinite)
            var finite: Bool = true
            for column in [camera.viewProjection.c0, camera.viewProjection.c1, camera.viewProjection.c2,
                           camera.viewProjection.c3] {
                for v in [column.x, column.y, column.z, column.w] where !v.isFinite { finite = false }
            }
            #expect(finite)
            #expect(G.project(SIMD3(0, 0.05, 0), camera: camera) != nil)
        }
        #expect(G.camera(aspect: 100).aspect == 10)
        #expect(G.project(SIMD3(.nan, 0, 0), camera: G.camera(aspect: 1)) == nil)
    }

    @Test func weatherStaysOutOfTheOuterTenthOfTheFrame() {
        let particles = G.particles(ErosionPainterTier.of(0))
        #expect(particles.count == 64 && G.particles(ErosionPainterTier.of(1)).count == 32)
        #expect(G.particles(ErosionPainterTier.of(2)).isEmpty)
        let reach: Double = G.weatherDrift + G.weatherHalf
        for aspect in Self.aspects {
            let camera: ErosionPainterCamera = G.camera(aspect: aspect)
            for particle in particles {
                #expect(particle.centre.z >= 1.45 && particle.centre.z <= 1.6)
                for dx in [-reach, reach] {
                    for dy in [-reach, reach] {
                        #expect(Self.inView(particle.centre + SIMD3(dx, dy, 0), camera, margin: 0.1))
                    }
                }
            }
        }
    }

    @Test func backdropFillsTheViewAndCarriesItsGradientAndSunsetBand() throws {
        let mesh: Mesh = G.board(try Self.small(), tier: ErosionPainterTier.of(0))
        var heights: [Double] = []
        for k in mesh.positions.indices where Self.decoded(mesh, k).material == .backdrop {
            heights.append(mesh.uvs[k].y)
        }
        #expect(heights.count == 4 && heights.contains(0) && heights.contains(1))
        for aspect in [0.25, 1.0, 4.0] {
            let camera: ErosionPainterCamera = G.camera(aspect: aspect)
            var low: SIMD2<Double> = SIMD2(1, 1)
            var high: SIMD2<Double> = SIMD2(0, 0)
            for corner in Self.positions(mesh, [.backdrop]) {
                let p: SIMD2<Double> = try #require(G.project(corner, camera: camera))
                low = SIMD2(min(low.x, p.x), min(low.y, p.y))
                high = SIMD2(max(high.x, p.x), max(high.y, p.y))
            }
            #expect(low.x <= 0 && low.y <= 0 && high.x >= 1 && high.y >= 1, "aspect \(aspect)")
            let h: Double = G.backdropHeight(view: SIMD2(0.5, 0.95), camera: camera)
            #expect(h > 0 && h < 0.5)
        }
        let bottom: Vec4 = G.backdropColour(height: 0)
        let top: Vec4 = G.backdropColour(height: 1)
        let sky: Vec4 = ErosionPainterPalette.skyLow
        #expect(abs(bottom.x - sky.x) < 1e-6 && abs(top.z - ErosionPainterPalette.skyHigh.z) < 1e-6)
        // The band peaks at 0.62 with a 35 % mix toward sunset.
        let base: Vec4 = G.mix(ErosionPainterPalette.skyLow, ErosionPainterPalette.skyHigh, 0.62)
        let expected: Vec4 = G.mix(base, ErosionPainterPalette.sunset, 0.35)
        let band: Vec4 = G.backdropColour(height: 0.62)
        #expect(abs(band.x - expected.x) < 1e-12 && band.x > G.backdropColour(height: 0.3).x)
    }

    // MARK: Order

    @Test func elementsFollowThePaintersOrder() throws {
        typealias E = ErosionPainterElement
        for snapshot in try Self.extremes() {
            let order: [E] = G.paintOrder(snapshot)
            #expect(order[0].kind == .backdrop && order[1].kind == .bedrock)
            let cells: [Cell] = G.cellOrder(width: snapshot.level.width, height: snapshot.level.height)
            var rank: [Cell: Int] = [:]
            for (k, cell) in cells.enumerated() { rank[cell] = k }
            var last: (cell: Int, kind: Int) = (-1, 0)
            var tail: Int = E.Kind.outlet.rawValue
            var counts: [Int] = Array(repeating: 0, count: E.Kind.allCases.count)
            for element in order {
                #expect(element.index == counts[element.kind.rawValue])
                counts[element.kind.rawValue] += 1
                let raw: Int = element.kind.rawValue
                if raw >= E.Kind.skirt.rawValue && raw <= E.Kind.rain.rawValue {
                    let cell: Cell = try #require(element.cell)
                    let r: Int = try #require(rank[cell])
                    #expect(r > last.cell || (r == last.cell && raw >= last.kind))
                    #expect(tail == E.Kind.outlet.rawValue, "terrain after the outlets")
                    last = (r, raw)
                } else if raw >= E.Kind.outlet.rawValue {
                    #expect(raw >= tail)
                    tail = raw
                }
            }
            // One top per cell; a streak half per streaming cell and per donor.
            #expect(counts[E.Kind.top.rawValue] == cells.count && counts[E.Kind.wall.rawValue] == cells.count)
            var halves: Int = 0
            for cell in cells {
                if G.outgoing(cell, snapshot) != nil { halves += 1 }
                halves += G.donors(cell, snapshot).count
            }
            #expect(counts[E.Kind.streak.rawValue] == halves)
            #expect(order.last?.kind == .glow || G.glowItems(snapshot).isEmpty)
        }
    }

    @Test func terrainTrianglesComeCellByCellAndOverlaysFollowTheirTop() throws {
        let snapshot: Snapshot = try Self.large()
        let cells: [Cell] = G.cellOrder(width: 16, height: 16)
        var rank: [Int: Int] = [:]
        for (k, cell) in cells.enumerated() { rank[cell.row * 16 + cell.column] = k }
        let s: Double = snapshot.fitScale
        for tier in ErosionPainterTier.all {
            let mesh: Mesh = G.board(snapshot, tier: tier)
            var last: Int = -1
            var backwards: Int = 0
            var sawCloud: Bool = false
            var terrainAfterCloud: Int = 0
            var t: Int = 0
            while t < mesh.indices.count {
                var mid: SIMD3<Double> = SIMD3(0, 0, 0)
                for j in 0..<3 {
                    let p: Vec3 = mesh.positions[Int(mesh.indices[t + j])]
                    mid += SIMD3(p.x, p.y, p.z) / 3
                }
                let material: Material = Self.decoded(mesh, Int(mesh.indices[t])).material
                t += 3
                if material == .cloud { sawCloud = true }
                guard [Material.top, .sediment, .basin, .canyonOutline, .pool].contains(material) else { continue }
                if sawCloud { terrainAfterCloud += 1 }
                let column: Int = Int(((mid.x + 0.95) / s).rounded(.down))
                let row: Int = Int(((1.0 - mid.y) / s).rounded(.down))
                let r: Int = rank[min(max(row, 0), 15) * 16 + min(max(column, 0), 15)] ?? 0
                if r < last { backwards += 1 }
                last = max(last, r)
            }
            #expect(backwards == 0 && terrainAfterCloud == 0, "\(tier.name)")
        }
    }

    @Test func aSolidEmitsItsFarSideFirst() throws {
        // A cloud dome: every triangle facing away from the eye comes before every triangle facing it.
        var parts: G.Parts = G.Parts()
        try G.dome(&parts, centre: SIMD3(0, 0, 1.42), radius: 0.1, code: G.code(.cloud))
        let dome: Mesh = parts.built().mesh
        var front: Bool = false
        var late: Int = 0
        var k: Int = 0
        while k < dome.indices.count {
            var normal: SIMD3<Double> = SIMD3(0, 0, 0)
            var middle: SIMD3<Double> = SIMD3(0, 0, 0)
            for j in 0..<3 {
                let n: Vec3 = dome.normals[Int(dome.indices[k + j])]
                let p: Vec3 = dome.positions[Int(dome.indices[k + j])]
                normal += SIMD3(n.x, n.y, n.z)
                middle += SIMD3(p.x, p.y, p.z) / 3
            }
            k += 3
            if G.dot(normal, G.eye - middle) > 0 { front = true } else if front { late += 1 }
        }
        #expect(front && late == 0)
    }

    // MARK: Tiers, streaks and the shown epoch

    @Test func tiersDifferOnlyInTessellationRimsWallsDashesRainParticlesAndGlow() throws {
        for snapshot in [try Self.small(), try Self.large()] {
            let order: [ErosionPainterElement] = G.paintOrder(snapshot)
            var meshes: [Mesh] = []
            for tier in ErosionPainterTier.all {
                meshes.append(G.board(snapshot, tier: tier))
                #expect(G.paintOrder(snapshot) == order)
            }
            let base: [String] = Self.key(meshes[0], excluding: Self.tiered)
            for mesh in meshes { #expect(Self.key(mesh, excluding: Self.tiered) == base) }
            let rainCells: Int = G.rainCells(snapshot).count
            for (index, tier) in ErosionPainterTier.all.enumerated() {
                let mesh: Mesh = meshes[index]
                #expect(Self.positions(mesh, [.weather]).count == 4 * tier.particles)
                #expect(Self.positions(mesh, [.rain]).count == 4 * tier.rainStreaks * rainCells)
                // Every top-coded vertex lies at its cell's exact z(h); rims exist only at the bevelled tiers.
                var off: Int = 0
                var walls: Int = 0
                for k in mesh.positions.indices {
                    let d = Self.decoded(mesh, k)
                    if d.material == .wall { walls += 1 }
                    guard d.material == .top else { continue }
                    guard tier.bevelled else { continue }
                    let p: Vec3 = mesh.positions[k]
                    let s: Double = snapshot.fitScale
                    let column: Int = Int((p.x / s + Double(snapshot.level.width) / 2).rounded(.down))
                    let row: Int = Int((Double(snapshot.level.height) / 2 - (p.y - 0.05) / s).rounded(.down))
                    let z: Double = G.topZ(snapshot.shownHeights[row][column], floor: snapshot.level.floor)
                    if abs(p.z - z) > 1e-9 { off += 1 }
                }
                #expect(off == 0, "\(tier.name)")
                #expect(walls > 0)
                let topCount: Int = Self.positions(mesh, [.top]).count
                let n: Int = tier.subdivisions + 1
                #expect(topCount <= snapshot.level.width * snapshot.level.height * (tier.bevelled ? n * n : 4))
            }
        }
    }

    @Test func streaksCarryFlowInWidthValueAndDashes() throws {
        let snapshot: Snapshot = try Self.small()
        let s: Double = snapshot.fitScale
        #expect(abs(G.streakWidth(112, snapshot) - 0.24 * s) < 1e-12)
        #expect(abs(G.streakWidth(0, snapshot) - 0.06 * s) < 1e-12)
        // Cell (1, 1) drains south with flow 3 + 1 + 5 = 9; its outgoing half at each tier.
        let source: Cell = Cell(column: 1, row: 1)
        let f: Int = 9
        #expect(G.flow(source, snapshot) == f && G.outgoing(source, snapshot)?.direction == .south)
        for tier in ErosionPainterTier.all {
            var parts: G.Parts = G.Parts()
            try G.streak(&parts, receiverOrSource: source, source: 1 * 4 + 1, snapshot, tier: tier)
            let mesh: Mesh = parts.built().mesh
            var xs: [Double] = []
            var dashes: Double = 0
            for k in mesh.positions.indices {
                xs.append(mesh.positions[k].x)
                dashes = max(dashes, mesh.uvs[k].y)
                let d = Self.decoded(mesh, k)
                #expect(d.material == .water && abs(d.value - Double(f) / 112) < 1e-9)
            }
            let width: Double = (xs.max() ?? 0) - (xs.min() ?? 0)
            #expect(abs(width - G.streakWidth(f, snapshot)) < 1e-12)
            #expect(abs(dashes - Double(tier.dashes(flow: f, largest: 112)) * 0.5) < 1e-12)
            #expect(mesh.positions.count == (tier.bevelled ? 6 : 4))
        }
        // The pit with the largest flow holds a pool of radius 0.3·s valued 1.
        let mesh: Mesh = G.board(snapshot, tier: ErosionPainterTier.of(1))
        var pools: [Double] = []
        for k in mesh.positions.indices where Self.decoded(mesh, k).material == .pool {
            pools.append(Self.decoded(mesh, k).value)
        }
        #expect(pools.count == 8 && pools.contains(1))
        // At level-2 a fall strip goes down a higher donor's wall.
        #expect(!Self.positions(G.board(snapshot, tier: ErosionPainterTier.of(2)), [.fall]).isEmpty)
        #expect(Self.positions(G.board(snapshot, tier: ErosionPainterTier.of(0)), [.fall]).isEmpty)
    }

    @Test func theShownEpochSelectsTheDrawnValues() throws {
        let zero: Snapshot = try Self.large(shownEpoch: 0)
        let tier: ErosionPainterTier = ErosionPainterTier.of(0)
        let empty: Mesh = G.board(zero, tier: tier)
        #expect(Self.positions(empty, [.water, .fall, .pool, .sediment]).isEmpty)
        var zs: Set<Int> = []
        for p in Self.positions(empty, [.top]) { zs.insert(Int((p.z * 1000).rounded())) }
        #expect(zs == [20, 1220])
        let last: Snapshot = try Self.large()
        let full: Mesh = G.board(last, tier: tier)
        zs = []
        for p in Self.positions(full, [.top]) { zs.insert(Int((p.z * 1000).rounded())) }
        #expect(zs == [20, 1220, 1300])
        var sediment: Int = 0
        for line in last.sediment { for d in line where d > 0 { sediment += 1 } }
        #expect(Self.positions(full, [.sediment]).count == 4 * sediment && sediment > 0)
        // The ledger segments are proportional to the shown ledger.
        let ledger: ErosionPainterLedger = last.shownLedger
        var lengths: [Material: Double] = [:]
        for material in [Material.ground, .reserve, .exported] {
            let xs: [Double] = Self.positions(full, [material]).map { $0.x }
            lengths[material] = (xs.max() ?? 0) - (xs.min() ?? 0)
        }
        let total: Double = Double(ledger.total)
        #expect(abs((lengths[.ground] ?? 0) - 1.8 * Double(ledger.ground) / total) < 1e-9)
        #expect(abs((lengths[.exported] ?? 0) - 1.8 * Double(ledger.exported) / total) < 1e-9)
        #expect(Self.positions(full, [.tick]).count == 16)
    }

    // MARK: Failures

    @Test func eachFailureKindIsMarkedOnAFailedPlayOnly() throws {
        let tier: ErosionPainterTier = ErosionPainterTier.of(1)
        let flood: ErosionPainterFailure = .flood(epoch: 1, cell: Cell(column: 2, row: 2), flow: 112)
        let ridge: ErosionPainterFailure = .ridge(epoch: 1, cell: Cell(column: 3, row: 0), height: 40, guardHeight: 50)
        let drainage: ErosionPainterFailure = .drainage(cell: Cell(column: 1, row: 2), drain: .toward(.south),
                                                        target: .west, mismatches: 1, tolerance: 0)
        let depth: ErosionPainterFailure = .depth(cell: Cell(column: 1, row: 2), height: 25, target: 10, tolerance: 0)
        for failure in [flood, ridge, drainage, depth] {
            let playing: Mesh = G.board(try Self.small(failure: failure, stage: .playing), tier: tier)
            #expect(Self.positions(playing, Set(Material.allCases), broken: true).isEmpty, "\(failure) while playing")
            for stage in [ErosionPainterStage.failed, .result] {
                let snapshot: Snapshot = try Self.small(failure: failure, stage: stage)
                let mesh: Mesh = G.board(snapshot, tier: tier)
                var broken: Set<Material> = []
                for k in mesh.positions.indices where Self.decoded(mesh, k).broken {
                    broken.insert(Self.decoded(mesh, k).material)
                }
                switch failure {
                case .flood:
                    #expect(broken == [.pool])
                    let ring: [SIMD3<Double>] = Self.positions(mesh, [.pool], broken: true)
                    var mid: SIMD3<Double> = SIMD3(0, 0, 0)
                    for p in ring { mid += p / Double(ring.count) }
                    let top: SIMD3<Double> = G.topCentre(Cell(column: 2, row: 2), snapshot)
                    #expect(ring.count == 4 && abs(mid.x - top.x) < 1e-12 && abs(mid.y - top.y) < 1e-12)
                case .ridge:
                    #expect(broken == [.ridgeCrest, .guardLine])
                case .drainage:
                    #expect(broken == [.canyonOutline, .chevron])
                case .depth:
                    #expect(broken == [.canyonGhost])
                    let ghost: [SIMD3<Double>] = Self.positions(mesh, [.canyonGhost], broken: true)
                    #expect(ghost.count == 4 && abs(ghost[0].z - (G.topZ(10, floor: 0) + 0.004)) < 1e-12)
                }
                let colours: [Vec4] = G.boardPart(snapshot, tier: tier).colours
                var brokenColour: Bool = false
                for k in mesh.positions.indices where Self.decoded(mesh, k).broken {
                    brokenColour = brokenColour || colours[k] == ErosionPainterPalette.broken
                }
                #expect(brokenColour)
            }
        }
        // A worn ridge draws a broken crest (two pieces); a held one a whole crest.
        let worn: Snapshot = try Self.small()
        #expect(!worn.isHeld(0))
        var parts: G.Parts = G.Parts()
        try G.ridge(&parts, 0, worn)
        let crest: [SIMD3<Double>] = Self.positions(parts.built().mesh, [.ridgeCrest])
        #expect(crest.count == 2 * 14)
    }

    // MARK: Fallback and glow

    @Test func theFallbackIsTheLevel2BoardInPaletteColours() throws {
        let snapshot: Snapshot = try Self.small()
        let fallback: ErosionPainterColouredMesh = G.fallback(snapshot)
        #expect(fallback.mesh == G.board(snapshot, tier: ErosionPainterTier.of(2)))
        for k in fallback.mesh.positions.indices {
            let d = Self.decoded(fallback.mesh, k)
            if d.material == .backdrop {
                #expect(fallback.colours[k] == G.backdropColour(height: fallback.mesh.uvs[k].y))
            } else if !d.broken {
                #expect(fallback.colours[k] == d.material.colour(value: d.value))
            }
        }
        #expect(Material.top.colour(value: 1) == ErosionPainterPalette.vermilion)
        #expect(Material.top.colour(value: 0) == ErosionPainterPalette.violetShadow)
        #expect(Material.water.colour() == ErosionPainterPalette.water)
        #expect(Material.cloud.colour() == ErosionPainterPalette.cloud)
        #expect(Material.actionsLit.colour() == ErosionPainterPalette.actionsLit)
    }

    @Test func glowShellsPerTierAroundOutletsPoolsAndAWonCanyon() throws {
        let small: Snapshot = try Self.small()
        // Two outlets and two pools; per shell an annulus of 12 sides (24 welded vertices).
        for tier in ErosionPainterTier.all {
            let glow: Mesh = G.glow(small, tier: tier)
            #expect(glow.positions.count == 4 * tier.glowShells * G.glowSides * 2)
            var factors: Set<Int> = []
            for k in glow.positions.indices { factors.insert(Int((glow.uvs[k].x * 100).rounded())) }
            if tier.glowShells == 2 { #expect(factors == [100, 50]) }
            if tier.glowShells == 1 { #expect(factors == [100]) }
        }
        let large: Snapshot = try Self.large()
        #expect(G.glowItems(large).count == 3 + 32)
        #expect(G.glow(large, tier: ErosionPainterTier.of(0)).positions.count == 35 * 2 * G.glowSides * 2)
        let lost: Snapshot = try Self.large(stage: .playing)
        #expect(G.glowItems(lost).count == 3)
        #expect(G.glow(large, tier: ErosionPainterTier.of(2)).positions.isEmpty)
    }

    // MARK: Eased shell levels (feature 526, R02-G23-06, T-R02G2306-004; FR-R02G2306-004; research R3)

    /// The a_uv.x values of `mesh` in thousandths (rounded), as a set.
    static func factorSet(_ mesh: Mesh) -> Set<Int> {
        var result: Set<Int> = []
        for uv in mesh.uvs { result.insert(Int((uv.x * 1000).rounded())) }
        return result
    }

    @Test func nilShellLevelsAndTodaysLevelsGiveTodaysMesh() throws {
        var snapshots: [Snapshot] = try Self.extremes()
        snapshots.append(try Self.large(stage: .playing))
        for (index, snapshot) in snapshots.enumerated() {
            var lights: ErosionPainterLights = ErosionPainterLights(reducedFlash: false)
            lights.settle(to: snapshot)
            for tier in ErosionPainterTier.all {
                let today: ErosionPainterColouredMesh = G.glowPart(snapshot, tier: tier)
                #expect(G.glowPart(snapshot, tier: tier, shells: nil) == today, "snapshot \(index)")
                #expect(G.glow(snapshot, tier: tier, shells: nil) == today.mesh, "snapshot \(index)")
                // The settled lights' levels are today's factors: the same mesh, bit for bit.
                #expect(G.glowPart(snapshot, tier: tier, shells: lights.shells) == today, "snapshot \(index)")
                // Today's glow: per shell ring an annulus (24 welded vertices) per glowing element, factors 1 and ½.
                var listed: Int = 0
                for element in G.paintOrder(snapshot) where element.kind == .glow { listed += 1 }
                #expect(lights.shells.count == listed, "snapshot \(index)")
                #expect(today.mesh.positions.count == listed * tier.glowShells * G.glowSides * 2, "snapshot \(index)")
                if tier.glowShells == 2 { #expect(Self.factorSet(today.mesh) == [1000, 500], "snapshot \(index)") }
                // Levels above 1 clamp to 1: today's mesh.
                var high: [ErosionPainterShellKey: Double] = [:]
                for key in lights.shells.keys { high[key] = 7 }
                #expect(G.glowPart(snapshot, tier: tier, shells: high) == today, "snapshot \(index)")
            }
        }
    }

    @Test func fractionalShellLevelsSetTheShellFactor() throws {
        // The 4 × 4 extreme at epoch 1: outlets 0 and 1, then the pools in drawing order, (0, 0) and (2, 2).
        let snapshot: Snapshot = try Self.small()
        let keys: [ErosionPainterShellKey] = [.outlet(0), .outlet(1), .pool(Cell(column: 0, row: 0)),
                                              .pool(Cell(column: 2, row: 2))]
        #expect(G.shellKeys(snapshot) == keys)
        let shellLevels: [Double] = [0.5, 0.25, 0.75, 1]
        var levels: [ErosionPainterShellKey: Double] = [:]
        for index in keys.indices { levels[keys[index]] = shellLevels[index] }
        for tier in ErosionPainterTier.all {
            let today: Mesh = G.glow(snapshot, tier: tier)
            let eased: Mesh = G.glow(snapshot, tier: tier, shells: levels)
            #expect(G.glowPart(snapshot, tier: tier, shells: levels).mesh == eased)
            // Positions, normals, radial shares and indices are today's; only the factor changes.
            #expect(eased.positions == today.positions && eased.normals == today.normals)
            #expect(eased.indices == today.indices)
            for k in eased.uvs.indices { #expect(eased.uvs[k].y == today.uvs[k].y) }
            // Per ring (outermost first): outlet 0, outlet 1, pool (0, 0), pool (2, 2), each 12 sides of 2 vertices.
            let band: Int = G.glowSides * 2
            for ring in 0..<tier.glowShells {
                let k: Int = tier.glowShells - ring
                let factor: Double = 1 - Double(k - 1) / Double(tier.glowShells)
                for element in 0..<4 {
                    let first: Int = (ring * 4 + element) * band
                    for vertex in first..<(first + band) {
                        #expect(abs(eased.uvs[vertex].x - factor * shellLevels[element]) < 1e-6,
                                "tier \(tier.index), ring \(ring), element \(element)")
                    }
                }
            }
            if tier.glowShells == 2 { #expect(Self.factorSet(eased) == [125, 250, 375, 500, 750, 1000]) }
            if tier.glowShells == 1 { #expect(Self.factorSet(eased) == [250, 500, 750, 1000]) }
        }
    }

    @Test func fadingShellsAreDrawnAndShellsAtZeroAreNot() throws {
        let tier: ErosionPainterTier = ErosionPainterTier.of(0)
        let band: Int = G.glowSides * 2 * tier.glowShells
        // At epoch 0 no water has flowed: today only the two outlets glow.
        let wet: Snapshot = try Self.small()
        let dry: Snapshot = try Self.small(shownEpoch: 0)
        #expect(G.glow(dry, tier: tier).positions.count == 2 * band)
        #expect(G.glow(wet, tier: tier).positions.count == 4 * band)
        // Fading pools (in the levels, no longer glowing) are drawn at their places with their levels, ascending.
        let pools: [ErosionPainterShellKey: Double] = [.pool(Cell(column: 2, row: 2)): 1,
                                                       .pool(Cell(column: 0, row: 0)): 1]
        let drawn: Mesh = G.glow(dry, tier: tier, shells: pools)
        #expect(drawn == G.glow(wet, tier: tier))
        let half: Mesh = G.glow(dry, tier: tier, shells: [.pool(Cell(column: 2, row: 2)): 0.5,
                                                          .pool(Cell(column: 0, row: 0)): 0.5])
        #expect(half.positions == drawn.positions)
        #expect(Self.factorSet(half) == [1000, 500, 250])
        // Fading canyon outlines: the won 16 × 16 extreme's outlines drawn on the same board still playing.
        let won: Snapshot = try Self.large()
        let playing: Snapshot = try Self.large(stage: .playing)
        var outlines: [ErosionPainterShellKey: Double] = [:]
        for target in playing.level.canyon { outlines[.canyon(target.cell)] = 1 }
        #expect(G.glow(playing, tier: tier, shells: outlines) == G.glow(won, tier: tier))
        // A shell at level 0 (or a non-finite level) is not drawn; a missing key keeps today's level.
        #expect(G.glow(wet, tier: tier, shells: [.outlet(0): 0]).positions.count == 3 * band)
        #expect(G.glow(wet, tier: tier, shells: [.outlet(0): .nan, .outlet(1): -1]).positions.count == 2 * band)
        #expect(G.glow(wet, tier: tier, shells: [:]) == G.glow(wet, tier: tier))
        #expect(G.glow(dry, tier: tier, shells: [.outlet(0): 0, .outlet(1): 0]).positions.isEmpty)
        // An outlet the level lacks and a cell off the board are ignored; level-2 stays empty.
        let ignored: [ErosionPainterShellKey: Double] = [.outlet(40): 1, .pool(Cell(column: 9, row: 9)): 1,
                                                         .canyon(Cell(column: -1, row: 0)): 1]
        #expect(G.glow(dry, tier: tier, shells: ignored) == G.glow(dry, tier: tier))
        #expect(G.glow(wet, tier: ErosionPainterTier.of(2), shells: pools).positions.isEmpty)
        // The lights fading out of the wet snapshot into the dry one draw every step between.
        for reduced in [false, true] {
            var lights: ErosionPainterLights = ErosionPainterLights(reducedFlash: reduced)
            lights.settle(to: wet)
            var frames: Int = 0
            while lights.shells.count > 2 && frames < 60 {
                lights.step(toward: dry, elapsed: 1.0 / 60)
                let mesh: Mesh = G.glow(dry, tier: tier, shells: lights.shells)
                #expect(mesh.positions.count == (lights.shells.count == 2 ? 2 * band : 4 * band))
                frames += 1
            }
            #expect(frames == (reduced ? 27 : 9))
            #expect(G.glow(dry, tier: tier, shells: lights.shells) == G.glow(dry, tier: tier))
        }
    }
}
