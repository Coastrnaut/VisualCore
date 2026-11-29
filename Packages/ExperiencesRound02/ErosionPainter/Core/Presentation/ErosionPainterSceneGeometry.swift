// ErosionPainterSceneGeometry — feature 523 (R02-G23-03) T-R02G2303-003 (FR-R02G2303-001, 002, 003, 006;
// SC-R02G2303-003; clarifications Q1–Q3, Q5; research R4–R7, R10, R14). The terrain of Erosion Painter, built from a
// snapshot only. The grid lies over the plane z = 0 (x right, y up the grid, z up). One fit rule per level
// (clarification Q1): with s = 1.9 / max(W, H), cell (c, r) has its centre at ((c + 0.5 − W/2)·s,
// 0.05 + (H/2 − r − 0.5)·s); a cell of shown height h has its top at z(h) = 0.02 + 0.02 · min(h − floor, 64) (one
// unit of height is 0.02 at every level; a deposit above floor + 64 draws at the cap, 1.3), so nothing a player does
// changes the scale. Nothing here is consulted by the rules, nothing is re-simulated (the heights, drains, flow and
// deposits are the snapshot's integers of the shown epoch) and nothing depends on the presentation time.
//
// Draw order (research R4): the board mesh is drawn in painter's order with depth testing off and no face culling (the
// window surface of the shared renderer has no depth buffer), in the order of the elements
// (``ErosionPainterElement``):
//    backdrop — one quad perpendicular to the view axis at ``ErosionPainterSceneGeometry/backdropDistance`` from the
//      eye, filling the view for aspects 0.25 … 4 (the sky gradient with its sunset band is the shader's);
//    bedrock — the plate x −0.98 … 0.98, y −0.93 … 1.03 at z = 0;
//    then the terrain cell by cell, back to front (``cellOrder(width:height:)``: rows 0, the far edge, … H − 1; within
//    a row from the outer columns toward the column under the eye, ties west first), each cell with, in this order:
//      skirt — on a board-edge cell the outer skirt from the top's edge down to z = 0;
//      wall — at `level-2` a vertical wall on every edge toward a lower neighbour (nothing at the bevelled tiers);
//      top — the top: at the bevelled tiers an inner square of half 0.35·s tessellated `tier.subdivisions` per side,
//        flat at z(h), and a bevelled rim of 0.15·s whose outer edge meets each neighbour at the mean of the tops
//        touching that point (the board edge at the mean of the on-board tops there, so its own height between
//        corners); at `level-2` one flat quad of half 0.5·s at z(h). A solid group (skirt, wall, top) emits its
//        triangles facing away from the eye first, then the rest, each pass far to near;
//      sediment — when the deposits summed over epochs 1 … e are d > 0, a stipple overlay of half 0.35·s;
//      basin — on a basin cell the hatching overlay of half 0.35·s;
//      canyon — on a canyon cell the dashed outline of half 0.42·s (filled when on target), the chevron of 0.18·s
//        toward its target drain and the ghost frame at z(target);
//      ridge — on a ridge cell the crest (a triangular prism 0.7·s long, 0.1·s high; when worn, two pieces with a
//        0.1·s gap) and the guard line (a frame of half 0.46·s at z(guard));
//      streak — its half of every water streak: first its own outgoing half (drain `toward(d)` or `outlet(i)` with
//        flow F > 0: a ribbon 0.006 above the surface from the top centre to the shared edge, or to the outlet edge),
//        then the incoming half of every donor (north, east, south, west), from the shared edge to the top centre,
//        with at `level-2` the fall strip down the donor's wall; width (0.06 + 0.18 · F / F_max)·s;
//      pool — a pit with F > 0: a pool disc of radius 0.3·s; on a marked flood failure the broken ring of 0.45·s;
//      rain — under a fixed or placed cloud, `tier.rainStreaks` falling streaks from the cloud base to the top;
//    outlet — per outlet a V notch 0.6·s wide on the board edge the outlet cell touches (south first, then east, west,
//      north);
//    cloud — per rain cell, far to near, three overlapping flattened domes (radii 0.3·s, 0.24·s, 0.24·s) at
//      z = 1.42, a fixed one with its anchor bar;
//    weather — one group: `tier.particles` hashed particles in the layer z 1.45 … 1.6 over the grid square;
//    gauge — the ledger bar: the plate x −0.95 … 0.95 at y = −1.12, three segments (ground, reserve, exported) of
//      lengths proportional to the shown ledger over its total and four ticks (both ends, both boundaries);
//    pip — the row at y = −1.24: one pip per canyon cell (filled on target), a gap, one per ridge (filled when held),
//      a gap and the drop (filled when the basin is dry);
//    actionsBar — `budget` bars at y = −1.34, each 1.9 / budget wide with a fifth as gap, 0.035 tall, lit for the
//      actions left;
//    glow — the glow mesh, drawn last and additively (``glow(_:tier:shells:)``).
//
// Failures (clarification Q3) are marked only on a failed play (stage `failed`, or `result` after a failed run),
// never for the predicted failure while playing (as feature 513); the broken mark changes the colour, the shape
// carries it too: flood — a broken pool ring around the flooded basin pit; ridge — the worn ridge's crest and guard
// line; drainage — the first mismatching canyon cell's outline and chevron; depth — the canyon cell's ghost frame.
//
// Vertex streams (clarification Q4's vertex streams, research R7): a_uv.x = ``ErosionPainterMaterial/encode(_:value:
// broken:)``, the material code + 0.25 · value (0 … 1, valued materials only: top, wall and skirt the strata share
// t = (h − floor) / (ceiling − floor); sediment min(d / 4, 1); canyon outline 1 on target; ridge crest 1 when held;
// water, fall and pool F / F_max; rain and weather their phase k / n; ground, reserve and exported their share of the
// ledger; pips 0 canyon, 0.5 ridge, 1 the drop) + 0.5 when broken; the shader reads code = floor(x + 0.001) and broken
// when the remainder is at least 0.375.
//   * Solids (top, wall, skirt, ridge crest, cloud): a_normal the unit surface normal. Top: a_uv.y the wet share
//     F / F_max of the cell (the gloss). Wall, skirt and the bevelled rims (wall-coded): a_uv.y the strata coordinate
//     min(max((z − 0.02) / 0.02, 0), 64) / 64, so a band of 2 height units is 1 / 32. Cloud: a_uv.y the radial share
//     cos φ (1 at the rim, 0 at the apex). Ridge crest: a_uv.y 0.
//   * Ribbons (water, fall): a_normal (−1, 0, 0) on the left edge and (1, 0, 0) on the right; a_uv.y the dash
//     coordinate, 0 at the source centre and D = 1 + ⌊dashFactor · F / F_max⌋ at the receiver centre (an outlet
//     streak reaches D at the board edge), so the shader cuts one dash per unit; a fall runs from D / 2 at its top
//     to D / 2 + D · min(drop / s, 1) at its foot (so a_uv.y stays within 0 … 1.5 · D).
//   * Flats (bedrock, sediment, basin, canyon outline and ghost, chevron, guard line, pool, rain, outlet, anchor,
//     weather, gauge plate, segments, ticks, pips, actions bars): a quad of half (hx, hy) spanning exactly ±hx, ±hy
//     around its centre; a_normal (u, v, 0) its quad-local coordinate −1 … 1 (a chevron's and a notch's v points
//     along the drain or outward, a rain streak's v from −1 at its foot to 1 at the cloud); a_uv.y 0. The shader cuts
//     the shape out by signed distance (stipple and hatching from the quad-local coordinate: their half is 0.35·s at
//     every level, so a hatch every 0.12·s is every 0.343 local units).
//   * Backdrop: a_normal its plane offsets (x, y, 0), a_uv.y the height 0 … 1.
//   * Glow mesh: flat annuli 0.002 above their element facing up; a_normal the glowing element's colour, a_uv.x the
//     shell factor 0 … 1 (1 − (k − 1) / shells for shell k), a_uv.y the radial share 0 … 1.
// Particles and rain offsets come from a fixed integer hash, never a random source. Tiers change only the top
// tessellation and rims, the walls, the dash counts, the rain streaks, the particles and the glow: every element
// centre is the same at every tier. Doubles are used for drawing only. Modelled on `MyceliumArchitectSceneGeometry`
// (feature 513).
//
// Feature 524 (R02-G23-04) T-R02G2304-002 (FR-R02G2304-005, 006, 008, 013, 014; SC-R02G2304-003, 004, 006;
// clarifications Q2, Q3, Q5; research R4, R6, R7) adds, presentation only and modelled on feature 514:
//   * the player's view orbit (``ErosionPainterViewOrbit``, carried by the snapshot) and `camera(aspect:orbit:)`: the
//     authored camera frame (eye, look-at point and up direction) is turned rigidly by the pitch about the authored
//     right axis (+x) through the look-at point (positive raises the eye), then by the yaw about the vertical axis (+z)
//     through the look-at point, so the camera always looks at (0, −0.2, 0.35); the field of view stays the authored
//     one for the aspect and the eye moves along the turned view axis to the larger of the authored distance (≈ 3.38)
//     and the distance at which every corner of the authored box lies inside the view with ``refitMargin`` per side, so
//     everything inside the box (board and relief, clouds, gauge, pips, actions bars) keeps a margin of at least 5 % at
//     every orbit within bounds and every aspect 0.4 … 2.5, and the eye stays in front of every corner. At the authored
//     orbit it is `camera(aspect:)`, bit for bit;
//   * the drawn eye (``drawnEye(_:)``): the solids emit their far triangles first as seen from the orbit's eye, and the
//     backdrop stands perpendicular to the orbit's view axis, ``backdropDistance`` − the authored eye distance beyond
//     the look-at point, enlarged so it fills the view of every orbit camera for the aspects 0.25 … 4
//     (``backdropFrame(_:)``); at the authored orbit both are R02-G23-03's. The cells keep R02-G23-03's drawing order
//     (``cellOrder(width:height:)``) at every orbit;
//   * the ghost streaks of an accepted preview (``ghostStreaks(_:)``, clarification Q3): the previewed final drainage
//     (every cell with flow above 0 in the previewed report's last epoch and a final drain toward a cell on the board
//     or an outlet) as straight segments from the cell's centre to the receiver's centre (to the outlet edge for an
//     outlet), each end ``ghostLift`` above the higher of the shown and the previewed final top there, cut into
//     ``ghostDashes`` dashes (one on an outlet half) of duty ``ghostDuty`` (``ghostDashSegments(from:to:count:)``),
//     each dash a water ribbon (value 0) ``ghostWidth``·s wide whose a_normal carries the ghost mark ``ghostMark`` in
//     y ((±1, 1, 0); the board shader reads only x of a ribbon's a_normal, so it needs no new material or uniform) and
//     whose a_uv.y runs 0 … 1 along the dash. The dashes are the non-colour cue; a refused preview draws nothing
//     ghostly (the refusal is named in words by the presenter);
//   * the inspection ring (FR-R02G2304-005, 013): a `pipHollow` ring of half ``inspectRing``·s ``inspectLift`` above
//     the inspected cell's shown top.
// The ghosts, then the ring, are drawn right after the terrain (before the first outlet, cloud or weather element),
// so over every committed streak and top and under the outlets, the clouds and the gauges. Without a preview and an
// inspection, at the authored orbit, every mesh is R02-G23-03's. The orbit, the tool, the preview and the inspection
// are presentation only: never saved, never read by the rules.
//
// Feature 526 (R02-G23-06) T-R02G2306-004 (FR-R02G2306-004; SC-R02G2306-003; clarification Q2; research R3): `glow` and
// `glowPart` take optional shell levels keyed by `ErosionPainterShellKey` (outlet i, the pool at cell c, the canyon
// outline at cell c), the presenter's eased `ErosionPainterLights.shells`; each shell's a_uv.x is its ring factor times
// its level, a shell fading out keeps being drawn at its element's place until its level reaches 0, and nil levels
// give today's mesh bit for bit.
import Foundation
import VisualCoreMath
import VisualCoreScenes

/// The material codes of the board mesh (a_uv.x, data-model.md's 29 codes), shared with `ErosionPainterShaders`,
/// whose GLSL decodes exactly these values.
enum ErosionPainterMaterial: Int, Sendable, CaseIterable {
    /// 0: the sky backdrop (gradient sky low … sky high with the sunset band).
    case backdrop = 0
    /// 1: the bedrock plate under the terrain.
    case bedrock = 1
    /// 2: a cell top, flat at z(h) (valued: the strata share t).
    case top = 2
    /// 3: a wall or a bevelled rim (valued: the strata share t).
    case wall = 3
    /// 4: the board's outer skirt (valued: the strata share t).
    case skirt = 4
    /// 5: the sediment stipple overlay (valued: min(d / 4, 1)).
    case sediment = 5
    /// 6: the flood basin's hatching overlay.
    case basin = 6
    /// 7: a canyon cell's dashed outline (valued: 1 when on target, filled; broken: drainage).
    case canyonOutline = 7
    /// 8: a canyon cell's ghost frame at its target height (broken: depth).
    case canyonGhost = 8
    /// 9: a canyon cell's chevron toward its target drain (broken: drainage).
    case chevron = 9
    /// 10: a ridge crest (valued: 1 when held; broken: ridge).
    case ridgeCrest = 10
    /// 11: a ridge's guard line at its guarded height (broken: ridge).
    case guardLine = 11
    /// 12: a water streak ribbon (valued: F / F_max).
    case water = 12
    /// 13: a fall strip down a wall at `level-2` (valued: F / F_max).
    case fall = 13
    /// 14: a pool disc in a pit (valued: F / F_max; broken: the flood ring).
    case pool = 14
    /// 15: a falling rain streak (valued: its phase k / n).
    case rain = 15
    /// 16: an outlet notch.
    case outlet = 16
    /// 17: a cloud dome.
    case cloud = 17
    /// 18: the anchor bar of a fixed cloud.
    case anchor = 18
    /// 19: a weather particle (valued: its phase k / n).
    case weather = 19
    /// 20: the ledger gauge's plate.
    case gaugePlate = 20
    /// 21: the ledger's ground segment (valued: its share).
    case ground = 21
    /// 22: the ledger's reserve segment (valued: its share).
    case reserve = 22
    /// 23: the ledger's exported segment (valued: its share).
    case exported = 23
    /// 24: a ledger tick.
    case tick = 24
    /// 25: a filled pip (valued: 0 canyon, 0.5 ridge, 1 the drop).
    case pipFilled = 25
    /// 26: a hollow pip (valued: 0 canyon, 0.5 ridge, 1 the drop).
    case pipHollow = 26
    /// 27: a lit actions bar.
    case actionsLit = 27
    /// 28: an unlit actions bar.
    case actionsUnlit = 28

    /// The scale of a value in a_uv.x: code + 0.25 · value.
    static let valueScale: Double = 0.25
    /// The offset a broken mark adds to a_uv.x.
    static let brokenOffset: Double = 0.5

    /// Whether the material carries a value (see the file header).
    var isValued: Bool {
        switch self {
        case .top, .wall, .skirt, .sediment, .canyonOutline, .ridgeCrest, .water, .fall, .pool, .rain, .weather,
             .ground, .reserve, .exported, .pipFilled, .pipHollow:
            return true
        default:
            return false
        }
    }

    /// Whether the material is drawn as a solid (a unit normal in a_normal).
    var isSolid: Bool {
        switch self {
        case .top, .wall, .skirt, .ridgeCrest, .cloud: return true
        default: return false
        }
    }

    /// Whether the material is a ribbon (a_normal (±1, 0, 0), a_uv.y the dash coordinate).
    var isRibbon: Bool { self == .water || self == .fall }

    /// The a_uv.x of `material` with `value` (clamped to 0 … 1; non-finite as 0; ignored for a material without a
    /// value) and the broken mark: code + 0.25 · value + 0.5 when broken.
    static func encode(_ material: ErosionPainterMaterial, value: Double = 0, broken: Bool = false) -> Double {
        var v: Double = value.isFinite ? min(max(value, 0), 1) : 0
        if !material.isValued { v = 0 }
        return Double(material.rawValue) + valueScale * v + (broken ? brokenOffset : 0)
    }

    /// The material, value and broken mark of an a_uv.x as the shader reads it (code = floor(x + 0.001), broken when
    /// the remainder is at least 0.375; the inverse of ``encode(_:value:broken:)``; an unknown code reads as the
    /// backdrop).
    static func decode(_ x: Double) -> (material: ErosionPainterMaterial, value: Double, broken: Bool) {
        let safe: Double = x.isFinite ? max(x, 0) : 0
        let whole: Double = (safe + 0.001).rounded(.down)
        let fraction: Double = max(safe - whole, 0)
        let broken: Bool = fraction >= 0.375
        let value: Double = min(max((fraction - (broken ? brokenOffset : 0)) / valueScale, 0), 1)
        let material: ErosionPainterMaterial = ErosionPainterMaterial(rawValue: Int(whole)) ?? .backdrop
        return (material, material.isValued ? value : 0, broken)
    }

    /// The flat fallback colour of the material with `value` (the unlit renderer), from ``ErosionPainterPalette``:
    /// a top mixes violet shadow into vermilion by its strata share, a wall or skirt into vermilion deep; the
    /// backdrop gives sky low.
    func colour(value: Double = 0) -> Vec4 {
        typealias P = ErosionPainterPalette
        switch self {
        case .backdrop: return P.skyLow
        case .bedrock: return P.bedrock
        case .top: return ErosionPainterSceneGeometry.mix(P.violetShadow, P.vermilion, value)
        case .wall, .skirt: return ErosionPainterSceneGeometry.mix(P.violetShadow, P.vermilionDeep, value)
        case .sediment: return P.sediment
        case .basin: return P.basin
        case .canyonOutline, .canyonGhost, .chevron: return P.canyon
        case .ridgeCrest, .guardLine: return P.ridge
        case .water, .fall: return P.water
        case .pool: return P.pool
        case .rain, .weather: return P.rain
        case .outlet: return P.outlet
        case .cloud: return P.cloud
        case .anchor: return P.cloudShade
        case .gaugePlate: return P.gaugePlate
        case .ground: return P.ground
        case .reserve: return P.reserve
        case .exported: return P.exported
        case .tick: return P.tick
        case .pipFilled: return P.canyon
        case .pipHollow: return P.tick
        case .actionsLit: return P.actionsLit
        case .actionsUnlit: return P.actionsUnlit
        }
    }
}

/// The kind of a glow shell, which selects its colour (a_normal of the glow mesh).
enum ErosionPainterGlowKind: Int, Sendable, CaseIterable {
    /// A shell around an outlet notch (outlet #FFC857).
    case outlet = 0
    /// A shell around a pool (pool #1A9FB0).
    case pool = 1
    /// A shell around a canyon outline on a won level (canyon #F5E6D3).
    case canyon = 2

    /// The shell's colour (also its fallback colour).
    var colour: Vec4 {
        switch self {
        case .outlet: return ErosionPainterPalette.outlet
        case .pool: return ErosionPainterPalette.pool
        case .canyon: return ErosionPainterPalette.canyon
        }
    }

    /// The colour the shell carries in a_normal.
    var slot: SIMD3<Double> { SIMD3(colour.x, colour.y, colour.z) }
}

/// The camera of one frame: eye, target, lens and the matrices built from them.
public struct ErosionPainterCamera: Sendable, Equatable {
    /// The eye position in world units, (0, −2.3, 3.0).
    public let eye: SIMD3<Double>
    /// The point looked at, (0, −0.2, 0.35).
    public let target: SIMD3<Double>
    /// The vertical field of view in radians (fitted to the authored box at `aspect`).
    public let fovY: Double
    /// The width-to-height ratio used (sanitised to 0.1 … 10; 1 when not finite and positive).
    public let aspect: Double
    /// The near plane distance.
    public let near: Double
    /// The far plane distance.
    public let far: Double
    /// The view matrix.
    public let view: Mat4
    /// The projection matrix.
    public let projection: Mat4
    /// projection · view (upload with `.floats`).
    public let viewProjection: Mat4
}

/// One drawn element of the scene with its place in the drawing order (research R4).
public struct ErosionPainterElement: Sendable, Equatable {
    /// The kind of an element; the per-cell kinds (skirt … rain) are listed in their order within a cell.
    public enum Kind: Int, Sendable, CaseIterable {
        /// The sky backdrop.
        case backdrop = 0
        /// The bedrock plate.
        case bedrock = 1
        /// A board-edge cell's skirt.
        case skirt = 2
        /// A cell's vertical walls (drawn at `level-2` only).
        case wall = 3
        /// A cell's top with its bevelled rim.
        case top = 4
        /// A cell's sediment stipple.
        case sediment = 5
        /// A basin cell's hatching.
        case basin = 6
        /// A canyon cell's outline, chevron and ghost (`item` the canyon index).
        case canyon = 7
        /// A ridge's crest and guard line (`item` the ridge index).
        case ridge = 8
        /// A streak half drawn with `cell` (`item` the source cell's index row · W + column).
        case streak = 9
        /// A pool (and the flood ring).
        case pool = 10
        /// The rain streaks falling onto `cell`.
        case rain = 11
        /// An outlet notch (`item` the outlet index).
        case outlet = 12
        /// A cloud over `cell` (`item` 1 fixed, 0 placed).
        case cloud = 13
        /// The weather particles (one group).
        case weather = 14
        /// The ledger gauge.
        case gauge = 15
        /// A pip of the row (`item` its slot).
        case pip = 16
        /// An actions bar (`item` the bar).
        case actionsBar = 17
        /// A glow shell group of the glow mesh (`item` its glow kind's raw value).
        case glow = 18
    }

    /// The kind.
    public let kind: Kind
    /// The index within its kind, in drawing order.
    public let index: Int
    /// The cell the element is drawn with (nil for elements not drawn with a cell).
    public let cell: ErosionPainterCell?
    /// The item the element draws (see ``Kind``; 0 for the single elements).
    public let item: Int
    /// The element's centre in world units.
    public let centre: SIMD3<Double>

    /// An element of the given values.
    public init(kind: Kind, index: Int, cell: ErosionPainterCell?, item: Int, centre: SIMD3<Double>) {
        self.kind = kind
        self.index = index
        self.cell = cell
        self.item = item
        self.centre = centre
    }
}

/// A point of the CPU reference (clarification Q5).
public struct ErosionPainterReferencePoint: Sendable, Equatable {
    /// What the point marks.
    public enum Kind: Int, Sendable, CaseIterable {
        /// The grid centre, (0, 0.05, 0).
        case gridCentre = 0
        /// The top centre of the highest shown cell (the first in row order), at z(h).
        case highestTop = 1
        /// An outlet notch's centre.
        case outlet = 2
        /// A point on a ridge crest (0.2·s west of the cell centre, 0.04·s up: on the crest whole or worn).
        case ridge = 3
        /// A basin cell's centre on its hatching.
        case basin = 4
        /// A cloud's centre (mid-height of its main dome).
        case cloud = 5
        /// The midpoint of the source half of the streak of largest flow (on the flat inner top at every tier).
        case streak = 6
        /// The ledger plate's left margin, (−0.925, −1.12, 0).
        case ledgerMargin = 7
        /// The first actions bar's centre.
        case actionsBar = 8
    }

    /// What the point marks.
    public let kind: Kind
    /// The index within its kind (outlet, ridge, basin cell or cloud; 0 for the single points).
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
public struct ErosionPainterColouredMesh: Sendable, Equatable {
    /// The mesh.
    public let mesh: Mesh
    /// One colour per vertex of `mesh` (components 0 … 1, alpha 1).
    public let colours: [Vec4]
}

/// Builds the Erosion Painter terrain from an `ErosionPainterSceneSnapshot`: places, meshes, camera and projection
/// (see the file header).
public enum ErosionPainterSceneGeometry {
    typealias Snapshot = ErosionPainterSceneSnapshot
    typealias Cell = ErosionPainterCell
    typealias Material = ErosionPainterMaterial

    // MARK: Constants (world units; "· s" sizes are shares of the fit scale)

    /// The side of the square every grid fills (clarification Q1).
    public static let boardSide: Double = ErosionPainterSceneSnapshot.boardSide
    /// The y of the grid's centre.
    public static let boardCentreY: Double = 0.05
    /// The eye.
    public static let eye: SIMD3<Double> = SIMD3(0, -2.3, 3.0)
    /// The point looked at.
    public static let lookAt: SIMD3<Double> = SIMD3(0, -0.2, 0.35)
    /// The box the camera holds and every board vertex but the backdrop's lies in: lower corner.
    public static let boxLow: SIMD3<Double> = SIMD3(-1.05, -1.45, 0)
    /// The box the camera holds: upper corner (the highest top 1.3, the clouds and the weather layer up to 1.6).
    public static let boxHigh: SIMD3<Double> = SIMD3(1.05, 1.05, 1.6)
    /// The aspects the fit is designed for.
    public static let aspectRange: ClosedRange<Double> = 0.4...2.5
    /// The fitting margin per side in view coordinates (above the required 5 %).
    public static let fitMargin: Double = 0.06
    /// The aspects the backdrop fills.
    public static let backdropAspects: ClosedRange<Double> = 0.25...4
    /// The backdrop's distance from the eye along the view axis.
    public static let backdropDistance: Double = 8
    /// The altitude of the cloud bases.
    public static let cloudAltitude: Double = 1.42
    /// The z of a top at the floor.
    public static let heightBase: Double = 0.02
    /// The z of one unit of height.
    public static let heightUnit: Double = 0.02
    /// The height units above the floor drawn at most (a higher deposit draws at the cap).
    public static let heightCap: Int = 64
    /// The centre of the sky's sunset band, as a share of the backdrop's height.
    public static let sunsetCentre: Double = 0.62
    /// The sunset band's peak mix (35 %).
    public static let sunsetPeak: Double = 0.35
    /// The sunset band's Gaussian width, as a share of the backdrop's height.
    public static let sunsetWidth: Double = 0.07
    /// The sides of a glow annulus.
    public static let glowSides: Int = 12
    /// The pools that glow at most (the first in cell order), so the glow mesh stays under 2 000 vertices.
    public static let glowPoolLimit: Int = 4
    /// The farthest the shader may drift a weather particle from its vertex position, in x and y.
    public static let weatherDrift: Double = 0.04

    /// The half of a top's inner square as a share of s (the rim is the remaining 0.15·s).
    static let innerHalf: Double = 0.35
    /// The bedrock plate's lower corner (x, y).
    static let bedrockLow: SIMD2<Double> = SIMD2(-0.98, -0.93)
    /// The bedrock plate's upper corner (x, y).
    static let bedrockHigh: SIMD2<Double> = SIMD2(0.98, 1.03)
    /// The lift of the sediment overlay above its top.
    static let sedimentLift: Double = 0.002
    /// The lift of the basin overlay above its top.
    static let basinLift: Double = 0.003
    /// The lift of the canyon outline (and ghost) above its height.
    static let canyonLift: Double = 0.004
    /// The lift of the chevron above its top.
    static let chevronLift: Double = 0.005
    /// The lift of a streak above the surface (and of a rain streak's foot and an outlet notch).
    static let streakLift: Double = 0.006
    /// The lift of a pool above its top.
    static let poolLift: Double = 0.007
    /// The lift of the flood ring above its top.
    static let ringLift: Double = 0.008
    /// The lift of a guard line above its guarded height.
    static let guardLift: Double = 0.001
    /// A streak's width at flow 0 as a share of s.
    static let streakBase: Double = 0.06
    /// A streak's extra width at the largest flow as a share of s.
    static let streakGain: Double = 0.18
    /// A pool's radius as a share of s.
    static let poolRadius: Double = 0.3
    /// The flood ring's half as a share of s.
    static let floodRing: Double = 0.45
    /// A ridge crest's length as a share of s.
    static let ridgeLength: Double = 0.7
    /// A ridge crest's height as a share of s.
    static let ridgeHeight: Double = 0.1
    /// A ridge crest's half base width as a share of s.
    static let ridgeHalfWidth: Double = 0.1
    /// The gap of a worn crest as a share of s.
    static let ridgeGap: Double = 0.1
    /// A guard line's half as a share of s.
    static let guardHalf: Double = 0.46
    /// A canyon outline's half as a share of s (inset 0.08·s).
    static let canyonHalf: Double = 0.42
    /// A chevron's half as a share of s (0.18·s across).
    static let chevronHalf: Double = 0.09
    /// The chevron's offset from the cell centre toward its drain as a share of s.
    static let chevronOffset: Double = 0.2
    /// An outlet notch's half along the edge as a share of s (0.6·s wide).
    static let notchHalfAlong: Double = 0.3
    /// An outlet notch's half across the edge as a share of s.
    static let notchHalfOut: Double = 0.1
    /// An outlet notch's inset from the board edge as a share of s.
    static let notchInset: Double = 0.02
    /// The cloud domes' radii as shares of s: the main dome, then the west and east satellites.
    static let cloudRadii: [Double] = [0.3, 0.24, 0.24]
    /// The satellites' offsets (x, y) as shares of s.
    static let cloudOffsets: [SIMD2<Double>] = [SIMD2(-0.26, -0.04), SIMD2(0.26, -0.04)]
    /// A dome's height as a share of its radius.
    static let domeHeight: Double = 0.55
    /// The latitude rings of a dome below its apex.
    static let domeRings: Int = 3
    /// The segments of a dome.
    static let domeSegments: Int = 12
    /// An anchor bar's half (x, y) as shares of s.
    static let anchorHalf: SIMD2<Double> = SIMD2(0.28, 0.025)
    /// An anchor bar's offset in y (toward the viewer) as a share of s.
    static let anchorOffset: Double = -0.3
    /// An anchor bar's depth below the cloud base.
    static let anchorDrop: Double = 0.02
    /// A rain streak's half width as a share of s.
    static let rainHalf: Double = 0.006
    /// The spread of the rain streaks around the cell centre (±) as a share of s.
    static let rainSpread: Double = 0.3
    /// A weather particle's half.
    static let weatherHalf: Double = 0.012
    /// The weather region's x extent (±).
    static let weatherX: Double = 0.6
    /// The weather region's lowest y.
    static let weatherLowY: Double = -0.55
    /// The weather region's highest y.
    static let weatherHighY: Double = 0.65
    /// The weather layer's lowest z.
    static let weatherLow: Double = 1.45
    /// The weather layer's highest z.
    static let weatherHigh: Double = 1.6
    /// The ledger plate's left end.
    static let plateLeft: Double = -0.95
    /// The ledger plate's right end.
    static let plateRight: Double = 0.95
    /// The ledger plate's centre line.
    static let gaugeY: Double = -1.12
    /// The ledger plate's half height.
    static let plateHalf: Double = 0.045
    /// The x of the reference point on the plate's left margin.
    static let marginX: Double = -0.925
    /// The segments' left end.
    static let fillStart: Double = -0.9
    /// The segments' right end.
    static let fillEnd: Double = 0.9
    /// A segment's half height.
    static let fillHalf: Double = 0.015
    /// A tick's half width.
    static let tickHalfWidth: Double = 0.003
    /// A tick's half height.
    static let tickHalfHeight: Double = 0.035
    /// The pip row's centre line.
    static let pipRowY: Double = -1.24
    /// A pip's largest half on the row.
    static let pipHalf: Double = 0.018
    /// The largest step between pip slots.
    static let pipStep: Double = 0.06
    /// The width the pip row may span.
    static let pipSpan: Double = 1.8
    /// The actions bars' centre line.
    static let actionsY: Double = -1.34
    /// The actions bars' left end.
    static let actionsStart: Double = -0.95
    /// The actions bars' width in all.
    static let actionsWidth: Double = 1.9
    /// An actions bar's height.
    static let actionsHeight: Double = 0.035
    /// The share of a slot a bar fills (the rest, a fifth, is the gap).
    static let barFill: Double = 0.8
    /// The lift of a glow annulus above its element.
    static let glowLift: Double = 0.002
    /// A glow shell's inner radius as a share of its element's radius.
    static let glowInner: Double = 0.9
    /// A glow shell's growth per shell as a share of s.
    static let glowGrowth: Double = 0.06
    /// An outlet glow's base radius as a share of s.
    static let outletGlowRadius: Double = 0.2
    /// An outlet glow's centre inset from the board edge as a share of s.
    static let outletGlowInset: Double = 0.25
    /// The margin per side in view coordinates an orbiting camera refits the authored box to (feature 524; equal to
    /// ``fitMargin``, so the refit is continuous at the authored orbit).
    public static let refitMargin: Double = 0.06
    /// The width of a ghost streak's dashes as a share of s (feature 524).
    public static let ghostWidth: Double = 0.08
    /// How far above the higher of the shown and the previewed top a ghost streak runs (feature 524; above every
    /// committed streak, pool and ring, 0.006 … 0.008).
    public static let ghostLift: Double = 0.012
    /// The dashes along one ghost streak between two cell centres (one along an outlet half) (feature 524).
    public static let ghostDashes: Int = 2
    /// The share of each dash's slot a ghost dash fills (feature 524).
    public static let ghostDuty: Double = 0.55
    /// The ghost mark: the y of a ghost ribbon's a_normal (committed ribbons carry 0) (feature 524).
    public static let ghostMark: Double = 1
    /// The half size of the inspection ring around the inspected cell as a share of s (feature 524).
    public static let inspectRing: Double = 0.56
    /// How far above the inspected cell's shown top its ring lies (feature 524).
    public static let inspectLift: Double = 0.01
    /// The aspects whose orbit cameras the orbit backdrop is sized for (feature 524; spans ``backdropAspects``).
    static let orbitBackdropAspects: [Double] = [0.25, 0.4, 0.6, 0.8, 1, 1.25, 1.6, 2, 2.5, 3.2, 4]
    /// The safety factor on the orbit backdrop's size (feature 524).
    static let orbitBackdropSlack: Double = 1.1

    // MARK: Places (the CPU reference)

    /// The fit scale s = 1.9 / max(W, H) (W and H at least 1).
    public static func fitScale(width: Int, height: Int) -> Double {
        ErosionPainterSceneSnapshot.fitScale(width: width, height: height)
    }

    /// Cell `cell`'s centre on a W × H grid at fit scale `scale`, in the plane z = 0:
    /// ((c + 0.5 − W/2)·s, 0.05 + (H/2 − r − 0.5)·s, 0).
    public static func centre(_ cell: ErosionPainterCell, width: Int, height: Int, scale: Double) -> SIMD3<Double> {
        let x: Double = (Double(cell.column) + 0.5 - Double(width) / 2) * scale
        let y: Double = boardCentreY + (Double(height) / 2 - Double(cell.row) - 0.5) * scale
        return SIMD3(x, y, 0)
    }

    /// Cell `cell`'s centre in `snapshot`'s level, in the plane z = 0.
    static func centre(_ cell: Cell, _ snapshot: Snapshot) -> SIMD3<Double> {
        centre(cell, width: snapshot.level.width, height: snapshot.level.height, scale: snapshot.fitScale)
    }

    /// The top of a cell of height `height` over a level floor `floor`: 0.02 + 0.02 · min(max(h − floor, 0), 64).
    public static func topZ(_ height: Int, floor: Int) -> Double {
        heightBase + heightUnit * Double(min(max(height - floor, 0), heightCap))
    }

    /// The shown top z of `cell`, nil off the board.
    static func shownZ(_ cell: Cell, _ snapshot: Snapshot) -> Double? {
        guard let height = snapshot.shownHeight(cell) else { return nil }
        return topZ(height, floor: snapshot.level.floor)
    }

    /// Cell `cell`'s top centre at its shown height (z 0 off the board).
    public static func topCentre(_ cell: ErosionPainterCell, _ snapshot: ErosionPainterSceneSnapshot) -> SIMD3<Double> {
        let c: SIMD3<Double> = centre(cell, snapshot)
        return SIMD3(c.x, c.y, shownZ(cell, snapshot) ?? 0)
    }

    /// The grid centre, (0, 0.05, 0).
    public static var gridCentre: SIMD3<Double> { SIMD3(0, boardCentreY, 0) }

    /// The reference point on the ledger plate's left margin, (−0.925, −1.12, 0).
    public static var ledgerMargin: SIMD3<Double> { SIMD3(marginX, gaugeY, 0) }

    /// The cells of a W × H grid in drawing order: rows 0 … H − 1 (far to near); within a row from the outer columns
    /// toward the column under the eye (descending |c + 0.5 − W/2|), ties west first.
    public static func cellOrder(width: Int, height: Int) -> [ErosionPainterCell] {
        var columns: [Int] = []
        for column in 0..<max(width, 0) { columns.append(column) }
        let half: Double = Double(width) / 2
        columns.sort { a, b in
            let da: Double = abs(Double(a) + 0.5 - half)
            let db: Double = abs(Double(b) + 0.5 - half)
            return da != db ? da > db : a < b
        }
        var cells: [Cell] = []
        for row in 0..<max(height, 0) {
            for column in columns { cells.append(Cell(column: column, row: row)) }
        }
        return cells
    }

    /// The unit direction of `direction` in the grid plane: (dc, −dr, 0) (rows grow downwards).
    static func planeDirection(_ direction: ErosionPainterDirection) -> SIMD3<Double> {
        let offset: (column: Int, row: Int) = direction.offset
        return SIMD3(Double(offset.column), -Double(offset.row), 0)
    }

    /// The direction opposite `direction`.
    static func opposite(_ direction: ErosionPainterDirection) -> ErosionPainterDirection {
        switch direction {
        case .north: return .south
        case .south: return .north
        case .east: return .west
        case .west: return .east
        }
    }

    /// Whether `cell` lies on `snapshot`'s grid.
    static func onBoard(_ cell: Cell, _ snapshot: Snapshot) -> Bool {
        cell.column >= 0 && cell.column < snapshot.level.width && cell.row >= 0 && cell.row < snapshot.level.height
    }

    /// The board edge an outlet cell's notch lies on: south first, then east, west, north.
    static func outletEdge(_ cell: Cell, _ snapshot: Snapshot) -> ErosionPainterDirection {
        if cell.row == snapshot.level.height - 1 { return .south }
        if cell.column == snapshot.level.width - 1 { return .east }
        if cell.column == 0 { return .west }
        return .north
    }

    /// The z of the rim point of `cell` on its outer side (`dx` −1 west, 1 east, 0 neither; `dy` −1 south, 1 north,
    /// 0 neither): the mean of the shown tops of the on-board cells touching that point.
    static func rimZ(_ cell: Cell, dx: Int, dy: Int, _ snapshot: Snapshot) -> Double {
        var cells: [Cell] = [cell]
        if dx != 0 { cells.append(Cell(column: cell.column + dx, row: cell.row)) }
        if dy != 0 { cells.append(Cell(column: cell.column, row: cell.row - dy)) }
        if dx != 0 && dy != 0 { cells.append(Cell(column: cell.column + dx, row: cell.row - dy)) }
        var sum: Double = 0
        var count: Int = 0
        for neighbour in cells {
            if let z = shownZ(neighbour, snapshot) {
                sum += z
                count += 1
            }
        }
        return count > 0 ? sum / Double(count) : heightBase
    }

    /// The surface z where a streak meets the edge of `cell` toward `direction` at `tier`: the rim's edge midpoint at
    /// the bevelled tiers, the cell's own top at `level-2`.
    static func edgeZ(_ cell: Cell, toward direction: ErosionPainterDirection, _ snapshot: Snapshot,
                      tier: ErosionPainterTier) -> Double {
        let own: Double = shownZ(cell, snapshot) ?? heightBase
        guard tier.bevelled else { return own }
        let offset: (column: Int, row: Int) = direction.offset
        return rimZ(cell, dx: offset.column, dy: -offset.row, snapshot)
    }

    /// The strata share t = (h − floor) / (ceiling − floor) of `cell`, clamped to 0 … 1.
    static func strata(_ cell: Cell, _ snapshot: Snapshot) -> Double {
        let level: ErosionPainterLevel = snapshot.level
        let height: Int = snapshot.shownHeight(cell) ?? level.floor
        return min(max(Double(height - level.floor) / Double(max(level.ceiling - level.floor, 1)), 0), 1)
    }

    /// The strata coordinate of a wall point at `z`: min(max((z − 0.02) / 0.02, 0), 64) / 64.
    static func strataCoordinate(_ z: Double) -> Double {
        min(max((z - heightBase) / heightUnit, 0), Double(heightCap)) / Double(heightCap)
    }

    /// The shown flow of `cell` (0 off the board).
    static func flow(_ cell: Cell, _ snapshot: Snapshot) -> Int {
        guard snapshot.shownFlow.indices.contains(cell.row),
              snapshot.shownFlow[cell.row].indices.contains(cell.column) else { return 0 }
        return snapshot.shownFlow[cell.row][cell.column]
    }

    /// The shown drain of `cell` (a pit off the board).
    static func drain(_ cell: Cell, _ snapshot: Snapshot) -> ErosionPainterDrain {
        guard snapshot.shownDrains.indices.contains(cell.row),
              snapshot.shownDrains[cell.row].indices.contains(cell.column) else { return .pit }
        return snapshot.shownDrains[cell.row][cell.column]
    }

    /// The flow share F / F_max of `flow`, clamped to 0 … 1.
    static func flowShare(_ flow: Int, _ snapshot: Snapshot) -> Double {
        min(max(Double(flow) / Double(max(snapshot.largestFlow, 1)), 0), 1)
    }

    /// The width of a streak of flow `flow`: (0.06 + 0.18 · F / F_max)·s.
    static func streakWidth(_ flow: Int, _ snapshot: Snapshot) -> Double {
        (streakBase + streakGain * flowShare(flow, snapshot)) * snapshot.fitScale
    }

    /// The direction `cell`'s water leaves toward (a neighbour, or the outlet edge), or nil when it does not stream
    /// (a pit, or no flow).
    static func outgoing(_ cell: Cell, _ snapshot: Snapshot) -> (direction: ErosionPainterDirection, outlet: Bool)? {
        guard flow(cell, snapshot) > 0 else { return nil }
        switch drain(cell, snapshot) {
        case .toward(let direction):
            guard onBoard(cell.moved(direction), snapshot) else { return nil }
            return (direction, false)
        case .outlet:
            return (outletEdge(cell, snapshot), true)
        case .pit:
            return nil
        }
    }

    /// The directions (north, east, south, west) toward the donors whose streak enters `cell`.
    static func donors(_ cell: Cell, _ snapshot: Snapshot) -> [ErosionPainterDirection] {
        var list: [ErosionPainterDirection] = []
        for direction in ErosionPainterDirection.allCases {
            let donor: Cell = cell.moved(direction)
            guard onBoard(donor, snapshot), flow(donor, snapshot) > 0,
                  drain(donor, snapshot) == .toward(opposite(direction)) else { continue }
            list.append(direction)
        }
        return list
    }

    /// The rain cells (fixed and placed, on the board, each once) in drawing order, each with whether it is fixed.
    static func rainCells(_ snapshot: Snapshot) -> [(cell: Cell, fixed: Bool)] {
        let fixed: Set<Cell> = Set(snapshot.level.fixedRain)
        var rain: Set<Cell> = fixed
        for cell in snapshot.arrangement.clouds { rain.insert(cell) }
        var list: [(cell: Cell, fixed: Bool)] = []
        for cell in cellOrder(width: snapshot.level.width, height: snapshot.level.height) where rain.contains(cell) {
            list.append((cell, fixed.contains(cell)))
        }
        return list
    }

    /// The centre of outlet `index`'s notch: on its board edge, inset 0.02·s, at its shown top + 0.006.
    public static func outletCentre(_ index: Int, _ snapshot: ErosionPainterSceneSnapshot) -> SIMD3<Double> {
        guard snapshot.level.outlets.indices.contains(index) else { return gridCentre }
        let cell: Cell = snapshot.level.outlets[index]
        let out: SIMD3<Double> = planeDirection(outletEdge(cell, snapshot))
        let s: Double = snapshot.fitScale
        let top: SIMD3<Double> = topCentre(cell, snapshot)
        let p: SIMD3<Double> = top + out * ((0.5 - notchInset) * s)
        return SIMD3(p.x, p.y, top.z + streakLift)
    }

    /// The centre of cloud `cell`'s main dome base.
    static func cloudCentre(_ cell: Cell, _ snapshot: Snapshot) -> SIMD3<Double> {
        let c: SIMD3<Double> = centre(cell, snapshot)
        return SIMD3(c.x, c.y, cloudAltitude)
    }

    /// The width of one actions slot, 1.9 / budget.
    static func actionsSlot(_ snapshot: Snapshot) -> Double {
        actionsWidth / Double(max(snapshot.budget, 1))
    }

    /// The centre of actions bar `index`: (−0.95 + (index + 0.5) · slot, −1.34, 0).
    public static func actionsBar(_ index: Int, _ snapshot: ErosionPainterSceneSnapshot) -> SIMD3<Double> {
        SIMD3(actionsStart + (Double(index) + 0.5) * actionsSlot(snapshot), actionsY, 0)
    }

    /// The actions bars drawn lit: the actions left, clamped to 0 … budget.
    static func litActions(_ snapshot: Snapshot) -> Int {
        min(max(snapshot.actionsLeft, 0), max(snapshot.budget, 0))
    }

    /// The pips of the row as (slot, filled, kind value 0 canyon / 0.5 ridge / 1 drop): one per canyon cell, a gap,
    /// one per ridge, a gap and the drop; with the slot count.
    static func pips(_ snapshot: Snapshot) -> (pips: [(slot: Int, filled: Bool, kind: Double)], slots: Int) {
        var list: [(slot: Int, filled: Bool, kind: Double)] = []
        var slot: Int = 0
        for index in snapshot.level.canyon.indices {
            list.append((slot, snapshot.isOnTarget(index), 0))
            slot += 1
        }
        slot += 1
        for index in snapshot.level.ridges.indices {
            list.append((slot, snapshot.isHeld(index), 0.5))
            slot += 1
        }
        slot += 1
        list.append((slot, snapshot.isBasinDry, 1))
        return (list, slot + 1)
    }

    /// The step between pip slots: min(0.06, 1.8 / (slots − 1)).
    static func pipSlotStep(_ slots: Int) -> Double {
        min(pipStep, pipSpan / Double(max(slots - 1, 1)))
    }

    /// The centre of pip slot `slot` of `slots` on the row y = −1.24.
    static func pipCentre(_ slot: Int, slots: Int) -> SIMD3<Double> {
        SIMD3((Double(slot) - Double(slots - 1) / 2) * pipSlotStep(slots), pipRowY, 0)
    }

    /// The CPU reference points (clarification Q5): the grid centre, the highest top, every outlet notch, every ridge
    /// crest, every basin cell, every cloud, the source-half midpoint of the streak of largest flow (when a cell
    /// streams), the ledger plate's left margin and the first actions bar (when the level has a budget).
    public static func referencePoints(_ snapshot: ErosionPainterSceneSnapshot) -> [ErosionPainterReferencePoint] {
        typealias R = ErosionPainterReferencePoint
        let s: Double = snapshot.fitScale
        let level: ErosionPainterLevel = snapshot.level
        var points: [R] = [R(kind: .gridCentre, index: 0, centre: gridCentre)]
        var highest: Cell = Cell(column: 0, row: 0)
        var best: Int = Int.min
        for row in 0..<level.height {
            for column in 0..<level.width {
                let height: Int = snapshot.shownHeight(Cell(column: column, row: row)) ?? Int.min
                if height > best {
                    best = height
                    highest = Cell(column: column, row: row)
                }
            }
        }
        points.append(R(kind: .highestTop, index: 0, centre: topCentre(highest, snapshot)))
        for index in level.outlets.indices {
            points.append(R(kind: .outlet, index: index, centre: outletCentre(index, snapshot)))
        }
        for (index, ridge) in level.ridges.enumerated() {
            points.append(R(kind: .ridge, index: index, centre: ridgePoint(ridge.cell, snapshot)))
        }
        for (index, cell) in level.basin.enumerated() {
            points.append(R(kind: .basin, index: index, centre: topCentre(cell, snapshot) + SIMD3(0, 0, basinLift)))
        }
        for (index, rain) in rainCells(snapshot).enumerated() {
            let lift: Double = 0.5 * domeHeight * cloudRadii[0] * s
            points.append(R(kind: .cloud, index: index, centre: cloudCentre(rain.cell, snapshot) + SIMD3(0, 0, lift)))
        }
        if let streak = largestStreak(snapshot) {
            let top: SIMD3<Double> = topCentre(streak.cell, snapshot)
            let p: SIMD3<Double> = top + planeDirection(streak.direction) * (0.25 * s)
            points.append(R(kind: .streak, index: 0, centre: SIMD3(p.x, p.y, top.z + streakLift)))
        }
        points.append(R(kind: .ledgerMargin, index: 0, centre: ledgerMargin))
        if snapshot.budget > 0 { points.append(R(kind: .actionsBar, index: 0, centre: actionsBar(0, snapshot))) }
        return points
    }

    /// A point on ridge `cell`'s crest, whole or worn: 0.2·s west of the centre, 0.04·s above the top.
    static func ridgePoint(_ cell: Cell, _ snapshot: Snapshot) -> SIMD3<Double> {
        topCentre(cell, snapshot) + SIMD3(-0.2 * snapshot.fitScale, 0, 0.04 * snapshot.fitScale)
    }

    /// The first streaming cell in row order with the largest shown flow, with its direction.
    static func largestStreak(_ snapshot: Snapshot) -> (cell: Cell, direction: ErosionPainterDirection)? {
        var found: (cell: Cell, direction: ErosionPainterDirection)?
        var best: Int = 0
        for row in 0..<snapshot.level.height {
            for column in 0..<snapshot.level.width {
                let cell: Cell = Cell(column: column, row: row)
                guard let out = outgoing(cell, snapshot) else { continue }
                let f: Int = flow(cell, snapshot)
                if f > best {
                    best = f
                    found = (cell, out.direction)
                }
            }
        }
        return found
    }

    // MARK: Failures

    /// Whether the snapshot shows a failed play (stage `failed`, or `result` after a failed run): only then is a
    /// failure marked.
    static func marksFailure(_ snapshot: Snapshot) -> Bool {
        snapshot.failure != nil && (snapshot.stage == .failed || snapshot.stage == .result)
    }

    /// The flooded basin pit of a marked flood failure.
    static func floodCell(_ snapshot: Snapshot) -> Cell? {
        guard marksFailure(snapshot), case .flood(_, let cell, _) = snapshot.failure else { return nil }
        return cell
    }

    /// The worn ridge cell of a marked ridge failure.
    static func ridgeCell(_ snapshot: Snapshot) -> Cell? {
        guard marksFailure(snapshot), case .ridge(_, let cell, _, _) = snapshot.failure else { return nil }
        return cell
    }

    /// The first mismatching canyon cell of a marked drainage failure.
    static func drainageCell(_ snapshot: Snapshot) -> Cell? {
        guard marksFailure(snapshot), case .drainage(let cell, _, _, _, _) = snapshot.failure else { return nil }
        return cell
    }

    /// The canyon cell of a marked depth failure.
    static func depthCell(_ snapshot: Snapshot) -> Cell? {
        guard marksFailure(snapshot), case .depth(let cell, _, _, _) = snapshot.failure else { return nil }
        return cell
    }

    // MARK: Hash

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

    /// The weather particles at `tier`, each as (centre, phase k / n): `tier.particles` hashed points with x in
    /// ±0.6, y in −0.55 … 0.65 and z in 1.45 … 1.6 (the shader drifts each by at most 0.04 in x and y).
    static func particles(_ tier: ErosionPainterTier) -> [(centre: SIMD3<Double>, phase: Double)] {
        let n: Int = max(tier.particles, 0)
        var points: [(centre: SIMD3<Double>, phase: Double)] = []
        for k in 0..<n {
            let x: Double = -weatherX + 2 * weatherX * hash(k, 101)
            let y: Double = weatherLowY + (weatherHighY - weatherLowY) * hash(k, 102)
            let z: Double = weatherLow + (weatherHigh - weatherLow) * hash(k, 103)
            points.append((SIMD3(x, y, z), Double(k) / Double(n)))
        }
        return points
    }

    // MARK: Elements

    /// Every element with its centre, in drawing order (research R4). The same for every tier.
    public static func paintOrder(_ snapshot: ErosionPainterSceneSnapshot) -> [ErosionPainterElement] {
        typealias E = ErosionPainterElement
        let level: ErosionPainterLevel = snapshot.level
        let s: Double = snapshot.fitScale
        var list: [E] = []
        var counts: [Int] = Array(repeating: 0, count: E.Kind.allCases.count)
        func add(_ kind: E.Kind, _ cell: Cell?, _ item: Int, _ centre: SIMD3<Double>) {
            list.append(E(kind: kind, index: counts[kind.rawValue], cell: cell, item: item, centre: centre))
            counts[kind.rawValue] += 1
        }
        add(.backdrop, nil, 0, backdropFrame(snapshot.orbit).centre)
        add(.bedrock, nil, 0, gridCentre)
        let basin: Set<Cell> = Set(level.basin)
        let rain: Set<Cell> = Set(rainCells(snapshot).map { $0.cell })
        let flood: Cell? = floodCell(snapshot)
        for cell in cellOrder(width: level.width, height: level.height) {
            let top: SIMD3<Double> = topCentre(cell, snapshot)
            let low: SIMD3<Double> = SIMD3(top.x, top.y, top.z / 2)
            let linear: Int = cell.row * level.width + cell.column
            if cell.row == 0 || cell.column == 0 || cell.row == level.height - 1 || cell.column == level.width - 1 {
                add(.skirt, cell, 0, low)
            }
            add(.wall, cell, 0, low)
            add(.top, cell, 0, top)
            var d: Int = 0
            if snapshot.sediment.indices.contains(cell.row), snapshot.sediment[cell.row].indices.contains(cell.column) {
                d = snapshot.sediment[cell.row][cell.column]
            }
            if d > 0 { add(.sediment, cell, 0, top + SIMD3(0, 0, sedimentLift)) }
            if basin.contains(cell) { add(.basin, cell, 0, top + SIMD3(0, 0, basinLift)) }
            for (index, target) in level.canyon.enumerated() where target.cell == cell {
                add(.canyon, cell, index, top + SIMD3(0, 0, canyonLift))
            }
            for (index, ridge) in level.ridges.enumerated() where ridge.cell == cell {
                add(.ridge, cell, index, top)
            }
            if let out = outgoing(cell, snapshot) {
                let p: SIMD3<Double> = top + planeDirection(out.direction) * (0.25 * s)
                add(.streak, cell, linear, SIMD3(p.x, p.y, top.z + streakLift))
            }
            for direction in donors(cell, snapshot) {
                let donor: Cell = cell.moved(direction)
                let p: SIMD3<Double> = top + planeDirection(direction) * (0.25 * s)
                add(.streak, cell, donor.row * level.width + donor.column, SIMD3(p.x, p.y, top.z + streakLift))
            }
            let pit: Bool = drain(cell, snapshot) == .pit && flow(cell, snapshot) > 0
            if pit || flood == cell { add(.pool, cell, 0, top + SIMD3(0, 0, poolLift)) }
            if rain.contains(cell) {
                add(.rain, cell, 0, SIMD3(top.x, top.y, (top.z + cloudAltitude) / 2))
            }
        }
        for index in level.outlets.indices { add(.outlet, level.outlets[index], index, outletCentre(index, snapshot)) }
        for entry in rainCells(snapshot) {
            add(.cloud, entry.cell, entry.fixed ? 1 : 0, cloudCentre(entry.cell, snapshot))
        }
        add(.weather, nil, 0, SIMD3(0, boardCentreY, (weatherLow + weatherHigh) / 2))
        add(.gauge, nil, 0, SIMD3((plateLeft + plateRight) / 2, gaugeY, 0))
        let row: (pips: [(slot: Int, filled: Bool, kind: Double)], slots: Int) = pips(snapshot)
        for pip in row.pips { add(.pip, nil, pip.slot, pipCentre(pip.slot, slots: row.slots)) }
        for bar in 0..<max(snapshot.budget, 0) { add(.actionsBar, nil, bar, actionsBar(bar, snapshot)) }
        for item in glowItems(snapshot) { add(.glow, item.cell, item.kind.rawValue, item.centre) }
        return list
    }

    /// The glowing elements: every outlet (centre 0.25·s inside its edge, base radius 0.2·s), the first four pools in
    /// cell order (0.3·s) and, on a won level, every canyon outline (0.42·s); each centre 0.002 above its element.
    static func glowItems(_ snapshot: Snapshot)
        -> [(kind: ErosionPainterGlowKind, cell: Cell, centre: SIMD3<Double>, radius: Double)] {
        let s: Double = snapshot.fitScale
        var items: [(kind: ErosionPainterGlowKind, cell: Cell, centre: SIMD3<Double>, radius: Double)] = []
        for (index, cell) in snapshot.level.outlets.enumerated() {
            let notch: SIMD3<Double> = outletCentre(index, snapshot)
            let inward: SIMD3<Double> = -planeDirection(outletEdge(cell, snapshot))
            let c: SIMD3<Double> = notch + inward * ((outletGlowInset - notchInset) * s)
            items.append((.outlet, cell, SIMD3(c.x, c.y, notch.z + glowLift), outletGlowRadius * s))
        }
        var pools: Int = 0
        for cell in cellOrder(width: snapshot.level.width, height: snapshot.level.height) {
            guard pools < glowPoolLimit else { break }
            guard drain(cell, snapshot) == .pit, flow(cell, snapshot) > 0 else { continue }
            items.append(poolGlowItem(cell, snapshot))
            pools += 1
        }
        if snapshot.isWon {
            for target in snapshot.level.canyon { items.append(canyonGlowItem(target.cell, snapshot)) }
        }
        return items
    }

    /// The glow item of the pool on `cell`: centre 0.002 above the pool, base radius 0.3·s.
    static func poolGlowItem(_ cell: Cell, _ snapshot: Snapshot)
        -> (kind: ErosionPainterGlowKind, cell: Cell, centre: SIMD3<Double>, radius: Double) {
        (.pool, cell, topCentre(cell, snapshot) + SIMD3(0, 0, poolLift + glowLift), poolRadius * snapshot.fitScale)
    }

    /// The glow item of the canyon outline on `cell`: centre 0.002 above the outline, base radius 0.42·s.
    static func canyonGlowItem(_ cell: Cell, _ snapshot: Snapshot)
        -> (kind: ErosionPainterGlowKind, cell: Cell, centre: SIMD3<Double>, radius: Double) {
        (.canyon, cell, topCentre(cell, snapshot) + SIMD3(0, 0, canyonLift + glowLift), canyonHalf * snapshot.fitScale)
    }

    /// The shell key of every glowing element (``glowItems(_:)``), in its order (feature 526): `outlet(i)` for the
    /// i-th outlet, `pool(c)` for a glowing pool on c, `canyon(c)` for a glowing canyon outline on c.
    static func shellKeys(_ snapshot: Snapshot) -> [ErosionPainterShellKey] {
        var keys: [ErosionPainterShellKey] = []
        var outlet: Int = 0
        for item in glowItems(snapshot) {
            switch item.kind {
            case .outlet:
                keys.append(.outlet(outlet))
                outlet += 1
            case .pool:
                keys.append(.pool(item.cell))
            case .canyon:
                keys.append(.canyon(item.cell))
            }
        }
        return keys
    }

    /// The glow shells drawn with `levels` (feature 526), each with its level 0 … 1: today's glowing elements in
    /// ``glowItems(_:)`` order at their level (``shellLevel(_:today:_:)``: their entry in `levels`, else 1), then the
    /// fading pools and then the fading canyon outlines — keys `levels` holds whose element does not glow today, on a
    /// board cell — each in ascending (row, column) at its entry's level; a shell at level 0 or below is left out.
    /// An outlet key the level lacks is ignored (every outlet of the level glows today). Nil `levels` gives today's
    /// items, each at level 1.
    static func shellItems(_ snapshot: Snapshot, _ levels: [ErosionPainterShellKey: Double]?)
        -> [(kind: ErosionPainterGlowKind, centre: SIMD3<Double>, radius: Double, level: Double)] {
        var result: [(kind: ErosionPainterGlowKind, centre: SIMD3<Double>, radius: Double, level: Double)] = []
        let items = glowItems(snapshot)
        let keys: [ErosionPainterShellKey] = shellKeys(snapshot)
        for index in items.indices {
            let level: Double = shellLevel(keys[index], today: true, levels)
            guard level > 0 else { continue }
            result.append((items[index].kind, items[index].centre, items[index].radius, level))
        }
        guard let given = levels else { return result }
        let today: Set<ErosionPainterShellKey> = Set(keys)
        var pools: [Cell] = []
        var canyons: [Cell] = []
        for key in given.keys where !today.contains(key) {
            switch key {
            case .outlet:
                continue
            case .pool(let cell):
                if snapshot.shownHeight(cell) != nil { pools.append(cell) }
            case .canyon(let cell):
                if snapshot.shownHeight(cell) != nil { canyons.append(cell) }
            }
        }
        pools.sort()
        canyons.sort()
        for cell in pools {
            let level: Double = shellLevel(.pool(cell), today: false, levels)
            guard level > 0 else { continue }
            let item = poolGlowItem(cell, snapshot)
            result.append((item.kind, item.centre, item.radius, level))
        }
        for cell in canyons {
            let level: Double = shellLevel(.canyon(cell), today: false, levels)
            guard level > 0 else { continue }
            let item = canyonGlowItem(cell, snapshot)
            result.append((item.kind, item.centre, item.radius, level))
        }
        return result
    }

    /// The level shell `key` is drawn at (feature 526): its level in `levels` clamped to 0 … 1 (non-finite: 0) when
    /// `levels` holds it, else today's — 1 when the element glows `today`, else 0 (not drawn).
    static func shellLevel(_ key: ErosionPainterShellKey, today: Bool,
                           _ levels: [ErosionPainterShellKey: Double]?) -> Double {
        guard let given = levels?[key] else { return today ? 1 : 0 }
        return given.isFinite ? min(max(given, 0), 1) : 0
    }

    /// A shell's a_uv.x (feature 526): the ring `factor` times the shell's `level` (1 keeps the factor exactly).
    static func shellFactor(_ factor: Double, _ level: Double) -> Double {
        level == 1 ? factor : min(max(factor * level, 0), 1)
    }

    /// The draw calls of a frame at `tier`: the board, and the glow when the tier has shells (2, 2, 1).
    public static func drawCalls(_ tier: ErosionPainterTier) -> Int { tier.glowShells > 0 ? 2 : 1 }

    // MARK: Meshes

    /// The board mesh for the board program at `tier`, in drawing order (see the header): every element but the glow.
    /// Never fails: the 16 × 16 extreme stays under 48 000, 24 000 and 12 000 vertices by tier; should a budget ever
    /// be exceeded, the elements built so far are returned.
    public static func board(_ snapshot: ErosionPainterSceneSnapshot, tier: ErosionPainterTier) -> Mesh {
        boardPart(snapshot, tier: tier).mesh
    }

    /// The glow mesh for the glow program at `tier` (see the header's streams): `tier.glowShells` shells k
    /// (outermost first, factor 1 − (k − 1) / shells), each a flat annulus of 12 sides from 0.9 · r to r + 0.06·s · k
    /// around every glowing element (``glowItems(_:)``). Empty at `level-2`.
    ///
    /// Feature 526 (R02-G23-06) T-R02G2306-004 (FR-R02G2306-004; clarification Q2; research R3): `shells`, the eased
    /// level of each glow shell (`ErosionPainterLights.shells`), sets each shell's factor as described at
    /// ``glowPart(_:tier:shells:)``; nil (the default) gives today's mesh bit for bit.
    public static func glow(_ snapshot: ErosionPainterSceneSnapshot, tier: ErosionPainterTier,
                            shells: [ErosionPainterShellKey: Double]? = nil) -> Mesh {
        glowPart(snapshot, tier: tier, shells: shells).mesh
    }

    /// The board mesh with fallback colours for the shared unlit renderer: each vertex in its material's palette
    /// colour (``ErosionPainterMaterial/colour(value:)``; broken parts in the broken colour), the backdrop in its
    /// gradient colour at its height. The mesh is ``board(_:tier:)``.
    public static func boardPart(_ snapshot: ErosionPainterSceneSnapshot,
                                 tier: ErosionPainterTier) -> ErosionPainterColouredMesh {
        var parts: Parts = Parts()
        parts.eye = drawnEye(snapshot.orbit)
        parts.forward = drawnForward(snapshot.orbit)
        var overlays: Bool = false
        do {
            for element in paintOrder(snapshot) where element.kind != .glow {
                // Feature 524: the ghost streaks and the inspection ring right after the terrain.
                if !overlays && element.kind.rawValue >= ErosionPainterElement.Kind.outlet.rawValue {
                    overlays = true
                    try ghosts(&parts, snapshot)
                    try inspection(&parts, snapshot)
                }
                try draw(element, into: &parts, snapshot, tier: tier)
            }
        } catch {
            return parts.built()
        }
        return parts.built()
    }

    /// The unlit fallback: the `level-2` board with palette colours (``boardPart(_:tier:)`` at `level-2`), drawn by
    /// the shared unlit mesh renderer when a program fails to compile or link.
    public static func fallback(_ snapshot: ErosionPainterSceneSnapshot) -> ErosionPainterColouredMesh {
        boardPart(snapshot, tier: ErosionPainterTier.of(2))
    }

    /// The glow mesh with fallback colours (each shell in its kind's colour); see ``glow(_:tier:shells:)``.
    ///
    /// Feature 526 (R02-G23-06) T-R02G2306-004 (FR-R02G2306-004; clarification Q2; research R3): with `shells` (the
    /// eased level of each glow shell, keyed by ``ErosionPainterShellKey``) every shell's a_uv.x is its ring factor
    /// 1 − (k − 1) / shells times its level, clamped to 0 … 1 (a non-finite level counts as 0); a shell at level 0 or
    /// below is not drawn. A key `shells` lacks keeps today's level: 1 for every glowing element. A key `shells` holds
    /// whose element does not glow today (a pool gone at the shown epoch, a canyon outline of a play no longer won: a
    /// shell fading out) is drawn at its element's place on the board with its level. Per ring, in order: today's
    /// glowing elements (``glowItems(_:)``), then the fading pools, then the fading canyon outlines, each in ascending
    /// (row, column) (``shellItems(_:_:)``). Positions, sides, radii, a_normal and the fallback colours are today's.
    /// Nil `shells`, or every shell at level 1 with no shell fading, gives today's mesh bit for bit.
    public static func glowPart(_ snapshot: ErosionPainterSceneSnapshot, tier: ErosionPainterTier,
                                shells levels: [ErosionPainterShellKey: Double]? = nil)
        -> ErosionPainterColouredMesh {
        var parts: Parts = Parts()
        let shells: Int = max(tier.glowShells, 0)
        guard shells > 0 else { return parts.built() }
        let s: Double = snapshot.fitScale
        let items = shellItems(snapshot, levels)
        do {
            for k in stride(from: shells, through: 1, by: -1) {
                let factor: Double = 1 - Double(k - 1) / Double(shells)
                for item in items {
                    try parts.glowBand(centre: item.centre, inner: glowInner * item.radius,
                                       outer: item.radius + glowGrowth * s * Double(k),
                                       factor: shellFactor(factor, item.level), kind: item.kind)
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

    /// Draws one element into `parts` (see the header).
    static func draw(_ element: ErosionPainterElement, into parts: inout Parts, _ snapshot: Snapshot,
                     tier: ErosionPainterTier) throws(MeshError) {
        let s: Double = snapshot.fitScale
        let level: ErosionPainterLevel = snapshot.level
        let c: SIMD3<Double> = element.centre
        switch element.kind {
        case .backdrop:
            try backdrop(&parts, orbit: snapshot.orbit)
        case .bedrock:
            try parts.plate(left: bedrockLow.x, right: bedrockHigh.x, low: bedrockLow.y, high: bedrockHigh.y, z: 0,
                            code: code(.bedrock))
        case .skirt:
            guard let cell = element.cell else { return }
            try skirt(&parts, cell, snapshot, tier: tier)
        case .wall:
            guard let cell = element.cell, !tier.bevelled else { return }
            try walls(&parts, cell, snapshot)
        case .top:
            guard let cell = element.cell else { return }
            try top(&parts, cell, snapshot, tier: tier)
        case .sediment:
            guard let cell = element.cell else { return }
            let d: Int = snapshot.sediment[cell.row][cell.column]
            try parts.flatQuad(centre: c, half: SIMD2(innerHalf * s, innerHalf * s),
                               code: code(.sediment, value: min(Double(d) / 4, 1)))
        case .basin:
            try parts.flatQuad(centre: c, half: SIMD2(innerHalf * s, innerHalf * s), code: code(.basin))
        case .canyon:
            try canyon(&parts, element.item, snapshot)
        case .ridge:
            try ridge(&parts, element.item, snapshot)
        case .streak:
            guard let cell = element.cell else { return }
            try streak(&parts, receiverOrSource: cell, source: element.item, snapshot, tier: tier)
        case .pool:
            guard let cell = element.cell else { return }
            let top: SIMD3<Double> = topCentre(cell, snapshot)
            let f: Int = flow(cell, snapshot)
            if drain(cell, snapshot) == .pit && f > 0 {
                try parts.flatQuad(centre: top + SIMD3(0, 0, poolLift), half: SIMD2(poolRadius * s, poolRadius * s),
                                   code: code(.pool, value: flowShare(f, snapshot)))
            }
            if floodCell(snapshot) == cell {
                try parts.flatQuad(centre: top + SIMD3(0, 0, ringLift), half: SIMD2(floodRing * s, floodRing * s),
                                   code: code(.pool, broken: true))
            }
        case .rain:
            guard let cell = element.cell else { return }
            try rainStreaks(&parts, cell, snapshot, tier: tier)
        case .outlet:
            let cell: Cell = level.outlets[element.item]
            let out: SIMD3<Double> = planeDirection(outletEdge(cell, snapshot))
            // along × out points up (the notch is symmetric across `along`), so culling keeps the notch.
            let along: SIMD3<Double> = SIMD3(out.y, -out.x, 0)
            try parts.shapeQuad(centre: c, u: along, v: out, half: SIMD2(notchHalfAlong * s, notchHalfOut * s),
                                code: code(.outlet))
        case .cloud:
            guard let cell = element.cell else { return }
            try cloud(&parts, cell, fixed: element.item == 1, snapshot)
        case .weather:
            for particle in particles(tier) {
                try parts.flatQuad(centre: particle.centre, half: SIMD2(weatherHalf, weatherHalf),
                                   code: code(.weather, value: particle.phase))
            }
        case .gauge:
            try gauge(&parts, snapshot)
        case .pip:
            let row: (pips: [(slot: Int, filled: Bool, kind: Double)], slots: Int) = pips(snapshot)
            for pip in row.pips where pip.slot == element.item {
                let half: Double = min(pipHalf, 0.3 * pipSlotStep(row.slots))
                try parts.flatQuad(centre: c, half: SIMD2(half, half),
                                   code: code(pip.filled ? .pipFilled : .pipHollow, value: pip.kind))
            }
        case .actionsBar:
            let half: SIMD2<Double> = SIMD2(barFill * actionsSlot(snapshot) / 2, actionsHeight / 2)
            let material: Material = element.item < litActions(snapshot) ? .actionsLit : .actionsUnlit
            try parts.flatQuad(centre: c, half: half, code: code(material))
        case .glow:
            return
        }
    }

    // MARK: Terrain

    /// The grid lines of a bevelled top across one axis, as shares of s: −0.5, then `subdivisions` + 1 lines from
    /// −0.35 to 0.35, then 0.5.
    static func gridLines(_ subdivisions: Int) -> [Double] {
        let n: Int = max(subdivisions, 1)
        var lines: [Double] = [-0.5]
        for k in 0...n { lines.append(-innerHalf + 2 * innerHalf * Double(k) / Double(n)) }
        lines.append(0.5)
        return lines
    }

    /// Draws `cell`'s top: at the bevelled tiers the inner square (top-coded, flat at z(h), normal up, a_uv.y the wet
    /// share) and the rim (wall-coded, smooth normals, a_uv.y the strata coordinate) meeting the neighbours at the
    /// rim points' mean heights; at `level-2` one flat quad of half 0.5·s.
    static func top(_ parts: inout Parts, _ cell: Cell, _ snapshot: Snapshot, tier: ErosionPainterTier)
        throws(MeshError) {
        let s: Double = snapshot.fitScale
        let c: SIMD3<Double> = centre(cell, snapshot)
        let z: Double = shownZ(cell, snapshot) ?? heightBase
        let t: Double = strata(cell, snapshot)
        let wet: Double = flowShare(flow(cell, snapshot), snapshot)
        let up: SIMD3<Double> = SIMD3(0, 0, 1)
        let topCode: Double = code(.top, value: t)
        var batch: Batch = Batch()
        guard tier.bevelled else {
            let h: Double = 0.5 * s
            batch.face([c + SIMD3(-h, -h, z), c + SIMD3(h, -h, z), c + SIMD3(h, h, z), c + SIMD3(-h, h, z)],
                       normal: up, code: topCode, local: wet)
            try batch.emit(into: &parts)
            return
        }
        let lines: [Double] = gridLines(tier.subdivisions)
        let m: Int = lines.count
        var points: [[SIMD3<Double>]] = []
        for i in 0..<m {
            var column: [SIMD3<Double>] = []
            for j in 0..<m {
                let dx: Int = i == 0 ? -1 : (i == m - 1 ? 1 : 0)
                let dy: Int = j == 0 ? -1 : (j == m - 1 ? 1 : 0)
                let pz: Double = dx == 0 && dy == 0 ? z : rimZ(cell, dx: dx, dy: dy, snapshot)
                column.append(SIMD3(c.x + lines[i] * s, c.y + lines[j] * s, pz))
            }
            points.append(column)
        }
        func isRim(_ i: Int, _ j: Int) -> Bool { i == 0 || j == 0 || i == m - 2 || j == m - 2 }
        // Smooth rim normals: the sum of the rim faces' normals at each point.
        var sums: [[SIMD3<Double>]] = Array(repeating: Array(repeating: SIMD3(0, 0, 0), count: m), count: m)
        for i in 0..<(m - 1) {
            for j in 0..<(m - 1) where isRim(i, j) {
                var n: SIMD3<Double> = cross(points[i + 1][j + 1] - points[i][j], points[i][j + 1] - points[i + 1][j])
                if n.z < 0 { n = -n }
                let face: SIMD3<Double> = unit(n)
                sums[i][j] += face
                sums[i + 1][j] += face
                sums[i][j + 1] += face
                sums[i + 1][j + 1] += face
            }
        }
        var rimIDs: [[Int]] = Array(repeating: Array(repeating: -1, count: m), count: m)
        var topIDs: [[Int]] = Array(repeating: Array(repeating: -1, count: m), count: m)
        for i in 0..<m {
            for j in 0..<m {
                let p: SIMD3<Double> = points[i][j]
                if sums[i][j] != SIMD3(0, 0, 0) {
                    rimIDs[i][j] = batch.vertex(p, normal: unit(sums[i][j]), code: code(.wall, value: t),
                                                local: strataCoordinate(p.z))
                }
                if i >= 1 && i <= m - 2 && j >= 1 && j <= m - 2 {
                    topIDs[i][j] = batch.vertex(p, normal: up, code: topCode, local: wet)
                }
            }
        }
        for i in 0..<(m - 1) {
            for j in 0..<(m - 1) {
                let ids: [[Int]] = isRim(i, j) ? rimIDs : topIDs
                batch.quad(ids[i][j], ids[i + 1][j], ids[i + 1][j + 1], ids[i][j + 1])
            }
        }
        try batch.emit(into: &parts)
    }

    /// Draws `cell`'s vertical walls (`level-2`): on every edge toward a lower on-board neighbour a quad from z(h) down
    /// to the neighbour's top, facing outward.
    static func walls(_ parts: inout Parts, _ cell: Cell, _ snapshot: Snapshot) throws(MeshError) {
        let z: Double = shownZ(cell, snapshot) ?? heightBase
        let t: Double = strata(cell, snapshot)
        var batch: Batch = Batch()
        for direction in ErosionPainterDirection.allCases {
            guard let low = shownZ(cell.moved(direction), snapshot), low < z - 1e-12 else { continue }
            let edge: (a: SIMD3<Double>, b: SIMD3<Double>) = edgeCorners(cell, direction, snapshot)
            batch.wall(a: edge.a, b: edge.b, top: z, bottom: low, normal: planeDirection(direction),
                       code: code(.wall, value: t))
        }
        try batch.emit(into: &parts)
    }

    /// The two corners (z 0) of `cell`'s edge toward `direction`.
    static func edgeCorners(_ cell: Cell, _ direction: ErosionPainterDirection, _ snapshot: Snapshot)
        -> (a: SIMD3<Double>, b: SIMD3<Double>) {
        let h: Double = 0.5 * snapshot.fitScale
        let c: SIMD3<Double> = centre(cell, snapshot)
        let out: SIMD3<Double> = planeDirection(direction)
        let along: SIMD3<Double> = SIMD3(-out.y, out.x, 0)
        return (c + out * h - along * h, c + out * h + along * h)
    }

    /// Draws `cell`'s skirt on every board edge it touches: from the top's edge (the rim's outer line at the bevelled
    /// tiers, z(h) at `level-2`) down to z = 0, facing outward.
    static func skirt(_ parts: inout Parts, _ cell: Cell, _ snapshot: Snapshot, tier: ErosionPainterTier)
        throws(MeshError) {
        let s: Double = snapshot.fitScale
        let z: Double = shownZ(cell, snapshot) ?? heightBase
        let t: Double = strata(cell, snapshot)
        let c: SIMD3<Double> = centre(cell, snapshot)
        var batch: Batch = Batch()
        for direction in ErosionPainterDirection.allCases where !onBoard(cell.moved(direction), snapshot) {
            let normal: SIMD3<Double> = planeDirection(direction)
            guard tier.bevelled else {
                let edge: (a: SIMD3<Double>, b: SIMD3<Double>) = edgeCorners(cell, direction, snapshot)
                batch.wall(a: edge.a, b: edge.b, top: z, bottom: 0, normal: normal, code: code(.skirt, value: t))
                continue
            }
            // The rim's outer line along this side, from one corner to the other.
            let lines: [Double] = gridLines(tier.subdivisions)
            let offset: (column: Int, row: Int) = direction.offset
            var line: [SIMD3<Double>] = []
            for (k, share) in lines.enumerated() {
                let end: Int = k == 0 ? -1 : (k == lines.count - 1 ? 1 : 0)
                let dx: Int = offset.column != 0 ? offset.column : end
                let dy: Int = offset.row != 0 ? -offset.row : end
                let x: Double = offset.column != 0 ? 0.5 * Double(offset.column) : share
                let y: Double = offset.row != 0 ? -0.5 * Double(offset.row) : share
                line.append(SIMD3(c.x + x * s, c.y + y * s, rimZ(cell, dx: dx, dy: dy, snapshot)))
            }
            for k in 0..<(line.count - 1) {
                let a: SIMD3<Double> = line[k]
                let b: SIMD3<Double> = line[k + 1]
                let skirtCode: Double = code(.skirt, value: t)
                let ia: Int = batch.vertex(a, normal: normal, code: skirtCode, local: strataCoordinate(a.z))
                let ib: Int = batch.vertex(b, normal: normal, code: skirtCode, local: strataCoordinate(b.z))
                let ib0: Int = batch.vertex(SIMD3(b.x, b.y, 0), normal: normal, code: skirtCode, local: 0)
                let ia0: Int = batch.vertex(SIMD3(a.x, a.y, 0), normal: normal, code: skirtCode, local: 0)
                batch.quad(ia0, ib0, ib, ia)
            }
        }
        try batch.emit(into: &parts)
    }

    // MARK: Markers

    /// Draws canyon cell `index`: the dashed outline (filled on target; broken on a marked drainage failure), the
    /// chevron toward its target drain (broken with the outline) and the ghost frame at z(target) (broken on a
    /// marked depth failure).
    static func canyon(_ parts: inout Parts, _ index: Int, _ snapshot: Snapshot) throws(MeshError) {
        let target: ErosionPainterCanyonCell = snapshot.level.canyon[index]
        let s: Double = snapshot.fitScale
        let top: SIMD3<Double> = topCentre(target.cell, snapshot)
        let drainage: Bool = drainageCell(snapshot) == target.cell
        try parts.flatQuad(centre: top + SIMD3(0, 0, canyonLift), half: SIMD2(canyonHalf * s, canyonHalf * s),
                           code: code(.canyonOutline, value: snapshot.isOnTarget(index) ? 1 : 0, broken: drainage))
        let along: SIMD3<Double> = planeDirection(target.drain)
        let across: SIMD3<Double> = SIMD3(along.y, -along.x, 0)
        try parts.shapeQuad(centre: top + along * (chevronOffset * s) + SIMD3(0, 0, chevronLift), u: across, v: along,
                            half: SIMD2(chevronHalf * s, chevronHalf * s), code: code(.chevron, broken: drainage))
        let ghostZ: Double = topZ(target.targetHeight, floor: snapshot.level.floor) + canyonLift
        try parts.flatQuad(centre: SIMD3(top.x, top.y, ghostZ), half: SIMD2(canyonHalf * s, canyonHalf * s),
                           code: code(.canyonGhost, broken: depthCell(snapshot) == target.cell))
    }

    /// Draws ridge `index`: the crest (one prism when held, two with a gap when worn; valued 1 when held) and the
    /// guard line at z(guard); both broken on a marked ridge failure.
    static func ridge(_ parts: inout Parts, _ index: Int, _ snapshot: Snapshot) throws(MeshError) {
        let marker: ErosionPainterRidge = snapshot.level.ridges[index]
        let s: Double = snapshot.fitScale
        let top: SIMD3<Double> = topCentre(marker.cell, snapshot)
        let held: Bool = snapshot.isHeld(index)
        let broken: Bool = ridgeCell(snapshot) == marker.cell
        let crest: Double = code(.ridgeCrest, value: held ? 1 : 0, broken: broken)
        if held {
            try prism(&parts, centre: top, length: ridgeLength * s, scale: s, code: crest)
        } else {
            let piece: Double = (ridgeLength - ridgeGap) / 2 * s
            let shift: Double = (ridgeGap / 2) * s + piece / 2
            try prism(&parts, centre: top - SIMD3(shift, 0, 0), length: piece, scale: s, code: crest)
            try prism(&parts, centre: top + SIMD3(shift, 0, 0), length: piece, scale: s, code: crest)
        }
        let guardZ: Double = topZ(marker.guardHeight, floor: snapshot.level.floor) + guardLift
        try parts.flatQuad(centre: SIMD3(top.x, top.y, guardZ), half: SIMD2(guardHalf * s, guardHalf * s),
                           code: code(.guardLine, broken: broken))
    }

    /// Draws a crest prism of `length` along x on `centre` (its base at centre.z): a triangular cross-section 0.2·s
    /// wide and 0.1·s high, two sloped faces and two end triangles, flat normals.
    static func prism(_ parts: inout Parts, centre c: SIMD3<Double>, length: Double, scale: Double,
                      code value: Double) throws(MeshError) {
        let a: Double = length / 2
        let w: Double = ridgeHalfWidth * scale
        let h: Double = ridgeHeight * scale
        var batch: Batch = Batch()
        let south: SIMD3<Double> = unit(SIMD3(0, -h, w))
        let north: SIMD3<Double> = unit(SIMD3(0, h, w))
        batch.face([c + SIMD3(-a, -w, 0), c + SIMD3(a, -w, 0), c + SIMD3(a, 0, h), c + SIMD3(-a, 0, h)],
                   normal: south, code: value, local: 0)
        batch.face([c + SIMD3(a, w, 0), c + SIMD3(-a, w, 0), c + SIMD3(-a, 0, h), c + SIMD3(a, 0, h)],
                   normal: north, code: value, local: 0)
        for side in [-1.0, 1.0] {
            let normal: SIMD3<Double> = SIMD3(side, 0, 0)
            let i0: Int = batch.vertex(c + SIMD3(side * a, -w, 0), normal: normal, code: value, local: 0)
            let i1: Int = batch.vertex(c + SIMD3(side * a, w, 0), normal: normal, code: value, local: 0)
            let i2: Int = batch.vertex(c + SIMD3(side * a, 0, h), normal: normal, code: value, local: 0)
            batch.triangle(i0, i1, i2)
        }
        try batch.emit(into: &parts)
    }

    /// Draws the streak half of `source` (a cell index row · W + column) drawn with `cell`: the outgoing half when
    /// `cell` is the source, else the incoming half from the donor (with its fall strip at `level-2`).
    static func streak(_ parts: inout Parts, receiverOrSource cell: Cell, source: Int, _ snapshot: Snapshot,
                       tier: ErosionPainterTier) throws(MeshError) {
        let width: Int = max(snapshot.level.width, 1)
        let donor: Cell = Cell(column: source % width, row: source / width)
        let s: Double = snapshot.fitScale
        let f: Int = flow(donor, snapshot)
        let value: Double = flowShare(f, snapshot)
        let dashes: Double = Double(tier.dashes(flow: f, largest: snapshot.largestFlow))
        let ribbonWidth: Double = streakWidth(f, snapshot)
        let streakCode: Double = code(.water, value: value)
        let top: SIMD3<Double> = topCentre(cell, snapshot)
        let lift: SIMD3<Double> = SIMD3(0, 0, streakLift)
        if donor == cell {
            guard let out = outgoing(cell, snapshot) else { return }
            let dir: SIMD3<Double> = planeDirection(out.direction)
            let length: Double = out.outlet ? 0.5 : 1
            let edge: SIMD3<Double> = top + dir * (0.5 * s)
            let edgeZ: Double = Self.edgeZ(cell, toward: out.direction, snapshot, tier: tier)
            var sections: [(point: SIMD3<Double>, dash: Double)] = [(top + lift, 0)]
            if tier.bevelled { sections.append((top + dir * (innerHalf * s) + lift, dashes * innerHalf / length)) }
            sections.append((SIMD3(edge.x, edge.y, edgeZ) + lift, dashes * 0.5 / length))
            try ribbon(&parts, sections: sections, across: SIMD3(-dir.y, dir.x, 0), width: ribbonWidth,
                       code: streakCode)
            return
        }
        // Incoming: the donor lies toward `toward` from the receiver.
        var toward: ErosionPainterDirection = .north
        for direction in ErosionPainterDirection.allCases where cell.moved(direction) == donor { toward = direction }
        let dir: SIMD3<Double> = planeDirection(toward)
        let edge: SIMD3<Double> = top + dir * (0.5 * s)
        let edgeZ: Double = Self.edgeZ(cell, toward: toward, snapshot, tier: tier)
        var sections: [(point: SIMD3<Double>, dash: Double)] = [(SIMD3(edge.x, edge.y, edgeZ) + lift, dashes * 0.5)]
        if tier.bevelled { sections.append((top + dir * (innerHalf * s) + lift, dashes * (1 - innerHalf))) }
        sections.append((top + lift, dashes))
        let across: SIMD3<Double> = SIMD3(dir.y, -dir.x, 0)
        try ribbon(&parts, sections: sections, across: across, width: ribbonWidth, code: streakCode)
        if !tier.bevelled, let high = shownZ(donor, snapshot), high > top.z + 1e-12 {
            // The fall strip down the donor's wall, just in front of it.
            let foot: SIMD3<Double> = SIMD3(edge.x, edge.y, top.z) - dir * streakLift
            let h: SIMD3<Double> = across * (ribbonWidth / 2)
            let drop: Double = dashes * min((high - top.z) / s, 1)
            let fallCode: Double = code(.fall, value: value)
            let crown: SIMD3<Double> = SIMD3(foot.x, foot.y, high)
            try parts.quad([foot - h, foot + h, crown + h, crown - h], code: fallCode,
                           local: [dashes * 0.5 + drop, dashes * 0.5 + drop, dashes * 0.5, dashes * 0.5],
                           normals: [SIMD3(-1, 0, 0), SIMD3(1, 0, 0), SIMD3(1, 0, 0), SIMD3(-1, 0, 0)],
                           facing: -dir)
        }
    }

    /// Draws a ribbon through `sections` (centre-line points with their dash coordinates), `width` wide across
    /// `across`, facing up: a_normal (−1, 0, 0) on the left edge, (1, 0, 0) on the right, a_uv.y the dash coordinate.
    static func ribbon(_ parts: inout Parts, sections: [(point: SIMD3<Double>, dash: Double)], across: SIMD3<Double>,
                       width: Double, code value: Double) throws(MeshError) {
        guard sections.count >= 2 else { return }
        let h: SIMD3<Double> = across * (width / 2)
        let left: SIMD3<Double> = SIMD3(-1, 0, 0)
        let right: SIMD3<Double> = SIMD3(1, 0, 0)
        for k in 0..<(sections.count - 1) {
            let a: (point: SIMD3<Double>, dash: Double) = sections[k]
            let b: (point: SIMD3<Double>, dash: Double) = sections[k + 1]
            try parts.quad([a.point - h, b.point - h, b.point + h, a.point + h], code: value,
                           local: [a.dash, b.dash, b.dash, a.dash], normals: [left, left, right, right])
        }
    }

    /// Draws the `tier.rainStreaks` falling rain streaks onto `cell`: vertical strips facing the viewer (−y) at hashed
    /// offsets within ±0.3·s, from the cloud base down to the top + 0.006, valued by their phase k / n.
    static func rainStreaks(_ parts: inout Parts, _ cell: Cell, _ snapshot: Snapshot, tier: ErosionPainterTier)
        throws(MeshError) {
        let n: Int = max(tier.rainStreaks, 0)
        let s: Double = snapshot.fitScale
        let top: SIMD3<Double> = topCentre(cell, snapshot)
        let seed: Int = cell.row * 64 + cell.column
        let foot: Double = top.z + streakLift
        let length: Double = max(cloudAltitude - foot, 0)
        guard length > 0 else { return }
        for k in 0..<n {
            let x: Double = top.x + (2 * hash(seed, k) - 1) * rainSpread * s
            let y: Double = top.y + (2 * hash(k + 31, seed) - 1) * rainSpread * s
            try parts.shapeQuad(centre: SIMD3(x, y, foot + length / 2), u: SIMD3(1, 0, 0), v: SIMD3(0, 0, 1),
                                half: SIMD2(max(rainHalf * s, 0.001), length / 2),
                                code: code(.rain, value: Double(k) / Double(max(n, 1))))
        }
    }

    /// Draws the cloud over `cell`: the west and east satellite domes, then the main dome, at the cloud altitude; a
    /// fixed cloud's anchor bar after them, 0.3·s toward the viewer and 0.02 below the base.
    static func cloud(_ parts: inout Parts, _ cell: Cell, fixed: Bool, _ snapshot: Snapshot) throws(MeshError) {
        let s: Double = snapshot.fitScale
        let base: SIMD3<Double> = cloudCentre(cell, snapshot)
        for k in 0..<cloudOffsets.count {
            let offset: SIMD2<Double> = cloudOffsets[k]
            try dome(&parts, centre: base + SIMD3(offset.x * s, offset.y * s, 0), radius: cloudRadii[k + 1] * s,
                     code: code(.cloud))
        }
        try dome(&parts, centre: base, radius: cloudRadii[0] * s, code: code(.cloud))
        if fixed {
            try parts.flatQuad(centre: base + SIMD3(0, anchorOffset * s, -anchorDrop),
                               half: SIMD2(anchorHalf.x * s, anchorHalf.y * s), code: code(.anchor))
        }
    }

    /// Draws a flattened dome of `radius` and height 0.55 · radius on `centre` with 12 segments and three latitude
    /// rings below the apex; a_normal the ellipsoid normal, a_uv.y the radial share cos φ.
    static func dome(_ parts: inout Parts, centre c: SIMD3<Double>, radius: Double, code value: Double)
        throws(MeshError) {
        let n: Int = domeSegments
        let h: Double = domeHeight * radius
        var batch: Batch = Batch()
        var rings: [[Int]] = []
        for j in 0..<domeRings {
            let phi: Double = Double(j) / Double(domeRings) * Double.pi / 2
            var ring: [Int] = []
            for k in 0..<n {
                let theta: Double = 2 * Double.pi * Double(k) / Double(n)
                let p: SIMD3<Double> = c + SIMD3(radius * cos(phi) * cos(theta), radius * cos(phi) * sin(theta),
                                                 h * sin(phi))
                let normal: SIMD3<Double> = unit(SIMD3(h * cos(phi) * cos(theta), h * cos(phi) * sin(theta),
                                                       radius * sin(phi)))
                ring.append(batch.vertex(p, normal: normal, code: value, local: cos(phi)))
            }
            rings.append(ring)
        }
        let apex: Int = batch.vertex(c + SIMD3(0, 0, h), normal: SIMD3(0, 0, 1), code: value, local: 0)
        for j in 0..<(domeRings - 1) {
            for k in 0..<n {
                let k1: Int = (k + 1) % n
                batch.quad(rings[j][k], rings[j][k1], rings[j + 1][k1], rings[j + 1][k])
            }
        }
        for k in 0..<n { batch.triangle(rings[domeRings - 1][k], rings[domeRings - 1][(k + 1) % n], apex) }
        try batch.emit(into: &parts)
    }

    /// Draws the ledger gauge: the plate, the ground, reserve and exported segments (lengths proportional to the
    /// shown ledger over its total, each valued by its share) and four ticks (both ends, both boundaries).
    static func gauge(_ parts: inout Parts, _ snapshot: Snapshot) throws(MeshError) {
        try parts.plate(left: plateLeft, right: plateRight, low: gaugeY - plateHalf, high: gaugeY + plateHalf, z: 0,
                        code: code(.gaugePlate))
        let ledger: ErosionPainterLedger = snapshot.shownLedger
        let values: [(value: Int, material: Material)] = [(max(ledger.ground, 0), .ground),
                                                          (max(ledger.reserve, 0), .reserve),
                                                          (max(ledger.exported, 0), .exported)]
        var total: Int = 0
        for entry in values { total += entry.value }
        let whole: Double = Double(max(total, 1))
        var x: Double = fillStart
        var ticks: [Double] = [fillStart]
        for (k, entry) in values.enumerated() {
            let share: Double = Double(entry.value) / whole
            let end: Double = x + (fillEnd - fillStart) * share
            if end > x + 1e-12 {
                try parts.plate(left: x, right: end, low: gaugeY - fillHalf, high: gaugeY + fillHalf, z: 0,
                                code: code(entry.material, value: share))
            }
            x = end
            if k < values.count - 1 { ticks.append(end) }
        }
        ticks.append(fillEnd)
        for tick in ticks {
            try parts.flatQuad(centre: SIMD3(tick, gaugeY, 0), half: SIMD2(tickHalfWidth, tickHalfHeight),
                               code: code(.tick))
        }
    }

    /// Draws the backdrop: a quad on the view axis at ``backdropDistance``, perpendicular to it (a_normal its plane
    /// offsets, a_uv.y the height; colours the gradient at its bottom and top); for a non-authored `orbit` the quad of
    /// ``backdropFrame(_:)`` (feature 524).
    static func backdrop(_ parts: inout Parts, orbit: ErosionPainterViewOrbit = .authored) throws(MeshError) {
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

    /// The view basis of the fixed camera: forward (unit, eye → target), right (forward × +y) and up (right × forward).
    static func viewBasis() -> (forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>) {
        let f: SIMD3<Double> = unit(lookAt - eye)
        let r: SIMD3<Double> = unit(cross(f, SIMD3(0, 1, 0)))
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

    /// The fixed camera for `aspect` (research R10): from (0, −2.3, 3.0) looking at (0, −0.2, 0.35) with +y up; the
    /// vertical field of view is the smallest that holds every corner of the box x −1.05 … 1.05, y −1.45 … 1.05,
    /// z 0 … 1.6 inside the view with ``fitMargin`` per side (the box is convex and in front of the eye, so every
    /// point inside it keeps a margin of at least 5 % for aspect 0.4 … 2.5). A non-finite or non-positive aspect (a
    /// zero-size view) uses 1. Independent of the snapshot, the tier and the time.
    public static func camera(aspect: Double) -> ErosionPainterCamera {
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
        let view: Mat4 = Mat4.lookAt(eye: vec(eye), target: vec(lookAt), up: Vec3(0, 1, 0))
        let projection: Mat4 = Mat4.perspective(fovY: fovY, aspect: a, near: near, far: far)
        return ErosionPainterCamera(eye: eye, target: lookAt, fovY: fovY, aspect: a, near: near, far: far,
                                    view: view, projection: projection, viewProjection: projection * view)
    }

    /// The backdrop's centre: on the view axis at ``backdropDistance`` from the eye.
    public static func backdropCentre() -> SIMD3<Double> { eye + viewBasis().forward * backdropDistance }

    /// The backdrop's half width and half height: large enough to fill the view at its plane for every aspect in
    /// ``backdropAspects`` (5 % over).
    public static func backdropHalf() -> SIMD2<Double> {
        let tall: ErosionPainterCamera = camera(aspect: backdropAspects.lowerBound)
        let wide: ErosionPainterCamera = camera(aspect: backdropAspects.upperBound)
        let tanTall: Double = tan(tall.fovY / 2)
        let tanWide: Double = tan(wide.fovY / 2)
        let halfHeight: Double = backdropDistance * max(tanTall, tanWide) * 1.05
        let halfWidth: Double = backdropDistance * max(tanTall * tall.aspect, tanWide * wide.aspect) * 1.05
        return SIMD2(halfWidth, halfHeight)
    }

    /// The backdrop height h (0 at its bottom, 1 at its top; a_uv.y) seen at view point `view` (0 … 1, y down) through
    /// `camera`: the gradient's coordinate at that pixel (the backdrop is perpendicular to the view axis).
    public static func backdropHeight(view: SIMD2<Double>, camera: ErosionPainterCamera) -> Double {
        let y: Double = (1 - 2 * view.y) * backdropDistance * tan(camera.fovY / 2)
        let half: Double = backdropHalf().y
        return min(max((y + half) / (2 * half), 0), 1)
    }

    /// The sky colour at height `height` (0 … 1, clamped): sky low mixed toward sky high by the height, then toward
    /// sunset by 0.35 · exp(−((h − 0.62) / 0.07)²) (the soft band, at most 35 %). Still: no time, no texture.
    public static func backdropColour(height: Double) -> Vec4 {
        let t: Double = height.isFinite ? min(max(height, 0), 1) : 0
        let base: Vec4 = mix(ErosionPainterPalette.skyLow, ErosionPainterPalette.skyHigh, t)
        let band: Double = sunsetPeak * exp(-((t - sunsetCentre) / sunsetWidth) * ((t - sunsetCentre) / sunsetWidth))
        return mix(base, ErosionPainterPalette.sunset, band)
    }

    /// `point` in view coordinates 0 … 1 (x right, y down), or nil when it is not finite or behind the eye.
    public static func project(_ point: SIMD3<Double>, camera: ErosionPainterCamera) -> SIMD2<Double>? {
        guard point.x.isFinite, point.y.isFinite, point.z.isFinite,
              let p = ScreenProjection.project(vec(point), viewProjection: camera.viewProjection,
                                               viewport: Vec2(1, 1))?.point,
              p.x.isFinite, p.y.isFinite else { return nil }
        return SIMD2(p.x, p.y)
    }

    // MARK: Orbit, ghosts and inspection (feature 524)

    /// The camera for `orbit` (clamped, see ``ErosionPainterViewOrbit/clamped()``) and `aspect` (feature 524,
    /// T-R02G2304-002; FR-R02G2304-008): the authored frame turned by the orbit (``orbitFrame(_:)``), the authored
    /// field of view for the aspect, and the eye on the turned view axis at the larger of the authored distance
    /// (≈ 3.38) and the distance at which every corner of the authored box lies inside the view with ``refitMargin``
    /// per side, so everything inside the box keeps a margin of at least 5 % at every orbit and aspect 0.4 … 2.5; every
    /// corner stays in front of the eye. The target is always the look-at point (the yaw pivot). Near half the nearest
    /// corner's depth (at least 0.001), far 2 past the larger of the farthest corner's depth + 1 and the orbit
    /// backdrop. At the authored orbit it is ``camera(aspect:)``, bit for bit. Presentation only; independent of the
    /// snapshot, the tier and the time.
    public static func camera(aspect: Double, orbit: ErosionPainterViewOrbit) -> ErosionPainterCamera {
        let o: ErosionPainterViewOrbit = orbit.clamped()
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
        return ErosionPainterCamera(eye: eyePoint, target: frame.target, fovY: fovY, aspect: a, near: near, far: far,
                                    view: view, projection: projection, viewProjection: projection * view)
    }

    /// The authored distance from the eye to the look-at point, |(0, −2.1, 2.65)| ≈ 3.38 (feature 524).
    static var authoredDistance: Double {
        let d: SIMD3<Double> = eye - lookAt
        return dot(d, d).squareRoot()
    }

    /// How far beyond the look-at point an orbit's backdrop stands along the view axis: ``backdropDistance`` − the
    /// authored distance (≈ 4.62; the authored backdrop's offset) (feature 524).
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

    /// The frame of `orbit` (clamped; feature 524): the look-at point, the unit direction from it back towards the eye
    /// and the unit up direction. The authored frame (back along (0, −2.1, 2.65), up ``viewBasis()``'s) is turned
    /// rigidly by −pitch about +x (so a positive pitch raises the eye; the frame never rolls, even with the eye near
    /// the vertical at pitch +35°), then by the yaw about +z; the look-at point is the pivot and stays put.
    static func orbitFrame(_ orbit: ErosionPainterViewOrbit)
        -> (target: SIMD3<Double>, back: SIMD3<Double>, up: SIMD3<Double>) {
        let o: ErosionPainterViewOrbit = orbit.clamped()
        let back0: SIMD3<Double> = unit(eye - lookAt)
        let up0: SIMD3<Double> = viewBasis().up
        let back1: SIMD3<Double> = pitched(back0, -o.pitch)
        let up1: SIMD3<Double> = pitched(up0, -o.pitch)
        return (target: lookAt, back: unit(yawed(back1, o.yaw)), up: unit(yawed(up1, o.yaw)))
    }

    /// `camera`'s unit forward, right and up vectors, read from its view matrix (feature 524): for the authored camera
    /// those of ``viewBasis()`` within rounding.
    public static func viewBasis(_ camera: ErosionPainterCamera)
        -> (forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>) {
        let v: Mat4 = camera.view
        let right: SIMD3<Double> = SIMD3(v.c0.x, v.c1.x, v.c2.x)
        let up: SIMD3<Double> = SIMD3(v.c0.y, v.c1.y, v.c2.y)
        let forward: SIMD3<Double> = SIMD3(-v.c0.z, -v.c1.z, -v.c2.z)
        return (forward: forward, right: right, up: up)
    }

    /// The eye the board mesh is built for (feature 524): ``eye`` at the authored orbit, else the eye of the orbit's
    /// camera at aspect 1 (an orbit camera's eye moves only along its view axis with the aspect, so the far-first
    /// emission of the solids is the same for every aspect but in extreme cases).
    public static func drawnEye(_ orbit: ErosionPainterViewOrbit) -> SIMD3<Double> {
        guard !orbit.isAuthored else { return eye }
        return camera(aspect: 1, orbit: orbit).eye
    }

    /// The view axis the board mesh is built for (feature 524): ``viewBasis()``'s forward at the authored orbit, else
    /// the orbit frame's forward (the unit direction from the eye to the look-at point).
    static func drawnForward(_ orbit: ErosionPainterViewOrbit) -> SIMD3<Double> {
        guard !orbit.isAuthored else { return viewBasis().forward }
        return -orbitFrame(orbit).back
    }

    /// The backdrop quad of `orbit` (feature 524): its centre, the view axis it is perpendicular to, its right and up
    /// directions and its half size. At the authored orbit R02-G23-03's (``backdropCentre()``, ``viewBasis()``,
    /// ``backdropHalf()``); otherwise centred ``orbitBackdropOffset`` beyond the look-at point on the orbit's view
    /// axis, with ``backdropHalf()`` scaled by the largest (eye distance + offset) / ``backdropDistance`` of the
    /// orbit's cameras at ``orbitBackdropAspects`` and by ``orbitBackdropSlack``, so it fills the view of every orbit
    /// camera.
    static func backdropFrame(_ orbit: ErosionPainterViewOrbit)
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
            let view: ErosionPainterCamera = camera(aspect: aspect, orbit: orbit)
            let d: SIMD3<Double> = view.eye - view.target
            scale = max(scale, (dot(d, d).squareRoot() + orbitBackdropOffset) / backdropDistance)
        }
        let half: SIMD2<Double> = backdropHalf() * (scale * orbitBackdropSlack)
        return (centre: frame.target + forward * orbitBackdropOffset, forward: forward, right: right, up: up,
                half: half)
    }

    /// The backdrop's centre seen from `orbit` (feature 524): ``backdropFrame(_:)``'s centre; ``backdropCentre()`` at
    /// the authored orbit.
    public static func backdropCentre(orbit: ErosionPainterViewOrbit) -> SIMD3<Double> {
        backdropFrame(orbit).centre
    }

    /// The point a ghost streak passes over `cell` (feature 524): the cell's centre at ``ghostLift`` above the higher
    /// of its shown top and its top at the previewed final height in `report`.
    static func ghostPoint(_ cell: Cell, _ report: ErosionPainterReport, _ snapshot: Snapshot) -> SIMD3<Double> {
        let c: SIMD3<Double> = centre(cell, snapshot)
        let shown: Double = shownZ(cell, snapshot) ?? heightBase
        var previewed: Double = shown
        if report.finalHeights.indices.contains(cell.row),
           report.finalHeights[cell.row].indices.contains(cell.column) {
            previewed = topZ(report.finalHeights[cell.row][cell.column], floor: snapshot.level.floor)
        }
        return SIMD3(c.x, c.y, max(shown, previewed) + ghostLift)
    }

    /// The ghost streaks of `snapshot`'s preview (feature 524, clarification Q3): for an accepted preview, in cell
    /// drawing order, every cell with flow above 0 in the previewed report's last epoch whose final drain leads to a
    /// cell on the board (the segment between the two ``ghostPoint(_:_:_:)``s) or to an outlet (from its ghost point
    /// half a cell to the outlet edge, `outlet` true); empty without a preview, for a refused one or for a report
    /// without epochs.
    static func ghostStreaks(_ snapshot: Snapshot)
        -> [(from: SIMD3<Double>, to: SIMD3<Double>, outlet: Bool)] {
        guard let report = snapshot.preview?.report, let last = report.epochs.last else { return [] }
        let level: ErosionPainterLevel = snapshot.level
        let s: Double = snapshot.fitScale
        var streaks: [(from: SIMD3<Double>, to: SIMD3<Double>, outlet: Bool)] = []
        for cell in cellOrder(width: level.width, height: level.height) {
            guard last.flow.indices.contains(cell.row), last.flow[cell.row].indices.contains(cell.column),
                  last.flow[cell.row][cell.column] > 0, report.finalDrains.indices.contains(cell.row),
                  report.finalDrains[cell.row].indices.contains(cell.column) else { continue }
            let from: SIMD3<Double> = ghostPoint(cell, report, snapshot)
            switch report.finalDrains[cell.row][cell.column] {
            case .toward(let direction):
                let receiver: Cell = cell.moved(direction)
                guard level.contains(receiver) else { continue }
                streaks.append((from: from, to: ghostPoint(receiver, report, snapshot), outlet: false))
            case .outlet:
                let to: SIMD3<Double> = from + planeDirection(outletEdge(cell, snapshot)) * (0.5 * s)
                streaks.append((from: from, to: to, outlet: true))
            case .pit:
                continue
            }
        }
        return streaks
    }

    /// The `count` dashes (at least 1) of a ghost streak from `a` to `b` (feature 524): dash k spans the shares
    /// (k + (1 − duty) / 2) / n … (k + (1 + duty) / 2) / n of the segment, duty ``ghostDuty``.
    static func ghostDashSegments(from a: SIMD3<Double>, to b: SIMD3<Double>, count: Int)
        -> [(from: SIMD3<Double>, to: SIMD3<Double>)] {
        let n: Int = max(count, 1)
        var dashes: [(from: SIMD3<Double>, to: SIMD3<Double>)] = []
        for k in 0..<n {
            let t0: Double = (Double(k) + (1 - ghostDuty) / 2) / Double(n)
            let t1: Double = (Double(k) + (1 + ghostDuty) / 2) / Double(n)
            dashes.append((from: a + (b - a) * t0, to: a + (b - a) * t1))
        }
        return dashes
    }

    /// Draws the ghost streaks of `snapshot`'s accepted preview (feature 524): each dash a water ribbon (value 0)
    /// ``ghostWidth``·s wide, facing up, a_normal (−1, ``ghostMark``, 0) on its left edge and (1, ``ghostMark``, 0) on
    /// its right, a_uv.y 0 at its start and 1 at its end; ``ghostDashes`` dashes per streak between two cells, one on
    /// an outlet half; nothing without a preview or for a refused one.
    static func ghosts(_ parts: inout Parts, _ snapshot: Snapshot) throws(MeshError) {
        let width: Double = ghostWidth * snapshot.fitScale
        let value: Double = code(.water)
        let left: SIMD3<Double> = SIMD3(-1, ghostMark, 0)
        let right: SIMD3<Double> = SIMD3(1, ghostMark, 0)
        for streak in ghostStreaks(snapshot) {
            let run: SIMD3<Double> = streak.to - streak.from
            let across: SIMD3<Double> = SIMD3(-run.y, run.x, 0)
            guard length(across) > 0 else { continue }
            let h: SIMD3<Double> = unit(across) * (width / 2)
            for dash in ghostDashSegments(from: streak.from, to: streak.to, count: streak.outlet ? 1 : ghostDashes) {
                try parts.quad([dash.from - h, dash.to - h, dash.to + h, dash.from + h], code: value,
                               local: [0, 1, 1, 0], normals: [left, left, right, right])
            }
        }
    }

    /// Draws the inspection ring (feature 524): a `pipHollow` ring of half ``inspectRing``·s ``inspectLift`` above the
    /// inspected cell's shown top; nothing without an inspection or for a cell off the board.
    static func inspection(_ parts: inout Parts, _ snapshot: Snapshot) throws(MeshError) {
        guard let cell = snapshot.inspected, snapshot.level.contains(cell) else { return }
        let half: Double = inspectRing * snapshot.fitScale
        try parts.flatQuad(centre: topCentre(cell, snapshot) + SIMD3(0, 0, inspectLift), half: SIMD2(half, half),
                           code: code(.pipHollow))
    }

    // MARK: Building

    /// `a` mixed toward `b` by `t` (clamped to 0 … 1; non-finite as 0), alpha 1.
    static func mix(_ a: Vec4, _ b: Vec4, _ t: Double) -> Vec4 {
        let u: Double = t.isFinite ? min(max(t, 0), 1) : 0
        return Vec4(a.x + (b.x - a.x) * u, a.y + (b.y - a.y) * u, a.z + (b.z - a.z) * u, 1)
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

        /// Adds a vertical wall quad on the edge `a` … `b` (z ignored) from `top` down to `bottom`, facing `normal`;
        /// a_uv.y the strata coordinate of each vertex.
        mutating func wall(a: SIMD3<Double>, b: SIMD3<Double>, top: Double, bottom: Double, normal: SIMD3<Double>,
                           code: Double) {
            typealias G = ErosionPainterSceneGeometry
            let ia0: Int = vertex(SIMD3(a.x, a.y, bottom), normal: normal, code: code,
                                  local: G.strataCoordinate(bottom))
            let ib0: Int = vertex(SIMD3(b.x, b.y, bottom), normal: normal, code: code,
                                  local: G.strataCoordinate(bottom))
            let ib1: Int = vertex(SIMD3(b.x, b.y, top), normal: normal, code: code, local: G.strataCoordinate(top))
            let ia1: Int = vertex(SIMD3(a.x, a.y, top), normal: normal, code: code, local: G.strataCoordinate(top))
            quad(ia0, ib0, ib1, ia1)
        }

        /// Emits the group into `parts` (see the type's documentation), each triangle wound counter-clockwise seen
        /// from the side its mean normal points to.
        func emit(into parts: inout Parts) throws(MeshError) {
            typealias G = ErosionPainterSceneGeometry
            // Feature 524: the drawn eye and view axis of the snapshot's orbit (the authored ones by default).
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
        /// The eye the solids are emitted for, far triangles first (feature 524: ``drawnEye(_:)`` of the snapshot's
        /// orbit; the authored eye by default).
        var eye: SIMD3<Double> = ErosionPainterSceneGeometry.eye
        /// The view axis the solids are sorted along (feature 524: ``drawnForward(_:)`` of the snapshot's orbit; the
        /// authored one by default).
        var forward: SIMD3<Double> = ErosionPainterSceneGeometry.viewBasis().forward
        /// The side flats face: up.
        static let up: SIMD3<Double> = SIMD3(0, 0, 1)
        /// The zero vector.
        static let zero: SIMD3<Double> = SIMD3(0, 0, 0)
        /// The quad-local corners of a flat, in order.
        static let local: [SIMD3<Double>] = [SIMD3(-1, -1, 0), SIMD3(1, -1, 0), SIMD3(1, 1, 0), SIMD3(-1, 1, 0)]

        /// Adds (or welds) a vertex at `p` with a_normal `slot` and uv (`code`, `local`); its fallback colour is
        /// `colour` (default the decoded material's palette colour, the broken colour when broken).
        mutating func vertex(_ p: SIMD3<Double>, slot: SIMD3<Double>, code: Double, local: Double,
                             colour: Vec4? = nil) throws(MeshError) -> UInt32 {
            typealias G = ErosionPainterSceneGeometry
            let id: UInt32 = try builder.vertex(G.vec(p), normal: G.vec(slot), uv: Vec2(code, local))
            if Int(id) == colours.count {
                let decoded = ErosionPainterMaterial.decode(code)
                let tint: Vec4 = colour
                    ?? (decoded.broken ? ErosionPainterPalette.broken : decoded.material.colour(value: decoded.value))
                colours.append(Vec4(min(max(tint.x, 0), 1), min(max(tint.y, 0), 1), min(max(tint.z, 0), 1), 1))
            }
            return id
        }

        /// Adds the triangle wound counter-clockwise seen from the side `facing` points to; degenerate triangles are
        /// skipped.
        mutating func triangle(_ ids: (UInt32, UInt32, UInt32), _ pa: SIMD3<Double>, _ pb: SIMD3<Double>,
                               _ pc: SIMD3<Double>, facing: SIMD3<Double>) throws(MeshError) {
            if ids.0 == ids.1 || ids.1 == ids.2 || ids.0 == ids.2 { return }
            let n: SIMD3<Double> = ErosionPainterSceneGeometry.cross(pb - pa, pc - pa)
            let side: Double = ErosionPainterSceneGeometry.dot(n, facing)
            if side > 0 {
                try builder.triangle(ids.0, ids.1, ids.2)
            } else if side < 0 {
                try builder.triangle(ids.0, ids.2, ids.1)
            }
        }

        /// A quad (corners in order) facing `facing`, with uv (`code`, `local[k]`), a_normal per corner `normals`
        /// (default zero), in per-corner `colours` (default the code's).
        mutating func quad(_ p: [SIMD3<Double>], code: Double, local: [Double], colours tints: [Vec4]? = nil,
                           normals: [SIMD3<Double>]? = nil, facing: SIMD3<Double> = Parts.up) throws(MeshError) {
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
                     normals: Parts.local, facing: ErosionPainterSceneGeometry.cross(u, v))
        }

        /// A quad of half `half` in the plane z = centre.z around `centre`, facing up.
        mutating func flatQuad(centre: SIMD3<Double>, half: SIMD2<Double>, code: Double) throws(MeshError) {
            try shapeQuad(centre: centre, u: SIMD3(1, 0, 0), v: SIMD3(0, 1, 0), half: half, code: code)
        }

        /// A plate: a quad spanning exactly x `left` … `right` and y `low` … `high` at height `z`, a_normal
        /// (±1, ±1, 0) at its corners, facing up.
        mutating func plate(left: Double, right: Double, low: Double, high: Double, z: Double,
                            code: Double) throws(MeshError) {
            try quad([SIMD3(left, low, z), SIMD3(right, low, z), SIMD3(right, high, z), SIMD3(left, high, z)],
                     code: code, local: [0, 0, 0, 0], normals: Parts.local)
        }

        /// A glow band: a flat annulus of ``ErosionPainterSceneGeometry/glowSides`` sides at `centre` from `inner`
        /// (a_uv.y inner / outer) to `outer` (a_uv.y 1), facing up; a_uv.x `factor`, a_normal the kind's slot colour,
        /// the fallback colour the kind's colour.
        mutating func glowBand(centre c: SIMD3<Double>, inner: Double, outer: Double, factor: Double,
                               kind: ErosionPainterGlowKind) throws(MeshError) {
            let n: Int = ErosionPainterSceneGeometry.glowSides
            let colour: Vec4 = kind.colour
            let slot: SIMD3<Double> = kind.slot
            let radial: Double = outer > 0 ? min(max(inner / outer, 0), 1) : 0
            for k in 0..<n {
                let a0: Double = 2 * Double.pi * Double(k) / Double(n)
                let a1: Double = 2 * Double.pi * Double(k + 1) / Double(n)
                let e0: SIMD3<Double> = SIMD3(cos(a0), sin(a0), 0)
                let e1: SIMD3<Double> = SIMD3(cos(a1), sin(a1), 0)
                try quad([c + e0 * inner, c + e0 * outer, c + e1 * outer, c + e1 * inner],
                         code: factor, local: [radial, 1, 1, radial], colours: [colour, colour, colour, colour],
                         normals: [slot, slot, slot, slot])
            }
        }

        /// The coloured mesh built so far.
        func built() -> ErosionPainterColouredMesh {
            ErosionPainterColouredMesh(mesh: builder.build(), colours: colours)
        }
    }
}
