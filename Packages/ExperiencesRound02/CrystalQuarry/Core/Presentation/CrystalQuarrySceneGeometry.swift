// CrystalQuarrySceneGeometry — feature 533 (R02-G24-03) T-R02G2403-003 (FR-R02G2403-001, 002, 003, 006, 010;
// SC-R02G2403-001, 003; clarifications Q1–Q3, Q5; research R1, R3–R10, R14, R15). The slab of Crystal Quarry, built
// from a snapshot only. The lattice is a vertical cross-section in the plane y = 0 (x right, z up, rows downward),
// extruded in depth into a block y −0.2 … 0.2 whose front face (y = −0.2) faces the camera. One fit rule per level
// (clarification Q1, research R1): with s = min(1.9 / W, 1.5 / H), cell (c, r) has its front-face centre at
// ((c + 0.5 − W/2)·s, −0.2, 0.1 + (H − r − 0.5)·s), so the slab spans at most x −0.95 … 0.95, z 0.1 … 1.6 and nothing
// a player does changes the scale. A lifted piece is raised 0.05 as a ghost while the play is not committed and
// 0.45 · f after a commit (f the snapshot's lift fraction, 0 … 1). Nothing here is consulted by the rules, nothing is
// re-judged (pieces, lifts, exposure, support, energy and the failure are the report's integers) and nothing depends
// on the presentation time.
//
// Draw order (research R4): the board mesh is drawn in painter's order with depth testing off and no face culling (the
// window surface of the shared renderer has no depth buffer), in the order of the elements (``CrystalQuarryElement``):
//    backdrop — one quad perpendicular to the view axis at ``CrystalQuarrySceneGeometry/backdropDistance`` from the
//      eye, filling the view for aspects 0.25 … 4 (the still vertical gradient quarry low → quarry high is the
//      shader's, per fragment);
//    floor — the quarry floor plate x −1.05 … 1.05, y −0.32 … 0.32, top at z = 0.1 (floor), sides down to z = 0
//      (floor edge);
//    groove — after a commit, one groove floor per fracture edge at the back of the block (y = 0.199), 2 · 0.02·s
//      wide, so the parted pieces' insets show it;
//    then the remaining (not lifted) pieces cell by cell (``cellOrder(width:height:)``: rows H − 1 up to 0; within a
//    row from the outer columns toward the column under the eye, ties west first), each cell with, in this order:
//      side — its side faces toward another piece (east and west), from the bevel's back edge to y = 0.2;
//      top — its top face where the cell above is off the lattice, in another piece after a commit or in a lifted
//        piece;
//      bevel — at the bevelled tiers a bevel of 0.06·s in `tier.bevelSegments` segments on every front edge on a
//        piece boundary (another piece, a lifted piece or off the lattice), mitred where two bevels meet;
//      front — the front face inside the bevels, flat at y = −0.2 (the whole cell at `level-2`);
//      chunkEdge — every chunk-edge line (0.012·s wide) whose later-drawn cell this is;
//      fracture — every fracture line (a straight quad 0.15·s wide; the zigzag of amplitude 0.06·s and period 0.25·s
//        is cut by the shader from a_uv.y) whose later-drawn cell this is;
//    seam — every seam between two remaining nodes, a ribbon 0.05·s wide 0.004 in front of the face between node
//      centres (critical seams with a molten-rose core 0.015·s wide);
//    gem — every node in a remaining piece, 0.006 in front: a six-pointed star of 0.32·s (target; a facet overlay when
//      exposed), a disc of 0.2·s in a ring 0.24 … 0.3·s (critical) or a disc of 0.14·s (plain);
//    plane — every plane of the level as a line 0.02·s wide on the front face clipped to the slab rectangle (the
//      selected one solid and 0.035·s wide);
//    liftOutline (failure) — on a failed play the broken outline of the piece the failure names (energy: the split
//      piece; collapse: the unsupported piece, with a cross);
//    then the lifted pieces ordered by their lowest row from H − 1 up (ties by name), each with its cells (side, top
//    and, raised, the bottom, bevel, front), its own chunk-edge and fracture lines, the seams that touch it, its gems
//    and its lift outline (dashed while planning, solid after the commit);
//    sparkle — one group: `tier.sparkle` hashed points on the exposed gems and seams;
//    dust — one group: `tier.dust` hashed motes in the fracture grooves and below the lifted pieces, never in the
//      outer tenth of the frame;
//    gauge — the plate in the plane y = −0.34 (x −0.95 … 0.95, z −0.36 … 0.0), the energy bar at z = −0.08 (spent and
//      left segments over the level's energy) and its ticks every 10 units and at the segment boundary;
//    pip — the row at z = −0.2: one per target (filled when exposed), a gap, one per remaining non-bedrock piece
//      (filled when supported);
//    actionsBar — `budget` bars at z = −0.3, each 1.9 / budget wide with a fifth as gap, 0.035 tall, lit for the
//      actions left;
//    glow — the glow mesh, drawn last and additively (``glow(_:tier:shells:)``).
// While planning the predicted report is drawn as a ghost: fracture lines in the fracture-ghost material (60 %), lifted
// pieces raised 0.05 with dashed outlines. After a commit every piece is inset 0.02·s along its fracture edges.
//
// Failures (clarification Q3, research R15) are marked only on a failed play (stage `failed`, or `result` after a
// failed commit), never for the predicted failure while planning; the broken mark (+0.5 in a_uv.x) changes the colour
// and the shape carries it too: energy — the failing step's fracture lines and the split piece's outline; gem
// (`cleaved`) — the crossed critical seam and the step's fracture lines; gem (`carried`) — the lifted piece's outline
// and the critical gem; collapse — the unsupported piece's outline with a cross (lift-outline material, broken);
// buried — the buried target's star.
//
// Vertex streams (research R7): a_uv.x = ``CrystalQuarryMaterial/encode(_:value:broken:)``, the material code
// + 0.25 · value (0 … 1, valued materials only: slate and bevel the chunk hash 0 … 0.3; seam and seam core the
// exposure, 1 when the seam is exposed, 0.5 with one end exposed, 0 buried; target, target facet, critical disc,
// critical ring and plain gem 1 when exposed; lift outline 1 solid, 0 dashed; sparkle and dust their phase k / n;
// energy spent and energy left their share of the level's energy) + 0.5 when broken; the shader reads
// code = floor(x + 0.001) and broken when the remainder is at least 0.375.
//   * Solids (floor, floor edge, slate, bevel, bedrock): a_normal the unit surface normal. Slate and bevel: a_uv.y the
//     strata coordinate (z − lift − 0.1) / s (lattice units; strata every 0.08). Bedrock: a_uv.y the hatch coordinate
//     u + v = (x + W·s/2) / s + (z − 0.1) / s (diagonal hatching every 0.12). Floor and floor edge: a_uv.y 0.
//   * Lines (chunk edge, fracture, fracture ghost, seam, seam core, plane line, selected plane, lift outline):
//     a_normal (−1, 0, 0) on one long edge and (1, 0, 0) on the other (the across coordinate); a_uv.y the length
//     coordinate in lattice units (an edge runs 0 … 1, its midpoint at 0.5; a seam or plane from 0 at its first end).
//     A seam (and its core) also carries its fracture proximity 0 … 1 in a_normal.z: 1 where it crosses a fracture
//     edge, falling linearly to 0 at 0.15 lattice units (0.15·s) along the seam (the ribbon is cut at those points).
//   * Flats (groove, gems, sparkle, dust, gauge plate, energy segments, ticks, pips, actions bars): a quad of half
//     (hx, hz) spanning exactly ±hx, ±hz around its centre in its plane; a_normal (u, v, 0) its quad-local
//     coordinate −1 … 1 (a groove's u across its edge); a_uv.y 0. The shader cuts stars, discs, rings, pips and bars
//     out by signed distance.
//   * Backdrop: a_normal its plane offsets (x, y, 0), a_uv.y the height 0 … 1.
//   * Glow mesh: flat bands facing the camera 0.002 in front of their element; a_normal the glowing element's colour,
//     a_uv.x the shell factor 0 … 1 (1 − (k − 1) / shells for shell k), a_uv.y the radial share 0 … 1 (annuli around
//     gems from 0.32·s outward; bands along exposed seams and committed fractures, 0 on the centre line).
// Sparkle, dust and zigzags come from a fixed integer hash, never a random source. Tiers change only the bevels (and so
// the front faces' inner rectangles), the sparkle, the dust and the glow: every element centre is the same at every
// tier. Doubles are used for drawing only. Modelled on `ErosionPainterSceneGeometry` (feature 523).
//
// Feature 534 (R02-G24-04) T-R02G2404-002 (FR-R02G2404-002, 004, 005, 006, 008, 013, 014; SC-R02G2404-003, 004, 006;
// clarifications Q2–Q4; research R6–R9) adds, presentation only and modelled on feature 524:
//   * the player's view orbit (``CrystalQuarryViewOrbit``, carried by the snapshot) and `camera(aspect:orbit:)`: the
//     authored camera frame (eye, look-at point and up direction) is turned rigidly by the pitch about the authored
//     right axis (+x) through the look-at point (positive raises the eye), then by the yaw about the vertical axis (+z)
//     through the look-at point, so the camera always looks at (0, 0, 0.75); the field of view stays the authored one
//     for the aspect and the eye moves along the turned view axis to the larger of the authored distance (≈ 3.31) and
//     the distance at which every corner of the authored box lies inside the view with ``refitMargin`` per side, so
//     everything inside the box (the slab, lifted pieces at their highest, the gauges) keeps a margin of at least 5 %
//     at every orbit within bounds and every aspect 0.4 … 2.5. At the authored orbit it is `camera(aspect:)`, bit for
//     bit;
//   * the drawn eye (``drawnEye(_:)``): the solids emit their far triangles first as seen from the orbit's eye, and the
//     backdrop stands perpendicular to the orbit's view axis, ``backdropDistance`` − the authored eye distance beyond
//     the look-at point, enlarged so it fills the view of every orbit camera for the aspects 0.25 … 4
//     (``backdropFrame(_:)``); at the authored orbit both are R02-G24-03's. The cells keep R02-G24-03's drawing order
//     (``cellOrder(width:height:)``) at every orbit;
//   * the ghost fractures of an accepted preview with a split (``previewFractures(_:)``, clarification Q2): every unit
//     edge the previewed split would add (the divided piece's cells on different sides of the recorded plane), cut
//     into ``previewDashes`` dashes of duty ``previewDuty`` (``previewDashShares()``), each dash a fracture-ghost line
//     ``fractureShare``·s wide ``previewFractureLift`` in front of the face whose a_uv.y runs over the dash's share of
//     the edge (so the shader's zigzag stays in phase): dashed zigzags over the planned ones;
//   * the ghost lifts of an accepted preview (``previewLifts(_:)``, clarification Q3): each `lift` or `unlift`
//     action's piece outlined with the dashed lift outline (value 0), raised ``ghostLift`` for a lift and at rest for
//     an unlift. A refused preview draws nothing ghostly (the refusal is named in words by the presenter);
//   * the inspection ring (FR-R02G2404-005, 013): a `pipHollow` ring of half ``inspectRing``·s ``inspectLift`` in
//     front of the inspected cell's front face at its drawn height.
// The ghosts, then the ring, are drawn right after the lifted pieces (before the sparkle, the dust and the gauges), so
// over every piece, seam, gem, plane and outline. Without a preview and an inspection, at the authored orbit, every
// mesh is R02-G24-03's. The orbit, the preview and the inspection are presentation only: never saved, never read by
// the rules.
//
// Feature 536 (R02-G24-06) T-R02G2406-004 (FR-R02G2406-004; SC-R02G2406-003; clarification Q3; research R3, R4):
// every glow item carries its `CrystalQuarryShellKey` (gem node i, seam i, fracture i), listed in drawing order by
// ``glowKeys(_:)``; `glow` and `glowPart` take optional shell levels, the presenter's eased
// `CrystalQuarryLights.shells`; each shell's a_uv.x is its ring factor times its level, a shell fading out keeps being
// drawn at its element's place in the snapshot (a seam of the level, a fracture edge within the first
// ``glowFractureLimit``) until its level reaches 0, and nil levels give today's mesh bit for bit. The glow items of a
// level stay at most 16 gems, 24 seams and 64 fractures however many shells fade, so the glow budget of research R14
// holds.
//
// Feature 538 (R02-G24-08) T-R02G2408-003 (FR-R02G2408-003; research R4): the tick positions the gauge draws are
// computed by the internal ``gaugeTicks(_:)``, which `gauge(_:_:)` calls, so the golden description
// (`CrystalQuarryGolden`) counts the drawn ticks from the one source; every mesh is unchanged.
import Foundation
import VisualCoreMath
import VisualCoreScenes

/// The material codes of the board mesh (a_uv.x, data-model.md's 30 codes), shared with `CrystalQuarryShaders`
/// (`CrystalQuarryShaderMaterial`), whose GLSL decodes exactly these values.
enum CrystalQuarryMaterial: Int, Sendable, CaseIterable {
    /// 0: the backdrop (the still gradient quarry low … quarry high).
    case backdrop = 0
    /// 1: the quarry floor plate's top.
    case floor = 1
    /// 2: the quarry floor plate's sides.
    case floorEdge = 2
    /// 3: a slate face of a piece (valued: the chunk hash 0 … 0.3, the mix toward slate deep).
    case slate = 3
    /// 4: a bevel of a piece (valued: the chunk hash 0 … 0.3).
    case bevel = 4
    /// 5: a face or bevel of a bedrock chunk (hatched).
    case bedrock = 5
    /// 6: a chunk-edge line.
    case chunkEdge = 6
    /// 7: a fracture line after the commit (broken: the failing step's lines).
    case fracture = 7
    /// 8: a predicted fracture line while planning (60 % brightness).
    case fractureGhost = 8
    /// 9: a groove floor behind a parted fracture (carries the seam glow).
    case groove = 9
    /// 10: a seam ribbon (valued: its exposure; broken: the cleaved seam).
    case seam = 10
    /// 11: a critical seam's molten-rose core (valued: its exposure; broken: the cleaved seam).
    case seamCore = 11
    /// 12: a target's six-pointed star (valued: 1 exposed, filled; 0 hollow; broken: buried or carried).
    case target = 12
    /// 13: a target's facet overlay (drawn when exposed; valued: 1 exposed).
    case targetFacet = 13
    /// 14: a critical gem's disc (valued: 1 exposed).
    case criticalDisc = 14
    /// 15: a critical gem's ring (valued: 1 exposed; broken: carried).
    case criticalRing = 15
    /// 16: a plain gem's disc (valued: 1 exposed).
    case plainGem = 16
    /// 17: a dashed plane line.
    case planeLine = 17
    /// 18: the selected plane's solid line.
    case selectedPlane = 18
    /// 19: a lift outline (valued: 1 solid, 0 dashed; broken: a failure's outline, and the collapse cross).
    case liftOutline = 19
    /// 20: a sparkle point (valued: its phase k / n).
    case sparkle = 20
    /// 21: a dust mote (valued: its phase k / n).
    case dust = 21
    /// 22: the gauge plate.
    case gaugePlate = 22
    /// 23: the energy-spent segment (valued: its share of the level's energy).
    case energySpent = 23
    /// 24: the energy-left segment (valued: its share of the level's energy).
    case energyLeft = 24
    /// 25: an energy tick.
    case tick = 25
    /// 26: a filled pip.
    case pipFilled = 26
    /// 27: a hollow pip.
    case pipHollow = 27
    /// 28: a lit actions bar.
    case actionsLit = 28
    /// 29: an unlit actions bar.
    case actionsUnlit = 29

    /// The scale of a value in a_uv.x: code + 0.25 · value.
    static let valueScale: Double = 0.25
    /// The offset a broken mark adds to a_uv.x.
    static let brokenOffset: Double = 0.5

    /// Whether the material carries a value (see the file header).
    var isValued: Bool {
        switch self {
        case .slate, .bevel, .seam, .seamCore, .target, .targetFacet, .criticalDisc, .criticalRing, .plainGem,
             .liftOutline, .sparkle, .dust, .energySpent, .energyLeft:
            return true
        default:
            return false
        }
    }

    /// Whether the material is drawn as a solid (a unit normal in a_normal).
    var isSolid: Bool {
        switch self {
        case .floor, .floorEdge, .slate, .bevel, .bedrock: return true
        default: return false
        }
    }

    /// Whether the material is a line (a_normal (±1, 0, 0) across, a_uv.y the length coordinate).
    var isLine: Bool {
        switch self {
        case .chunkEdge, .fracture, .fractureGhost, .seam, .seamCore, .planeLine, .selectedPlane, .liftOutline:
            return true
        default:
            return false
        }
    }

    /// The a_uv.x of `material` with `value` (clamped to 0 … 1; non-finite as 0; ignored for a material without a
    /// value) and the broken mark: code + 0.25 · value + 0.5 when broken.
    static func encode(_ material: CrystalQuarryMaterial, value: Double = 0, broken: Bool = false) -> Double {
        var v: Double = value.isFinite ? min(max(value, 0), 1) : 0
        if !material.isValued { v = 0 }
        return Double(material.rawValue) + valueScale * v + (broken ? brokenOffset : 0)
    }

    /// The material, value and broken mark of an a_uv.x as the shader reads it (code = floor(x + 0.001), broken when
    /// the remainder is at least 0.375; the inverse of ``encode(_:value:broken:)``; an unknown code reads as the
    /// backdrop).
    static func decode(_ x: Double) -> (material: CrystalQuarryMaterial, value: Double, broken: Bool) {
        let safe: Double = x.isFinite ? max(x, 0) : 0
        let whole: Double = (safe + 0.001).rounded(.down)
        let fraction: Double = max(safe - whole, 0)
        let broken: Bool = fraction >= 0.375
        let value: Double = min(max((fraction - (broken ? brokenOffset : 0)) / valueScale, 0), 1)
        let material: CrystalQuarryMaterial = CrystalQuarryMaterial(rawValue: Int(whole)) ?? .backdrop
        return (material, material.isValued ? value : 0, broken)
    }

    /// The flat fallback colour of the material with `value` (the unlit renderer), from ``CrystalQuarryPalette``:
    /// slate and bevel mix slate toward slate deep by the chunk hash, a seam lights from 35 % to 100 % by its
    /// exposure, the fracture ghost is fracture at 60 %; the backdrop gives quarry low.
    func colour(value: Double = 0) -> Vec4 {
        typealias P = CrystalQuarryPalette
        typealias G = CrystalQuarrySceneGeometry
        switch self {
        case .backdrop: return P.quarryLow
        case .floor: return P.floor
        case .floorEdge: return P.floorEdge
        case .slate, .bevel: return G.mix(P.slate, P.slateDeep, value)
        case .bedrock: return P.bedrock
        case .chunkEdge: return P.chunkEdge
        case .fracture: return P.fracture
        case .fractureGhost: return G.scaled(P.fracture, G.ghostShare)
        case .groove: return G.mix(P.slateDeep, P.seam, G.buriedShare)
        case .seam: return G.scaled(P.seam, G.buriedShare + (1 - G.buriedShare) * value)
        case .seamCore: return P.moltenRose
        case .target: return P.emerald
        case .targetFacet: return P.emeraldDeep
        case .criticalDisc, .criticalRing: return P.moltenRose
        case .plainGem: return P.plainGem
        case .planeLine: return P.planeLine
        case .selectedPlane: return P.selectedPlane
        case .liftOutline: return P.liftOutline
        case .sparkle: return P.glow
        case .dust: return P.obsidianSheen
        case .gaugePlate: return P.gaugePlate
        case .energySpent: return P.energySpent
        case .energyLeft: return P.energyLeft
        case .tick: return P.tick
        case .pipFilled: return P.pip
        case .pipHollow: return P.tick
        case .actionsLit: return P.actionsLit
        case .actionsUnlit: return P.actionsUnlit
        }
    }
}

/// The kind of a glow shell, which selects its colour (a_normal of the glow mesh).
enum CrystalQuarryGlowKind: Int, Sendable, CaseIterable {
    /// Around a target gem (emerald #2BD98B).
    case target = 0
    /// Around a critical gem (molten rose #FF4F7B).
    case critical = 1
    /// Around a plain gem (plain gem #9FB4C8).
    case plain = 2
    /// Along an exposed seam (seam #8FF5D2).
    case seam = 3
    /// Along a committed fracture (fracture #FFB347).
    case fracture = 4

    /// The shell's colour (also its fallback colour).
    var colour: Vec4 {
        switch self {
        case .target: return CrystalQuarryPalette.emerald
        case .critical: return CrystalQuarryPalette.moltenRose
        case .plain: return CrystalQuarryPalette.plainGem
        case .seam: return CrystalQuarryPalette.seam
        case .fracture: return CrystalQuarryPalette.fracture
        }
    }

    /// The colour the shell carries in a_normal.
    var slot: SIMD3<Double> { SIMD3(colour.x, colour.y, colour.z) }
}

/// The camera of one frame: eye, target, lens and the matrices built from them.
public struct CrystalQuarryCamera: Sendable, Equatable {
    /// The eye position in world units, (0, −3.2, 1.6).
    public let eye: SIMD3<Double>
    /// The point looked at, (0, 0, 0.75).
    public let target: SIMD3<Double>
    /// The vertical field of view in radians (fitted to the authored box at `aspect`).
    public let fovY: Double
    /// The width-to-height ratio used (sanitised to 0.1 … 10; 1 when not finite and positive).
    public let aspect: Double
    /// The near plane distance.
    public let near: Double
    /// The far plane distance.
    public let far: Double
    /// The view matrix (+z up).
    public let view: Mat4
    /// The projection matrix.
    public let projection: Mat4
    /// projection · view (upload with `.floats`).
    public let viewProjection: Mat4
}

/// One drawn element of the scene with its place in the drawing order (research R4).
public struct CrystalQuarryElement: Sendable, Equatable {
    /// The kind of an element (data-model.md's 19 kinds; the drawing order is the file header's, not the raw values).
    public enum Kind: Int, Sendable, CaseIterable {
        /// The backdrop.
        case backdrop = 0
        /// The quarry floor.
        case floor = 1
        /// A cell's front face inside its bevels.
        case front = 2
        /// A cell's top face (and, for a raised lifted cell, its bottom face).
        case top = 3
        /// A cell's side faces toward another piece.
        case side = 4
        /// A cell's bevels.
        case bevel = 5
        /// A chunk-edge line (`item` its index in the snapshot's `chunkEdges`).
        case chunkEdge = 6
        /// A fracture line (`item` its index in the snapshot's `fractureEdges`).
        case fracture = 7
        /// A groove floor behind a parted fracture (`item` its index in `fractureEdges`).
        case groove = 8
        /// A seam (`item` the seam index).
        case seam = 9
        /// A gem (`item` the node index).
        case gem = 10
        /// A plane line (`item` the plane index in the level's planes).
        case plane = 11
        /// An outline (`item` 0 a lifted piece's lift outline, 1 a failure's outline of a remaining piece).
        case liftOutline = 12
        /// The sparkle points (one group).
        case sparkle = 13
        /// The dust motes (one group).
        case dust = 14
        /// The gauge: plate, energy segments and ticks.
        case gauge = 15
        /// A pip of the row (`item` its slot).
        case pip = 16
        /// An actions bar (`item` the bar).
        case actionsBar = 17
        /// A glow item of the glow mesh (`item` its glow kind's raw value).
        case glow = 18
    }

    /// The kind.
    public let kind: Kind
    /// The index within its kind, in drawing order.
    public let index: Int
    /// The cell the element is drawn with (a piece's name cell for an outline; nil for elements not drawn with a
    /// cell).
    public let cell: CrystalQuarryCell?
    /// The item the element draws (see ``Kind``; 0 for the single elements).
    public let item: Int
    /// The element's centre in world units.
    public let centre: SIMD3<Double>
    /// Whether the element is drawn with a lifted piece (raised by the lift).
    public let lifted: Bool

    /// An element of the given values.
    public init(kind: Kind, index: Int, cell: CrystalQuarryCell?, item: Int, centre: SIMD3<Double>, lifted: Bool) {
        self.kind = kind
        self.index = index
        self.cell = cell
        self.item = item
        self.centre = centre
        self.lifted = lifted
    }
}

/// A point of the CPU reference (clarification Q5).
public struct CrystalQuarryReferencePoint: Sendable, Equatable {
    /// What the point marks.
    public enum Kind: Int, Sendable, CaseIterable {
        /// A front-face cell centre of the largest chunk (a remaining cell, preferring one no seam crosses and no
        /// gem sits on, nearest the chunk's mean).
        case largestChunk = 0
        /// A gem's centre at its drawn height.
        case gem = 1
        /// A critical gem's ring point, 0.27·s to the right of its centre.
        case criticalRing = 2
        /// The midpoint of the selected plane's line inside the slab.
        case selectedPlane = 3
        /// The midpoint of the first fracture line (on the line at every tier).
        case fracture = 4
        /// A lifted piece's front-face centre (its name cell) at its drawn height.
        case lifted = 5
        /// The gauge plate's left margin, (−0.925, −0.34, −0.08).
        case gaugeMargin = 6
        /// The first actions bar's centre.
        case actionsBar = 7
    }

    /// What the point marks.
    public let kind: Kind
    /// The index within its kind (the node for a gem or ring, the position in the report's `lifted` for a lifted
    /// piece; 0 for the single points).
    public let index: Int
    /// The point in world units.
    public let centre: SIMD3<Double>

    /// A reference point of the given values.
    public init(kind: Kind, index: Int, centre: SIMD3<Double>) {
        self.kind = kind
        self.index = index
        self.centre = centre
    }
}

/// A mesh with one RGBA colour per vertex, for the shared unlit `MeshRenderer` (the fallback path).
public struct CrystalQuarryColouredMesh: Sendable, Equatable {
    /// The mesh.
    public let mesh: Mesh
    /// One colour per vertex of `mesh` (components 0 … 1, alpha 1).
    public let colours: [Vec4]
}

/// Builds the Crystal Quarry slab from a `CrystalQuarrySceneSnapshot`: places, meshes, camera and projection (see the
/// file header).
public enum CrystalQuarrySceneGeometry {
    typealias Snapshot = CrystalQuarrySceneSnapshot
    typealias Cell = CrystalQuarryCell
    typealias Material = CrystalQuarryMaterial

    // MARK: Constants (world units; "· s" sizes are shares of the fit scale)

    /// The width every lattice fits (clarification Q1).
    public static let slabWidth: Double = 1.9
    /// The height every lattice fits.
    public static let slabHeight: Double = 1.5
    /// The eye.
    public static let eye: SIMD3<Double> = SIMD3(0, -3.2, 1.6)
    /// The point looked at.
    public static let lookAt: SIMD3<Double> = SIMD3(0, 0, 0.75)
    /// The box the camera holds and every board vertex but the backdrop's lies in: lower corner.
    public static let boxLow: SIMD3<Double> = SIMD3(-1.05, -0.36, -0.38)
    /// The box the camera holds: upper corner (the slab top 1.6, a lifted piece up to 2.05, sparkle and dust below
    /// 2.1).
    public static let boxHigh: SIMD3<Double> = SIMD3(1.05, 0.32, 2.1)
    /// The aspects the fit is designed for.
    public static let aspectRange: ClosedRange<Double> = 0.4...2.5
    /// The fitting margin per side in view coordinates (above the required 5 %).
    public static let fitMargin: Double = 0.06
    /// The aspects the backdrop fills.
    public static let backdropAspects: ClosedRange<Double> = 0.25...4
    /// The backdrop's distance from the eye along the view axis.
    public static let backdropDistance: Double = 8
    /// The lift of a lifted piece while planning (the ghost).
    public static let ghostLift: Double = 0.05
    /// The lift of a lifted piece after a commit at f = 1.
    public static let fullLift: Double = 0.45
    /// The z of the slab's bottom edge.
    public static let slabBase: Double = 0.1
    /// The y of the front face.
    public static let frontY: Double = -0.2
    /// The y of the block's back face.
    public static let backY: Double = 0.2
    /// The sides of a glow annulus.
    public static let glowSides: Int = 12
    /// The committed fractures that glow at most (the first in the snapshot's order), so the glow stays under 3 000
    /// vertices.
    public static let glowFractureLimit: Int = 64
    /// The farthest the shader may drift a dust mote from its vertex position, in x and z.
    public static let dustDrift: Double = 0.03
    /// A dust mote's half.
    public static let dustHalf: Double = 0.01
    /// A sparkle point's half.
    public static let sparkleHalf: Double = 0.012

    /// The bevel width as a share of s.
    static let bevelShare: Double = 0.06
    /// The inset of a parted piece along its fracture edges as a share of s.
    static let insetShare: Double = 0.02
    /// A chunk-edge line's width as a share of s.
    static let chunkEdgeShare: Double = 0.012
    /// A fracture quad's width as a share of s (the zigzag inside it is the shader's).
    static let fractureShare: Double = 0.15
    /// A seam ribbon's width as a share of s.
    static let seamShare: Double = 0.05
    /// A critical seam core's width as a share of s.
    static let coreShare: Double = 0.015
    /// A plane line's width as a share of s.
    static let planeShare: Double = 0.02
    /// The selected plane line's width as a share of s.
    static let selectedShare: Double = 0.035
    /// A lift outline's width as a share of s.
    static let outlineShare: Double = 0.025
    /// The collapse cross's arm length (each diagonal) as a share of s.
    static let crossShare: Double = 0.7
    /// A target star's radius as a share of s.
    static let targetRadius: Double = 0.32
    /// A critical gem's disc radius as a share of s.
    static let discRadius: Double = 0.2
    /// A critical gem's ring outer radius as a share of s (inner 0.24·s, cut by the shader).
    static let ringRadius: Double = 0.3
    /// The ring point's offset to the right of a critical gem's centre as a share of s.
    static let ringPoint: Double = 0.27
    /// A plain gem's disc radius as a share of s.
    static let plainRadius: Double = 0.14
    /// The offset of a chunk-edge line in front of the face.
    static let chunkEdgeLift: Double = 0.001
    /// The offset of a fracture line in front of the face.
    static let fractureLift: Double = 0.002
    /// The offset of a seam in front of the face.
    static let seamLift: Double = 0.004
    /// The offset of a seam core in front of the face.
    static let coreLift: Double = 0.0045
    /// The offset of a gem in front of the face.
    static let gemLift: Double = 0.006
    /// The offset of a plane line in front of the face.
    static let planeLift: Double = 0.008
    /// The offset of an outline in front of the face.
    static let outlineLift: Double = 0.009
    /// The offset of the collapse cross in front of the face.
    static let crossLift: Double = 0.01
    /// The offset of a dust mote in front of the face.
    static let dustLift: Double = 0.011
    /// The offset of a sparkle point in front of the face.
    static let sparkleLift: Double = 0.012
    /// The y of a groove floor (just inside the back face).
    static let grooveY: Double = 0.199
    /// The fracture ghost's brightness share (60 %).
    static let ghostShare: Double = 0.6
    /// A buried seam's brightness share (35 %).
    static let buriedShare: Double = 0.35
    /// The floor plate's x extent (±).
    static let floorHalfX: Double = 1.05
    /// The floor plate's y extent (±).
    static let floorHalfY: Double = 0.32
    /// The y of the gauge plate.
    static let plateY: Double = -0.34
    /// The y of the gauge's segments, pips and bars (just in front of the plate).
    static let gaugeFrontY: Double = -0.342
    /// The y of the energy ticks.
    static let tickY: Double = -0.343
    /// The gauge plate's left end.
    static let plateLeft: Double = -0.95
    /// The gauge plate's right end.
    static let plateRight: Double = 0.95
    /// The gauge plate's bottom.
    static let plateLow: Double = -0.36
    /// The gauge plate's top.
    static let plateHigh: Double = 0
    /// The energy bar's centre line.
    static let energyZ: Double = -0.08
    /// The energy bar's half height (0.07 tall).
    static let energyHalf: Double = 0.035
    /// The energy segments' left end.
    static let fillStart: Double = -0.9
    /// The energy segments' right end.
    static let fillEnd: Double = 0.9
    /// The energy units between ticks.
    static let tickUnit: Int = 10
    /// A tick's half width.
    static let tickHalfWidth: Double = 0.003
    /// A tick's half height.
    static let tickHalfHeight: Double = 0.05
    /// The x of the reference point on the plate's left margin.
    static let marginX: Double = -0.925
    /// The pip row's centre line.
    static let pipZ: Double = -0.2
    /// The largest pip diameter.
    static let pipDiameter: Double = 0.05
    /// The largest step between pip slots.
    static let pipStep: Double = 0.1
    /// The width the pip row may span.
    static let pipSpan: Double = 1.9
    /// The actions bars' centre line.
    static let actionsZ: Double = -0.3
    /// The actions bars' left end.
    static let actionsStart: Double = -0.95
    /// The actions bars' width in all.
    static let actionsWidth: Double = 1.9
    /// An actions bar's height.
    static let actionsHeight: Double = 0.035
    /// The share of a slot a bar fills (the rest, a fifth, is the gap).
    static let barFill: Double = 0.8
    /// The spread of the sparkle around its anchor (±) as a share of s.
    static let sparkleSpread: Double = 0.3
    /// The spread of the dust around its anchor (±) as a share of s.
    static let dustSpread: Double = 0.25
    /// The largest |x| of a dust mote's centre (keeps the outer tenth of the frame clear).
    static let dustX: Double = 0.8
    /// The lowest z of a dust mote's centre.
    static let dustLow: Double = 0.15
    /// The highest z of a dust mote's centre.
    static let dustHigh: Double = 1.95
    /// The offset of a glow band in front of its element.
    static let glowLift: Double = 0.002
    /// A gem glow's growth per shell as a share of s (shells within 0.32 … 0.5·s).
    static let gemGlowGrowth: Double = 0.09
    /// A seam glow's growth per shell as a share of s.
    static let seamGlowGrowth: Double = 0.04
    /// A fracture glow's growth per shell as a share of s.
    static let fractureGlowGrowth: Double = 0.03
    /// The margin per side in view coordinates an orbiting camera refits the authored box to (feature 534; equal to
    /// ``fitMargin``, so the refit is continuous at the authored orbit).
    public static let refitMargin: Double = 0.06
    /// The dashes each ghost fracture edge is cut into (feature 534).
    public static let previewDashes: Int = 2
    /// The share of each dash's slot a ghost fracture dash fills (feature 534).
    public static let previewDuty: Double = 0.55
    /// How far in front of the face the ghost fractures lie (feature 534; in front of the planned fractures, seams,
    /// gems and plane lines).
    public static let previewFractureLift: Double = 0.0095
    /// The half size of the inspection ring around the inspected cell as a share of s (feature 534).
    public static let inspectRing: Double = 0.56
    /// How far in front of the inspected cell's front face its ring lies (feature 534).
    public static let inspectLift: Double = 0.0105
    /// The aspects whose orbit cameras the orbit backdrop is sized for (feature 534; spans ``backdropAspects``).
    static let orbitBackdropAspects: [Double] = [0.25, 0.4, 0.6, 0.8, 1, 1.25, 1.6, 2, 2.5, 3.2, 4]
    /// The safety factor on the orbit backdrop's size (feature 534).
    static let orbitBackdropSlack: Double = 1.1

    // MARK: Places (the CPU reference)

    /// The fit scale s = min(1.9 / W, 1.5 / H) (W and H at least 1).
    public static func fitScale(width: Int, height: Int) -> Double {
        min(slabWidth / Double(max(width, 1)), slabHeight / Double(max(height, 1)))
    }

    /// Cell `cell`'s front-face centre on a W × H lattice at fit scale `scale`:
    /// ((c + 0.5 − W/2)·s, −0.2, 0.1 + (H − r − 0.5)·s).
    public static func centre(_ cell: CrystalQuarryCell, width: Int, height: Int, scale: Double) -> SIMD3<Double> {
        let x: Double = (Double(cell.column) + 0.5 - Double(width) / 2) * scale
        let z: Double = slabBase + (Double(height) - Double(cell.row) - 0.5) * scale
        return SIMD3(x, frontY, z)
    }

    /// Cell `cell`'s front-face centre in `snapshot`'s level (unlifted).
    static func centre(_ cell: Cell, _ snapshot: Snapshot) -> SIMD3<Double> {
        centre(cell, width: snapshot.level.width, height: snapshot.level.height, scale: snapshot.fitScale)
    }

    /// The lift of every lifted piece: 0.05 while the play is not committed (the ghost), 0.45 · f after a commit (f
    /// clamped to 0 … 1, non-finite as 0).
    public static func lift(_ snapshot: CrystalQuarrySceneSnapshot) -> Double {
        guard snapshot.isCommitted else { return ghostLift }
        let f: Double = snapshot.liftFraction.isFinite ? min(max(snapshot.liftFraction, 0), 1) : 0
        return fullLift * f
    }

    /// The cells of a W × H lattice in drawing order: rows H − 1 … 0 (bottom to top); within a row from the outer
    /// columns toward the column under the eye (descending |c + 0.5 − W/2|), ties west first.
    public static func cellOrder(width: Int, height: Int) -> [CrystalQuarryCell] {
        var columns: [Int] = []
        for column in 0..<max(width, 0) { columns.append(column) }
        let half: Double = Double(width) / 2
        columns.sort { a, b in
            let da: Double = abs(Double(a) + 0.5 - half)
            let db: Double = abs(Double(b) + 0.5 - half)
            return da != db ? da > db : a < b
        }
        var cells: [Cell] = []
        var row: Int = height - 1
        while row >= 0 {
            for column in columns { cells.append(Cell(column: column, row: row)) }
            row -= 1
        }
        return cells
    }

    /// The reference point on the gauge plate's left margin, (−0.925, −0.34, −0.08).
    public static var gaugeMargin: SIMD3<Double> { SIMD3(marginX, plateY, energyZ) }

    /// The width of one actions slot, 1.9 / budget.
    static func actionsSlot(_ snapshot: Snapshot) -> Double {
        actionsWidth / Double(max(snapshot.budget, 1))
    }

    /// The centre of actions bar `index`: (−0.95 + (index + 0.5) · slot, −0.342, −0.3).
    public static func actionsBar(_ index: Int, _ snapshot: CrystalQuarrySceneSnapshot) -> SIMD3<Double> {
        SIMD3(actionsStart + (Double(index) + 0.5) * actionsSlot(snapshot), gaugeFrontY, actionsZ)
    }

    /// The actions bars drawn lit: the actions left, clamped to 0 … budget.
    static func litActions(_ snapshot: Snapshot) -> Int {
        min(max(snapshot.actionsLeft, 0), max(snapshot.budget, 0))
    }

    /// The pips of the row as (slot, filled): one per target node in node order (filled when exposed), a gap, one per
    /// remaining non-bedrock piece in name order (filled when supported); with the slot count.
    static func pips(_ snapshot: Snapshot) -> (pips: [(slot: Int, filled: Bool)], slots: Int) {
        var list: [(slot: Int, filled: Bool)] = []
        var slot: Int = 0
        for (index, node) in snapshot.level.nodes.enumerated() where node.kind == .target {
            list.append((slot, snapshot.isExposed(node: index)))
            slot += 1
        }
        slot += 1
        let chunks: [[Int]] = snapshot.report.chunks
        for name in snapshot.report.pieceNames where !snapshot.isLifted(name) {
            guard chunks.indices.contains(name.row), chunks[name.row].indices.contains(name.column),
                  !snapshot.level.isBedrock(chunk: chunks[name.row][name.column]) else { continue }
            list.append((slot, snapshot.isSupported(name)))
            slot += 1
        }
        return (list, max(slot, 1))
    }

    /// The step between pip slots: min(0.1, 1.9 / slots).
    static func pipSlotStep(_ slots: Int) -> Double {
        min(pipStep, pipSpan / Double(max(slots, 1)))
    }

    /// A pip's diameter: min(0.05, 1.9 / (2 · slots)).
    static func pipSize(_ slots: Int) -> Double {
        min(pipDiameter, pipSpan / (2 * Double(max(slots, 1))))
    }

    /// The centre of pip slot `slot` of `slots` on the row z = −0.2, centred on x = 0.
    static func pipCentre(_ slot: Int, slots: Int) -> SIMD3<Double> {
        SIMD3((Double(slot) - Double(slots - 1) / 2) * pipSlotStep(slots), gaugeFrontY, pipZ)
    }

    /// The CPU reference points (clarification Q5): a front-face cell centre of the largest chunk, every gem centre,
    /// every critical gem's ring point, the midpoint of the selected plane line, the midpoint of the first fracture
    /// line (when there is one), every lifted piece's front-face centre at its drawn height, the gauge plate's left
    /// margin and the first actions bar (when the level has a budget).
    public static func referencePoints(_ snapshot: CrystalQuarrySceneSnapshot) -> [CrystalQuarryReferencePoint] {
        typealias R = CrystalQuarryReferencePoint
        let layout: Layout = Layout(snapshot)
        var points: [R] = []
        if let cell = largestChunkCell(layout) {
            points.append(R(kind: .largestChunk, index: 0, centre: layout.front(cell)))
        }
        for index in snapshot.level.nodes.indices {
            points.append(R(kind: .gem, index: index, centre: layout.gemCentre(index)))
        }
        for (index, node) in snapshot.level.nodes.enumerated() where node.kind == .critical {
            let c: SIMD3<Double> = layout.gemCentre(index)
            points.append(R(kind: .criticalRing, index: index, centre: c + SIMD3(ringPoint * layout.s, 0, 0)))
        }
        if let plane = snapshot.level.planes.firstIndex(of: snapshot.selected) {
            let line: (from: SIMD3<Double>, to: SIMD3<Double>) = planeLine(plane, layout)
            points.append(R(kind: .selectedPlane, index: 0, centre: (line.from + line.to) / 2))
        }
        if !layout.fractureEdges.isEmpty {
            points.append(R(kind: .fracture, index: 0, centre: layout.edgeMidpoint(0, fracture: true)))
        }
        for (index, name) in snapshot.report.lifted.enumerated() {
            points.append(R(kind: .lifted, index: index, centre: layout.front(name)))
        }
        points.append(R(kind: .gaugeMargin, index: 0, centre: gaugeMargin))
        if snapshot.budget > 0 { points.append(R(kind: .actionsBar, index: 0, centre: actionsBar(0, snapshot))) }
        return points
    }

    /// The cell of the largest-chunk reference point: among the chunk's remaining cells the first by (a seam drawn
    /// with the remaining pieces passes within 0.35 lattice units, a node sits on it, squared distance to the chunk's
    /// mean cell, drawing order); a lifted cell of the chunk when every cell is lifted; nil for an empty chunk.
    static func largestChunkCell(_ layout: Layout) -> Cell? {
        let chunk: Int = layout.snapshot.largestChunk
        var cells: [Cell] = []
        var sumU: Double = 0
        var sumV: Double = 0
        for cell in layout.order where layout.chunk(cell) == chunk {
            cells.append(cell)
            sumU += Double(cell.column)
            sumV += Double(cell.row)
        }
        guard !cells.isEmpty else { return nil }
        let meanU: Double = sumU / Double(cells.count)
        let meanV: Double = sumV / Double(cells.count)
        var nodeCells: Set<Cell> = []
        for node in layout.snapshot.level.nodes { nodeCells.insert(node.cell) }
        var segments: [(a: SIMD2<Double>, b: SIMD2<Double>)] = []
        for seam in layout.snapshot.level.seams where layout.seamOwner(seam) == nil {
            let p: Cell = layout.snapshot.level.nodes[seam.a].cell
            let q: Cell = layout.snapshot.level.nodes[seam.b].cell
            segments.append((SIMD2(Double(p.column), Double(p.row)), SIMD2(Double(q.column), Double(q.row))))
        }
        var best: Cell?
        var bestKey: (Int, Int, Double, Int) = (2, 2, Double.infinity, Int.max)
        for (rank, cell) in cells.enumerated() where !layout.isLifted(cell) {
            let point: SIMD2<Double> = SIMD2(Double(cell.column), Double(cell.row))
            var crossed: Int = 0
            for segment in segments where segmentDistance(point, segment.a, segment.b) < 0.35 { crossed = 1 }
            let du: Double = Double(cell.column) - meanU
            let dv: Double = Double(cell.row) - meanV
            let key: (Int, Int, Double, Int) = (crossed, nodeCells.contains(cell) ? 1 : 0, du * du + dv * dv, rank)
            if key < bestKey {
                bestKey = key
                best = cell
            }
        }
        return best ?? cells.first
    }

    /// The distance from `p` to the segment `a` … `b` (2D).
    static func segmentDistance(_ p: SIMD2<Double>, _ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double {
        let d: SIMD2<Double> = b - a
        let size: Double = d.x * d.x + d.y * d.y
        let t: Double = size > 0 ? min(max(((p.x - a.x) * d.x + (p.y - a.y) * d.y) / size, 0), 1) : 0
        let e: SIMD2<Double> = p - (a + d * t)
        return (e.x * e.x + e.y * e.y).squareRoot()
    }

    /// The ends of plane `index`'s line on the front face (0.008 in front), clipped to the slab rectangle (in lattice
    /// coordinates u, v with cell (c, r)'s centre at (c, r): horizontal v = k − 0.5, vertical u = k − 0.5, rising
    /// u + v = k − 0.5, falling u − v = k − 0.5, within u −0.5 … W − 0.5 and v −0.5 … H − 0.5).
    static func planeLine(_ index: Int, _ layout: Layout) -> (from: SIMD3<Double>, to: SIMD3<Double>) {
        let w: Double = Double(layout.width)
        let h: Double = Double(layout.height)
        guard layout.snapshot.level.planes.indices.contains(index) else {
            return (layout.lattice(0, 0, y: frontY - planeLift), layout.lattice(0, 0, y: frontY - planeLift))
        }
        let plane: CrystalQuarryPlane = layout.snapshot.level.planes[index]
        let k: Double = Double(plane.offset)
        var a: SIMD2<Double>
        var b: SIMD2<Double>
        switch plane.direction {
        case .horizontal:
            a = SIMD2(-0.5, k - 0.5)
            b = SIMD2(w - 0.5, k - 0.5)
        case .vertical:
            a = SIMD2(k - 0.5, -0.5)
            b = SIMD2(k - 0.5, h - 0.5)
        case .rising:
            let low: Double = max(-0.5, k - h)
            let high: Double = max(min(w - 0.5, k), low)
            a = SIMD2(low, k - 0.5 - low)
            b = SIMD2(high, k - 0.5 - high)
        case .falling:
            let low: Double = max(-0.5, k - 1)
            let high: Double = max(min(w - 0.5, k - 1 + h), low)
            a = SIMD2(low, low - k + 0.5)
            b = SIMD2(high, high - k + 0.5)
        }
        a = SIMD2(min(max(a.x, -0.5), w - 0.5), min(max(a.y, -0.5), h - 0.5))
        b = SIMD2(min(max(b.x, -0.5), w - 0.5), min(max(b.y, -0.5), h - 0.5))
        return (layout.lattice(a.x, a.y, y: frontY - planeLift), layout.lattice(b.x, b.y, y: frontY - planeLift))
    }

    // MARK: Hash and decoration

    /// The fixed integer hash of (`a`, `b`) as a value in 0 ..< 1 (never a random source).
    static func hash(_ a: Int, _ b: Int) -> Double {
        var x: UInt64 = (UInt64(bitPattern: Int64(a)) &* 0x9E37_79B9_7F4A_7C15)
            ^ (UInt64(bitPattern: Int64(b)) &* 0xC2B2_AE3D_27D4_EB4F)
        x ^= x >> 33
        x = x &* 0xFF51_AFD7_ED55_8CCD
        x ^= x >> 33
        x = x &* 0xC4CE_B9FE_1A85_EC53
        x ^= x >> 33
        return Double(x >> 11) / 9_007_199_254_740_992
    }

    /// The slate value of chunk `chunk`: its fixed hash scaled to 0 … 0.3 (the mix toward slate deep).
    static func chunkValue(_ chunk: Int) -> Double { 0.3 * hash(chunk, 533) }

    /// The sparkle and dust points at `tier`, each as (centre, phase k / n). Sparkle: `tier.sparkle` points hashed
    /// within ±0.3·s around the exposed gems and the exposed seams' midpoints (none when nothing is exposed), 0.012 in
    /// front. Dust: `tier.dust` motes hashed within ±0.25·s around the fracture lines' midpoints and the places below
    /// the lifted pieces (none when there are neither), 0.011 in front, clamped to |x| ≤ 0.8 and z 0.15 … 1.95 (the
    /// shader drifts each by at most ``dustDrift``).
    public static func decorationPoints(_ snapshot: CrystalQuarrySceneSnapshot, tier: CrystalQuarryTier)
        -> (sparkle: [(centre: SIMD3<Double>, phase: Double)], dust: [(centre: SIMD3<Double>, phase: Double)]) {
        decoration(Layout(snapshot), tier: tier)
    }

    /// ``decorationPoints(_:tier:)`` from a layout.
    static func decoration(_ layout: Layout, tier: CrystalQuarryTier)
        -> (sparkle: [(centre: SIMD3<Double>, phase: Double)], dust: [(centre: SIMD3<Double>, phase: Double)]) {
        let s: Double = layout.s
        let snapshot: Snapshot = layout.snapshot
        var sparkleAnchors: [SIMD3<Double>] = []
        for index in snapshot.level.nodes.indices where snapshot.isExposed(node: index) {
            sparkleAnchors.append(layout.gemCentre(index))
        }
        for (index, seam) in snapshot.level.seams.enumerated() where snapshot.isExposed(seam: index) {
            sparkleAnchors.append((layout.gemCentre(seam.a) + layout.gemCentre(seam.b)) / 2)
        }
        var sparkle: [(centre: SIMD3<Double>, phase: Double)] = []
        let n: Int = max(tier.sparkle, 0)
        if !sparkleAnchors.isEmpty {
            for k in 0..<n {
                let anchor: SIMD3<Double> = sparkleAnchors[Int(hash(k, 1) * Double(sparkleAnchors.count))
                    % sparkleAnchors.count]
                let dx: Double = (2 * hash(k, 2) - 1) * sparkleSpread * s
                let dz: Double = (2 * hash(k, 3) - 1) * sparkleSpread * s
                sparkle.append((SIMD3(anchor.x + dx, frontY - sparkleLift, anchor.z + dz), Double(k) / Double(n)))
            }
        }
        var dustAnchors: [SIMD3<Double>] = []
        for index in layout.fractureEdges.indices {
            let edge: (a: Cell, b: Cell) = layout.fractureEdges[index]
            let mid: SIMD3<Double> = (layout.place(edge.a) + layout.place(edge.b)) / 2
            dustAnchors.append(mid)
        }
        for cell in layout.order where layout.isLifted(cell) {
            dustAnchors.append(layout.place(cell) + SIMD3(0, 0, layout.lift / 2))
        }
        var dust: [(centre: SIMD3<Double>, phase: Double)] = []
        let m: Int = max(tier.dust, 0)
        if !dustAnchors.isEmpty {
            for k in 0..<m {
                let anchor: SIMD3<Double> = dustAnchors[Int(hash(k, 11) * Double(dustAnchors.count))
                    % dustAnchors.count]
                let x: Double = anchor.x + (2 * hash(k, 12) - 1) * dustSpread * s
                let z: Double = anchor.z + (2 * hash(k, 13) - 1) * dustSpread * s
                dust.append((SIMD3(min(max(x, -dustX), dustX), frontY - dustLift, min(max(z, dustLow), dustHigh)),
                             Double(k) / Double(m)))
            }
        }
        return (sparkle, dust)
    }

    // MARK: Failures

    /// Whether the snapshot shows a failed play (a failure in stage `failed`, or `result` after a failed commit):
    /// only then is a failure marked.
    static func marksFailure(_ snapshot: Snapshot) -> Bool {
        snapshot.failure != nil && (snapshot.stage == .failed || snapshot.stage == .result)
    }

    // MARK: Elements

    /// Every element with its centre, in drawing order (research R4; see the file header). The same for every tier.
    public static func paintOrder(_ snapshot: CrystalQuarrySceneSnapshot) -> [CrystalQuarryElement] {
        paintOrder(Layout(snapshot))
    }

    /// ``paintOrder(_:)`` from a layout.
    static func paintOrder(_ layout: Layout) -> [CrystalQuarryElement] {
        typealias E = CrystalQuarryElement
        let snapshot: Snapshot = layout.snapshot
        var list: [E] = []
        var counts: [Int] = Array(repeating: 0, count: E.Kind.allCases.count)
        func add(_ kind: E.Kind, _ cell: Cell?, _ item: Int, _ centre: SIMD3<Double>, _ lifted: Bool) {
            list.append(E(kind: kind, index: counts[kind.rawValue], cell: cell, item: item, centre: centre,
                          lifted: lifted))
            counts[kind.rawValue] += 1
        }
        add(.backdrop, nil, 0, backdropFrame(snapshot.orbit).centre, false)
        add(.floor, nil, 0, SIMD3(0, 0, slabBase), false)
        if layout.committed {
            for index in layout.fractureEdges.indices {
                let mid: SIMD3<Double> = layout.edgeMidpoint(index, fracture: true)
                add(.groove, nil, index, SIMD3(mid.x, grooveY, mid.z), false)
            }
        }
        let lines: (chunk: [[Int]], fracture: [[Int]]) = layout.lineOwners()
        func cell(_ cell: Cell, lifted: Bool) {
            let c: SIMD3<Double> = layout.front(cell)
            add(.side, cell, 0, c, lifted)
            add(.top, cell, 0, c, lifted)
            add(.bevel, cell, 0, c, lifted)
            add(.front, cell, 0, c, lifted)
            let key: Int = layout.linear(cell)
            for index in lines.chunk[key] { add(.chunkEdge, cell, index, layout.edgeMidpoint(index, fracture: false),
                                                lifted) }
            for index in lines.fracture[key] { add(.fracture, cell, index, layout.edgeMidpoint(index, fracture: true),
                                                   lifted) }
        }
        for c in layout.order where !layout.isLifted(c) { cell(c, lifted: false) }
        for (index, seam) in snapshot.level.seams.enumerated() where layout.seamOwner(seam) == nil {
            add(.seam, nil, index, (layout.seamEnd(seam.a) + layout.seamEnd(seam.b)) / 2, false)
        }
        for (index, node) in snapshot.level.nodes.enumerated() where !layout.isLifted(node.cell) {
            add(.gem, node.cell, index, layout.gemCentre(index), false)
        }
        for index in snapshot.level.planes.indices {
            let line: (from: SIMD3<Double>, to: SIMD3<Double>) = planeLine(index, layout)
            add(.plane, nil, index, (line.from + line.to) / 2, false)
        }
        if let first = layout.failureOutline.first {
            add(.liftOutline, first, 1, layout.front(first) + SIMD3(0, -outlineLift, 0), false)
        }
        for name in layout.liftedOrder {
            let cells: [Cell] = layout.pieceCells[name] ?? []
            for c in cells { cell(c, lifted: true) }
            for (index, seam) in snapshot.level.seams.enumerated() where layout.seamOwner(seam) == name {
                add(.seam, nil, index, (layout.seamEnd(seam.a) + layout.seamEnd(seam.b)) / 2, true)
            }
            for (index, node) in snapshot.level.nodes.enumerated() where layout.pieceOf(node.cell) == name {
                add(.gem, node.cell, index, layout.gemCentre(index), true)
            }
            add(.liftOutline, name, 0, layout.front(name), true)
        }
        add(.sparkle, nil, 0, SIMD3(0, frontY - sparkleLift, (slabBase + slabBase + slabHeight) / 2), false)
        add(.dust, nil, 0, SIMD3(0, frontY - dustLift, (dustLow + dustHigh) / 2), false)
        add(.gauge, nil, 0, SIMD3((plateLeft + plateRight) / 2, plateY, (plateLow + plateHigh) / 2), false)
        let row: (pips: [(slot: Int, filled: Bool)], slots: Int) = pips(snapshot)
        for pip in row.pips { add(.pip, nil, pip.slot, pipCentre(pip.slot, slots: row.slots), false) }
        for bar in 0..<max(snapshot.budget, 0) { add(.actionsBar, nil, bar, actionsBar(bar, snapshot), false) }
        for item in glowItems(layout) { add(.glow, item.cell, item.kind.rawValue, item.centre, item.lifted) }
        return list
    }

    /// A glowing element: its kind, cell, centre, ends (a gem's are its centre), base radius or half width, whether it
    /// is a band along a line, whether it is drawn with a lifted piece and its shell key (feature 536).
    struct GlowItem {
        /// The glow kind.
        let kind: CrystalQuarryGlowKind
        /// The gem's cell, or nil for a seam or fracture.
        let cell: Cell?
        /// The centre (0.002 in front of the element).
        let centre: SIMD3<Double>
        /// The first end of a band.
        let from: SIMD3<Double>
        /// The second end of a band.
        let to: SIMD3<Double>
        /// A gem's base radius (0.32·s) or a band's base half width.
        let radius: Double
        /// Whether the item is a band along a line.
        let band: Bool
        /// Whether the item belongs to a lifted piece.
        let lifted: Bool
        /// The key of the item's eased level (feature 536): `gem(i)` for node i, `seam(i)` for seam i, `fracture(i)`
        /// for fracture edge i.
        let key: CrystalQuarryShellKey
    }

    /// The glowing elements: every gem (annuli from 0.32·s), every exposed seam (bands from 0.025·s) and, after a
    /// commit, the first ``glowFractureLimit`` fracture lines (bands from 0.075·s); each 0.002 in front of its element.
    static func glowItems(_ layout: Layout) -> [GlowItem] {
        let snapshot: Snapshot = layout.snapshot
        var items: [GlowItem] = []
        for index in snapshot.level.nodes.indices { items.append(gemGlowItem(index, layout)) }
        for index in snapshot.level.seams.indices where snapshot.isExposed(seam: index) {
            items.append(seamGlowItem(index, layout))
        }
        if layout.committed {
            for index in 0..<min(layout.fractureEdges.count, glowFractureLimit) {
                items.append(fractureGlowItem(index, layout))
            }
        }
        return items
    }

    /// The glow item of node `index`'s gem (an on-level index): an annulus from 0.32·s, 0.002 in front of the gem, in
    /// its kind's colour (target, critical or plain).
    static func gemGlowItem(_ index: Int, _ layout: Layout) -> GlowItem {
        let node: CrystalQuarryNode = layout.snapshot.level.nodes[index]
        let kind: CrystalQuarryGlowKind = node.kind == .target ? .target : (node.kind == .critical ? .critical
            : .plain)
        let c: SIMD3<Double> = layout.gemCentre(index) + SIMD3(0, -glowLift, 0)
        return GlowItem(kind: kind, cell: node.cell, centre: c, from: c, to: c, radius: targetRadius * layout.s,
                        band: false, lifted: layout.isLifted(node.cell), key: .gem(index))
    }

    /// The glow item of seam `index` (an on-level index): a band from 0.025·s along the seam, 0.002 in front of it.
    static func seamGlowItem(_ index: Int, _ layout: Layout) -> GlowItem {
        let seam: CrystalQuarrySeam = layout.snapshot.level.seams[index]
        let forward: SIMD3<Double> = SIMD3(0, -glowLift, 0)
        let a: SIMD3<Double> = layout.seamEnd(seam.a) + forward
        let b: SIMD3<Double> = layout.seamEnd(seam.b) + forward
        return GlowItem(kind: .seam, cell: nil, centre: (a + b) / 2, from: a, to: b, radius: seamShare * layout.s / 2,
                        band: true, lifted: layout.seamOwner(seam) != nil, key: .seam(index))
    }

    /// The glow item of fracture edge `index` (an index of the snapshot's fracture edges): a band from 0.075·s along
    /// the fracture line, 0.002 in front of it.
    static func fractureGlowItem(_ index: Int, _ layout: Layout) -> GlowItem {
        let forward: SIMD3<Double> = SIMD3(0, -glowLift, 0)
        let ends: (from: SIMD3<Double>, to: SIMD3<Double>) = layout.edgeLine(index, fracture: true)
        let a: SIMD3<Double> = ends.from + forward
        let b: SIMD3<Double> = ends.to + forward
        return GlowItem(kind: .fracture, cell: nil, centre: (a + b) / 2, from: a, to: b,
                        radius: fractureShare * layout.s / 2, band: true, lifted: layout.fractureOwnerLifted(index),
                        key: .fracture(index))
    }

    /// The shell key of every glowing element of `snapshot` (``glowItems(_:)``) in drawing order (feature 536):
    /// `gem(i)` for every node i ascending, then `seam(i)` for every exposed seam i ascending, then, after a commit,
    /// `fracture(i)` for the first ``glowFractureLimit`` fracture edges i ascending. Exactly the shells
    /// ``glow(_:tier:shells:)`` draws with nil levels, and the shells `CrystalQuarryLights` targets at 1.
    public static func glowKeys(_ snapshot: CrystalQuarrySceneSnapshot) -> [CrystalQuarryShellKey] {
        var keys: [CrystalQuarryShellKey] = []
        for item in glowItems(Layout(snapshot)) { keys.append(item.key) }
        return keys
    }

    /// The glow items drawn with `levels` (feature 536), each with its level 0 … 1: today's glowing elements in
    /// ``glowItems(_:)`` order at their level (``shellLevel(_:today:_:)``: their entry in `levels`, else 1), then the
    /// fading shells — keys `levels` holds whose element does not glow today — that the snapshot can place: gems of an
    /// on-level node, seams of an on-level seam, fractures of a fracture edge below ``glowFractureLimit``, gems first,
    /// then seams, then fractures, each ascending by index, at its entry's level; a shell at level 0 or below is left
    /// out, and a key the snapshot cannot place (another level's node or seam, a fracture edge that is gone) is
    /// ignored. Nil `levels` gives today's items, each at level 1.
    static func shellItems(_ layout: Layout, _ levels: [CrystalQuarryShellKey: Double]?)
        -> [(item: GlowItem, level: Double)] {
        var result: [(item: GlowItem, level: Double)] = []
        let items: [GlowItem] = glowItems(layout)
        var today: Set<CrystalQuarryShellKey> = []
        for item in items {
            today.insert(item.key)
            let level: Double = shellLevel(item.key, today: true, levels)
            guard level > 0 else { continue }
            result.append((item, level))
        }
        guard let given = levels else { return result }
        let snapshot: Snapshot = layout.snapshot
        var gems: [Int] = []
        var seams: [Int] = []
        var fractures: [Int] = []
        for key in given.keys where !today.contains(key) {
            switch key {
            case .gem(let index):
                if snapshot.level.nodes.indices.contains(index) { gems.append(index) }
            case .seam(let index):
                if snapshot.level.seams.indices.contains(index) { seams.append(index) }
            case .fracture(let index):
                if index >= 0 && index < min(layout.fractureEdges.count, glowFractureLimit) { fractures.append(index) }
            }
        }
        gems.sort()
        seams.sort()
        fractures.sort()
        for index in gems {
            let level: Double = shellLevel(.gem(index), today: false, levels)
            if level > 0 { result.append((gemGlowItem(index, layout), level)) }
        }
        for index in seams {
            let level: Double = shellLevel(.seam(index), today: false, levels)
            if level > 0 { result.append((seamGlowItem(index, layout), level)) }
        }
        for index in fractures {
            let level: Double = shellLevel(.fracture(index), today: false, levels)
            if level > 0 { result.append((fractureGlowItem(index, layout), level)) }
        }
        return result
    }

    /// The level shell `key` is drawn at (feature 536): its level in `levels` clamped to 0 … 1 (non-finite: 0) when
    /// `levels` holds it, else today's — 1 when the element glows `today`, else 0 (not drawn).
    static func shellLevel(_ key: CrystalQuarryShellKey, today: Bool,
                           _ levels: [CrystalQuarryShellKey: Double]?) -> Double {
        guard let given = levels?[key] else { return today ? 1 : 0 }
        return given.isFinite ? min(max(given, 0), 1) : 0
    }

    /// A shell's a_uv.x (feature 536): the ring `factor` times the shell's `level` (1 keeps the factor exactly).
    static func shellFactor(_ factor: Double, _ level: Double) -> Double {
        level == 1 ? factor : min(max(factor * level, 0), 1)
    }

    /// The draw calls of a frame at `tier`: the board, and the glow when the tier has shells (2, 2, 1).
    public static func drawCalls(_ tier: CrystalQuarryTier) -> Int { tier.glowShells > 0 ? 2 : 1 }

    // MARK: Meshes

    /// The board mesh for the board program at `tier`, in drawing order (see the header): every element but the glow.
    /// Never fails: the 12 × 10 extreme stays under 40 000, 20 000 and 10 000 vertices by tier; should the builder's
    /// budget ever be exceeded, the elements built so far are returned.
    public static func board(_ snapshot: CrystalQuarrySceneSnapshot, tier: CrystalQuarryTier) -> Mesh {
        boardPart(snapshot, tier: tier).mesh
    }

    /// The glow mesh for the glow program at `tier` (see the header's streams): `tier.glowShells` shells k
    /// (outermost first, factor 1 − (k − 1) / shells): an annulus of 12 sides from 0.32·s to (0.32 + 0.09 · k)·s
    /// around every gem, and a band of half width base + growth · k along every exposed seam (base 0.025·s, growth
    /// 0.04·s) and committed fracture (0.075·s, 0.03·s) of ``glowItems(_:)``. Empty at `level-2`.
    ///
    /// Feature 536 (R02-G24-06) T-R02G2406-004 (FR-R02G2406-004; clarification Q3; research R4): `shells`, the eased
    /// level of each glow shell (`CrystalQuarryLights.shells`), sets each shell's factor as described at
    /// ``glowPart(_:tier:shells:)``; nil (the default) gives today's mesh bit for bit.
    public static func glow(_ snapshot: CrystalQuarrySceneSnapshot, tier: CrystalQuarryTier,
                            shells: [CrystalQuarryShellKey: Double]? = nil) -> Mesh {
        glowPart(snapshot, tier: tier, shells: shells).mesh
    }

    /// The board mesh with fallback colours for the shared unlit renderer: each vertex in its material's palette
    /// colour (``CrystalQuarryMaterial/colour(value:)``; broken parts in the broken colour), the backdrop in its
    /// gradient colour at its height. The mesh is ``board(_:tier:)``.
    public static func boardPart(_ snapshot: CrystalQuarrySceneSnapshot,
                                 tier: CrystalQuarryTier) -> CrystalQuarryColouredMesh {
        let layout: Layout = Layout(snapshot)
        var parts: Parts = Parts()
        parts.eye = drawnEye(snapshot.orbit)
        parts.forward = drawnForward(snapshot.orbit)
        do {
            for element in paintOrder(layout) where element.kind != .glow {
                // Feature 534: the ghosts and the inspection ring right after the lifted pieces.
                if element.kind == .sparkle {
                    try ghosts(&parts, layout)
                    try inspection(&parts, layout)
                }
                try draw(element, into: &parts, layout, tier: tier)
            }
        } catch {
            return parts.built()
        }
        return parts.built()
    }

    /// The unlit fallback: the `level-2` board with palette colours (``boardPart(_:tier:)`` at `level-2`), drawn by
    /// the shared unlit mesh renderer when a program fails to compile or link.
    public static func fallback(_ snapshot: CrystalQuarrySceneSnapshot) -> CrystalQuarryColouredMesh {
        boardPart(snapshot, tier: CrystalQuarryTier.of(2))
    }

    /// The glow mesh with fallback colours (each shell in its kind's colour); see ``glow(_:tier:shells:)``.
    ///
    /// Feature 536 (R02-G24-06) T-R02G2406-004 (FR-R02G2406-004; clarification Q3; research R4): with `shells` (the
    /// eased level of each glow shell, keyed by ``CrystalQuarryShellKey``) every shell's a_uv.x is its ring factor
    /// 1 − (k − 1) / shells times its level, clamped to 0 … 1 (a non-finite level counts as 0); a shell at level 0 or
    /// below is not drawn. A key `shells` lacks keeps today's level: 1 for every glowing element. A key `shells` holds
    /// whose element does not glow today (a seam no longer exposed, a fracture of a commit taken back: a shell fading
    /// out) is drawn at its element's place in the snapshot with its level when the snapshot can place it (an on-level
    /// node or seam, a fracture edge below ``glowFractureLimit``) and ignored otherwise. Per ring, in order: today's
    /// glowing elements (``glowItems(_:)``), then the fading gems, seams and fractures, each ascending by index
    /// (``shellItems(_:_:)``). Positions, sides, widths, a_normal and the fallback colours are today's. Nil `shells`,
    /// or every shell at level 1 with no shell fading, gives today's mesh bit for bit.
    public static func glowPart(_ snapshot: CrystalQuarrySceneSnapshot, tier: CrystalQuarryTier,
                                shells levels: [CrystalQuarryShellKey: Double]? = nil)
        -> CrystalQuarryColouredMesh {
        var parts: Parts = Parts()
        let shells: Int = max(tier.glowShells, 0)
        guard shells > 0 else { return parts.built() }
        let layout: Layout = Layout(snapshot)
        let s: Double = layout.s
        let items: [(item: GlowItem, level: Double)] = shellItems(layout, levels)
        do {
            for k in stride(from: shells, through: 1, by: -1) {
                let ring: Double = 1 - Double(k - 1) / Double(shells)
                for entry in items {
                    let item: GlowItem = entry.item
                    let factor: Double = shellFactor(ring, entry.level)
                    if item.band {
                        let growth: Double = item.kind == .seam ? seamGlowGrowth : fractureGlowGrowth
                        try parts.glowStrip(from: item.from, to: item.to, half: item.radius + growth * s * Double(k),
                                            factor: factor, kind: item.kind)
                    } else {
                        try parts.glowBand(centre: item.centre, inner: item.radius,
                                           outer: item.radius + gemGlowGrowth * s * Double(k), factor: factor,
                                           kind: item.kind)
                    }
                }
            }
        } catch {
            return parts.built()
        }
        return parts.built()
    }

    /// The a_uv.x of `material` with `value` and the broken mark.
    static func code(_ material: Material, value: Double = 0, broken: Bool = false) -> Double {
        Material.encode(material, value: value, broken: broken)
    }

    /// The axes of a flat facing the camera: x along u, z along v (u × v = −y).
    static let flatU: SIMD3<Double> = SIMD3(1, 0, 0)
    /// See ``flatU``.
    static let flatV: SIMD3<Double> = SIMD3(0, 0, 1)

    /// Draws one element into `parts` (see the header).
    static func draw(_ element: CrystalQuarryElement, into parts: inout Parts, _ layout: Layout,
                     tier: CrystalQuarryTier) throws(MeshError) {
        let s: Double = layout.s
        let snapshot: Snapshot = layout.snapshot
        let c: SIMD3<Double> = element.centre
        switch element.kind {
        case .backdrop:
            try backdrop(&parts, orbit: snapshot.orbit)
        case .floor:
            try floor(&parts)
        case .groove:
            let g: Double = insetShare * s
            let ends: (from: SIMD3<Double>, to: SIMD3<Double>) = layout.edgeLine(element.item, fracture: true)
            let vertical: Bool = abs(ends.from.x - ends.to.x) < 1e-12
            // u runs across the edge (the shader's a_normal.x), facing the camera either way.
            let u: SIMD3<Double> = vertical ? flatU : SIMD3(0, 0, -1)
            let v: SIMD3<Double> = vertical ? flatV : flatU
            try parts.shapeQuad(centre: c, u: u, v: v, half: SIMD2(g, s / 2), code: code(.groove))
        case .side, .top, .bevel, .front:
            guard let cell = element.cell else { return }
            try cellPart(element.kind, cell, &parts, layout, tier: tier)
        case .chunkEdge:
            let ends: (from: SIMD3<Double>, to: SIMD3<Double>) = layout.edgeLine(element.item, fracture: false)
            try parts.line(from: ends.from, to: ends.to, width: chunkEdgeShare * s, code: code(.chunkEdge),
                           start: 0, end: 1)
        case .fracture:
            let ends: (from: SIMD3<Double>, to: SIMD3<Double>) = layout.edgeLine(element.item, fracture: true)
            let broken: Bool = layout.brokenEdges.contains(layout.fractureKey(element.item))
            try parts.line(from: ends.from, to: ends.to, width: fractureShare * s,
                           code: code(layout.committed ? .fracture : .fractureGhost, broken: broken), start: 0, end: 1)
        case .seam:
            try seam(element.item, &parts, layout)
        case .gem:
            try gem(element.item, &parts, layout)
        case .plane:
            let line: (from: SIMD3<Double>, to: SIMD3<Double>) = planeLine(element.item, layout)
            let selected: Bool = snapshot.level.planes[element.item] == snapshot.selected
            let length: Double = length(line.to - line.from) / s
            try parts.line(from: line.from, to: line.to, width: (selected ? selectedShare : planeShare) * s,
                           code: code(selected ? .selectedPlane : .planeLine), start: 0, end: length)
        case .liftOutline:
            if element.item == 0, let name = element.cell {
                let cells: [Cell] = layout.pieceCells[name] ?? []
                try outline(cells, lift: layout.lift, value: layout.committed ? 1 : 0,
                            broken: layout.brokenLifted == name, &parts, layout)
            } else {
                try outline(layout.failureOutline, lift: 0, value: 1, broken: true, &parts, layout)
                if let cross = layout.failureCross {
                    let centre: SIMD3<Double> = layout.place(cross) + SIMD3(0, -crossLift, 0)
                    let arm: Double = crossShare * s / (2 * 2.0.squareRoot())
                    let width: Double = outlineShare * s
                    try parts.line(from: centre + SIMD3(-arm, 0, -arm), to: centre + SIMD3(arm, 0, arm),
                                   width: width, code: code(.liftOutline, value: 1, broken: true), start: 0,
                                   end: crossShare)
                    try parts.line(from: centre + SIMD3(-arm, 0, arm), to: centre + SIMD3(arm, 0, -arm),
                                   width: width, code: code(.liftOutline, value: 1, broken: true), start: 0,
                                   end: crossShare)
                }
            }
        case .sparkle:
            for point in decoration(layout, tier: tier).sparkle {
                try parts.shapeQuad(centre: point.centre, u: flatU, v: flatV, half: SIMD2(sparkleHalf, sparkleHalf),
                                    code: code(.sparkle, value: point.phase))
            }
        case .dust:
            for point in decoration(layout, tier: tier).dust {
                try parts.shapeQuad(centre: point.centre, u: flatU, v: flatV, half: SIMD2(dustHalf, dustHalf),
                                    code: code(.dust, value: point.phase))
            }
        case .gauge:
            try gauge(&parts, snapshot)
        case .pip:
            let row: (pips: [(slot: Int, filled: Bool)], slots: Int) = pips(snapshot)
            for pip in row.pips where pip.slot == element.item {
                let half: Double = pipSize(row.slots) / 2
                try parts.shapeQuad(centre: c, u: flatU, v: flatV, half: SIMD2(half, half),
                                    code: code(pip.filled ? .pipFilled : .pipHollow))
            }
        case .actionsBar:
            let half: SIMD2<Double> = SIMD2(barFill * actionsSlot(snapshot) / 2, actionsHeight / 2)
            let material: Material = element.item < litActions(snapshot) ? .actionsLit : .actionsUnlit
            try parts.shapeQuad(centre: c, u: flatU, v: flatV, half: half, code: code(material))
        case .glow:
            return
        }
    }

    // MARK: Pieces

    /// One side of a cell: its lattice direction, its outward axis in the front plane and its along axis (the two
    /// neighbouring sides at the along axis' low and high ends).
    struct Side {
        /// The lattice direction toward the neighbour.
        let direction: CrystalQuarryDirection
        /// The outward unit axis in the x–z plane.
        let out: SIMD3<Double>
        /// The along unit axis in the x–z plane (+x or +z).
        let along: SIMD3<Double>
        /// The side at the along axis' low end.
        let low: CrystalQuarryDirection
        /// The side at the along axis' high end.
        let high: CrystalQuarryDirection
    }

    /// The four sides: north (+z), east (+x), south (−z), west (−x).
    static let sides: [Side] = [
        Side(direction: .north, out: SIMD3(0, 0, 1), along: SIMD3(1, 0, 0), low: .west, high: .east),
        Side(direction: .east, out: SIMD3(1, 0, 0), along: SIMD3(0, 0, 1), low: .south, high: .north),
        Side(direction: .south, out: SIMD3(0, 0, -1), along: SIMD3(1, 0, 0), low: .west, high: .east),
        Side(direction: .west, out: SIMD3(-1, 0, 0), along: SIMD3(0, 0, 1), low: .south, high: .north),
    ]

    /// The drawn frame of a cell: its rectangle after the insets (x0 … x1, z0 … z1, raised by the lift when lifted),
    /// the bevelled sides, the lift, the slate or bedrock codes and the a_uv.y function.
    struct Frame {
        /// The rectangle's left x.
        var x0: Double
        /// The rectangle's right x.
        var x1: Double
        /// The rectangle's bottom z.
        var z0: Double
        /// The rectangle's top z.
        var z1: Double
        /// Whether each side (by direction raw value) carries a bevel.
        var bevelled: [Bool]
        /// Whether each side (by direction raw value) faces another piece or the lattice's edge.
        var boundary: [Bool]
        /// Whether each side's neighbour is on the lattice and in another piece.
        var otherPiece: [Bool]
        /// The bevel width.
        let b: Double
        /// The lift of the cell (0 when it remains).
        let dz: Double
        /// Whether the cell lies in a bedrock chunk.
        let bedrock: Bool
        /// The chunk value 0 … 0.3.
        let value: Double

        /// The rectangle coordinate of `side` (x1 east, x0 west, z1 north, z0 south).
        func edge(_ direction: CrystalQuarryDirection) -> Double {
            switch direction {
            case .north: return z1
            case .east: return x1
            case .south: return z0
            case .west: return x0
            }
        }

        /// The inner rectangle coordinate of `side` (inside its bevel).
        func inner(_ direction: CrystalQuarryDirection) -> Double {
            let w: Double = bevelled[direction.rawValue] ? b : 0
            switch direction {
            case .north: return z1 - w
            case .east: return x1 - w
            case .south: return z0 + w
            case .west: return x0 + w
            }
        }
    }

    /// The frame of `cell` (see ``Frame``).
    static func frame(_ cell: Cell, _ layout: Layout, tier: CrystalQuarryTier) -> Frame {
        let s: Double = layout.s
        let place: SIMD3<Double> = layout.place(cell)
        let lifted: Bool = layout.isLifted(cell)
        let name: Cell = layout.pieceOf(cell)
        let chunk: Int = layout.chunk(cell)
        var boundary: [Bool] = [false, false, false, false]
        var other: [Bool] = [false, false, false, false]
        var inset: [Double] = [0, 0, 0, 0]
        for direction in CrystalQuarryDirection.allCases {
            let n: Cell = cell.moved(direction)
            let on: Bool = layout.contains(n)
            let differs: Bool = on && layout.pieceOf(n) != name
            other[direction.rawValue] = differs
            boundary[direction.rawValue] = !on || differs
            if layout.committed && differs && layout.chunk(n) == chunk {
                inset[direction.rawValue] = insetShare * s
            }
        }
        var bevelled: [Bool] = [false, false, false, false]
        if tier.bevelSegments > 0 {
            for k in 0..<4 { bevelled[k] = boundary[k] }
        }
        let dz: Double = lifted ? layout.lift : 0
        return Frame(x0: place.x - s / 2 + inset[3], x1: place.x + s / 2 - inset[1],
                     z0: place.z - s / 2 + inset[2] + dz, z1: place.z + s / 2 - inset[0] + dz,
                     bevelled: bevelled, boundary: boundary, otherPiece: other, b: bevelShare * s, dz: dz,
                     bedrock: layout.snapshot.level.isBedrock(chunk: chunk), value: chunkValue(chunk))
    }

    /// The a_uv.y of a solid point `p` of a cell of `frame`: the strata coordinate (z − lift − 0.1) / s for slate, the
    /// hatch coordinate u + v for bedrock (both at least 0).
    static func local(_ p: SIMD3<Double>, _ frame: Frame, _ layout: Layout) -> Double {
        let v: Double = max((p.z - frame.dz - slabBase) / layout.s, 0)
        guard frame.bedrock else { return v }
        return max((p.x + Double(layout.width) * layout.s / 2) / layout.s, 0) + v
    }

    /// Draws part `kind` (side, top, bevel or front) of `cell` (see the header), as one solid group.
    static func cellPart(_ kind: CrystalQuarryElement.Kind, _ cell: Cell, _ parts: inout Parts, _ layout: Layout,
                         tier: CrystalQuarryTier) throws(MeshError) {
        let f: Frame = frame(cell, layout, tier: tier)
        let faceCode: Double = f.bedrock ? code(.bedrock) : code(.slate, value: f.value)
        let bevelCode: Double = f.bedrock ? code(.bedrock) : code(.bevel, value: f.value)
        let lifted: Bool = layout.isLifted(cell)
        var batch: Batch = Batch()
        func face(_ corners: [SIMD3<Double>], _ normal: SIMD3<Double>, _ value: Double) {
            var ids: [Int] = []
            for p in corners { ids.append(batch.vertex(p, normal: normal, code: value, local: local(p, f, layout))) }
            batch.quad(ids[0], ids[1], ids[2], ids[3])
        }
        switch kind {
        case .side:
            for direction in [CrystalQuarryDirection.east, .west] where f.otherPiece[direction.rawValue] {
                let x: Double = f.edge(direction)
                let y0: Double = frontY + (f.bevelled[direction.rawValue] ? f.b : 0)
                let normal: SIMD3<Double> = SIMD3(direction == .east ? 1 : -1, 0, 0)
                face([SIMD3(x, y0, f.z0), SIMD3(x, backY, f.z0), SIMD3(x, backY, f.z1), SIMD3(x, y0, f.z1)], normal,
                     faceCode)
            }
        case .top:
            let above: Cell = cell.moved(.north)
            let onAbove: Bool = layout.contains(above)
            let showTop: Bool = !onAbove || (f.otherPiece[0] && (layout.committed || layout.isLifted(above)
                || lifted))
            if showTop {
                let y0: Double = frontY + (f.bevelled[0] ? f.b : 0)
                face([SIMD3(f.x0, y0, f.z1), SIMD3(f.x1, y0, f.z1), SIMD3(f.x1, backY, f.z1),
                      SIMD3(f.x0, backY, f.z1)], SIMD3(0, 0, 1), faceCode)
            }
            if lifted && f.boundary[2] {
                let y0: Double = frontY + (f.bevelled[2] ? f.b : 0)
                face([SIMD3(f.x0, y0, f.z0), SIMD3(f.x1, y0, f.z0), SIMD3(f.x1, backY, f.z0),
                      SIMD3(f.x0, backY, f.z0)], SIMD3(0, 0, -1), faceCode)
            }
        case .bevel:
            let n: Int = max(tier.bevelSegments, 0)
            guard n > 0 else { return }
            for side in sides where f.bevelled[side.direction.rawValue] {
                var rows: [[Int]] = []
                for k in 0...n {
                    let theta: Double = Double.pi / 2 * Double(k) / Double(n)
                    let outward: Double = f.b * sin(theta)
                    let depth: Double = f.b * (1 - cos(theta))
                    let across: Double = f.inner(side.direction)
                        + (side.direction == .north || side.direction == .east ? outward : -outward)
                    let lowEnd: Double = f.inner(side.low) - (f.bevelled[side.low.rawValue] ? outward : 0)
                    let highEnd: Double = f.inner(side.high) + (f.bevelled[side.high.rawValue] ? outward : 0)
                    let normal: SIMD3<Double> = side.out * sin(theta) + SIMD3(0, -cos(theta), 0)
                    var row: [Int] = []
                    for end in [lowEnd, highEnd] {
                        let p: SIMD3<Double> = side.along.x > 0
                            ? SIMD3(end, frontY + depth, across) : SIMD3(across, frontY + depth, end)
                        row.append(batch.vertex(p, normal: unit(normal), code: bevelCode, local: local(p, f, layout)))
                    }
                    rows.append(row)
                }
                for k in 0..<n { batch.quad(rows[k][0], rows[k][1], rows[k + 1][1], rows[k + 1][0]) }
            }
        case .front:
            let x0: Double = f.inner(.west)
            let x1: Double = f.inner(.east)
            let z0: Double = f.inner(.south)
            let z1: Double = f.inner(.north)
            face([SIMD3(x0, frontY, z0), SIMD3(x1, frontY, z0), SIMD3(x1, frontY, z1), SIMD3(x0, frontY, z1)],
                 SIMD3(0, -1, 0), faceCode)
        default:
            return
        }
        try batch.emit(into: &parts)
    }

    /// Draws the outline of the cell set `cells` (every cell edge toward a cell outside the set or off the lattice),
    /// raised by `lift`, 0.009 in front of the face: a line 0.025·s wide per edge, each running 0 … 1.
    static func outline(_ cells: [Cell], lift: Double, value: Double, broken: Bool, _ parts: inout Parts,
                        _ layout: Layout) throws(MeshError) {
        let set: Set<Cell> = Set(cells)
        let s: Double = layout.s
        let h: Double = s / 2
        let lineCode: Double = code(.liftOutline, value: value, broken: broken)
        for cell in cells {
            let p: SIMD3<Double> = layout.place(cell) + SIMD3(0, -outlineLift, lift)
            for side in sides where !set.contains(cell.moved(side.direction)) {
                let centre: SIMD3<Double> = p + side.out * h
                try parts.line(from: centre - side.along * h, to: centre + side.along * h,
                               width: outlineShare * s, code: lineCode, start: 0, end: 1)
            }
        }
    }

    /// Draws seam `index`: a ribbon 0.05·s wide between its nodes' drawn centres (valued by its exposure), and for a
    /// critical seam a core 0.015·s wide; both broken when the failure cleaved it.
    static func seam(_ index: Int, _ parts: inout Parts, _ layout: Layout) throws(MeshError) {
        let snapshot: Snapshot = layout.snapshot
        guard snapshot.level.seams.indices.contains(index) else { return }
        let seam: CrystalQuarrySeam = snapshot.level.seams[index]
        let a: SIMD3<Double> = layout.seamEnd(seam.a)
        let b: SIMD3<Double> = layout.seamEnd(seam.b)
        let length: Double = length(b - a) / layout.s
        var value: Double = 0
        if snapshot.isExposed(seam: index) {
            value = 1
        } else {
            if snapshot.isExposed(node: seam.a) { value += 0.5 }
            if snapshot.isExposed(node: seam.b) { value += 0.5 }
            value = min(value, 0.5)
        }
        let broken: Bool = layout.brokenSeam == index
        let samples: [(t: Double, proximity: Double)] = seamSamples(seam, layout)
        try parts.ribbon(from: a, to: b, samples: samples, width: seamShare * layout.s,
                         code: code(.seam, value: value, broken: broken), length: length)
        if seam.critical {
            let core: SIMD3<Double> = SIMD3(0, seamLift - coreLift, 0)
            try parts.ribbon(from: a + core, to: b + core, samples: samples, width: coreShare * layout.s,
                             code: code(.seamCore, value: value, broken: broken), length: length)
        }
    }

    /// The fracture reach along a seam, in lattice units (0.15·s).
    static let proximityReach: Double = 0.15

    /// The cut points of a seam's ribbon as (t along the seam 0 … 1, fracture proximity 0 … 1), ascending: both ends,
    /// every crossing with a fracture edge (proximity 1) and the points 0.15 lattice units before and after it
    /// (proximity 0 unless another crossing is near); proximity max(0, 1 − |t − t_c| / δ) over the crossings t_c,
    /// δ = 0.15 / the seam's lattice length, so it is exact and piecewise linear between the cut points.
    static func seamSamples(_ seam: CrystalQuarrySeam, _ layout: Layout) -> [(t: Double, proximity: Double)] {
        let nodes: [CrystalQuarryNode] = layout.snapshot.level.nodes
        guard nodes.indices.contains(seam.a), nodes.indices.contains(seam.b) else { return [(0, 0), (1, 0)] }
        let p: SIMD2<Double> = SIMD2(Double(nodes[seam.a].cell.column), Double(nodes[seam.a].cell.row))
        let q: SIMD2<Double> = SIMD2(Double(nodes[seam.b].cell.column), Double(nodes[seam.b].cell.row))
        let d: SIMD2<Double> = q - p
        let size: Double = (d.x * d.x + d.y * d.y).squareRoot()
        guard size > 0 else { return [(0, 0), (1, 0)] }
        var crossings: [Double] = []
        for edge in layout.fractureEdges {
            let e0: SIMD2<Double>
            let e1: SIMD2<Double>
            let u: Double = Double(edge.a.column)
            let v: Double = Double(edge.a.row)
            if edge.b.row == edge.a.row {
                e0 = SIMD2(u + 0.5, v - 0.5)
                e1 = SIMD2(u + 0.5, v + 0.5)
            } else {
                e0 = SIMD2(u - 0.5, v + 0.5)
                e1 = SIMD2(u + 0.5, v + 0.5)
            }
            let f: SIMD2<Double> = e1 - e0
            let denominator: Double = d.x * f.y - d.y * f.x
            guard abs(denominator) > 1e-12 else { continue }
            let w: SIMD2<Double> = e0 - p
            let t: Double = (w.x * f.y - w.y * f.x) / denominator
            let k: Double = (w.x * d.y - w.y * d.x) / denominator
            if t >= 0 && t <= 1 && k >= 0 && k <= 1 { crossings.append(t) }
        }
        let delta: Double = proximityReach / size
        var points: [Double] = [0, 1]
        for t in crossings {
            for candidate in [t - delta, t, t + delta] where candidate > 0 && candidate < 1 {
                points.append(candidate)
            }
        }
        points.sort()
        var samples: [(t: Double, proximity: Double)] = []
        for t in points {
            if let last = samples.last, abs(last.t - t) < 1e-12 { continue }
            var proximity: Double = 0
            for c in crossings { proximity = max(proximity, 1 - abs(t - c) / delta) }
            samples.append((t, min(max(proximity, 0), 1)))
        }
        return samples
    }

    /// Draws gem `index` at its drawn centre: a target's star of 0.32·s (filled when exposed, then its facet overlay;
    /// broken when buried or carried), a critical gem's disc of 0.2·s and ring of 0.3·s (the ring broken when
    /// carried), a plain gem's disc of 0.14·s.
    static func gem(_ index: Int, _ parts: inout Parts, _ layout: Layout) throws(MeshError) {
        let snapshot: Snapshot = layout.snapshot
        guard snapshot.level.nodes.indices.contains(index) else { return }
        let node: CrystalQuarryNode = snapshot.level.nodes[index]
        let s: Double = layout.s
        let c: SIMD3<Double> = layout.gemCentre(index)
        let exposed: Bool = snapshot.isExposed(node: index)
        let value: Double = exposed ? 1 : 0
        let broken: Bool = layout.brokenNode == index
        switch node.kind {
        case .target:
            let half: SIMD2<Double> = SIMD2(targetRadius * s, targetRadius * s)
            try parts.shapeQuad(centre: c, u: flatU, v: flatV, half: half,
                                code: code(.target, value: value, broken: broken))
            if exposed {
                try parts.shapeQuad(centre: c, u: flatU, v: flatV, half: half, code: code(.targetFacet, value: value))
            }
        case .critical:
            try parts.shapeQuad(centre: c, u: flatU, v: flatV, half: SIMD2(discRadius * s, discRadius * s),
                                code: code(.criticalDisc, value: value))
            try parts.shapeQuad(centre: c, u: flatU, v: flatV, half: SIMD2(ringRadius * s, ringRadius * s),
                                code: code(.criticalRing, value: value, broken: broken))
        case .plain:
            try parts.shapeQuad(centre: c, u: flatU, v: flatV, half: SIMD2(plainRadius * s, plainRadius * s),
                                code: code(.plainGem, value: value, broken: broken))
        }
    }

    /// Draws the gauge: the plate, the energy-spent and energy-left segments (lengths proportional to the report's
    /// energy spent and max(left, 0) over the level's energy, each valued by its share) and the ticks every 10 units
    /// and at the segment boundary.
    static func gauge(_ parts: inout Parts, _ snapshot: Snapshot) throws(MeshError) {
        try parts.plate(left: plateLeft, right: plateRight, low: plateLow, high: plateHigh, y: plateY,
                        code: code(.gaugePlate))
        let energy: Double = Double(max(snapshot.level.energy, 1))
        let spent: Double = min(max(Double(snapshot.report.energySpent) / energy, 0), 1)
        let left: Double = min(max(Double(max(snapshot.report.energyLeft, 0)) / energy, 0), 1 - spent)
        let span: Double = fillEnd - fillStart
        let boundary: Double = fillStart + span * spent
        if spent > 1e-12 {
            try parts.plate(left: fillStart, right: boundary, low: energyZ - energyHalf, high: energyZ + energyHalf,
                            y: gaugeFrontY, code: code(.energySpent, value: spent))
        }
        if left > 1e-12 {
            try parts.plate(left: boundary, right: boundary + span * left, low: energyZ - energyHalf,
                            high: energyZ + energyHalf, y: gaugeFrontY, code: code(.energyLeft, value: left))
        }
        for tick in gaugeTicks(snapshot) {
            try parts.shapeQuad(centre: SIMD3(tick, tickY, energyZ), u: flatU, v: flatV,
                                half: SIMD2(tickHalfWidth, tickHalfHeight), code: code(.tick))
        }
    }

    /// The x positions of the gauge's ticks, in the order ``gauge(_:_:)`` draws them (feature 538, R02-G24-08,
    /// T-R02G2408-003; extracted from the drawing function with its output unchanged, so the golden description counts
    /// exactly the drawn ticks): one every 10 energy units from 0 up to the level's energy (at least 1) on the fill
    /// span −0.9 … 0.9, then the boundary between the spent and the left segment unless a tick already lies within
    /// 1e-9 of it.
    static func gaugeTicks(_ snapshot: Snapshot) -> [Double] {
        let energy: Double = Double(max(snapshot.level.energy, 1))
        let spent: Double = min(max(Double(snapshot.report.energySpent) / energy, 0), 1)
        let span: Double = fillEnd - fillStart
        let boundary: Double = fillStart + span * spent
        var ticks: [Double] = []
        var units: Int = 0
        while Double(units) <= energy + 1e-9 {
            ticks.append(fillStart + span * Double(units) / energy)
            units += tickUnit
        }
        var known: Bool = false
        for tick in ticks where abs(tick - boundary) < 1e-9 { known = true }
        if !known { ticks.append(boundary) }
        return ticks
    }

    /// Draws the quarry floor: the top z = 0.1 (floor) and the four sides down to z = 0 (floor edge), one solid group.
    static func floor(_ parts: inout Parts) throws(MeshError) {
        var batch: Batch = Batch()
        let x: Double = floorHalfX
        let y: Double = floorHalfY
        let top: Double = slabBase
        batch.face([SIMD3(-x, -y, top), SIMD3(x, -y, top), SIMD3(x, y, top), SIMD3(-x, y, top)],
                   normal: SIMD3(0, 0, 1), code: code(.floor), local: 0)
        let edge: Double = code(.floorEdge)
        batch.face([SIMD3(-x, -y, 0), SIMD3(x, -y, 0), SIMD3(x, -y, top), SIMD3(-x, -y, top)],
                   normal: SIMD3(0, -1, 0), code: edge, local: 0)
        batch.face([SIMD3(x, -y, 0), SIMD3(x, y, 0), SIMD3(x, y, top), SIMD3(x, -y, top)],
                   normal: SIMD3(1, 0, 0), code: edge, local: 0)
        batch.face([SIMD3(-x, y, 0), SIMD3(-x, -y, 0), SIMD3(-x, -y, top), SIMD3(-x, y, top)],
                   normal: SIMD3(-1, 0, 0), code: edge, local: 0)
        batch.face([SIMD3(x, y, 0), SIMD3(-x, y, 0), SIMD3(-x, y, top), SIMD3(x, y, top)],
                   normal: SIMD3(0, 1, 0), code: edge, local: 0)
        try batch.emit(into: &parts)
    }

    /// Draws the backdrop: a quad on the view axis at ``backdropDistance``, perpendicular to it (a_normal its plane
    /// offsets, a_uv.y the height; colours the gradient at its bottom and top); for a non-authored `orbit` the quad of
    /// ``backdropFrame(_:)`` (feature 534).
    static func backdrop(_ parts: inout Parts, orbit: CrystalQuarryViewOrbit = .authored) throws(MeshError) {
        let frame: (centre: SIMD3<Double>, forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>,
                    half: SIMD2<Double>) = backdropFrame(orbit)
        let basis: (forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>) =
            (forward: frame.forward, right: frame.right, up: frame.up)
        let half: SIMD2<Double> = frame.half
        let c: SIMD3<Double> = frame.centre
        let w: SIMD3<Double> = basis.right * half.x
        let h: SIMD3<Double> = basis.up * half.y
        let low: Vec4 = backdropColour(height: 0)
        let high: Vec4 = backdropColour(height: 1)
        let offsets: [SIMD3<Double>] = [SIMD3(-half.x, -half.y, 0), SIMD3(half.x, -half.y, 0),
                                        SIMD3(half.x, half.y, 0), SIMD3(-half.x, half.y, 0)]
        try parts.quad([c - w - h, c + w - h, c + w + h, c - w + h], code: code(.backdrop), local: [0, 0, 1, 1],
                       colours: [low, low, high, high], normals: offsets, facing: -basis.forward)
    }

    // MARK: Camera

    /// The view basis of the fixed camera: forward (unit, eye → target), right (forward × +z) and up (right × forward).
    static func viewBasis() -> (forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>) {
        let f: SIMD3<Double> = unit(lookAt - eye)
        let r: SIMD3<Double> = unit(cross(f, SIMD3(0, 0, 1)))
        return (forward: f, right: r, up: cross(r, f))
    }

    /// `aspect` made usable: 1 when not finite and positive (a zero-size view), else clamped to 0.1 … 10.
    static func usableAspect(_ aspect: Double) -> Double {
        guard aspect.isFinite, aspect > 0 else { return 1 }
        return min(max(aspect, 0.1), 10)
    }

    /// Corner `index` (0 … 7; bit 0 x, bit 1 y, bit 2 z, clear: low) of the authored box.
    static func corner(_ index: Int) -> SIMD3<Double> {
        SIMD3(index & 1 == 0 ? boxLow.x : boxHigh.x, index & 2 == 0 ? boxLow.y : boxHigh.y,
              index & 4 == 0 ? boxLow.z : boxHigh.z)
    }

    /// The fixed camera for `aspect` (research R10): from (0, −3.2, 1.6) looking at (0, 0, 0.75) with +z up; the
    /// vertical field of view is the smallest that holds every corner of the box x −1.05 … 1.05, y −0.36 … 0.32,
    /// z −0.38 … 2.1 inside the view with ``fitMargin`` per side (the box is convex and in front of the eye, so every
    /// point inside it keeps a margin of at least 5 % for aspect 0.4 … 2.5). A non-finite or non-positive aspect (a
    /// zero-size view) uses 1. Independent of the snapshot, the tier and the time.
    public static func camera(aspect: Double) -> CrystalQuarryCamera {
        let a: Double = usableAspect(aspect)
        let basis: (forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>) = viewBasis()
        let limit: Double = 1 - 2 * fitMargin
        var tanHalf: Double = 0
        var nearest: Double = Double.infinity
        var farthest: Double = 0
        for index in 0..<8 {
            let d: SIMD3<Double> = corner(index) - eye
            let depth: Double = dot(d, basis.forward)
            nearest = min(nearest, depth)
            farthest = max(farthest, depth)
            tanHalf = max(tanHalf, abs(dot(d, basis.up)) / depth / limit,
                          abs(dot(d, basis.right)) / depth / (a * limit))
        }
        let fovY: Double = 2 * atan(tanHalf)
        let near: Double = max(nearest * 0.5, 1e-3)
        let far: Double = max(farthest, backdropDistance) + 2
        let view: Mat4 = Mat4.lookAt(eye: vec(eye), target: vec(lookAt), up: Vec3(0, 0, 1))
        let projection: Mat4 = Mat4.perspective(fovY: fovY, aspect: a, near: near, far: far)
        return CrystalQuarryCamera(eye: eye, target: lookAt, fovY: fovY, aspect: a, near: near, far: far,
                                   view: view, projection: projection, viewProjection: projection * view)
    }

    /// The backdrop's centre: on the view axis at ``backdropDistance`` from the eye.
    public static func backdropCentre() -> SIMD3<Double> { eye + viewBasis().forward * backdropDistance }

    /// The backdrop's half width and half height: large enough to fill the view at its plane for every aspect in
    /// ``backdropAspects`` (5 % over).
    public static func backdropHalf() -> SIMD2<Double> {
        let tall: CrystalQuarryCamera = camera(aspect: backdropAspects.lowerBound)
        let wide: CrystalQuarryCamera = camera(aspect: backdropAspects.upperBound)
        let tanTall: Double = tan(tall.fovY / 2)
        let tanWide: Double = tan(wide.fovY / 2)
        let halfHeight: Double = backdropDistance * max(tanTall, tanWide) * 1.05
        let halfWidth: Double = backdropDistance * max(tanTall * tall.aspect, tanWide * wide.aspect) * 1.05
        return SIMD2(halfWidth, halfHeight)
    }

    /// The backdrop height h (0 at its bottom, 1 at its top; a_uv.y) seen at view point `view` (0 … 1, y down) through
    /// `camera`: the gradient's coordinate at that pixel (the backdrop is perpendicular to the view axis).
    public static func backdropHeight(view: SIMD2<Double>, camera: CrystalQuarryCamera) -> Double {
        let y: Double = (1 - 2 * view.y) * backdropDistance * tan(camera.fovY / 2)
        let half: Double = backdropHalf().y
        return min(max((y + half) / (2 * half), 0), 1)
    }

    /// The backdrop colour at height `height` (0 … 1, clamped): quarry low mixed toward quarry high by the height.
    /// Still: no time, no texture, the same at every tier.
    public static func backdropColour(height: Double) -> Vec4 {
        let t: Double = height.isFinite ? min(max(height, 0), 1) : 0
        return mix(CrystalQuarryPalette.quarryLow, CrystalQuarryPalette.quarryHigh, t)
    }

    /// `point` in view coordinates 0 … 1 (x right, y down), or nil when it is not finite or behind the eye.
    public static func project(_ point: SIMD3<Double>, camera: CrystalQuarryCamera) -> SIMD2<Double>? {
        guard point.x.isFinite, point.y.isFinite, point.z.isFinite,
              let p = ScreenProjection.project(vec(point), viewProjection: camera.viewProjection,
                                               viewport: Vec2(1, 1))?.point,
              p.x.isFinite, p.y.isFinite else { return nil }
        return SIMD2(p.x, p.y)
    }

    // MARK: Orbit, ghosts and inspection (feature 534)

    /// The camera for `orbit` (clamped, see ``CrystalQuarryViewOrbit/clamped()``) and `aspect` (feature 534,
    /// T-R02G2404-002; FR-R02G2404-008): the authored frame turned by the orbit (``orbitFrame(_:)``), the authored
    /// field of view for the aspect, and the eye on the turned view axis at the larger of the authored distance
    /// (≈ 3.31) and the distance at which every corner of the authored box lies inside the view with ``refitMargin``
    /// per side, so everything inside the box keeps a margin of at least 5 % at every orbit and aspect 0.4 … 2.5; every
    /// corner stays in front of the eye. The target is always the look-at point (the yaw pivot). Near half the nearest
    /// corner's depth (at least 0.001), far 2 past the larger of the farthest corner's depth + 1 and the orbit
    /// backdrop. At the authored orbit it is ``camera(aspect:)``, bit for bit. Presentation only; independent of the
    /// snapshot, the tier and the time.
    public static func camera(aspect: Double, orbit: CrystalQuarryViewOrbit) -> CrystalQuarryCamera {
        let o: CrystalQuarryViewOrbit = orbit.clamped()
        guard o.yaw != 0 || o.pitch != 0 else { return camera(aspect: aspect) }
        let a: Double = usableAspect(aspect)
        let fovY: Double = camera(aspect: a).fovY
        let frame: (target: SIMD3<Double>, back: SIMD3<Double>, up: SIMD3<Double>) = orbitFrame(o)
        let forward: SIMD3<Double> = -frame.back
        let right: SIMD3<Double> = unit(cross(forward, frame.up))
        let up: SIMD3<Double> = cross(right, forward)
        let tanHalf: Double = tan(fovY / 2)
        let limit: Double = 1 - 2 * refitMargin
        var distance: Double = authoredDistance
        for index in 0..<8 {
            let r: SIMD3<Double> = corner(index) - frame.target
            let along: Double = dot(r, forward)
            let vertical: Double = abs(dot(r, up)) / (limit * tanHalf) - along
            let horizontal: Double = abs(dot(r, right)) / (limit * tanHalf * a) - along
            distance = max(distance, vertical, horizontal)
        }
        let eyePoint: SIMD3<Double> = frame.target + frame.back * distance
        var nearest: Double = Double.infinity
        var farthest: Double = 0
        for index in 0..<8 {
            let depth: Double = dot(corner(index) - eyePoint, forward)
            nearest = min(nearest, depth)
            farthest = max(farthest, depth)
        }
        let near: Double = max(nearest * 0.5, 1e-3)
        let far: Double = max(farthest + 1, distance + orbitBackdropOffset) + 2
        let view: Mat4 = Mat4.lookAt(eye: vec(eyePoint), target: vec(frame.target), up: vec(up))
        let projection: Mat4 = Mat4.perspective(fovY: fovY, aspect: a, near: near, far: far)
        return CrystalQuarryCamera(eye: eyePoint, target: frame.target, fovY: fovY, aspect: a, near: near, far: far,
                                   view: view, projection: projection, viewProjection: projection * view)
    }

    /// The authored distance from the eye to the look-at point, |(0, −3.2, 0.85)| ≈ 3.31 (feature 534).
    static var authoredDistance: Double {
        let d: SIMD3<Double> = eye - lookAt
        return dot(d, d).squareRoot()
    }

    /// How far beyond the look-at point an orbit's backdrop stands along the view axis: ``backdropDistance`` − the
    /// authored distance (≈ 4.69; the authored backdrop's offset) (feature 534).
    static var orbitBackdropOffset: Double { backdropDistance - authoredDistance }

    /// `v` turned by `angle` radians about +x (the authored right axis), counter-clockwise seen from +x.
    static func pitched(_ v: SIMD3<Double>, _ angle: Double) -> SIMD3<Double> {
        let c: Double = cos(angle)
        let s: Double = sin(angle)
        return SIMD3(v.x, v.y * c - v.z * s, v.y * s + v.z * c)
    }

    /// `v` turned by `angle` radians about +z, counter-clockwise seen from above.
    static func yawed(_ v: SIMD3<Double>, _ angle: Double) -> SIMD3<Double> {
        let c: Double = cos(angle)
        let s: Double = sin(angle)
        return SIMD3(v.x * c - v.y * s, v.x * s + v.y * c, v.z)
    }

    /// The frame of `orbit` (clamped; feature 534): the look-at point, the unit direction from it back towards the eye
    /// and the unit up direction. The authored frame (back along (0, −3.2, 0.85), up ``viewBasis()``'s) is turned
    /// rigidly by −pitch about +x (so a positive pitch raises the eye; the frame never rolls), then by the yaw about
    /// +z; the look-at point is the pivot and stays put.
    static func orbitFrame(_ orbit: CrystalQuarryViewOrbit)
        -> (target: SIMD3<Double>, back: SIMD3<Double>, up: SIMD3<Double>) {
        let o: CrystalQuarryViewOrbit = orbit.clamped()
        let back0: SIMD3<Double> = unit(eye - lookAt)
        let up0: SIMD3<Double> = viewBasis().up
        let back1: SIMD3<Double> = pitched(back0, -o.pitch)
        let up1: SIMD3<Double> = pitched(up0, -o.pitch)
        return (target: lookAt, back: unit(yawed(back1, o.yaw)), up: unit(yawed(up1, o.yaw)))
    }

    /// `camera`'s unit forward, right and up vectors, read from its view matrix (feature 534): for the authored camera
    /// those of ``viewBasis()`` within rounding.
    public static func viewBasis(_ camera: CrystalQuarryCamera)
        -> (forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>) {
        let v: Mat4 = camera.view
        let right: SIMD3<Double> = SIMD3(v.c0.x, v.c1.x, v.c2.x)
        let up: SIMD3<Double> = SIMD3(v.c0.y, v.c1.y, v.c2.y)
        let forward: SIMD3<Double> = SIMD3(-v.c0.z, -v.c1.z, -v.c2.z)
        return (forward: forward, right: right, up: up)
    }

    /// The eye the board mesh is built for (feature 534): ``eye`` at the authored orbit, else the eye of the orbit's
    /// camera at aspect 1 (an orbit camera's eye moves only along its view axis with the aspect, so the far-first
    /// emission of the solids is the same for every aspect but in extreme cases).
    public static func drawnEye(_ orbit: CrystalQuarryViewOrbit) -> SIMD3<Double> {
        guard !orbit.isAuthored else { return eye }
        return camera(aspect: 1, orbit: orbit).eye
    }

    /// The view axis the board mesh is built for (feature 534): ``viewBasis()``'s forward at the authored orbit, else
    /// the orbit frame's forward (the unit direction from the eye to the look-at point).
    static func drawnForward(_ orbit: CrystalQuarryViewOrbit) -> SIMD3<Double> {
        guard !orbit.isAuthored else { return viewBasis().forward }
        return -orbitFrame(orbit).back
    }

    /// The backdrop quad of `orbit` (feature 534): its centre, the view axis it is perpendicular to, its right and up
    /// directions and its half size. At the authored orbit R02-G24-03's (``backdropCentre()``, ``viewBasis()``,
    /// ``backdropHalf()``); otherwise centred ``orbitBackdropOffset`` beyond the look-at point on the orbit's view
    /// axis, with ``backdropHalf()`` scaled by the largest (eye distance + offset) / ``backdropDistance`` of the
    /// orbit's cameras at ``orbitBackdropAspects`` and by ``orbitBackdropSlack``, so it fills the view of every orbit
    /// camera.
    static func backdropFrame(_ orbit: CrystalQuarryViewOrbit)
        -> (centre: SIMD3<Double>, forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>,
            half: SIMD2<Double>) {
        guard !orbit.isAuthored else {
            let basis: (forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>) = viewBasis()
            return (centre: backdropCentre(), forward: basis.forward, right: basis.right, up: basis.up,
                    half: backdropHalf())
        }
        let frame: (target: SIMD3<Double>, back: SIMD3<Double>, up: SIMD3<Double>) = orbitFrame(orbit)
        let forward: SIMD3<Double> = -frame.back
        let right: SIMD3<Double> = unit(cross(forward, frame.up))
        let up: SIMD3<Double> = cross(right, forward)
        var scale: Double = 1
        for aspect in orbitBackdropAspects {
            let view: CrystalQuarryCamera = camera(aspect: aspect, orbit: orbit)
            let d: SIMD3<Double> = view.eye - view.target
            scale = max(scale, (dot(d, d).squareRoot() + orbitBackdropOffset) / backdropDistance)
        }
        let half: SIMD2<Double> = backdropHalf() * (scale * orbitBackdropSlack)
        return (centre: frame.target + forward * orbitBackdropOffset, forward: forward, right: right, up: up,
                half: half)
    }

    /// The backdrop's centre seen from `orbit` (feature 534): ``backdropFrame(_:)``'s centre; ``backdropCentre()`` at
    /// the authored orbit.
    public static func backdropCentre(orbit: CrystalQuarryViewOrbit) -> SIMD3<Double> {
        backdropFrame(orbit).centre
    }

    /// The unit edges the preview's split would add (feature 534, clarification Q2): for an accepted preview with a
    /// split record, the unit edges between cells of the piece it divides (the piece holding the recorded piece name
    /// after the snapshot's planned splits) on different sides of the recorded plane, ascending by (a, b); empty
    /// without a preview, for a refused one or one without a split.
    public static func previewFractures(_ snapshot: CrystalQuarrySceneSnapshot) -> [CrystalQuarryEdge] {
        guard let preview = snapshot.preview, preview.isAccepted, let split = preview.split else { return [] }
        let divided: (cells: [Cell], edges: Set<EdgeKey>) = Layout.divided(
            snapshot, step: snapshot.plan.splits.count, piece: split.piece, plane: split.plane)
        var edges: [CrystalQuarryEdge] = []
        for key in divided.edges { edges.append(CrystalQuarryEdge(key.a, key.b)) }
        edges.sort { p, q in p.a != q.a ? p.a < q.a : p.b < q.b }
        return edges
    }

    /// The line of the ghost fracture on `edge` (feature 534): the cell boundary between its cells on the front face,
    /// ``previewFractureLift`` in front, oriented as R02-G24-03's fracture lines (a vertical edge from its bottom up, a
    /// horizontal edge from its west end east).
    static func previewEdgeLine(_ edge: CrystalQuarryEdge, _ layout: Layout)
        -> (from: SIMD3<Double>, to: SIMD3<Double>) {
        let y: Double = frontY - previewFractureLift
        let u: Double = Double(edge.a.column)
        let v: Double = Double(edge.a.row)
        if edge.isVertical {
            return (layout.lattice(u + 0.5, v + 0.5, y: y), layout.lattice(u + 0.5, v - 0.5, y: y))
        }
        return (layout.lattice(u - 0.5, v + 0.5, y: y), layout.lattice(u + 0.5, v + 0.5, y: y))
    }

    /// The shares of a unit edge the ``previewDashes`` dashes of a ghost fracture span (feature 534): dash k spans
    /// (k + (1 − duty) / 2) / n … (k + (1 + duty) / 2) / n, duty ``previewDuty``.
    public static func previewDashShares() -> [(start: Double, end: Double)] {
        let n: Int = max(previewDashes, 1)
        var shares: [(start: Double, end: Double)] = []
        for k in 0..<n {
            shares.append((start: (Double(k) + (1 - previewDuty) / 2) / Double(n),
                           end: (Double(k) + (1 + previewDuty) / 2) / Double(n)))
        }
        return shares
    }

    /// The ghost lifts of the preview (feature 534, clarification Q3): for an accepted preview, each `lift` and
    /// `unlift` action on the lattice in order, with its piece's cells (by the snapshot's piece names, in drawing
    /// order) and the height its dashed outline is drawn at — ``ghostLift`` for a lift (where the planned lift would
    /// raise it), 0 for an unlift (where it would rest); empty without a preview or for a refused one.
    public static func previewLifts(_ snapshot: CrystalQuarrySceneSnapshot)
        -> [(cells: [CrystalQuarryCell], lift: Double)] {
        previewLifts(Layout(snapshot))
    }

    /// ``previewLifts(_:)`` from a layout.
    static func previewLifts(_ layout: Layout) -> [(cells: [Cell], lift: Double)] {
        guard let preview = layout.snapshot.preview, preview.isAccepted else { return [] }
        var ghosts: [(cells: [Cell], lift: Double)] = []
        for action in preview.actions {
            switch action {
            case .lift(let cell) where layout.contains(cell):
                ghosts.append((cells: layout.pieceCells[layout.pieceOf(cell)] ?? [], lift: ghostLift))
            case .unlift(let cell) where layout.contains(cell):
                ghosts.append((cells: layout.pieceCells[layout.pieceOf(cell)] ?? [], lift: 0))
            default:
                continue
            }
        }
        return ghosts
    }

    /// Draws the ghosts of the snapshot's accepted preview (feature 534): every ghost fracture edge as
    /// ``previewDashes`` fracture-ghost dashes ``fractureShare``·s wide (a_uv.y the dash's share of the edge), then
    /// every ghost lift as a dashed lift outline (value 0) at its height; nothing without a preview or for a refused
    /// one.
    static func ghosts(_ parts: inout Parts, _ layout: Layout) throws(MeshError) {
        let width: Double = fractureShare * layout.s
        let lineCode: Double = code(.fractureGhost)
        let shares: [(start: Double, end: Double)] = previewDashShares()
        for edge in previewFractures(layout.snapshot) {
            let ends: (from: SIMD3<Double>, to: SIMD3<Double>) = previewEdgeLine(edge, layout)
            let run: SIMD3<Double> = ends.to - ends.from
            for share in shares {
                try parts.line(from: ends.from + run * share.start, to: ends.from + run * share.end, width: width,
                               code: lineCode, start: share.start, end: share.end)
            }
        }
        for ghost in previewLifts(layout) {
            try outline(ghost.cells, lift: ghost.lift, value: 0, broken: false, &parts, layout)
        }
    }

    /// The centre of the inspection ring (feature 534): the inspected cell's front-face centre at its drawn height,
    /// ``inspectLift`` in front; nil without an inspection or for a cell off the lattice.
    public static func inspectionCentre(_ snapshot: CrystalQuarrySceneSnapshot) -> SIMD3<Double>? {
        let layout: Layout = Layout(snapshot)
        guard let cell = snapshot.inspected, layout.contains(cell) else { return nil }
        return layout.front(cell) + SIMD3(0, -inspectLift, 0)
    }

    /// Draws the inspection ring (feature 534): a `pipHollow` ring of half ``inspectRing``·s at
    /// ``inspectionCentre(_:)``; nothing without an inspection or for a cell off the lattice.
    static func inspection(_ parts: inout Parts, _ layout: Layout) throws(MeshError) {
        guard let cell = layout.snapshot.inspected, layout.contains(cell) else { return }
        let half: Double = inspectRing * layout.s
        try parts.shapeQuad(centre: layout.front(cell) + SIMD3(0, -inspectLift, 0), u: flatU, v: flatV,
                            half: SIMD2(half, half), code: code(.pipHollow))
    }

    // MARK: Building

    /// `a` mixed toward `b` by `t` (clamped to 0 … 1; non-finite as 0), alpha 1.
    static func mix(_ a: Vec4, _ b: Vec4, _ t: Double) -> Vec4 {
        let u: Double = t.isFinite ? min(max(t, 0), 1) : 0
        return Vec4(a.x + (b.x - a.x) * u, a.y + (b.y - a.y) * u, a.z + (b.z - a.z) * u, 1)
    }

    /// `a`'s colour scaled by `t` (clamped to 0 … 1), alpha 1.
    static func scaled(_ a: Vec4, _ t: Double) -> Vec4 {
        let u: Double = t.isFinite ? min(max(t, 0), 1) : 0
        return Vec4(a.x * u, a.y * u, a.z * u, 1)
    }

    /// The length of `v`.
    static func length(_ v: SIMD3<Double>) -> Double { (v.x * v.x + v.y * v.y + v.z * v.z).squareRoot() }

    /// The unit vector along `v` ((0, 0, 1) for a zero vector).
    static func unit(_ v: SIMD3<Double>) -> SIMD3<Double> {
        let size: Double = length(v)
        return size > 0 ? v / size : SIMD3(0, 0, 1)
    }

    /// The cross product a × b.
    static func cross(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
    }

    /// The dot product a · b.
    static func dot(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double { a.x * b.x + a.y * b.y + a.z * b.z }

    /// `v` as a `Vec3`.
    static func vec(_ v: SIMD3<Double>) -> Vec3 { Vec3(v.x, v.y, v.z) }

    /// A fracture or chunk edge as an ordered pair of neighbouring cells (a < b), the key of the broken marks.
    struct EdgeKey: Hashable {
        /// The lower cell.
        let a: Cell
        /// The higher cell.
        let b: Cell
    }

    /// The snapshot read once per mesh: the lattice, pieces, lifts, line owners and failure marks (see the header).
    struct Layout {
        /// The snapshot drawn.
        let snapshot: Snapshot
        /// The lattice width W.
        let width: Int
        /// The lattice height H.
        let height: Int
        /// The fit scale s.
        let s: Double
        /// The lift of the lifted pieces.
        let lift: Double
        /// Whether the play is committed (won, failed or result).
        let committed: Bool
        /// The cells in drawing order.
        let order: [Cell]
        /// The drawing rank of every cell, by row · W + column.
        let rank: [Int]
        /// The lifted piece names.
        let lifted: Set<Cell>
        /// The lifted piece names in drawing order (lowest row from H − 1 up, ties by name).
        let liftedOrder: [Cell]
        /// Every piece's cells in drawing order, by name.
        let pieceCells: [Cell: [Cell]]
        /// The chunk edges as cell pairs, in the snapshot's order.
        let chunkEdges: [(a: Cell, b: Cell)]
        /// The fracture edges as cell pairs, in the snapshot's order.
        let fractureEdges: [(a: Cell, b: Cell)]
        /// The fracture edges marked broken (the failing step's lines).
        let brokenEdges: Set<EdgeKey>
        /// The seam marked broken (cleaved), or nil.
        let brokenSeam: Int?
        /// The node marked broken (buried or carried), or nil.
        let brokenNode: Int?
        /// The lifted piece whose outline is broken (carried), or nil.
        let brokenLifted: Cell?
        /// The cells of a remaining piece's broken outline (energy: the split piece; collapse: the unsupported
        /// piece), in drawing order; empty when none.
        let failureOutline: [Cell]
        /// The name cell of the collapse cross, or nil.
        let failureCross: Cell?

        /// The layout of `snapshot`.
        init(_ snapshot: Snapshot) {
            typealias G = CrystalQuarrySceneGeometry
            self.snapshot = snapshot
            width = max(snapshot.level.width, 1)
            height = max(snapshot.level.height, 1)
            s = snapshot.fitScale
            lift = G.lift(snapshot)
            committed = snapshot.isCommitted
            order = G.cellOrder(width: width, height: height)
            var rank: [Int] = Array(repeating: 0, count: width * height)
            for (k, cell) in order.enumerated() { rank[cell.row * width + cell.column] = k }
            self.rank = rank
            lifted = Set(snapshot.report.lifted)
            var cells: [Cell: [Cell]] = [:]
            let pieces: [[Cell]] = snapshot.report.pieces
            for cell in order {
                let name: Cell = pieces.indices.contains(cell.row) && pieces[cell.row].indices.contains(cell.column)
                    ? pieces[cell.row][cell.column] : cell
                cells[name, default: []].append(cell)
            }
            pieceCells = cells
            var names: [Cell] = []
            for name in snapshot.report.lifted where cells[name] != nil { names.append(name) }
            var lowest: [Cell: Int] = [:]
            for name in names {
                var row: Int = 0
                for cell in cells[name] ?? [] { row = max(row, cell.row) }
                lowest[name] = row
            }
            names.sort { a, b in
                let ra: Int = lowest[a] ?? 0
                let rb: Int = lowest[b] ?? 0
                return ra != rb ? ra > rb : a < b
            }
            liftedOrder = names
            var chunkList: [(a: Cell, b: Cell)] = []
            for edge in snapshot.chunkEdges { chunkList.append((edge.a, edge.b)) }
            chunkEdges = chunkList
            var fractureList: [(a: Cell, b: Cell)] = []
            for edge in snapshot.fractureEdges { fractureList.append((edge.a, edge.b)) }
            fractureEdges = fractureList
            // Failure marks (only on a failed play).
            var broken: Set<EdgeKey> = []
            var seam: Int?
            var node: Int?
            var liftedPiece: Cell?
            var outline: [Cell] = []
            var cross: Cell?
            if G.marksFailure(snapshot), let failure = snapshot.failure {
                switch failure {
                case .energy(let step, let plane, let piece, _, _):
                    let divided: (cells: [Cell], edges: Set<EdgeKey>) = Layout.divided(snapshot, step: step,
                                                                                       piece: piece, plane: plane)
                    broken = divided.edges
                    outline = Layout.ordered(divided.cells, order)
                case .cleaved(let step, let crossed):
                    seam = crossed
                    if snapshot.report.steps.indices.contains(step) {
                        let split: CrystalQuarrySplit = snapshot.report.steps[step].split
                        broken = Layout.divided(snapshot, step: step, piece: split.piece, plane: split.plane).edges
                    }
                case .carried(let piece, let carried):
                    liftedPiece = piece
                    node = carried
                case .collapse(let piece):
                    outline = cells[piece] ?? []
                    cross = outline.isEmpty ? nil : piece
                case .buried(let buried):
                    node = buried
                }
            }
            brokenEdges = broken
            brokenSeam = seam
            brokenNode = node
            brokenLifted = liftedPiece
            failureOutline = outline
            failureCross = cross
        }

        /// The cells of the piece step `step` divided (the piece holding `piece` after the earlier splits) and the
        /// unit edges between its cells on different sides of `plane` (the step's fracture lines).
        static func divided(_ snapshot: Snapshot, step: Int, piece: Cell, plane: CrystalQuarryPlane)
            -> (cells: [Cell], edges: Set<EdgeKey>) {
            let level: CrystalQuarryLevel = snapshot.level
            guard level.contains(piece) else { return ([], []) }
            let earlier: [CrystalQuarrySplit] = Array(snapshot.plan.splits.prefix(max(step, 0)))
            let before: [[Cell]] = CrystalQuarryRock.pieces(level, splits: earlier)
            guard before.indices.contains(piece.row), before[piece.row].indices.contains(piece.column) else {
                return ([], [])
            }
            let name: Cell = before[piece.row][piece.column]
            var cells: [Cell] = []
            var edges: Set<EdgeKey> = []
            for row in 0..<level.height {
                for column in 0..<level.width where before[row][column] == name {
                    let cell: Cell = Cell(column: column, row: row)
                    cells.append(cell)
                    for next in [Cell(column: column + 1, row: row), Cell(column: column, row: row + 1)]
                    where level.contains(next) && before[next.row][next.column] == name
                        && plane.isLow(cell) != plane.isLow(next) {
                        edges.insert(EdgeKey(a: cell, b: next))
                    }
                }
            }
            return (cells, edges)
        }

        /// `cells` sorted by drawing order.
        static func ordered(_ cells: [Cell], _ order: [Cell]) -> [Cell] {
            let set: Set<Cell> = Set(cells)
            var result: [Cell] = []
            for cell in order where set.contains(cell) { result.append(cell) }
            return result
        }

        /// Whether `cell` lies on the lattice.
        func contains(_ cell: Cell) -> Bool {
            cell.column >= 0 && cell.column < width && cell.row >= 0 && cell.row < height
        }

        /// row · W + column of an on-lattice `cell`.
        func linear(_ cell: Cell) -> Int { cell.row * width + cell.column }

        /// The piece name of `cell` (the cell itself off the lattice).
        func pieceOf(_ cell: Cell) -> Cell {
            let pieces: [[Cell]] = snapshot.report.pieces
            guard contains(cell), pieces.indices.contains(cell.row),
                  pieces[cell.row].indices.contains(cell.column) else { return cell }
            return pieces[cell.row][cell.column]
        }

        /// The chunk of `cell` (−1 off the lattice).
        func chunk(_ cell: Cell) -> Int {
            let chunks: [[Int]] = snapshot.report.chunks
            guard contains(cell), chunks.indices.contains(cell.row),
                  chunks[cell.row].indices.contains(cell.column) else { return -1 }
            return chunks[cell.row][cell.column]
        }

        /// Whether `cell` lies in a lifted piece.
        func isLifted(_ cell: Cell) -> Bool { contains(cell) && lifted.contains(pieceOf(cell)) }

        /// `cell`'s front-face centre at its place (unlifted).
        func place(_ cell: Cell) -> SIMD3<Double> {
            CrystalQuarrySceneGeometry.centre(cell, width: width, height: height, scale: s)
        }

        /// `cell`'s front-face centre at its drawn height.
        func front(_ cell: Cell) -> SIMD3<Double> {
            place(cell) + SIMD3(0, 0, isLifted(cell) ? lift : 0)
        }

        /// The point of lattice coordinates (u, v) (cell (c, r)'s centre at (c, r)) on the plane `y`.
        func lattice(_ u: Double, _ v: Double, y: Double) -> SIMD3<Double> {
            SIMD3((u + 0.5 - Double(width) / 2) * s, y,
                  CrystalQuarrySceneGeometry.slabBase + (Double(height) - v - 0.5) * s)
        }

        /// Node `index`'s gem centre at its drawn height, 0.006 in front of the face.
        func gemCentre(_ index: Int) -> SIMD3<Double> {
            guard snapshot.level.nodes.indices.contains(index) else { return place(Cell(column: 0, row: 0)) }
            return front(snapshot.level.nodes[index].cell) + SIMD3(0, -CrystalQuarrySceneGeometry.gemLift, 0)
        }

        /// Node `index`'s seam end at its drawn height, 0.004 in front of the face.
        func seamEnd(_ index: Int) -> SIMD3<Double> {
            guard snapshot.level.nodes.indices.contains(index) else { return place(Cell(column: 0, row: 0)) }
            return front(snapshot.level.nodes[index].cell) + SIMD3(0, -CrystalQuarrySceneGeometry.seamLift, 0)
        }

        /// The lifted piece a seam is drawn with (its first node's when lifted, else its second node's), or nil when
        /// both nodes remain.
        func seamOwner(_ seam: CrystalQuarrySeam) -> Cell? {
            let nodes: [CrystalQuarryNode] = snapshot.level.nodes
            guard nodes.indices.contains(seam.a), nodes.indices.contains(seam.b) else { return nil }
            if isLifted(nodes[seam.a].cell) { return pieceOf(nodes[seam.a].cell) }
            if isLifted(nodes[seam.b].cell) { return pieceOf(nodes[seam.b].cell) }
            return nil
        }

        /// The key of fracture edge `index`.
        func fractureKey(_ index: Int) -> EdgeKey {
            guard fractureEdges.indices.contains(index) else {
                return EdgeKey(a: Cell(column: -1, row: -1), b: Cell(column: -1, row: -1))
            }
            return EdgeKey(a: fractureEdges[index].a, b: fractureEdges[index].b)
        }

        /// Whether fracture edge `index` is drawn with a lifted piece (both its cells lifted).
        func fractureOwnerLifted(_ index: Int) -> Bool {
            guard fractureEdges.indices.contains(index) else { return false }
            return isLifted(fractureEdges[index].a) && isLifted(fractureEdges[index].b)
        }

        /// The line of edge `index` (a fracture or a chunk edge) on the front face, 0.002 (fracture) or 0.001 (chunk
        /// edge) in front: the cell boundary between its cells, raised by the lift when both cells are lifted.
        func edgeLine(_ index: Int, fracture: Bool) -> (from: SIMD3<Double>, to: SIMD3<Double>) {
            let list: [(a: Cell, b: Cell)] = fracture ? fractureEdges : chunkEdges
            let y: Double = CrystalQuarrySceneGeometry.frontY - (fracture ? CrystalQuarrySceneGeometry.fractureLift
                : CrystalQuarrySceneGeometry.chunkEdgeLift)
            guard list.indices.contains(index) else {
                let p: SIMD3<Double> = lattice(0, 0, y: y)
                return (p, p)
            }
            let edge: (a: Cell, b: Cell) = list[index]
            let raise: Double = isLifted(edge.a) && isLifted(edge.b) ? lift : 0
            let u: Double = Double(edge.a.column)
            let v: Double = Double(edge.a.row)
            let from: SIMD3<Double>
            let to: SIMD3<Double>
            if edge.b.row == edge.a.row {
                from = lattice(u + 0.5, v + 0.5, y: y)
                to = lattice(u + 0.5, v - 0.5, y: y)
            } else {
                from = lattice(u - 0.5, v + 0.5, y: y)
                to = lattice(u + 0.5, v + 0.5, y: y)
            }
            return (from + SIMD3(0, 0, raise), to + SIMD3(0, 0, raise))
        }

        /// The midpoint of edge `index`'s line.
        func edgeMidpoint(_ index: Int, fracture: Bool) -> SIMD3<Double> {
            let line: (from: SIMD3<Double>, to: SIMD3<Double>) = edgeLine(index, fracture: fracture)
            return (line.from + line.to) / 2
        }

        /// The chunk-edge and fracture indices drawn with each cell (by row · W + column): an edge between two
        /// remaining cells with the later-drawn one, between a remaining and a lifted cell with the remaining one,
        /// between two lifted cells with the one whose piece is drawn later (then the later-drawn cell of it).
        func lineOwners() -> (chunk: [[Int]], fracture: [[Int]]) {
            var liftedRank: [Cell: Int] = [:]
            for (k, name) in liftedOrder.enumerated() { liftedRank[name] = k }
            func owner(_ a: Cell, _ b: Cell) -> Int? {
                guard contains(a), contains(b) else { return nil }
                let la: Bool = isLifted(a)
                let lb: Bool = isLifted(b)
                if la != lb { return linear(la ? b : a) }
                if la {
                    let ra: Int = liftedRank[pieceOf(a)] ?? 0
                    let rb: Int = liftedRank[pieceOf(b)] ?? 0
                    if ra != rb { return linear(ra > rb ? a : b) }
                }
                return linear(rank[linear(a)] > rank[linear(b)] ? a : b)
            }
            var chunk: [[Int]] = Array(repeating: [], count: width * height)
            var fracture: [[Int]] = Array(repeating: [], count: width * height)
            for (index, edge) in chunkEdges.enumerated() {
                if let key = owner(edge.a, edge.b) { chunk[key].append(index) }
            }
            for (index, edge) in fractureEdges.enumerated() {
                if let key = owner(edge.a, edge.b) { fracture[key].append(index) }
            }
            return (chunk, fracture)
        }
    }

    /// A solid group collected before emission: vertices (position, unit normal, a_uv) and triangles, emitted with the
    /// triangles facing away from the eye first and then the rest, each pass far to near (by the centroid's depth
    /// along the view axis, ties in insertion order), so a near part covers a far one.
    struct Batch {
        /// The vertices: position, unit normal, a_uv.x and a_uv.y.
        var vertices: [(p: SIMD3<Double>, n: SIMD3<Double>, code: Double, local: Double)] = []
        /// The triangles as vertex indices.
        var triangles: [SIMD3<Int>] = []

        /// Adds a vertex and returns its index.
        mutating func vertex(_ p: SIMD3<Double>, normal: SIMD3<Double>, code: Double, local: Double) -> Int {
            vertices.append((p, normal, code, local))
            return vertices.count - 1
        }

        /// Adds a triangle (indices below 0 are skipped).
        mutating func triangle(_ a: Int, _ b: Int, _ c: Int) {
            guard a >= 0, b >= 0, c >= 0 else { return }
            triangles.append(SIMD3(a, b, c))
        }

        /// Adds the quad a, b, c, d as two triangles.
        mutating func quad(_ a: Int, _ b: Int, _ c: Int, _ d: Int) {
            triangle(a, b, c)
            triangle(a, c, d)
        }

        /// Adds a flat face (four corners in order) with one normal.
        mutating func face(_ corners: [SIMD3<Double>], normal: SIMD3<Double>, code: Double, local: Double) {
            var ids: [Int] = []
            for corner in corners { ids.append(vertex(corner, normal: normal, code: code, local: local)) }
            quad(ids[0], ids[1], ids[2], ids[3])
        }

        /// Emits the group into `parts` (see the type's documentation), each triangle wound counter-clockwise seen
        /// from the side its mean normal points to.
        func emit(into parts: inout Parts) throws(MeshError) {
            typealias G = CrystalQuarrySceneGeometry
            // Feature 534: the drawn eye and view axis of the snapshot's orbit (the authored ones by default).
            let forward: SIMD3<Double> = parts.forward
            let eye: SIMD3<Double> = parts.eye
            var keyed: [(index: Int, back: Bool, depth: Double)] = []
            for (index, t) in triangles.enumerated() {
                let outward: SIMD3<Double> = vertices[t.x].n + vertices[t.y].n + vertices[t.z].n
                let middle: SIMD3<Double> = (vertices[t.x].p + vertices[t.y].p + vertices[t.z].p) / 3
                let back: Bool = G.dot(outward, eye - middle) <= 0
                keyed.append((index, back, G.dot(middle - eye, forward)))
            }
            keyed.sort { a, b in
                if a.back != b.back { return a.back }
                if a.depth != b.depth { return a.depth > b.depth }
                return a.index < b.index
            }
            for key in keyed {
                let t: SIMD3<Int> = triangles[key.index]
                let a = vertices[t.x]
                let b = vertices[t.y]
                let c = vertices[t.z]
                let ia: UInt32 = try parts.vertex(a.p, slot: a.n, code: a.code, local: a.local)
                let ib: UInt32 = try parts.vertex(b.p, slot: b.n, code: b.code, local: b.local)
                let ic: UInt32 = try parts.vertex(c.p, slot: c.n, code: c.code, local: c.local)
                try parts.triangle((ia, ib, ic), a.p, b.p, c.p, facing: a.n + b.n + c.n)
            }
        }
    }

    /// Collects vertices with fallback colours and triangles wound counter-clockwise seen from the side they face.
    struct Parts {
        /// The mesh being built.
        var builder: MeshBuilder = MeshBuilder()
        /// One colour per welded vertex.
        var colours: [Vec4] = []
        /// The eye the solids are emitted for, far triangles first (feature 534: ``drawnEye(_:)`` of the snapshot's
        /// orbit; the authored eye by default).
        var eye: SIMD3<Double> = CrystalQuarrySceneGeometry.eye
        /// The view axis the solids are sorted along (feature 534: ``drawnForward(_:)`` of the snapshot's orbit; the
        /// authored one by default).
        var forward: SIMD3<Double> = CrystalQuarrySceneGeometry.viewBasis().forward
        /// The side flats and lines face: toward the camera (−y).
        static let toward: SIMD3<Double> = SIMD3(0, -1, 0)
        /// The zero vector.
        static let zero: SIMD3<Double> = SIMD3(0, 0, 0)
        /// The quad-local corners of a flat, in order.
        static let local: [SIMD3<Double>] = [SIMD3(-1, -1, 0), SIMD3(1, -1, 0), SIMD3(1, 1, 0), SIMD3(-1, 1, 0)]

        /// Adds (or welds) a vertex at `p` with a_normal `slot` and uv (`code`, `local`); its fallback colour is
        /// `colour` (default the decoded material's palette colour, the broken colour when broken).
        mutating func vertex(_ p: SIMD3<Double>, slot: SIMD3<Double>, code: Double, local: Double,
                             colour: Vec4? = nil) throws(MeshError) -> UInt32 {
            typealias G = CrystalQuarrySceneGeometry
            let id: UInt32 = try builder.vertex(G.vec(p), normal: G.vec(slot), uv: Vec2(code, local))
            if Int(id) == colours.count {
                let decoded = CrystalQuarryMaterial.decode(code)
                let tint: Vec4 = colour
                    ?? (decoded.broken ? CrystalQuarryPalette.broken : decoded.material.colour(value: decoded.value))
                colours.append(Vec4(min(max(tint.x, 0), 1), min(max(tint.y, 0), 1), min(max(tint.z, 0), 1), 1))
            }
            return id
        }

        /// Adds the triangle wound counter-clockwise seen from the side `facing` points to; degenerate triangles are
        /// skipped.
        mutating func triangle(_ ids: (UInt32, UInt32, UInt32), _ pa: SIMD3<Double>, _ pb: SIMD3<Double>,
                               _ pc: SIMD3<Double>, facing: SIMD3<Double>) throws(MeshError) {
            if ids.0 == ids.1 || ids.1 == ids.2 || ids.0 == ids.2 { return }
            let n: SIMD3<Double> = CrystalQuarrySceneGeometry.cross(pb - pa, pc - pa)
            let side: Double = CrystalQuarrySceneGeometry.dot(n, facing)
            if side > 0 {
                try builder.triangle(ids.0, ids.1, ids.2)
            } else if side < 0 {
                try builder.triangle(ids.0, ids.2, ids.1)
            }
        }

        /// A quad (corners in order) facing `facing`, with uv (`code`, `local[k]`), a_normal per corner `normals`
        /// (default zero), in per-corner `colours` (default the code's).
        mutating func quad(_ p: [SIMD3<Double>], code: Double, local: [Double], colours tints: [Vec4]? = nil,
                           normals: [SIMD3<Double>]? = nil, facing: SIMD3<Double> = Parts.toward) throws(MeshError) {
            var ids: [UInt32] = []
            for k in 0..<4 {
                ids.append(try vertex(p[k], slot: normals?[k] ?? Parts.zero, code: code, local: local[k],
                                      colour: tints?[k]))
            }
            try triangle((ids[0], ids[1], ids[2]), p[0], p[1], p[2], facing: facing)
            try triangle((ids[0], ids[2], ids[3]), p[0], p[2], p[3], facing: facing)
        }

        /// A quad of half `half` around `centre` in the plane of the unit axes `u` and `v` (facing u × v): the corners
        /// at ±half, a_normal (±1, ±1, 0) the quad-local coordinate, a_uv.y 0.
        mutating func shapeQuad(centre: SIMD3<Double>, u: SIMD3<Double>, v: SIMD3<Double>, half: SIMD2<Double>,
                                code: Double) throws(MeshError) {
            let a: SIMD3<Double> = u * half.x
            let b: SIMD3<Double> = v * half.y
            try quad([centre - a - b, centre + a - b, centre + a + b, centre - a + b], code: code, local: [0, 0, 0, 0],
                     normals: Parts.local, facing: CrystalQuarrySceneGeometry.cross(u, v))
        }

        /// A plate facing the camera: a quad spanning exactly x `left` … `right` and z `low` … `high` in the plane
        /// `y`, a_normal (±1, ±1, 0) at its corners.
        mutating func plate(left: Double, right: Double, low: Double, high: Double, y: Double,
                            code: Double) throws(MeshError) {
            try quad([SIMD3(left, y, low), SIMD3(right, y, low), SIMD3(right, y, high), SIMD3(left, y, high)],
                     code: code, local: [0, 0, 0, 0], normals: Parts.local)
        }

        /// A line from `from` to `to` (both in one plane y = const) `width` wide, facing the camera: a_normal
        /// (−1, 0, 0) on one long edge and (1, 0, 0) on the other, a_uv.y running `start` … `end`. A zero-length
        /// line draws nothing.
        mutating func line(from a: SIMD3<Double>, to b: SIMD3<Double>, width: Double, code: Double, start: Double,
                           end: Double) throws(MeshError) {
            let d: SIMD3<Double> = b - a
            let size: Double = (d.x * d.x + d.z * d.z).squareRoot()
            guard size > 0 else { return }
            let across: SIMD3<Double> = SIMD3(-d.z / size, 0, d.x / size) * (width / 2)
            let left: SIMD3<Double> = SIMD3(-1, 0, 0)
            let right: SIMD3<Double> = SIMD3(1, 0, 0)
            try quad([a - across, b - across, b + across, a + across], code: code, local: [start, end, end, start],
                     normals: [left, left, right, right])
        }

        /// A seam ribbon from `from` to `to`, `width` wide, facing the camera, cut at `samples` (t along it 0 … 1 with
        /// its fracture proximity): a_normal (−1, 0, p) on one long edge and (1, 0, p) on the other, a_uv.y
        /// t · `length`.
        mutating func ribbon(from a: SIMD3<Double>, to b: SIMD3<Double>, samples: [(t: Double, proximity: Double)],
                             width: Double, code: Double, length: Double) throws(MeshError) {
            let d: SIMD3<Double> = b - a
            let size: Double = (d.x * d.x + d.z * d.z).squareRoot()
            guard size > 0, samples.count >= 2 else { return }
            let across: SIMD3<Double> = SIMD3(-d.z / size, 0, d.x / size) * (width / 2)
            for k in 0..<(samples.count - 1) {
                let s0: (t: Double, proximity: Double) = samples[k]
                let s1: (t: Double, proximity: Double) = samples[k + 1]
                let p0: SIMD3<Double> = a + d * s0.t
                let p1: SIMD3<Double> = a + d * s1.t
                try quad([p0 - across, p1 - across, p1 + across, p0 + across], code: code,
                         local: [s0.t * length, s1.t * length, s1.t * length, s0.t * length],
                         normals: [SIMD3(-1, 0, s0.proximity), SIMD3(-1, 0, s1.proximity),
                                   SIMD3(1, 0, s1.proximity), SIMD3(1, 0, s0.proximity)])
            }
        }

        /// A glow annulus facing the camera: ``CrystalQuarrySceneGeometry/glowSides`` sides at `centre` from `inner`
        /// (a_uv.y inner / outer) to `outer` (a_uv.y 1); a_uv.x `factor`, a_normal the kind's slot colour, the fallback
        /// colour the kind's colour.
        mutating func glowBand(centre c: SIMD3<Double>, inner: Double, outer: Double, factor: Double,
                               kind: CrystalQuarryGlowKind) throws(MeshError) {
            let n: Int = CrystalQuarrySceneGeometry.glowSides
            let colour: Vec4 = kind.colour
            let slot: SIMD3<Double> = kind.slot
            let radial: Double = outer > 0 ? min(max(inner / outer, 0), 1) : 0
            for k in 0..<n {
                let a0: Double = 2 * Double.pi * Double(k) / Double(n)
                let a1: Double = 2 * Double.pi * Double(k + 1) / Double(n)
                let e0: SIMD3<Double> = SIMD3(cos(a0), 0, sin(a0))
                let e1: SIMD3<Double> = SIMD3(cos(a1), 0, sin(a1))
                try quad([c + e0 * inner, c + e0 * outer, c + e1 * outer, c + e1 * inner],
                         code: factor, local: [radial, 1, 1, radial], colours: [colour, colour, colour, colour],
                         normals: [slot, slot, slot, slot])
            }
        }

        /// A glow band along `from` … `to` facing the camera: two quads from the centre line (a_uv.y 0) out to
        /// `half` on each side (a_uv.y 1); a_uv.x `factor`, a_normal the kind's slot colour.
        mutating func glowStrip(from a: SIMD3<Double>, to b: SIMD3<Double>, half: Double, factor: Double,
                                kind: CrystalQuarryGlowKind) throws(MeshError) {
            let d: SIMD3<Double> = b - a
            let size: Double = (d.x * d.x + d.z * d.z).squareRoot()
            guard size > 0 else { return }
            let across: SIMD3<Double> = SIMD3(-d.z / size, 0, d.x / size) * half
            let colour: Vec4 = kind.colour
            let slot: SIMD3<Double> = kind.slot
            let tints: [Vec4] = [colour, colour, colour, colour]
            let slots: [SIMD3<Double>] = [slot, slot, slot, slot]
            try quad([a - across, b - across, b, a], code: factor, local: [1, 1, 0, 0], colours: tints,
                     normals: slots)
            try quad([a, b, b + across, a + across], code: factor, local: [0, 0, 1, 1], colours: tints,
                     normals: slots)
        }

        /// The coloured mesh built so far.
        func built() -> CrystalQuarryColouredMesh {
            CrystalQuarryColouredMesh(mesh: builder.build(), colours: colours)
        }
    }
}
