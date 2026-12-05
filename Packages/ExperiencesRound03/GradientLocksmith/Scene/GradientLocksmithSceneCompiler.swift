// GradientLocksmithSceneCompiler — feature R03-G06-04 T-R03G0604-006, 008, 010, 012 (agent B) (FR-R03G0604-001 …
// 010, 012; SC-R03G0604-001 … 005, 007; clarifications; research D1 … D9; contract
// specs/r03-g06-04-procedural-geometry-scene-compiler/contracts/scene.md). The pure scene compiler of Gradient
// Locksmith and its per-level cache.
//
// Validation order (research D8): tier (0 … 3, `.tier`); the offsets count equal to the wheel count
// (`.offsets(wheel: -1, reason: "count")`); then per wheel in order an offset outside 0 … S − 1 ("range") and a
// fixed wheel turned ("fixed"); finally offsets the player cannot reach (`!GradientLocksmithPuzzle(level:).isBoard`,
// `.offsets(wheel: -1, reason: "unreachable")`, which also covers every geared wheel). The first bad value throws
// before any mesh is built, so the picture never shows a state the play could not hold.
//
// World mapping (research D1): y up, the lock on y = 0 centred on the origin. Wheel w spans radii
// a_w = 0.50 + 0.60 w … a_w + 0.50; seam s has its centre at 1.05 + 0.60 s. Spoke p of S is at θ = 2π p ÷ S clockwise
// from north (−z): x = r sin θ, z = −r cos θ. Outlines are drawn in the XY plane and laid flat by `Mesh.flatPrism`
// ((x, y, z) → (x, z, −y)), so the outline's math angle of spoke p is φ = π/2 − θ.
//
// Parts (research D2 … D5), each one closed world-space mesh drawn with the identity model matrix:
// - wheel w (role wheel): per sector j the block at spoke q = (j + r_w) mod S: `MeshOutline.annularSector(inner: a_w,
//   outer: a_w + 0.50, from: φ_q − 0.45 · 2π ÷ S, to: φ_q + 0.45 · 2π ÷ S, steps: row arc steps)` as a flat prism of
//   the kind's height (fixed 0.10, geared 0.14, free 0.18) with its bottom at y = 0; a free wheel adds one handle
//   sphere (radius 0.10, the row's sphere segments) at the mid radius a_w + 0.25 on sector 0's spoke, y = 0.28; a
//   geared wheel adds per sector a tooth `annularSector(a_w + 0.38, a_w + 0.48, φ_q ± 0.15 · 2π ÷ S, steps: 1)`
//   0.06 deep centred at y = 0.17; all merged in sector order (blocks, then the handle or the teeth); its hues are
//   `GradientLocksmithLock.shown` per spoke;
// - belt w (role belt) for the k-th geared wheel w in wheel order: two capped tubes (radius 0.035, the row's tube
//   sides, 2 points each) along θ_k = π/4 + k π/2 from the driver's mid radius to w's mid radius, offset ±0.08 along
//   the tangent (cos θ_k, 0, sin θ_k); sign +1: both at y = 0.48 (bar +0.08, bar −0.08); sign −1: a bar from +0.08 to
//   −0.08 at y = 0.48 and a bar from −0.08 to +0.08 at y = 0.60;
// - pins 0 (role pins): per pin in level order the revolution of the peg profile (row's revolution segments) moved to
//   its seam's centre radius at its spoke's angle, merged; its records come from `GradientLocksmithLock.judge`;
// - hub 0 (role hub): a sphere of radius 0.30 at (0, 0.30, 0) with the row's sphere segments.
// Tooth outlines are never reduced; blocks, teeth, handles, belts and pegs are never dropped. Every part is built
// through `SceneMeshBuild.closed` (`.mesh(part: "<kind> <index>", reason:)` with `MeshError.summary` or the report's
// first line, a refused `MeshOutline` included); cached parts are never validated again.
//
// Budget (research D6): `BatchPlanner.plan` with one opaque identity-model `DrawItem` per part against the requested
// tier's "Chromatic logic" budget; while the plan exceeds it, the next detail row is used; past row 3 the scene is
// refused with `.budget(tier:vertices:)`; any other plan error is `.mesh(part: "scene", reason:
// BatchPlanError.summary)`. Bounds: `MeshBounds.sphere(enclosing:)` of every part mesh. Digest (research D7):
// `StableHash.sha256Hex` of "gl-scene 1\n<tier> <detailTier>\n" and one line per part "<kind> <index> <mesh digest>"
// (a wheel adds " hues h0,…", the pins part " pins seam:spoke:delta:holds;…") ending in "\n", computed when read.
// Cache (research D9, FR-R03G0604-009): hub, belts and pins meshes once per detail row; each wheel mesh per (row,
// wheel, offset); spoke hues and pin records per snapshot (they are truth of the offsets, not geometry). `compile`
// runs a fresh cache and every part comes from the same builders, so a cache snapshot equals `compile` bit for bit.
import Foundation
import GradientLocksmithCore
import VisualCoreMath
import VisualCoreScenes

/// The pure scene compiler of Gradient Locksmith (see the file header for the rules).
///
/// Deterministic: no time, randomness, GPU state or UIKit; equal inputs give bit-equal snapshots on every platform.
public enum GradientLocksmithSceneCompiler {
    /// The family whose Round 3 budgets bound every scene.
    static let family: RenderFamily = .chromaticLogic
    /// The inner radius of the core (wheel 0), world units.
    static let coreRadius: Double = 0.50
    /// The distance from one wheel's inner radius to the next one's, world units (ring 0.50 plus seam 0.10).
    static let wheelPitch: Double = 0.60
    /// The radial width of a wheel's ring, world units.
    static let ringWidth: Double = 0.50
    /// The share of a sector's angle a block spans (the rest is the gap between blocks).
    static let blockShare: Double = 0.90
    /// The share of a sector's angle a tooth spans.
    static let toothShare: Double = 0.30
    /// The tooth's inner radius above a wheel's inner radius, world units.
    static let toothInner: Double = 0.38
    /// The tooth's outer radius above a wheel's inner radius, world units.
    static let toothOuter: Double = 0.48
    /// The depth of a tooth along world y, world units.
    static let toothDepth: Double = 0.06
    /// The height of a tooth's centre, world units (it spans y 0.14 … 0.20).
    static let toothCentre: Double = 0.17
    /// The radius of a free wheel's handle sphere, world units.
    static let handleRadius: Double = 0.10
    /// The height of a handle's centre, world units (it spans y 0.18 … 0.38).
    static let handleCentre: Double = 0.28
    /// The radius of a belt bar, world units.
    static let beltRadius: Double = 0.035
    /// The offset of a belt bar from the belt's angle, along the tangent, world units.
    static let beltOffset: Double = 0.08
    /// The height of a belt's low bar (both bars for sign +1), world units.
    static let beltLow: Double = 0.48
    /// The height of the high bar of a crossed (sign −1) belt, world units.
    static let beltHigh: Double = 0.60
    /// The peg profile (radius, height), bottom pole first: counter-clockwise around the region it bounds.
    static let pegProfile: [Vec2] = [
        Vec2(0, 0), Vec2(0.04, 0), Vec2(0.04, 0.26), Vec2(0.07, 0.28), Vec2(0.07, 0.34), Vec2(0, 0.36),
    ]
    /// The radius of the hub sphere, world units.
    static let hubRadius: Double = 0.30
    /// The centre of the hub sphere.
    static let hubCentre: Vec3 = Vec3(0, 0.30, 0)

    /// The inner radius of wheel `wheel`: 0.50 + 0.60 · wheel (its outer radius is 0.50 more).
    ///
    /// Range: `wheel` 0 … 5 for a level (any integer is computed). Cost: O(1). Deterministic.
    public static func innerRadius(wheel: Int) -> Double {
        coreRadius + wheelPitch * Double(wheel)
    }

    /// The centre radius of seam `seam` (between wheel `seam` and wheel `seam + 1`): 1.05 + 0.60 · seam.
    ///
    /// Range: `seam` 0 … 4 for a level (any integer is computed). Cost: O(1). Deterministic.
    public static func seamRadius(_ seam: Int) -> Double {
        1.05 + wheelPitch * Double(seam)
    }

    /// The angle of spoke `spoke` of `sectors`: θ = 2π · spoke ÷ sectors, clockwise from north (−z), so the spoke's
    /// point at radius r is (r sin θ, 0, −r cos θ).
    ///
    /// Range: `sectors` ≥ 1 (3 … 12 for a level); any `spoke`. Cost: O(1). Deterministic.
    public static func spokeAngle(_ spoke: Int, sectors: Int) -> Double {
        2 * Double.pi * Double(spoke) / Double(sectors)
    }

    /// The height of a wheel of `kind`: fixed 0.10, free 0.18, geared 0.14 (its blocks span y 0 … height).
    ///
    /// Range: every kind. Cost: O(1). Deterministic.
    public static func height(_ kind: WheelKind) -> Double {
        switch kind {
        case .fixed: return 0.10
        case .free: return 0.18
        case .geared: return 0.14
        }
    }

    /// The scene of `level` at `offsets` and quality `tier`.
    ///
    /// Range: `tier` 0 … 3; `offsets` one per wheel, each 0 … S − 1, fixed wheels at 0, reachable from the free wheels
    /// (validated in the order of research D8). Deterministic. Cost: O(W · S · arc steps + belts · tube sides + pins ·
    /// revolution segments + sphere segments²) per detail row tried (at most 4), plus one validation pass per mesh.
    /// - Throws: `.tier` or `.offsets` for refused inputs; `.mesh` for a part that fails to build or validate;
    ///   `.budget` when even tier 3's detail exceeds the tier's budget.
    public static func compile(_ level: GradientLocksmithLevel, offsets: LockOffsets,
                               tier: Int) throws(GradientLocksmithSceneError) -> LockSceneSnapshot {
        var cache: LockSceneCache = LockSceneCache(level: level)
        return try cache.snapshot(offsets: offsets, tier: tier)
    }

    /// The scene as `compile(_:offsets:tier:)`, planned against an explicit `budget` instead of the tier's own (the
    /// fallback and refusal tests use small synthetic budgets).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    static func compile(_ level: GradientLocksmithLevel, offsets: LockOffsets, tier: Int,
                        budget: FamilyBudget) throws(GradientLocksmithSceneError) -> LockSceneSnapshot {
        var cache: LockSceneCache = LockSceneCache(level: level)
        return try cache.snapshot(offsets: offsets, tier: tier, budget: budget)
    }

    /// The authored camera of `snapshot`: `SphereFraming.authoredCamera(centre:radius:)` of its bounding sphere
    /// (yaw 0.6, pitch 0.35, 2.2 radii, field of view π/3).
    ///
    /// Range: any snapshot. Cost: O(1). Deterministic.
    public static func camera(_ snapshot: LockSceneSnapshot) -> OrbitCamera {
        SphereFraming.authoredCamera(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius)
    }

    // MARK: Validation

    /// Checks the inputs in the order of research D8: tier, offsets count, then per wheel "range" and "fixed", and
    /// last "unreachable".
    ///
    /// Cost: O(W · depth). Deterministic. - Throws: the first refused input.
    static func validate(_ level: GradientLocksmithLevel, offsets: LockOffsets,
                         tier: Int) throws(GradientLocksmithSceneError) {
        guard tier >= 0, tier < LockSceneDetail.table.count else { throw .tier(tier) }
        guard offsets.wheels.count == level.wheels.count else { throw .offsets(wheel: -1, reason: "count") }
        for wheel in 0..<level.wheels.count {
            let offset: Int = offsets.wheels[wheel]
            if offset < 0 || offset >= level.sectors { throw .offsets(wheel: wheel, reason: "range") }
            if level.wheels[wheel].kind == .fixed && offset != 0 { throw .offsets(wheel: wheel, reason: "fixed") }
        }
        guard GradientLocksmithPuzzle(level: level).isBoard(offsets) else {
            throw .offsets(wheel: -1, reason: "unreachable")
        }
    }

    // MARK: Geometry

    /// The math angle (counter-clockwise from +x in the outline plane) of spoke `spoke`: φ = π/2 − θ, so that after
    /// laying flat the outline point (r cos φ, r sin φ) lands at (r sin θ, 0, −r cos θ).
    ///
    /// Range: as `spokeAngle`. Cost: O(1). Deterministic.
    static func outlineAngle(_ spoke: Int, sectors: Int) -> Double {
        Double.pi / 2 - spokeAngle(spoke, sectors: sectors)
    }

    /// The world point at radius `radius` on the angle `theta` (clockwise from −z), moved `along` the tangent
    /// (cos θ, 0, sin θ), at height `y`.
    ///
    /// Range: finite values. Cost: O(1). Deterministic.
    static func point(radius: Double, theta: Double, along: Double, y: Double) -> Vec3 {
        Vec3(radius * sin(theta) + along * cos(theta), y, -radius * cos(theta) + along * sin(theta))
    }

    /// The mesh of wheel `wheel` at offset `offset`: its S blocks in sector order, then the handle (free) or the
    /// teeth (geared), merged (research D2, D3). Not validated here (its part is).
    ///
    /// Range: `wheel` 0 ..< W; `offset` 0 … S − 1. Cost: O(S · arc steps). Deterministic.
    /// - Throws: `MeshError` from an outline, an extrusion, the handle sphere or the merge.
    static func wheelMesh(_ level: GradientLocksmithLevel, wheel: Int, offset: Int,
                          detail: LockSceneDetail) throws(MeshError) -> Mesh {
        let sectors: Int = level.sectors
        let kind: WheelKind = level.wheels[wheel].kind
        let inner: Double = innerRadius(wheel: wheel)
        let depth: Double = height(kind)
        let sectorAngle: Double = 2 * Double.pi / Double(sectors)
        let blockHalf: Double = blockShare * sectorAngle / 2
        let toothHalf: Double = toothShare * sectorAngle / 2
        var meshes: [Mesh] = []
        meshes.reserveCapacity(2 * sectors + 1)
        for sector in 0..<sectors {
            let phi: Double = outlineAngle((sector + offset) % sectors, sectors: sectors)
            let outline: [Vec2] = try MeshOutline.annularSector(inner: inner, outer: inner + ringWidth,
                                                                from: phi - blockHalf, to: phi + blockHalf,
                                                                steps: detail.arcSteps)
            meshes.append(try Mesh.flatPrism(outline: outline, depth: depth, centre: Vec3(0, depth / 2, 0)))
        }
        switch kind {
        case .fixed:
            break
        case .free:
            let theta: Double = spokeAngle(offset % sectors, sectors: sectors)
            let centre: Vec3 = point(radius: inner + ringWidth / 2, theta: theta, along: 0, y: handleCentre)
            meshes.append(try Mesh.sphere(centre: centre, radius: handleRadius, segments: detail.sphereSegments))
        case .geared:
            for sector in 0..<sectors {
                let phi: Double = outlineAngle((sector + offset) % sectors, sectors: sectors)
                let outline: [Vec2] = try MeshOutline.annularSector(inner: inner + toothInner,
                                                                    outer: inner + toothOuter,
                                                                    from: phi - toothHalf, to: phi + toothHalf,
                                                                    steps: 1)
                meshes.append(try Mesh.flatPrism(outline: outline, depth: toothDepth,
                                                 centre: Vec3(0, toothCentre, 0)))
            }
        }
        return try Mesh.merged(meshes)
    }

    /// The mesh of the belt of geared wheel `wheel`, the `rank`-th geared wheel in wheel order (research D4): two
    /// capped bars along θ = π/4 + rank · π/2 from the driver's mid radius to the wheel's, parallel (sign +1) or
    /// crossed at two heights (sign −1). Not validated here (its part is).
    ///
    /// Range: `wheel` a geared wheel; `rank` 0 … 3. Cost: O(tube sides). Deterministic.
    /// - Throws: `MeshError` from a tube or the merge.
    static func beltMesh(_ level: GradientLocksmithLevel, wheel: Int, rank: Int,
                         detail: LockSceneDetail) throws(MeshError) -> Mesh {
        let shape: LockWheel = level.wheels[wheel]
        let driver: Int = shape.driver ?? 0
        let theta: Double = Double.pi / 4 + Double(rank) * Double.pi / 2
        let from: Double = innerRadius(wheel: driver) + ringWidth / 2
        let to: Double = innerRadius(wheel: wheel) + ringWidth / 2
        let paths: [[Vec3]]
        if (shape.sign ?? 1) < 0 {
            paths = [
                [point(radius: from, theta: theta, along: beltOffset, y: beltLow),
                 point(radius: to, theta: theta, along: -beltOffset, y: beltLow)],
                [point(radius: from, theta: theta, along: -beltOffset, y: beltHigh),
                 point(radius: to, theta: theta, along: beltOffset, y: beltHigh)],
            ]
        } else {
            paths = [
                [point(radius: from, theta: theta, along: beltOffset, y: beltLow),
                 point(radius: to, theta: theta, along: beltOffset, y: beltLow)],
                [point(radius: from, theta: theta, along: -beltOffset, y: beltLow),
                 point(radius: to, theta: theta, along: -beltOffset, y: beltLow)],
            ]
        }
        var bars: [Mesh] = []
        bars.reserveCapacity(paths.count)
        for path in paths {
            bars.append(try Mesh.tube(path: path, radius: beltRadius, sides: detail.tubeSides, caps: true,
                                      closed: false))
        }
        return try Mesh.merged(bars)
    }

    /// The mesh of every pin: per pin in level order the revolved peg at its seam's centre radius on its spoke's
    /// angle, merged (research D5). Not validated here (its part is).
    ///
    /// Range: a checked level (1 … 60 pins). Cost: O(pins · revolution segments). Deterministic.
    /// - Throws: `MeshError` from the revolution or the merge.
    static func pinsMesh(_ level: GradientLocksmithLevel, detail: LockSceneDetail) throws(MeshError) -> Mesh {
        let peg: Mesh = try Mesh.revolution(profile: pegProfile, segments: detail.revolutionSegments)
        var pegs: [Mesh] = []
        pegs.reserveCapacity(level.pins.count)
        for pin in level.pins {
            let theta: Double = spokeAngle(pin.spoke, sectors: level.sectors)
            pegs.append(peg.translated(by: point(radius: seamRadius(pin.seam), theta: theta, along: 0, y: 0)))
        }
        return try Mesh.merged(pegs)
    }

    // MARK: Parts

    /// The wheel part of `wheel` at `offset` (hues empty; the snapshot fills them).
    ///
    /// Range: `wheel` 0 ..< W; `offset` 0 … S − 1. Cost: as `wheelMesh` plus one validation. Deterministic.
    /// - Throws: `.mesh(part: "wheel <wheel>", …)`.
    static func wheelPart(_ level: GradientLocksmithLevel, wheel: Int, offset: Int,
                          detail: LockSceneDetail) throws(GradientLocksmithSceneError) -> LockScenePart {
        let name: String = "\(LockPartKind.wheel.rawValue) \(wheel)"
        let mesh: Mesh = try SceneMeshBuild.closed(name, as: GradientLocksmithSceneError.self) {
            () throws(MeshError) -> Mesh in
            try wheelMesh(level, wheel: wheel, offset: offset, detail: detail)
        }
        return LockScenePart(kind: .wheel, index: wheel, role: .wheel, mesh: mesh)
    }

    /// The belt parts of every geared wheel in wheel order (index = the geared wheel).
    ///
    /// Range: a checked level (at most 4 geared wheels). Cost: O(belts · tube sides). Deterministic.
    /// - Throws: `.mesh(part: "belt <wheel>", …)`.
    static func beltParts(_ level: GradientLocksmithLevel,
                          detail: LockSceneDetail) throws(GradientLocksmithSceneError) -> [LockScenePart] {
        var parts: [LockScenePart] = []
        var rank: Int = 0
        for wheel in 0..<level.wheels.count where level.wheels[wheel].kind == .geared {
            let name: String = "\(LockPartKind.belt.rawValue) \(wheel)"
            let order: Int = rank
            let mesh: Mesh = try SceneMeshBuild.closed(name, as: GradientLocksmithSceneError.self) {
                () throws(MeshError) -> Mesh in
                try beltMesh(level, wheel: wheel, rank: order, detail: detail)
            }
            parts.append(LockScenePart(kind: .belt, index: wheel, role: .belt, mesh: mesh))
            rank += 1
        }
        return parts
    }

    /// The pins part (index 0).
    ///
    /// Range: a checked level. Cost: as `pinsMesh` plus one validation. Deterministic.
    /// - Throws: `.mesh(part: "pins 0", …)`.
    static func pinsPart(_ level: GradientLocksmithLevel,
                         detail: LockSceneDetail) throws(GradientLocksmithSceneError) -> LockScenePart {
        let name: String = "\(LockPartKind.pins.rawValue) 0"
        let mesh: Mesh = try SceneMeshBuild.closed(name, as: GradientLocksmithSceneError.self) {
            () throws(MeshError) -> Mesh in
            try pinsMesh(level, detail: detail)
        }
        return LockScenePart(kind: .pins, index: 0, role: .pins, mesh: mesh)
    }

    /// The hub part (index 0): a sphere of radius 0.30 at (0, 0.30, 0) with the row's sphere segments.
    ///
    /// Cost: O(sphere segments²) plus one validation. Deterministic. - Throws: `.mesh(part: "hub 0", …)`.
    static func hubPart(_ detail: LockSceneDetail) throws(GradientLocksmithSceneError) -> LockScenePart {
        let name: String = "\(LockPartKind.hub.rawValue) 0"
        let mesh: Mesh = try SceneMeshBuild.closed(name, as: GradientLocksmithSceneError.self) {
            () throws(MeshError) -> Mesh in
            try Mesh.sphere(centre: hubCentre, radius: hubRadius, segments: detail.sphereSegments)
        }
        return LockScenePart(kind: .hub, index: 0, role: .hub, mesh: mesh)
    }

    // MARK: Records

    /// The hues wheel `wheel` shows at spokes 0 … S − 1 at `offsets` (`GradientLocksmithLock.shown`, raw values).
    ///
    /// Range: `wheel` 0 ..< W; validated offsets. Cost: O(S). Deterministic.
    static func hues(_ level: GradientLocksmithLevel, offsets: LockOffsets, wheel: Int) -> [Int] {
        var result: [Int] = []
        result.reserveCapacity(level.sectors)
        for spoke in 0..<level.sectors {
            result.append(GradientLocksmithLock.shown(level, offsets: offsets, wheel: wheel, spoke: spoke).rawValue)
        }
        return result
    }

    /// One record per pin in level order, `holds` from `GradientLocksmithLock.judge(level, offsets:)`.
    ///
    /// Range: validated offsets. Cost: O(pins + W · S). Deterministic.
    static func pinRecords(_ level: GradientLocksmithLevel, offsets: LockOffsets) -> [LockPinRecord] {
        let judgement: LockJudgement = GradientLocksmithLock.judge(level, offsets: offsets)
        var records: [LockPinRecord] = []
        records.reserveCapacity(level.pins.count)
        for index in 0..<level.pins.count {
            let pin: LockPin = level.pins[index]
            let holds: Bool = index < judgement.pins.count ? judgement.pins[index].holds : false
            records.append(LockPinRecord(pin: index, seam: pin.seam, spoke: pin.spoke, delta: pin.delta,
                                         holds: holds))
        }
        return records
    }

    // MARK: Digest

    /// The scene digest of research D7. Cost: O(Σ mesh vertices) for the mesh digests. Deterministic.
    static func digest(tier: Int, detailTier: Int, parts: [LockScenePart], pins: [LockPinRecord]) -> String {
        var text: String = "gl-scene 1\n\(tier) \(detailTier)\n"
        for part in parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest)"
            if part.kind == .wheel {
                var values: [String] = []
                for hue in part.hues { values.append(String(hue)) }
                text += " hues " + values.joined(separator: ",")
            } else if part.kind == .pins {
                var values: [String] = []
                for record in pins {
                    values.append("\(record.seam):\(record.spoke):\(record.delta):\(record.holds ? 1 : 0)")
                }
                text += " pins " + values.joined(separator: ";")
            }
            text += "\n"
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }
}

/// A per-level cache of scene parts (research D9, FR-R03G0604-009): the hub, belt and pins parts once per detail
/// row; each wheel part once per (row, wheel, offset). An offsets change rebuilds only the rings of (wheel, offset)
/// pairs not seen before; spoke hues and pin records are recomputed per snapshot.
///
/// Range: one level, fixed at `init`. Cost: memory of at most 4 level part sets plus at most W · S wheel parts per
/// row. Deterministic: every snapshot equals `GradientLocksmithSceneCompiler.compile` for the same inputs, bit for
/// bit.
public struct LockSceneCache: Sendable {
    /// The offsets-independent parts of one detail row.
    struct LevelEntry: Sendable {
        /// The belt parts, geared wheels in wheel order.
        let belts: [LockScenePart]
        /// The pins part.
        let pins: LockScenePart
        /// The hub part.
        let hub: LockScenePart
    }

    /// The key of one cached wheel part.
    struct WheelKey: Hashable, Sendable {
        /// The detail row, 0 … 3.
        let row: Int
        /// The wheel index.
        let wheel: Int
        /// The wheel's offset, 0 … S − 1.
        let offset: Int
    }

    /// The cached level.
    let level: GradientLocksmithLevel
    /// The cached level's fingerprint.
    let fingerprint: String
    /// The offsets-independent parts per detail row.
    var levelParts: [Int: LevelEntry] = [:]
    /// The wheel parts (hues empty) per (row, wheel, offset).
    var wheelParts: [WheelKey: LockScenePart] = [:]

    /// How many times the offsets-independent parts of a detail row were built (once per row used). Cost: O(1).
    public private(set) var levelBuilds: Int = 0
    /// How many wheel parts were built (once per (row, wheel, offset) used). Cost: O(1).
    public private(set) var wheelBuilds: Int = 0

    /// An empty cache for `level` holding its fingerprint. Cost: O(level size) for the fingerprint. Deterministic.
    public init(level: GradientLocksmithLevel) {
        self.level = level
        self.fingerprint = level.fingerprint
    }

    /// The scene at `offsets` and quality `tier`, reusing cached parts.
    ///
    /// Range, refusals and determinism as `GradientLocksmithSceneCompiler.compile`; the result equals it. Cost: the
    /// parts of a row or (wheel, offset) not used before, the hues and judgement, the bounds pass and one batch plan
    /// per row tried. - Throws: as `GradientLocksmithSceneCompiler.compile`.
    public mutating func snapshot(offsets: LockOffsets,
                                  tier: Int) throws(GradientLocksmithSceneError) -> LockSceneSnapshot {
        try GradientLocksmithSceneCompiler.validate(level, offsets: offsets, tier: tier)
        let budget: FamilyBudget
        do throws(BatchPlanError) {
            budget = try FamilyBudget.round3(GradientLocksmithSceneCompiler.family, tier: tier)
        } catch {
            throw .tier(tier)
        }
        return try planned(offsets: offsets, tier: tier, budget: budget)
    }

    /// The scene planned against an explicit `budget` (the fallback and refusal tests).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    mutating func snapshot(offsets: LockOffsets, tier: Int,
                           budget: FamilyBudget) throws(GradientLocksmithSceneError) -> LockSceneSnapshot {
        try GradientLocksmithSceneCompiler.validate(level, offsets: offsets, tier: tier)
        return try planned(offsets: offsets, tier: tier, budget: budget)
    }

    /// The parts of validated inputs, planned row by row from `tier` until one fits `budget`.
    ///
    /// Cost: as `snapshot`. Deterministic. - Throws: `.mesh` from a builder or a plan error other than over-budget;
    /// `.budget` when row 3 does not fit.
    mutating func planned(offsets: LockOffsets, tier: Int,
                          budget: FamilyBudget) throws(GradientLocksmithSceneError) -> LockSceneSnapshot {
        var hueLists: [[Int]] = []
        hueLists.reserveCapacity(level.wheels.count)
        for wheel in 0..<level.wheels.count {
            hueLists.append(GradientLocksmithSceneCompiler.hues(level, offsets: offsets, wheel: wheel))
        }
        let records: [LockPinRecord] = GradientLocksmithSceneCompiler.pinRecords(level, offsets: offsets)
        var row: Int = tier
        while true {
            let detail: LockSceneDetail = LockSceneDetail.table[row]
            let fixed: LevelEntry = try levelEntry(detail)
            var parts: [LockScenePart] = []
            parts.reserveCapacity(level.wheels.count + fixed.belts.count + 2)
            for wheel in 0..<level.wheels.count {
                let part: LockScenePart = try wheelEntry(wheel: wheel, offset: offsets.wheels[wheel], detail: detail)
                parts.append(part.with(hues: hueLists[wheel]))
            }
            parts += fixed.belts
            parts.append(fixed.pins)
            parts.append(fixed.hub)
            var items: [DrawItem] = []
            items.reserveCapacity(parts.count)
            for part in parts { items.append(DrawItem(mesh: part.mesh, models: [Mat4.identity], translucent: false)) }
            do throws(BatchPlanError) {
                let plan: BatchPlan = try BatchPlanner.plan(items, view: Mat4.identity, budget: budget)
                var meshes: [Mesh] = []
                meshes.reserveCapacity(parts.count)
                for part in parts { meshes.append(part.mesh) }
                let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
                return LockSceneSnapshot(levelFingerprint: fingerprint, offsets: offsets, tier: tier,
                                         detailTier: row, parts: parts, pins: records,
                                         vertexCount: plan.vertexCount, drawCalls: plan.drawCalls,
                                         boundsCentre: sphere.centre, boundsRadius: sphere.radius)
            } catch {
                guard case .overBudget = error else {
                    throw GradientLocksmithSceneError.mesh(part: "scene", reason: error.summary)
                }
                guard row + 1 < LockSceneDetail.table.count else {
                    var vertices: Int = 0
                    for part in parts { vertices += part.mesh.positions.count }
                    throw GradientLocksmithSceneError.budget(tier: tier, vertices: vertices)
                }
                row += 1
            }
        }
    }

    /// The cached or newly built wheel part (hues empty) of `wheel` at `offset` on `detail`'s row.
    ///
    /// Cost: a build only the first time the (row, wheel, offset) is used. Deterministic.
    /// - Throws: `.mesh` from the wheel builder.
    mutating func wheelEntry(wheel: Int, offset: Int,
                             detail: LockSceneDetail) throws(GradientLocksmithSceneError) -> LockScenePart {
        let key: WheelKey = WheelKey(row: detail.tier, wheel: wheel, offset: offset)
        if let part = wheelParts[key] { return part }
        let part: LockScenePart = try GradientLocksmithSceneCompiler.wheelPart(level, wheel: wheel, offset: offset,
                                                                              detail: detail)
        wheelParts[key] = part
        wheelBuilds += 1
        return part
    }

    /// The cached or newly built offsets-independent parts of `detail`'s row: belts, pins and hub.
    ///
    /// Cost: a build only the first time a row is used. Deterministic. - Throws: `.mesh` from the part builders.
    mutating func levelEntry(_ detail: LockSceneDetail) throws(GradientLocksmithSceneError) -> LevelEntry {
        if let entry = levelParts[detail.tier] { return entry }
        let belts: [LockScenePart] = try GradientLocksmithSceneCompiler.beltParts(level, detail: detail)
        let pins: LockScenePart = try GradientLocksmithSceneCompiler.pinsPart(level, detail: detail)
        let hub: LockScenePart = try GradientLocksmithSceneCompiler.hubPart(detail)
        let entry: LevelEntry = LevelEntry(belts: belts, pins: pins, hub: hub)
        levelParts[detail.tier] = entry
        levelBuilds += 1
        return entry
    }
}
