// PendulumTimeglassSceneCompiler — feature R03-G19-04 T-R03G1904-012, 014, 016, 018 (FR-R03G1904-001 … 012; research
// D1 … D7; contract specs/r03-g19-04-procedural-geometry-scene-compiler/contracts/scene.md §3). The pure scene
// compiler of Pendulum Timeglass and its per-level cache on the shared `MeshCache`. The line runs along x at pitch 1,
// the ticks recede along −z from the present plane, the dials stand in front; every shape is a shared builder
// (`Mesh.flatPrism`, `Mesh.bevelledBox`, `Mesh.sectorRing`, `Mesh.dialMark`, `Mesh.sphere`, `Mesh.capsule`,
// `Mesh.band`, `Mesh.extrusion`, `Mesh.merged`) and every glyph outline the shared `MeshOutline.glyphShape`. Records
// come from one `PendulumTimeglassRun.readout` per snapshot; no float decides a position, hold, contact or verdict.
//
// Parts a step may rebuild: a toggle changes one pendulum's slot flags, so a `TimeglassSceneCache` rebuilds at most
// the toggled pendulum's dial, echoes and pendulum parts (and the verdict, built per snapshot); a new tick rebuilds the
// cursor (per snapshot) and only the pendulum parts whose position changed. The ground, frame, marks and window depend
// on the level and the detail row only (research D7).
import Foundation
import PendulumTimeglassCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The pure scene compiler of Pendulum Timeglass.
///
/// Deterministic: no time, randomness, GPU state or UIKit; equal inputs give bit-equal snapshots on every platform.
public enum PendulumTimeglassSceneCompiler {
    /// World units per tick along −z: 0.5.
    public static let tickPitch: Double = 0.5
    /// The z of the present plane (marks, shadows, rods, bobs, the beam): 1.0.
    public static let presentZ: Double = 1.0
    /// The z of the dial row: 2.40.
    public static let dialZ: Double = 2.40

    /// The render family whose budgets the scene is planned against.
    static let family: RenderFamily = .temporalPuzzles
    /// The z of tick 0's echoes: 0.20 (tick t at 0.20 − 0.5 t).
    static let pastZ: Double = 0.20
    /// The bed's margin beyond the line on each side: 0.30.
    static let bedMargin: Double = 0.30
    /// The bed's thickness (it spans y 0 … 0.10): 0.10.
    static let bedThickness: Double = 0.10
    /// The bed's front edge, world z: 3.10.
    static let bedFront: Double = 3.10
    /// The bed's reach beyond the last tick's echoes, world units: 0.22.
    static let bedBack: Double = 0.22
    /// The beam's centre height: 1.90.
    static let beamY: Double = 1.90
    /// The beam's height and depth: 0.12.
    static let beamSide: Double = 0.12
    /// The beam's length beyond the line width: 0.40.
    static let beamOverhang: Double = 0.40
    /// The beam's bevel radius: 0.03.
    static let beamBevel: Double = 0.03
    /// The centre height of every badge and rail on the bed: 0.12.
    static let badgeY: Double = 0.12
    /// The thickness of every badge: 0.04.
    static let badgeDepth: Double = 0.04
    /// The circumradius of a mark badge: 0.30.
    static let markRadius: Double = 0.30
    /// A rail's length beyond the line width: 0.20.
    static let railOverhang: Double = 0.20
    /// A rail's height: 0.04.
    static let railHeight: Double = 0.04
    /// A rail's depth: 0.08.
    static let railDepth: Double = 0.08
    /// A rail's bevel radius: 0.015.
    static let railBevel: Double = 0.015
    /// The dial sectors' base height: 0.10.
    static let dialBase: Double = 0.10
    /// The dial ring's inner radius: 0.22.
    static let dialInner: Double = 0.22
    /// The dial ring's outer radius: 0.40.
    static let dialOuter: Double = 0.40
    /// The share of a slot's arc its sector fills: 0.8.
    static let dialShare: Double = 0.8
    /// A held slot's sector height: 0.18.
    static let heldHeight: Double = 0.18
    /// A free slot's sector height: 0.06.
    static let freeHeight: Double = 0.06
    /// The circumradius of a dial's glyph badge: 0.16.
    static let dialGlyphRadius: Double = 0.16
    /// The height of the echoes and the cursor: 0.30.
    static let echoY: Double = 0.30
    /// A moving echo's sphere radius: 0.12.
    static let echoRadius: Double = 0.12
    /// A held echo's box size: 0.20.
    static let echoBox: Double = 0.20
    /// A shadow disc's radius: 0.24.
    static let shadowRadius: Double = 0.24
    /// A shadow disc's bottom height: 0.145.
    static let shadowBottom: Double = 0.145
    /// A shadow disc's top height: 0.16.
    static let shadowTop: Double = 0.16
    /// The pivots' height (the rods' upper end): 1.84.
    static let pivotY: Double = 1.84
    /// The bobs' centre height: 0.62.
    static let bobY: Double = 0.62
    /// A rod's radius: 0.03.
    static let rodRadius: Double = 0.03
    /// A free bob's sphere radius: 0.22.
    static let bobRadius: Double = 0.22
    /// A locked bob's cube size: 0.36.
    static let bobCube: Double = 0.36
    /// A locked bob's bevel radius: 0.06.
    static let bobBevel: Double = 0.06
    /// The circumradius of a bob's glyph tag: 0.10.
    static let tagRadius: Double = 0.10
    /// A glyph tag's depth: 0.03.
    static let tagDepth: Double = 0.03
    /// The z of a glyph tag's back face (just in front of the bob): 1.245.
    static let tagZ: Double = 1.245
    /// The cursor bar's radius: 0.025.
    static let cursorRadius: Double = 0.025
    /// The cursor bar's reach beyond half the line width: 0.10.
    static let cursorOverhang: Double = 0.10
    /// A dial pointer's distance from the dial centre: 0.55.
    static let pointerReach: Double = 0.55
    /// A dial pointer's height: 0.16.
    static let pointerY: Double = 0.16
    /// A dial pointer's sphere radius: 0.05.
    static let pointerRadius: Double = 0.05
    /// A verdict ring's inner radius: 0.16.
    static let ringInner: Double = 0.16
    /// A verdict ring's outer radius: 0.21.
    static let ringOuter: Double = 0.21
    /// A verdict ring's half height: 0.03.
    static let ringHalf: Double = 0.03

    /// World x of line position `position`: x − (W − 1) ÷ 2 (an integer or a half-integer, exact).
    ///
    /// Range: any position. Cost: O(1). Deterministic.
    public static func lineX(_ level: PendulumTimeglassLevel, _ position: Int) -> Double {
        Double(position) - Double(level.width - 1) / 2
    }

    /// World z of tick `tick`: 0.20 − 0.5 t (one correctly rounded subtraction).
    ///
    /// Range: any tick. Cost: O(1). Deterministic.
    public static func tickZ(_ tick: Int) -> Double {
        pastZ - tickPitch * Double(tick)
    }

    /// The focus tick of `schedule`: the synchronizing or contact tick of `PendulumTimeglassRun.physicalJudge`, else
    /// the window's first tick.
    ///
    /// Range: any schedule the run accepts. Cost: one run. Deterministic.
    public static func focusTick(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule) -> Int {
        switch PendulumTimeglassRun.physicalJudge(level, schedule) {
        case let .synced(tick): return tick
        case let .contact(tick, _, _): return tick
        case .unsynced, .impossible: return level.window.first ?? 0
        }
    }

    /// The scene of `level` at `schedule`, `tick` and quality `tier` (through a fresh `TimeglassSceneCache`).
    ///
    /// Range: `tier` 0 … 3, `tick` 0 … horizon, `schedule` a board of the level (checked in that order; nothing is
    /// built before the checks pass). Cost: one readout, one judgement, the parts of each row tried (at most 4) and
    /// one validation per built mesh. Deterministic.
    /// - Throws: `.tier`, `.tick`, `.schedule(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    public static func compile(_ level: PendulumTimeglassLevel, schedule: TimeglassSchedule, tick: Int,
                               tier: Int) throws(PendulumTimeglassSceneError) -> TimeglassSceneSnapshot {
        let cache: TimeglassSceneCache = TimeglassSceneCache(level: level)
        return try cache.snapshot(schedule: schedule, tick: tick, tier: tier)
    }

    /// The scene planned against an explicit `budget` (the step-down and refusal tests). As the public overload.
    /// - Throws: `.tier`, `.tick`, `.schedule(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    static func compile(_ level: PendulumTimeglassLevel, schedule: TimeglassSchedule, tick: Int, tier: Int,
                        budget: FamilyBudget) throws(PendulumTimeglassSceneError) -> TimeglassSceneSnapshot {
        let cache: TimeglassSceneCache = TimeglassSceneCache(level: level)
        return try cache.snapshot(schedule: schedule, tick: tick, tier: tier, budget: budget)
    }

    /// The authored camera of `snapshot`: `SphereFraming.authoredCamera(centre:radius:)` of its bounds.
    ///
    /// Range: any snapshot. Cost: O(1). Deterministic.
    public static func camera(_ snapshot: TimeglassSceneSnapshot) -> OrbitCamera {
        SphereFraming.authoredCamera(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius)
    }

    // MARK: Validation

    /// The tier, then the tick, then the first failing board check (research D5); nothing is read from the run or
    /// built before they pass. Cost: O(loop · pendulums). Deterministic.
    /// - Throws: `.tier(tier)` outside 0 … 3; `.tick(tick)` outside 0 … horizon; `.schedule(reason:)` with
    ///   `boardReason`'s text.
    static func validate(_ level: PendulumTimeglassLevel, schedule: TimeglassSchedule, tick: Int,
                         tier: Int) throws(PendulumTimeglassSceneError) {
        guard tier >= 0, tier < TimeglassSceneDetail.table.count else { throw .tier(tier) }
        guard tick >= 0, tick <= level.horizon else { throw .tick(tick) }
        if let reason = boardReason(level, schedule) { throw .schedule(reason: reason) }
    }

    /// `PendulumTimeglassPuzzle.isBoard`'s checks split by reason in its order: "slots" (slot count ≠ loop), per slot
    /// s "slot <s>" (a hold list not strictly ascending or an index outside 0 ..< n), per locked pendulum k in the
    /// level's order "locked <k>" (held in a slot other than its start holds); nil exactly when `isBoard` holds.
    ///
    /// Range: any schedule. Cost: O(loop · pendulums). Deterministic.
    static func boardReason(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule) -> String? {
        let holds: [[Int]] = schedule.holds
        guard holds.count == level.loop else { return "slots" }
        let count: Int = level.pendulumCount
        for (slot, list) in holds.enumerated() {
            var previous: Int = -1
            for index in list {
                if index <= previous || index >= count { return "slot \(slot)" }
                previous = index
            }
        }
        for pendulum in level.locked {
            for slot in 0..<level.loop
            where holds[slot].contains(pendulum) != level.startHolds[slot].contains(pendulum) {
                return "locked \(pendulum)"
            }
        }
        return nil
    }

    // MARK: Part builders

    /// The bed: a flat prism of 4 points spanning x ±(max(W, n) ÷ 2 + 0.30), z −(0.22 + 0.5 H) … 3.10 and y 0 … 0.10.
    ///
    /// Range: `width`, `pendulums` ≥ 1, `horizon` ≥ 0. Cost: 24 vertices. Deterministic.
    /// - Throws: `MeshError` from `Mesh.flatPrism` (cannot occur for these ranges, research D13).
    static func bedMesh(width: Int, pendulums: Int, horizon: Int) throws(MeshError) -> Mesh {
        let halfX: Double = Double(max(width, pendulums)) / 2 + bedMargin
        let back: Double = bedBack + tickPitch * Double(horizon)
        let outline: [Vec2] = [Vec2(-halfX, -bedFront), Vec2(halfX, -bedFront), Vec2(halfX, back),
                               Vec2(-halfX, back)]
        return try Mesh.flatPrism(outline: outline, depth: bedThickness, centre: Vec3(0, bedThickness / 2, 0))
    }

    /// The beam: a bevelled box (W + 0.40) × 0.12 × 0.12, bevel 0.03, at (0, 1.90, 1.0).
    ///
    /// Range: `width` ≥ 1. Cost: one bevelled box. Deterministic.
    /// - Throws: `MeshError` from `Mesh.bevelledBox` (cannot occur, research D13).
    static func beamMesh(width: Int, detail: TimeglassSceneDetail) throws(MeshError) -> Mesh {
        let box: Mesh = try Mesh.bevelledBox(size: Vec3(Double(width) + beamOverhang, beamSide, beamSide),
                                             radius: beamBevel, segments: detail.bevelSegments)
        return box.translated(by: Vec3(0, beamY, presentZ))
    }

    /// A glyph badge: a flat prism of `MeshOutline.glyphShape(shape, circumradius: radius)`, depth 0.04, at `centre`.
    ///
    /// Range: any shape; `radius` finite and > 0. Cost: at most 72 vertices. Deterministic.
    /// - Throws: `MeshError` from `glyphShape` or `Mesh.flatPrism`.
    static func badgeMesh(shape: Int, radius: Double, centre: Vec3) throws(MeshError) -> Mesh {
        let outline: [Vec2] = try MeshOutline.glyphShape(shape, circumradius: radius)
        return try Mesh.flatPrism(outline: outline, depth: badgeDepth, centre: centre)
    }

    /// The marks: per pendulum k a badge of glyph shape k, circumradius 0.30, at (X(m_k), 0.12, 1.0), merged.
    ///
    /// Range: a checked level. Cost: one badge per pendulum. Deterministic.
    /// - Throws: `MeshError` from a badge or `Mesh.merged`.
    static func marksMesh(_ level: PendulumTimeglassLevel) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = []
        for pendulum in 0..<level.pendulumCount {
            meshes.append(try badgeMesh(shape: pendulum, radius: markRadius,
                                        centre: Vec3(lineX(level, level.marks[pendulum]), badgeY, presentZ)))
        }
        return try Mesh.merged(meshes)
    }

    /// The window: a rail (W + 0.20) × 0.04 × 0.08, bevel 0.015, at (0, 0.12, z_first), and a second at z_last when
    /// `first < last`.
    ///
    /// Range: `width` ≥ 1, `first` ≤ `last`. Cost: one or two bevelled boxes. Deterministic.
    /// - Throws: `MeshError` from `Mesh.bevelledBox` or `Mesh.merged`.
    static func windowMesh(width: Int, first: Int, last: Int, detail: TimeglassSceneDetail) throws(MeshError) -> Mesh {
        let rail: Mesh = try Mesh.bevelledBox(size: Vec3(Double(width) + railOverhang, railHeight, railDepth),
                                              radius: railBevel, segments: detail.bevelSegments)
        var meshes: [Mesh] = [rail.translated(by: Vec3(0, badgeY, tickZ(first)))]
        if first < last { meshes.append(rail.translated(by: Vec3(0, badgeY, tickZ(last)))) }
        return try Mesh.merged(meshes)
    }

    /// The base centre of dial `pendulum` of `count`: (k − (n − 1) ÷ 2, 0.10, 2.40).
    ///
    /// Range: any index; `count` ≥ 1. Cost: O(1). Deterministic.
    static func dialCentre(_ pendulum: Int, count: Int) -> Vec3 {
        Vec3(Double(pendulum) - Double(count - 1) / 2, dialBase, dialZ)
    }

    /// Dial `pendulum`: a sector ring (inner 0.22, outer 0.40, share 0.8, spoke 0 toward −z) with one sector per
    /// slot, 0.18 tall where `held` and 0.06 where free, and a badge of glyph shape k, circumradius 0.16, at the
    /// dial's centre, merged.
    ///
    /// Range: `held` of loop length ≥ 2. Cost: one sector ring and one badge. Deterministic.
    /// - Throws: `MeshError` from `Mesh.sectorRing`, the badge or `Mesh.merged`.
    static func dialMesh(pendulum: Int, count: Int, held: [Bool],
                         detail: TimeglassSceneDetail) throws(MeshError) -> Mesh {
        let base: Vec3 = dialCentre(pendulum, count: count)
        var heights: [Double] = []
        heights.reserveCapacity(held.count)
        for flag in held { heights.append(flag ? heldHeight : freeHeight) }
        let ring: Mesh = try Mesh.sectorRing(around: base, inner: dialInner, outer: dialOuter, heights: heights,
                                             share: dialShare, firstSpoke: 0, steps: detail.arcSteps)
        let glyph: Mesh = try badgeMesh(shape: pendulum, radius: dialGlyphRadius,
                                        centre: Vec3(base.x, badgeY, base.z))
        return try Mesh.merged([ring, glyph])
    }

    /// Echoes of `record`: per tick t a `Mesh.dialMark` at (X(x_k(t)), 0.30, z_t), a box of 0.20 where the step into
    /// t was held and a sphere of 0.12 otherwise (tick 0 a sphere), merged.
    ///
    /// Range: a record of a checked level. Cost: horizon + 1 shapes. Deterministic.
    /// - Throws: `MeshError` from `Mesh.dialMark` or `Mesh.merged`.
    static func echoesMesh(_ level: PendulumTimeglassLevel, record: TimeglassEchoRecord,
                           detail: TimeglassSceneDetail) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = []
        meshes.reserveCapacity(record.positions.count)
        for (tick, position) in record.positions.enumerated() {
            let held: Bool = tick > 0 && record.held[tick - 1]
            meshes.append(try Mesh.dialMark(at: Vec3(lineX(level, position), echoY, tickZ(tick)), adjustable: !held,
                                            radius: echoRadius, cubeSize: echoBox, cubeBevel: 0,
                                            sphereSegments: detail.echoSegments,
                                            bevelSegments: detail.bevelSegments))
        }
        return try Mesh.merged(meshes)
    }

    /// Pendulum `pendulum` at line position `position`: the shadow disc (band 0 … 0.24, y 0.145 … 0.16) under the
    /// bob, the rod (capsule of 0.03 from the pivot at y 1.84 to the bob), the bob at (X(x), 0.62, 1.0) (a sphere of
    /// 0.22, or a 0.36 cube with bevel 0.06 when locked) and the glyph tag (an extrusion of glyph shape k,
    /// circumradius 0.10, depth 0.03, at z 1.245), merged.
    ///
    /// Range: a pendulum of a checked level. Cost: four shapes. Deterministic.
    /// - Throws: `MeshError` from a builder, `glyphShape` or `Mesh.merged`.
    static func pendulumMesh(_ level: PendulumTimeglassLevel, pendulum: Int, position: Int,
                             detail: TimeglassSceneDetail) throws(MeshError) -> Mesh {
        let x: Double = lineX(level, position)
        let shadow: Mesh = try Mesh.band(inner: 0, outer: shadowRadius, bottom: shadowBottom, top: shadowTop,
                                         segments: detail.ringSegments).translated(by: Vec3(x, 0, presentZ))
        let rod: Mesh = try Mesh.capsule(from: Vec3(lineX(level, level.pivots[pendulum]), pivotY, presentZ),
                                         to: Vec3(x, bobY, presentZ), radius: rodRadius,
                                         segments: detail.capsuleSegments)
        let bob: Mesh = try Mesh.dialMark(at: Vec3(x, bobY, presentZ), adjustable: !level.locked.contains(pendulum),
                                          radius: bobRadius, cubeSize: bobCube, cubeBevel: bobBevel,
                                          sphereSegments: detail.sphereSegments, bevelSegments: detail.bevelSegments)
        let outline: [Vec2] = try MeshOutline.glyphShape(pendulum, circumradius: tagRadius)
        let tag: Mesh = try Mesh.extrusion(outline: outline, depth: tagDepth, caps: true)
            .translated(by: Vec3(x, bobY, tagZ))
        return try Mesh.merged([shadow, rod, bob, tag])
    }

    /// The cursor at `tick`: a capsule of 0.025 across the line at (±(W ÷ 2 + 0.10), 0.30, z_t) and per dial k a
    /// pointer sphere of 0.05 at (X_k + 0.55 sin θ, 0.16, 2.40 − 0.55 cos θ), θ = 2π (t mod L) ÷ L, merged.
    ///
    /// Range: `tick` ≥ 0 of a checked level. Cost: one capsule and one sphere per pendulum. Deterministic (libm).
    /// - Throws: `MeshError` from `Mesh.capsule`, `Mesh.sphere` or `Mesh.merged`.
    static func cursorMesh(_ level: PendulumTimeglassLevel, tick: Int,
                           detail: TimeglassSceneDetail) throws(MeshError) -> Mesh {
        let reach: Double = Double(level.width) / 2 + cursorOverhang
        let z: Double = tickZ(tick)
        var meshes: [Mesh] = [try Mesh.capsule(from: Vec3(-reach, echoY, z), to: Vec3(reach, echoY, z),
                                               radius: cursorRadius, segments: detail.capsuleSegments)]
        let slot: Int = tick % level.loop
        let theta: Double = 2 * Double.pi * Double(slot) / Double(level.loop)
        for pendulum in 0..<level.pendulumCount {
            let centre: Vec3 = dialCentre(pendulum, count: level.pendulumCount)
            meshes.append(try Mesh.sphere(centre: Vec3(centre.x + pointerReach * sin(theta), pointerY,
                                                       centre.z - pointerReach * cos(theta)),
                                          radius: pointerRadius, segments: detail.echoSegments))
        }
        return try Mesh.merged(meshes)
    }

    /// A verdict ring: a band 0.16 … 0.21, y −0.03 … 0.03, of `segments` segments, moved to `centre` (4 segments
    /// make the contact frame).
    ///
    /// Range: `segments` ≥ 4. Cost: one band. Deterministic.
    /// - Throws: `MeshError` from `Mesh.band`.
    static func ringMesh(at centre: Vec3, segments: Int) throws(MeshError) -> Mesh {
        try Mesh.band(inner: ringInner, outer: ringOuter, bottom: -ringHalf, top: ringHalf, segments: segments)
            .translated(by: centre)
    }

    // MARK: Parts

    /// The colour role of `kind` (one per kind). Cost: O(1).
    static func role(_ kind: TimeglassPartKind) -> TimeglassColorRole {
        switch kind {
        case .ground: return .ground
        case .frame: return .frame
        case .marks: return .mark
        case .window: return .window
        case .dial: return .dial
        case .echoes: return .echo
        case .pendulum: return .pendulum
        case .cursor: return .cursor
        case .verdict: return .verdict
        }
    }

    /// `SceneMeshBuild.closed` named "<kind> <index>": the build and its closed validation. Cost: the build.
    /// - Throws: `.mesh(part: "<kind> <index>", reason:)` for a builder error or an open or invalid mesh.
    static func closedMesh(_ kind: TimeglassPartKind, index: Int,
                           _ make: () throws(MeshError) -> Mesh) throws(PendulumTimeglassSceneError) -> Mesh {
        try SceneMeshBuild.closed("\(kind.rawValue) \(index)", as: PendulumTimeglassSceneError.self, make)
    }

    /// A cached build's untyped error (`MeshCache.mesh(for:build:)` rethrows untyped) as `.mesh(part: "<kind>
    /// <index>", reason:)`, keeping a scene error's own reason. Cost: O(1).
    static func cacheFailure(_ error: any Error, kind: TimeglassPartKind, index: Int) -> PendulumTimeglassSceneError {
        let part: String = "\(kind.rawValue) \(index)"
        if let scene = error as? PendulumTimeglassSceneError, case .mesh(_, let reason) = scene {
            return .mesh(part: part, reason: reason)
        }
        // Unreachable: the cached build is `closedMesh`, which throws only `.mesh(part:reason:)`.
        return .mesh(part: part, reason: "\(error)")
    }

    // MARK: Records

    /// The records of a validated (schedule, tick) from one `PendulumTimeglassRun.readout`: per pendulum its echo
    /// record, its pendulum record at `tick` and its slot-flag mask (bit s set when slot s holds it), the verdict
    /// shape of the readout's judgement (`physicalJudge`), `readoutHash` and the canonical text of `judge`.
    ///
    /// Range: a board of the level and a tick 0 … horizon. Cost: one readout, one judgement, one readout hash.
    /// Deterministic.
    static func records(_ level: PendulumTimeglassLevel, schedule: TimeglassSchedule,
                        tick: Int) -> TimeglassSceneRecords {
        let readout: TimeglassReadout = PendulumTimeglassRun.readout(level, schedule)
        let count: Int = level.pendulumCount
        var echoes: [TimeglassEchoRecord] = []
        var pendulums: [TimeglassPendulumRecord] = []
        var masks: [Int] = []
        for pendulum in 0..<count {
            var positions: [Int] = []
            var held: [Bool] = []
            positions.reserveCapacity(readout.ticks.count)
            held.reserveCapacity(readout.ticks.count)
            for row in readout.ticks {
                positions.append(row.positions[pendulum])
                if row.tick > 0 { held.append(row.held[pendulum]) }
            }
            echoes.append(TimeglassEchoRecord(pendulum: pendulum, positions: positions, held: held))
            let position: Int = positions[tick]
            pendulums.append(TimeglassPendulumRecord(pendulum: pendulum, pivot: level.pivots[pendulum],
                                                     position: position, locked: level.locked.contains(pendulum),
                                                     onMark: position == level.marks[pendulum]))
            var mask: Int = 0
            for slot in 0..<level.loop where schedule.holds[slot].contains(pendulum) { mask |= 1 << slot }
            masks.append(mask)
        }
        var verdict: TimeglassVerdictShape?
        switch readout.judgement {
        case let .synced(synced):
            verdict = TimeglassVerdictShape(text: "synced:\(synced)", tick: synced, contact: nil)
        case let .contact(touched, first, second):
            let swapped: Bool = readout.ticks[touched].contact?.swapped ?? false
            let sum: Int = readout.ticks[touched].positions[first] + readout.ticks[touched].positions[second]
            verdict = TimeglassVerdictShape(text: "contact:\(touched):\(first),\(second)" + (swapped ? "s" : "")
                                                + "@\(sum)",
                                            tick: touched, contact: (sum: sum, swapped: swapped))
        case .unsynced, .impossible:
            verdict = nil
        }
        return TimeglassSceneRecords(echoes: echoes, pendulums: pendulums, masks: masks, verdict: verdict,
                                     readout: PendulumTimeglassRun.readoutHash(level, schedule),
                                     judgement: PendulumTimeglassRun.judge(level, schedule).canonicalText)
    }

    /// A dial's records: the `loop` slot flags of `mask` ("1" when slot s holds the pendulum), then "l" when locked.
    ///
    /// Range: `loop` ≥ 0. Cost: O(loop). Deterministic.
    static func dialText(mask: Int, loop: Int, locked: Bool) -> String {
        var flags: [Bool] = []
        flags.reserveCapacity(loop)
        for slot in 0..<loop { flags.append((mask >> slot) & 1 == 1) }
        return TimeglassSceneText.flags(flags) + (locked ? "l" : "")
    }

    // MARK: Probe seams

    /// The 15 pieces of the probe's `PROBE piece` line in order (bed, box, free-bob, capsule, shadow, synced-ring,
    /// contact-frame, dial-3, dial-8, echo-sphere, echo-box, glyph-0, glyph-1, glyph-2, glyph-3) on detail row `row`,
    /// from the compiler's own part builders and constants (research D2), each validated closed. Cost: 15 builds.
    /// - Throws: `.tier(row)` outside 0 … 3; `.mesh(part: <name>, …)` from a builder (cannot occur, research D13).
    static func pieceMeshes(row: Int) throws(PendulumTimeglassSceneError) -> [(name: String, mesh: Mesh)] {
        guard row >= 0, row < TimeglassSceneDetail.table.count else { throw .tier(row) }
        let detail: TimeglassSceneDetail = TimeglassSceneDetail.table[row]
        let origin: Vec3 = Vec3(0, 0, 0)
        var pieces: [(name: String, mesh: Mesh)] = []
        func add(_ name: String, _ make: () throws(MeshError) -> Mesh) throws(PendulumTimeglassSceneError) {
            pieces.append((name: name, mesh: try SceneMeshBuild.closed(name, as: PendulumTimeglassSceneError.self,
                                                                       make)))
        }
        try add("bed") { () throws(MeshError) -> Mesh in try bedMesh(width: 2, pendulums: 1, horizon: 1) }
        try add("box") { () throws(MeshError) -> Mesh in try beamMesh(width: 2, detail: detail) }
        try add("free-bob") { () throws(MeshError) -> Mesh in
            try Mesh.sphere(centre: origin, radius: bobRadius, segments: detail.sphereSegments)
        }
        try add("capsule") { () throws(MeshError) -> Mesh in
            try Mesh.capsule(from: origin, to: Vec3(0, 1, 0), radius: rodRadius, segments: detail.capsuleSegments)
        }
        try add("shadow") { () throws(MeshError) -> Mesh in
            try Mesh.band(inner: 0, outer: shadowRadius, bottom: shadowBottom, top: shadowTop,
                          segments: detail.ringSegments)
        }
        try add("synced-ring") { () throws(MeshError) -> Mesh in
            try ringMesh(at: origin, segments: detail.ringSegments)
        }
        try add("contact-frame") { () throws(MeshError) -> Mesh in try ringMesh(at: origin, segments: 4) }
        for loop in [3, 8] {
            try add("dial-\(loop)") { () throws(MeshError) -> Mesh in
                try Mesh.sectorRing(around: origin, inner: dialInner, outer: dialOuter,
                                    heights: Array(repeating: freeHeight, count: loop), share: dialShare,
                                    firstSpoke: 0, steps: detail.arcSteps)
            }
        }
        try add("echo-sphere") { () throws(MeshError) -> Mesh in
            try Mesh.dialMark(at: origin, adjustable: true, radius: echoRadius, cubeSize: echoBox, cubeBevel: 0,
                              sphereSegments: detail.echoSegments, bevelSegments: detail.bevelSegments)
        }
        try add("echo-box") { () throws(MeshError) -> Mesh in
            try Mesh.dialMark(at: origin, adjustable: false, radius: echoRadius, cubeSize: echoBox, cubeBevel: 0,
                              sphereSegments: detail.echoSegments, bevelSegments: detail.bevelSegments)
        }
        for shape in 0..<4 {
            try add("glyph-\(shape)") { () throws(MeshError) -> Mesh in
                try badgeMesh(shape: shape, radius: markRadius, centre: origin)
            }
        }
        return pieces
    }

    /// The 18 synthetic parts that attain the rules bound on detail row `row` (research D6): width 24, four
    /// pendulums, horizon 120, loop 8, window 60 … 120 (two rails), pendulums 0 … 2 locked (cube bobs), every slot
    /// held, every echo the shape with more vertices on that row (a sphere on rows 0 and 1, a box on rows 2 and 3),
    /// four synced rings; from the compiler's own part builders, each validated closed. Records "bound".
    ///
    /// Cost: 18 parts, at most 24,535 vertices. Deterministic.
    /// - Throws: `.tier(row)` outside 0 … 3; `.mesh(part:reason:)` from a builder (cannot occur, research D13).
    static func rulesBoundParts(row: Int) throws(PendulumTimeglassSceneError) -> [TimeglassScenePart] {
        guard row >= 0, row < TimeglassSceneDetail.table.count else { throw .tier(row) }
        let detail: TimeglassSceneDetail = TimeglassSceneDetail.table[row]
        let width: Int = 24, count: Int = 4, horizon: Int = 120, loop: Int = 8, first: Int = 60
        let origin: Vec3 = Vec3(0, 0, 0)
        let sphere: Mesh = try closedMesh(.echoes, index: 0) { () throws(MeshError) -> Mesh in
            try Mesh.dialMark(at: origin, adjustable: true, radius: echoRadius, cubeSize: echoBox, cubeBevel: 0,
                              sphereSegments: detail.echoSegments, bevelSegments: detail.bevelSegments)
        }
        let box: Mesh = try closedMesh(.echoes, index: 0) { () throws(MeshError) -> Mesh in
            try Mesh.dialMark(at: origin, adjustable: false, radius: echoRadius, cubeSize: echoBox, cubeBevel: 0,
                              sphereSegments: detail.echoSegments, bevelSegments: detail.bevelSegments)
        }
        let spheres: Bool = sphere.positions.count >= box.positions.count
        var parts: [TimeglassScenePart] = []
        func add(_ kind: TimeglassPartKind, _ index: Int,
                 _ make: () throws(MeshError) -> Mesh) throws(PendulumTimeglassSceneError) {
            let mesh: Mesh = try closedMesh(kind, index: index, make)
            parts.append(TimeglassScenePart(kind: kind, index: index, role: role(kind), mesh: mesh, records: "bound"))
        }
        try add(.ground, 0) { () throws(MeshError) -> Mesh in
            try bedMesh(width: width, pendulums: count, horizon: horizon)
        }
        try add(.frame, 0) { () throws(MeshError) -> Mesh in try beamMesh(width: width, detail: detail) }
        try add(.marks, 0) { () throws(MeshError) -> Mesh in
            var meshes: [Mesh] = []
            for pendulum in 0..<count {
                meshes.append(try badgeMesh(shape: pendulum, radius: markRadius,
                                            centre: Vec3(Double(pendulum) * 2, badgeY, presentZ)))
            }
            return try Mesh.merged(meshes)
        }
        try add(.window, 0) { () throws(MeshError) -> Mesh in
            try windowMesh(width: width, first: first, last: horizon, detail: detail)
        }
        for pendulum in 0..<count {
            try add(.dial, pendulum) { () throws(MeshError) -> Mesh in
                try dialMesh(pendulum: pendulum, count: count, held: Array(repeating: true, count: loop),
                             detail: detail)
            }
        }
        for pendulum in 0..<count {
            try add(.echoes, pendulum) { () throws(MeshError) -> Mesh in
                var meshes: [Mesh] = []
                for tick in 0...horizon {
                    meshes.append(try Mesh.dialMark(at: Vec3(Double(pendulum), echoY, tickZ(tick)),
                                                    adjustable: spheres, radius: echoRadius, cubeSize: echoBox,
                                                    cubeBevel: 0, sphereSegments: detail.echoSegments,
                                                    bevelSegments: detail.bevelSegments))
                }
                return try Mesh.merged(meshes)
            }
        }
        for pendulum in 0..<count {
            try add(.pendulum, pendulum) { () throws(MeshError) -> Mesh in
                let x: Double = Double(pendulum) * 2
                let shadow: Mesh = try Mesh.band(inner: 0, outer: shadowRadius, bottom: shadowBottom, top: shadowTop,
                                                 segments: detail.ringSegments).translated(by: Vec3(x, 0, presentZ))
                let rod: Mesh = try Mesh.capsule(from: Vec3(x + 1, pivotY, presentZ), to: Vec3(x, bobY, presentZ),
                                                 radius: rodRadius, segments: detail.capsuleSegments)
                let bob: Mesh = try Mesh.dialMark(at: Vec3(x, bobY, presentZ), adjustable: pendulum == count - 1,
                                                  radius: bobRadius, cubeSize: bobCube, cubeBevel: bobBevel,
                                                  sphereSegments: detail.sphereSegments,
                                                  bevelSegments: detail.bevelSegments)
                let outline: [Vec2] = try MeshOutline.glyphShape(pendulum, circumradius: tagRadius)
                let tag: Mesh = try Mesh.extrusion(outline: outline, depth: tagDepth, caps: true)
                    .translated(by: Vec3(x, bobY, tagZ))
                return try Mesh.merged([shadow, rod, bob, tag])
            }
        }
        try add(.cursor, 0) { () throws(MeshError) -> Mesh in
            let reach: Double = Double(width) / 2 + cursorOverhang
            var meshes: [Mesh] = [try Mesh.capsule(from: Vec3(-reach, echoY, 0), to: Vec3(reach, echoY, 0),
                                                   radius: cursorRadius, segments: detail.capsuleSegments)]
            for pendulum in 0..<count {
                meshes.append(try Mesh.sphere(centre: Vec3(Double(pendulum), pointerY, dialZ - pointerReach),
                                              radius: pointerRadius, segments: detail.echoSegments))
            }
            return try Mesh.merged(meshes)
        }
        try add(.verdict, 0) { () throws(MeshError) -> Mesh in
            var meshes: [Mesh] = []
            for pendulum in 0..<count {
                meshes.append(try ringMesh(at: Vec3(Double(pendulum), echoY, 0), segments: detail.ringSegments))
            }
            return try Mesh.merged(meshes)
        }
        return parts
    }
}

/// The verdict part's shape: its records text, its tick and, for a contact, where its frame stands.
struct TimeglassVerdictShape: Sendable, Equatable {
    /// "synced:<t>" or "contact:<t>:<i>,<j>[s]@<sum>".
    let text: String
    /// The synchronizing or contact tick.
    let tick: Int
    /// For a contact, the pair's position sum x_i(t) + x_j(t) and `BodyContact.swapped` of tick t; nil for synced.
    let contact: (sum: Int, swapped: Bool)?

    /// Equal when text, tick and contact place are equal. Cost: O(text). Deterministic.
    static func == (lhs: TimeglassVerdictShape, rhs: TimeglassVerdictShape) -> Bool {
        lhs.text == rhs.text && lhs.tick == rhs.tick && lhs.contact?.sum == rhs.contact?.sum
            && lhs.contact?.swapped == rhs.contact?.swapped
    }
}

/// The records of one validated (schedule, tick), read from one readout per snapshot.
struct TimeglassSceneRecords: Sendable, Equatable {
    /// One echo record per pendulum.
    let echoes: [TimeglassEchoRecord]
    /// One pendulum record per pendulum at the shown tick.
    let pendulums: [TimeglassPendulumRecord]
    /// Per pendulum the slot-flag mask (bit s set when slot s holds it; loop ≤ 8, so < 256).
    let masks: [Int]
    /// The verdict shape, nil when unsynced.
    let verdict: TimeglassVerdictShape?
    /// `PendulumTimeglassRun.readoutHash`.
    let readout: String
    /// `PendulumTimeglassRun.judge(...).canonicalText`.
    let judgement: String
}

/// The level-only meshes of one detail row.
struct TimeglassLevelMeshes {
    /// The ground part's mesh.
    let ground: Mesh
    /// The frame part's mesh.
    let frame: Mesh
    /// The marks part's mesh.
    let marks: Mesh
    /// The window part's mesh.
    let window: Mesh
}

/// The scene cache of one level: the level-only meshes (ground, frame, marks, window) per detail row and one
/// `MeshCache` of 256 dial, echoes and pendulum parts keyed `UInt64(((row · 3 + kind) · 4 + pendulum) · 256 +
/// value)` (kind 0 dial, 1 echoes, 2 pendulum; value the slot-flag mask or the position); the cursor, the verdict and
/// the records are built per snapshot (research D7).
///
/// Ownership: not `Sendable`, like the shared `MeshCache` it holds; one actor owns a cache (the presenter on the main
/// actor, or one test) and never shares it. Cost: a snapshot builds only the parts it has not seen. Deterministic:
/// a snapshot equals `PendulumTimeglassSceneCompiler.compile` of the same input.
public final class TimeglassSceneCache {
    /// The entry cap of the part cache: 256 (the curriculum needs at most 38 keys × 4 rows = 152).
    static let partCapacity: Int = 256
    /// The level the cache serves.
    let level: PendulumTimeglassLevel
    /// The level's fingerprint, read once.
    let fingerprint: String
    /// The dial, echoes and pendulum part meshes (least recently used evicted first past the cap).
    let partMeshes: MeshCache
    /// The level-only meshes per detail row (at most 4 entries).
    var levelMeshes: [Int: TimeglassLevelMeshes] = [:]

    /// How many times the level-only meshes of a row were built. Cost: O(1).
    public private(set) var levelBuilds: Int
    /// How many dial, echoes and pendulum parts were built: the part cache's misses. Cost: O(1).
    public var partBuilds: Int { partMeshes.misses }

    /// An empty cache for `level` keeping at most 256 part meshes. Cost: the level fingerprint.
    public init(level: PendulumTimeglassLevel) {
        self.level = level
        self.fingerprint = level.fingerprint
        self.partMeshes = MeshCache(maxEntries: Self.partCapacity)
        self.levelBuilds = 0
    }

    /// An empty cache keeping at most `partCap` part meshes (at least 1; the eviction seam).
    init(level: PendulumTimeglassLevel, partCap: Int) {
        self.level = level
        self.fingerprint = level.fingerprint
        self.partMeshes = MeshCache(maxEntries: max(partCap, 1))
        self.levelBuilds = 0
    }

    /// The scene at `schedule`, `tick` and `tier`, reusing cached meshes; equal to `compile`. Fail-closed order:
    /// tier, tick, board reasons, budget lookup, records, parts per row, batch plan; a throw leaves no partial
    /// snapshot and a refused input builds nothing.
    /// - Throws: as `PendulumTimeglassSceneCompiler.compile`.
    public func snapshot(schedule: TimeglassSchedule, tick: Int,
                         tier: Int) throws(PendulumTimeglassSceneError) -> TimeglassSceneSnapshot {
        try PendulumTimeglassSceneCompiler.validate(level, schedule: schedule, tick: tick, tier: tier)
        let budget: FamilyBudget
        do throws(BatchPlanError) {
            budget = try FamilyBudget.round3(PendulumTimeglassSceneCompiler.family, tier: tier)
        } catch {
            // Unreachable: the tier is validated first and the table holds tiers 0 … 3 (research D13).
            throw .tier(tier)
        }
        return try planned(schedule: schedule, tick: tick, tier: tier, budget: budget)
    }

    /// The scene planned against an explicit `budget` (the step-down and refusal seam). As the public overload.
    /// - Throws: `.tier`, `.tick`, `.schedule(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    func snapshot(schedule: TimeglassSchedule, tick: Int, tier: Int,
                  budget: FamilyBudget) throws(PendulumTimeglassSceneError) -> TimeglassSceneSnapshot {
        try PendulumTimeglassSceneCompiler.validate(level, schedule: schedule, tick: tick, tier: tier)
        return try planned(schedule: schedule, tick: tick, tier: tier, budget: budget)
    }

    /// The snapshot of validated inputs: the records (one readout), the parts row by row from `tier` until one fits
    /// `budget` (`SceneRowPlan.firstFitting`) and the bounds of `MeshBounds.sphere(enclosing:)`.
    /// - Throws: `.mesh(part:reason:)` from a part or a plan error (`.mesh(part: "scene", …)`);
    ///   `.budget(tier:vertices:)` past row 3 with row 3's vertices.
    func planned(schedule: TimeglassSchedule, tick: Int, tier: Int,
                 budget: FamilyBudget) throws(PendulumTimeglassSceneError) -> TimeglassSceneSnapshot {
        let found: TimeglassSceneRecords = PendulumTimeglassSceneCompiler.records(level, schedule: schedule,
                                                                                  tick: tick)
        let fitted: (row: Int, parts: [TimeglassScenePart], plan: BatchPlan) = try SceneRowPlan.firstFitting(
            from: tier, rowCount: TimeglassSceneDetail.table.count, budget: budget,
            as: PendulumTimeglassSceneError.self, mesh: { (part: TimeglassScenePart) -> Mesh in part.mesh }
        ) { (row: Int) throws(PendulumTimeglassSceneError) -> [TimeglassScenePart] in
            try rowParts(row: row, tick: tick, records: found)
        }
        var meshes: [Mesh] = []
        meshes.reserveCapacity(fitted.parts.count)
        for part in fitted.parts { meshes.append(part.mesh) }
        let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
        return TimeglassSceneSnapshot(levelFingerprint: fingerprint, schedule: schedule, tick: tick, tier: tier,
                                      detailTier: fitted.row, parts: fitted.parts, echoes: found.echoes,
                                      pendulums: found.pendulums, verdict: found.verdict?.text,
                                      readout: found.readout, judgement: found.judgement,
                                      vertexCount: fitted.plan.vertexCount, drawCalls: fitted.plan.drawCalls,
                                      boundsCentre: sphere.centre, boundsRadius: sphere.radius)
    }

    /// Every part of row `row` in scene order: ground, frame, marks, window, dials, echoes, pendulums, cursor and the
    /// verdict (when synced or contact), with their records texts. Cost: the parts not cached, the cursor and the
    /// verdict.
    /// - Throws: `.mesh(part:reason:)` from a builder.
    func rowParts(row: Int, tick: Int,
                  records: TimeglassSceneRecords) throws(PendulumTimeglassSceneError) -> [TimeglassScenePart] {
        typealias Compiler = PendulumTimeglassSceneCompiler
        let detail: TimeglassSceneDetail = TimeglassSceneDetail.table[row]
        let fixed: TimeglassLevelMeshes = try levelEntry(detail)
        let level: PendulumTimeglassLevel = self.level
        let count: Int = level.pendulumCount
        var parts: [TimeglassScenePart] = []
        func append(_ kind: TimeglassPartKind, _ index: Int, _ mesh: Mesh, _ text: String) {
            parts.append(TimeglassScenePart(kind: kind, index: index, role: Compiler.role(kind), mesh: mesh,
                                            records: text))
        }
        append(.ground, 0, fixed.ground, CurriculumText.joined([level.width, count, level.horizon]))
        append(.frame, 0, fixed.frame, String(level.width))
        append(.marks, 0, fixed.marks, CurriculumText.joined(level.marks))
        append(.window, 0, fixed.window, CurriculumText.joined(level.window))
        for pendulum in 0..<count {
            let mask: Int = records.masks[pendulum]
            let mesh: Mesh = try cached(row: row, kind: .dial, pendulum: pendulum, value: mask) {
                () throws(MeshError) -> Mesh in
                var held: [Bool] = []
                for slot in 0..<level.loop { held.append((mask >> slot) & 1 == 1) }
                return try Compiler.dialMesh(pendulum: pendulum, count: count, held: held, detail: detail)
            }
            append(.dial, pendulum, mesh,
                   Compiler.dialText(mask: mask, loop: level.loop, locked: level.locked.contains(pendulum)))
        }
        for pendulum in 0..<count {
            let record: TimeglassEchoRecord = records.echoes[pendulum]
            let mesh: Mesh = try cached(row: row, kind: .echoes, pendulum: pendulum, value: records.masks[pendulum]) {
                () throws(MeshError) -> Mesh in
                try Compiler.echoesMesh(level, record: record, detail: detail)
            }
            append(.echoes, pendulum, mesh, record.text)
        }
        for pendulum in 0..<count {
            let record: TimeglassPendulumRecord = records.pendulums[pendulum]
            let mesh: Mesh = try cached(row: row, kind: .pendulum, pendulum: pendulum, value: record.position) {
                () throws(MeshError) -> Mesh in
                try Compiler.pendulumMesh(level, pendulum: pendulum, position: record.position, detail: detail)
            }
            append(.pendulum, pendulum, mesh, record.text)
        }
        let cursor: Mesh = try Compiler.closedMesh(.cursor, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.cursorMesh(level, tick: tick, detail: detail)
        }
        append(.cursor, 0, cursor, CurriculumText.joined([tick, tick % level.loop]))
        if let verdict = records.verdict {
            // Synced: one ring per pendulum on its mark at the synchronizing tick; contact: one 4-segment frame at
            // the pair's mean x and at z_t (a shared position) or (z_{t−1} + z_t) ÷ 2 (a swap).
            let mesh: Mesh = try Compiler.closedMesh(.verdict, index: 0) { () throws(MeshError) -> Mesh in
                if let contact = verdict.contact {
                    let x: Double = Double(contact.sum) / 2 - Double(level.width - 1) / 2
                    let z: Double = contact.swapped ? (Compiler.tickZ(verdict.tick - 1) + Compiler.tickZ(verdict.tick))
                        / 2 : Compiler.tickZ(verdict.tick)
                    return try Compiler.ringMesh(at: Vec3(x, Compiler.echoY, z), segments: 4)
                }
                var meshes: [Mesh] = []
                for pendulum in 0..<count {
                    let centre: Vec3 = Vec3(Compiler.lineX(level, level.marks[pendulum]), Compiler.echoY,
                                            Compiler.tickZ(verdict.tick))
                    meshes.append(try Compiler.ringMesh(at: centre, segments: detail.ringSegments))
                }
                return try Mesh.merged(meshes)
            }
            append(.verdict, 0, mesh, verdict.text)
        }
        return parts
    }

    /// The cached or new dial, echoes or pendulum part of `pendulum` on row `row`, key
    /// `UInt64(((row · 3 + kind) · 4 + pendulum) · 256 + value)` (kind 0 dial, 1 echoes, 2 pendulum). A thrown build
    /// is not stored.
    /// - Throws: `.mesh(part: "<kind> <pendulum>", reason:)` (through `cacheFailure`).
    func cached(row: Int, kind: TimeglassPartKind, pendulum: Int, value: Int,
                _ make: () throws(MeshError) -> Mesh) throws(PendulumTimeglassSceneError) -> Mesh {
        typealias Compiler = PendulumTimeglassSceneCompiler
        let kindCode: Int = kind == .dial ? 0 : (kind == .echoes ? 1 : 2)
        let key: UInt64 = UInt64(((row * 3 + kindCode) * 4 + pendulum) * 256 + value)
        do {
            return try partMeshes.mesh(for: key) { () throws -> Mesh in
                try Compiler.closedMesh(kind, index: pendulum, make)
            }
        } catch {
            throw Compiler.cacheFailure(error, kind: kind, index: pendulum)
        }
    }

    /// The cached or new level-only meshes of `detail`'s row; `levelBuilds` grows by 1 on a row's first use.
    /// - Throws: `.mesh(part:reason:)` (nothing is stored on a throw).
    func levelEntry(_ detail: TimeglassSceneDetail) throws(PendulumTimeglassSceneError) -> TimeglassLevelMeshes {
        typealias Compiler = PendulumTimeglassSceneCompiler
        if let entry = levelMeshes[detail.tier] { return entry }
        let level: PendulumTimeglassLevel = self.level
        let ground: Mesh = try Compiler.closedMesh(.ground, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.bedMesh(width: level.width, pendulums: level.pendulumCount, horizon: level.horizon)
        }
        let frame: Mesh = try Compiler.closedMesh(.frame, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.beamMesh(width: level.width, detail: detail)
        }
        let marks: Mesh = try Compiler.closedMesh(.marks, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.marksMesh(level)
        }
        // A checked level's window holds two ticks, first ≤ last.
        let first: Int = level.window.first ?? 0
        let last: Int = level.window.last ?? first
        let window: Mesh = try Compiler.closedMesh(.window, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.windowMesh(width: level.width, first: first, last: last, detail: detail)
        }
        let entry: TimeglassLevelMeshes = TimeglassLevelMeshes(ground: ground, frame: frame, marks: marks,
                                                               window: window)
        levelMeshes[detail.tier] = entry
        levelBuilds += 1
        return entry
    }
}
