// StarlightSurveyorsSceneGeometry — feature 543 (R02-G25-03) T-R02G2503-003 (agent A) (FR-R02G2503-001, 002, 003,
// 006, 010; SC-R02G2503-001, 003; clarifications Q1–Q3, Q5; research R1, R3–R10, R14, R15). The observatory of
// Starlight Surveyors, built from a snapshot only. Scene axes: x right, y away from the camera, z up. The instrument
// centre is O = (0, 0, 1.0). One frame adapter (research R1): a kernel vector (x, y, z) (right, up, forward;
// left-handed) is drawn at the scene's (x, z, y); it is used only for the sky anchors (O + 1.4·ŵ, ŵ the star's
// direction through the adapter, normalised) and the ring orientations. One plate rule: the kernel's exact fractions
// (u, v) are drawn at (0.5·u, −0.004, 1.0 + 0.5·v) (they become floating point only here). One lens rule: a lens
// (Lx, Ly, r) is a ring of line width 0.008 centred at (0.5·Lx/256, −0.002, 1.0 + 0.5·Ly/256) with radius 0.5·r/256, so
// a star centre lies within a ring's centre line exactly when the kernel says so (up to float rounding); the ring's
// solid or dashed state is the kernel's verdict (`isHeld(lens:)`), never the drawing. Nothing here is consulted by the
// rules, nothing is re-judged (pairs, edges, verdicts, glare and the failure are the report's) and nothing depends on
// the presentation time; the crystal fraction f is carried by the shaders' `u_crystal`, so every mesh is the same at
// f = 0 and f = 1.
//
// Painter's order (research R4): the window surface has no depth buffer, so depth testing is off and no face is
// culled; three draw calls, in the order of ``StarlightSurveyorsElement/Kind``'s raw values:
//   instrument mesh — backdrop (a quad perpendicular to the view axis at ``StarlightSurveyorsSceneGeometry/
//     backdropDistance`` from the eye; the still vertical ink gradient is the shader's, per fragment); the gimbal
//     rings outer (gimbal z, radius 1.06), middle (y, 0.96), inner (x, 0.86), tubes of radius 0.025 around circles in
//     the kernel's x–y plane about O turned by Rz(z), Rz(z)·Ry(y), Rz(z)·Ry(y)·Rx(x) from the kernel's sine table
//     divided by 16 384 (``ringRotation(_:pose:)``), always behind the plate; the 72 gear teeth on the outer ring's
//     outer edge; the angle ticks every 30° on each ring's inner edge (the zero tick longer); the pivots (two per
//     ring: the inner and outer ring at their local ±x, the middle ring at its local ±y, where its axis meets it;
//     round, or square at value 0.6 for a gimbal the level holds fixed); the bezel (0.74 … 0.80 around O, y = 0.002);
//     the plate (x −0.5 … 0.5, z 0.5 … 1.5, y = 0) and its rim (0.02 outside); the lens rings in level order; the
//     constellation lines (0.004 wide; 0.008 after a won commit); the ray tubes (radius 0.006, from each drawn pair's
//     star anchor to its plate point inside the viewport, to its edge marker's rim point outside it, none for a pair
//     not beyond the near depth); the gap line and the failure marks (research R15); the gauge plate (y = 0, x −1 … 1,
//     z −1 … −0.5); the zoom dial; the checkpoint pips; the actions bars;
//   sprite mesh (camera-facing quads of 4 vertices built from the fixed camera's right and up vectors) — stardust; the
//     sky anchors of the designated stars (one lying behind the plate, scene y > 0, whose disc seen from the eye falls
//     on the bezel disc is omitted, so the plate still hides what lies behind it; its ray tube still starts there);
//     the ghost markers of the locked checkpoints' pairs while playing (inside the viewport only); plain stars;
//     bright stars (halo, then disc); glare crosses; designated stars; edge markers; tray markers; sparkle;
//   glow mesh — drawn last and additively; absent at `level-2`.
// Consequences, harmless and tested: plain and bright stars and ghost markers lie over the ray tubes; everything of the
// instrument mesh lies under every sprite.
//
// Failures (clarification Q3, research R15) are marked only on a failed play (stage `failed`, or `result` after a
// failed commit), never for the preview's predicted failure while playing; the broken mark (+0.5 in a_uv.x) changes
// the colour to #C34CFF and the shape carries it too: depth — the star's tray marker; edge — its edge marker;
// aperture — the designated star, a gap line from it to the nearest point of its lens ring, and that ring; glare — the
// bright star's glare cross and the lens; unfinished — the first unlocked checkpoint's pip outline.
//
// Vertex streams (research R7): a_uv.x = ``StarlightSurveyorsMaterial/encode(_:value:broken:)``, the material code
// + 0.25 · value (valued materials only: stardust and sparkle their phase k / n; ring, tooth, tick and pivot their
// brightness, 1 for a turnable gimbal and 0.6 for a fixed one (a pivot at 0.6 is square); ghost its checkpoint number
// as dots / 6 (1 … 6 dots); plain, bright and designated stars their twinkle phase, a fixed hash of the star; ray tube
// its brightness, 0.7 while playing or after a failed commit and 1 after a won commit) + 0.5 when broken; the shader
// reads code = floor(x + 0.001) and broken when the remainder is at least 0.375.
//   * Solids (ring, tooth, bezel, ray tube): a_normal the unit surface normal. Ring: a_uv.y the angle along the ring
//     0 … 1. Ray tube: a_uv.y the length coordinate 0 at the anchor … 1 at the plate (the pulse runs toward 1).
//     Bezel: a_uv.y the angle 0 … 1. Tooth: a_uv.y its angle 0 … 1.
//   * Lines (tick, lens ring, lens held, constellation, constellation won, gap line): a_normal (−1, 0, 0) on one long
//     edge and (1, 0, 0) on the other (the across coordinate); a_uv.y the length coordinate 0 … 1, for a lens ring the
//     angle 0 … 1 counter-clockwise from +x seen from the camera (16 dashes centred every 22.5°, so the four compass
//     points lie on dash centres).
//   * Flats (pivot, plate, plate rim, gauge plate, zoom lit and unlit, pips, actions bars, and every sprite): a quad
//     spanning exactly ±half around its centre in its plane; a_normal (u, v, 0) its quad-local coordinate −1 … 1;
//     a_uv.y 0 for instrument flats and the sprite's half size for sprites. An edge marker's local +u points outward
//     (right, top, left or bottom), so the shader's chevron points off the plate.
//   * Backdrop: a_normal its plane offsets (x, y, 0), a_uv.y the height 0 … 1.
//   * Glow mesh: flat bands facing the camera; a_normal the glowing element's colour, a_uv.x the shell factor 0 … 1
//     (1 − (k − 1) / shells for shell k), a_uv.y the radial share 0 … 1 (annuli around designated stars from their
//     radius 0.035 outward; bands along held lens rings, ray tubes and won constellation lines, 0 on the centre line).
// Sparkle and stardust come from a fixed integer hash, never a random source. Tiers change only the ring and tube
// segments, the sparkle, the stardust and the glow: every element centre is the same at every tier. Doubles are used
// for drawing only. Modelled on `CrystalQuarrySceneGeometry` (feature 533, R02-G24-03).
//
// Feature 544 (R02-G25-04) T-R02G2504-002 (FR-R02G2504-002, 005, 006, 008, 013; SC-R02G2504-003, 004; research R16,
// R17) adds, presentation only and with feature 543's materials (no GLSL change):
//   * the player's view orbit (``StarlightSurveyorsViewOrbit``, carried by the snapshot) and `camera(aspect:orbit:)`:
//     the authored frame turned by −pitch about +x and the yaw about +z through the look-at point (0, 0, 0.7), the
//     authored field of view for the aspect and the eye on the turned view axis at the larger of the authored distance
//     (≈ 5.60) and the distance at which every corner of the authored box lies inside the view with ``fitMargin`` per
//     side, so everything in the box keeps a margin of at least 5 % at every orbit within bounds and every aspect
//     0.4 … 2.5; at the authored orbit it is `camera(aspect:)`, bit for bit;
//   * the drawn eye (``drawnEye(_:)``): the solids emit their far triangles first as seen from it, lines and glow
//     bands face it, and ``isHiddenByPlate(_:half:eye:)`` judges the sky anchors and the stardust from it; the
//     backdrop stands perpendicular to the orbit's view axis ``backdropDistance`` − the authored eye distance beyond
//     the look-at point, enlarged so it fills the view of every orbit camera for the aspects 0.25 … 4
//     (``backdropFrame(_:)``); the sprites face the camera they are built with. At the authored orbit all of it is
//     R02-G25-03's;
//   * right after the three rings (so the bezel and the plate still cover them): the grabbed ring outlined by two
//     tick circles at its radius ± (tube + ``outlineGap``), the inspected gimbal likewise, and, for a preview with an
//     accepted step, the dashed ghost ring — a camera-facing line in the lens-ring material (16 dashes by its angle)
//     along the grabbed ring's centre circle at the previewed pose;
//   * after the actions bars: the previewed designated stars (``previewStarPoints(_:)``) as hollow tick circles of
//     radius ``previewRing``, the previewed zoom segment outlined by a hollow-pip ring, and the inspected star, lens or
//     checkpoint outlined by a hollow-pip ring. A preview with no accepted step draws nothing ghostly (its refusal is
//     named in words by the presenter).
// Without a preview, a grabbed ring and an inspection, at the authored orbit, every mesh is R02-G25-03's; the element
// list of ``paintOrder(_:)`` never changes with the presentation state.
//
// Feature 546 (R02-G25-06) T-R02G2506-004 (FR-R02G2506-004; clarification Q3; research R5, R6): every glow item
// carries its `StarlightSurveyorsShellKey` — `designatedStar(checkpoint:star:)` and `rayTube(checkpoint:star:)` from
// the drawn pair's checkpoint and star, `heldLens(_:)` from the lens index and `constellationLine(checkpoint:line:)`
// from the line's index in `constellationLines(checkpoint:)` — listed in drawing order by ``glowKeys(_:)``; `glow` and
// `glowPart` take optional shell levels, the presenter's eased `StarlightSurveyorsLights.shells`: each shell's a_uv.x
// is its ring factor 1 − (k − 1) / shells times its level, a shell fading out keeps being drawn where the snapshot can
// still place its element (a lens of the level, a constellation line or ray tube the layout draws) until its level
// reaches 0, and nil levels give today's mesh bit for bit. Positions, sides, widths and colours are unchanged.
import Foundation
import VisualCoreMath
import VisualCoreScenes

/// The material codes of the instrument and sprite meshes (a_uv.x, data-model.md's 32 codes), shared with
/// `StarlightSurveyorsShaders` (`StarlightSurveyorsShaderMaterial`), whose GLSL decodes exactly these values.
enum StarlightSurveyorsMaterial: Int, Sendable, CaseIterable {
    /// 0: the backdrop (the still gradient ink low … ink high).
    case backdrop = 0
    /// 1: a stardust mote (valued: its phase k / n).
    case stardust = 1
    /// 2: a designated star's sky anchor (pearl pinpoint).
    case anchor = 2
    /// 3: a gimbal ring (valued: its brightness, 1 turnable, 0.6 fixed).
    case ring = 3
    /// 4: a gear tooth of the outer ring (valued: its brightness).
    case tooth = 4
    /// 5: an angle tick (valued: its brightness).
    case tick = 5
    /// 6: a pivot (valued: 1 round, 0.6 square for a fixed gimbal).
    case pivot = 6
    /// 7: the gold bezel.
    case bezel = 7
    /// 8: the viewport plate.
    case plate = 8
    /// 9: the plate's rim.
    case plateRim = 9
    /// 10: a lens ring whose star is outside (dashed; broken: a failure's lens).
    case lensRing = 10
    /// 11: a lens ring whose star is inside (solid, lens held; broken: a failure's lens).
    case lensHeld = 11
    /// 12: a constellation line while playing (35 % of constellation).
    case constellation = 12
    /// 13: a constellation line after a won commit (solid, faceted, blazing with f).
    case constellationWon = 13
    /// 14: a ghost marker of a locked checkpoint (valued: its checkpoint number as dots / 6).
    case ghost = 14
    /// 15: a plain star (valued: its twinkle phase).
    case plainStar = 15
    /// 16: a bright star's disc (valued: its twinkle phase).
    case brightStar = 16
    /// 17: a bright star's dashed halo.
    case brightHalo = 17
    /// 18: a glare cross in bright halo (broken: the glare failure's star).
    case glareCross = 18
    /// 19: a ray tube (valued: its brightness, 0.7 or 1).
    case rayTube = 19
    /// 20: a designated star (valued: its twinkle phase; broken: the aperture failure's star).
    case designatedStar = 20
    /// 21: an edge marker (broken: the edge failure's star).
    case edgeMarker = 21
    /// 22: a tray marker (broken: the depth failure's star).
    case trayMarker = 22
    /// 23: a gap line from a failing star to its lens ring (drawn broken only).
    case gapLine = 23
    /// 24: the gauge plate.
    case gaugePlate = 24
    /// 25: a lit zoom dial segment.
    case zoomLit = 25
    /// 26: an unlit zoom dial segment.
    case zoomUnlit = 26
    /// 27: a filled pip (a locked checkpoint).
    case pipFilled = 27
    /// 28: a hollow pip (broken: the first unlocked checkpoint of an `unfinished` failure).
    case pipHollow = 28
    /// 29: a lit actions bar.
    case actionsLit = 29
    /// 30: an unlit actions bar.
    case actionsUnlit = 30
    /// 31: a sparkle point (valued: its phase k / n).
    case sparkle = 31

    /// The scale of a value in a_uv.x: code + 0.25 · value.
    static let valueScale: Double = 0.25
    /// The offset a broken mark adds to a_uv.x.
    static let brokenOffset: Double = 0.5

    /// Whether the material carries a value (see the file header).
    var isValued: Bool {
        switch self {
        case .stardust, .ring, .tooth, .tick, .pivot, .ghost, .plainStar, .brightStar, .rayTube, .designatedStar,
             .sparkle:
            return true
        default:
            return false
        }
    }

    /// Whether the material is drawn as a solid (a unit normal in a_normal).
    var isSolid: Bool {
        switch self {
        case .ring, .tooth, .bezel, .rayTube: return true
        default: return false
        }
    }

    /// Whether the material is a line (a_normal (±1, 0, 0) across, a_uv.y the length coordinate).
    var isLine: Bool {
        switch self {
        case .tick, .lensRing, .lensHeld, .constellation, .constellationWon, .gapLine: return true
        default: return false
        }
    }

    /// Whether the material is a sprite of the sprite mesh (a camera-facing quad, a_uv.y its half size).
    var isSprite: Bool {
        switch self {
        case .stardust, .anchor, .ghost, .plainStar, .brightStar, .brightHalo, .glareCross, .designatedStar,
             .edgeMarker, .trayMarker, .sparkle:
            return true
        default:
            return false
        }
    }

    /// The a_uv.x of `material` with `value` (clamped to 0 … 1; non-finite as 0; ignored for a material without a
    /// value) and the broken mark: code + 0.25 · value + 0.5 when broken.
    static func encode(_ material: StarlightSurveyorsMaterial, value: Double = 0, broken: Bool = false) -> Double {
        var v: Double = value.isFinite ? min(max(value, 0), 1) : 0
        if !material.isValued { v = 0 }
        return Double(material.rawValue) + valueScale * v + (broken ? brokenOffset : 0)
    }

    /// The material, value and broken mark of an a_uv.x as the shader reads it (code = floor(x + 0.001), broken when
    /// the remainder is at least 0.375; the inverse of ``encode(_:value:broken:)``; an unknown code reads as the
    /// backdrop).
    static func decode(_ x: Double) -> (material: StarlightSurveyorsMaterial, value: Double, broken: Bool) {
        let safe: Double = x.isFinite ? max(x, 0) : 0
        let whole: Double = (safe + 0.001).rounded(.down)
        let fraction: Double = max(safe - whole, 0)
        let broken: Bool = fraction >= 0.375
        let value: Double = min(max((fraction - (broken ? brokenOffset : 0)) / valueScale, 0), 1)
        let material: StarlightSurveyorsMaterial = StarlightSurveyorsMaterial(rawValue: Int(whole)) ?? .backdrop
        return (material, material.isValued ? value : 0, broken)
    }

    /// The flat fallback colour of the material with `value` (the unlit renderer), from ``StarlightSurveyorsPalette``:
    /// ring, tooth, pivot and tick scaled by their brightness, a constellation line 35 % of constellation over the
    /// plate, a ray tube pearl ray at its brightness over the plate; the backdrop gives ink low.
    func colour(value: Double = 0) -> Vec4 {
        typealias P = StarlightSurveyorsPalette
        typealias G = StarlightSurveyorsSceneGeometry
        switch self {
        case .backdrop: return P.inkLow
        case .stardust: return P.stardust
        case .anchor: return P.pearl
        case .ring, .tooth, .pivot: return G.scaled(P.gold, value)
        case .tick: return G.scaled(P.tick, value)
        case .bezel: return P.gold
        case .plate: return P.plate
        case .plateRim: return P.plateRim
        case .lensRing: return P.lensRing
        case .lensHeld: return P.lensHeld
        case .constellation: return G.mix(P.plate, P.constellation, G.constellationShare)
        case .constellationWon: return P.constellation
        case .ghost: return P.ghost
        case .plainStar: return P.plainStar
        case .brightStar: return P.brightStar
        case .brightHalo, .glareCross: return P.brightHalo
        case .rayTube: return G.mix(P.plate, P.pearlRay, value)
        case .designatedStar, .edgeMarker, .trayMarker: return P.pearl
        case .gapLine: return P.broken
        case .gaugePlate: return P.gaugePlate
        case .zoomLit: return P.zoomLit
        case .zoomUnlit: return P.zoomUnlit
        case .pipFilled, .pipHollow: return P.pip
        case .actionsLit: return P.actionsLit
        case .actionsUnlit: return P.actionsUnlit
        case .sparkle: return P.glow
        }
    }
}

/// The kind of a glow shell, which selects its colour (a_normal of the glow mesh).
enum StarlightSurveyorsGlowKind: Int, Sendable, CaseIterable {
    /// Around a designated star (pearl #E9E4F7).
    case designatedStar = 0
    /// Along a held lens ring (lens held #D8F4FF).
    case lensHeld = 1
    /// Along a ray tube (pearl ray #F4EEFC).
    case rayTube = 2
    /// Along a won constellation line (glow #FFF4DC).
    case constellation = 3

    /// The shell's colour (also its fallback colour).
    var colour: Vec4 {
        switch self {
        case .designatedStar: return StarlightSurveyorsPalette.pearl
        case .lensHeld: return StarlightSurveyorsPalette.lensHeld
        case .rayTube: return StarlightSurveyorsPalette.pearlRay
        case .constellation: return StarlightSurveyorsPalette.glow
        }
    }

    /// The colour the shell carries in a_normal.
    var slot: SIMD3<Double> { SIMD3(colour.x, colour.y, colour.z) }
}

/// The fixed authored camera of one frame: eye, target, lens and the matrices built from them (research R10). The
/// kernel's `StarlightSurveyorsCamera` (camera coordinates of a star) is a different thing.
public struct StarlightSurveyorsViewCamera: Sendable, Equatable {
    /// The eye position in scene units, (0, −5.6, 0.9).
    public let eye: SIMD3<Double>
    /// The point looked at, (0, 0, 0.7).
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

/// One drawn element of the scene with its place in the painter's order (research R4).
public struct StarlightSurveyorsElement: Sendable, Equatable {
    /// The kind of an element (data-model.md's 28 kinds), numbered in the painter's order: instrument kinds first,
    /// then sprite kinds, then the glow.
    public enum Kind: Int, Sendable, CaseIterable {
        /// The backdrop.
        case backdrop = 0
        /// The outer gimbal ring (gimbal z).
        case ringOuter = 1
        /// The middle gimbal ring (gimbal y).
        case ringMiddle = 2
        /// The inner gimbal ring (gimbal x).
        case ringInner = 3
        /// The outer ring's 72 gear teeth (one group).
        case tooth = 4
        /// A ring's angle ticks (`item` the ring: 0 outer, 1 middle, 2 inner).
        case tick = 5
        /// A pivot (`item` the ring).
        case pivot = 6
        /// The bezel.
        case bezel = 7
        /// The plate and its rim.
        case plate = 8
        /// A lens ring (`item` the lens).
        case lens = 9
        /// A constellation line (`item` its checkpoint).
        case constellation = 10
        /// A ray tube (`item` the star).
        case rayTube = 11
        /// The gap line of an aperture failure (`item` the star).
        case gapLine = 12
        /// The gauge plate.
        case gaugePlate = 13
        /// A zoom dial segment (`item` its position in the level's zoom list).
        case zoomDial = 14
        /// A checkpoint pip (`item` the checkpoint).
        case pip = 15
        /// An actions bar (`item` the bar).
        case actionsBar = 16
        /// A stardust mote (`item` k).
        case stardust = 17
        /// A designated star's sky anchor (`item` the star).
        case anchor = 18
        /// A ghost marker (`item` the star).
        case ghost = 19
        /// A plain star (`item` the star).
        case plainStar = 20
        /// A bright star with its halo (`item` the star).
        case brightStar = 21
        /// A glare cross (`item` the bright star).
        case glareCross = 22
        /// A designated star at a drawn pair's plate point (`item` the star).
        case designatedStar = 23
        /// An edge marker (`item` the star).
        case edgeMarker = 24
        /// A tray marker (`item` the star).
        case trayMarker = 25
        /// A sparkle point (`item` k).
        case sparkle = 26
        /// A glow item of the glow mesh (`item` its glow kind's raw value).
        case glow = 27

        /// Whether the kind is drawn by the instrument mesh (draw call 1).
        public var isInstrument: Bool { rawValue <= Kind.actionsBar.rawValue }

        /// Whether the kind is drawn by the sprite mesh (draw call 2).
        public var isSprite: Bool { rawValue >= Kind.stardust.rawValue && rawValue <= Kind.sparkle.rawValue }
    }

    /// The kind.
    public let kind: Kind
    /// The index within its kind, in drawing order.
    public let index: Int
    /// The item the element draws (see ``Kind``; 0 for the single elements).
    public let item: Int
    /// The element's centre in scene units.
    public let centre: SIMD3<Double>

    /// An element of the given values.
    public init(kind: Kind, index: Int, item: Int, centre: SIMD3<Double>) {
        self.kind = kind
        self.index = index
        self.item = item
        self.centre = centre
    }
}

/// A point of the CPU reference (clarification Q5), projected through the same authored camera as the frame.
public struct StarlightSurveyorsReferencePoint: Sendable, Equatable {
    /// What the point marks.
    public enum Kind: Int, Sendable, CaseIterable {
        /// A designated star's plate point from a drawn pair's kernel (u, v) inside the viewport.
        case designatedStar = 0
        /// A bright star's plate point from the kernel's sky law.
        case brightStar = 1
        /// A plain star's plate point from the kernel's sky law.
        case plainStar = 2
        /// One of a lens ring's four compass points (on dash centres).
        case lensPoint = 3
        /// One of the bezel's four compass points (radius 0.77).
        case bezelPoint = 4
        /// One of the plate's four corners inset 0.04.
        case plateCorner = 5
        /// A checkpoint pip's centre.
        case pip = 6
        /// The first actions bar's centre.
        case actionsBar = 7
        /// The gauge plate's left margin, (−0.97, 0, −0.75).
        case gaugeMargin = 8
    }

    /// What the point marks.
    public let kind: Kind
    /// The index within its kind: the star for stars, the lens for lens points, the compass point 0 … 3 (east,
    /// north, west, south) for the bezel, the corner 0 … 3 for the plate, the checkpoint for a pip; 0 otherwise.
    public let index: Int
    /// The point in scene units.
    public let centre: SIMD3<Double>

    /// A reference point of the given values.
    public init(kind: Kind, index: Int, centre: SIMD3<Double>) {
        self.kind = kind
        self.index = index
        self.centre = centre
    }
}

/// A mesh with one RGBA colour per vertex, for the shared unlit `MeshRenderer` (the fallback path).
public struct StarlightSurveyorsColouredMesh: Sendable, Equatable {
    /// The mesh.
    public let mesh: Mesh
    /// One colour per vertex of `mesh` (components 0 … 1, alpha 1).
    public let colours: [Vec4]
}

/// Builds the Starlight Surveyors observatory from a `StarlightSurveyorsSceneSnapshot`: places, meshes, camera and
/// projection (see the file header).
public enum StarlightSurveyorsSceneGeometry {
    typealias Snapshot = StarlightSurveyorsSceneSnapshot
    typealias Material = StarlightSurveyorsMaterial
    typealias Pair = StarlightSurveyorsPairReport
    typealias Kind = StarlightSurveyorsElement.Kind

    // MARK: Constants (scene units)

    /// The instrument centre O = (0, 0, 1.0).
    public static let centre: SIMD3<Double> = SIMD3(0, 0, 1.0)
    /// The gimbal ring radii: 1.06 (outer, gimbal z), 0.96 (middle, y), 0.86 (inner, x).
    public static let ringRadii: [Double] = [1.06, 0.96, 0.86]
    /// The radius of a ring's tube, 0.025.
    public static let ringTube: Double = 0.025
    /// The radius of a ray tube, 0.006.
    public static let rayTube: Double = 0.006
    /// The distance of a sky anchor from O, 1.4.
    public static let anchorRadius: Double = 1.4
    /// The bezel's inner radius, 0.74.
    public static let bezelInner: Double = 0.74
    /// The bezel's outer radius, 0.80.
    public static let bezelOuter: Double = 0.80
    /// A lens ring's line width, 0.008.
    public static let lensLineWidth: Double = 0.008
    /// The eye, (0, −5.6, 0.9).
    public static let eye: SIMD3<Double> = SIMD3(0, -5.6, 0.9)
    /// The point looked at, (0, 0, 0.7).
    public static let lookAt: SIMD3<Double> = SIMD3(0, 0, 0.7)
    /// The low corner of the fitted box (clarification Q1), (−1.45, −1.45, −1.05).
    public static let boxLow: SIMD3<Double> = SIMD3(-1.45, -1.45, -1.05)
    /// The high corner of the fitted box, (1.45, 1.45, 2.45).
    public static let boxHigh: SIMD3<Double> = SIMD3(1.45, 1.45, 2.45)
    /// The aspects the camera is fitted for, 0.4 … 2.5.
    public static let aspectRange: ClosedRange<Double> = 0.4...2.5
    /// The share of the view kept free on each side by the fit (0.06, so every point of the box keeps at least 5 %).
    public static let fitMargin: Double = 0.06
    /// The aspects the backdrop fills, 0.25 … 4.
    public static let backdropAspects: ClosedRange<Double> = 0.25...4
    /// The distance of the backdrop from the eye along the view axis, 14 (beyond the box).
    public static let backdropDistance: Double = 14
    /// The bezel's compass radius, 0.77 (the reference points and the middle of its profile).
    public static let bezelMiddle: Double = 0.77
    /// The half size of a stardust mote, 0.008.
    public static let dustHalf: Double = 0.008
    /// The half size of a sparkle point, 0.01.
    public static let sparkleHalf: Double = 0.01

    /// The plate's half size, 0.5 (the viewport |u|, |v| ≤ 1).
    static let plateHalf: Double = 0.5
    /// The plate rim's width outside the plate, 0.02.
    static let rimWidth: Double = 0.02
    /// The plane of the plate, the bezel's neighbours and the gauge plate, y = 0.
    static let plateY: Double = 0
    /// The plane of the bezel, y = 0.002.
    static let bezelY: Double = 0.002
    /// The plane of the lens rings, y = −0.002.
    static let lensY: Double = -0.002
    /// The plane of the constellation and gap lines, y = −0.003.
    static let lineY: Double = -0.003
    /// The plane of the drawn stars, y = −0.004 (the plate rule).
    static let starY: Double = -0.004
    /// The plane of sparkle, y = −0.005.
    static let sparkleY: Double = -0.005
    /// The plane of the glow around plate elements, y = −0.006.
    static let glowY: Double = -0.006
    /// The plane of the gauges' elements, y = −0.002.
    static let gaugeFrontY: Double = -0.002
    /// The plane of the tray markers, y = −0.004.
    static let trayY: Double = -0.004
    /// The gear teeth of the outer ring, 72.
    static let toothCount: Int = 72
    /// A tooth's depth beyond the ring's outer edge, 0.02.
    static let toothDepth: Double = 0.02
    /// The angle ticks per ring, 12 (one every 30°).
    static let tickCount: Int = 12
    /// A tick's length, 0.02.
    static let tickLength: Double = 0.02
    /// The zero tick's length, 0.035.
    static let zeroTickLength: Double = 0.035
    /// A tick's width, 0.006.
    static let tickWidth: Double = 0.006
    /// A pivot's half size, 0.035.
    static let pivotHalf: Double = 0.035
    /// The brightness of a gimbal the level holds fixed, 0.6.
    static let fixedValue: Double = 0.6
    /// The segments of a lens ring (every tier), 64.
    static let lensSegments: Int = 64
    /// The segments of the bezel (every tier), 96.
    static let bezelSegments: Int = 96
    /// The tilt of the bezel's edge normals, 0.4.
    static let bezelTilt: Double = 0.4
    /// A constellation line's width while playing, 0.004.
    static let constellationWidth: Double = 0.004
    /// A won constellation line's width, 0.008.
    static let wonWidth: Double = 0.008
    /// The share of constellation a line shows while playing, 0.35.
    static let constellationShare: Double = 0.35
    /// A gap line's width, 0.004.
    static let gapWidth: Double = 0.004
    /// A ray tube's brightness while playing or after a failed commit, 0.7.
    static let rayDim: Double = 0.7
    /// The gauge plate's left edge.
    static let gaugeLeft: Double = -1.0
    /// The gauge plate's right edge.
    static let gaugeRight: Double = 1.0
    /// The gauge plate's bottom.
    static let gaugeLow: Double = -1.0
    /// The gauge plate's top.
    static let gaugeHigh: Double = -0.5
    /// The zoom dial's centre (x, z).
    static let dialCentre: SIMD2<Double> = SIMD2(-0.75, -0.9)
    /// A zoom segment's inner radius.
    static let dialInner: Double = 0.15
    /// A zoom segment's outer radius, 0.18.
    static let dialOuter: Double = 0.18
    /// The current zoom segment's inner radius (wider).
    static let currentInner: Double = 0.14
    /// The current zoom segment's outer radius (wider).
    static let currentOuter: Double = 0.19
    /// The quads of one zoom segment along its arc.
    static let dialSubdivisions: Int = 8
    /// The share of a zoom segment's angle left as gap on each side.
    static let dialGap: Double = 0.08
    /// The row of the checkpoint pips, z = −0.62.
    static let pipZ: Double = -0.62
    /// The row of the behind tray, z = −0.75.
    static let trayZ: Double = -0.75
    /// The row of the actions bars, z = −0.9.
    static let actionsZ: Double = -0.9
    /// The left end of the pip, tray and actions rows, x = −0.45.
    static let rowStart: Double = -0.45
    /// The span of the pip and actions rows, 1.4.
    static let rowSpan: Double = 1.4
    /// The largest pip diameter, 0.06.
    static let pipDiameter: Double = 0.06
    /// The step between tray markers, 0.08.
    static let trayStep: Double = 0.08
    /// A tray marker's half size.
    static let trayHalf: Double = 0.025
    /// An actions bar's height, 0.04.
    static let actionsHeight: Double = 0.04
    /// The share of an actions slot a bar fills (a fifth is gap).
    static let barFill: Double = 0.8
    /// The gauge plate's left margin reference point.
    static let marginPoint: SIMD3<Double> = SIMD3(-0.97, 0, -0.75)
    /// The inset of the plate corner reference points, 0.04.
    static let cornerInset: Double = 0.04
    /// A sky anchor's half size, 0.012.
    static let anchorHalf: Double = 0.012
    /// A designated star's half size, 0.035.
    static let designatedHalf: Double = 0.035
    /// A bright star's disc half size, 0.03.
    static let brightHalf: Double = 0.03
    /// A bright star's halo half size, 0.058 (the dashed ring 0.05 … 0.058).
    static let haloHalf: Double = 0.058
    /// A plain star's half size, 0.016.
    static let plainHalf: Double = 0.016
    /// A ghost marker's half size, 0.02.
    static let ghostHalf: Double = 0.02
    /// An edge marker's half size, 0.03.
    static let edgeHalf: Double = 0.03
    /// The most ghost dots, 6 (a ghost's value is its dots / 6).
    static let ghostDots: Double = 6
    /// The spread of sparkle around its anchors, 0.06.
    static let sparkleSpread: Double = 0.06
    /// The nearest stardust lies this far from O in the x–z plane.
    static let dustNear: Double = 0.95
    /// The farthest stardust lies this far from O in the x–z plane.
    static let dustFar: Double = 1.3
    /// Stardust lies within this depth of the plate's plane.
    static let dustDepth: Double = 0.3
    /// The sides of a glow annulus around a designated star.
    static let glowSides: Int = 12
    /// The sides of a glow band along a held lens ring.
    static let lensGlowSides: Int = 16
    /// The growth of a designated star's glow per shell.
    static let starGlowGrowth: Double = 0.02
    /// The base half width of a held lens's glow band.
    static let lensGlowBase: Double = 0.004
    /// The growth of a held lens's glow per shell.
    static let lensGlowGrowth: Double = 0.012
    /// The growth of a ray tube's glow per shell.
    static let tubeGlowGrowth: Double = 0.01
    /// The growth of a won constellation line's glow per shell.
    static let lineGlowGrowth: Double = 0.01
    /// The radius of a previewed designated star's hollow circle (feature 544, research R17).
    public static let previewRing: Double = 0.045
    /// How far a grabbed or inspected outline stands off the outlined part (feature 544, research R17).
    public static let outlineGap: Double = 0.01
    /// The aspects whose orbit cameras the orbit backdrop is sized for (feature 544; spans ``backdropAspects``).
    static let orbitBackdropAspects: [Double] = [0.25, 0.4, 0.6, 0.8, 1, 1.25, 1.6, 2, 2.5, 3.2, 4]
    /// The safety factor on the orbit backdrop's size (feature 544).
    static let orbitBackdropSlack: Double = 1.1
    /// The sides of a previewed star's hollow circle (feature 544).
    static let previewSides: Int = 24

    // MARK: The frame adapter, the plate rule and the lens rule

    /// The transform adapter: a kernel vector (x, y, z) (right, up, forward) in scene axes (x, z, y). Used only for
    /// the sky anchors and the ring orientations.
    public static func scene(_ kernel: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3(kernel.x, kernel.z, kernel.y)
    }

    /// The value of an exact fraction for drawing (0 for a zero denominator, which the kernel never makes).
    static func value(_ fraction: StarlightSurveyorsFraction) -> Double {
        fraction.denominator == 0 ? 0 : Double(fraction.numerator) / Double(fraction.denominator)
    }

    /// The plate rule: the kernel's (u, v) drawn at (0.5·u, −0.004, 1.0 + 0.5·v).
    public static func platePoint(u: StarlightSurveyorsFraction, v: StarlightSurveyorsFraction) -> SIMD3<Double> {
        plate(value(u), value(v))
    }

    /// The plate point of viewport coordinates (u, v) as doubles.
    static func plate(_ u: Double, _ v: Double) -> SIMD3<Double> {
        SIMD3(plateHalf * u, starY, centre.z + plateHalf * v)
    }

    /// The lens rule's centre: (0.5·Lx/256, −0.002, 1.0 + 0.5·Ly/256).
    public static func lensCentre(_ lens: StarlightSurveyorsLens) -> SIMD3<Double> {
        SIMD3(plateHalf * Double(lens.x) / 256, lensY, centre.z + plateHalf * Double(lens.y) / 256)
    }

    /// The lens rule's radius: 0.5·r/256 (0.0078 … 0.25).
    public static func lensRadius(_ lens: StarlightSurveyorsLens) -> Double {
        plateHalf * Double(lens.radius) / 256
    }

    /// A star's sky anchor: O + 1.4·ŵ, ŵ the star's direction through the adapter, normalised.
    public static func anchor(_ star: StarlightSurveyorsStar) -> SIMD3<Double> {
        let w: SIMD3<Double> = scene(SIMD3(Double(star.x), Double(star.y), Double(star.z)))
        return centre + unit(w) * anchorRadius
    }

    /// The orientation of ring `ring` (0 outer, 1 middle, 2 inner; clamped) at `pose` in the kernel's frame, row i
    /// column j: Rz(z), Rz(z)·Ry(y) and Rz(z)·Ry(y)·Rx(x) from `StarlightSurveyorsSky.sine(_:)` and `cosine(_:)`
    /// divided by `StarlightSurveyorsSky.scale`, for drawing only.
    public static func ringRotation(_ ring: Int, pose: StarlightSurveyorsPose) -> [[Double]] {
        let s: Double = Double(StarlightSurveyorsSky.scale)
        let cx: Double = Double(StarlightSurveyorsSky.cosine(pose.x)) / s
        let sx: Double = Double(StarlightSurveyorsSky.sine(pose.x)) / s
        let cy: Double = Double(StarlightSurveyorsSky.cosine(pose.y)) / s
        let sy: Double = Double(StarlightSurveyorsSky.sine(pose.y)) / s
        let cz: Double = Double(StarlightSurveyorsSky.cosine(pose.z)) / s
        let sz: Double = Double(StarlightSurveyorsSky.sine(pose.z)) / s
        let rx: [[Double]] = [[1, 0, 0], [0, cx, -sx], [0, sx, cx]]
        let ry: [[Double]] = [[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]
        let rz: [[Double]] = [[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]
        let clamped: Int = min(max(ring, 0), 2)
        if clamped == 0 { return rz }
        let zy: [[Double]] = product(rz, ry)
        if clamped == 1 { return zy }
        return product(zy, rx)
    }

    /// The 3 × 3 product a·b.
    static func product(_ a: [[Double]], _ b: [[Double]]) -> [[Double]] {
        var result: [[Double]] = []
        for i in 0..<3 {
            var line: [Double] = []
            for j in 0..<3 {
                var sum: Double = 0
                for k in 0..<3 { sum += a[i][k] * b[k][j] }
                line.append(sum)
            }
            result.append(line)
        }
        return result
    }

    /// `m` applied to the kernel vector `v`.
    static func apply(_ m: [[Double]], _ v: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3(m[0][0] * v.x + m[0][1] * v.y + m[0][2] * v.z,
              m[1][0] * v.x + m[1][1] * v.y + m[1][2] * v.z,
              m[2][0] * v.x + m[2][1] * v.y + m[2][2] * v.z)
    }

    /// The kernel axis gimbal ring `ring` turns about: 0 outer → z, 1 middle → y, 2 inner → x.
    static func ringAxis(_ ring: Int) -> StarlightSurveyorsAxis {
        switch ring {
        case 0: return .z
        case 1: return .y
        default: return .x
        }
    }

    /// The point of ring `ring` at local kernel position `local` (in the ring's own x–y plane about O), in the scene.
    static func ringPoint(_ m: [[Double]], _ local: SIMD3<Double>) -> SIMD3<Double> {
        centre + scene(apply(m, local))
    }

    // MARK: Gauges

    /// The centre of actions bar `index`: (−0.45 + (index + 0.5) · 1.4 / budget, −0.002, −0.9).
    public static func actionsBar(_ index: Int, _ snapshot: StarlightSurveyorsSceneSnapshot) -> SIMD3<Double> {
        SIMD3(rowStart + (Double(index) + 0.5) * actionsSlot(snapshot), gaugeFrontY, actionsZ)
    }

    /// The width of one actions slot, 1.4 / budget.
    static func actionsSlot(_ snapshot: Snapshot) -> Double {
        rowSpan / Double(max(snapshot.budget, 1))
    }

    /// The actions bars drawn lit: the actions left, clamped to 0 … budget.
    static func litActions(_ snapshot: Snapshot) -> Int {
        min(max(snapshot.actionsLeft, 0), max(snapshot.budget, 0))
    }

    /// The centre of checkpoint `index`'s pip: (−0.45 + (index + 0.5) · 1.4 / count, −0.002, −0.62).
    public static func pip(_ index: Int, _ snapshot: StarlightSurveyorsSceneSnapshot) -> SIMD3<Double> {
        let count: Int = max(snapshot.level.checkpoints.count, 1)
        return SIMD3(rowStart + (Double(index) + 0.5) * rowSpan / Double(count), gaugeFrontY, pipZ)
    }

    /// A pip's diameter: min(0.06, 1.4 / (2 · count)).
    static func pipSize(_ snapshot: Snapshot) -> Double {
        min(pipDiameter, rowSpan / (2 * Double(max(snapshot.level.checkpoints.count, 1))))
    }

    /// The reference point on the gauge plate's left margin, (−0.97, 0, −0.75).
    public static var gaugeMargin: SIMD3<Double> { marginPoint }

    /// The position of the current zoom in the level's list (0 when it is not listed).
    static func zoomIndex(_ snapshot: Snapshot) -> Int {
        snapshot.level.zooms.firstIndex(of: snapshot.pose.zoom) ?? 0
    }

    /// Zoom segment `index` of `count`: its angles (from the left end of the upper half ring toward the right, gaps
    /// removed) and radii (wider for the current zoom).
    static func zoomSegment(_ index: Int, count: Int, current: Bool)
        -> (start: Double, end: Double, inner: Double, outer: Double) {
        let step: Double = Double.pi / Double(max(count, 1))
        let start: Double = Double.pi - Double(index) * step - dialGap * step
        let end: Double = Double.pi - Double(index + 1) * step + dialGap * step
        return (start, end, current ? currentInner : dialInner, current ? currentOuter : dialOuter)
    }

    /// The centre of zoom segment `index` of the snapshot's level.
    static func zoomCentre(_ index: Int, _ snapshot: Snapshot) -> SIMD3<Double> {
        let current: Bool = index == zoomIndex(snapshot)
        let segment = zoomSegment(index, count: snapshot.level.zooms.count, current: current)
        let angle: Double = (segment.start + segment.end) / 2
        let radius: Double = (segment.inner + segment.outer) / 2
        return SIMD3(dialCentre.x + radius * cos(angle), gaugeFrontY, dialCentre.y + radius * sin(angle))
    }

    // MARK: Reference points

    /// The CPU reference points (clarification Q5), in the order of their kinds: every drawn designated star's plate
    /// point (drawn pairs inside the viewport, from the kernel's u, v), every drawn bright and plain star's plate
    /// point (the kernel's sky law, `skyPosition(star:)`), each lens ring's four compass points (east, north, west,
    /// south; on dash centres), the bezel's four compass points at radius 0.77, the plate's four corners inset 0.04,
    /// every checkpoint pip, the first actions bar (when the level has a budget) and the gauge plate's left margin.
    public static func referencePoints(_ snapshot: StarlightSurveyorsSceneSnapshot)
        -> [StarlightSurveyorsReferencePoint] {
        typealias R = StarlightSurveyorsReferencePoint
        var points: [R] = []
        for pair in snapshot.drawnPairs where pair.insideViewport {
            if let u = pair.u, let v = pair.v {
                points.append(R(kind: .designatedStar, index: pair.star, centre: platePoint(u: u, v: v)))
            }
        }
        for kind in [StarlightSurveyorsStar.Kind.bright, StarlightSurveyorsStar.Kind.plain] {
            for index in snapshot.level.stars.indices where snapshot.level.stars[index].kind == kind {
                guard let position = snapshot.skyPosition(star: index) else { continue }
                let centre: SIMD3<Double> = platePoint(u: position.u, v: position.v)
                points.append(R(kind: kind == .bright ? .brightStar : .plainStar, index: index, centre: centre))
            }
        }
        for (index, lens) in snapshot.level.lenses.enumerated() {
            for point in lensCompass(lens) { points.append(R(kind: .lensPoint, index: index, centre: point)) }
        }
        for k in 0..<4 {
            let angle: Double = Double(k) * Double.pi / 2
            let p: SIMD3<Double> = SIMD3(centre.x + bezelMiddle * cos(angle), bezelY,
                                         centre.z + bezelMiddle * sin(angle))
            points.append(R(kind: .bezelPoint, index: k, centre: p))
        }
        let inner: Double = plateHalf - cornerInset
        let corners: [SIMD2<Double>] = [SIMD2(-inner, -inner), SIMD2(inner, -inner), SIMD2(inner, inner),
                                        SIMD2(-inner, inner)]
        for (k, corner) in corners.enumerated() {
            points.append(R(kind: .plateCorner, index: k, centre: SIMD3(corner.x, plateY, centre.z + corner.y)))
        }
        for index in snapshot.level.checkpoints.indices {
            points.append(R(kind: .pip, index: index, centre: pip(index, snapshot)))
        }
        if snapshot.budget > 0 { points.append(R(kind: .actionsBar, index: 0, centre: actionsBar(0, snapshot))) }
        points.append(R(kind: .gaugeMargin, index: 0, centre: marginPoint))
        return points
    }

    /// The four compass points of a lens ring (east, north, west, south) on its centre line: angles 0, 90°, 180° and
    /// 270°, which are dash centres (16 dashes centred every 22.5°).
    static func lensCompass(_ lens: StarlightSurveyorsLens) -> [SIMD3<Double>] {
        let c: SIMD3<Double> = lensCentre(lens)
        let r: Double = lensRadius(lens)
        return [c + SIMD3(r, 0, 0), c + SIMD3(0, 0, r), c + SIMD3(-r, 0, 0), c + SIMD3(0, 0, -r)]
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

    /// A star's twinkle phase: its fixed hash.
    static func twinkle(_ star: Int) -> Double { hash(star, 543) }

    /// The sparkle and stardust points at `tier`, each as (centre, phase k / n). Sparkle: `tier.sparkle` points
    /// hashed within ±0.06 around the locked stars (the ghost pairs inside the viewport while playing, the drawn
    /// pairs inside it after a commit) and the held lenses' compass points, on the plane y = −0.005 (none when there
    /// are no anchors). Stardust: `tier.dust` motes hashed in the sky shell around O, 0.95 … 1.3 from O in the x–z
    /// plane and within 0.3 of the plate's plane, so every mote lies outside the bezel disc and the gauge plate as
    /// seen from the eye and never in the outer tenth of the frame for aspects 0.4 … 2.5.
    public static func decorationPoints(_ snapshot: StarlightSurveyorsSceneSnapshot, tier: StarlightSurveyorsTier)
        -> (sparkle: [(centre: SIMD3<Double>, phase: Double)], dust: [(centre: SIMD3<Double>, phase: Double)]) {
        decoration(Layout(snapshot), tier: tier)
    }

    /// ``decorationPoints(_:tier:)`` from a layout.
    static func decoration(_ layout: Layout, tier: StarlightSurveyorsTier)
        -> (sparkle: [(centre: SIMD3<Double>, phase: Double)], dust: [(centre: SIMD3<Double>, phase: Double)]) {
        var anchors: [SIMD3<Double>] = []
        let locked: [Pair] = layout.committed ? layout.drawn : layout.ghosts
        for pair in locked where pair.insideViewport {
            if let u = pair.u, let v = pair.v { anchors.append(platePoint(u: u, v: v)) }
        }
        for (index, lens) in layout.snapshot.level.lenses.enumerated() where layout.held[index] {
            for point in lensCompass(lens) { anchors.append(point) }
        }
        var sparkle: [(centre: SIMD3<Double>, phase: Double)] = []
        let n: Int = max(tier.sparkle, 0)
        if !anchors.isEmpty {
            for k in 0..<n {
                let anchor: SIMD3<Double> = anchors[Int(hash(k, 1) * Double(anchors.count)) % anchors.count]
                let dx: Double = (2 * hash(k, 2) - 1) * sparkleSpread
                let dz: Double = (2 * hash(k, 3) - 1) * sparkleSpread
                sparkle.append((SIMD3(anchor.x + dx, sparkleY, anchor.z + dz), Double(k) / Double(max(n, 1))))
            }
        }
        var dust: [(centre: SIMD3<Double>, phase: Double)] = []
        let m: Int = max(tier.dust, 0)
        for k in 0..<m {
            let angle: Double = 2 * Double.pi * hash(k, 21)
            let reach: Double = dustNear + (dustFar - dustNear) * hash(k, 22)
            let depth: Double = (2 * hash(k, 23) - 1) * dustDepth
            let p: SIMD3<Double> = SIMD3(centre.x + reach * cos(angle), depth, centre.z + reach * sin(angle))
            dust.append((p, Double(k) / Double(max(m, 1))))
        }
        return (sparkle, dust)
    }

    /// Whether a sprite of half size `half` at `p` lies behind the plate (scene y > 0) and its disc, seen from the
    /// authored eye, falls on the bezel disc (radius 0.80 around O in the plane y = 0): such a sprite is omitted.
    public static func isHiddenByPlate(_ p: SIMD3<Double>, half: Double) -> Bool {
        isHiddenByPlate(p, half: half, eye: eye)
    }

    /// Whether a sprite of half size `half` at `p` lies behind the plate (scene y > 0) and its disc, seen from `eye`
    /// (the drawn eye, ``drawnEye(_:)``; feature 544), falls on the bezel disc (radius 0.80 around O in the plane
    /// y = 0): such a sprite is omitted. With the authored eye it is ``isHiddenByPlate(_:half:)``.
    public static func isHiddenByPlate(_ p: SIMD3<Double>, half: Double, eye: SIMD3<Double>) -> Bool {
        guard p.y > plateY, p.x.isFinite, p.y.isFinite, p.z.isFinite else { return false }
        guard eye.x.isFinite, eye.y.isFinite, eye.z.isFinite else { return false }
        let d: SIMD3<Double> = p - eye
        guard d.y > 0 else { return false }
        let t: Double = (plateY - eye.y) / d.y
        let hit: SIMD3<Double> = eye + d * t
        let dx: Double = hit.x - centre.x
        let dz: Double = hit.z - centre.z
        return (dx * dx + dz * dz).squareRoot() <= bezelOuter + half * t
    }

    // MARK: Elements

    /// Every element with its centre, in the painter's order (research R4; see the file header): the instrument
    /// mesh's, the sprite mesh's, then the glow items. The same for every tier (the glow items are listed even where a
    /// tier draws no glow).
    public static func paintOrder(_ snapshot: StarlightSurveyorsSceneSnapshot) -> [StarlightSurveyorsElement] {
        let layout: Layout = Layout(snapshot)
        var list: [StarlightSurveyorsElement] = []
        for piece in instrumentPieces(layout) { list.append(piece.element) }
        for piece in spritePieces(layout) { list.append(piece.element) }
        for item in glowItems(layout) {
            list.append(StarlightSurveyorsElement(kind: .glow, index: 0, item: item.kind.rawValue,
                                                  centre: item.centre))
        }
        var counts: [Int] = Array(repeating: 0, count: Kind.allCases.count)
        var numbered: [StarlightSurveyorsElement] = []
        for element in list {
            numbered.append(StarlightSurveyorsElement(kind: element.kind, index: counts[element.kind.rawValue],
                                                      item: element.item, centre: element.centre))
            counts[element.kind.rawValue] += 1
        }
        return numbered
    }

    /// One drawn piece: its element and what drawing it needs.
    struct Piece {
        /// The element (its index is assigned by ``paintOrder(_:)``).
        let element: StarlightSurveyorsElement
        /// A line's or tube's start, a sprite's centre.
        var from: SIMD3<Double> = SIMD3(0, 0, 0)
        /// A line's or tube's end.
        var to: SIMD3<Double> = SIMD3(0, 0, 0)
        /// A sprite's half size, a lens's radius, a pip's diameter.
        var size: Double = 0
        /// The material value.
        var value: Double = 0
        /// Whether the piece carries the broken mark.
        var broken: Bool = false
        /// A sprite's orientation (the direction of its local +u from the camera's right, radians).
        var angle: Double = 0
        /// The material of a piece with a choice (lens held or not, pip filled or not, bar lit or not).
        var material: Material = .backdrop

        /// A piece of `kind` with `item` at `centre`.
        init(_ kind: Kind, item: Int, centre: SIMD3<Double>) {
            element = StarlightSurveyorsElement(kind: kind, index: 0, item: item, centre: centre)
            from = centre
            to = centre
        }
    }

    /// The instrument mesh's pieces in the painter's order.
    static func instrumentPieces(_ layout: Layout) -> [Piece] {
        let snapshot: Snapshot = layout.snapshot
        let level: StarlightSurveyorsLevel = snapshot.level
        var list: [Piece] = []
        list.append(Piece(.backdrop, item: 0, centre: backdropFrame(snapshot).centre))
        let ringKinds: [Kind] = [.ringOuter, .ringMiddle, .ringInner]
        for ring in 0..<3 {
            var piece: Piece = Piece(ringKinds[ring], item: ring, centre: centre)
            piece.value = layout.ringValue[ring]
            list.append(piece)
        }
        var teeth: Piece = Piece(.tooth, item: 0, centre: centre)
        teeth.value = layout.ringValue[0]
        list.append(teeth)
        for ring in 0..<3 {
            var piece: Piece = Piece(.tick, item: ring, centre: centre)
            piece.value = layout.ringValue[ring]
            list.append(piece)
        }
        for ring in 0..<3 {
            let m: [[Double]] = ringRotation(ring, pose: snapshot.pose)
            let r: Double = ringRadii[ring]
            let ends: [SIMD3<Double>] = ring == 1 ? [SIMD3(0, r, 0), SIMD3(0, -r, 0)]
                : [SIMD3(r, 0, 0), SIMD3(-r, 0, 0)]
            for end in ends {
                let p: SIMD3<Double> = ringPoint(m, end) + SIMD3(0, -(ringTube + 0.002), 0)
                var piece: Piece = Piece(.pivot, item: ring, centre: p)
                piece.value = layout.ringValue[ring]
                piece.size = pivotHalf
                list.append(piece)
            }
        }
        list.append(Piece(.bezel, item: 0, centre: centre + SIMD3(0, bezelY, 0)))
        list.append(Piece(.plate, item: 0, centre: SIMD3(centre.x, plateY, centre.z)))
        for (index, lens) in level.lenses.enumerated() {
            var piece: Piece = Piece(.lens, item: index, centre: lensCentre(lens))
            piece.size = lensRadius(lens)
            piece.material = layout.held[index] ? .lensHeld : .lensRing
            piece.broken = layout.brokenLenses.contains(index)
            list.append(piece)
        }
        for checkpoint in layout.lineCheckpoints {
            let pairs: [Pair] = layout.pairs(checkpoint: checkpoint)
            for line in snapshot.constellationLines(checkpoint: checkpoint) {
                guard pairs.indices.contains(line.0), pairs.indices.contains(line.1) else { continue }
                guard let a = layout.platePointInside(pairs[line.0]),
                      let b = layout.platePointInside(pairs[line.1]) else { continue }
                var piece: Piece = Piece(.constellation, item: checkpoint, centre: (a + b) / 2)
                piece.from = SIMD3(a.x, lineY, a.z)
                piece.to = SIMD3(b.x, lineY, b.z)
                piece.material = layout.won ? .constellationWon : .constellation
                piece.size = layout.won ? wonWidth : constellationWidth
                list.append(piece)
            }
        }
        for pair in layout.drawn {
            guard let end = layout.tubeEnd(pair), level.stars.indices.contains(pair.star) else { continue }
            let start: SIMD3<Double> = anchor(level.stars[pair.star])
            var piece: Piece = Piece(.rayTube, item: pair.star, centre: (start + end) / 2)
            piece.from = start
            piece.to = end
            piece.value = layout.won ? 1 : rayDim
            list.append(piece)
        }
        if let gap = layout.gapLine {
            var piece: Piece = Piece(.gapLine, item: gap.star, centre: (gap.from + gap.to) / 2)
            piece.from = gap.from
            piece.to = gap.to
            piece.broken = true
            list.append(piece)
        }
        list.append(Piece(.gaugePlate, item: 0, centre: SIMD3((gaugeLeft + gaugeRight) / 2, plateY,
                                                             (gaugeLow + gaugeHigh) / 2)))
        let current: Int = zoomIndex(snapshot)
        for index in level.zooms.indices {
            var piece: Piece = Piece(.zoomDial, item: index, centre: zoomCentre(index, snapshot))
            piece.material = index <= current ? .zoomLit : .zoomUnlit
            list.append(piece)
        }
        for index in level.checkpoints.indices {
            var piece: Piece = Piece(.pip, item: index, centre: pip(index, snapshot))
            piece.material = index < snapshot.locks.count ? .pipFilled : .pipHollow
            piece.broken = layout.brokenPip == index
            piece.size = pipSize(snapshot)
            list.append(piece)
        }
        let lit: Int = litActions(snapshot)
        for bar in 0..<max(snapshot.budget, 0) {
            var piece: Piece = Piece(.actionsBar, item: bar, centre: actionsBar(bar, snapshot))
            piece.material = bar < lit ? .actionsLit : .actionsUnlit
            list.append(piece)
        }
        return list
    }

    /// The sprite mesh's pieces in the painter's order (camera independent: a sprite is a centre, a size and an
    /// orientation; its quad is built from the camera's right and up vectors).
    static func spritePieces(_ layout: Layout) -> [Piece] {
        let snapshot: Snapshot = layout.snapshot
        let level: StarlightSurveyorsLevel = snapshot.level
        let rich: StarlightSurveyorsTier = StarlightSurveyorsTier.of(0)
        var list: [Piece] = []
        let seen: SIMD3<Double> = drawnEye(snapshot)
        let points: (sparkle: [(centre: SIMD3<Double>, phase: Double)],
                     dust: [(centre: SIMD3<Double>, phase: Double)]) = decoration(layout, tier: layout.tier ?? rich)
        for (k, mote) in points.dust.enumerated() where !isHiddenByPlate(mote.centre, half: dustHalf, eye: seen) {
            var piece: Piece = Piece(.stardust, item: k, centre: mote.centre)
            piece.size = dustHalf
            piece.value = mote.phase
            list.append(piece)
        }
        for (index, star) in level.stars.enumerated() where star.kind == .designated {
            let p: SIMD3<Double> = anchor(star)
            if isHiddenByPlate(p, half: anchorHalf, eye: seen) { continue }
            var piece: Piece = Piece(.anchor, item: index, centre: p)
            piece.size = anchorHalf
            list.append(piece)
        }
        if !layout.committed {
            for pair in layout.ghosts {
                guard let p = layout.platePointInside(pair) else { continue }
                var piece: Piece = Piece(.ghost, item: pair.star, centre: p)
                piece.size = ghostHalf
                piece.value = Double(min(max(pair.checkpoint + 1, 1), 6)) / ghostDots
                list.append(piece)
            }
        }
        for (index, star) in level.stars.enumerated() where star.kind == .plain {
            guard let position = snapshot.skyPosition(star: index) else { continue }
            var piece: Piece = Piece(.plainStar, item: index, centre: platePoint(u: position.u, v: position.v))
            piece.size = plainHalf
            piece.value = twinkle(index)
            list.append(piece)
        }
        var brightPlaces: [Int: SIMD3<Double>] = [:]
        for (index, star) in level.stars.enumerated() where star.kind == .bright {
            guard let position = snapshot.skyPosition(star: index) else { continue }
            let p: SIMD3<Double> = platePoint(u: position.u, v: position.v)
            brightPlaces[index] = p
            var piece: Piece = Piece(.brightStar, item: index, centre: p)
            piece.size = brightHalf
            piece.value = twinkle(index)
            list.append(piece)
        }
        for index in level.stars.indices where layout.glaring.contains(index) {
            guard let p = brightPlaces[index] else { continue }
            var piece: Piece = Piece(.glareCross, item: index, centre: p)
            piece.size = haloHalf
            piece.broken = layout.brokenGlareStar == index
            list.append(piece)
        }
        for pair in layout.drawn {
            guard let p = layout.platePointInside(pair) else { continue }
            var piece: Piece = Piece(.designatedStar, item: pair.star, centre: p)
            piece.size = designatedHalf
            piece.value = twinkle(pair.star)
            if let failing = layout.brokenAperture {
                piece.broken = failing.checkpoint == pair.checkpoint && failing.star == pair.star
            }
            list.append(piece)
        }
        for pair in layout.drawn where pair.projected && !pair.insideViewport {
            guard let rim = layout.rimPoint(pair) else { continue }
            var piece: Piece = Piece(.edgeMarker, item: pair.star, centre: rim.point)
            piece.size = edgeHalf
            piece.angle = rim.angle
            if let failing = layout.brokenEdge {
                piece.broken = failing.checkpoint == pair.checkpoint && failing.star == pair.star
            }
            list.append(piece)
        }
        for (slot, star) in layout.trayStars.enumerated() {
            let p: SIMD3<Double> = SIMD3(rowStart + Double(slot) * trayStep, trayY, trayZ)
            var piece: Piece = Piece(.trayMarker, item: star, centre: p)
            piece.size = trayHalf
            piece.broken = layout.brokenTrayStar == star
            list.append(piece)
        }
        for (k, point) in points.sparkle.enumerated() {
            var piece: Piece = Piece(.sparkle, item: k, centre: point.centre)
            piece.size = sparkleHalf
            piece.value = point.phase
            list.append(piece)
        }
        return list
    }

    /// A glowing element: its kind, centre, ends, base radius or half width, its shape and its shell key (feature
    /// 546).
    struct GlowItem {
        /// The glow kind.
        let kind: StarlightSurveyorsGlowKind
        /// The centre.
        let centre: SIMD3<Double>
        /// The first end of a band.
        let from: SIMD3<Double>
        /// The second end of a band.
        let to: SIMD3<Double>
        /// A star's radius (0.035), a lens ring's radius, or a band's base half width.
        let radius: Double
        /// 0 an annulus around a star, 1 a band along a lens ring, 2 a band along a line.
        let shape: Int
        /// The key of the item's eased level (feature 546).
        let key: StarlightSurveyorsShellKey
    }

    /// The glowing elements: every drawn designated star inside the viewport (annuli from 0.035), every held lens
    /// (bands along the ring), every ray tube (bands along the tube's centre line, facing the eye) and, after a won
    /// commit, every constellation line (bands in the plane y = −0.006). Exactly the candidates of
    /// ``glowCandidates(_:)`` that glow, in their order.
    static func glowItems(_ layout: Layout) -> [GlowItem] {
        var items: [GlowItem] = []
        for candidate in glowCandidates(layout) where candidate.glows { items.append(candidate.item) }
        return items
    }

    /// Every glow item the layout can place, with whether it glows today (feature 546), in drawing order: every drawn
    /// designated star inside the viewport (glowing), every lens of the level (glowing while held), every
    /// constellation line the instrument mesh draws (checkpoint by ``Layout/lineCheckpoints``, then by its index in
    /// `constellationLines(checkpoint:)`; glowing after a won commit), then every drawn pair's ray tube (glowing).
    /// The glowing ones, in this order, are today's ``glowItems(_:)`` with today's centres, ends and radii; the
    /// others are where a shell fading out is drawn.
    static func glowCandidates(_ layout: Layout) -> [(item: GlowItem, glows: Bool)] {
        let snapshot: Snapshot = layout.snapshot
        let level: StarlightSurveyorsLevel = snapshot.level
        var result: [(item: GlowItem, glows: Bool)] = []
        for pair in layout.drawn {
            guard let p = layout.platePointInside(pair) else { continue }
            let c: SIMD3<Double> = SIMD3(p.x, glowY, p.z)
            let key: StarlightSurveyorsShellKey = .designatedStar(checkpoint: pair.checkpoint, star: pair.star)
            result.append((GlowItem(kind: .designatedStar, centre: c, from: c, to: c, radius: designatedHalf,
                                    shape: 0, key: key), true))
        }
        for (index, lens) in level.lenses.enumerated() {
            let c: SIMD3<Double> = lensCentre(lens)
            let g: SIMD3<Double> = SIMD3(c.x, glowY, c.z)
            result.append((GlowItem(kind: .lensHeld, centre: g, from: g, to: g, radius: lensRadius(lens), shape: 1,
                                    key: .heldLens(index)), layout.held[index]))
        }
        for checkpoint in layout.lineCheckpoints {
            let pairs: [Pair] = layout.pairs(checkpoint: checkpoint)
            for (index, line) in snapshot.constellationLines(checkpoint: checkpoint).enumerated() {
                guard pairs.indices.contains(line.0), pairs.indices.contains(line.1) else { continue }
                guard let p = layout.platePointInside(pairs[line.0]),
                      let q = layout.platePointInside(pairs[line.1]) else { continue }
                let a: SIMD3<Double> = SIMD3(p.x, glowY, p.z)
                let b: SIMD3<Double> = SIMD3(q.x, glowY, q.z)
                let key: StarlightSurveyorsShellKey = .constellationLine(checkpoint: checkpoint, line: index)
                result.append((GlowItem(kind: .constellation, centre: (a + b) / 2, from: a, to: b,
                                        radius: wonWidth / 2, shape: 2, key: key), layout.won))
            }
        }
        for pair in layout.drawn {
            guard let end = layout.tubeEnd(pair), level.stars.indices.contains(pair.star) else { continue }
            let start: SIMD3<Double> = anchor(level.stars[pair.star])
            let key: StarlightSurveyorsShellKey = .rayTube(checkpoint: pair.checkpoint, star: pair.star)
            result.append((GlowItem(kind: .rayTube, centre: (start + end) / 2, from: start, to: end, radius: rayTube,
                                    shape: 2, key: key), true))
        }
        return result
    }

    /// The shell key of every glowing element of `snapshot` (``glowItems(_:)``) in drawing order (feature 546): the
    /// drawn designated stars inside the viewport, the held lenses, after a won commit the constellation lines, then
    /// the drawn pairs' ray tubes. Exactly the shells ``glow(_:tier:shells:)`` draws with nil levels, and the shells
    /// `StarlightSurveyorsLights` targets at 1. Keyed by element, so a turn that reorders the drawn stars keeps each
    /// key on its element.
    public static func glowKeys(_ snapshot: StarlightSurveyorsSceneSnapshot) -> [StarlightSurveyorsShellKey] {
        var keys: [StarlightSurveyorsShellKey] = []
        for item in glowItems(Layout(snapshot)) { keys.append(item.key) }
        return keys
    }

    /// The glow items drawn with `levels` (feature 546), each with its level 0 … 1: today's glowing elements in
    /// ``glowItems(_:)`` order at their level (``shellLevel(_:today:_:)``: their entry in `levels`, else 1), then the
    /// fading shells — keys `levels` holds whose element does not glow today — that the layout can place
    /// (``glowCandidates(_:)``), in candidate order, at their entry's level; a shell at level 0 or below is left out
    /// and a key the layout cannot place is ignored. Nil `levels` gives today's items, each at level 1.
    static func shellItems(_ layout: Layout, _ levels: [StarlightSurveyorsShellKey: Double]?)
        -> [(item: GlowItem, level: Double)] {
        let candidates: [(item: GlowItem, glows: Bool)] = glowCandidates(layout)
        var result: [(item: GlowItem, level: Double)] = []
        var today: Set<StarlightSurveyorsShellKey> = []
        for candidate in candidates where candidate.glows {
            today.insert(candidate.item.key)
            let level: Double = shellLevel(candidate.item.key, today: true, levels)
            guard level > 0 else { continue }
            result.append((candidate.item, level))
        }
        guard let given = levels else { return result }
        var placed: Set<StarlightSurveyorsShellKey> = today
        for candidate in candidates where !candidate.glows {
            let key: StarlightSurveyorsShellKey = candidate.item.key
            guard given[key] != nil, !placed.contains(key) else { continue }
            placed.insert(key)
            let level: Double = shellLevel(key, today: false, levels)
            if level > 0 { result.append((candidate.item, level)) }
        }
        return result
    }

    /// The level shell `key` is drawn at (feature 546): its level in `levels` clamped to 0 … 1 (non-finite: 0) when
    /// `levels` holds it, else today's — 1 when the element glows `today`, else 0 (not drawn).
    static func shellLevel(_ key: StarlightSurveyorsShellKey, today: Bool,
                           _ levels: [StarlightSurveyorsShellKey: Double]?) -> Double {
        guard let given = levels?[key] else { return today ? 1 : 0 }
        return given.isFinite ? min(max(given, 0), 1) : 0
    }

    /// A shell's a_uv.x (feature 546): the ring `factor` times the shell's `level` (1 keeps the factor exactly).
    static func shellFactor(_ factor: Double, _ level: Double) -> Double {
        level == 1 ? factor : min(max(factor * level, 0), 1)
    }

    /// The draw calls of a frame at `tier`: instrument and sprites, and the glow when the tier has shells (3, 3, 2).
    public static func drawCalls(_ tier: StarlightSurveyorsTier) -> Int { tier.glowShells > 0 ? 3 : 2 }

    // MARK: Meshes

    /// The instrument mesh for the instrument program at `tier`, in the painter's order (draw call 1). Never fails:
    /// the extreme level stays under 24 000, 12 000 and 6 000 vertices by tier; should the builder's budget ever be
    /// exceeded, the parts built so far are returned.
    public static func instrument(_ snapshot: StarlightSurveyorsSceneSnapshot, tier: StarlightSurveyorsTier) -> Mesh {
        instrumentPart(snapshot, tier: tier).mesh
    }

    /// The sprite mesh for the sprite program at `tier` (draw call 2): camera-facing quads built from `camera`'s right
    /// and up vectors, in the painter's order; at most 1 200 vertices.
    public static func sprites(_ snapshot: StarlightSurveyorsSceneSnapshot, tier: StarlightSurveyorsTier,
                               camera: StarlightSurveyorsViewCamera) -> Mesh {
        spritePart(snapshot, tier: tier, camera: camera).mesh
    }

    /// The glow mesh for the glow program at `tier` (draw call 3, additive): `tier.glowShells` shells k (outermost
    /// first, factor 1 − (k − 1) / shells) of ``glowItems(_:)``: an annulus of 12 sides from 0.035 to 0.035 + 0.02 · k
    /// around a designated star, a band of half width 0.004 + 0.012 · k along a held lens ring (16 sides), and a band
    /// of half width base + 0.01 · k along a ray tube (base 0.006) or a won constellation line (base 0.004). Empty at
    /// `level-2`; at most 3 000 vertices.
    ///
    /// Feature 546 (R02-G25-06) T-R02G2506-004 (FR-R02G2506-004; clarification Q3; research R6): `shells`, the eased
    /// level of each glow shell (`StarlightSurveyorsLights.shells`), scales each shell's factor as described at
    /// ``glowPart(_:tier:shells:)``; nil (the default) gives today's mesh bit for bit.
    public static func glow(_ snapshot: StarlightSurveyorsSceneSnapshot, tier: StarlightSurveyorsTier,
                            shells: [StarlightSurveyorsShellKey: Double]? = nil) -> Mesh {
        glowPart(snapshot, tier: tier, shells: shells).mesh
    }

    /// The instrument mesh with fallback colours for the shared unlit renderer: each vertex in its material's palette
    /// colour (``StarlightSurveyorsMaterial/colour(value:)``; broken parts in the broken colour), the backdrop in its
    /// gradient colour at its height. The mesh is ``instrument(_:tier:)``.
    public static func instrumentPart(_ snapshot: StarlightSurveyorsSceneSnapshot,
                                      tier: StarlightSurveyorsTier) -> StarlightSurveyorsColouredMesh {
        let layout: Layout = Layout(snapshot, tier: tier)
        var parts: Parts = Parts(snapshot)
        do {
            try drawInstrument(layout, into: &parts)
        } catch {
            return parts.built()
        }
        return parts.built()
    }

    /// The sprite mesh with fallback colours (each quad in its material's palette colour); see
    /// ``sprites(_:tier:camera:)``.
    public static func spritePart(_ snapshot: StarlightSurveyorsSceneSnapshot, tier: StarlightSurveyorsTier,
                                  camera: StarlightSurveyorsViewCamera) -> StarlightSurveyorsColouredMesh {
        let layout: Layout = Layout(snapshot, tier: tier)
        var parts: Parts = Parts(snapshot)
        do {
            try drawSprites(layout, basis: spriteBasis(camera), into: &parts)
        } catch {
            return parts.built()
        }
        return parts.built()
    }

    /// The unlit fallback: the `level-2` instrument followed by the `level-2` sprites (built for the snapshot's orbit
    /// camera, whose right and up vectors do not depend on the aspect; the authored camera at the authored orbit) in
    /// one mesh with palette colours, drawn by the shared unlit mesh renderer when a program fails to compile or link.
    public static func fallback(_ snapshot: StarlightSurveyorsSceneSnapshot) -> StarlightSurveyorsColouredMesh {
        let layout: Layout = Layout(snapshot, tier: StarlightSurveyorsTier.of(2))
        var parts: Parts = Parts(snapshot)
        do {
            try drawInstrument(layout, into: &parts)
            try drawSprites(layout, basis: spriteBasis(camera(aspect: 1, orbit: snapshot.orbit)), into: &parts)
        } catch {
            return parts.built()
        }
        return parts.built()
    }

    /// The glow mesh with fallback colours (each shell in its kind's colour); see ``glow(_:tier:shells:)``.
    ///
    /// Feature 546 (R02-G25-06) T-R02G2506-004 (FR-R02G2506-004; clarification Q3; research R6): with `shells` (the
    /// eased level of each glow shell, keyed by ``StarlightSurveyorsShellKey``) every shell's a_uv.x is its ring factor
    /// 1 − (k − 1) / shells times its level, clamped to 0 … 1 (a non-finite level counts as 0); a shell at level 0 or
    /// below is not drawn. A key `shells` lacks keeps today's level: 1 for every glowing element. A key `shells` holds
    /// whose element does not glow today (a lens no longer held, a constellation line after the won commit is gone: a
    /// shell fading out) is drawn at its element's place when the layout can place it (``glowCandidates(_:)``) and
    /// ignored otherwise. Per ring, in order: today's glowing elements (``glowItems(_:)``), then the fading shells in
    /// candidate order (``shellItems(_:_:)``). Positions, sides, widths, a_normal and the fallback colours are
    /// today's. Nil `shells`, or every shell at level 1 with no shell fading, gives today's mesh bit for bit.
    public static func glowPart(_ snapshot: StarlightSurveyorsSceneSnapshot, tier: StarlightSurveyorsTier,
                                shells levels: [StarlightSurveyorsShellKey: Double]? = nil)
        -> StarlightSurveyorsColouredMesh {
        var parts: Parts = Parts(snapshot)
        let shells: Int = max(tier.glowShells, 0)
        guard shells > 0 else { return parts.built() }
        let layout: Layout = Layout(snapshot, tier: tier)
        let entries: [(item: GlowItem, level: Double)] = shellItems(layout, levels)
        do {
            for k in stride(from: shells, through: 1, by: -1) {
                let ring: Double = 1 - Double(k - 1) / Double(shells)
                let grow: Double = Double(k)
                for entry in entries {
                    let item: GlowItem = entry.item
                    let factor: Double = shellFactor(ring, entry.level)
                    switch item.shape {
                    case 0:
                        try parts.glowAnnulus(centre: item.centre, inner: item.radius,
                                              outer: item.radius + starGlowGrowth * grow, sides: glowSides,
                                              factor: factor, kind: item.kind)
                    case 1:
                        try parts.glowRing(centre: item.centre, radius: item.radius,
                                           half: lensGlowBase + lensGlowGrowth * grow, sides: lensGlowSides,
                                           factor: factor, kind: item.kind)
                    default:
                        let growth: Double = item.kind == .rayTube ? tubeGlowGrowth : lineGlowGrowth
                        try parts.glowStrip(from: item.from, to: item.to, half: item.radius + growth * grow,
                                            factor: factor, kind: item.kind)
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

    /// The axes of an instrument flat facing the camera: x along u, z along v (u × v = −y).
    static let flatU: SIMD3<Double> = SIMD3(1, 0, 0)
    /// See ``flatU``.
    static let flatV: SIMD3<Double> = SIMD3(0, 0, 1)

    /// Draws every instrument piece into `parts`, with feature 544's ring outlines and ghost ring right after the
    /// inner ring and its other outlines and hollow stars after the last piece (nothing more without a preview, a
    /// grabbed ring and an inspection).
    static func drawInstrument(_ layout: Layout, into parts: inout Parts) throws(MeshError) {
        for piece in instrumentPieces(layout) {
            try drawInstrument(piece, layout, into: &parts)
            if piece.element.kind == .ringInner { try drawRingCues(layout, into: &parts) }
        }
        try drawGaugeCues(layout, into: &parts)
    }

    /// Draws one instrument piece (see the header).
    static func drawInstrument(_ piece: Piece, _ layout: Layout, into parts: inout Parts) throws(MeshError) {
        let tier: StarlightSurveyorsTier = layout.tier ?? StarlightSurveyorsTier.of(0)
        let pose: StarlightSurveyorsPose = layout.snapshot.pose
        switch piece.element.kind {
        case .backdrop:
            try backdrop(&parts, orbit: layout.snapshot.orbit)
        case .ringOuter, .ringMiddle, .ringInner:
            try ring(piece.element.item, pose: pose, value: piece.value, tier: tier, &parts)
        case .tooth:
            try teeth(pose: pose, value: piece.value, &parts)
        case .tick:
            try ticks(piece.element.item, pose: pose, value: piece.value, &parts)
        case .pivot:
            try parts.shapeQuad(centre: piece.from, u: flatU, v: flatV, half: SIMD2(piece.size, piece.size),
                                code: code(.pivot, value: piece.value), local: 0)
        case .bezel:
            try bezel(&parts)
        case .plate:
            try plateAndRim(&parts)
        case .lens:
            try lensRing(centre: piece.from, radius: piece.size,
                         code: code(piece.material, broken: piece.broken), &parts)
        case .constellation, .gapLine:
            let material: Material = piece.element.kind == .gapLine ? .gapLine : piece.material
            let width: Double = piece.element.kind == .gapLine ? gapWidth : piece.size
            try parts.line(from: piece.from, to: piece.to, width: width, plane: SIMD3(0, -1, 0),
                           code: code(material, broken: piece.broken))
        case .rayTube:
            try tube(from: piece.from, to: piece.to, value: piece.value, tier: tier, &parts)
        case .gaugePlate:
            try parts.plate(left: gaugeLeft, right: gaugeRight, low: gaugeLow, high: gaugeHigh, y: plateY,
                            code: code(.gaugePlate))
        case .zoomDial:
            try zoomSegment(piece.element.item, layout.snapshot, code: code(piece.material), &parts)
        case .pip:
            let half: Double = piece.size / 2
            try parts.shapeQuad(centre: piece.from, u: flatU, v: flatV, half: SIMD2(half, half),
                                code: code(piece.material, broken: piece.broken), local: 0)
        case .actionsBar:
            let half: SIMD2<Double> = SIMD2(barFill * actionsSlot(layout.snapshot) / 2, actionsHeight / 2)
            try parts.shapeQuad(centre: piece.from, u: flatU, v: flatV, half: half, code: code(piece.material),
                                local: 0)
        default:
            return
        }
    }

    /// Draws every sprite piece into `parts` as camera-facing quads on `basis`.
    static func drawSprites(_ layout: Layout, basis: (right: SIMD3<Double>, up: SIMD3<Double>),
                            into parts: inout Parts) throws(MeshError) {
        for piece in spritePieces(layout) {
            let kind: Kind = piece.element.kind
            let angle: Double = piece.angle
            let u: SIMD3<Double> = basis.right * cos(angle) + basis.up * sin(angle)
            let v: SIMD3<Double> = basis.up * cos(angle) - basis.right * sin(angle)
            let half: SIMD2<Double> = SIMD2(piece.size, piece.size)
            switch kind {
            case .brightStar:
                try parts.shapeQuad(centre: piece.from, u: u, v: v, half: SIMD2(haloHalf, haloHalf),
                                    code: code(.brightHalo), local: haloHalf)
                try parts.shapeQuad(centre: piece.from, u: u, v: v, half: half,
                                    code: code(.brightStar, value: piece.value), local: piece.size)
            default:
                guard let material = spriteMaterial(kind) else { continue }
                try parts.shapeQuad(centre: piece.from, u: u, v: v, half: half,
                                    code: code(material, value: piece.value, broken: piece.broken),
                                    local: piece.size)
            }
        }
    }

    /// The material of a sprite kind (nil for an instrument kind or the glow).
    static func spriteMaterial(_ kind: Kind) -> Material? {
        switch kind {
        case .stardust: return .stardust
        case .anchor: return .anchor
        case .ghost: return .ghost
        case .plainStar: return .plainStar
        case .brightStar: return .brightStar
        case .glareCross: return .glareCross
        case .designatedStar: return .designatedStar
        case .edgeMarker: return .edgeMarker
        case .trayMarker: return .trayMarker
        case .sparkle: return .sparkle
        default: return nil
        }
    }

    /// The right and up vectors of `camera` (right = forward × +z, up = right × forward).
    static func spriteBasis(_ camera: StarlightSurveyorsViewCamera) -> (right: SIMD3<Double>, up: SIMD3<Double>) {
        let f: SIMD3<Double> = unit(camera.target - camera.eye)
        let r: SIMD3<Double> = unit(cross(f, SIMD3(0, 0, 1)))
        return (r, cross(r, f))
    }

    /// Draws gimbal ring `ring` at `pose`: a tube of radius 0.025 around the circle of its radius in the kernel's x–y
    /// plane, turned by ``ringRotation(_:pose:)`` and mapped by the adapter; `tier.ringSegments` around the ring by
    /// `tier.ringSides` around the tube; a_uv.y the angle along the ring.
    static func ring(_ ring: Int, pose: StarlightSurveyorsPose, value: Double, tier: StarlightSurveyorsTier,
                     _ parts: inout Parts) throws(MeshError) {
        let m: [[Double]] = ringRotation(ring, pose: pose)
        let radius: Double = ringRadii[min(max(ring, 0), 2)]
        let segments: Int = max(tier.ringSegments, 3)
        let sides: Int = max(tier.ringSides, 3)
        let c: Double = code(.ring, value: value)
        var batch: Batch = Batch()
        var ids: [[Int]] = []
        for i in 0...segments {
            let t: Double = 2 * Double.pi * Double(i) / Double(segments)
            let radial: SIMD3<Double> = SIMD3(cos(t), sin(t), 0)
            var row: [Int] = []
            for j in 0..<sides {
                let s: Double = 2 * Double.pi * Double(j) / Double(sides)
                let normal: SIMD3<Double> = radial * cos(s) + SIMD3(0, 0, sin(s))
                let local: SIMD3<Double> = radial * radius + normal * ringTube
                let p: SIMD3<Double> = ringPoint(m, local)
                let n: SIMD3<Double> = unit(scene(apply(m, normal)))
                row.append(batch.vertex(p, normal: n, code: c, local: Double(i) / Double(segments)))
            }
            ids.append(row)
        }
        for i in 0..<segments {
            for j in 0..<sides {
                let k: Int = (j + 1) % sides
                batch.quad(ids[i][j], ids[i + 1][j], ids[i + 1][k], ids[i][k])
            }
        }
        try batch.emit(into: &parts)
    }

    /// The unit normal of ring `ring`'s plane at `pose` in the scene, turned toward the eye from `p`.
    static func ringNormal(_ m: [[Double]], toward p: SIMD3<Double>) -> SIMD3<Double> {
        let n: SIMD3<Double> = unit(scene(apply(m, SIMD3(0, 0, 1))))
        return dot(n, eye - p) >= 0 ? n : n * -1
    }

    /// Draws the outer ring's 72 gear teeth: trapezoids in its plane from its outer edge outward by 0.02 (3° wide at
    /// the base, 2° at the tip), solids whose normal is the ring plane's turned toward the eye.
    static func teeth(pose: StarlightSurveyorsPose, value: Double, _ parts: inout Parts) throws(MeshError) {
        let m: [[Double]] = ringRotation(0, pose: pose)
        let base: Double = ringRadii[0] + ringTube
        let tip: Double = base + toothDepth
        let n: SIMD3<Double> = ringNormal(m, toward: centre)
        let c: Double = code(.tooth, value: value)
        var batch: Batch = Batch()
        let degree: Double = Double.pi / 180
        for k in 0..<toothCount {
            let a: Double = 2 * Double.pi * Double(k) / Double(toothCount)
            let corners: [SIMD3<Double>] = [
                ringPoint(m, SIMD3(cos(a - 1.5 * degree), sin(a - 1.5 * degree), 0) * base),
                ringPoint(m, SIMD3(cos(a + 1.5 * degree), sin(a + 1.5 * degree), 0) * base),
                ringPoint(m, SIMD3(cos(a + degree), sin(a + degree), 0) * tip),
                ringPoint(m, SIMD3(cos(a - degree), sin(a - degree), 0) * tip),
            ]
            batch.face(corners, normal: n, code: c, local: Double(k) / Double(toothCount))
        }
        try batch.emit(into: &parts)
    }

    /// Draws ring `ring`'s 12 angle ticks on its inner edge (every 30°; the zero tick 0.035 long, the others 0.02),
    /// lines 0.006 wide in the ring's plane.
    static func ticks(_ ring: Int, pose: StarlightSurveyorsPose, value: Double,
                      _ parts: inout Parts) throws(MeshError) {
        let m: [[Double]] = ringRotation(ring, pose: pose)
        let edge: Double = ringRadii[min(max(ring, 0), 2)] - ringTube
        let n: SIMD3<Double> = ringNormal(m, toward: centre)
        let c: Double = code(.tick, value: value)
        for k in 0..<tickCount {
            let a: Double = 2 * Double.pi * Double(k) / Double(tickCount)
            let radial: SIMD3<Double> = SIMD3(cos(a), sin(a), 0)
            let length: Double = k == 0 ? zeroTickLength : tickLength
            try parts.line(from: ringPoint(m, radial * (edge - length)), to: ringPoint(m, radial * edge),
                           width: tickWidth, plane: n, code: c)
        }
    }

    /// Draws the bezel: an annulus 0.74 … 0.80 around O in the plane y = 0.002 in 96 segments with three radii (0.74,
    /// 0.77, 0.80) whose normals tilt inward, face the camera and tilt outward (a rounded gold profile); a_uv.y the
    /// angle.
    static func bezel(_ parts: inout Parts) throws(MeshError) {
        let radii: [Double] = [bezelInner, bezelMiddle, bezelOuter]
        let tilts: [Double] = [-bezelTilt, 0, bezelTilt]
        let c: Double = code(.bezel)
        var batch: Batch = Batch()
        var ids: [[Int]] = []
        for i in 0...bezelSegments {
            let t: Double = 2 * Double.pi * Double(i) / Double(bezelSegments)
            let radial: SIMD3<Double> = SIMD3(cos(t), 0, sin(t))
            var row: [Int] = []
            for k in 0..<3 {
                let p: SIMD3<Double> = SIMD3(centre.x, bezelY, centre.z) + radial * radii[k]
                let n: SIMD3<Double> = unit(radial * tilts[k] + SIMD3(0, -1, 0))
                row.append(batch.vertex(p, normal: n, code: c, local: Double(i) / Double(bezelSegments)))
            }
            ids.append(row)
        }
        for i in 0..<bezelSegments {
            for k in 0..<2 { batch.quad(ids[i][k], ids[i + 1][k], ids[i + 1][k + 1], ids[i][k + 1]) }
        }
        try batch.emit(into: &parts)
    }

    /// Draws the plate (x −0.5 … 0.5, z 0.5 … 1.5, y = 0) and its rim, four strips 0.02 wide outside it.
    static func plateAndRim(_ parts: inout Parts) throws(MeshError) {
        let h: Double = plateHalf
        let w: Double = rimWidth
        let z: Double = centre.z
        try parts.plate(left: -h, right: h, low: z - h, high: z + h, y: plateY, code: code(.plate))
        let rim: Double = code(.plateRim)
        try parts.plate(left: -h - w, right: h + w, low: z - h - w, high: z - h, y: plateY, code: rim)
        try parts.plate(left: -h - w, right: h + w, low: z + h, high: z + h + w, y: plateY, code: rim)
        try parts.plate(left: -h - w, right: -h, low: z - h, high: z + h, y: plateY, code: rim)
        try parts.plate(left: h, right: h + w, low: z - h, high: z + h, y: plateY, code: rim)
    }

    /// Draws a lens ring: an annulus of 64 segments around `centre` from `radius` − 0.004 to `radius` + 0.004 in the
    /// plane y = −0.002; a_normal (−1, 0, 0) inside and (1, 0, 0) outside, a_uv.y the angle 0 … 1 from +x.
    static func lensRing(centre c: SIMD3<Double>, radius: Double, code: Double,
                         _ parts: inout Parts) throws(MeshError) {
        let half: Double = lensLineWidth / 2
        let inner: Double = max(radius - half, 0)
        let outer: Double = radius + half
        let left: SIMD3<Double> = SIMD3(-1, 0, 0)
        let right: SIMD3<Double> = SIMD3(1, 0, 0)
        for k in 0..<lensSegments {
            let a0: Double = 2 * Double.pi * Double(k) / Double(lensSegments)
            let a1: Double = 2 * Double.pi * Double(k + 1) / Double(lensSegments)
            let e0: SIMD3<Double> = SIMD3(cos(a0), 0, sin(a0))
            let e1: SIMD3<Double> = SIMD3(cos(a1), 0, sin(a1))
            let t0: Double = Double(k) / Double(lensSegments)
            let t1: Double = Double(k + 1) / Double(lensSegments)
            try parts.quad([c + e0 * inner, c + e1 * inner, c + e1 * outer, c + e0 * outer], code: code,
                           local: [t0, t1, t1, t0], normals: [left, left, right, right])
        }
    }

    /// Draws a ray tube from `from` to `to`: `tier.tubeSegments` along it by `tier.tubeSides` around, radius 0.006;
    /// a_uv.y the length coordinate 0 … 1 toward the plate. A zero-length tube draws nothing.
    static func tube(from a: SIMD3<Double>, to b: SIMD3<Double>, value: Double, tier: StarlightSurveyorsTier,
                     _ parts: inout Parts) throws(MeshError) {
        let d: SIMD3<Double> = b - a
        guard length(d) > 1e-9 else { return }
        let axis: SIMD3<Double> = unit(d)
        let reference: SIMD3<Double> = abs(axis.z) < 0.9 ? SIMD3(0, 0, 1) : SIMD3(1, 0, 0)
        let e1: SIMD3<Double> = unit(cross(axis, reference))
        let e2: SIMD3<Double> = cross(axis, e1)
        let segments: Int = max(tier.tubeSegments, 1)
        let sides: Int = max(tier.tubeSides, 3)
        let c: Double = code(.rayTube, value: value)
        var batch: Batch = Batch()
        var ids: [[Int]] = []
        for i in 0...segments {
            let t: Double = Double(i) / Double(segments)
            var row: [Int] = []
            for j in 0..<sides {
                let s: Double = 2 * Double.pi * Double(j) / Double(sides)
                let n: SIMD3<Double> = e1 * cos(s) + e2 * sin(s)
                row.append(batch.vertex(a + d * t + n * rayTube, normal: n, code: c, local: t))
            }
            ids.append(row)
        }
        for i in 0..<segments {
            for j in 0..<sides {
                let k: Int = (j + 1) % sides
                batch.quad(ids[i][j], ids[i + 1][j], ids[i + 1][k], ids[i][k])
            }
        }
        try batch.emit(into: &parts)
    }

    /// Draws zoom segment `index`: an annular sector of the upper half ring around (−0.75, −0.9) in 8 quads, a_normal
    /// (u, v, 0) the sector-local coordinate (u along the arc, v inner −1 … outer 1).
    static func zoomSegment(_ index: Int, _ snapshot: Snapshot, code: Double,
                            _ parts: inout Parts) throws(MeshError) {
        let current: Bool = index == zoomIndex(snapshot)
        let segment = zoomSegment(index, count: snapshot.level.zooms.count, current: current)
        let n: Int = dialSubdivisions
        for k in 0..<n {
            let a0: Double = segment.start + (segment.end - segment.start) * Double(k) / Double(n)
            let a1: Double = segment.start + (segment.end - segment.start) * Double(k + 1) / Double(n)
            let u0: Double = -1 + 2 * Double(k) / Double(n)
            let u1: Double = -1 + 2 * Double(k + 1) / Double(n)
            let e0: SIMD3<Double> = SIMD3(cos(a0), 0, sin(a0))
            let e1: SIMD3<Double> = SIMD3(cos(a1), 0, sin(a1))
            let c: SIMD3<Double> = SIMD3(dialCentre.x, gaugeFrontY, dialCentre.y)
            try parts.quad([c + e0 * segment.inner, c + e1 * segment.inner, c + e1 * segment.outer,
                            c + e0 * segment.outer], code: code, local: [0, 0, 0, 0],
                           normals: [SIMD3(u0, -1, 0), SIMD3(u1, -1, 0), SIMD3(u1, 1, 0), SIMD3(u0, 1, 0)])
        }
    }

    /// Draws the backdrop: a quad on the view axis at ``backdropDistance``, perpendicular to it (a_normal its plane
    /// offsets, a_uv.y the height; colours the gradient at its bottom and top); for a non-authored `orbit` the quad of
    /// ``backdropFrame(_:)`` (feature 544).
    static func backdrop(_ parts: inout Parts, orbit: StarlightSurveyorsViewOrbit = .authored) throws(MeshError) {
        let frame: (centre: SIMD3<Double>, forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>,
                    half: SIMD2<Double>) = orbitBackdrop(orbit)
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
                       colours: [low, low, high, high], normals: offsets, facing: basis.forward * -1)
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

    /// The fixed camera for `aspect` (research R10): from (0, −5.6, 0.9) looking at (0, 0, 0.7) with +z up; the
    /// vertical field of view is the smallest that holds every corner of the box x −1.45 … 1.45, y −1.45 … 1.45,
    /// z −1.05 … 2.45 inside the view with ``fitMargin`` per side (the box is convex and in front of the eye, so every
    /// point inside it keeps a margin of at least 5 % for aspect 0.4 … 2.5). A non-finite or non-positive aspect (a
    /// zero-size view) uses 1. Independent of the snapshot, the tier and the time.
    public static func camera(aspect: Double) -> StarlightSurveyorsViewCamera {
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
        return StarlightSurveyorsViewCamera(eye: eye, target: lookAt, fovY: fovY, aspect: a, near: near, far: far,
                                            view: view, projection: projection, viewProjection: projection * view)
    }

    /// The backdrop's centre: on the view axis at ``backdropDistance`` from the eye.
    public static func backdropCentre() -> SIMD3<Double> { eye + viewBasis().forward * backdropDistance }

    /// The backdrop's half width and half height: large enough to fill the view at its plane for every aspect in
    /// ``backdropAspects`` (5 % over).
    public static func backdropHalf() -> SIMD2<Double> {
        let tall: StarlightSurveyorsViewCamera = camera(aspect: backdropAspects.lowerBound)
        let wide: StarlightSurveyorsViewCamera = camera(aspect: backdropAspects.upperBound)
        let tanTall: Double = tan(tall.fovY / 2)
        let tanWide: Double = tan(wide.fovY / 2)
        let halfHeight: Double = backdropDistance * max(tanTall, tanWide) * 1.05
        let halfWidth: Double = backdropDistance * max(tanTall * tall.aspect, tanWide * wide.aspect) * 1.05
        return SIMD2(halfWidth, halfHeight)
    }

    /// The backdrop height h (0 at its bottom, 1 at its top; a_uv.y) seen at view point `view` (0 … 1, y down) through
    /// `camera`: the gradient's coordinate at that pixel (the backdrop is perpendicular to the view axis).
    public static func backdropHeight(view: SIMD2<Double>, camera: StarlightSurveyorsViewCamera) -> Double {
        let y: Double = (1 - 2 * view.y) * backdropDistance * tan(camera.fovY / 2)
        let half: Double = backdropHalf().y
        return min(max((y + half) / (2 * half), 0), 1)
    }

    /// The backdrop colour at height `height` (0 … 1, clamped): ink low #0B1022 at the bottom mixed toward ink high
    /// #03050C at the top. Still: no time, no texture, the same at every tier.
    public static func backdropColour(height: Double) -> Vec4 {
        let t: Double = height.isFinite ? min(max(height, 0), 1) : 0
        return mix(StarlightSurveyorsPalette.inkLow, StarlightSurveyorsPalette.inkHigh, t)
    }

    /// `point` in view coordinates 0 … 1 (x right, y down), or nil when it is not finite or behind the eye.
    public static func project(_ point: SIMD3<Double>, camera: StarlightSurveyorsViewCamera) -> SIMD2<Double>? {
        guard point.x.isFinite, point.y.isFinite, point.z.isFinite,
              let p = ScreenProjection.project(vec(point), viewProjection: camera.viewProjection,
                                               viewport: Vec2(1, 1))?.point,
              p.x.isFinite, p.y.isFinite else { return nil }
        return SIMD2(p.x, p.y)
    }

    // MARK: Orbit, ghosts and outlines (feature 544)

    /// The camera for `orbit` (clamped, see ``StarlightSurveyorsViewOrbit/clamped()``) and `aspect` (feature 544,
    /// T-R02G2504-002; FR-R02G2504-008; research R16): the authored frame turned by the orbit (``orbitFrame(_:)``),
    /// the authored field of view for the aspect, and the eye on the turned view axis at the larger of the authored
    /// distance (≈ 5.60) and the distance at which every corner of the authored box lies inside the view with
    /// ``fitMargin`` per side, so everything inside the box keeps a margin of at least 5 % at every orbit and aspect
    /// 0.4 … 2.5; every corner stays in front of the eye. The target is always the look-at point (the yaw pivot). Near
    /// half the nearest corner's depth (at least 0.001), far 2 past the larger of the farthest corner's depth + 1 and
    /// the orbit backdrop. At the authored orbit it is ``camera(aspect:)``, bit for bit. Presentation only;
    /// independent of the snapshot, the tier and the time.
    public static func camera(aspect: Double, orbit: StarlightSurveyorsViewOrbit) -> StarlightSurveyorsViewCamera {
        let o: StarlightSurveyorsViewOrbit = orbit.clamped()
        guard o.yaw != 0 || o.pitch != 0 else { return camera(aspect: aspect) }
        let a: Double = usableAspect(aspect)
        let fovY: Double = camera(aspect: a).fovY
        let frame: (target: SIMD3<Double>, back: SIMD3<Double>, up: SIMD3<Double>) = orbitFrame(o)
        let forward: SIMD3<Double> = frame.back * -1
        let right: SIMD3<Double> = unit(cross(forward, frame.up))
        let up: SIMD3<Double> = cross(right, forward)
        let tanHalf: Double = tan(fovY / 2)
        let limit: Double = 1 - 2 * fitMargin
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
        return StarlightSurveyorsViewCamera(eye: eyePoint, target: frame.target, fovY: fovY, aspect: a, near: near,
                                            far: far, view: view, projection: projection,
                                            viewProjection: projection * view)
    }

    /// The authored distance from the eye to the look-at point, |(0, −5.6, 0.2)| ≈ 5.60 (feature 544).
    static var authoredDistance: Double { length(eye - lookAt) }

    /// How far beyond the look-at point an orbit's backdrop stands along the view axis: ``backdropDistance`` − the
    /// authored distance (≈ 8.40; the authored backdrop's offset) (feature 544).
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

    /// The frame of `orbit` (clamped; feature 544): the look-at point, the unit direction from it back towards the eye
    /// and the unit up direction. The authored frame (back along (0, −5.6, 0.2), up ``viewBasis()``'s) is turned
    /// rigidly by −pitch about +x (so a positive pitch raises the eye; the frame never rolls), then by the yaw about
    /// +z; the look-at point is the pivot and stays put.
    static func orbitFrame(_ orbit: StarlightSurveyorsViewOrbit)
        -> (target: SIMD3<Double>, back: SIMD3<Double>, up: SIMD3<Double>) {
        let o: StarlightSurveyorsViewOrbit = orbit.clamped()
        let back0: SIMD3<Double> = unit(eye - lookAt)
        let up0: SIMD3<Double> = viewBasis().up
        let back1: SIMD3<Double> = pitched(back0, -o.pitch)
        let up1: SIMD3<Double> = pitched(up0, -o.pitch)
        return (target: lookAt, back: unit(yawed(back1, o.yaw)), up: unit(yawed(up1, o.yaw)))
    }

    /// The eye the meshes of `snapshot` are built for (feature 544): ``eye`` at the authored orbit, else the eye of
    /// the snapshot's orbit camera at aspect 1 (an orbit camera's eye moves only along its view axis with the aspect,
    /// so the far-first emission, the facing of lines and bands and the plate's hiding are the same for every aspect
    /// but in extreme cases).
    public static func drawnEye(_ snapshot: StarlightSurveyorsSceneSnapshot) -> SIMD3<Double> {
        guard !snapshot.orbit.isAuthored else { return eye }
        return camera(aspect: 1, orbit: snapshot.orbit).eye
    }

    /// The view axis the meshes are built for (feature 544): ``viewBasis()``'s forward at the authored orbit, else the
    /// orbit frame's forward (the unit direction from the eye to the look-at point).
    static func drawnForward(_ orbit: StarlightSurveyorsViewOrbit) -> SIMD3<Double> {
        guard !orbit.isAuthored else { return viewBasis().forward }
        return orbitFrame(orbit).back * -1
    }

    /// The backdrop of `snapshot`'s orbit (feature 544): its centre and half size (see ``orbitBackdrop(_:)``); at the
    /// authored orbit R02-G25-03's ``backdropCentre()`` and ``backdropHalf()``.
    public static func backdropFrame(_ snapshot: StarlightSurveyorsSceneSnapshot)
        -> (centre: SIMD3<Double>, half: SIMD2<Double>) {
        let frame: (centre: SIMD3<Double>, forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>,
                    half: SIMD2<Double>) = orbitBackdrop(snapshot.orbit)
        return (centre: frame.centre, half: frame.half)
    }

    /// The backdrop quad of `orbit` (feature 544): its centre, the view axis it is perpendicular to, its right and up
    /// directions and its half size. At the authored orbit R02-G25-03's (``backdropCentre()``, ``viewBasis()``,
    /// ``backdropHalf()``); otherwise centred ``orbitBackdropOffset`` beyond the look-at point on the orbit's view
    /// axis, with ``backdropHalf()`` scaled by the largest (eye distance + offset) / ``backdropDistance`` of the
    /// orbit's cameras at ``orbitBackdropAspects`` and by ``orbitBackdropSlack``, so it fills the view of every orbit
    /// camera.
    static func orbitBackdrop(_ orbit: StarlightSurveyorsViewOrbit)
        -> (centre: SIMD3<Double>, forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>,
            half: SIMD2<Double>) {
        guard !orbit.isAuthored else {
            let basis: (forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>) = viewBasis()
            return (centre: backdropCentre(), forward: basis.forward, right: basis.right, up: basis.up,
                    half: backdropHalf())
        }
        let frame: (target: SIMD3<Double>, back: SIMD3<Double>, up: SIMD3<Double>) = orbitFrame(orbit)
        let forward: SIMD3<Double> = frame.back * -1
        let right: SIMD3<Double> = unit(cross(forward, frame.up))
        let up: SIMD3<Double> = cross(right, forward)
        var scale: Double = 1
        for aspect in orbitBackdropAspects {
            let view: StarlightSurveyorsViewCamera = camera(aspect: aspect, orbit: orbit)
            scale = max(scale, (length(view.eye - view.target) + orbitBackdropOffset) / backdropDistance)
        }
        let half: SIMD2<Double> = backdropHalf() * (scale * orbitBackdropSlack)
        return (centre: frame.target + forward * orbitBackdropOffset, forward: forward, right: right, up: up,
                half: half)
    }

    /// The ring index of `axis`: 0 the outer ring (z), 1 the middle ring (y), 2 the inner ring (x).
    static func ringIndex(_ axis: StarlightSurveyorsAxis) -> Int {
        switch axis {
        case .z: return 0
        case .y: return 1
        case .x: return 2
        }
    }

    /// The preview the scene draws ghosts for (feature 544): the snapshot's preview when the kernel accepted at least
    /// one of its steps; nil otherwise (a refused preview draws nothing ghostly).
    static func drawnPreview(_ snapshot: Snapshot) -> StarlightSurveyorsPreview? {
        guard let preview = snapshot.preview, preview.accepted > 0 else { return nil }
        return preview
    }

    /// The plate points of the previewed designated stars (feature 544, research R17): for a preview with an accepted
    /// step, the pairs inside the viewport of the checkpoint it locks (when its accepted steps add a lock) or else of
    /// the next checkpoint at the previewed pose (the preview report's `preview`), each at the kernel's (u, v) on the
    /// plate rule, in pair order; empty without a preview, for a refused one or with every checkpoint locked.
    public static func previewStarPoints(_ snapshot: StarlightSurveyorsSceneSnapshot) -> [SIMD3<Double>] {
        guard let preview = drawnPreview(snapshot) else { return [] }
        var pairs: [Pair] = []
        if preview.locks.count > snapshot.locks.count, let locked = preview.report.checkpoints.last {
            pairs = locked.pairs
        } else if let next = preview.report.preview {
            pairs = next.pairs
        }
        var points: [SIMD3<Double>] = []
        for pair in pairs where pair.projected && pair.insideViewport {
            guard let u = pair.u, let v = pair.v else { continue }
            points.append(platePoint(u: u, v: v))
        }
        return points
    }

    /// Draws a camera-facing line `width` wide along the circle of `radius` in ring `ring`'s plane at `pose`
    /// (feature 544): `segments` quads, a_normal (−1, 0, 0) and (1, 0, 0) across, a_uv.y the angle 0 … 1 along the
    /// circle (so the lens-ring material dashes it 16 times).
    static func ringCircle(_ ring: Int, pose: StarlightSurveyorsPose, radius: Double, width: Double, code: Double,
                           segments: Int, _ parts: inout Parts) throws(MeshError) {
        let m: [[Double]] = ringRotation(ring, pose: pose)
        let n: Int = max(segments, 3)
        let left: SIMD3<Double> = SIMD3(-1, 0, 0)
        let right: SIMD3<Double> = SIMD3(1, 0, 0)
        for k in 0..<n {
            let t0: Double = Double(k) / Double(n)
            let t1: Double = Double(k + 1) / Double(n)
            let a: SIMD3<Double> = ringPoint(m, SIMD3(cos(2 * Double.pi * t0), sin(2 * Double.pi * t0), 0) * radius)
            let b: SIMD3<Double> = ringPoint(m, SIMD3(cos(2 * Double.pi * t1), sin(2 * Double.pi * t1), 0) * radius)
            let middle: SIMD3<Double> = (a + b) / 2
            let side: SIMD3<Double> = cross(b - a, parts.eye - middle)
            guard length(side) > 1e-12 else { continue }
            let across: SIMD3<Double> = unit(side) * (width / 2)
            try parts.quad([a - across, b - across, b + across, a + across], code: code, local: [t0, t1, t1, t0],
                           normals: [left, left, right, right], facing: parts.eye - middle)
        }
    }

    /// Draws ring `ring`'s outline (feature 544): two tick circles at its radius ± (tube + ``outlineGap``) at the
    /// snapshot's pose.
    static func ringOutline(_ ring: Int, _ layout: Layout, segments: Int, _ parts: inout Parts) throws(MeshError) {
        let r: Double = ringRadii[min(max(ring, 0), 2)]
        let off: Double = ringTube + outlineGap
        let c: Double = code(.tick, value: 1)
        try ringCircle(ring, pose: layout.snapshot.pose, radius: r - off, width: tickWidth, code: c,
                       segments: segments, &parts)
        try ringCircle(ring, pose: layout.snapshot.pose, radius: r + off, width: tickWidth, code: c,
                       segments: segments, &parts)
    }

    /// Draws the cues that belong right after the rings (feature 544): the grabbed ring's outline, the inspected
    /// gimbal's outline (once when it is the grabbed one) and, for a preview with an accepted step, the dashed ghost
    /// ring along the grabbed ring's centre circle at the previewed pose. Nothing without a grab or an inspected
    /// gimbal.
    static func drawRingCues(_ layout: Layout, into parts: inout Parts) throws(MeshError) {
        let snapshot: Snapshot = layout.snapshot
        let tier: StarlightSurveyorsTier = layout.tier ?? StarlightSurveyorsTier.of(0)
        let segments: Int = max(tier.ringSegments, 3)
        if let axis = snapshot.grabbed {
            let ring: Int = ringIndex(axis)
            try ringOutline(ring, layout, segments: segments, &parts)
            if let preview = drawnPreview(snapshot) {
                try ringCircle(ring, pose: preview.pose, radius: ringRadii[ring], width: lensLineWidth,
                               code: code(.lensRing), segments: segments, &parts)
            }
        }
        if case .gimbal(let axis) = snapshot.inspected, axis != snapshot.grabbed {
            try ringOutline(ringIndex(axis), layout, segments: segments, &parts)
        }
    }

    /// The drawn place and half size of star `star` for its inspection outline (feature 544): a designated star at a
    /// drawn pair's plate point inside the viewport, else its edge marker, else its tray marker, else its sky anchor
    /// (unless the plate hides it); a plain or bright star at its plate point; nil when the star is not drawn.
    static func starPlace(_ star: Int, _ layout: Layout) -> (centre: SIMD3<Double>, half: Double)? {
        let snapshot: Snapshot = layout.snapshot
        let level: StarlightSurveyorsLevel = snapshot.level
        guard level.stars.indices.contains(star) else { return nil }
        switch level.stars[star].kind {
        case .designated:
            for pair in layout.drawn where pair.star == star {
                if let p = layout.platePointInside(pair) { return (p, designatedHalf) }
            }
            for pair in layout.drawn where pair.star == star && pair.projected {
                if let rim = layout.rimPoint(pair) { return (rim.point, edgeHalf) }
            }
            if let slot = layout.trayStars.firstIndex(of: star) {
                return (SIMD3(rowStart + Double(slot) * trayStep, trayY, trayZ), trayHalf)
            }
            let p: SIMD3<Double> = anchor(level.stars[star])
            if isHiddenByPlate(p, half: anchorHalf, eye: drawnEye(snapshot)) { return nil }
            return (p, anchorHalf)
        case .bright:
            guard let position = snapshot.skyPosition(star: star) else { return nil }
            return (platePoint(u: position.u, v: position.v), haloHalf)
        case .plain:
            guard let position = snapshot.skyPosition(star: star) else { return nil }
            return (platePoint(u: position.u, v: position.v), plainHalf)
        }
    }

    /// Draws a hollow-pip ring of half `half` around `centre`, in the plate's orientation (feature 544).
    static func hollowRing(_ centre: SIMD3<Double>, half: Double, _ parts: inout Parts) throws(MeshError) {
        try parts.shapeQuad(centre: centre, u: flatU, v: flatV, half: SIMD2(half, half), code: code(.pipHollow),
                            local: 0)
    }

    /// Draws the cues that belong after the gauges (feature 544): the previewed designated stars as hollow tick
    /// circles of radius ``previewRing``, the previewed zoom segment outlined (a preview whose accepted steps change
    /// the zoom), and the inspected star, lens or checkpoint outlined by a hollow-pip ring ``outlineGap`` outside it.
    /// Nothing without a preview or an inspection.
    static func drawGaugeCues(_ layout: Layout, into parts: inout Parts) throws(MeshError) {
        let snapshot: Snapshot = layout.snapshot
        let level: StarlightSurveyorsLevel = snapshot.level
        let tickCode: Double = code(.tick, value: 1)
        let plane: SIMD3<Double> = SIMD3(0, -1, 0)
        for p in previewStarPoints(snapshot) {
            let c: SIMD3<Double> = SIMD3(p.x, starY, p.z)
            for k in 0..<previewSides {
                let a0: Double = 2 * Double.pi * Double(k) / Double(previewSides)
                let a1: Double = 2 * Double.pi * Double(k + 1) / Double(previewSides)
                try parts.line(from: c + SIMD3(cos(a0), 0, sin(a0)) * previewRing,
                               to: c + SIMD3(cos(a1), 0, sin(a1)) * previewRing, width: tickWidth, plane: plane,
                               code: tickCode)
            }
        }
        if let preview = drawnPreview(snapshot), preview.pose.zoom != snapshot.pose.zoom,
           let index = level.zooms.firstIndex(of: preview.pose.zoom) {
            let half: Double = (currentOuter - currentInner) / 2 + outlineGap
            try hollowRing(zoomCentre(index, snapshot), half: half, &parts)
        }
        guard let target = snapshot.inspected else { return }
        switch target {
        case .star(let star):
            guard let place = starPlace(star, layout) else { return }
            try hollowRing(place.centre, half: place.half + outlineGap, &parts)
        case .lens(let lens):
            guard level.lenses.indices.contains(lens) else { return }
            let half: Double = lensRadius(level.lenses[lens]) + lensLineWidth / 2 + outlineGap
            try hollowRing(lensCentre(level.lenses[lens]), half: half, &parts)
        case .checkpoint(let checkpoint):
            guard level.checkpoints.indices.contains(checkpoint) else { return }
            try hollowRing(pip(checkpoint, snapshot), half: pipSize(snapshot) / 2 + outlineGap, &parts)
        case .gimbal:
            return
        }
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

    /// The unit vector along `v` ((0, 0, 1) for a zero or non-finite vector).
    static func unit(_ v: SIMD3<Double>) -> SIMD3<Double> {
        let size: Double = length(v)
        return size > 0 && size.isFinite ? v / size : SIMD3(0, 0, 1)
    }

    /// The cross product a × b.
    static func cross(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
    }

    /// The dot product a · b.
    static func dot(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double { a.x * b.x + a.y * b.y + a.z * b.z }

    /// `v` as a `Vec3`.
    static func vec(_ v: SIMD3<Double>) -> Vec3 { Vec3(v.x, v.y, v.z) }

    /// The snapshot read once per mesh: the drawn and ghost pairs, held lenses, glare, gimbal brightness and the
    /// failure marks (see the header).
    struct Layout {
        /// The snapshot drawn.
        let snapshot: Snapshot
        /// The tier drawn (nil: tier-independent use; the decoration then uses `level-0`).
        let tier: StarlightSurveyorsTier?
        /// Whether the play is committed (stage won, failed or result).
        let committed: Bool
        /// Whether the commit won.
        let won: Bool
        /// The drawn pairs: the preview's while playing, every locked checkpoint's after a commit.
        let drawn: [Pair]
        /// The ghost pairs: the locked checkpoints' while playing.
        let ghosts: [Pair]
        /// Per lens, whether it is held (the kernel's verdict through the snapshot).
        let held: [Bool]
        /// The bright stars drawn with a glare cross: the preview's glare while playing, the failure's star after a
        /// failed glare commit.
        let glaring: Set<Int>
        /// Per ring (0 outer, 1 middle, 2 inner), its brightness: 1 turnable, 0.6 fixed.
        let ringValue: [Double]
        /// The designated stars of the drawn pairs not beyond the near depth, distinct, in pair order (the tray).
        let trayStars: [Int]
        /// The checkpoints whose constellation lines are drawn: the preview's while playing, every locked one after a
        /// commit.
        let lineCheckpoints: [Int]
        /// The lenses drawn broken (aperture and glare failures).
        let brokenLenses: Set<Int>
        /// The star whose tray marker is broken (depth failure).
        let brokenTrayStar: Int?
        /// The pair whose edge marker is broken (edge failure).
        let brokenEdge: (checkpoint: Int, star: Int)?
        /// The pair whose designated star is broken (aperture failure).
        let brokenAperture: (checkpoint: Int, star: Int)?
        /// The bright star whose glare cross is broken (glare failure).
        let brokenGlareStar: Int?
        /// The pip drawn broken (unfinished failure).
        let brokenPip: Int?
        /// The gap line of an aperture failure: from the star's plate point to the nearest point of its lens ring.
        let gapLine: (star: Int, from: SIMD3<Double>, to: SIMD3<Double>)?

        /// The layout of `snapshot` at `tier`.
        init(_ snapshot: Snapshot, tier: StarlightSurveyorsTier? = nil) {
            self.snapshot = snapshot
            self.tier = tier
            let level: StarlightSurveyorsLevel = snapshot.level
            let drawnPairs: [StarlightSurveyorsPairReport] = snapshot.drawnPairs
            committed = snapshot.isCommitted
            won = snapshot.isWon
            drawn = drawnPairs
            ghosts = snapshot.isCommitted ? [] : snapshot.ghostPairs
            var held: [Bool] = []
            for index in level.lenses.indices { held.append(snapshot.isHeld(lens: index)) }
            self.held = held
            var values: [Double] = []
            for ring in 0..<3 {
                values.append(level.turnable.contains(StarlightSurveyorsSceneGeometry.ringAxis(ring)) ? 1
                    : StarlightSurveyorsSceneGeometry.fixedValue)
            }
            ringValue = values
            var tray: [Int] = []
            for pair in drawnPairs where !pair.projected && !tray.contains(pair.star) { tray.append(pair.star) }
            trayStars = tray
            var lines: [Int] = []
            if snapshot.isCommitted {
                for report in snapshot.report.checkpoints { lines.append(report.checkpoint) }
            } else if let preview = snapshot.report.preview {
                lines.append(preview.checkpoint)
            }
            lineCheckpoints = lines
            var glaring: Set<Int> = []
            if !snapshot.isCommitted, let preview = snapshot.report.preview {
                for glare in preview.glare { glaring.insert(glare.star) }
            }
            var brokenLenses: Set<Int> = []
            var tray0: Int?
            var edge: (checkpoint: Int, star: Int)?
            var aperture: (checkpoint: Int, star: Int)?
            var glareStar: Int?
            var pip: Int?
            var gap: (star: Int, from: SIMD3<Double>, to: SIMD3<Double>)?
            let marks: Bool = snapshot.failure != nil && (snapshot.stage == .failed || snapshot.stage == .result)
            if marks, let failure = snapshot.failure {
                switch failure {
                case let .depth(_, star, _, _):
                    tray0 = star
                case let .edge(checkpoint, star, _, _):
                    edge = (checkpoint, star)
                case let .aperture(checkpoint, star, lens, _, _):
                    aperture = (checkpoint, star)
                    brokenLenses.insert(lens)
                    for pair in drawnPairs where pair.checkpoint == checkpoint && pair.star == star {
                        guard let u = pair.u, let v = pair.v, level.lenses.indices.contains(lens) else { continue }
                        let p: SIMD3<Double> = StarlightSurveyorsSceneGeometry.platePoint(u: u, v: v)
                        let from: SIMD3<Double> = SIMD3(p.x, StarlightSurveyorsSceneGeometry.lineY, p.z)
                        let c: SIMD3<Double> = StarlightSurveyorsSceneGeometry.lensCentre(level.lenses[lens])
                        let r: Double = StarlightSurveyorsSceneGeometry.lensRadius(level.lenses[lens])
                        var d: SIMD3<Double> = SIMD3(from.x - c.x, 0, from.z - c.z)
                        let size: Double = StarlightSurveyorsSceneGeometry.length(d)
                        d = size > 0 ? d / size : SIMD3(1, 0, 0)
                        let to: SIMD3<Double> = SIMD3(c.x + d.x * r, StarlightSurveyorsSceneGeometry.lineY,
                                                      c.z + d.z * r)
                        gap = (star, from, to)
                        break
                    }
                case let .glare(_, star, lens, _, _):
                    glareStar = star
                    glaring.insert(star)
                    brokenLenses.insert(lens)
                case let .unfinished(_, locked, _):
                    pip = locked
                }
            }
            self.glaring = glaring
            self.brokenLenses = brokenLenses
            brokenTrayStar = tray0
            brokenEdge = edge
            brokenAperture = aperture
            brokenGlareStar = glareStar
            brokenPip = pip
            gapLine = gap
        }

        /// The pair reports of `checkpoint`: a locked checkpoint's from the report, the preview's while it is the
        /// preview; empty otherwise.
        func pairs(checkpoint: Int) -> [Pair] {
            for report in snapshot.report.checkpoints where report.checkpoint == checkpoint { return report.pairs }
            if let preview = snapshot.report.preview, preview.checkpoint == checkpoint { return preview.pairs }
            return []
        }

        /// The plate point of a pair inside the viewport (the kernel's u, v), else nil.
        func platePointInside(_ pair: Pair) -> SIMD3<Double>? {
            guard pair.projected, pair.insideViewport, let u = pair.u, let v = pair.v else { return nil }
            return StarlightSurveyorsSceneGeometry.platePoint(u: u, v: v)
        }

        /// The rim point of a projected pair outside the viewport and the outward direction of its edge (radians from
        /// the camera's right): (±1, clamp(v, −1, 1)) for right or left, (clamp(u, −1, 1), ±1) for top or bottom of
        /// the kernel's u, v and edge (a clamp of the kernel's values, never a projection).
        func rimPoint(_ pair: Pair) -> (point: SIMD3<Double>, angle: Double)? {
            guard pair.projected, let edge = pair.edge, let u = pair.u, let v = pair.v else { return nil }
            let cu: Double = min(max(StarlightSurveyorsSceneGeometry.value(u), -1), 1)
            let cv: Double = min(max(StarlightSurveyorsSceneGeometry.value(v), -1), 1)
            switch edge {
            case .right: return (StarlightSurveyorsSceneGeometry.plate(1, cv), 0)
            case .left: return (StarlightSurveyorsSceneGeometry.plate(-1, cv), Double.pi)
            case .top: return (StarlightSurveyorsSceneGeometry.plate(cu, 1), Double.pi / 2)
            case .bottom: return (StarlightSurveyorsSceneGeometry.plate(cu, -1), -Double.pi / 2)
            }
        }

        /// Where a drawn pair's ray tube ends: its plate point inside the viewport, its rim point outside it; nil for a
        /// pair not beyond the near depth (no tube).
        func tubeEnd(_ pair: Pair) -> SIMD3<Double>? {
            guard pair.projected else { return nil }
            if let p = platePointInside(pair) { return p }
            return rimPoint(pair)?.point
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

        /// Emits the group into `parts` (see the type's documentation; far and back as seen from `parts.eye` along
        /// `parts.forward`, the authored eye and view axis at the authored orbit), each triangle wound
        /// counter-clockwise seen from the side its mean normal points to.
        func emit(into parts: inout Parts) throws(MeshError) {
            typealias G = StarlightSurveyorsSceneGeometry
            let forward: SIMD3<Double> = parts.forward
            let seen: SIMD3<Double> = parts.eye
            var keyed: [(index: Int, back: Bool, depth: Double)] = []
            for (index, t) in triangles.enumerated() {
                let outward: SIMD3<Double> = vertices[t.x].n + vertices[t.y].n + vertices[t.z].n
                let middle: SIMD3<Double> = (vertices[t.x].p + vertices[t.y].p + vertices[t.z].p) / 3
                let back: Bool = G.dot(outward, seen - middle) <= 0
                keyed.append((index, back, G.dot(middle - seen, forward)))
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
        /// The eye the mesh is built for (feature 544): the authored eye, or the drawn eye of an orbit.
        var eye: SIMD3<Double> = StarlightSurveyorsSceneGeometry.eye
        /// The view axis the mesh is built for (feature 544): the authored one, or the orbit's.
        var forward: SIMD3<Double> = StarlightSurveyorsSceneGeometry.viewBasis().forward

        /// Empty parts built for the authored eye.
        init() {}

        /// Empty parts built for `snapshot`'s drawn eye and view axis (feature 544; the authored ones at the authored
        /// orbit).
        init(_ snapshot: StarlightSurveyorsSceneSnapshot) {
            eye = StarlightSurveyorsSceneGeometry.drawnEye(snapshot)
            forward = StarlightSurveyorsSceneGeometry.drawnForward(snapshot.orbit)
        }
        /// The side instrument flats and lines face: toward the camera (−y).
        static let toward: SIMD3<Double> = SIMD3(0, -1, 0)
        /// The zero vector.
        static let zero: SIMD3<Double> = SIMD3(0, 0, 0)
        /// The quad-local corners of a flat, in order.
        static let local: [SIMD3<Double>] = [SIMD3(-1, -1, 0), SIMD3(1, -1, 0), SIMD3(1, 1, 0), SIMD3(-1, 1, 0)]

        /// Adds (or welds) a vertex at `p` with a_normal `slot` and uv (`code`, `local`); its fallback colour is
        /// `colour` (default the decoded material's palette colour, the broken colour when broken).
        mutating func vertex(_ p: SIMD3<Double>, slot: SIMD3<Double>, code: Double, local: Double,
                             colour: Vec4? = nil) throws(MeshError) -> UInt32 {
            typealias G = StarlightSurveyorsSceneGeometry
            let id: UInt32 = try builder.vertex(G.vec(p), normal: G.vec(slot), uv: Vec2(code, local))
            if Int(id) == colours.count {
                let decoded = StarlightSurveyorsMaterial.decode(code)
                let palette: Vec4 = decoded.broken ? StarlightSurveyorsPalette.broken
                    : decoded.material.colour(value: decoded.value)
                let tint: Vec4 = colour ?? palette
                colours.append(Vec4(min(max(tint.x, 0), 1), min(max(tint.y, 0), 1), min(max(tint.z, 0), 1), 1))
            }
            return id
        }

        /// Adds the triangle wound counter-clockwise seen from the side `facing` points to; degenerate triangles are
        /// skipped.
        mutating func triangle(_ ids: (UInt32, UInt32, UInt32), _ pa: SIMD3<Double>, _ pb: SIMD3<Double>,
                               _ pc: SIMD3<Double>, facing: SIMD3<Double>) throws(MeshError) {
            if ids.0 == ids.1 || ids.1 == ids.2 || ids.0 == ids.2 { return }
            let n: SIMD3<Double> = StarlightSurveyorsSceneGeometry.cross(pb - pa, pc - pa)
            let side: Double = StarlightSurveyorsSceneGeometry.dot(n, facing)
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
        /// at ±half, a_normal (±1, ±1, 0) the quad-local coordinate, a_uv.y `local`.
        mutating func shapeQuad(centre: SIMD3<Double>, u: SIMD3<Double>, v: SIMD3<Double>, half: SIMD2<Double>,
                                code: Double, local: Double) throws(MeshError) {
            let a: SIMD3<Double> = u * half.x
            let b: SIMD3<Double> = v * half.y
            try quad([centre - a - b, centre + a - b, centre + a + b, centre - a + b], code: code,
                     local: [local, local, local, local], normals: Parts.local,
                     facing: StarlightSurveyorsSceneGeometry.cross(u, v))
        }

        /// A plate facing the camera: a quad spanning exactly x `left` … `right` and z `low` … `high` in the plane
        /// `y`, a_normal (±1, ±1, 0) at its corners, a_uv.y 0.
        mutating func plate(left: Double, right: Double, low: Double, high: Double, y: Double,
                            code: Double) throws(MeshError) {
            try quad([SIMD3(left, y, low), SIMD3(right, y, low), SIMD3(right, y, high), SIMD3(left, y, high)],
                     code: code, local: [0, 0, 0, 0], normals: Parts.local)
        }

        /// A line from `from` to `to`, `width` wide, in the plane with unit normal `plane` (turned toward the eye):
        /// a_normal (−1, 0, 0) on one long edge and (1, 0, 0) on the other, a_uv.y 0 … 1 along it. A zero-length line
        /// draws nothing.
        mutating func line(from a: SIMD3<Double>, to b: SIMD3<Double>, width: Double, plane: SIMD3<Double>,
                           code: Double) throws(MeshError) {
            typealias G = StarlightSurveyorsSceneGeometry
            let d: SIMD3<Double> = b - a
            guard G.length(d) > 1e-12 else { return }
            let side: SIMD3<Double> = G.cross(d, plane)
            guard G.length(side) > 1e-12 else { return }
            let across: SIMD3<Double> = G.unit(side) * (width / 2)
            let left: SIMD3<Double> = SIMD3(-1, 0, 0)
            let right: SIMD3<Double> = SIMD3(1, 0, 0)
            let middle: SIMD3<Double> = (a + b) / 2
            let facing: SIMD3<Double> = G.dot(plane, eye - middle) >= 0 ? plane : plane * -1
            try quad([a - across, b - across, b + across, a + across], code: code, local: [0, 1, 1, 0],
                     normals: [left, right, right, left], facing: facing)
        }

        /// A glow annulus facing the camera (plane x–z): `sides` sides at `centre` from `inner` (a_uv.y inner / outer)
        /// to `outer` (a_uv.y 1); a_uv.x `factor`, a_normal the kind's slot colour.
        mutating func glowAnnulus(centre c: SIMD3<Double>, inner: Double, outer: Double, sides: Int, factor: Double,
                                  kind: StarlightSurveyorsGlowKind) throws(MeshError) {
            let n: Int = max(sides, 3)
            let colour: Vec4 = kind.colour
            let slot: SIMD3<Double> = kind.slot
            let radial: Double = outer > 0 ? min(max(inner / outer, 0), 1) : 0
            for k in 0..<n {
                let a0: Double = 2 * Double.pi * Double(k) / Double(n)
                let a1: Double = 2 * Double.pi * Double(k + 1) / Double(n)
                let e0: SIMD3<Double> = SIMD3(cos(a0), 0, sin(a0))
                let e1: SIMD3<Double> = SIMD3(cos(a1), 0, sin(a1))
                try quad([c + e0 * inner, c + e1 * inner, c + e1 * outer, c + e0 * outer],
                         code: factor, local: [radial, radial, 1, 1], colours: [colour, colour, colour, colour],
                         normals: [slot, slot, slot, slot])
            }
        }

        /// A glow band along a ring of `radius` around `centre` (plane x–z): `sides` sides, from `radius` − `half`
        /// (a_uv.y 1) through the centre line (a_uv.y 0) to `radius` + `half` (a_uv.y 1); a_uv.x `factor`.
        mutating func glowRing(centre c: SIMD3<Double>, radius: Double, half: Double, sides: Int, factor: Double,
                               kind: StarlightSurveyorsGlowKind) throws(MeshError) {
            let n: Int = max(sides, 3)
            let colour: Vec4 = kind.colour
            let slot: SIMD3<Double> = kind.slot
            let tints: [Vec4] = [colour, colour, colour, colour]
            let slots: [SIMD3<Double>] = [slot, slot, slot, slot]
            let inner: Double = max(radius - half, 0)
            let outer: Double = radius + half
            for k in 0..<n {
                let a0: Double = 2 * Double.pi * Double(k) / Double(n)
                let a1: Double = 2 * Double.pi * Double(k + 1) / Double(n)
                let e0: SIMD3<Double> = SIMD3(cos(a0), 0, sin(a0))
                let e1: SIMD3<Double> = SIMD3(cos(a1), 0, sin(a1))
                try quad([c + e0 * inner, c + e1 * inner, c + e1 * radius, c + e0 * radius], code: factor,
                         local: [1, 1, 0, 0], colours: tints, normals: slots)
                try quad([c + e0 * radius, c + e1 * radius, c + e1 * outer, c + e0 * outer], code: factor,
                         local: [0, 0, 1, 1], colours: tints, normals: slots)
            }
        }

        /// A glow band along `from` … `to` facing the eye: two quads from the centre line (a_uv.y 0) out to `half` on
        /// each side (a_uv.y 1); a_uv.x `factor`, a_normal the kind's slot colour.
        mutating func glowStrip(from a: SIMD3<Double>, to b: SIMD3<Double>, half: Double, factor: Double,
                                kind: StarlightSurveyorsGlowKind) throws(MeshError) {
            typealias G = StarlightSurveyorsSceneGeometry
            let d: SIMD3<Double> = b - a
            guard G.length(d) > 1e-12 else { return }
            let side: SIMD3<Double> = G.cross(d, eye - (a + b) / 2)
            guard G.length(side) > 1e-12 else { return }
            let across: SIMD3<Double> = G.unit(side) * half
            let colour: Vec4 = kind.colour
            let slot: SIMD3<Double> = kind.slot
            let tints: [Vec4] = [colour, colour, colour, colour]
            let slots: [SIMD3<Double>] = [slot, slot, slot, slot]
            let facing: SIMD3<Double> = eye - (a + b) / 2
            try quad([a - across, b - across, b, a], code: factor, local: [1, 1, 0, 0], colours: tints,
                     normals: slots, facing: facing)
            try quad([a, b, b + across, a + across], code: factor, local: [0, 0, 1, 1], colours: tints,
                     normals: slots, facing: facing)
        }

        /// The coloured mesh built so far.
        func built() -> StarlightSurveyorsColouredMesh {
            StarlightSurveyorsColouredMesh(mesh: builder.build(), colours: colours)
        }
    }
}
