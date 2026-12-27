# Contract: R03-G23-05 — Aurora Geode shaders and lit drawing

Files: `AuroraGeodeShaders.swift`, `AuroraGeodeLitDrawing.swift` and the simulator suites (agent D). **Implemented** in
`49c58d839` and compiled for iOS 27.2 (2026-12-27). Shading formulas have one owner, `AuroraGeodeShading`; constants
reach GLSL through `GLSLLiteral`. Form:
one fragment text with `#define AG_PROGRAM`, as in R03-G19-05. Look values, states and the beat are uniforms, so nothing
recompiles during play. The source defines only `ag_` functions and `AG_` constants.

## Programs and uniform vectors

Counted by hand without `u_mvp`; the light and eye take 7 vectors where they are used. Limit 32; the test counts.

| # | Program | Kinds | Uniforms beside light and eye | Vectors |
|---|---|---|---|---|
| 0 | lamp | ground, lattice | `u_bed` (albedo, core, kind, 0) | 8 |
| 1 | slab | crystal | `u_tint`, `u_facets[2]`, `u_lights[2]`, `u_exits[6]`, `u_weights`, `u_palette[4]`, `u_trace[2]` | 25 |
| 2 | pane | panes | `u_crystal` (rgb, coded), `u_film` | 9 |
| 3 | source | source | `u_home` (built x, z, drawn x, z), `u_light`, `u_level` (level, number, coded, 0) | 10 |
| 4 | fan | fan | `u_home`, `u_turn` (cos, sin, growth, coded), `u_full` (three lengths, aim), `u_palette[4]`, `u_level` | at most 15 (measured 9) |
| 5 | sign | target, marks | `u_lanes[8]`, `u_palette[3]`, `u_level` (sign, badge, mode, named lane), `u_step` (r, g, lift, coded) | 20 |
| 6 | verdict | verdict | `u_centre` (x, z, kind, scale), `u_light`, `u_level` | at most 10 (measured 4) |
| 7 | curtain | curtains (translucent) | `u_lanes[8]`, `u_palette[4]`, `u_levels`, `u_alpha`, `u_bars`, `u_beat` | 16 |
| 8 | backdrop | — | shared radial frame | 5 |

**Sources.** `u_lanes`, `u_facets` and `u_home` are `lanes`, `facets` and `homes` of `AuroraGeodeStateUniforms`;
`u_lights`, `u_exits` and `u_weights` are the rows of `paths`; `u_turn` is the light's pose, `u_full` its row of
`rods` (the aim is the built one: the vertex stage turns the ray afterwards); r and g of `u_step` are `shares`, which
program 7 takes in `u_levels`; `u_centre` is the verdict's x, z, kind and share. The numbers of the scene compiler are
internal to `AuroraGeodeScene`, so the GLSL writer reads them from `AuroraGeodeShading`, never from the compiler.

Program 7 reads neither eye nor light. `u_facets` holds the eight distances by compass index, 1,000 for an absent facet;
the normals are the compass and stand as a GLSL constant array. `u_exits` packs two exits (x, z) per vector for the 12
paths i = 3 · light + band; `u_weights` holds one weight per light, 0 for an absent light. The weight multiplies t
before the largest is taken. This works because all paths of a changed light share one weight and only one fan per light
is drawn.

## Vertex stages

`LitProgramUniforms.vertex` for programs 0, 1 and 2; `RadialBackdropFrame` for 8. Three stages of the game, each the
twin of `AuroraGeodeShading.moved`; an uncoded part and a resting part skip the branch where nothing moves.

| Stage | Motion |
|---|---|
| source (3) | code 0: moved by drawn − built place. Code 1 + j: about the pip's own centre (x, 0.95 + 0.10 j, z) scaled by 1.25 and set to dot j |
| fan (4) | rods: the distance along the ray from the light's centre is mapped to 0.28 … now, then the ray is turned. Marks move with their rod's middle and keep their orientation. Beads scale by growth about the exit |
| lanes (5, 7) and verdict (6) | marks: + 0.40 in y, scaled by their weight about their centre. Badges and curtains do not move. Frame − 0.10 in y (R1), plate + 0.19 in y and 1.6 in x and z (R6), both scaled about their centre by the verdict's share. The ring stays; its share is in the luminance of `u_level` |

`now` = 0.45 + (full − 0.45) · growth. The varyings are those of the shared stage: normal, to-viewer, uv, world. For
rods `v_world` carries the unshortened share in an extra varying, so that a ray keeps its colours while it draws in.

## Fragment rules

- **Bed**: normal (0, 1, 0) where world y ≥ 0.0999, else the horizontal direction, (0, 1, 0) on the axis.
- **Slab**: loops of 8 facets and 12 paths with constant bounds; the first largest trace wins, so ties have an order.
- **Codes**: `vc_vertexCode(v_uv.x, 64)`; a code past its runs takes the part's dimmest class.
- **Order at the end**: `vc_fitLuminance`, `vc_srgbEncode`; for curtains then rgb · α and α.
- **Stray gaps** give α 0 and rgb 0; no `discard`, so the depth and blend path is the same for every fragment.

## Lit drawing

```swift
/// Draws one level lit; the flat drawing of R03-G23-04 is its fallback.
@MainActor
public final class AuroraGeodeLitDrawing: LitPartRenderScene {
    /// Why parts were drawn without codes; lists every failing part.
    public private(set) var codeReason: String?
    /// Why the last request kept the previous picture.
    public private(set) var sceneReason: String?
    /// Throws what the scene cache throws for the first snapshot; a later refusal sets `sceneReason`.
    public init(level: AuroraGeodeLevel, setting: AuroraGeodeSetting, look: AuroraGeodeLook,
                palette: AuroraGeodePalette, variety: AuroraGeodeVariety,
                reduceFlashing: Bool = false) throws(AuroraGeodeSceneError)
    /// Cuts to `setting`.
    public func update(setting: AuroraGeodeSetting)
    /// Shows frame `frame` of the step between an older and a newer setting.
    public func setStep(from: AuroraGeodeSetting, to: AuroraGeodeSetting, frame: Int, length: Int? = nil, undo: Bool)
    /// Another tier takes its snapshots again and keeps the frame.
    public func setLook(_ look: AuroraGeodeLook)
    /// The frame index of the beat.
    public func setBeat(_ frameIndex: Int)
    /// nil: the level camera (R3).
    public func setCamera(_ camera: OrbitCamera?)
    /// Whether ring, frame or plate is drawn.
    public func setShowsVerdict(_ on: Bool)
    /// Cuts steps and holds the beat at 0.
    public func setReduceMotion(_ on: Bool)
    /// The shared flash rule of the glow.
    public func setReduceFlashing(_ on: Bool)
    /// Releases every GPU object.
    public func releaseGPU()
    /// The shared lifecycle, without its internal key type.
    public var litLifecycle: any LitLifecycleControl<AuroraGeodeGeometryDrawing> { get }
    /// The resting snapshot, or the one a step is going to.
    public var litContent: AuroraGeodeSceneSnapshot? { get }
    /// The flat drawing of `litContent`.
    public func unlitDrawing() -> AuroraGeodeGeometryDrawing?
    /// One lit frame.
    public func drawLit(_ context: RenderContext, content: AuroraGeodeSceneSnapshot) throws
    /// The drawing of the same inputs, glow wrapped.
    public static func effectScene(level: AuroraGeodeLevel, setting: AuroraGeodeSetting, look: AuroraGeodeLook,
                                   palette: AuroraGeodePalette, variety: AuroraGeodeVariety,
                                   reduceFlashing: Bool) throws(AuroraGeodeSceneError) -> EffectScene
}
extension AuroraGeodeLitDrawing: GlowLitScene {
    /// The look's own glow.
    public static func glow(of look: AuroraGeodeLook) -> GlowSetting?
}
```

`from` and `to` are the older and the newer setting whichever way the step runs; `undo` runs the frames backward, so a
cut draws `to`, or `from` with `undo`. `length` nil takes `stepLength`; 1 … 19 cuts. The still tests set the authored
camera of the scene compiler; play, steps and safety draws leave it nil. The backdrop is centred on the camera's target.
`setLook` during a step takes both snapshots at the new detail row and keeps the frame. The key type is internal;
`translucentClasses = [7]`. Test seams (state, draw count, vector counts, parts to hide, `useSnapshotForTesting(_:)`,
`refusedCodesForTesting: AuroraGeodeDrawKind?`; setup and build failures through the shared `failSetupForTesting` and
`failAfterBuildsForTesting`) stand under `#if DEBUG || VISUALCORE_AUTOMATION`.

**Draw order**: backdrop, ground, crystal, panes, lattice, target, sources, fans, marks, verdict, curtains. At most 17
draws: 5 fixed parts, 4 sources, 4 fans, marks, verdict, curtains and the backdrop. The bead of a changed light is part
of its fan.

**Fallback**: any failure of a program, a buffer or the scene draws `AuroraGeodeGeometryDrawing` of the resting
snapshot, or of the one a step was going to (opaque, no step), and sets the reason. That drawing keeps its own authored
camera, up to 4.4 px beside the level camera at 1,024 px. A failed curtain coding draws the curtains opaque at 0.22
without bars.

## Parity grids (64 × 64, 24 grids, within 2/255)

19 surface cases on `ParityScene` with the palette of the level fixture rotated through the five: bed, bare slab, slab
under a band, pane, pin, dark badge, matched badge, light, dot, rod, sign, bead, matched curtain, stray bar, stray gap,
dark mark, ring, frame, plate; then the backdrop in 5 palettes. x sweeps the normal (or the height share, path distance
or arc share where the class has one), y the view direction or beat. Composites: one and two curtains over 8 grey steps
0 … 0.5, drawn by the real translucent class. Moved vertices: every vertex of source, fan, marks and verdict of ag-021's
second edit at frames 0, 4, 11, 18 and 22 projects within 0.5 px of the twin at 1,024 px.

## Simulator checks

| Check | Scene | Expected (M where a number is not a limit) |
|---|---|---|
| glow band, 1,024 px, tier 0 | five targets | at least 0.02; model 0.0333, 0.0303, 0.0280, 0.0281, 0.0263 in level order |
| the same at tier 3 | five targets | below 0.005 |
| far backdrop | five targets | below 0.05; model at most 0.0174 |
| dots | ag-081 | 1, 2, 3 regions of at least 9 px; model 37 … 42 |
| bed | five targets | nearest and farthest pixel within 2/255; model at most 1.85 over the whole top |
| readable | ag-021, ag-061, ag-081 targets; ag-001, ag-082 starts | model least 4.15, 4.05, 4.33; dark 2.87; 3.93 |
| step | ag-021 edit 2, N 22, frames 4, 11, 18 | forward and undo byte-equal |
| alternation | ag-021 edit 2, N 20, 180 frames from the 21 drawn, 128 px | at most 3 flashes in any 60; largest change at least 0.1; model 2 and 0.138 |
| beat | ag-021 target, 224 frames, 128 px | 0 flashes; model change 0.017 |
| red share | both sequences | below 0.80 where luminance is at least 0.01; model 0.59 |
| Reduce Flashing | ag-021 target | 0.3 … 0.7 of the band's gain |

`signsAreReadable` draws each scene twice, before the glow, with shimmer and rhythm 0, with and without the target part,
and reads both frames at the projected sample points of every badge (nine; 64 on a triangle, R12). A point whose colour
does not change is hidden
and counts as 1 : 1; the mean is compared. The probe line `badge-contrast` holds every badge.

## GLSL function list

`ag_bed`, `ag_trace`, `ag_slab`, `ag_pane`, `ag_dark`, `ag_digit` (one lane digit from a packed float), `ag_weight`,
`ag_alpha`, `ag_curtain`, `ag_moveSource`, `ag_moveFan`, `ag_moveLane`, `ag_backdrop`. Everything else is `vc_`:
`vc_litBase`, `vc_litSpecular`, `vc_capLuminance`, `vc_litLamp`, `vc_litLevelled`, `vc_glassTint`, `vc_glassColour`,
`vc_glassFilmFlat`, `vc_travellingGain`, `vc_radialGradient`, `vc_vertexCode`, `vc_fitLuminance`, `vc_srgbEncode`.
