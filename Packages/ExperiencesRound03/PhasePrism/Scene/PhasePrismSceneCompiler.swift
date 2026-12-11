// PhasePrismSceneCompiler — feature R03-G08-04 T-R03G0804-005, 007, 009, 011 (agent A) (FR-R03G0804-001 … 012;
// SC-R03G0804-001 … 005, 007; spec clarifications 1 … 4; research D1 … D7; contract
// specs/r03-g08-04-procedural-geometry-scene-compiler/contracts/scene.md). The pure scene compiler of Phase Prism and
// its per-level cache.
//
// Validation order (research D6): tier (0 … 3, `.tier`); then `PhasePrismPuzzle(level:).isBoard`, refused as
// `.setting(reason:)` with the first failing check: "phase count", "harmonic count", per chamber in index order
// "fixed chamber <i>" (a fixed dial moved) or "dial <i>" (an adjustable dial outside 0 … 3), then per packet in order
// "harmonic <p>" (not in its allowed list). The first bad value throws before any mesh is built, so the picture never
// shows a state the play could not hold.
//
// World mapping (research D1): y up, centred on the origin. Lane l at x = l − (lanes − 1) ÷ 2; facet row k (0 the
// entry row, k ≥ 1 under layer k) at y = 0.90 (layers ÷ 2 − k); a chamber of layer k halfway between rows k − 1 and
// k; packet p at z = 0.44 (p − (P − 1) ÷ 2); the back plane at z = −0.80.
//
// Parts (spec clarification 2 as amended by research D1, D2), each one closed world-space mesh drawn with the identity
// model matrix:
// - frame 0: per lane a bevelled box 0.12 × (0.90 · layers + 0.60) × 0.12 (bevel 0.03) at (x_l, 0, −0.80);
// - chamber i: a body, a bevelled box 0.70 × 0.16 × 0.16 (bevel 0.04) at its place on the back plane; `arm` arm marks,
//   spheres of radius 0.05 at y + 0.14, spacing 0.15, centred; a hub at z + 0.16, a sphere of radius 0.06 when
//   adjustable or a bevelled 0.12 cube (bevel 0.03, a lock) when fixed; a pointer, a capsule of radius 0.035 from the
//   hub centre 0.16 towards up, right, down or left for dial 0, 1, 2, 3;
// - source p: at (x_source, y_0, z_p) an emitter sphere of radius 0.10; `harmonic` marks, spheres of radius 0.035 at
//   y + 0.17 + 0.09 j; a collar, the band 0.12 … 0.15 × −0.02 … 0.02, when the packet has more than one allowed
//   harmonic;
// - light p: one sphere per facet (layer k ≥ 1, lane l) with numerator n > 0 at (x_l, y_k, z_p), radius
//   0.05 + 0.11 √n ÷ 2^k (research D3); none on a dark facet. Every row of a readout sums to 4^k, so the part is never
//   empty (spec Edge Cases);
// - rings 0: per target bead (packet order, then bead order) the band 0.17 … 0.20 × −0.03 … 0.03 at (x_l, y_k, z_p);
// - cages 0 (only when the level has a trap): per trap four capsule bars of radius 0.025 from y_k − 0.22 to
//   y_k + 0.22 at x_l ± 0.22 and z = ±(0.44 (P − 1) ÷ 2 + 0.22).
// Shapes merged into one part never share a position (research D1 spacing), so the validation's weld by position
// cannot join two of them. Nothing is dropped on a coarser row. Every part is built through `SceneMeshBuild.closed`
// (`.mesh(part: "<kind> <index>", reason:)`).
//
// Budget (research D5): `SceneRowPlan.firstFitting` from the requested tier over the 4 detail rows against
// `FamilyBudget.round3(.waveMathematics, tier:)`; past row 3 `.budget(tier:vertices:)`. Bounds:
// `MeshBounds.sphere(enclosing:)` of every part mesh. Digest (research D4): `StableHash.sha256Hex` of
// "pp-scene 1\n<tier> <detailTier>\n", one line per part and a final judgement line (see
// `PrismSceneSnapshot.digest`), computed when read.
// Cache (research D7, FR-R03G0804-010): frame, rings and cages once per detail row; each chamber part per (row,
// chamber, dial); each source part per (row, packet, harmonic); the light parts per snapshot; the records from the
// crystal per snapshot. `compile` runs a fresh cache and every part comes from the same builders, so a cache snapshot
// equals `compile` bit for bit.
//
// Notes against the contract (the core source is the truth): `PhasePrismCrystal.seenPhase(_:_:chamber:packet:)` and
// `readout(_:_:packet:)` take the level and setting unlabelled; `PrismPacket.isAdjustable` (allowed.count > 1) decides
// the collar; the lock's bevel radius (0.03) is not given by the spec and is chosen equal to the guides'; the digest
// ends with a "judgement <text>" line so a `certifiedImpossible` level (equal light, other verdict) digests apart;
// the frame's digest line carries no records (the line ends "<mesh digest> ").
import PhasePrismCore
import VisualCoreMath
import VisualCoreScenes

/// The pure scene compiler of Phase Prism (see the file header for the rules).
///
/// Deterministic: no time, randomness, GPU state or UIKit; equal inputs give bit-equal snapshots on every platform.
public enum PhasePrismSceneCompiler {
    /// The family whose Round 3 budgets bound every scene.
    static let family: RenderFamily = .waveMathematics
    /// The vertical distance between facet rows, world units.
    static let rowPitch: Double = 0.90
    /// The depth distance between packets, world units (research D1 amendment).
    static let packetPitch: Double = 0.44
    /// The depth of the back plane the frame and chambers stand on.
    static let backZ: Double = -0.80
    /// A light guide's width and depth, world units.
    static let guideWidth: Double = 0.12
    /// How far a light guide reaches beyond the facet rows in total (half above, half below), world units.
    static let guideExtra: Double = 0.60
    /// The bevel radius of a light guide and of a lock cube, world units.
    static let guideBevel: Double = 0.03
    /// A chamber body's length (along x), world units.
    static let bodyLength: Double = 0.70
    /// A chamber body's height and depth, world units.
    static let bodyThickness: Double = 0.16
    /// A chamber body's bevel radius, world units.
    static let bodyBevel: Double = 0.04
    /// The radius of an arm mark, world units.
    static let armMarkRadius: Double = 0.05
    /// The spacing of arm marks along x, world units.
    static let armMarkPitch: Double = 0.15
    /// The height of the arm marks' centres above the body's centre, world units.
    static let armMarkRise: Double = 0.14
    /// The depth of the hub's centre in front of the body's centre, world units.
    static let hubDepth: Double = 0.16
    /// The radius of an adjustable chamber's hub sphere, world units.
    static let hubRadius: Double = 0.06
    /// The edge of a fixed chamber's lock cube, world units.
    static let lockSize: Double = 0.12
    /// The length of a dial pointer from the hub centre, world units.
    static let pointerLength: Double = 0.16
    /// The radius of a dial pointer, world units.
    static let pointerRadius: Double = 0.035
    /// The radius of a source's emitter, world units.
    static let emitterRadius: Double = 0.10
    /// The radius of a harmonic mark, world units.
    static let harmonicMarkRadius: Double = 0.035
    /// The height of the first harmonic mark's centre above the emitter's centre, world units.
    static let harmonicMarkRise: Double = 0.17
    /// The spacing of harmonic marks along y, world units.
    static let harmonicMarkPitch: Double = 0.09
    /// The inner radius of a source collar, world units.
    static let collarInner: Double = 0.12
    /// The outer radius of a source collar, world units.
    static let collarOuter: Double = 0.15
    /// A source collar's half height, world units.
    static let collarHalfHeight: Double = 0.02
    /// The smallest light bead radius, world units.
    static let lightFloor: Double = 0.05
    /// The light bead radius added at full intensity, world units.
    static let lightGain: Double = 0.11
    /// The inner radius of a target ring, world units.
    static let ringInner: Double = 0.17
    /// The outer radius of a target ring, world units.
    static let ringOuter: Double = 0.20
    /// A target ring's half height, world units.
    static let ringHalfHeight: Double = 0.03
    /// The radius of a cage bar, world units.
    static let barRadius: Double = 0.025
    /// A cage bar's half length about the facet row, world units.
    static let barHalfLength: Double = 0.22
    /// A cage bar's offset from the facet in x, and beyond the outermost packet in z, world units.
    static let barOffset: Double = 0.22

    /// The x of lane `lane`: lane − (lanes − 1) ÷ 2 (spacing 1.00, centred).
    ///
    /// Range: `lane` 0 ..< `lanes` for a level (any integers are computed). Cost: O(1). Deterministic.
    public static func laneX(_ lane: Int, lanes: Int) -> Double {
        Double(lane) - Double(lanes - 1) / 2
    }

    /// The y of facet row `row`: 0.90 (layers ÷ 2 − row); row 0 is the entry row, row k ≥ 1 the facets under layer k.
    ///
    /// Range: `row` 0 … `layers` for a level (any integers are computed). Cost: O(1). Deterministic.
    public static func rowY(_ row: Int, layers: Int) -> Double {
        rowPitch * (Double(layers) / 2 - Double(row))
    }

    /// The z of packet `packet`: 0.44 (packet − (packets − 1) ÷ 2).
    ///
    /// Range: `packet` 0 ..< `packets` for a level (any integers are computed). Cost: O(1). Deterministic.
    public static func packetZ(_ packet: Int, packets: Int) -> Double {
        packetPitch * (Double(packet) - Double(packets - 1) / 2)
    }

    /// The radius of a light bead of numerator `numerator` after layer `layer`: 0.05 + 0.11 √n ÷ 2^k, computed as
    /// `0.05 + 0.11 * Double(n).squareRoot() / Double(1 << k)` (research D3: correctly rounded on every platform);
    /// 0.16 at full intensity (n = 4^k), at least 0.05.
    ///
    /// Precondition: `numerator` > 0 and `layer` in 0 … 16. Cost: O(1). Deterministic.
    public static func lightRadius(numerator: Int, layer: Int) -> Double {
        precondition(numerator > 0, "a light bead needs a lit facet")
        precondition(layer >= 0 && layer <= 16, "a layer of a level")
        return lightFloor + lightGain * Double(numerator).squareRoot() / Double(1 << layer)
    }

    /// The scene of `level` at `setting` and quality `tier`.
    ///
    /// Range: `tier` 0 … 3; `setting` a board of the level (validated in the order of research D6). Deterministic.
    /// Cost: O(lanes + chambers · (sphere segments² + capsule segments²) + packets · facets · sphere segments² + beads
    /// · band segments + traps · capsule segments²) per detail row tried (at most 4), plus one validation pass per
    /// mesh and one readout per packet.
    /// - Throws: `.tier` or `.setting` for refused inputs; `.mesh` for a part that fails to build or validate;
    ///   `.budget` when even tier 3's detail exceeds the tier's budget.
    public static func compile(_ level: PhasePrismLevel, setting: PrismSetting,
                               tier: Int) throws(PhasePrismSceneError) -> PrismSceneSnapshot {
        var cache: PrismSceneCache = PrismSceneCache(level: level)
        return try cache.snapshot(setting: setting, tier: tier)
    }

    /// The scene as `compile(_:setting:tier:)`, planned against an explicit `budget` instead of the tier's own (the
    /// fallback and refusal tests use small synthetic budgets).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    static func compile(_ level: PhasePrismLevel, setting: PrismSetting, tier: Int,
                        budget: FamilyBudget) throws(PhasePrismSceneError) -> PrismSceneSnapshot {
        var cache: PrismSceneCache = PrismSceneCache(level: level)
        return try cache.snapshot(setting: setting, tier: tier, budget: budget)
    }

    /// The authored camera of `snapshot`: `SphereFraming.authoredCamera(centre:radius:)` of its bounding sphere.
    ///
    /// Range: any snapshot. Cost: O(1). Deterministic.
    public static func camera(_ snapshot: PrismSceneSnapshot) -> OrbitCamera {
        SphereFraming.authoredCamera(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius)
    }

    // MARK: Validation

    /// Checks the inputs in the order of research D6: the tier, then the board test with its first failing reason.
    ///
    /// Cost: O(chambers + packets · |allowed|). Deterministic. - Throws: the first refused input.
    static func validate(_ level: PhasePrismLevel, setting: PrismSetting,
                         tier: Int) throws(PhasePrismSceneError) {
        guard tier >= 0, tier < PrismSceneDetail.table.count else { throw .tier(tier) }
        guard PhasePrismPuzzle(level: level).isBoard(setting) else {
            throw .setting(reason: boardReason(level, setting: setting))
        }
    }

    /// The first reason `setting` is not a board of `level`, in the order of `PhasePrismPuzzle.isBoard`: "phase
    /// count", "harmonic count", "fixed chamber <i>", "dial <i>", "harmonic <p>"; "board" if none is found.
    ///
    /// Cost: O(chambers + packets · |allowed|). Deterministic.
    static func boardReason(_ level: PhasePrismLevel, setting: PrismSetting) -> String {
        guard setting.phases.count == level.chambers.count else { return "phase count" }
        guard setting.harmonics.count == level.packets.count else { return "harmonic count" }
        for index in 0..<level.chambers.count {
            let chamber: PrismChamber = level.chambers[index]
            let phase: Int = setting.phases[index]
            if chamber.adjustable {
                if phase < 0 || phase > 3 { return "dial \(index)" }
            } else if phase != chamber.phase {
                return "fixed chamber \(index)"
            }
        }
        for index in 0..<level.packets.count where !level.packets[index].allowed.contains(setting.harmonics[index]) {
            return "harmonic \(index)"
        }
        return "board"
    }

    // MARK: Places

    /// The centre of facet (`layer`, `lane`) at packet `packet`'s depth.
    ///
    /// Range: a level's facet and packet. Cost: O(1). Deterministic.
    static func facetCentre(_ level: PhasePrismLevel, layer: Int, lane: Int, packet: Int) -> Vec3 {
        Vec3(laneX(lane, lanes: level.lanes), rowY(layer, layers: level.layers),
             packetZ(packet, packets: level.packets.count))
    }

    /// The centre of a chamber's body: between its lanes, halfway between rows layer − 1 and layer, on the back plane.
    ///
    /// Range: a level's chamber. Cost: O(1). Deterministic.
    static func chamberCentre(_ level: PhasePrismLevel, chamber: PrismChamber) -> Vec3 {
        let x: Double = 0.5 * (laneX(chamber.lane, lanes: level.lanes) + laneX(chamber.lane + 1, lanes: level.lanes))
        let above: Double = rowY(chamber.layer - 1, layers: level.layers)
        let y: Double = 0.5 * (above + rowY(chamber.layer, layers: level.layers))
        return Vec3(x, y, backZ)
    }

    /// The unit direction of a dial pointer: up, right, down, left for dial 0, 1, 2, 3 (quarter turns clockwise from up
    /// as seen from the front); a dial outside 0 … 3 is reduced modulo 4.
    ///
    /// Range: any integer. Cost: O(1). Deterministic.
    static func pointerDirection(_ dial: Int) -> Vec3 {
        switch ((dial % 4) + 4) % 4 {
        case 0: return Vec3(0, 1, 0)
        case 1: return Vec3(1, 0, 0)
        case 2: return Vec3(0, -1, 0)
        default: return Vec3(-1, 0, 0)
        }
    }

    // MARK: Geometry

    /// The mesh of the frame: one light guide per lane, merged in lane order. Not validated here (its part is).
    ///
    /// Range: a checked level. Cost: O(lanes · bevel segments²). Deterministic. - Throws: `MeshError`.
    static func frameMesh(_ level: PhasePrismLevel, detail: PrismSceneDetail) throws(MeshError) -> Mesh {
        let height: Double = rowPitch * Double(level.layers) + guideExtra
        let guide: Mesh = try Mesh.bevelledBox(size: Vec3(guideWidth, height, guideWidth), radius: guideBevel,
                                               segments: detail.bevelSegments)
        var guides: [Mesh] = []
        guides.reserveCapacity(level.lanes)
        for lane in 0..<level.lanes {
            guides.append(guide.translated(by: Vec3(laneX(lane, lanes: level.lanes), 0, backZ)))
        }
        return try Mesh.merged(guides)
    }

    /// The mesh of chamber `index` showing `dial`: body, arm marks, hub or lock, pointer, merged in that order. Not
    /// validated here (its part is).
    ///
    /// Range: `index` 0 ..< chambers; `dial` 0 … 3. Cost: O(bevel segments² + (arm + 1) · sphere segments² + capsule
    /// segments²). Deterministic. - Throws: `MeshError`.
    static func chamberMesh(_ level: PhasePrismLevel, chamber index: Int, dial: Int,
                            detail: PrismSceneDetail) throws(MeshError) -> Mesh {
        let chamber: PrismChamber = level.chambers[index]
        let centre: Vec3 = chamberCentre(level, chamber: chamber)
        var meshes: [Mesh] = []
        meshes.reserveCapacity(chamber.arm + 3)
        let body: Mesh = try Mesh.bevelledBox(size: Vec3(bodyLength, bodyThickness, bodyThickness),
                                              radius: bodyBevel, segments: detail.bevelSegments)
        meshes.append(body.translated(by: centre))
        if chamber.arm > 0 {
            for mark in 0..<chamber.arm {
                let x: Double = centre.x + armMarkPitch * (Double(mark) - Double(chamber.arm - 1) / 2)
                meshes.append(try Mesh.sphere(centre: Vec3(x, centre.y + armMarkRise, centre.z),
                                              radius: armMarkRadius, segments: detail.sphereSegments))
            }
        }
        let hub: Vec3 = Vec3(centre.x, centre.y, centre.z + hubDepth)
        if chamber.adjustable {
            meshes.append(try Mesh.sphere(centre: hub, radius: hubRadius, segments: detail.sphereSegments))
        } else {
            let lock: Mesh = try Mesh.bevelledBox(size: Vec3(lockSize, lockSize, lockSize), radius: guideBevel,
                                                  segments: detail.bevelSegments)
            meshes.append(lock.translated(by: hub))
        }
        let direction: Vec3 = pointerDirection(dial)
        let tip: Vec3 = Vec3(hub.x + pointerLength * direction.x, hub.y + pointerLength * direction.y,
                             hub.z + pointerLength * direction.z)
        meshes.append(try Mesh.capsule(from: hub, to: tip, radius: pointerRadius, segments: detail.capsuleSegments))
        return try Mesh.merged(meshes)
    }

    /// The mesh of packet `packet`'s source showing `harmonic`: emitter, harmonic marks, then the collar when the
    /// packet's harmonic may change, merged in that order. Not validated here (its part is).
    ///
    /// Range: `packet` 0 ..< packets; `harmonic` 1 … 4. Cost: O((harmonic + 1) · sphere segments² + band segments).
    /// Deterministic. - Throws: `MeshError`.
    static func sourceMesh(_ level: PhasePrismLevel, packet: Int, harmonic: Int,
                           detail: PrismSceneDetail) throws(MeshError) -> Mesh {
        let info: PrismPacket = level.packets[packet]
        let centre: Vec3 = Vec3(laneX(info.source, lanes: level.lanes), rowY(0, layers: level.layers),
                                packetZ(packet, packets: level.packets.count))
        var meshes: [Mesh] = []
        meshes.reserveCapacity(max(harmonic, 0) + 2)
        meshes.append(try Mesh.sphere(centre: centre, radius: emitterRadius, segments: detail.sphereSegments))
        if harmonic > 0 {
            for mark in 0..<harmonic {
                let y: Double = centre.y + harmonicMarkRise + harmonicMarkPitch * Double(mark)
                meshes.append(try Mesh.sphere(centre: Vec3(centre.x, y, centre.z), radius: harmonicMarkRadius,
                                              segments: detail.sphereSegments))
            }
        }
        if info.isAdjustable {
            let collar: Mesh = try Mesh.band(inner: collarInner, outer: collarOuter, bottom: -collarHalfHeight,
                                             top: collarHalfHeight, segments: detail.bandSegments)
            meshes.append(collar.translated(by: centre))
        }
        return try Mesh.merged(meshes)
    }

    /// The mesh of packet `packet`'s light: one sphere per facet with a non-zero numerator in `readout`, layers
    /// 1 … L by rows, lanes in order, merged. Not validated here (its part is).
    ///
    /// Range: `readout` the packet's readout at a board setting. Cost: O(lit facets · sphere segments²).
    /// Deterministic. - Throws: `MeshError` (`.invalidInput` from the merge if no facet is lit, which a readout whose
    /// rows sum to 4^k never gives).
    static func lightMesh(_ level: PhasePrismLevel, packet: Int, readout: OpticsReadout,
                          detail: PrismSceneDetail) throws(MeshError) -> Mesh {
        var beads: [Mesh] = []
        for layer in 1...max(level.layers, 1) {
            for lane in 0..<level.lanes {
                let numerator: Int = readout.numerator(layer: layer, lane: lane)
                guard numerator > 0 else { continue }
                beads.append(try Mesh.sphere(centre: facetCentre(level, layer: layer, lane: lane, packet: packet),
                                             radius: lightRadius(numerator: numerator, layer: layer),
                                             segments: detail.sphereSegments))
            }
        }
        return try Mesh.merged(beads)
    }

    /// The mesh of every target ring, packet order then bead order, merged. Not validated here (its part is).
    ///
    /// Range: a checked level (1 … 24 beads). Cost: O(beads · band segments). Deterministic. - Throws: `MeshError`.
    static func ringsMesh(_ level: PhasePrismLevel, detail: PrismSceneDetail) throws(MeshError) -> Mesh {
        let ring: Mesh = try Mesh.band(inner: ringInner, outer: ringOuter, bottom: -ringHalfHeight,
                                       top: ringHalfHeight, segments: detail.bandSegments)
        var rings: [Mesh] = []
        for packet in 0..<level.packets.count {
            for bead in level.packets[packet].beads {
                rings.append(ring.translated(by: facetCentre(level, layer: bead.layer, lane: bead.lane,
                                                             packet: packet)))
            }
        }
        return try Mesh.merged(rings)
    }

    /// The mesh of every trap's cage, trap order, four bars each (x − 0.22, z − d), (x + 0.22, z − d),
    /// (x + 0.22, z + d), (x − 0.22, z + d) with d = 0.44 (P − 1) ÷ 2 + 0.22, merged. Not validated here (its part is).
    ///
    /// Range: a checked level with at least one trap. Cost: O(traps · capsule segments²). Deterministic.
    /// - Throws: `MeshError` (`.invalidInput` from the merge for a level without traps).
    static func cagesMesh(_ level: PhasePrismLevel, detail: PrismSceneDetail) throws(MeshError) -> Mesh {
        let depth: Double = packetPitch * Double(level.packets.count - 1) / 2 + barOffset
        let corners: [(dx: Double, dz: Double)] = [(-barOffset, -depth), (barOffset, -depth), (barOffset, depth),
                                                   (-barOffset, depth)]
        var bars: [Mesh] = []
        bars.reserveCapacity(4 * level.traps.count)
        for trap in level.traps {
            let x: Double = laneX(trap.lane, lanes: level.lanes)
            let y: Double = rowY(trap.layer, layers: level.layers)
            for corner in corners {
                let bottom: Vec3 = Vec3(x + corner.dx, y - barHalfLength, corner.dz)
                let top: Vec3 = Vec3(x + corner.dx, y + barHalfLength, corner.dz)
                bars.append(try Mesh.capsule(from: bottom, to: top, radius: barRadius,
                                             segments: detail.capsuleSegments))
            }
        }
        return try Mesh.merged(bars)
    }

    // MARK: Parts

    /// The colour role of a part kind (one per kind). Cost: O(1). Deterministic.
    static func role(_ kind: PrismPartKind) -> PrismColorRole {
        switch kind {
        case .frame: return .frame
        case .chamber: return .chamber
        case .source: return .source
        case .light: return .light
        case .rings: return .rings
        case .cages: return .cages
        }
    }

    /// The part `kind` with index `index` whose mesh `make` builds, validated closed under the name
    /// "<kind> <index>".
    ///
    /// Cost: the build plus one validation pass. Deterministic when `make` is.
    /// - Throws: `.mesh(part: "<kind> <index>", …)`.
    static func part(_ kind: PrismPartKind, index: Int,
                     _ make: () throws(MeshError) -> Mesh) throws(PhasePrismSceneError) -> PrismScenePart {
        let name: String = "\(kind.rawValue) \(index)"
        let mesh: Mesh = try SceneMeshBuild.closed(name, as: PhasePrismSceneError.self, make)
        return PrismScenePart(kind: kind, index: index, role: role(kind), mesh: mesh)
    }

    /// The frame part (index 0). Cost: as `frameMesh` plus one validation. Deterministic.
    /// - Throws: `.mesh(part: "frame 0", …)`.
    static func framePart(_ level: PhasePrismLevel,
                          detail: PrismSceneDetail) throws(PhasePrismSceneError) -> PrismScenePart {
        try part(.frame, index: 0) { () throws(MeshError) -> Mesh in
            try frameMesh(level, detail: detail)
        }
    }

    /// The part of chamber `index` showing `dial`. Cost: as `chamberMesh` plus one validation. Deterministic.
    /// - Throws: `.mesh(part: "chamber <index>", …)`.
    static func chamberPart(_ level: PhasePrismLevel, chamber index: Int, dial: Int,
                            detail: PrismSceneDetail) throws(PhasePrismSceneError) -> PrismScenePart {
        try part(.chamber, index: index) { () throws(MeshError) -> Mesh in
            try chamberMesh(level, chamber: index, dial: dial, detail: detail)
        }
    }

    /// The source part of `packet` showing `harmonic`. Cost: as `sourceMesh` plus one validation. Deterministic.
    /// - Throws: `.mesh(part: "source <packet>", …)`.
    static func sourcePart(_ level: PhasePrismLevel, packet: Int, harmonic: Int,
                           detail: PrismSceneDetail) throws(PhasePrismSceneError) -> PrismScenePart {
        try part(.source, index: packet) { () throws(MeshError) -> Mesh in
            try sourceMesh(level, packet: packet, harmonic: harmonic, detail: detail)
        }
    }

    /// The light part of `packet` for its `readout`. Cost: as `lightMesh` plus one validation. Deterministic.
    /// - Throws: `.mesh(part: "light <packet>", …)`.
    static func lightPart(_ level: PhasePrismLevel, packet: Int, readout: OpticsReadout,
                          detail: PrismSceneDetail) throws(PhasePrismSceneError) -> PrismScenePart {
        try part(.light, index: packet) { () throws(MeshError) -> Mesh in
            try lightMesh(level, packet: packet, readout: readout, detail: detail)
        }
    }

    /// The rings part (index 0). Cost: as `ringsMesh` plus one validation. Deterministic.
    /// - Throws: `.mesh(part: "rings 0", …)`.
    static func ringsPart(_ level: PhasePrismLevel,
                          detail: PrismSceneDetail) throws(PhasePrismSceneError) -> PrismScenePart {
        try part(.rings, index: 0) { () throws(MeshError) -> Mesh in
            try ringsMesh(level, detail: detail)
        }
    }

    /// The cages part (index 0), or nil when the level has no trap. Cost: as `cagesMesh` plus one validation.
    /// Deterministic. - Throws: `.mesh(part: "cages 0", …)`.
    static func cagesPart(_ level: PhasePrismLevel,
                          detail: PrismSceneDetail) throws(PhasePrismSceneError) -> PrismScenePart? {
        guard !level.traps.isEmpty else { return nil }
        return try part(.cages, index: 0) { () throws(MeshError) -> Mesh in
            try cagesMesh(level, detail: detail)
        }
    }

    // MARK: Records

    /// One readout per packet at `setting` (`PhasePrismCrystal.readout`). Cost: O(packets · layers · (lanes +
    /// chambers)). Deterministic.
    static func readouts(_ level: PhasePrismLevel, setting: PrismSetting) -> [OpticsReadout] {
        var result: [OpticsReadout] = []
        result.reserveCapacity(level.packets.count)
        for packet in 0..<level.packets.count {
            result.append(PhasePrismCrystal.readout(level, setting, packet: packet))
        }
        return result
    }

    /// One record per chamber: its dial and `seenPhase` per packet. Cost: O(chambers · packets). Deterministic.
    static func chamberRecords(_ level: PhasePrismLevel, setting: PrismSetting) -> [PrismChamberRecord] {
        var records: [PrismChamberRecord] = []
        records.reserveCapacity(level.chambers.count)
        for chamber in 0..<level.chambers.count {
            var seen: [Int] = []
            seen.reserveCapacity(level.packets.count)
            for packet in 0..<level.packets.count {
                seen.append(PhasePrismCrystal.seenPhase(level, setting, chamber: chamber, packet: packet))
            }
            records.append(PrismChamberRecord(chamber: chamber, dial: setting.phases[chamber], seen: seen))
        }
        return records
    }

    /// One record per packet: its harmonic and every numerator, layers × lanes row-major. Cost: O(packets · facets).
    /// Deterministic.
    static func lightRecords(_ level: PhasePrismLevel, setting: PrismSetting,
                             readouts: [OpticsReadout]) -> [PrismLightRecord] {
        var records: [PrismLightRecord] = []
        records.reserveCapacity(level.packets.count)
        for packet in 0..<level.packets.count {
            var numerators: [Int] = []
            numerators.reserveCapacity(level.layers * level.lanes)
            for layer in 1...max(level.layers, 1) {
                for lane in 0..<level.lanes {
                    numerators.append(readouts[packet].numerator(layer: layer, lane: lane))
                }
            }
            records.append(PrismLightRecord(packet: packet, harmonic: setting.harmonics[packet],
                                            numerators: numerators))
        }
        return records
    }

    /// One record per target bead, packet order then bead order; full iff the numerator is 4^layer. Cost: O(beads).
    /// Deterministic.
    static func ringRecords(_ level: PhasePrismLevel, readouts: [OpticsReadout]) -> [PrismRingRecord] {
        var records: [PrismRingRecord] = []
        for packet in 0..<level.packets.count {
            for bead in level.packets[packet].beads {
                let numerator: Int = readouts[packet].numerator(layer: bead.layer, lane: bead.lane)
                let full: Bool = numerator == readouts[packet].denominator(layer: bead.layer)
                records.append(PrismRingRecord(packet: packet, layer: bead.layer, lane: bead.lane,
                                               numerator: numerator, full: full))
            }
        }
        return records
    }

    /// One record per trap: lit iff some packet's numerator there is above 0, `packet` the lowest such (−1 when
    /// dark). Cost: O(traps · packets). Deterministic.
    static func cageRecords(_ level: PhasePrismLevel, readouts: [OpticsReadout]) -> [PrismCageRecord] {
        var records: [PrismCageRecord] = []
        records.reserveCapacity(level.traps.count)
        for trap in 0..<level.traps.count {
            let facet: PrismFacet = level.traps[trap]
            var first: Int = -1
            for packet in 0..<readouts.count
            where readouts[packet].numerator(layer: facet.layer, lane: facet.lane) > 0 {
                first = packet
                break
            }
            records.append(PrismCageRecord(trap: trap, layer: facet.layer, lane: facet.lane, lit: first >= 0,
                                           packet: first))
        }
        return records
    }

    // MARK: Digest

    /// `values` as decimal integers joined by ",". Cost: O(count). Deterministic.
    static func joined(_ values: [Int]) -> String {
        var texts: [String] = []
        texts.reserveCapacity(values.count)
        for value in values { texts.append(String(value)) }
        return texts.joined(separator: ",")
    }

    /// The records of one part for the digest (see `PrismSceneSnapshot.digest`). Cost: O(records of the part).
    /// Deterministic.
    static func digestRecords(_ part: PrismScenePart, setting: PrismSetting, chambers: [PrismChamberRecord],
                              lights: [PrismLightRecord], rings: [PrismRingRecord],
                              cages: [PrismCageRecord]) -> [Int] {
        var values: [Int] = []
        switch part.kind {
        case .frame:
            break
        case .chamber:
            if part.index >= 0, part.index < chambers.count {
                let record: PrismChamberRecord = chambers[part.index]
                values.append(record.chamber)
                values.append(record.dial)
                values.append(contentsOf: record.seen)
            }
        case .source:
            if part.index >= 0, part.index < setting.harmonics.count {
                values.append(part.index)
                values.append(setting.harmonics[part.index])
            }
        case .light:
            if part.index >= 0, part.index < lights.count {
                let record: PrismLightRecord = lights[part.index]
                values.append(record.packet)
                values.append(record.harmonic)
                values.append(contentsOf: record.numerators)
            }
        case .rings:
            for record in rings {
                values.append(record.packet)
                values.append(record.layer)
                values.append(record.lane)
                values.append(record.numerator)
                values.append(record.full ? 1 : 0)
            }
        case .cages:
            for record in cages {
                values.append(record.trap)
                values.append(record.layer)
                values.append(record.lane)
                values.append(record.lit ? 1 : 0)
                values.append(record.packet)
            }
        }
        return values
    }

    /// The scene digest of research D4 (see `PrismSceneSnapshot.digest`). Cost: O(Σ mesh vertices) for the mesh
    /// digests. Deterministic.
    static func digest(tier: Int, detailTier: Int, parts: [PrismScenePart], setting: PrismSetting,
                       chambers: [PrismChamberRecord], lights: [PrismLightRecord], rings: [PrismRingRecord],
                       cages: [PrismCageRecord], judgement: String) -> String {
        var text: String = "pp-scene 1\n\(tier) \(detailTier)\n"
        for part in parts {
            let values: [Int] = digestRecords(part, setting: setting, chambers: chambers, lights: lights,
                                              rings: rings, cages: cages)
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest) " + joined(values) + "\n"
        }
        text += "judgement \(judgement)\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }
}

/// A per-level cache of scene parts (research D7, FR-R03G0804-010): the frame, rings and cages parts once per detail
/// row; each chamber part once per (row, chamber, dial); each source part once per (row, packet, harmonic). The light
/// parts are built for every snapshot (they depend on the whole setting) and the records are read from the crystal
/// per snapshot, so a dial step rebuilds only the chamber of a (chamber, dial) not seen before, a harmonic step only
/// the source of a (packet, harmonic) not seen before, and the light parts.
///
/// Range: one level, fixed at `init`. Cost: memory of at most 4 level part sets plus at most chambers × 4 chamber
/// parts and packets × 4 source parts per row. Deterministic: every snapshot equals
/// `PhasePrismSceneCompiler.compile` for the same inputs, bit for bit.
public struct PrismSceneCache: Sendable {
    /// The setting-independent parts of one detail row.
    struct LevelEntry: Sendable {
        /// The frame part.
        let frame: PrismScenePart
        /// The rings part.
        let rings: PrismScenePart
        /// The cages part, nil when the level has no trap.
        let cages: PrismScenePart?
    }

    /// The key of one cached chamber part.
    struct ChamberKey: Hashable, Sendable {
        /// The detail row, 0 … 3.
        let row: Int
        /// The chamber index.
        let chamber: Int
        /// The dial the chamber shows.
        let dial: Int
    }

    /// The key of one cached source part.
    struct SourceKey: Hashable, Sendable {
        /// The detail row, 0 … 3.
        let row: Int
        /// The packet index.
        let packet: Int
        /// The harmonic the source shows.
        let harmonic: Int
    }

    /// The cached level.
    let level: PhasePrismLevel
    /// The cached level's fingerprint.
    let fingerprint: String
    /// The setting-independent parts per detail row.
    var levelParts: [Int: LevelEntry] = [:]
    /// The chamber parts per (row, chamber, dial).
    var chamberParts: [ChamberKey: PrismScenePart] = [:]
    /// The source parts per (row, packet, harmonic).
    var sourceParts: [SourceKey: PrismScenePart] = [:]

    /// How many times the setting-independent parts of a detail row were built (once per row used). Cost: O(1).
    public private(set) var levelBuilds: Int = 0
    /// How many chamber parts were built (once per (row, chamber, dial) used). Cost: O(1).
    public private(set) var chamberBuilds: Int = 0
    /// How many source parts were built (once per (row, packet, harmonic) used). Cost: O(1).
    public private(set) var sourceBuilds: Int = 0
    /// How many light parts were built (one per packet per snapshot and detail row tried). Cost: O(1).
    public private(set) var lightBuilds: Int = 0

    /// An empty cache for `level` holding its fingerprint. Cost: O(level size) for the fingerprint. Deterministic.
    public init(level: PhasePrismLevel) {
        self.level = level
        self.fingerprint = level.fingerprint
    }

    /// The scene at `setting` and quality `tier`, reusing cached parts.
    ///
    /// Range, refusals and determinism as `PhasePrismSceneCompiler.compile`; the result equals it. Cost: the light
    /// parts, the parts of a row, (chamber, dial) or (packet, harmonic) not seen before, the readouts, the records,
    /// the bounds pass and one batch plan per row tried. - Throws: as `PhasePrismSceneCompiler.compile`.
    public mutating func snapshot(setting: PrismSetting,
                                  tier: Int) throws(PhasePrismSceneError) -> PrismSceneSnapshot {
        try PhasePrismSceneCompiler.validate(level, setting: setting, tier: tier)
        let budget: FamilyBudget
        do throws(BatchPlanError) {
            budget = try FamilyBudget.round3(PhasePrismSceneCompiler.family, tier: tier)
        } catch {
            throw .tier(tier)
        }
        return try planned(setting: setting, tier: tier, budget: budget)
    }

    /// The scene planned against an explicit `budget` (the fallback and refusal tests).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    mutating func snapshot(setting: PrismSetting, tier: Int,
                           budget: FamilyBudget) throws(PhasePrismSceneError) -> PrismSceneSnapshot {
        try PhasePrismSceneCompiler.validate(level, setting: setting, tier: tier)
        return try planned(setting: setting, tier: tier, budget: budget)
    }

    /// The parts of validated inputs, planned row by row from `tier` until one fits `budget`.
    ///
    /// Cost: as `snapshot`. Deterministic. - Throws: `.mesh` from a builder or a plan error other than over-budget;
    /// `.budget` when row 3 does not fit.
    mutating func planned(setting: PrismSetting, tier: Int,
                          budget: FamilyBudget) throws(PhasePrismSceneError) -> PrismSceneSnapshot {
        let readouts: [OpticsReadout] = PhasePrismSceneCompiler.readouts(level, setting: setting)
        let chambers: [PrismChamberRecord] = PhasePrismSceneCompiler.chamberRecords(level, setting: setting)
        let lights: [PrismLightRecord] = PhasePrismSceneCompiler.lightRecords(level, setting: setting,
                                                                               readouts: readouts)
        let rings: [PrismRingRecord] = PhasePrismSceneCompiler.ringRecords(level, readouts: readouts)
        let cages: [PrismCageRecord] = PhasePrismSceneCompiler.cageRecords(level, readouts: readouts)
        let judgement: String = PhasePrismCrystal.judge(level, setting).canonicalText
        let fitted: (row: Int, parts: [PrismScenePart], plan: BatchPlan) = try SceneRowPlan.firstFitting(
            from: tier, rowCount: PrismSceneDetail.table.count, budget: budget,
            as: PhasePrismSceneError.self, mesh: { (part: PrismScenePart) -> Mesh in part.mesh }
        ) { (row: Int) throws(PhasePrismSceneError) -> [PrismScenePart] in
            try rowParts(row: row, setting: setting, readouts: readouts)
        }
        var meshes: [Mesh] = []
        meshes.reserveCapacity(fitted.parts.count)
        for part in fitted.parts { meshes.append(part.mesh) }
        let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
        return PrismSceneSnapshot(levelFingerprint: fingerprint, setting: setting, tier: tier,
                                  detailTier: fitted.row, parts: fitted.parts, chambers: chambers, lights: lights,
                                  rings: rings, cages: cages, judgement: judgement,
                                  vertexCount: fitted.plan.vertexCount, drawCalls: fitted.plan.drawCalls,
                                  boundsCentre: sphere.centre, boundsRadius: sphere.radius)
    }

    /// Every part of detail row `row` in scene order: frame, chambers, sources, lights, rings, cages (when present).
    ///
    /// Cost: the light parts plus any part of the row not cached yet. Deterministic. - Throws: `.mesh` from a builder.
    mutating func rowParts(row: Int, setting: PrismSetting,
                           readouts: [OpticsReadout]) throws(PhasePrismSceneError) -> [PrismScenePart] {
        let detail: PrismSceneDetail = PrismSceneDetail.table[row]
        let fixed: LevelEntry = try levelEntry(detail)
        var parts: [PrismScenePart] = []
        parts.reserveCapacity(level.chambers.count + 2 * level.packets.count + 3)
        parts.append(fixed.frame)
        for chamber in 0..<level.chambers.count {
            parts.append(try chamberEntry(chamber: chamber, dial: setting.phases[chamber], detail: detail))
        }
        for packet in 0..<level.packets.count {
            parts.append(try sourceEntry(packet: packet, harmonic: setting.harmonics[packet], detail: detail))
        }
        for packet in 0..<level.packets.count {
            parts.append(try PhasePrismSceneCompiler.lightPart(level, packet: packet, readout: readouts[packet],
                                                               detail: detail))
            lightBuilds += 1
        }
        parts.append(fixed.rings)
        if let cagesPart = fixed.cages { parts.append(cagesPart) }
        return parts
    }

    /// The cached or newly built part of `chamber` showing `dial` on `detail`'s row.
    ///
    /// Cost: a build only the first time the (row, chamber, dial) is used. Deterministic.
    /// - Throws: `.mesh` from the chamber builder.
    mutating func chamberEntry(chamber: Int, dial: Int,
                               detail: PrismSceneDetail) throws(PhasePrismSceneError) -> PrismScenePart {
        let key: ChamberKey = ChamberKey(row: detail.tier, chamber: chamber, dial: dial)
        if let part = chamberParts[key] { return part }
        let part: PrismScenePart = try PhasePrismSceneCompiler.chamberPart(level, chamber: chamber, dial: dial,
                                                                           detail: detail)
        chamberParts[key] = part
        chamberBuilds += 1
        return part
    }

    /// The cached or newly built source part of `packet` showing `harmonic` on `detail`'s row.
    ///
    /// Cost: a build only the first time the (row, packet, harmonic) is used. Deterministic.
    /// - Throws: `.mesh` from the source builder.
    mutating func sourceEntry(packet: Int, harmonic: Int,
                              detail: PrismSceneDetail) throws(PhasePrismSceneError) -> PrismScenePart {
        let key: SourceKey = SourceKey(row: detail.tier, packet: packet, harmonic: harmonic)
        if let part = sourceParts[key] { return part }
        let part: PrismScenePart = try PhasePrismSceneCompiler.sourcePart(level, packet: packet, harmonic: harmonic,
                                                                          detail: detail)
        sourceParts[key] = part
        sourceBuilds += 1
        return part
    }

    /// The cached or newly built setting-independent parts of `detail`'s row: frame, rings and cages.
    ///
    /// Cost: a build only the first time a row is used. Deterministic. - Throws: `.mesh` from the part builders.
    mutating func levelEntry(_ detail: PrismSceneDetail) throws(PhasePrismSceneError) -> LevelEntry {
        if let entry = levelParts[detail.tier] { return entry }
        let frame: PrismScenePart = try PhasePrismSceneCompiler.framePart(level, detail: detail)
        let rings: PrismScenePart = try PhasePrismSceneCompiler.ringsPart(level, detail: detail)
        let cages: PrismScenePart? = try PhasePrismSceneCompiler.cagesPart(level, detail: detail)
        let entry: LevelEntry = LevelEntry(frame: frame, rings: rings, cages: cages)
        levelParts[detail.tier] = entry
        levelBuilds += 1
        return entry
    }
}
