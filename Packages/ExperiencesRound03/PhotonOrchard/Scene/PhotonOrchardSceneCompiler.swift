// PhotonOrchardSceneCompiler — feature R03-G17-04 T-R03G1704-012, 014, 016, 018 (agent B) (FR-R03G1704-001 … 012;
// spec clarifications 1 … 5; research D1 … D7, D13; contract
// specs/r03-g17-04-procedural-geometry-scene-compiler/contracts/scene.md §3). The pure scene compiler of Photon
// Orchard, its fixed lattice layout, the drawn chain of every beam and its per-level cache.
//
// Validation order (research D5): tier (0 … 3, `.tier`); then the board test of `PhotonOrchardPuzzle.isBoard` split by
// reason, refused as `.setting(reason:)` with the first failing check: "directions count" (not one direction per
// prism), "direction <k>" per prism in index order (outside 0 … 5), "pinned <k>" per pinned prism in the level's order
// (moved from its level direction). The first bad value throws before the field is read or any mesh is built, so the
// picture never shows a state the play could not hold.
//
// Layout (research D1): a cell (x, y, z) of a level of size (s_x, s_y, s_z) is centred at (x − (s_x − 1) ÷ 2, 0.70 + z,
// (s_y − 1) ÷ 2 − y): pitch 1, lattice x → world x, lattice y → world −z, lattice z up. The ground slab spans x
// ±(s_x ÷ 2 + 0.30), z ±(s_y ÷ 2 + 0.30) and y 0 … 0.10.
//
// Parts (research D2), each one closed world-space mesh drawn with the identity model matrix:
// - ground 0: `Mesh.flatPrism` of the counter-clockwise rectangle, depth 0.10, centred at (0, 0.05, 0);
// - foliage 0 (only when the level has leaves): per leaf in stored order the tuft `flatPrism(outline: polar(radii:
//   [0.40, 0.18] × 5, samples: 1, from: π/2), depth: 0.30)` on the cell centre; merged;
// - emitters 0: per emitter the lantern `Mesh.bevelledBox` (edge 0.44, bevel 0.08) moved to the cell centre, its badge
//   `flatPrism(outline: MeshOutline.hueGlyph(HueStep(wrapping: hue).glyph, circumradius: 0.16), depth: 0.04)` 0.27
//   above the cell centre and `marks` spheres of radius 0.03 at x = cell x + (m − (marks − 1) ÷ 2) · 0.09, y = badge
//   centre + 0.02 + 0.01 + 0.03; merged;
// - prism k: the glass body `flatPrism(outline: polar(radii: [0.30] × 3, samples: 1, from: π/2), depth: 0.50)` on the
//   cell centre and `Mesh.dialMark` (a sphere of radius 0.07 when the prism turns, a cube of edge 0.13 and bevel 0.03
//   when pinned) at cell centre + 0.40 · axisVector(direction at the setting); one `Mesh.merged`;
// - fruits 0: per fruit the crystal `Mesh.sphere(radius: 0.24, segments: 3)` on the cell centre and its target badge
//   as the emitter's, 0.30 above the cell centre; merged;
// - beam e (one per emitter): `Mesh.tube(radius: 0.05, caps: true)` through the drawn chain's points (below);
// - flares 0 (only when a fruit is reached): per reached fruit in fruit order `Mesh.sectorRing(around: cell centre −
//   (0, 0.07, 0), inner: 0.30, outer: 0.36, 6 sectors, share: 0.6, firstSpoke: 0)`, every sector 0.14 tall for a
//   ripe fruit, 0.14 for even and 0.05 for odd sectors for a bruised one; merged.
// Every part is built through `SceneMeshBuild.closed` (`.mesh(part: "<kind> <index>", reason:)`); nothing partial is
// returned on a throw.
//
// Drawn chain (research D4): cut from the field's own `PhotonOrchardField.trace` path, never walked a second time.
// A leg runs from its start cell (the emitter, then each bent prism) along one axis (the emitter's, then the prism's
// at the setting) to the next object cell, or to the last path cell when the beam leaves; its key is the unordered
// pair of its end cells, or ("out", start, axis). At a prism the next leg is read from the path's continuation (a
// beam that ends `loop` at the prism repeats a drawn leg by construction); the chain bends when the next key is new
// and stops ("repeat") when it is drawn. A path that disagrees with the level throws `.mesh(part: "beam <e>", …)`.
// Tube points (m = 2 + p (K + 1) for p bends, K = elbow samples): S = emitter centre + 0.30 u; per bend at prism P
// (incoming a, outgoing b) P − 0.30 a, the K − 1 points `position(segment: 0, t: q ÷ K)` of the `CubicBezierChain`
// P − 0.30 a, P − 0.10 a, P + 0.10 b, P + 0.30 b, then P + 0.30 b; the end B − 0.30 c at the face of the end object
// (a fruit, leaf, emitter or the prism where the chain repeats), or last cell + 0.50 c when the beam leaves.
//
// Budget (research D6): `SceneRowPlan.firstFitting` from the requested tier over the 4 detail rows against
// `FamilyBudget.round3(.chromaticLogic, tier:)`; past row 3 `.budget(tier:vertices:)`; another plan error
// `.mesh(part: "scene", …)`; `unknownBudget` maps to `.tier`. Bounds: `MeshBounds.sphere(enclosing:)` of every part.
// Records and digests (research D3): read from `PhotonOrchardField.readout` (which traces every beam) and `judge`.
//
// Cache (research D7, FR-R03G1704-010): the ground, foliage, emitters and fruits meshes once per detail row
// (`levelBuilds`); every prism part in one shared `MeshCache(maxEntries: 192)` keyed `row · 48 + k · 6 + direction`
// (`prismBuilds` its misses); the beams, the flares and every record per snapshot. A turn of prism k may therefore
// rebuild only the turned prism's part (for a (row, k, direction) key not seen before), the beams and the flares.
// `compile` runs a fresh cache, so a cache snapshot equals `compile` bit for bit.
import PhotonOrchardCore
import VisualCoreMath
import VisualCoreScenes

/// The pure scene compiler of Photon Orchard (see the file header for the rules).
///
/// Deterministic: no time, randomness, GPU state or UIKit; equal inputs give bit-equal snapshots on every platform.
public enum PhotonOrchardSceneCompiler {
    /// The distance between neighbouring cell centres, world units: 1.0.
    public static let cellPitch: Double = 1.0
    /// The world height of a layer-0 cell centre, world units: 0.70 (layer z sits at 0.70 + z).
    public static let layerLift: Double = 0.70
    /// The margin of the ground slab beyond the lattice on each side, world units: 0.30.
    public static let groundMargin: Double = 0.30
    /// The thickness of the ground slab, world units: 0.10 (it spans y 0 … 0.10).
    public static let groundThickness: Double = 0.10

    /// The render family whose budgets the scene is planned against.
    static let family: RenderFamily = .chromaticLogic
    /// The outer radius of a leaf tuft's lobes.
    static let leafOuter: Double = 0.40
    /// The inner radius of a leaf tuft between its lobes.
    static let leafInner: Double = 0.18
    /// The number of lobes of a leaf tuft (its outline has twice as many points).
    static let leafLobes: Int = 5
    /// The thickness of a leaf tuft.
    static let leafDepth: Double = 0.30
    /// The edge of an emitter's lantern cube.
    static let lanternSize: Double = 0.44
    /// The bevel of an emitter's lantern cube.
    static let lanternBevel: Double = 0.08
    /// The circumradius of a hue badge's glyph outline.
    static let badgeRadius: Double = 0.16
    /// The thickness of a hue badge.
    static let badgeThickness: Double = 0.04
    /// The height of an emitter badge's centre above the cell centre.
    static let emitterBadgeLift: Double = 0.27
    /// The height of a fruit badge's centre above the cell centre.
    static let fruitBadgeLift: Double = 0.30
    /// The radius of a glyph mark sphere.
    static let markRadius: Double = 0.03
    /// The spacing of glyph marks along x.
    static let markPitch: Double = 0.09
    /// The gap between a badge's top and its marks.
    static let markGap: Double = 0.01
    /// The circumradius of a prism's triangular glass body.
    static let prismRadius: Double = 0.30
    /// The height of a prism's glass body.
    static let prismHeight: Double = 0.50
    /// The distance of a prism's pointer centre from the cell centre along the prism's direction.
    static let pointerReach: Double = 0.40
    /// The radius of a turnable prism's pointer sphere.
    static let pointerRadius: Double = 0.07
    /// The edge of a pinned prism's pointer cube.
    static let pointerCube: Double = 0.13
    /// The bevel of a pinned prism's pointer cube.
    static let pointerBevel: Double = 0.03
    /// The radius of a fruit's crystal.
    static let crystalRadius: Double = 0.24
    /// The sphere segments of every fruit crystal (kept on every detail row).
    static let crystalSegments: Int = 3
    /// The radius of every beam tube.
    static let tubeRadius: Double = 0.05
    /// The distance of a tube's end from the centre of an object cell (the object's face).
    static let face: Double = 0.30
    /// The distance of a bend's inner Bézier control points from the prism centre.
    static let elbowInset: Double = 0.10
    /// The distance of a leaving beam's end beyond its last cell centre (the lattice boundary).
    static let outFace: Double = 0.50
    /// The depth of a crown's base below its fruit's cell centre.
    static let crownDrop: Double = 0.07
    /// The inner radius of a crown.
    static let crownInner: Double = 0.30
    /// The outer radius of a crown.
    static let crownOuter: Double = 0.36
    /// The height of a full crown sector.
    static let crownTall: Double = 0.14
    /// The height of a broken crown's low sectors.
    static let crownLow: Double = 0.05
    /// The share of a 60° sector one crown sector spans.
    static let crownShare: Double = 0.6
    /// The number of sectors of every crown.
    static let crownSectors: Int = 6
    /// The prism keys of one detail row: at most 8 prisms × 6 directions.
    static let prismKeysPerRow: Int = 48

    /// The world centre of lattice cell `cell` of `level` (research D1): (x − (s_x − 1) ÷ 2, 0.70 + z, (s_y − 1) ÷ 2
    /// − y) for the level's size (s_x, s_y, s_z).
    ///
    /// Range: any cell (a cell outside the lattice is placed by the same formula). Cost: O(1). Deterministic.
    public static func cellCentre(_ level: PhotonOrchardLevel, _ cell: GridPoint) -> Vec3 {
        let size: GridPoint = level.latticeSize
        return Vec3(Double(cell.x) - Double(size.x - 1) / 2, layerLift + Double(cell.z),
                    Double(size.y - 1) / 2 - Double(cell.y))
    }

    /// The world unit vector of lattice axis `axis` (research D1): +x (1, 0, 0), +y (0, 0, −1), +z (0, 1, 0), −x
    /// (−1, 0, 0), −y (0, 0, 1), −z (0, −1, 0).
    ///
    /// Range: the six axes. Cost: O(1). Deterministic.
    public static func axisVector(_ axis: LatticeAxis) -> Vec3 {
        switch axis {
        case .plusX: return Vec3(1, 0, 0)
        case .plusY: return Vec3(0, 0, -1)
        case .plusZ: return Vec3(0, 1, 0)
        case .minusX: return Vec3(-1, 0, 0)
        case .minusY: return Vec3(0, 0, 1)
        case .minusZ: return Vec3(0, -1, 0)
        }
    }

    /// The scene of `level` at `setting` and quality `tier`.
    ///
    /// Range: `tier` 0 … 3; `setting` a board of the level (validated in the order of research D5). Deterministic.
    /// Cost: one readout (every beam traced once), the drawn chains, O(emitters · bevel segments² + prisms · (sphere or
    /// bevel segments²) + fruits · sphere segments² + beams · tube points · tube sides + reached fruits · crown steps)
    /// per detail row tried (at most 4), plus one validation pass per mesh.
    /// - Throws: `.tier` or `.setting` for refused inputs; `.mesh` for a part that fails to build or validate or a beam
    ///   path that disagrees with the level; `.budget` when even tier 3's detail exceeds the tier's budget.
    public static func compile(_ level: PhotonOrchardLevel, setting: PhotonSetting,
                               tier: Int) throws(PhotonOrchardSceneError) -> PhotonSceneSnapshot {
        let cache: PhotonSceneCache = PhotonSceneCache(level: level)
        return try cache.snapshot(setting: setting, tier: tier)
    }

    /// The scene as `compile(_:setting:tier:)`, planned against an explicit `budget` instead of the tier's own (the
    /// step-down and refusal tests use small synthetic budgets).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    static func compile(_ level: PhotonOrchardLevel, setting: PhotonSetting, tier: Int,
                        budget: FamilyBudget) throws(PhotonOrchardSceneError) -> PhotonSceneSnapshot {
        let cache: PhotonSceneCache = PhotonSceneCache(level: level)
        return try cache.snapshot(setting: setting, tier: tier, budget: budget)
    }

    /// The authored camera of `snapshot`: `SphereFraming.authoredCamera(centre:radius:)` of its bounding sphere.
    ///
    /// Range: any snapshot. Cost: O(1). Deterministic.
    public static func camera(_ snapshot: PhotonSceneSnapshot) -> OrbitCamera {
        SphereFraming.authoredCamera(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius)
    }

    // MARK: Validation

    /// Checks the inputs in the order of research D5: the tier, then the board test with its first failing reason.
    ///
    /// Cost: O(prisms + pinned). Deterministic. - Throws: the first refused input.
    static func validate(_ level: PhotonOrchardLevel, setting: PhotonSetting,
                         tier: Int) throws(PhotonOrchardSceneError) {
        guard tier >= 0, tier < PhotonSceneDetail.table.count else { throw .tier(tier) }
        if let reason = boardReason(level, setting: setting) { throw .setting(reason: reason) }
    }

    /// The first reason `setting` is not a board of `level` (research D5), or nil when it is one: "directions count",
    /// then per prism in index order "direction <k>", then per pinned prism in the level's order "pinned <k>". The
    /// three checks are exactly `PhotonOrchardPuzzle.isBoard` split by reason.
    ///
    /// Cost: O(prisms + pinned). Deterministic.
    static func boardReason(_ level: PhotonOrchardLevel, setting: PhotonSetting) -> String? {
        let directions: [Int] = setting.directions
        guard directions.count == level.prismCells.count else { return "directions count" }
        for (prism, direction) in directions.enumerated()
        where direction < 0 || direction >= PhotonOrchardField.domainSize {
            return "direction \(prism)"
        }
        for prism in level.pinned where prism < 0 || prism >= directions.count
            || directions[prism] != level.prismDirections[prism] {
            return "pinned \(prism)"
        }
        return nil
    }

    // MARK: Lattice helpers

    /// The point of a stored cell [x, y, z]; (−1, −1, −1), outside every lattice, for a list of another length.
    /// Cost: O(1). Deterministic.
    static func gridPoint(_ cell: [Int]) -> GridPoint {
        guard cell.count == 3 else { return GridPoint(x: -1, y: -1, z: -1) }
        return GridPoint(x: cell[0], y: cell[1], z: cell[2])
    }

    /// The lattice axis of a stored direction, taken modulo 6 (0 … 5 for a checked level). Cost: O(1).
    /// Deterministic.
    static func axis(_ raw: Int) -> LatticeAxis {
        LatticeAxis(rawValue: ((raw % 6) + 6) % 6) ?? .plusX
    }

    // MARK: Drawn chain

    /// The drawn chain of beam `beam` at `setting` (research D4), cut from `PhotonOrchardField.trace`'s path.
    ///
    /// Range: a validated board of a checked level. Cost: O(path cells · objects). Deterministic.
    /// - Throws: `.mesh(part: "beam <beam>", …)` for an emitter outside the level or a path that disagrees with the
    ///   level (cannot fire: the path is the field's own walk, research D13).
    static func drawnChain(_ level: PhotonOrchardLevel, _ setting: PhotonSetting,
                           beam: Int) throws(PhotonOrchardSceneError) -> PhotonDrawnChain {
        guard beam >= 0, beam < level.emitterCells.count else {
            throw .mesh(part: "beam \(beam)", reason: "no emitter \(beam)")
        }
        let trace: BeamReadout = PhotonOrchardField.trace(level, setting, emitter: beam)
        return try chain(level, setting, trace: trace, beam: beam)
    }

    /// The drawn chain of `trace`, the trace of emitter `beam` at `setting` (research D4; see `drawnChain`).
    ///
    /// Range: a validated board of a checked level and a trace of it. Cost: O(path cells · objects). Deterministic.
    /// - Throws: `.mesh(part: "beam <beam>", …)` when the path disagrees with the level.
    static func chain(_ level: PhotonOrchardLevel, _ setting: PhotonSetting, trace: BeamReadout,
                      beam: Int) throws(PhotonOrchardSceneError) -> PhotonDrawnChain {
        let part: String = "beam \(beam)"
        guard beam >= 0, beam < level.emitterCells.count else { throw .mesh(part: part, reason: "no emitter \(beam)") }
        var from: GridPoint = gridPoint(level.emitterCells[beam])
        var heading: LatticeAxis = axis(level.emitterDirections[beam])
        var leg: PhotonLegWalk = try walkLeg(level, trace: trace, from: from, axis: heading, index: 0, part: part)
        var drawn: Set<PhotonLegKey> = [leg.key(from: from, axis: heading)]
        var legs: [PhotonChainLeg] = []
        var bends: [Int] = []
        while true {
            guard let object = leg.object else {
                legs.append(PhotonChainLeg(from: from, axis: heading, to: nil))
                return PhotonDrawnChain(legs: legs, bends: bends, stop: .out(leg.last, heading))
            }
            guard case let .prism(prism) = object else {
                try checkEnd(object, trace: trace, next: leg.next, part: part)
                legs.append(PhotonChainLeg(from: from, axis: heading, to: nil))
                return PhotonDrawnChain(legs: legs, bends: bends, stop: .object(leg.last))
            }
            if leg.next == trace.path.count, trace.end == .loop {
                legs.append(PhotonChainLeg(from: from, axis: heading, to: nil))
                return PhotonDrawnChain(legs: legs, bends: bends, stop: .repeat(prism: prism))
            }
            guard prism < setting.directions.count else { throw .mesh(part: part, reason: "no direction of \(prism)") }
            let turned: LatticeAxis = axis(setting.directions[prism])
            let next: PhotonLegWalk = try walkLeg(level, trace: trace, from: leg.last, axis: turned, index: leg.next,
                                                  part: part)
            let key: PhotonLegKey = next.key(from: leg.last, axis: turned)
            if drawn.contains(key) {
                legs.append(PhotonChainLeg(from: from, axis: heading, to: nil))
                return PhotonDrawnChain(legs: legs, bends: bends, stop: .repeat(prism: prism))
            }
            drawn.insert(key)
            legs.append(PhotonChainLeg(from: from, axis: heading, to: leg.last))
            bends.append(prism)
            from = leg.last
            heading = turned
            leg = next
        }
    }

    /// One leg of a trace: from `from` along `axis`, the path cells from `index` on are consumed one step at a time
    /// until an object cell or the end of the path.
    ///
    /// Cost: O(cells consumed · objects). Deterministic.
    /// - Throws: `.mesh(part:, …)` when a path cell is not one step along the leg, or the path ends at an empty cell
    ///   of a beam that does not leave the lattice.
    static func walkLeg(_ level: PhotonOrchardLevel, trace: BeamReadout, from: GridPoint, axis: LatticeAxis, index: Int,
                        part: String) throws(PhotonOrchardSceneError) -> PhotonLegWalk {
        var cell: GridPoint = from
        var position: Int = index
        while position < trace.path.count {
            guard let step = cell.stepped(along: axis), step == trace.path[position] else {
                throw .mesh(part: part, reason: "path cell \(position) is not one step along its leg")
            }
            cell = step
            position += 1
            if let object = level.object(at: cell) {
                return PhotonLegWalk(last: cell, object: object, next: position)
            }
        }
        guard trace.end == .out else {
            throw .mesh(part: part, reason: "path ends at an empty cell but the beam ends \(trace.end.text)")
        }
        return PhotonLegWalk(last: cell, object: nil, next: position)
    }

    /// Checks that a leg ending at the non-prism object `object` ends the path with the matching end.
    ///
    /// Cost: O(1). Deterministic. - Throws: `.mesh(part:, …)` when the path or the end disagrees.
    static func checkEnd(_ object: PhotonObject, trace: BeamReadout, next: Int,
                         part: String) throws(PhotonOrchardSceneError) {
        guard next == trace.path.count else {
            throw .mesh(part: part, reason: "path continues past an object at cell \(next - 1)")
        }
        let agrees: Bool
        switch object {
        case let .fruit(index): agrees = trace.end == .fruit(index)
        case .leaf: agrees = trace.end == .leaf
        case .emitter: agrees = trace.end == .emitter
        case .prism: agrees = false
        }
        guard agrees else {
            throw .mesh(part: part, reason: "path ends at an object but the beam ends \(trace.end.text)")
        }
    }

    /// The tube points of `chain` (research D4): S = emitter centre + 0.30 u; per bend P − 0.30 a, the K − 1 Bézier
    /// elbow points and P + 0.30 b; the end at the face of the end object, or last cell + 0.50 c when the beam leaves.
    /// The prisms' directions at `setting` are already the chain's leg axes.
    ///
    /// Range: a chain of `drawnChain` for a board of `level`; 2 + bends · (K + 1) points, pairwise at least 0.053446
    /// apart (model). Cost: O(bends · K). Deterministic. An empty chain gives no point.
    static func tubePoints(_ level: PhotonOrchardLevel, _ setting: PhotonSetting, chain: PhotonDrawnChain,
                           detail: PhotonSceneDetail) -> [Vec3] {
        guard let first = chain.legs.first, let last = chain.legs.last else { return [] }
        let start: Vec3 = cellCentre(level, first.from) + axisVector(first.axis) * face
        var bends: [PhotonBend] = []
        bends.reserveCapacity(chain.bends.count)
        for index in 0..<chain.bends.count where index + 1 < chain.legs.count {
            let outgoing: PhotonChainLeg = chain.legs[index + 1]
            bends.append(PhotonBend(centre: cellCentre(level, outgoing.from), incoming: chain.legs[index].axis,
                                    outgoing: outgoing.axis))
        }
        let end: Vec3
        switch chain.stop {
        case let .object(cell):
            end = cellCentre(level, cell) - axisVector(last.axis) * face
        case let .out(cell, axis):
            end = cellCentre(level, cell) + axisVector(axis) * outFace
        case let .repeat(prism):
            let cell: GridPoint = prism >= 0 && prism < level.prismCells.count
                ? gridPoint(level.prismCells[prism]) : last.from
            end = cellCentre(level, cell) - axisVector(last.axis) * face
        }
        return chainPoints(start: start, bends: bends, end: end, elbowSamples: detail.elbowSamples)
    }

    /// The points of a tube from `start` through `bends` to `end`: per bend P − 0.30 a, the K − 1 points
    /// `position(segment: 0, t: q ÷ K)` of the `CubicBezierChain` P − 0.30 a, P − 0.10 a, P + 0.10 b, P + 0.30 b, then
    /// P + 0.30 b (K = `elbowSamples`).
    ///
    /// Range: finite points (the elbow is skipped for a non-finite bend, which a lattice never gives); K ≥ 1.
    /// Cost: O(bends · K). Deterministic.
    static func chainPoints(start: Vec3, bends: [PhotonBend], end: Vec3, elbowSamples: Int) -> [Vec3] {
        var points: [Vec3] = [start]
        points.reserveCapacity(2 + bends.count * (max(elbowSamples, 1) + 1))
        for bend in bends {
            let a: Vec3 = axisVector(bend.incoming)
            let b: Vec3 = axisVector(bend.outgoing)
            let b0: Vec3 = bend.centre - a * face
            let b3: Vec3 = bend.centre + b * face
            points.append(b0)
            let controls: [Vec3] = [b0, bend.centre - a * elbowInset, bend.centre + b * elbowInset, b3]
            if let elbow = try? CubicBezierChain(points: controls, closed: false) {
                for q in 1..<max(elbowSamples, 1) {
                    points.append(elbow.position(segment: 0, t: Double(q) / Double(elbowSamples)))
                }
            }
            points.append(b3)
        }
        points.append(end)
        return points
    }

    // MARK: Geometry

    /// The ground slab of a lattice of `size`: the counter-clockwise rectangle (±(s_x ÷ 2 + 0.30), ±(s_y ÷ 2 + 0.30))
    /// from (−, −), laid flat at depth 0.10 centred at (0, 0.05, 0). Not validated here (its part is).
    ///
    /// Range: positive sides. Cost: O(1). Deterministic. - Throws: `MeshError` from the prism.
    static func groundMesh(size: GridPoint) throws(MeshError) -> Mesh {
        let halfX: Double = Double(size.x) / 2 + groundMargin
        let halfZ: Double = Double(size.y) / 2 + groundMargin
        let outline: [Vec2] = [Vec2(-halfX, -halfZ), Vec2(halfX, -halfZ), Vec2(halfX, halfZ), Vec2(-halfX, halfZ)]
        return try Mesh.flatPrism(outline: outline, depth: groundThickness, centre: Vec3(0, groundThickness / 2, 0))
    }

    /// One leaf tuft on `centre`: the 10-point star `polar(radii: [0.40, 0.18] × 5, samples: 1, from: π/2)`, depth
    /// 0.30. Not validated here.
    ///
    /// Range: a finite centre. Cost: O(10). Deterministic. - Throws: `MeshError`.
    static func leafMesh(centre: Vec3) throws(MeshError) -> Mesh {
        var radii: [Double] = []
        radii.reserveCapacity(2 * leafLobes)
        for _ in 0..<leafLobes {
            radii.append(leafOuter)
            radii.append(leafInner)
        }
        let outline: [Vec2] = try MeshOutline.polar(radii: radii, samples: 1, from: Double.pi / 2)
        return try Mesh.flatPrism(outline: outline, depth: leafDepth, centre: centre)
    }

    /// The foliage: one leaf tuft per centre in order, merged. Not validated here (its part is).
    ///
    /// Range: at least one finite centre. Cost: O(leaves). Deterministic. - Throws: `MeshError` (`.invalidInput` from
    /// the merge for no leaf).
    static func foliageMesh(_ centres: [Vec3]) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = []
        meshes.reserveCapacity(centres.count)
        for centre in centres { meshes.append(try leafMesh(centre: centre)) }
        return try Mesh.merged(meshes)
    }

    /// An emitter's lantern on `centre`: `Mesh.bevelledBox` (edge 0.44, bevel 0.08, the row's bevel segments) moved to
    /// the centre. Not validated here.
    ///
    /// Range: a finite centre. Cost: O(bevel segments²). Deterministic. - Throws: `MeshError`.
    static func lanternMesh(centre: Vec3, detail: PhotonSceneDetail) throws(MeshError) -> Mesh {
        let box: Mesh = try Mesh.bevelledBox(size: Vec3(lanternSize, lanternSize, lanternSize), radius: lanternBevel,
                                             segments: detail.bevelSegments)
        return box.translated(by: centre)
    }

    /// The hue badge of `hue` above the cell centre `centre` by `lift`: the flat prism of
    /// `MeshOutline.hueGlyph(HueStep(wrapping: hue).glyph, circumradius: 0.16)` (depth 0.04), then its `marks` spheres
    /// of radius 0.03 at x = centre x + (m − (marks − 1) ÷ 2) · 0.09 on top. Not merged, not validated here.
    ///
    /// Range: a finite centre and any hue (wrapped). Cost: O(marks · sphere segments²). Deterministic.
    /// - Throws: `MeshError` (the glyph's refusal cannot fire: 0.16 > 0).
    static func badgeMeshes(centre: Vec3, lift: Double, hue: Int,
                            detail: PhotonSceneDetail) throws(MeshError) -> [Mesh] {
        let glyph: HueGlyph = HueStep(wrapping: hue).glyph
        let outline: [Vec2] = try MeshOutline.hueGlyph(glyph, circumradius: badgeRadius)
        var meshes: [Mesh] = [try Mesh.flatPrism(outline: outline, depth: badgeThickness,
                                                 centre: Vec3(centre.x, centre.y + lift, centre.z))]
        let markY: Double = centre.y + lift + badgeThickness / 2 + markGap + markRadius
        for m in 0..<glyph.marks {
            let x: Double = centre.x + (Double(m) - Double(glyph.marks - 1) / 2) * markPitch
            meshes.append(try Mesh.sphere(centre: Vec3(x, markY, centre.z), radius: markRadius,
                                          segments: detail.sphereSegments))
        }
        return meshes
    }

    /// The emitters: per emitter in order its lantern and its badge 0.27 above the cell centre, merged. Not
    /// validated here (its part is).
    ///
    /// Range: at least one emitter. Cost: O(emitters · (bevel segments² + marks · sphere segments²)). Deterministic.
    /// - Throws: `MeshError` (`.invalidInput` from the merge for no emitter).
    static func emittersMesh(_ emitters: [PhotonPlacedHue], detail: PhotonSceneDetail) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = []
        for emitter in emitters {
            meshes.append(try lanternMesh(centre: emitter.centre, detail: detail))
            meshes += try badgeMeshes(centre: emitter.centre, lift: emitterBadgeLift, hue: emitter.hue, detail: detail)
        }
        return try Mesh.merged(meshes)
    }

    /// A prism's glass body on `centre`: `flatPrism(outline: polar(radii: [0.30] × 3, samples: 1, from: π/2), depth:
    /// 0.50)`. Not validated here.
    ///
    /// Range: a finite centre. Cost: O(1). Deterministic. - Throws: `MeshError`.
    static func prismBodyMesh(centre: Vec3) throws(MeshError) -> Mesh {
        let outline: [Vec2] = try MeshOutline.polar(radii: Array(repeating: prismRadius, count: 3), samples: 1,
                                                    from: Double.pi / 2)
        return try Mesh.flatPrism(outline: outline, depth: prismHeight, centre: centre)
    }

    /// A prism's pointer at `centre`: `Mesh.dialMark` (a sphere of radius 0.07 when `adjustable`, else a cube of edge
    /// 0.13 and bevel 0.03). Not validated here.
    ///
    /// Range: a finite centre. Cost: O(sphere or bevel segments²). Deterministic. - Throws: `MeshError`.
    static func pointerMesh(at centre: Vec3, adjustable: Bool, detail: PhotonSceneDetail) throws(MeshError) -> Mesh {
        try Mesh.dialMark(at: centre, adjustable: adjustable, radius: pointerRadius, cubeSize: pointerCube,
                          cubeBevel: pointerBevel, sphereSegments: detail.sphereSegments,
                          bevelSegments: detail.bevelSegments)
    }

    /// The part of a prism on `centre` facing `axis`: its body and its pointer at centre + 0.40 · axisVector(axis),
    /// one `Mesh.merged`. Not validated here (its part is).
    ///
    /// Range: a finite centre. Cost: O(sphere or bevel segments²). Deterministic. - Throws: `MeshError`.
    static func prismMesh(centre: Vec3, axis: LatticeAxis, pinned: Bool,
                          detail: PhotonSceneDetail) throws(MeshError) -> Mesh {
        let body: Mesh = try prismBodyMesh(centre: centre)
        let pointer: Mesh = try pointerMesh(at: centre + axisVector(axis) * pointerReach, adjustable: !pinned,
                                            detail: detail)
        return try Mesh.merged([body, pointer])
    }

    /// A fruit's crystal on `centre`: `Mesh.sphere(radius: 0.24, segments: 3)` (on every detail row). Not validated.
    ///
    /// Range: a finite centre. Cost: O(1). Deterministic. - Throws: `MeshError`.
    static func crystalMesh(centre: Vec3) throws(MeshError) -> Mesh {
        try Mesh.sphere(centre: centre, radius: crystalRadius, segments: crystalSegments)
    }

    /// The fruits: per fruit in order its crystal and its target badge 0.30 above the cell centre, merged. Not
    /// validated here (its part is).
    ///
    /// Range: at least one fruit. Cost: O(fruits · marks · sphere segments²). Deterministic.
    /// - Throws: `MeshError` (`.invalidInput` from the merge for no fruit).
    static func fruitsMesh(_ fruits: [PhotonPlacedHue], detail: PhotonSceneDetail) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = []
        for fruit in fruits {
            meshes.append(try crystalMesh(centre: fruit.centre))
            meshes += try badgeMeshes(centre: fruit.centre, lift: fruitBadgeLift, hue: fruit.hue, detail: detail)
        }
        return try Mesh.merged(meshes)
    }

    /// A beam's tube through `points`: `Mesh.tube(radius: 0.05, sides: the row's tube sides, caps: true, closed:
    /// false)`. Not validated here (its part is).
    ///
    /// Range: at least 2 distinct finite points. Cost: O(points · tube sides). Deterministic. - Throws: `MeshError`.
    static func beamMesh(_ points: [Vec3], detail: PhotonSceneDetail) throws(MeshError) -> Mesh {
        try Mesh.tube(path: points, radius: tubeRadius, sides: detail.tubeSides, caps: true, closed: false)
    }

    /// A crown around the fruit cell centre `centre`: `Mesh.sectorRing` of 6 sectors at centre − (0, 0.07, 0), inner
    /// 0.30, outer 0.36, share 0.6, first spoke 0; every sector 0.14 tall, or 0.14 for even and 0.05 for odd sectors
    /// when `bruised`. Not validated here.
    ///
    /// Range: a finite centre. Cost: O(6 · crown steps). Deterministic. - Throws: `MeshError`.
    static func crownMesh(centre: Vec3, bruised: Bool, detail: PhotonSceneDetail) throws(MeshError) -> Mesh {
        var heights: [Double] = []
        heights.reserveCapacity(crownSectors)
        for sector in 0..<crownSectors { heights.append(bruised && sector % 2 == 1 ? crownLow : crownTall) }
        return try Mesh.sectorRing(around: Vec3(centre.x, centre.y - crownDrop, centre.z), inner: crownInner,
                                   outer: crownOuter, heights: heights, share: crownShare, firstSpoke: 0,
                                   steps: detail.crownSteps)
    }

    /// The flares: one crown per reached fruit in order, merged. Not validated here (its part is).
    ///
    /// Range: at least one crown. Cost: O(crowns · crown steps). Deterministic.
    /// - Throws: `MeshError` (`.invalidInput` from the merge for no crown).
    static func flaresMesh(_ crowns: [PhotonCrown], detail: PhotonSceneDetail) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = []
        meshes.reserveCapacity(crowns.count)
        for crown in crowns {
            meshes.append(try crownMesh(centre: crown.centre, bruised: crown.bruised, detail: detail))
        }
        return try Mesh.merged(meshes)
    }

    // MARK: Parts

    /// The colour role of a part kind (one per kind). Cost: O(1). Deterministic.
    static func role(_ kind: PhotonPartKind) -> PhotonColorRole {
        switch kind {
        case .ground: return .ground
        case .foliage: return .foliage
        case .emitters: return .emitter
        case .prism: return .prism
        case .fruits: return .fruit
        case .beam: return .beam
        case .flares: return .flare
        }
    }

    /// The closed mesh of part `kind` with index `index` that `make` builds, validated under the name
    /// "<kind> <index>".
    ///
    /// Cost: the build plus one validation pass. Deterministic when `make` is.
    /// - Throws: `.mesh(part: "<kind> <index>", …)`.
    static func closedMesh(_ kind: PhotonPartKind, index: Int,
                           _ make: () throws(MeshError) -> Mesh) throws(PhotonOrchardSceneError) -> Mesh {
        try SceneMeshBuild.closed("\(kind.rawValue) \(index)", as: PhotonOrchardSceneError.self, make)
    }

    /// The scene error for a prism build that failed inside `MeshCache.mesh(for:build:)`, which rethrows the typed
    /// error untyped: `.mesh(part: "prism <prism>", reason:)` with the build's own reason, or the error's description
    /// for any other error (research D7; cannot fire on valid input, D13).
    ///
    /// Cost: O(1). Deterministic.
    static func prismFailure(_ error: any Error, prism: Int) -> PhotonOrchardSceneError {
        if let scene = error as? PhotonOrchardSceneError, case let .mesh(_, reason) = scene {
            return .mesh(part: "prism \(prism)", reason: reason)
        }
        return .mesh(part: "prism \(prism)", reason: String(describing: error))
    }

    // MARK: Records

    /// The records of `level` at the board `setting` (research D3): every beam's record and drawn chain, every prism
    /// and fruit record, the reached fruits and the judgement text.
    ///
    /// Range: a validated board. Cost: one readout, the drawn chains, O(prisms · path cells). Deterministic.
    /// - Throws: `.mesh(part: "beam <e>", …)` from a drawn chain (cannot fire, research D13).
    static func records(_ level: PhotonOrchardLevel,
                        setting: PhotonSetting) throws(PhotonOrchardSceneError) -> PhotonSceneRecords {
        let shown: PhotonReadout = PhotonOrchardField.readout(level, setting)
        var beams: [PhotonBeamRecord] = []
        var chains: [PhotonDrawnChain] = []
        beams.reserveCapacity(shown.beams.count)
        chains.reserveCapacity(shown.beams.count)
        for (emitter, trace) in shown.beams.enumerated() {
            let drawn: PhotonDrawnChain = try chain(level, setting, trace: trace, beam: emitter)
            chains.append(drawn)
            beams.append(PhotonBeamRecord(emitter: emitter, cells: trace.path.count, end: trace.end,
                                          finalHue: trace.finalHue.rawValue, bends: drawn.bends))
        }
        var prisms: [PhotonPrismRecord] = []
        prisms.reserveCapacity(level.prismCells.count)
        for prism in 0..<level.prismCells.count {
            let cell: GridPoint = gridPoint(level.prismCells[prism])
            var entries: Int = 0
            for trace in shown.beams {
                for entered in trace.path where entered == cell { entries += 1 }
            }
            let pinned: Bool = prism < shown.prisms.count ? shown.prisms[prism].isPinned : level.pinned.contains(prism)
            prisms.append(PhotonPrismRecord(prism: prism, cell: cell, direction: setting.directions[prism],
                                            shift: level.prismShifts[prism], pinned: pinned, entries: entries))
        }
        var fruits: [PhotonFruitRecord] = []
        var reached: [Int] = []
        fruits.reserveCapacity(shown.fruits.count)
        for (index, fruit) in shown.fruits.enumerated() {
            var arrivals: [Int] = []
            arrivals.reserveCapacity(fruit.arrivals.count)
            for hue in fruit.arrivals { arrivals.append(hue.rawValue) }
            fruits.append(PhotonFruitRecord(fruit: index, target: fruit.target.rawValue, state: fruit.state,
                                            arrivals: arrivals))
            if fruit.state != .dark { reached.append(index) }
        }
        return PhotonSceneRecords(setting: setting, beams: beams, chains: chains, prisms: prisms, fruits: fruits,
                                  reached: reached, judgement: PhotonOrchardField.judge(level, setting).canonicalText)
    }

    /// The ground part's records text "<s_x>,<s_y>,<s_z>". Cost: O(1). Deterministic.
    static func groundText(_ level: PhotonOrchardLevel) -> String {
        PhotonSceneText.joined(level.size, separator: ",")
    }

    /// The foliage part's records text: the leaf cells "<x>,<y>,<z>" joined by ";". Cost: O(leaves). Deterministic.
    static func foliageText(_ level: PhotonOrchardLevel) -> String {
        var texts: [String] = []
        texts.reserveCapacity(level.leafCells.count)
        for cell in level.leafCells { texts.append(PhotonSceneText.cell(gridPoint(cell))) }
        return texts.joined(separator: ";")
    }

    /// The emitters part's records text: "<e>:<x>,<y>,<z>:d<direction>h<hue>" joined by ";". Cost: O(emitters).
    /// Deterministic.
    static func emittersText(_ level: PhotonOrchardLevel) -> String {
        var texts: [String] = []
        texts.reserveCapacity(level.emitterCells.count)
        for emitter in 0..<level.emitterCells.count {
            let cell: String = PhotonSceneText.cell(gridPoint(level.emitterCells[emitter]))
            texts.append("\(emitter):" + cell + ":d\(level.emitterDirections[emitter])h\(level.emitterHues[emitter])")
        }
        return texts.joined(separator: ";")
    }

    /// The fruits part's records text: the fruit records joined by ";". Cost: O(fruits). Deterministic.
    static func fruitsText(_ fruits: [PhotonFruitRecord]) -> String {
        var texts: [String] = []
        texts.reserveCapacity(fruits.count)
        for record in fruits { texts.append(record.text) }
        return texts.joined(separator: ";")
    }

    /// The flares part's records text: "<i><r|b>" per reached fruit joined by ",". Cost: O(fruits). Deterministic.
    static func flaresText(_ records: PhotonSceneRecords) -> String {
        var texts: [String] = []
        texts.reserveCapacity(records.reached.count)
        for fruit in records.reached { texts.append("\(fruit)" + PhotonSceneText.letter(records.fruits[fruit].state)) }
        return texts.joined(separator: ",")
    }

    // MARK: Probe pieces and the rules bound

    /// The 13 pieces of the probe's `PROBE piece` line for detail row `row`, in its field order: ground, leaf,
    /// lantern, prism-body, pointer-sphere, pointer-cube, crystal, badge-min (triangle, 1 mark), badge-max (circle,
    /// 3 marks), tube-p0, tube-p1, tube-p8 (a staircase chain of 0, 1 and 8 bends) and crown, each from the part
    /// builders of `compile` on synthetic placements and validated closed under its name.
    ///
    /// Range: `row` 0 … 3. Cost: O(the rules bound). Deterministic.
    /// - Throws: `.tier(row)` for a row outside 0 … 3; `.mesh(part: <name>, …)` for a piece that fails (cannot fire).
    static func pieceMeshes(row: Int) throws(PhotonOrchardSceneError) -> [(name: String, mesh: Mesh)] {
        guard row >= 0, row < PhotonSceneDetail.table.count else { throw .tier(row) }
        let detail: PhotonSceneDetail = PhotonSceneDetail.table[row]
        let origin: Vec3 = Vec3(0, layerLift, 0)
        var pieces: [(name: String, mesh: Mesh)] = []
        pieces.reserveCapacity(13)
        pieces.append(try piece("ground") { () throws(MeshError) -> Mesh in
            try groundMesh(size: GridPoint(x: 1, y: 1, z: 1))
        })
        pieces.append(try piece("leaf") { () throws(MeshError) -> Mesh in try leafMesh(centre: origin) })
        pieces.append(try piece("lantern") { () throws(MeshError) -> Mesh in
            try lanternMesh(centre: origin, detail: detail)
        })
        pieces.append(try piece("prism-body") { () throws(MeshError) -> Mesh in try prismBodyMesh(centre: origin) })
        pieces.append(try piece("pointer-sphere") { () throws(MeshError) -> Mesh in
            try pointerMesh(at: origin, adjustable: true, detail: detail)
        })
        pieces.append(try piece("pointer-cube") { () throws(MeshError) -> Mesh in
            try pointerMesh(at: origin, adjustable: false, detail: detail)
        })
        pieces.append(try piece("crystal") { () throws(MeshError) -> Mesh in try crystalMesh(centre: origin) })
        pieces.append(try piece("badge-min") { () throws(MeshError) -> Mesh in
            try Mesh.merged(badgeMeshes(centre: origin, lift: emitterBadgeLift, hue: 3, detail: detail))
        })
        pieces.append(try piece("badge-max") { () throws(MeshError) -> Mesh in
            try Mesh.merged(badgeMeshes(centre: origin, lift: emitterBadgeLift, hue: 2, detail: detail))
        })
        for bends in [0, 1, 8] {
            let points: [Vec3] = staircasePoints(bends: bends, detail: detail)
            pieces.append(try piece("tube-p\(bends)") { () throws(MeshError) -> Mesh in
                try beamMesh(points, detail: detail)
            })
        }
        pieces.append(try piece("crown") { () throws(MeshError) -> Mesh in
            try crownMesh(centre: origin, bruised: false, detail: detail)
        })
        return pieces
    }

    /// One probe piece: the closed mesh `make` builds, validated under `name`.
    ///
    /// Cost: the build plus one validation pass. Deterministic. - Throws: `.mesh(part: name, …)`.
    static func piece(_ name: String, _ make: () throws(MeshError) -> Mesh)
        throws(PhotonOrchardSceneError) -> (name: String, mesh: Mesh) {
        (name: name, mesh: try SceneMeshBuild.closed(name, as: PhotonOrchardSceneError.self, make))
    }

    /// The 17 synthetic parts of the rules bound for detail row `row` (spec.md:201–204): ground, 16 leaves, 4
    /// emitters, 8 prisms with the cube pointer, 6 fruits (every badge a circle with 3 marks), 4 beams each bending at
    /// all 8 prisms (a staircase chain) and 6 full crowns, from the part builders of `compile` on synthetic placements
    /// one pitch apart, each validated closed; records "bound".
    ///
    /// Range: `row` 0 … 3. Cost: O(the rules bound, 16,052 vertices at row 0). Deterministic.
    /// - Throws: `.tier(row)` for a row outside 0 … 3; `.mesh(part: "<kind> <index>", …)` (cannot fire).
    static func rulesBoundParts(row: Int) throws(PhotonOrchardSceneError) -> [PhotonScenePart] {
        guard row >= 0, row < PhotonSceneDetail.table.count else { throw .tier(row) }
        let detail: PhotonSceneDetail = PhotonSceneDetail.table[row]
        let maxHue: Int = 2
        var leaves: [Vec3] = []
        for leaf in 0..<16 { leaves.append(Vec3(Double(leaf % 4), layerLift, Double(leaf / 4))) }
        var emitters: [PhotonPlacedHue] = []
        for emitter in 0..<4 {
            emitters.append(PhotonPlacedHue(centre: Vec3(Double(emitter), layerLift, 0), hue: maxHue))
        }
        var fruits: [PhotonPlacedHue] = []
        var crowns: [PhotonCrown] = []
        for fruit in 0..<6 {
            let centre: Vec3 = Vec3(Double(fruit), layerLift, 0)
            fruits.append(PhotonPlacedHue(centre: centre, hue: maxHue))
            crowns.append(PhotonCrown(centre: centre, bruised: false))
        }
        let tube: [Vec3] = staircasePoints(bends: 8, detail: detail)
        var parts: [PhotonScenePart] = []
        parts.reserveCapacity(17)
        parts.append(try boundPart(.ground, index: 0) { () throws(MeshError) -> Mesh in
            try groundMesh(size: GridPoint(x: 5, y: 5, z: 5))
        })
        parts.append(try boundPart(.foliage, index: 0) { () throws(MeshError) -> Mesh in try foliageMesh(leaves) })
        parts.append(try boundPart(.emitters, index: 0) { () throws(MeshError) -> Mesh in
            try emittersMesh(emitters, detail: detail)
        })
        for prism in 0..<8 {
            parts.append(try boundPart(.prism, index: prism) { () throws(MeshError) -> Mesh in
                try prismMesh(centre: Vec3(0, layerLift, 0), axis: .plusX, pinned: true, detail: detail)
            })
        }
        parts.append(try boundPart(.fruits, index: 0) { () throws(MeshError) -> Mesh in
            try fruitsMesh(fruits, detail: detail)
        })
        for beam in 0..<4 {
            parts.append(try boundPart(.beam, index: beam) { () throws(MeshError) -> Mesh in
                try beamMesh(tube, detail: detail)
            })
        }
        parts.append(try boundPart(.flares, index: 0) { () throws(MeshError) -> Mesh in
            try flaresMesh(crowns, detail: detail)
        })
        return parts
    }

    /// One part of the rules bound: the closed mesh `make` builds as part "<kind> <index>", records "bound".
    ///
    /// Cost: the build plus one validation pass. Deterministic. - Throws: `.mesh(part: "<kind> <index>", …)`.
    static func boundPart(_ kind: PhotonPartKind, index: Int,
                          _ make: () throws(MeshError) -> Mesh) throws(PhotonOrchardSceneError) -> PhotonScenePart {
        let mesh: Mesh = try closedMesh(kind, index: index, make)
        return PhotonScenePart(kind: kind, index: index, role: role(kind), mesh: mesh, records: "bound")
    }

    /// The tube points of a synthetic staircase chain with `bends` bends at the detail row's elbow samples: from an
    /// emitter at the origin along +x, a prism one pitch on at every step turning +x to +z (world up) and back, the end
    /// at the face of an object one pitch past the last prism.
    ///
    /// Range: `bends` ≥ 0. Cost: O(bends · K). Deterministic.
    static func staircasePoints(bends: Int, detail: PhotonSceneDetail) -> [Vec3] {
        var cell: Vec3 = Vec3.zero
        var heading: LatticeAxis = .plusX
        let start: Vec3 = cell + axisVector(heading) * face
        var turns: [PhotonBend] = []
        turns.reserveCapacity(max(bends, 0))
        for _ in 0..<max(bends, 0) {
            cell = cell + axisVector(heading)
            let turned: LatticeAxis = heading == .plusX ? .plusZ : .plusX
            turns.append(PhotonBend(centre: cell, incoming: heading, outgoing: turned))
            heading = turned
        }
        cell = cell + axisVector(heading)
        return chainPoints(start: start, bends: turns, end: cell - axisVector(heading) * face,
                           elbowSamples: detail.elbowSamples)
    }
}

/// The drawn chain of one beam (research D4): its legs in order, the prisms it bends at and where it stops.
///
/// Range: 1 … 9 legs; `bends` one prism per leg after the first, each at most once (≤ 8). Cost: O(legs) to hold.
/// Deterministic.
struct PhotonDrawnChain: Sendable, Equatable {
    /// The drawn legs in order; the first starts at the emitter, each later one at the prism bent before it.
    let legs: [PhotonChainLeg]
    /// The prisms the chain bends at, in order.
    let bends: [Int]
    /// Where the last leg stops.
    let stop: PhotonChainStop
}

/// One drawn leg: from a cell along one axis to the next object cell.
///
/// Range: `to` the prism cell the next leg bends from, or nil when the leg runs to the chain's stop. Cost: O(1).
/// Deterministic.
struct PhotonChainLeg: Sendable, Equatable {
    /// The leg's start cell (the emitter or a bent prism).
    let from: GridPoint
    /// The leg's direction.
    let axis: LatticeAxis
    /// The prism cell the leg ends at when the chain bends there; nil for the last leg.
    let to: GridPoint?
}

/// Where a drawn chain stops (research D4).
///
/// Cost: O(1). Deterministic.
enum PhotonChainStop: Sendable, Equatable {
    /// At the face of a fruit, leaf or emitter in this cell.
    case object(GridPoint)
    /// Leaving the lattice from this last cell along this axis.
    case out(GridPoint, LatticeAxis)
    /// At prism `prism`, whose next leg was already drawn (an undirected repeat or a loop).
    case `repeat`(prism: Int)
}

/// The undirected key of a drawn leg: the unordered pair of its end cells, or ("out", start, axis) for a leg that
/// leaves the lattice. Cost: O(1). Deterministic.
enum PhotonLegKey: Hashable {
    /// A leg between two object cells (or an object and its start).
    case pair(Set<GridPoint>)
    /// A leg from a start cell along an axis out of the lattice.
    case out(GridPoint, LatticeAxis)
}

/// The walk of one leg over a trace: the last cell entered, the object there (nil when the path ended at an empty cell
/// or at once), and the path index after it. Cost: O(1). Deterministic.
struct PhotonLegWalk {
    /// The last cell the leg enters (its start when it enters none).
    let last: GridPoint
    /// The object in `last`, or nil when the beam leaves the lattice after `last`.
    let object: PhotonObject?
    /// The index of the first path cell after the leg.
    let next: Int

    /// The leg's key when it starts at `from` along `axis`. Cost: O(1). Deterministic.
    func key(from: GridPoint, axis: LatticeAxis) -> PhotonLegKey {
        object == nil ? .out(from, axis) : .pair([from, last])
    }
}

/// One bend of a tube: the prism centre and the incoming and outgoing axes. Cost: O(1). Deterministic.
struct PhotonBend: Sendable, Equatable {
    /// The bent prism's world centre.
    let centre: Vec3
    /// The axis the beam arrives along.
    let incoming: LatticeAxis
    /// The axis the beam leaves along.
    let outgoing: LatticeAxis
}

/// An emitter or fruit placement for its part builder: the world cell centre and its hue (the glyph's source).
/// Cost: O(1). Deterministic.
struct PhotonPlacedHue: Sendable, Equatable {
    /// The world cell centre.
    let centre: Vec3
    /// The emitter's hue or the fruit's target hue, 0 … 11.
    let hue: Int
}

/// A crown placement for the flares builder: the fruit's world cell centre and whether the crown is broken.
/// Cost: O(1). Deterministic.
struct PhotonCrown: Sendable, Equatable {
    /// The fruit's world cell centre.
    let centre: Vec3
    /// Whether the fruit is bruised (a broken crown).
    let bruised: Bool
}

/// The records of one (level, setting), read from the field once per snapshot (research D3).
///
/// Cost: O(beams + prisms + fruits) to hold. Deterministic.
struct PhotonSceneRecords: Sendable, Equatable {
    /// The board the records describe.
    let setting: PhotonSetting
    /// One record per beam in emitter order.
    let beams: [PhotonBeamRecord]
    /// One drawn chain per beam in emitter order.
    let chains: [PhotonDrawnChain]
    /// One record per prism in prism order.
    let prisms: [PhotonPrismRecord]
    /// One record per fruit in fruit order.
    let fruits: [PhotonFruitRecord]
    /// The reached (ripe or bruised) fruits in order.
    let reached: [Int]
    /// The judgement text.
    let judgement: String
}

/// The setting-independent meshes of one detail row (each validated closed).
///
/// Cost: O(their vertices) to hold. Deterministic.
struct PhotonLevelMeshes {
    /// The ground mesh.
    let ground: Mesh
    /// The foliage mesh, nil for a level without leaves.
    let foliage: Mesh?
    /// The emitters mesh.
    let emitters: Mesh
    /// The fruits mesh.
    let fruits: Mesh
}

/// A per-level cache of scene meshes (research D7, FR-R03G1704-010): the ground, foliage, emitters and fruits meshes
/// once per detail row; every prism part once per (row, prism, direction) in one shared `MeshCache` of 192 entries
/// keyed `row · 48 + k · 6 + direction` (injective; a level has at most 48 keys per row, so the public cache never
/// evicts). The beams and flares parts are built for every snapshot and every record is read from the field per
/// snapshot, so a turn rebuilds only the turned prism's part for a key not seen before, the beams and the flares.
///
/// Not `Sendable`: like the `MeshCache` it holds, a cache belongs to one actor (the presenter that owns it); use it
/// from that actor only. Range: one level, fixed at `init`. Cost: memory of at most 4 level-only part sets and 192
/// prism meshes (at most 2.2 MB at row 0, 5.5 MB over four rows, research D12). Deterministic: every snapshot equals
/// `PhotonOrchardSceneCompiler.compile` for the same inputs, bit for bit.
public final class PhotonSceneCache {
    /// The most prism meshes kept by the public init: 4 rows × 48 keys.
    static let prismCapacity: Int = 192

    /// The cached level.
    let level: PhotonOrchardLevel
    /// The cached level's fingerprint.
    let fingerprint: String
    /// The world centres of the emitters in stored order.
    let emitterCentres: [Vec3]
    /// The world centres of the prisms in stored order.
    let prismCentres: [Vec3]
    /// The world centres of the fruits in stored order.
    let fruitCentres: [Vec3]
    /// The world centres of the leaves in stored order.
    let leafCentres: [Vec3]
    /// The ground part's records text.
    let groundText: String
    /// The foliage part's records text.
    let foliageText: String
    /// The emitters part's records text.
    let emittersText: String
    /// The prism parts keyed `row · 48 + k · 6 + direction`.
    let prismMeshes: MeshCache
    /// The setting-independent meshes per detail row.
    var levelMeshes: [Int: PhotonLevelMeshes] = [:]

    /// How many times the level-only meshes of a detail row were built (once per row used). Cost: O(1).
    public private(set) var levelBuilds: Int
    /// How many prism parts were built: the prism `MeshCache`'s misses (once per (row, prism, direction) while cached).
    /// Cost: O(1).
    public var prismBuilds: Int { prismMeshes.misses }

    /// An empty cache for `level` holding its fingerprint, cell centres and level-only records texts, keeping at most
    /// 192 prism meshes. Cost: O(level size) for the fingerprint and the centres. Deterministic.
    public init(level: PhotonOrchardLevel) {
        self.level = level
        self.fingerprint = level.fingerprint
        self.emitterCentres = Self.centres(level, level.emitterCells)
        self.prismCentres = Self.centres(level, level.prismCells)
        self.fruitCentres = Self.centres(level, level.fruitCells)
        self.leafCentres = Self.centres(level, level.leafCells)
        self.groundText = PhotonOrchardSceneCompiler.groundText(level)
        self.foliageText = PhotonOrchardSceneCompiler.foliageText(level)
        self.emittersText = PhotonOrchardSceneCompiler.emittersText(level)
        self.prismMeshes = MeshCache(maxEntries: Self.prismCapacity)
        self.levelBuilds = 0
    }

    /// An empty cache for `level` keeping at most `prismCap` prism meshes (the eviction test seam; values below 1
    /// keep 1). Cost: as the public init. Deterministic.
    init(level: PhotonOrchardLevel, prismCap: Int) {
        self.level = level
        self.fingerprint = level.fingerprint
        self.emitterCentres = Self.centres(level, level.emitterCells)
        self.prismCentres = Self.centres(level, level.prismCells)
        self.fruitCentres = Self.centres(level, level.fruitCells)
        self.leafCentres = Self.centres(level, level.leafCells)
        self.groundText = PhotonOrchardSceneCompiler.groundText(level)
        self.foliageText = PhotonOrchardSceneCompiler.foliageText(level)
        self.emittersText = PhotonOrchardSceneCompiler.emittersText(level)
        self.prismMeshes = MeshCache(maxEntries: max(prismCap, 1))
        self.levelBuilds = 0
    }

    /// The world centres of stored cells of `level`. Cost: O(cells). Deterministic.
    static func centres(_ level: PhotonOrchardLevel, _ cells: [[Int]]) -> [Vec3] {
        var result: [Vec3] = []
        result.reserveCapacity(cells.count)
        for cell in cells {
            result.append(PhotonOrchardSceneCompiler.cellCentre(level, PhotonOrchardSceneCompiler.gridPoint(cell)))
        }
        return result
    }

    /// The scene at `setting` and quality `tier`, reusing cached meshes.
    ///
    /// Range, refusals and determinism as `PhotonOrchardSceneCompiler.compile`; the result equals it. Cost: the beams
    /// and flares parts, the meshes of a row or prism key not seen before, the readout, the drawn chains, the records,
    /// the bounds pass and one batch plan per row tried. - Throws: as `PhotonOrchardSceneCompiler.compile`.
    public func snapshot(setting: PhotonSetting,
                         tier: Int) throws(PhotonOrchardSceneError) -> PhotonSceneSnapshot {
        try PhotonOrchardSceneCompiler.validate(level, setting: setting, tier: tier)
        let budget: FamilyBudget
        do throws(BatchPlanError) {
            budget = try FamilyBudget.round3(PhotonOrchardSceneCompiler.family, tier: tier)
        } catch {
            throw .tier(tier)
        }
        return try planned(setting: setting, tier: tier, budget: budget)
    }

    /// The scene planned against an explicit `budget` (the step-down and refusal tests).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    func snapshot(setting: PhotonSetting, tier: Int,
                  budget: FamilyBudget) throws(PhotonOrchardSceneError) -> PhotonSceneSnapshot {
        try PhotonOrchardSceneCompiler.validate(level, setting: setting, tier: tier)
        return try planned(setting: setting, tier: tier, budget: budget)
    }

    /// The parts of validated inputs, planned row by row from `tier` until one fits `budget`.
    ///
    /// Cost: as `snapshot`. Deterministic. - Throws: `.mesh` from a builder, a drawn chain or a plan error other than
    /// over-budget; `.budget` when row 3 does not fit.
    func planned(setting: PhotonSetting, tier: Int,
                 budget: FamilyBudget) throws(PhotonOrchardSceneError) -> PhotonSceneSnapshot {
        let records: PhotonSceneRecords = try PhotonOrchardSceneCompiler.records(level, setting: setting)
        let fitted: (row: Int, parts: [PhotonScenePart], plan: BatchPlan) = try SceneRowPlan.firstFitting(
            from: tier, rowCount: PhotonSceneDetail.table.count, budget: budget,
            as: PhotonOrchardSceneError.self, mesh: { (part: PhotonScenePart) -> Mesh in part.mesh }
        ) { (row: Int) throws(PhotonOrchardSceneError) -> [PhotonScenePart] in
            try rowParts(row: row, records: records)
        }
        var meshes: [Mesh] = []
        meshes.reserveCapacity(fitted.parts.count)
        for part in fitted.parts { meshes.append(part.mesh) }
        let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
        return PhotonSceneSnapshot(levelFingerprint: fingerprint, setting: setting, tier: tier,
                                   detailTier: fitted.row, parts: fitted.parts, beams: records.beams,
                                   prisms: records.prisms, fruits: records.fruits, judgement: records.judgement,
                                   vertexCount: fitted.plan.vertexCount, drawCalls: fitted.plan.drawCalls,
                                   boundsCentre: sphere.centre, boundsRadius: sphere.radius)
    }

    /// Every part of detail row `row` in scene order: ground, foliage (when the level has leaves), emitters, prisms
    /// 0 … P − 1, fruits, beams 0 … E − 1, flares (when a fruit is reached).
    ///
    /// Cost: the beams and flares parts plus any mesh of the row not cached yet. Deterministic.
    /// - Throws: `.mesh` from a builder.
    func rowParts(row: Int, records: PhotonSceneRecords) throws(PhotonOrchardSceneError) -> [PhotonScenePart] {
        typealias Compiler = PhotonOrchardSceneCompiler
        let detail: PhotonSceneDetail = PhotonSceneDetail.table[row]
        let fixed: PhotonLevelMeshes = try levelEntry(detail)
        var parts: [PhotonScenePart] = []
        parts.reserveCapacity(records.prisms.count + records.beams.count + 5)
        parts.append(PhotonScenePart(kind: .ground, index: 0, role: Compiler.role(.ground), mesh: fixed.ground,
                                     records: groundText))
        if let foliage = fixed.foliage {
            parts.append(PhotonScenePart(kind: .foliage, index: 0, role: Compiler.role(.foliage), mesh: foliage,
                                         records: foliageText))
        }
        parts.append(PhotonScenePart(kind: .emitters, index: 0, role: Compiler.role(.emitters), mesh: fixed.emitters,
                                     records: emittersText))
        for prism in records.prisms {
            let mesh: Mesh = try prismEntry(prism: prism.prism, direction: prism.direction, detail: detail)
            parts.append(PhotonScenePart(kind: .prism, index: prism.prism, role: Compiler.role(.prism), mesh: mesh,
                                         records: prism.text))
        }
        parts.append(PhotonScenePart(kind: .fruits, index: 0, role: Compiler.role(.fruits), mesh: fixed.fruits,
                                     records: Compiler.fruitsText(records.fruits)))
        for (emitter, beam) in records.beams.enumerated() {
            let points: [Vec3] = Compiler.tubePoints(level, records.setting, chain: records.chains[emitter],
                                                     detail: detail)
            let mesh: Mesh = try Compiler.closedMesh(.beam, index: emitter) { () throws(MeshError) -> Mesh in
                try Compiler.beamMesh(points, detail: detail)
            }
            parts.append(PhotonScenePart(kind: .beam, index: emitter, role: Compiler.role(.beam), mesh: mesh,
                                         records: beam.text))
        }
        if !records.reached.isEmpty {
            var crowns: [PhotonCrown] = []
            crowns.reserveCapacity(records.reached.count)
            for fruit in records.reached {
                let bruised: Bool = records.fruits[fruit].state == .bruised
                crowns.append(PhotonCrown(centre: fruitCentres[fruit], bruised: bruised))
            }
            let mesh: Mesh = try Compiler.closedMesh(.flares, index: 0) { () throws(MeshError) -> Mesh in
                try Compiler.flaresMesh(crowns, detail: detail)
            }
            parts.append(PhotonScenePart(kind: .flares, index: 0, role: Compiler.role(.flares), mesh: mesh,
                                         records: Compiler.flaresText(records)))
        }
        return parts
    }

    /// The cached or newly built part mesh of prism `prism` facing `direction` on `detail`'s row: key
    /// `row · 48 + prism · 6 + direction` in the shared `MeshCache`.
    ///
    /// Cost: a build only when the key is not cached. Deterministic.
    /// - Throws: `.mesh(part: "prism <prism>", …)` from the builder or its validation (caught untyped from
    ///   `MeshCache.mesh(for:build:)` with a plain `catch`; research D7).
    func prismEntry(prism: Int, direction: Int, detail: PhotonSceneDetail) throws(PhotonOrchardSceneError) -> Mesh {
        let key: UInt64 = UInt64(detail.tier * PhotonOrchardSceneCompiler.prismKeysPerRow + prism * 6 + direction)
        let centre: Vec3 = prismCentres[prism]
        let axis: LatticeAxis = PhotonOrchardSceneCompiler.axis(direction)
        let pinned: Bool = level.pinned.contains(prism)
        do {
            return try prismMeshes.mesh(for: key) { () throws -> Mesh in
                try PhotonOrchardSceneCompiler.closedMesh(.prism, index: prism) { () throws(MeshError) -> Mesh in
                    try PhotonOrchardSceneCompiler.prismMesh(centre: centre, axis: axis, pinned: pinned, detail: detail)
                }
            }
        } catch {
            throw PhotonOrchardSceneCompiler.prismFailure(error, prism: prism)
        }
    }

    /// The cached or newly built setting-independent meshes of `detail`'s row: ground, foliage (when the level has
    /// leaves), emitters and fruits.
    ///
    /// Cost: a build only the first time a row is used. Deterministic.
    /// - Throws: `.mesh(part: "ground 0", "foliage 0", "emitters 0" or "fruits 0", …)` from the builders or their
    ///   validation.
    func levelEntry(_ detail: PhotonSceneDetail) throws(PhotonOrchardSceneError) -> PhotonLevelMeshes {
        typealias Compiler = PhotonOrchardSceneCompiler
        if let entry = levelMeshes[detail.tier] { return entry }
        let size: GridPoint = level.latticeSize
        let leaves: [Vec3] = leafCentres
        var emitters: [PhotonPlacedHue] = []
        emitters.reserveCapacity(emitterCentres.count)
        for (index, centre) in emitterCentres.enumerated() {
            emitters.append(PhotonPlacedHue(centre: centre, hue: level.emitterHues[index]))
        }
        var fruits: [PhotonPlacedHue] = []
        fruits.reserveCapacity(fruitCentres.count)
        for (index, centre) in fruitCentres.enumerated() {
            fruits.append(PhotonPlacedHue(centre: centre, hue: level.fruitHues[index]))
        }
        let ground: Mesh = try Compiler.closedMesh(.ground, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.groundMesh(size: size)
        }
        var foliage: Mesh?
        if !leaves.isEmpty {
            foliage = try Compiler.closedMesh(.foliage, index: 0) { () throws(MeshError) -> Mesh in
                try Compiler.foliageMesh(leaves)
            }
        }
        let emittersMesh: Mesh = try Compiler.closedMesh(.emitters, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.emittersMesh(emitters, detail: detail)
        }
        let fruitsMesh: Mesh = try Compiler.closedMesh(.fruits, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.fruitsMesh(fruits, detail: detail)
        }
        let entry: PhotonLevelMeshes = PhotonLevelMeshes(ground: ground, foliage: foliage, emitters: emittersMesh,
                                                         fruits: fruitsMesh)
        levelMeshes[detail.tier] = entry
        levelBuilds += 1
        return entry
    }
}
