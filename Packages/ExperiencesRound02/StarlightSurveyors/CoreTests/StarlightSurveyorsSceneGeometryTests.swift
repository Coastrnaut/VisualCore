// StarlightSurveyorsSceneGeometryTests — feature 543 (R02-G25-03) T-R02G2503-003 (agent A) (FR-R02G2503-001, 002,
// 003, 006, 010; SC-R02G2503-001, 003; clarifications Q1–Q3, Q5; research R1, R3–R10, R14, R15). The observatory
// geometry: the frame adapter, the plate and lens rules, the anchors and the ring rotations from the kernel's table;
// every vertex, normal and uv finite and every vertex but the backdrop's inside the fitted box on the extreme level
// (24 stars with components at ±1024, 8 designated and 4 bright, 8 lenses of radius 4 and 128 with centres at the
// viewport's limits, 6 checkpoints of 4 pairs, three turnable gimbals, 7 zooms, budget 24; near 1 with y at +17 and
// near 256 with y at −17; opening, five locks while playing and six locks committed) at f = 0 and f = 1 at every tier,
// with the streams the shaders decode and the limits of research R14 (instrument 24 000, 12 000 and 6 000 vertices,
// sprites 1 200, glow 3 000, draw calls 3, 3 and 2); catalog levels 1, 21, 41, 61 and 81 at opening and after their
// witness plan's commit; the painter's order of the elements and of the drawn triangles; the reference points equal to
// the kernel's (u, v) on the plate rule, lens compass points on dash centres, and inside the view; the lens rule
// agreeing with the kernel's verdict; the camera holding the box with a margin of at least 5 % for aspects 0.4 … 2.5
// and a zero-size view handled; tiers differing only in rings, tubes, sparkle, stardust and glow; each failure marked
// on a failed play only; the fallback and the glow. Explicit types, plain loops, short runs, no wall-clock asserts.
//
// Feature 546 (R02-G25-06) T-R02G2506-004 (FR-R02G2506-004; clarification Q3; research R6) adds: nil shell levels give
// today's glow mesh bit for bit (as do levels of 1, or above 1, for today's shells and keys the layout cannot place);
// fractional levels scale every shell factor 1 − (k − 1) / shells; a level of 0 leaves a shell out and a fading shell
// whose element the layout can place is drawn; `glowKeys(_:)` lists the glow items in drawing order, each key on its
// own element (a designated star at its own pair's plate point), and stays on its element under a turn that moves the
// drawn stars' places in the list (seed 2_556, level 57, and the extreme level).
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import StarlightSurveyorsCore

@Suite struct StarlightSurveyorsSceneGeometryTests {
    typealias G = StarlightSurveyorsSceneGeometry
    typealias Snapshot = StarlightSurveyorsSceneSnapshot
    typealias Material = StarlightSurveyorsMaterial
    typealias Element = StarlightSurveyorsElement
    typealias Tier = StarlightSurveyorsTier

    /// The seven aspects checked.
    static let aspects: [Double] = [0.4, 0.6, 0.8, 1.0, 1.5, 2.0, 2.5]

    /// The instrument vertex limits by tier (research R14).
    static let limits: [Int] = [24_000, 12_000, 6_000]

    /// The sprite vertex limit.
    static let spriteLimit: Int = 1_200

    /// The glow vertex limit.
    static let glowLimit: Int = 3_000

    /// The catalog levels drawn (clarification Q5).
    static let catalogNumbers: [Int] = [1, 21, 41, 61, 81]

    /// The materials whose geometry or presence depends on the tier.
    static let tiered: Set<Material> = [.ring, .rayTube, .stardust, .sparkle]

    // MARK: Fixtures

    /// The extreme level (research R14): stars 0 … 7 designated, 8 … 11 bright, 12 … 23 plain, components up to ±1024;
    /// 8 lenses of radius 128 and 4 at the viewport's limits and one of 64 at the centre; checkpoint k pairs star
    /// (k + j) mod 8 with lens (k + j) mod 8 for j = 0 … 3; all three gimbals turnable; the seven zooms from 4; budget
    /// 24; start (0, `startY`, 0).
    static func extremeLevel(near: Int, startY: Int) throws -> StarlightSurveyorsLevel {
        let designated: [(Int, Int, Int)] = [(1024, 1024, 1024), (-1024, -1024, 1024), (1024, -1024, 900),
                                             (-1024, 1024, 800), (0, 0, 1024), (300, -200, 1024), (-1024, 0, -1024),
                                             (17, 1024, 3)]
        let bright: [(Int, Int, Int)] = [(-300, 200, 1024), (1024, 0, 512), (0, -1024, -1024), (512, 512, -1024)]
        let plain: [(Int, Int, Int)] = [(-900, 400, 1024), (900, -400, 1024), (600, 700, 1024), (-600, -700, 1024),
                                        (200, 900, 1000), (-200, -900, 1000), (1024, 300, -600), (-1024, -300, -600),
                                        (100, 100, 1024), (-50, 700, 1024), (700, -50, 1024), (0, 1024, 0)]
        var stars: [StarlightSurveyorsStar] = []
        for s in designated { stars.append(StarlightSurveyorsStar(x: s.0, y: s.1, z: s.2, kind: .designated)) }
        for s in bright { stars.append(StarlightSurveyorsStar(x: s.0, y: s.1, z: s.2, kind: .bright)) }
        for s in plain { stars.append(StarlightSurveyorsStar(x: s.0, y: s.1, z: s.2, kind: .plain)) }
        let lenses: [StarlightSurveyorsLens] = [
            StarlightSurveyorsLens(x: 128, y: 128, radius: 128), StarlightSurveyorsLens(x: -128, y: -128, radius: 128),
            StarlightSurveyorsLens(x: 252, y: 252, radius: 4), StarlightSurveyorsLens(x: -252, y: -252, radius: 4),
            StarlightSurveyorsLens(x: 252, y: -252, radius: 4), StarlightSurveyorsLens(x: -252, y: 252, radius: 4),
            StarlightSurveyorsLens(x: 0, y: 0, radius: 64), StarlightSurveyorsLens(x: 128, y: -128, radius: 128),
        ]
        var checkpoints: [[StarlightSurveyorsPair]] = []
        for k in 0..<6 {
            var pairs: [StarlightSurveyorsPair] = []
            for j in 0..<4 { pairs.append(StarlightSurveyorsPair(star: (k + j) % 8, lens: (k + j) % 8)) }
            checkpoints.append(pairs)
        }
        return try StarlightSurveyorsLevel(id: "geometry-extreme", seed: 2_543, difficulty: 5, stars: stars,
                                           lenses: lenses, near: near, zooms: [4, 5, 6, 8, 10, 12, 16], zoom: 4,
                                           start: (x: 0, y: startY, z: 0), turnable: [.x, .y, .z],
                                           checkpoints: checkpoints, budget: 24, tutorial: false)
    }

    /// A playing play of `level` with `locks` locks, each after three turns (x up, y toward 0, z up) and one zoom up
    /// on the first lock.
    static func locked(_ level: StarlightSurveyorsLevel, locks: Int) throws -> StarlightSurveyorsPlay {
        var play: StarlightSurveyorsPlay = StarlightSurveyorsPlay(level: level)
        try play.handle(.begin)
        if play.stage == .tutorial { try play.handle(.dismissTutorial) }
        for k in 0..<locks {
            if k == 0 { try play.apply(.zoom(.up), expecting: play.fingerprint) }
            try play.apply(.turn(.x, .up), expecting: play.fingerprint)
            let toward: StarlightSurveyorsStep = play.pose.y > 0 ? .down : .up
            try play.apply(.turn(.y, toward), expecting: play.fingerprint)
            try play.apply(.turn(.z, .up), expecting: play.fingerprint)
            try play.apply(.lock, expecting: play.fingerprint)
        }
        return play
    }

    /// The snapshot of `play` at crystal fraction `f`.
    static func snapshot(_ play: StarlightSurveyorsPlay, f: Double) -> Snapshot {
        Snapshot(play: play, crystalFraction: f, levelNumber: 1, time: 0)
    }

    /// The extreme snapshots: for near 1 with y at +17 and near 256 with y at −17, the opening, five locks while
    /// playing and six locks committed, each at f = 0 and f = 1.
    static func extremes() throws -> [Snapshot] {
        var result: [Snapshot] = []
        for variant in [(near: 1, y: 17), (near: 256, y: -17)] {
            let level: StarlightSurveyorsLevel = try extremeLevel(near: variant.near, startY: variant.y)
            let opening: StarlightSurveyorsPlay = try locked(level, locks: 0)
            let playing: StarlightSurveyorsPlay = try locked(level, locks: 5)
            var done: StarlightSurveyorsPlay = try locked(level, locks: 6)
            try done.apply(.commit, expecting: done.fingerprint)
            for play in [opening, playing, done] {
                for f in [0.0, 1.0] { result.append(snapshot(play, f: f)) }
            }
        }
        return result
    }

    /// Catalog level `number`'s play at opening and after its witness plan's commit.
    static func catalogPlays(_ number: Int) throws
        -> (opening: StarlightSurveyorsPlay, won: StarlightSurveyorsPlay) {
        let generated: StarlightSurveyorsGeneratedLevel = try StarlightSurveyorsCatalog.levels()[number - 1]
        var play: StarlightSurveyorsPlay = StarlightSurveyorsPlay(level: generated.level)
        try play.handle(.begin)
        if play.stage == .tutorial { try play.handle(.dismissTutorial) }
        let opening: StarlightSurveyorsPlay = play
        for action in generated.solution.actions { try play.apply(action, expecting: play.fingerprint) }
        return (opening, play)
    }

    /// The decoded a_uv.x of vertex `k` of an instrument or sprite mesh.
    static func decoded(_ mesh: Mesh, _ k: Int) -> (material: Material, value: Double, broken: Bool) {
        Material.decode(mesh.uvs[k].x)
    }

    /// The vertex indices of `mesh` whose material is in `materials`.
    static func vertices(_ mesh: Mesh, _ materials: Set<Material>) -> [Int] {
        var result: [Int] = []
        for k in mesh.positions.indices where materials.contains(decoded(mesh, k).material) { result.append(k) }
        return result
    }

    /// The materials of `mesh` carrying the broken mark.
    static func brokenMaterials(_ mesh: Mesh) -> Set<Material> {
        var result: Set<Material> = []
        for k in mesh.positions.indices where decoded(mesh, k).broken { result.insert(decoded(mesh, k).material) }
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
    static func inView(_ point: SIMD3<Double>, _ camera: StarlightSurveyorsViewCamera, margin: Double = 0.05) -> Bool {
        guard let p = G.project(point, camera: camera) else { return false }
        return p.x >= margin && p.x <= 1 - margin && p.y >= margin && p.y <= 1 - margin
    }

    /// Whether `a` and `b` are within `tolerance` (default 1e-12) of each other.
    static func near(_ a: SIMD3<Double>, _ b: SIMD3<Double>, tolerance: Double = 1e-12) -> Bool {
        let d: SIMD3<Double> = a - b
        return (d * d).sum().squareRoot() < tolerance
    }

    /// Whether the index list of `mesh` is whole triangles over its vertices.
    static func indicesAreGood(_ mesh: Mesh) -> Bool {
        guard mesh.indices.count % 3 == 0, mesh.normals.count == mesh.positions.count,
              mesh.uvs.count == mesh.positions.count else { return false }
        for index in mesh.indices where Int(index) >= mesh.positions.count { return false }
        return true
    }

    /// Whether every component of `vertex` k of `mesh` is finite.
    static func finite(_ mesh: Mesh, _ k: Int) -> Bool {
        let p: Vec3 = mesh.positions[k]
        let n: Vec3 = mesh.normals[k]
        let uv: Vec2 = mesh.uvs[k]
        for v in [p.x, p.y, p.z, n.x, n.y, n.z, uv.x, uv.y] where !v.isFinite { return false }
        return true
    }

    /// The number of instrument vertices off the streams or outside the box (0 for a good mesh); −1 for bad indices.
    static func badInstrumentVertices(_ mesh: Mesh) -> Int {
        guard indicesAreGood(mesh) else { return -1 }
        var bad: Int = 0
        for k in mesh.positions.indices {
            let p: Vec3 = mesh.positions[k]
            let n: Vec3 = mesh.normals[k]
            let uv: Vec2 = mesh.uvs[k]
            let d = decoded(mesh, k)
            var ok: Bool = finite(mesh, k) && !d.material.isSprite
            ok = ok && abs(uv.x - Material.encode(d.material, value: d.value, broken: d.broken)) < 1e-9
            let length: Double = (n.x * n.x + n.y * n.y + n.z * n.z).squareRoot()
            if d.material == .backdrop {
                ok = ok && n.z == 0 && uv.y >= 0 && uv.y <= 1
            } else {
                if d.material.isSolid {
                    ok = ok && abs(length - 1) < 1e-9 && uv.y >= 0 && uv.y <= 1
                } else if d.material.isLine {
                    ok = ok && abs(n.x) == 1 && n.y == 0 && n.z == 0 && uv.y >= 0 && uv.y <= 1
                } else {
                    ok = ok && abs(n.x) <= 1 + 1e-12 && abs(abs(n.y) - 1) < 1e-12 && n.z == 0 && uv.y == 0
                }
                ok = ok && inBox(SIMD3(p.x, p.y, p.z))
            }
            if !ok { bad += 1 }
        }
        return bad
    }

    /// The number of sprite vertices off the sprite stream or outside the box; −1 for bad indices.
    static func badSpriteVertices(_ mesh: Mesh) -> Int {
        guard indicesAreGood(mesh) else { return -1 }
        var bad: Int = 0
        for k in mesh.positions.indices {
            let p: Vec3 = mesh.positions[k]
            let n: Vec3 = mesh.normals[k]
            let uv: Vec2 = mesh.uvs[k]
            let d = decoded(mesh, k)
            var ok: Bool = finite(mesh, k) && d.material.isSprite
            ok = ok && abs(uv.x - Material.encode(d.material, value: d.value, broken: d.broken)) < 1e-9
            ok = ok && abs(abs(n.x) - 1) < 1e-12 && abs(abs(n.y) - 1) < 1e-12 && n.z == 0
            ok = ok && uv.y > 0 && uv.y <= 0.06 && inBox(SIMD3(p.x, p.y, p.z))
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
            let ok: Bool = finite(mesh, k) && n.x >= 0 && n.x <= 1 && n.y >= 0 && n.y <= 1 && n.z >= 0 && n.z <= 1
                && uv.x > 0 && uv.x <= 1 && uv.y >= 0 && uv.y <= 1 && inBox(SIMD3(p.x, p.y, p.z))
            if !ok { bad += 1 }
        }
        return bad
    }

    /// The number of elements of `kind` in `order`.
    static func count(_ order: [Element], _ kind: Element.Kind) -> Int {
        var n: Int = 0
        for element in order where element.kind == kind { n += 1 }
        return n
    }

    /// Whether `order` holds an element of `kind` with `item` at `centre`.
    static func holds(_ order: [Element], _ kind: Element.Kind, item: Int, at centre: SIMD3<Double>) -> Bool {
        for element in order where element.kind == kind && element.item == item && near(element.centre, centre) {
            return true
        }
        return false
    }

    // MARK: Streams, the adapter and the rules

    @Test func materialCodesAreTheSharedTableAndRoundTrip() {
        let names: [Material] = [.backdrop, .stardust, .anchor, .ring, .tooth, .tick, .pivot, .bezel, .plate,
                                 .plateRim, .lensRing, .lensHeld, .constellation, .constellationWon, .ghost,
                                 .plainStar, .brightStar, .brightHalo, .glareCross, .rayTube, .designatedStar,
                                 .edgeMarker, .trayMarker, .gapLine, .gaugePlate, .zoomLit, .zoomUnlit, .pipFilled,
                                 .pipHollow, .actionsLit, .actionsUnlit, .sparkle]
        #expect(Material.allCases == names && names.count == 32)
        for (code, material) in names.enumerated() {
            #expect(material.rawValue == code)
            for value in [0.0, 0.6, 1.0] {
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
        let valued: Set<Material> = [.stardust, .ring, .tooth, .tick, .pivot, .ghost, .plainStar, .brightStar,
                                     .rayTube, .designatedStar, .sparkle]
        for material in names { #expect(material.isValued == valued.contains(material)) }
        #expect(Material.decode(Double.nan).material == .backdrop && Material.decode(99.2).material == .backdrop)
    }

    @Test func frameAdapterPlateAndLensRulesAnchorsAndRingRotations() throws {
        #expect(G.scene(SIMD3(1, 2, 3)) == SIMD3(1, 3, 2))
        #expect(G.centre == SIMD3(0, 0, 1) && G.ringRadii == [1.06, 0.96, 0.86])
        #expect(G.ringTube == 0.025 && G.rayTube == 0.006 && G.anchorRadius == 1.4)
        #expect(G.bezelInner == 0.74 && G.bezelOuter == 0.8 && G.lensLineWidth == 0.008)
        let u: StarlightSurveyorsFraction = StarlightSurveyorsFraction(1, 1)
        let v: StarlightSurveyorsFraction = StarlightSurveyorsFraction(-1, 2)
        #expect(Self.near(G.platePoint(u: u, v: v), SIMD3(0.5, -0.004, 0.75)))
        let lens: StarlightSurveyorsLens = StarlightSurveyorsLens(x: -128, y: 64, radius: 128)
        #expect(Self.near(G.lensCentre(lens), SIMD3(-0.25, -0.002, 1.125)))
        #expect(abs(G.lensRadius(lens) - 0.25) < 1e-15)
        #expect(abs(G.lensRadius(StarlightSurveyorsLens(x: 0, y: 0, radius: 4)) - 0.0078125) < 1e-15)
        // The anchor: O + 1.4·ŵ through the adapter.
        let star: StarlightSurveyorsStar = StarlightSurveyorsStar(x: 0, y: 1024, z: 0, kind: .designated)
        #expect(Self.near(G.anchor(star), SIMD3(0, 0, 2.4)))
        let forward: StarlightSurveyorsStar = StarlightSurveyorsStar(x: 0, y: 0, z: -7, kind: .designated)
        #expect(Self.near(G.anchor(forward), SIMD3(0, -1.4, 1)))
        let slant: StarlightSurveyorsStar = StarlightSurveyorsStar(x: 1024, y: -1024, z: 1024, kind: .designated)
        let a: SIMD3<Double> = G.anchor(slant) - G.centre
        #expect(abs((a * a).sum().squareRoot() - 1.4) < 1e-12 && a.x > 0 && a.y > 0 && a.z < 0)
        // Ring rotations: the identity at the zero pose; orthonormal; the inner ring the kernel's basis / S.
        let zero: StarlightSurveyorsPose = StarlightSurveyorsPose(x: 0, y: 0, z: 0, zoom: 4)
        for ring in 0..<3 {
            let m: [[Double]] = G.ringRotation(ring, pose: zero)
            for i in 0..<3 { for j in 0..<3 { #expect(abs(m[i][j] - (i == j ? 1 : 0)) < 1e-12) } }
        }
        let poses: [StarlightSurveyorsPose] = [StarlightSurveyorsPose(x: 5, y: -17, z: 40, zoom: 8),
                                               StarlightSurveyorsPose(x: 71, y: 17, z: 13, zoom: 16)]
        for pose in poses {
            let basis: [[Int]] = StarlightSurveyorsSky.basis(pose)
            let inner: [[Double]] = G.ringRotation(2, pose: pose)
            for i in 0..<3 {
                for j in 0..<3 {
                    #expect(abs(inner[i][j] - Double(basis[i][j]) / Double(StarlightSurveyorsSky.scale)) < 2e-4)
                }
            }
            for ring in 0..<3 {
                let m: [[Double]] = G.ringRotation(ring, pose: pose)
                for i in 0..<3 {
                    for j in 0..<3 {
                        var sum: Double = 0
                        for k in 0..<3 { sum += m[k][i] * m[k][j] }
                        #expect(abs(sum - (i == j ? 1 : 0)) < 2e-4)
                    }
                }
            }
            let outer: [[Double]] = G.ringRotation(0, pose: pose)
            #expect(outer[2][2] == 1 && outer[0][2] == 0 && outer[1][2] == 0)
        }
    }

    @Test func theLensRuleAgreesWithTheKernelsVerdict() throws {
        var snapshots: [Snapshot] = try Self.extremes()
        for number in Self.catalogNumbers {
            let plays = try Self.catalogPlays(number)
            snapshots.append(Self.snapshot(plays.opening, f: 0))
            snapshots.append(Self.snapshot(plays.won, f: 1))
        }
        var checked: Int = 0
        for snapshot in snapshots {
            for pair in snapshot.drawnPairs where pair.projected {
                guard let u = pair.u, let v = pair.v else { continue }
                let p: SIMD3<Double> = G.platePoint(u: u, v: v)
                let lens: StarlightSurveyorsLens = snapshot.level.lenses[pair.lens]
                let c: SIMD3<Double> = G.lensCentre(lens)
                let distance: Double = ((p.x - c.x) * (p.x - c.x) + (p.z - c.z) * (p.z - c.z)).squareRoot()
                let radius: Double = G.lensRadius(lens)
                if pair.insideLens {
                    #expect(distance <= radius + 1e-9)
                } else {
                    #expect(distance >= radius - 1e-9)
                }
                checked += 1
            }
        }
        #expect(checked > 0)
    }

    // MARK: Bounds and budgets

    @Test func extremeSnapshotsAreFiniteInsideTheBoxAndWithinTheBudgets() throws {
        let snapshots: [Snapshot] = try Self.extremes()
        #expect(snapshots.count == 12)
        #expect(snapshots[2].stage == .playing && snapshots[2].locks.count == 5)
        #expect(snapshots[4].isCommitted && snapshots[4].drawnPairs.count == 24)
        #expect(snapshots[0].level.near == 1 && snapshots[6].level.near == 256)
        #expect(snapshots[0].pose.y == 17 && snapshots[6].pose.y == -17)
        let camera: StarlightSurveyorsViewCamera = G.camera(aspect: 0.4)
        for snapshot in snapshots {
            do {
                for tier in Tier.all {
                    let part: StarlightSurveyorsColouredMesh = G.instrumentPart(snapshot, tier: tier)
                    #expect(part.colours.count == part.mesh.positions.count && !part.mesh.indices.isEmpty)
                    #expect(part.mesh == G.instrument(snapshot, tier: tier))
                    #expect(Self.badInstrumentVertices(part.mesh) == 0, "\(tier.name)")
                    #expect(part.mesh.positions.count <= Self.limits[tier.index], "\(tier.name)")
                    for colour in part.colours {
                        #expect(colour.x >= 0 && colour.x <= 1 && colour.z >= 0 && colour.z <= 1 && colour.w == 1)
                    }
                    let sprites: StarlightSurveyorsColouredMesh = G.spritePart(snapshot, tier: tier, camera: camera)
                    #expect(sprites.mesh == G.sprites(snapshot, tier: tier, camera: camera))
                    #expect(sprites.colours.count == sprites.mesh.positions.count)
                    #expect(Self.badSpriteVertices(sprites.mesh) == 0, "\(tier.name)")
                    #expect(sprites.mesh.positions.count <= Self.spriteLimit, "\(tier.name)")
                    let glow: Mesh = G.glow(snapshot, tier: tier)
                    #expect(Self.badGlowVertices(glow) == 0)
                    #expect(glow.positions.count <= Self.glowLimit, "\(tier.name)")
                    if tier.glowShells == 0 { #expect(glow.positions.isEmpty) }
                }
            }
        }
        for tier in Tier.all { #expect(G.drawCalls(tier) == [3, 3, 2][tier.index]) }
    }

    @Test func catalogLevelsAreFiniteAndInsideTheBoxAtEveryTier() throws {
        let camera: StarlightSurveyorsViewCamera = G.camera(aspect: 1.5)
        for number in Self.catalogNumbers {
            let plays = try Self.catalogPlays(number)
            #expect(plays.opening.stage == .playing && plays.won.stage == .won)
            for snapshot in [Self.snapshot(plays.opening, f: 0), Self.snapshot(plays.won, f: 1)] {
                for tier in Tier.all {
                    let mesh: Mesh = G.instrument(snapshot, tier: tier)
                    #expect(Self.badInstrumentVertices(mesh) == 0 && !mesh.indices.isEmpty, "level \(number)")
                    #expect(mesh.positions.count <= Self.limits[tier.index])
                    let sprites: Mesh = G.sprites(snapshot, tier: tier, camera: camera)
                    #expect(Self.badSpriteVertices(sprites) == 0 && sprites.positions.count <= Self.spriteLimit)
                    let glow: Mesh = G.glow(snapshot, tier: tier)
                    #expect(Self.badGlowVertices(glow) == 0 && glow.positions.count <= Self.glowLimit)
                }
            }
            // After the won commit every lens of every checkpoint is held and every tube is at full brightness.
            let won: Snapshot = Self.snapshot(plays.won, f: 1)
            for checkpoint in won.report.checkpoints {
                for pair in checkpoint.pairs { #expect(won.isHeld(lens: pair.lens)) }
            }
            let mesh: Mesh = G.instrument(won, tier: Tier.of(1))
            for k in Self.vertices(mesh, [.rayTube]) { #expect(Self.decoded(mesh, k).value == 1) }
            #expect(Self.brokenMaterials(mesh).isEmpty)
        }
    }

    @Test func cameraHoldsTheBoxWithAFivePercentMarginAndHandlesAZeroSizeView() {
        for aspect in Self.aspects {
            let camera: StarlightSurveyorsViewCamera = G.camera(aspect: aspect)
            #expect(camera.eye == SIMD3(0, -5.6, 0.9) && camera.target == SIMD3(0, 0, 0.7))
            for index in 0..<8 { #expect(Self.inView(G.corner(index), camera), "corner \(index) at \(aspect)") }
            // The outer ring with its teeth, an anchor at 1.4, the plate's corners and the gauge plate's corners.
            let points: [SIMD3<Double>] = [SIMD3(-1.105, 0, 1), SIMD3(0, 0, 2.4), SIMD3(0, 0, -0.4),
                                           SIMD3(1.4, 0, 1), SIMD3(-0.5, 0, 0.5), SIMD3(0.5, 0, 1.5),
                                           SIMD3(-1, 0, -1), SIMD3(1, 0, -0.5)]
            for point in points { #expect(Self.inView(point, camera), "\(point) at \(aspect)") }
            #expect(camera.fovY > 0 && camera.fovY < Double.pi && camera.near > 0 && camera.far > camera.near)
            #expect(camera.viewProjection == camera.projection * camera.view)
            // The backdrop probes (0.02, 0.02) and (0.98, 0.02) lie in the margin: no box corner reaches them.
            for index in 0..<8 {
                let p: SIMD2<Double>? = G.project(G.corner(index), camera: camera)
                #expect((p?.y ?? 0) > 0.05)
            }
        }
        #expect(G.boxLow == SIMD3(-1.45, -1.45, -1.05) && G.boxHigh == SIMD3(1.45, 1.45, 2.45))
        #expect(G.aspectRange == 0.4...2.5 && G.eye == SIMD3(0, -5.6, 0.9) && G.lookAt == SIMD3(0, 0, 0.7))
        for aspect in [0.0, -1.0, Double.nan, Double.infinity] {
            let camera: StarlightSurveyorsViewCamera = G.camera(aspect: aspect)
            #expect(camera.aspect == 1 && camera.fovY.isFinite)
            var finite: Bool = true
            for column in [camera.viewProjection.c0, camera.viewProjection.c1, camera.viewProjection.c2,
                           camera.viewProjection.c3] {
                for v in [column.x, column.y, column.z, column.w] where !v.isFinite { finite = false }
            }
            #expect(finite)
            #expect(G.project(SIMD3(0, 0, 1), camera: camera) != nil)
        }
        #expect(G.camera(aspect: 100).aspect == 10)
        #expect(G.project(SIMD3(.nan, 0, 0), camera: G.camera(aspect: 1)) == nil)
    }

    @Test func dustStaysOutOfTheOuterTenthAndOffThePlatesAndCountsFollowTheTier() throws {
        let snapshots: [Snapshot] = try Self.extremes()
        let reach: Double = G.dustHalf
        for snapshot in [snapshots[2], snapshots[4]] {
            let rich = G.decorationPoints(snapshot, tier: Tier.of(0))
            let middle = G.decorationPoints(snapshot, tier: Tier.of(1))
            let plain = G.decorationPoints(snapshot, tier: Tier.of(2))
            #expect(rich.dust.count == 64 && middle.dust.count == 32 && plain.dust.isEmpty && plain.sparkle.isEmpty)
            #expect(rich.sparkle.count == 0 || rich.sparkle.count == 48)
            #expect(middle.sparkle.count == 0 || middle.sparkle.count == 24)
            for mote in rich.dust {
                #expect(!G.isHiddenByPlate(mote.centre, half: reach))
                // Seen from the eye, a mote falls outside the bezel disc and the gauge plate.
                let d: SIMD3<Double> = mote.centre - G.eye
                let t: Double = -G.eye.y / d.y
                let hit: SIMD3<Double> = G.eye + d * t
                let fromCentre: Double = ((hit.x - G.centre.x) * (hit.x - G.centre.x)
                    + (hit.z - G.centre.z) * (hit.z - G.centre.z)).squareRoot()
                #expect(fromCentre > G.bezelOuter + reach && hit.z > -0.5 + reach)
                for aspect in Self.aspects {
                    let camera: StarlightSurveyorsViewCamera = G.camera(aspect: aspect)
                    for dx in [-reach, reach] {
                        for dz in [-reach, reach] {
                            #expect(Self.inView(mote.centre + SIMD3(dx, 0, dz), camera, margin: 0.1))
                        }
                    }
                }
            }
        }
        let won: Snapshot = Self.snapshot(try Self.catalogPlays(1).won, f: 1)
        #expect(G.decorationPoints(won, tier: Tier.of(0)).sparkle.count == 48)
        #expect(G.decorationPoints(won, tier: Tier.of(1)).sparkle.count == 24)
    }

    @Test func backdropFillsTheViewAndCarriesItsGradient() throws {
        let mesh: Mesh = G.instrument(try Self.extremes()[0], tier: Tier.of(0))
        var heights: [Double] = []
        var corners: [SIMD3<Double>] = []
        for k in Self.vertices(mesh, [.backdrop]) {
            heights.append(mesh.uvs[k].y)
            let p: Vec3 = mesh.positions[k]
            corners.append(SIMD3(p.x, p.y, p.z))
        }
        #expect(heights.count == 4 && heights.contains(0) && heights.contains(1))
        for aspect in [0.25, 1.0, 4.0] {
            let camera: StarlightSurveyorsViewCamera = G.camera(aspect: aspect)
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
        #expect(abs(low.x - StarlightSurveyorsPalette.inkLow.x) < 1e-12)
        #expect(abs(high.z - StarlightSurveyorsPalette.inkHigh.z) < 1e-12)
        #expect(G.backdropColour(height: Double.nan) == low)
    }

    // MARK: Order

    /// The rank of an instrument material in the painter's order of the drawn triangles.
    static func instrumentRank(_ material: Material) -> Int {
        switch material {
        case .backdrop: return 0
        case .ring: return 1
        case .tooth: return 2
        case .tick: return 3
        case .pivot: return 4
        case .bezel: return 5
        case .plate, .plateRim: return 6
        case .lensRing, .lensHeld: return 7
        case .constellation, .constellationWon: return 8
        case .rayTube: return 9
        case .gapLine: return 10
        case .gaugePlate: return 11
        case .zoomLit, .zoomUnlit: return 12
        case .pipFilled, .pipHollow: return 13
        case .actionsLit, .actionsUnlit: return 14
        default: return 99
        }
    }

    /// The rank of a sprite material in the painter's order of the drawn triangles.
    static func spriteRank(_ material: Material) -> Int {
        switch material {
        case .stardust: return 0
        case .anchor: return 1
        case .ghost: return 2
        case .plainStar: return 3
        case .brightHalo, .brightStar: return 4
        case .glareCross: return 5
        case .designatedStar: return 6
        case .edgeMarker: return 7
        case .trayMarker: return 8
        case .sparkle: return 9
        default: return 99
        }
    }

    /// Whether the triangles of `mesh` follow `rank` without going back (each triangle ranked by its first vertex).
    static func trianglesFollow(_ mesh: Mesh, _ rank: (Material) -> Int) -> Bool {
        var last: Int = 0
        var k: Int = 0
        while k + 2 < mesh.indices.count {
            let r: Int = rank(decoded(mesh, Int(mesh.indices[k])).material)
            if r < last || r == 99 { return false }
            last = r
            k += 3
        }
        return true
    }

    @Test func elementsAndTrianglesFollowThePaintersOrder() throws {
        var snapshots: [Snapshot] = try Self.extremes()
        let plays = try Self.catalogPlays(21)
        snapshots.append(Self.snapshot(plays.opening, f: 0))
        snapshots.append(Self.snapshot(plays.won, f: 1))
        let camera: StarlightSurveyorsViewCamera = G.camera(aspect: 1)
        for snapshot in snapshots {
            let order: [Element] = G.paintOrder(snapshot)
            #expect(order.first?.kind == .backdrop)
            var counts: [Int] = Array(repeating: 0, count: Element.Kind.allCases.count)
            var last: Int = 0
            for element in order {
                #expect(element.index == counts[element.kind.rawValue])
                counts[element.kind.rawValue] += 1
                #expect(element.kind.rawValue >= last, "\(element.kind) after \(last)")
                last = element.kind.rawValue
                #expect(element.kind.isInstrument || element.kind.isSprite || element.kind == .glow)
            }
            let level: StarlightSurveyorsLevel = snapshot.level
            #expect(Self.count(order, .ringOuter) == 1 && Self.count(order, .ringMiddle) == 1)
            #expect(Self.count(order, .ringInner) == 1 && Self.count(order, .tooth) == 1)
            #expect(Self.count(order, .tick) == 3 && Self.count(order, .pivot) == 6)
            #expect(Self.count(order, .bezel) == 1 && Self.count(order, .plate) == 1)
            #expect(Self.count(order, .lens) == level.lenses.count)
            #expect(Self.count(order, .zoomDial) == level.zooms.count)
            #expect(Self.count(order, .pip) == level.checkpoints.count)
            #expect(Self.count(order, .actionsBar) == snapshot.budget)
            var projected: Int = 0
            var inside: Int = 0
            var outside: Int = 0
            var behind: Set<Int> = []
            for pair in snapshot.drawnPairs {
                if pair.projected { projected += 1 } else { behind.insert(pair.star) }
                if pair.projected && pair.insideViewport { inside += 1 }
                if pair.projected && !pair.insideViewport { outside += 1 }
            }
            #expect(Self.count(order, .rayTube) == projected)
            #expect(Self.count(order, .designatedStar) == inside)
            #expect(Self.count(order, .edgeMarker) == outside)
            #expect(Self.count(order, .trayMarker) == behind.count)
            #expect(Self.count(order, .ghost) <= snapshot.ghostPairs.count)
            if snapshot.isCommitted { #expect(Self.count(order, .ghost) == 0) }
            // The drawn triangles follow the same order in both meshes.
            for tier in Tier.all {
                #expect(Self.trianglesFollow(G.instrument(snapshot, tier: tier), Self.instrumentRank))
                #expect(Self.trianglesFollow(G.sprites(snapshot, tier: tier, camera: camera), Self.spriteRank))
            }
        }
    }

    // MARK: The CPU reference

    @Test func referencePointsAgreeWithTheKernelAndTheElementsAndLieInTheView() throws {
        var snapshots: [Snapshot] = try Self.extremes()
        for number in [1, 41] {
            let plays = try Self.catalogPlays(number)
            snapshots.append(Self.snapshot(plays.opening, f: 0))
            snapshots.append(Self.snapshot(plays.won, f: 1))
        }
        let quarter: Double = Double.pi / 8
        for snapshot in snapshots {
            let points: [StarlightSurveyorsReferencePoint] = G.referencePoints(snapshot)
            let order: [Element] = G.paintOrder(snapshot)
            var lastKind: Int = 0
            var lensPoints: Int = 0
            var designated: Int = 0
            for pair in snapshot.drawnPairs where pair.projected && pair.insideViewport { designated += 1 }
            var designatedSeen: Int = 0
            for point in points {
                #expect(point.kind.rawValue >= lastKind)
                lastKind = point.kind.rawValue
                switch point.kind {
                case .designatedStar:
                    designatedSeen += 1
                    var matched: Bool = false
                    for pair in snapshot.drawnPairs where pair.star == point.index && pair.insideViewport {
                        if let u = pair.u, let v = pair.v, Self.near(G.platePoint(u: u, v: v), point.centre) {
                            matched = true
                        }
                    }
                    #expect(matched)
                    #expect(Self.holds(order, .designatedStar, item: point.index, at: point.centre))
                case .brightStar, .plainStar:
                    let position = try #require(snapshot.skyPosition(star: point.index))
                    #expect(Self.near(G.platePoint(u: position.u, v: position.v), point.centre))
                    let kind: Element.Kind = point.kind == .brightStar ? .brightStar : .plainStar
                    #expect(Self.holds(order, kind, item: point.index, at: point.centre))
                    let expected: StarlightSurveyorsStar.Kind = point.kind == .brightStar ? .bright : .plain
                    #expect(snapshot.level.stars[point.index].kind == expected)
                case .lensPoint:
                    lensPoints += 1
                    let lens: StarlightSurveyorsLens = snapshot.level.lenses[point.index]
                    let c: SIMD3<Double> = G.lensCentre(lens)
                    let d: SIMD3<Double> = point.centre - c
                    #expect(abs((d * d).sum().squareRoot() - G.lensRadius(lens)) < 1e-12 && d.y == 0)
                    // On a dash centre: the angle is a whole multiple of 22.5°.
                    let angle: Double = atan2(d.z, d.x)
                    let steps: Double = angle / quarter
                    #expect(abs(steps - steps.rounded()) < 1e-9)
                    #expect(Self.holds(order, .lens, item: point.index, at: c))
                case .bezelPoint:
                    let d: SIMD3<Double> = point.centre - SIMD3(G.centre.x, 0.002, G.centre.z)
                    #expect(abs((d * d).sum().squareRoot() - 0.77) < 1e-12)
                case .plateCorner:
                    #expect(abs(abs(point.centre.x) - 0.46) < 1e-12 && abs(abs(point.centre.z - 1) - 0.46) < 1e-12)
                    #expect(point.centre.y == 0)
                case .pip:
                    #expect(Self.holds(order, .pip, item: point.index, at: point.centre))
                    #expect(abs(point.centre.z + 0.62) < 1e-12)
                case .actionsBar:
                    #expect(Self.holds(order, .actionsBar, item: 0, at: point.centre))
                    #expect(Self.near(point.centre, SIMD3(-0.45 + 0.5 * 1.4 / Double(snapshot.budget), -0.002,
                                                          -0.9)))
                case .gaugeMargin:
                    #expect(Self.near(point.centre, SIMD3(-0.97, 0, -0.75)))
                }
                #expect(Self.inBox(point.centre))
                for aspect in Self.aspects {
                    let camera: StarlightSurveyorsViewCamera = G.camera(aspect: aspect)
                    #expect(Self.inView(point.centre, camera), "\(point.kind) at \(aspect)")
                    let clip: Vec4 = camera.viewProjection * Vec4(point.centre.x, point.centre.y, point.centre.z, 1)
                    let projected: SIMD2<Double> = try #require(G.project(point.centre, camera: camera))
                    #expect(abs(projected.x - (clip.x / clip.w + 1) / 2) < 1e-9)
                    #expect(abs(projected.y - (1 - clip.y / clip.w) / 2) < 1e-9)
                }
            }
            #expect(lensPoints == 4 * snapshot.level.lenses.count && designatedSeen == designated)
        }
    }

    @Test func rayTubesRunFromTheAnchorsToThePlateOrTheRim() throws {
        let snapshots: [Snapshot] = try Self.extremes()
        let committed: Snapshot = snapshots[4]
        let layout: G.Layout = G.Layout(committed)
        var tubes: Int = 0
        for piece in G.instrumentPieces(layout) where piece.element.kind == .rayTube {
            tubes += 1
            let star: StarlightSurveyorsStar = committed.level.stars[piece.element.item]
            #expect(Self.near(piece.from, G.anchor(star)))
            #expect(abs(piece.to.y + 0.004) < 1e-12 && abs(piece.to.x) <= 0.5 + 1e-12)
            #expect(abs(piece.to.z - 1) <= 0.5 + 1e-12)
        }
        var projected: Int = 0
        for pair in committed.drawnPairs where pair.projected {
            projected += 1
            let end: SIMD3<Double> = try #require(layout.tubeEnd(pair))
            if pair.insideViewport {
                let u = try #require(pair.u)
                let v = try #require(pair.v)
                #expect(Self.near(end, G.platePoint(u: u, v: v)))
            } else {
                #expect(abs(abs(end.x) - 0.5) < 1e-12 || abs(abs(end.z - 1) - 0.5) < 1e-12)
            }
        }
        for pair in committed.drawnPairs where !pair.projected { #expect(layout.tubeEnd(pair) == nil) }
        #expect(tubes == projected)
        // Sky anchors behind the plate whose disc falls on the bezel disc are omitted.
        #expect(G.isHiddenByPlate(SIMD3(0, 1, 1), half: 0.012))
        #expect(!G.isHiddenByPlate(SIMD3(0, -1, 1), half: 0.012))
        #expect(!G.isHiddenByPlate(SIMD3(1.4, 0.1, 1), half: 0.012))
        var anchors: Int = 0
        for star in committed.level.stars where star.kind == .designated {
            if !G.isHiddenByPlate(G.anchor(star), half: 0.012) { anchors += 1 }
        }
        #expect(Self.count(G.paintOrder(committed), .anchor) == anchors)
    }

    // MARK: Tiers, failures, fallback and glow

    @Test func tiersDifferOnlyInRingsTubesSparkleStardustAndGlow() throws {
        let snapshots: [Snapshot] = try Self.extremes()
        let camera: StarlightSurveyorsViewCamera = G.camera(aspect: 1)
        for snapshot in [snapshots[2], snapshots[4]] {
            let instrument: [String] = Self.key(G.instrument(snapshot, tier: Tier.of(0)), excluding: Self.tiered)
            let sprites: [String] = Self.key(G.sprites(snapshot, tier: Tier.of(0), camera: camera),
                                             excluding: Self.tiered)
            for tier in Tier.all {
                #expect(Self.key(G.instrument(snapshot, tier: tier), excluding: Self.tiered) == instrument)
                let mesh: Mesh = G.sprites(snapshot, tier: tier, camera: camera)
                #expect(Self.key(mesh, excluding: Self.tiered) == sprites)
                #expect(Self.vertices(mesh, [.stardust]).isEmpty == (tier.dust == 0))
            }
        }
        // f changes no mesh (the blaze is the shader's).
        #expect(G.instrument(snapshots[4], tier: Tier.of(0)) == G.instrument(snapshots[5], tier: Tier.of(0)))
        #expect(G.sprites(snapshots[2], tier: Tier.of(0), camera: camera)
            == G.sprites(snapshots[3], tier: Tier.of(0), camera: camera))
        // Ring brightness: 1 for a turnable gimbal (all three on the extreme level).
        let mesh: Mesh = G.instrument(snapshots[0], tier: Tier.of(2))
        for k in Self.vertices(mesh, [.ring, .tooth, .tick, .pivot]) { #expect(Self.decoded(mesh, k).value == 1) }
    }

    @Test func eachFailureIsMarkedOnAFailedPlayOnly() throws {
        let snapshots: [Snapshot] = try Self.extremes()
        let camera: StarlightSurveyorsViewCamera = G.camera(aspect: 1)
        let won: Snapshot = Self.snapshot(try Self.catalogPlays(21).won, f: 1)
        for snapshot in [snapshots[2], snapshots[8], won] {
            #expect(Self.brokenMaterials(G.instrument(snapshot, tier: Tier.of(0))).isEmpty)
            #expect(Self.brokenMaterials(G.sprites(snapshot, tier: Tier.of(0), camera: camera)).isEmpty)
        }
        // Unfinished: the opening commit of a catalog level marks the first unlocked pip only.
        var play: StarlightSurveyorsPlay = try Self.catalogPlays(1).opening
        try play.apply(.commit, expecting: play.fingerprint)
        let unfinished: Snapshot = Self.snapshot(play, f: 0)
        #expect(unfinished.failure?.code == "unfinished")
        #expect(Self.brokenMaterials(G.instrument(unfinished, tier: Tier.of(1))) == [.pipHollow])
        #expect(Self.brokenMaterials(G.sprites(unfinished, tier: Tier.of(1), camera: camera)).isEmpty)
        // The committed extremes: each failure marks its own element.
        for snapshot in [snapshots[4], snapshots[10]] where snapshot.stage == .failed {
            let failure: StarlightSurveyorsFailure = try #require(snapshot.failure)
            let instrument: Set<Material> = Self.brokenMaterials(G.instrument(snapshot, tier: Tier.of(0)))
            let sprites: Set<Material> = Self.brokenMaterials(G.sprites(snapshot, tier: Tier.of(0), camera: camera))
            switch failure {
            case .depth:
                #expect(instrument.isEmpty && sprites == [.trayMarker])
            case .edge:
                #expect(instrument.isEmpty && sprites == [.edgeMarker])
            case .aperture:
                #expect(instrument.contains(.gapLine) && instrument.isSubset(of: [.gapLine, .lensRing, .lensHeld]))
                #expect(instrument.count >= 2 && sprites == [.designatedStar])
            case .glare:
                #expect(!instrument.isEmpty && instrument.isSubset(of: [.lensRing, .lensHeld]))
                #expect(sprites.isSubset(of: [.glareCross]))
            case .unfinished:
                #expect(instrument == [.pipHollow] && sprites.isEmpty)
            }
        }
    }

    @Test func theFallbackIsTheLevel2InstrumentAndSpritesInPaletteColours() throws {
        let snapshot: Snapshot = try Self.extremes()[4]
        let fallback: StarlightSurveyorsColouredMesh = G.fallback(snapshot)
        let instrument: Mesh = G.instrument(snapshot, tier: Tier.of(2))
        let sprites: Mesh = G.sprites(snapshot, tier: Tier.of(2), camera: G.camera(aspect: 1))
        #expect(fallback.colours.count == fallback.mesh.positions.count)
        #expect(fallback.mesh.positions.count == instrument.positions.count + sprites.positions.count)
        #expect(fallback.mesh.indices.count == instrument.indices.count + sprites.indices.count)
        for k in instrument.positions.indices {
            #expect(fallback.mesh.positions[k] == instrument.positions[k] && fallback.mesh.uvs[k] == instrument.uvs[k])
        }
        for k in Self.vertices(fallback.mesh, [.plate, .gaugePlate, .bezel, .actionsLit, .actionsUnlit]) {
            let expected: Vec4 = Self.decoded(fallback.mesh, k).material.colour()
            #expect(fallback.colours[k] == expected)
        }
        let gold: Vec4 = StarlightSurveyorsPalette.gold
        for k in Self.vertices(fallback.mesh, [.ring]) {
            let c: Vec4 = fallback.colours[k]
            #expect(abs(c.x - gold.x) < 0.1 && abs(c.y - gold.y) < 0.1 && abs(c.z - gold.z) < 0.1)
        }
        for k in fallback.mesh.positions.indices where Self.decoded(fallback.mesh, k).broken {
            #expect(fallback.colours[k] == StarlightSurveyorsPalette.broken)
        }
    }

    @Test func glowShellsPerTierAroundStarsHeldLensesTubesAndWonConstellations() throws {
        let plays = try Self.catalogPlays(41)
        let opening: Snapshot = Self.snapshot(plays.opening, f: 0)
        let won: Snapshot = Self.snapshot(plays.won, f: 1)
        #expect(G.glow(won, tier: Tier.of(2)).positions.isEmpty)
        let one: Mesh = G.glow(won, tier: Tier.of(1))
        let two: Mesh = G.glow(won, tier: Tier.of(0))
        #expect(two.positions.count > one.positions.count && !one.positions.isEmpty)
        let line: SIMD3<Double> = StarlightSurveyorsGlowKind.constellation.slot
        var wonLines: Int = 0
        for n in two.normals where Self.near(SIMD3(n.x, n.y, n.z), line, tolerance: 1e-6) { wonLines += 1 }
        var openingLines: Int = 0
        for n in G.glow(opening, tier: Tier.of(0)).normals
        where Self.near(SIMD3(n.x, n.y, n.z), line, tolerance: 1e-6) {
            openingLines += 1
        }
        #expect(openingLines == 0)
        var wonConstellations: Int = 0
        for element in G.paintOrder(won) where element.kind == .constellation { wonConstellations += 1 }
        #expect((wonLines > 0) == (wonConstellations > 0))
        let held: SIMD3<Double> = StarlightSurveyorsGlowKind.lensHeld.slot
        var heldBands: Int = 0
        for n in two.normals where Self.near(SIMD3(n.x, n.y, n.z), held, tolerance: 1e-6) { heldBands += 1 }
        #expect(heldBands > 0)
        // Every glow item lies in the box and the glow elements come last.
        let order: [Element] = G.paintOrder(won)
        var seenGlow: Bool = false
        for element in order {
            if element.kind == .glow { seenGlow = true } else { #expect(!seenGlow) }
            #expect(Self.inBox(element.centre) || element.kind == .backdrop)
        }
    }

    // MARK: Glow shells (feature 546)

    /// The certified plays of the feature seed's level (2_556 → 57): the opening, every step of its certified plan and
    /// the won commit.
    static func seedPlays() throws -> [StarlightSurveyorsPlay] {
        let core: Int = StarlightSurveyorsExperienceCore.levelNumber(forSeed: 2_556)
        let generated: StarlightSurveyorsGeneratedLevel = try StarlightSurveyorsExperienceCore.generated(number: core)
        var play: StarlightSurveyorsPlay = try StarlightSurveyorsExperienceCore.freshPlay(of: generated.level)
        var result: [StarlightSurveyorsPlay] = [play]
        for action in generated.solution.actions {
            try play.apply(action, expecting: play.fingerprint)
            result.append(play)
        }
        return result
    }

    /// The snapshots the shell tests draw: the seed level's plays and the extreme snapshots.
    static func shellSnapshots() throws -> [Snapshot] {
        var result: [Snapshot] = []
        for play in try seedPlays() { result.append(snapshot(play, f: play.stage == .won ? 1 : 0)) }
        result += try extremes()
        return result
    }

    @Test func nilShellLevelsGiveTodaysMeshAndFractionalLevelsScaleTheFactor() throws {
        let snapshots: [Snapshot] = try Self.shellSnapshots()
        var sawFading: Bool = false
        for (index, snapshot) in snapshots.enumerated() {
            let keys: [StarlightSurveyorsShellKey] = G.glowKeys(snapshot)
            var ones: [StarlightSurveyorsShellKey: Double] = [:]
            var halves: [StarlightSurveyorsShellKey: Double] = [:]
            var above: [StarlightSurveyorsShellKey: Double] = [:]
            for key in keys {
                ones[key] = 1
                halves[key] = 0.5
                above[key] = 7
            }
            var foreign: [StarlightSurveyorsShellKey: Double] = ones
            foreign[.heldLens(99)] = 0.5
            foreign[.designatedStar(checkpoint: 9, star: 99)] = 0.5
            for tier in Tier.all {
                let label: String = "snapshot \(index), \(tier.name)"
                let today: Mesh = G.glow(snapshot, tier: tier)
                #expect(G.glow(snapshot, tier: tier, shells: nil) == today, "\(label)")
                #expect(G.glowPart(snapshot, tier: tier, shells: nil) == G.glowPart(snapshot, tier: tier), "\(label)")
                #expect(G.glow(snapshot, tier: tier, shells: ones) == today, "\(label)")
                #expect(G.glow(snapshot, tier: tier, shells: above) == today, "\(label): levels clamp to 1")
                #expect(G.glow(snapshot, tier: tier, shells: foreign) == today, "\(label): unplaceable keys ignored")
                // Fractional levels scale every shell factor and change nothing else.
                let half: Mesh = G.glow(snapshot, tier: tier, shells: halves)
                #expect(half.positions == today.positions && half.normals == today.normals, "\(label)")
                #expect(half.indices == today.indices && half.uvs.count == today.uvs.count, "\(label)")
                for k in today.uvs.indices where k < half.uvs.count {
                    #expect(abs(Double(half.uvs[k].x) - Double(today.uvs[k].x) * 0.5) < 1e-6, "\(label) vertex \(k)")
                    #expect(half.uvs[k].y == today.uvs[k].y, "\(label) vertex \(k)")
                }
                #expect(Self.badGlowVertices(half) == 0, "\(label)")
                guard tier.glowShells > 0, let first = keys.first else { continue }
                // The shell factors of one ring: 1 − (k − 1) / shells, each halved.
                var factors: Set<Double> = []
                for uv in half.uvs { factors.insert((Double(uv.x) * 1e5).rounded() / 1e5) }
                var expected: Set<Double> = []
                for k in 1...tier.glowShells {
                    let ring: Double = 1 - Double(k - 1) / Double(tier.glowShells)
                    expected.insert((ring * 0.5 * 1e5).rounded() / 1e5)
                }
                #expect(factors.isSubset(of: expected), "\(label)")
                // A level of 0 leaves the shell out.
                var dropped: [StarlightSurveyorsShellKey: Double] = ones
                dropped[first] = 0
                #expect(G.glow(snapshot, tier: tier, shells: dropped).positions.count < today.positions.count,
                        "\(label)")
                // A shell fading out is drawn where the layout can place it: a lens of the level not held now.
                for lens in snapshot.level.lenses.indices where !snapshot.isHeld(lens: lens) {
                    var fading: [StarlightSurveyorsShellKey: Double] = ones
                    fading[.heldLens(lens)] = 0.5
                    let mesh: Mesh = G.glow(snapshot, tier: tier, shells: fading)
                    #expect(mesh.positions.count > today.positions.count, "\(label) lens \(lens)")
                    #expect(Self.badGlowVertices(mesh) == 0, "\(label) lens \(lens)")
                    sawFading = true
                    break
                }
            }
        }
        #expect(sawFading)
    }

    /// The plate point of the drawn pair of `checkpoint` and `star` in `snapshot`, from the kernel's (u, v); nil when
    /// the snapshot draws no such pair inside the viewport.
    static func platePoint(_ snapshot: Snapshot, checkpoint: Int, star: Int) -> SIMD3<Double>? {
        for pair in snapshot.drawnPairs where pair.checkpoint == checkpoint && pair.star == star {
            guard pair.projected, pair.insideViewport, let u = pair.u, let v = pair.v else { return nil }
            return G.platePoint(u: u, v: v)
        }
        return nil
    }

    /// Checks that every designated-star key of `snapshot`'s glow items lies at its own pair's plate point and that
    /// the keys are the glow items' in drawing order, as many as the painter's glow elements.
    static func expectKeysOnTheirElements(_ snapshot: Snapshot, _ label: String) {
        let keys: [StarlightSurveyorsShellKey] = G.glowKeys(snapshot)
        let items: [G.GlowItem] = G.glowItems(G.Layout(snapshot))
        #expect(keys.count == items.count, "\(label)")
        var glows: Int = 0
        for element in G.paintOrder(snapshot) where element.kind == .glow { glows += 1 }
        #expect(keys.count == glows, "\(label)")
        for (index, item) in items.enumerated() where index < keys.count {
            #expect(item.key == keys[index], "\(label) item \(index)")
            switch item.key {
            case let .designatedStar(checkpoint, star):
                #expect(item.kind == .designatedStar, "\(label) item \(index)")
                guard let p = platePoint(snapshot, checkpoint: checkpoint, star: star) else {
                    Issue.record("\(label): item \(index) has no drawn pair")
                    continue
                }
                #expect(item.centre.x == p.x && item.centre.z == p.z, "\(label) item \(index)")
            case .heldLens(let lens):
                #expect(item.kind == .lensHeld && snapshot.isHeld(lens: lens), "\(label) item \(index)")
            case .rayTube:
                #expect(item.kind == .rayTube, "\(label) item \(index)")
            case .constellationLine:
                #expect(item.kind == .constellation && snapshot.isWon, "\(label) item \(index)")
            }
        }
    }

    @Test func glowKeysFollowTheDrawingOrderAndStayOnTheirElementsUnderATurn() throws {
        let snapshots: [Snapshot] = try Self.shellSnapshots()
        for (index, snapshot) in snapshots.enumerated() {
            Self.expectKeysOnTheirElements(snapshot, "snapshot \(index)")
        }
        // A turn that moves a kept star's place in the list (another star enters or leaves the viewport before it):
        // every key both snapshots list stays on its own element, in the same relative order.
        var shifted: Int = 0
        let plays: [StarlightSurveyorsPlay] = try Self.seedPlays()
        for play in plays where play.stage == .playing {
            var steps: [StarlightSurveyorsAction] = [.zoom(.down), .zoom(.up)]
            for axis in StarlightSurveyorsAxis.allCases {
                steps.append(.turn(axis, .down))
                steps.append(.turn(axis, .up))
            }
            for step in steps {
                var moved: StarlightSurveyorsPlay = play
                guard (try? moved.apply(step, expecting: moved.fingerprint)) != nil else { continue }
                let a: Snapshot = Self.snapshot(play, f: 0)
                let b: Snapshot = Self.snapshot(moved, f: 0)
                let before: [StarlightSurveyorsShellKey] = G.glowKeys(a)
                let after: [StarlightSurveyorsShellKey] = G.glowKeys(b)
                Self.expectKeysOnTheirElements(b, "\(step)")
                var sharedBefore: [StarlightSurveyorsShellKey] = []
                for key in before where after.contains(key) { sharedBefore.append(key) }
                var sharedAfter: [StarlightSurveyorsShellKey] = []
                for key in after where before.contains(key) { sharedAfter.append(key) }
                #expect(sharedBefore == sharedAfter, "\(step): the kept keys keep their order")
                for key in sharedBefore {
                    guard let i = before.firstIndex(of: key), let j = after.firstIndex(of: key) else { continue }
                    if i != j { shifted += 1 }
                }
            }
        }
        #expect(shifted > 0, "some turn moves a kept shell's place in the list")
    }
}
