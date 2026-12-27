# Feature Specification: R03-G22-04 — Moire Observatory: procedural geometry scene compiler

**Feature Branch**: `r03-g22-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Implemented (2026-12-26)

**Ledger gate**: R03-G22-04 (migration ledger, game feature of experience R03-G22) · FR-R03G2204-###, SC-R03G2204-###,
T-R03G2204-###

**Input**: the archived R03-G22-04 `/speckit-specify` prompt (round3.md line 23771) with the canonical overrides of
the invocation. Feature contract: "Generate all mesh geometry in code with bounded vertices, manifold rules and
context ownership." Product intent: "Rotate layered lattices until interference reveals hidden constellation points."
Hero art: "shimmering 3D grid volumes and projected moiré fringes; Analytic oscillators, Fourier curve meshes,
interference heightfields and emissive color." Math foundation: "u(t)=Σ A_i sin(ω_i t+φ_i) and 3D path sampling;
quantize ω_i ratios and phases." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment
collision."

**The rules this scene shows** (R03-G22-01, committed): a level is a sky of W × H integer points (each side 2 … 12)
under n = 2 … 4 line gratings, called layers. Layer k has a period p of 2 … 6, a rotation r of 0 … 7 on the ring of
normals (1, 0) (2, 1) (1, 1) (1, 2) (0, 1) (−1, 2) (−1, 1) (−2, 1), and an offset o of 0 … p − 1. It lights the point
(x, y) exactly when a·x + b·y + o is a multiple of p, with (a, b) the normal of r. A star is a point that every layer
lights; a stray is a star that is not a target. The level also fixes 1 … 8 targets, 0 … 8 forbidden points, a stray
allowance of 0 … 8, the locked layers (at most n − 1) and an edit budget of 1 … 40. The puzzle state is a
`MoireSetting`: one rotation and one offset per layer. The judgement reports the first failure in the order missing
target, forbidden star, too many strays; otherwise the sky is solved. Nothing in the rules moves with time.

**Source provenance**: the archived specify prompt of R03-G22-04 (`python3 scripts/planning_index.py prompt --feature
R03-G22-04 --stage specify --override`); the R03-G22 design in `docs/archive/planning/rounds/round3.md` (heading at
line 23468; renderer: "The renderer consumes immutable snapshots and interpolates between previous and current tick";
GLES3 pipeline: "Rebuild resources after EGL context loss from CPU scene descriptor");
`docs/catalog/experience-catalog.json` (R03-G22, family "Wave mathematics", premium, code at line 14377, design
`geometry` "parallel-transport ribbons, interference color and normal-based emission"); R03-G22-01 (level, sky, play,
puzzle), R03-G22-02 (solver, board rule, replay) and R03-G22-03 (compiler and the stored 100-level curriculum
`MoireObservatoryCurriculum.json`, file SHA-256 `b64e96b9…`, catalog digest `ab7c5836…`); the scene compilers of Phase
Garden (R03-G21-04) and Time-Lock Labyrinth (R03-G20-04) with their reconcile amendments of 2026-12-26 as the pattern;
the mesh kit of R04-F04 with `docs/architecture/geometry-audit-round4.md`. Facts were read at commits `6c204780b` …
`8aefab10f`. Every count below was drafted at specify and computed again by the plan's independent Python model (§Model
predictions); the figures that differed were replaced (plan rulings R3 … R5, research §2). None is a Swift result.

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).** This feature adds targets to `Packages/ExperiencesRound03` for
  experience R03-G22 only. It adds no app target, bundle identifier, XcodeGen scheme or store listing, and no
  presenter, registration, `project.yml` link or `xcodegen generate`. Moire Observatory becomes a registered candidate
  at R03-G22-10 and is integrated at X-R03-G22. The experience is premium; the shared purchase controller decides
  access and nothing here touches it. No advertising of any kind. The source's price, "no IAP" and device-campaign
  text is ignored.
- **The family template is read through the committed rules.** The catalog describes this game with the wave family's
  shared text: a curve that visits waypoints in order, harmonics to tune, parallel-transport ribbons. R03-G22-01
  replaced the curve by straight integer gratings and recorded why; R03-G22-02 recorded that "held for 8 fixed ticks"
  and the swept collision have no counterpart. So this scene has no curve, ribbon, waypoint order or clock. Its "3D
  grid volume" is the stack of gratings, and its "interference heightfield" is a field of posts whose height counts
  the layers that light each point.
- **No new renderer and no GL context in the compiler.** The scene compiler is pure CPU code. Geometry is drawn
  through the existing OpenGL ES → ANGLE → Metal path. This gate draws with the shared Lambert part drawing only, to
  prove the geometry. Shimmer, projected fringes, interference colour, emission and the motion between two settings
  belong to R03-G22-05 and later. So does the curriculum's variety record (`fringeGlow`, `shimmer`, `driftPace`,
  outside every digest), which the scene compiler does not read.
- **Device-only items:** none in this gate; frame time and memory on D1–D3 belong to the device campaign after
  ImplementationLock-100. **Owner-only items:** none.
- **Prior completions (traceability):**
  - R03-G22-01 (pass): `MoireObservatoryLevel` (MoireObservatoryLevel.swift:177), `MoirePoint` (:90), `MoireSetting`
    (:119; `line` :133), `MoireDialEdit` (:156); `MoireObservatorySky` (MoireObservatorySky.swift:105) with `normals`
    (:112), `lit` (:131), `stars` (:146), `readout` (:167), `judge` (:180), `physicalJudge` (:189), `moves` (:199),
    `applied` (:219), `readoutHash` (:314) and the colour-free `describe` functions (:360, :390); `MoireReadout` (:83)
    and `MoireJudgement` (:49).
  - R03-G22-02 (pass): `MoireObservatoryPuzzle.isBoard` (MoireObservatorySolver.swift:293), the solver (:173) and
    `MoireObservatoryReplay.verify` (MoireObservatoryReplay.swift:100). A witness is a list of `MoireDialEdit`s, so a
    replay is a list of settings.
  - R03-G22-03 (implemented; close pending, the ledger says `pending` at this draft):
    `MoireObservatoryCurriculum.load()` (MoireObservatoryCurriculum.swift:488) with 100 entries, each with `level`,
    `target` and `moves`. This gate is recorded only after R03-G22-03 is.

## Lessons applied up front

Taken from R03-G20-04 and R03-G21-04 (both reconciled 2026-12-26) and the scene gates before them:

- **Contract compile first.** Before any agent drafts, the lead compiles the contract's declarations with trivial
  bodies, the fixture names and the probe helpers in a scratch copy, and freezes the names that compiled. R03-G21-04's
  first probe builds failed on fixture names that did not exist (its A31).
- **Mesh digests are debug values.** The optimiser changes last bits of sine and cosine, so a release build prints
  other mesh digests (R03-G21-04 research D11). Scene digests are pinned and compared in debug builds only. The
  records digest holds integers only and is compared in every build.
- **Pins and probes (RECORD rule).** A pinned digest starts as "RECORD", which its test skips while it prints
  `PROBE scene-digest <id> <hex>`. The value is written only after two agreeing host runs with exit 0. A sealed gate
  never holds "RECORD" (`pin-set`).
- **Pin-set suite name unique.** `MoireObservatoryCurriculumPinSetTests` exists; this feature's suite is
  `MoireObservatoryScenePinSetTests`, and each filter is checked against both names.
- **The probe list is frozen with its line count**, and the whole probe output is compared with the model's file by
  its digest (R03-G20-04 A33). Logs are compared sorted, because suites run side by side.
- **Honest test times.** Tests that wait for the shared sweeps report up to 112.1 s (R03-G21-04 A39). Nothing asserts
  a wall-clock time; the cost is printed and recorded.
- **Internal names and failure seams** (budget seam, cache caps, the drawing's two failure seams) are named in the
  contract, not found at the reconcile.
- **Still tests run only on the simulators** and are never counted in a host run or a CI host group.
- **Simulator package tests run from an export** of the commit outside the documents folder, because the simulator's
  test process stalls there (R03-G21-04 plan §Simulator route).
- **Run-checks are argument lists only**: relative paths, no shell, no pipe, no placeholder left at implement; a
  stills folder is exported, never in an argv.
- **Fixtures are not shared across test targets.** The scene tests write the fixed levels they use as literals and pin
  their fingerprints against R03-G22-01's (MoireObservatoryLevelTests.swift:34–43).
- **Test support in a library target** (`pieceMeshes`, `rulesBoundParts`) stands under
  `#if DEBUG || VISUALCORE_AUTOMATION`.
- **README facts are copied** from the installed part-kind raw values and suite names, never paraphrased.

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

Decided under the owner's standing delegation. Shared functions named here exist in the source; everything they are
used for is a proposal until implement.

- D1: Which way does the instrument face? → A: **It stands upright and faces the player**, like a window. Sky x runs
  to the right, sky y runs up, and the layers stack toward the player along +z.
  - Reason: the shared first view (`SphereFraming`: yaw 0.6, pitch 0.35 rad) meets a flat sky at 20°, so rows shrink
    to 0.34 of their length and stacked gratings appear moved over other rows. That is the archived numeric risk
    "aliased camera under grazing views". Upright, a cell keeps 0.83 of its width and 0.94 of its height, and the
    shared camera stays as it is (clarify Q2).
  - Point (x, y) is at X = x − (W − 1) ÷ 2, Y = y − (H − 1) ÷ 2, pitch 1: `LatticeLayout.cellCentre` stood upright.
    Flat shared builders are stood up by `Mesh.framed` with the axes x → (1, 0, 0), y → (0, 0, 1), z → (0, −1, 0), a
    proper rotation, so spoke 0 of a sector ring points up and the spokes run clockwise as the player sees them. A
    band is stood up by `Mesh.aligned(along: (0, 0, 1), at:)`.
- D2: Which physical objects does the player see, and what are they made of? → A: the nine part kinds of the table
  "Objects and primitives", in that order. Each part is one closed world-space mesh.
- D3: How is a grating drawn from integers? → A: **one straight bar per lattice line that has a lit sky point**. The
  lit points of layer k are grouped by v = a·x + b·y. Each group is one bar from its first to its last lit point
  (row-major), lengthened by 0.35 at both ends, and a small ball sits on the bar at every lit point.
  - A line without a lit sky point gets no bar, so nothing drawn is without truth, and no line needs clipping. A group
    with one point gives a bar of length 0.70 in the line's direction (−b, a).
  - Bars of one layer are parallel and at least 2 ÷ √5 = 0.894 apart, 9.9 bar widths. Under the rules a layer has at
    most 17 bars and 72 lit points.
  - A bar can be thinner than a pixel in a small picture (§GL-still acceptance). Its width is in world units on purpose:
    a width in pixels needs a shader and belongs to R03-G22-05.
  - **Rejected:** turning one stored grating by an angle. The line distance is p ÷ √(a² + b²), so a turned grating has
    the wrong distance and the wrong lines (counterexample 2 shows the related sign error). Also rejected: a
    full-width bar for every multiple of p (corner lines would pass no sky point).
- D4: How is a star told from a mere crossing of lines? → A: a star has a **mast** through all layers at its integer
  point, with a cap; a crossing has nothing: no ball, post, mast or cap. Lines of all layers can meet between the points
  (counterexample 1). The caps are a five-pointed star on a target, a ball on a stray and a cube on a forbidden point:
  three shapes, never colour alone.
- D5: Where are the dials? → A: on a console below the sky, one column per layer in layer order: the rotation dial
  above, the offset dial below, the lock mark between them.
  - The rotation dial has 8 sectors and the offset dial has p; the sector of the current value is tall. The eight
    normals are not at equal angles, so the ring alone would lie about the direction. A needle in the rotation dial
    therefore shows the true line direction of the grating.
  - The offset dial's hole holds the layer's glyph (circle, triangle, square, diamond), and the same glyph is a tag
    beside the grating, so the player can match dial and layer without colour.
  - The column pitch is P = c · (max(W, H) + 1) + 0.4 with c = 0.30 for 2 and 3 layers and 0.42 for 4 (clarify Q1).
- D6: What does the scene snapshot hold? → A: an immutable value: level fingerprint, setting, tier, detail row used,
  the parts in order (kind, index, mesh, colour role, records text), the readout hash, the judgement text, vertex and
  draw-call counts, bounding sphere, records digest and scene digest. No play state, edit count or tick enters it.
- D7: What exactly is recorded? → A: integers and fixed letters only, per part:
  - `board` `<W>,<H>,<n>`; `frame` `<n>`; `marks` the targets joined by ",", then "|", then the forbidden points (`-`
    for none); `field` the counts of lighting layers, one digit per point, rows from y = 0 joined by "/".
  - `grating` k `<p>,<r>,<o>|` then per bar `<first>><last>#<lit points>` joined by "," in ascending v (`-` for none);
    `dial` k `<r>/8,<o>/<p>` and `*` when locked.
  - `stars` per star the point and `t`, `s` or `f`; `tally` `<strays>/<allowance>`; `verdict` the canonical text of
    `physicalJudge`; then `readout <hex>` and `judgement <text>` from `judge`.
  - The scene digest is SHA-256 (`StableHash.sha256Hex`) over "mo-scene 1\n<tier> <detail row>\n", per part "<kind>
    <index> <mesh digest> <records>\n", then the readout and judgement lines. The records digest leaves out the header
    and the mesh digests.
- D8: Is there a seed? → A: **no.** The scene uses no random numbers. The archived golden seed and the curriculum's
  variety values may later vary the look (R03-G22-05), never a position, a count or a record.
- D9: What happens between two ticks, or between two settings? → A: the compiler builds settled settings only; there
  is no half-turned state.
  - The rules have no clock, so between ticks without an edit the previous and the current snapshot are equal and
    nothing moves.
  - After an edit of layer k the presenter holds two snapshots. Kinds and indices name the same object in both, and
    only `grating` k, `dial` k, `field`, `stars`, `tally` and `verdict` may differ. A later gate may blend them for
    display, for example turn the old grating about the sky's centre while the new one fades in. At the end the
    picture is exactly the new snapshot.
  - Positions are **not** interpolated vertex by vertex: two rotations have different numbers of bars. Input, hit
    targets, records and the judgement always use the new setting. With Reduce Motion the new snapshot is shown at
    once.
- D10: Which detail does each tier use? → A: Phase Garden's six numbers (bevel, sphere, capsule, ring, sector-arc and
  bead segments): tier 0: 3, 6, 3, 24, 6, 3; tier 1: 2, 5, 3, 24, 4, 3; tier 2: 2, 4, 2, 12, 3, 2; tier 3: 1, 3, 2,
  12, 2, 2. Boards, bars, posts, glyphs, stars, tally pips and four-cornered frames are never reduced.
- D11: Which parts are cached, and with which key? → A: `board`, `frame` and `marks` once per row; `grating` and
  `dial` per (row, k, r, o); `field` and `stars` per (row, whole setting). Every key is an exact small integer: 48
  values per layer give at most 48⁴ = 5,308,416 settings. So no interned text table is needed, unlike Phase Garden's.
  `tally` and `verdict` are built per snapshot.

### Session 2026-12-26 (clarify)

Decided by the lead under the owner's standing delegation, each as the draft recommended.

- Q1: How large are the dials and where do they stand? → A: two rows, pitch P as in D5, so neighbouring dial centres are
  at least 44.7 points apart on a 390 × 844 screen for every legal sky and layer count. Accepted cost: with four layers
  on a 12 × 12 sky a cell is only 8.48 points wide; the player can zoom, and the sky needs no exact touch. Rejected: a
  fixed pitch of 2.4 (dials as near as 28.3 points); one row with both dials as rings round one centre (two controls in
  one place).
- Q2: Upright instrument or flat table? → A: upright as in D1, shared camera unchanged; Polar Waveglass already turns
  its
  disc toward +z. Rejected: a flat bed with a steeper camera of its own (leaves the shared framing); a bed at 45°.
- Q3: When is the verdict part shown? → A: the compiler always builds it from `physicalJudge` and R03-G22-06 decides
  whether it is drawn before a commit, so the scene stays a pure function of level and setting. Rejected: a `committed`
  flag in the compiler; no verdict part.
- Q4: Is the star outline lifted into VisualCore? → A: yes, `MeshOutline.star(points:outer:inner:)`, 2 m alternating
  radii from π ÷ 2. Callers today: Photon Orchard's leaf tuft (PhotonOrchardSceneCompiler.swift:423, five points) and
  Color Vaults' dark star (ColorVaultsSceneCompiler.swift:329, four points); this game's target cap is the third. Both
  forward with unchanged pins in the same commit, with shared tests, the API baseline and the seven-step reference
  regression. Rejected: a third copy; a glyph instead of a star.
- Q5: Which CI host group runs the scene suites? → A: group g with Phase Garden (150 s today, before these suites),
  mirrored again on the final tree before the push: a warning above 432 s, a move to a new group h above 459 s.
  Rejected: a group of its own from the start.

### Objects and primitives

Positions in world units; z_k = 0.28 + 0.16 k is the plane of layer k, z_top the plane of the last layer. "Up" means
stood upright as in D1.

| Kind | What the player sees | Shared primitive | New here |
|---|---|---|---|
| `board` 0 | the sky board (W + 1) × (H + 1), z −0.10 … 0; the console board n·P × 2 P below it, 0.10 apart; the foot on the ground below, max(W + 1, n·P) × 0.10, z −0.60 … 1.00 | `LatticeLayout.bed` (margin 0.5) up; `Mesh.extrusion`, twice | sizes |
| `frame` 0 | the frame that carries the gratings: 4 corner posts of 0.04 toward the player and 4 thin rails of 0.025 per layer, 0.42 outside the outermost sky points (sizes in contracts/scene.md §3) | `Mesh.capsule` | sizes |
| `marks` 0 | the target pattern on the board: a round ring (0.30 … 0.38) per target, a four-cornered frame (0.30 … 0.40) per forbidden point, z 0 … 0.05 | `Mesh.band` (ring segments, or 4) up | sizes |
| `field` 0 | the interference field: a square post of 0.16 at every sky point, 0.03 + 0.03 c high, c the number of layers that light it | `Mesh.extrusion` | the height rule |
| `grating` k | layer k: its bars (0.09 wide, 0.04 deep), a ball of 0.07 at every lit point, its glyph tag of 0.16 at the left | `Mesh.extrusion`; `Mesh.beads` with `.sphere`; `MeshOutline.glyphShape` | the bar rule D3 |
| `dial` k | the console column of layer k: rotation dial with needle, offset dial with glyph, lock mark (ball when free, cube when locked) | `Mesh.sectorRing` up; `Mesh.extrusion`; `MeshOutline.glyphShape`; `Mesh.dialMark` | the needle |
| `stars` 0 | one mast of 0.035 per star from z 0.10 to z_top + 0.12, with its cap at z_top + 0.28 (star, ball or cube); absent without stars | `Mesh.capsule`; `Mesh.extrusion`; `Mesh.sphere`; `Mesh.bevelledBox` | star outline (clarify Q4) |
| `tally` 0 | above the sky one pip per allowed stray, high when used up, and one diamond when there are too many; absent when both counts are 0 | `Mesh.extrusion`; `MeshOutline.glyphShape` | sizes |
| `verdict` 0 | solved: four bright rods around the sky board; missing: a round hoop before the first missing target; forbidden: a four-cornered hoop before the first forbidden star; too many strays: no part, the tally's diamond says it | `Mesh.capsule`; `Mesh.band` up | sizes |

Dial sizes in units of P: ring 0.24 … 0.40, share 0.8; needle 0.18 to each side, 0.025 half width; glyph 0.12; lock
mark radius 0.06, cube edge 0.10. A selected sector is max(0.16, 0.10 P) deep, another one 0.05. All shapes of a part
are joined by
`Mesh.merged`; every part goes through `SceneMeshBuild.closed`.

Not used, with reason: `Mesh.ribbon`, `Mesh.tickRibbon`, `Mesh.tube` and `HarmonicCurves` (no curve in the rules);
`Mesh.loft` and the polytope builders (no such solid); `SpokeLayout.point` (the sector ring places its sectors
itself); `HeightField.mesh` (a smooth surface would show values between the points, which do not exist).

## Product meaning

The player looks into an upright observatory window. Behind the glass is a small board of sky points; in front of it
hang two to four gratings of thin parallel bars, one behind the other. A ball on a bar marks each point the grating
lights. At every point of the board stands a small post, and it grows with each grating that lights the point. Where
all gratings agree, a bright mast runs through the whole stack and carries a cap: a star on a point of the
constellation, a ball on a stray, a cube on a forbidden point. Rings on the board show where the constellation should
shine and four-cornered frames show where nothing may. Below the window each grating has a column with two dials, one
for its direction and one for its shift; a needle shows the true direction of its bars, and a cube instead of a ball
says that the column is locked. Pips above the window count the strays that are allowed. When the sky is solved, a
bright frame closes around the window.

This feature turns the game's exact truth (level and setting) into the meshes that show it, and records every lit
line, count, star and verdict, so what the player sees always matches what the judge decides. The meshes are made in
code from the level's numbers, stay inside a fixed vertex budget on every quality tier, are closed and well formed,
and are the same on every platform.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every dial setting becomes a scene (Priority: P1)

For any curriculum level and any setting of its board, the compiler produces one scene that shows the boards, the
frame, the target pattern, the field, every grating and dial, the stars, the tally and the verdict.

**Why this priority**: without the scene nothing can be shown; every later visual feature builds on it.

**Independent Test**: compile all 100 curriculum levels at their start and target settings on every tier, and all 491
settings of the 100 witnesses on tier 3, and check the part kinds, counts and records against the sky's readout and
judgement.

**Acceptance Scenarios**:

1. **Given** a level of n layers and a setting, **When** it is compiled, **Then** the scene holds board, frame, marks,
   field, n gratings and n dials in layer order, stars when there is a star, tally when the allowance or the stray
   count is above 0, and the verdict unless there are too many strays, in that order (9 … 15 parts over the
   curriculum, 15 at most).
2. **Given** a setting, **When** it is compiled, **Then** the balls of grating k stand exactly on `readout.lit[k]`,
   every bar joins the first and last lit point of its line, every post's height counts the layers that light its
   point, and the masts stand exactly on `readout.stars` with the cap of their class.
3. **Given** one edit of layer k, **When** the scene is compiled again, **Then** board, frame, marks, every other
   grating and every other dial are equal, and grating k and dial k differ (model: over the 391 witness edits the
   field changes 391 times, the stars 336, the tally 244 and the verdict 135).

### User Story 2 - Bounded geometry on every tier (Priority: P1)

Each quality tier has a vertex, draw-call and instance budget; the scene of every level fits it.

**Why this priority**: a scene above its budget would drop frames or run out of memory on older devices.

**Independent Test**: for every curriculum level, both settings and tiers 0 … 3, the batch plan stays within the "Wave
mathematics" budget of the tier, and the vertex count falls strictly from row to row.

**Acceptance Scenarios**:

1. **Given** tier k, **When** the scene is planned, **Then** its vertices, draw calls and instances are within the
   tier's budget (tier 0: 262,144 vertices, 48 draw calls, 4,096 instances; tier 3: 52,428, 48, 819).
2. **Given** the same setting on tiers 0 and 3, **When** compiled, **Then** the tier-3 scene has fewer vertices and
   the same parts, bars, balls, posts, masts, caps, sectors and marks in the same places.
3. **Given** a scene over a reduced test budget, **When** compiled, **Then** the compiler steps down a detail row
   until it fits and records the step; it never leaves out a part or a shape.

### User Story 3 - Well-formed meshes (Priority: P1)

Every part is closed, manifold and wound the same way, with no degenerate or non-finite triangle.

**Why this priority**: open or broken meshes show cracks and break lighting and picking later.

**Independent Test**: validate every part of every compiled scene with the shared validation, closure required.

**Acceptance Scenarios**:

1. **Given** any compiled scene, **When** each part is validated with closure required, **Then** the report has no
   problem and 0 boundary edges, so each welded edge has exactly two triangles.
2. **Given** the largest curriculum scene (mo-082's target), a line with one lit point (`r03-g22-fx-small`'s start)
   and the fixture `r03-g22-wide` (12 × 12, 4 layers), **When** compiled, **Then** the vertex and triangle counts of
   every part equal the model's.

### User Story 4 - The same scene everywhere, separate from the truth (Priority: P1)

The scene is a pure function of level, setting and tier. Compiling or drawing it never changes the play state.

**Why this priority**: a deterministic scene makes visual regressions testable and keeps the shaders portraying, not
deciding.

**Independent Test**: five pinned digests agree on the host and iOS 27.2 in debug builds (iOS 26.5 at X-R03-G22); the
records digest agrees in every build; the play fingerprint is unchanged.

**Acceptance Scenarios**:

1. **Given** the same input, **When** it is compiled twice, or on the other platform in a debug build, **Then** the
   scene digest is equal.
2. **Given** a play state, **When** its scene is compiled and drawn, **Then** the state's fingerprint is unchanged.
3. **Given** a level with `certifiedImpossible`, **When** compiled, **Then** the judgement line says `impossible` and
   every other record and the verdict part follow the physical sky.

### User Story 5 - Real stills from the GL renderer (Priority: P2)

The meshes are drawn through the existing GL path off screen on the iOS 27.2 simulator, and the frames are kept.

**Why this priority**: the prompt requires code-only art proven by frames captured from the GL renderer, not mock-ups.

**Independent Test**: draw mo-001, mo-021, mo-041, mo-061 and mo-081 at their target settings, tier 0, 256 × 256; keep
each PNG with its SHA-256; check coverage with the shared helper.

**Acceptance Scenarios**:

1. **Given** a level drawn off screen, **When** the frame is read back, **Then** at least 95 % of the covered pixels
   of the CPU projection have a lit pixel within 1 px, and at most 2 % of the pixels outside the mask widened by 1 px
   are lit. This proves the outline of the whole instrument, not the bars: the board lies behind them.
2. **Given** the same scene drawn again without the parts of one kind and with the same camera, **When** the two frames
   are compared, **Then** at least 100 pixels differ for `grating` and at least 10 for each of `frame`, `marks`,
   `field`, `dial`, `stars` and `verdict`.
3. **Given** a GL program or buffer failure, **When** a frame is drawn, **Then** the drawing reports the reason and
   draws nothing partial; the game state is untouched.

### Edge Cases

- **No star at all** (33 of the 100 starts): no `stars` part; the verdict's hoop marks the first missing target.
- **No allowance and no stray** (66 levels have allowance 0): no `tally` part. The least scene on rows 0 … 2 is mo-005's
  start: 9 parts, 4,493 vertices at row 0.
- **A line with one lit point** (`r03-g22-fx-small`'s start, layer 2: `7.0>7.0#1`): a short bar in the line's direction.
- **A layer that lights nothing** (possible under the rules on a small sky with a long period; none at a curriculum
  start or target): the part holds only the glyph tag, so the part list does not change.
- **All targets lit but not solved** (counterexample 3): masts on every target, but no bright frame.
- **More strays than the allowance** (mo-019 at `2/1,0/0`, `strays:1` with allowance 0): the diamond of the tally, no
  verdict part.
- **A forbidden star** (mo-061 at `0/0,0/0,6/2`, `forbidden:3.1`): a cube cap and the four-cornered hoop. No witness
  setting of the curriculum shows a forbidden star or too many strays, so these pictures are tested on these two
  neighbours and on the fixtures.
- **A locked layer** (one in 40 levels): a cube as its lock mark; its two dials keep their values.
- **Lines of all layers that meet between the sky points** (five targets and 16 starts of the curriculum): nothing
  stands there (counterexample 1). None of the five stills is one of these five targets, so this is a host test.
- **A shape smaller than a pixel**: expected in the stills (a bar 0.55 px wide, most balls hidden or below a pixel at
  mo-081). It is no failure of the geometry, and no still is said to show it.
- **All layers equal** (rules bound): up to 72 stars, so 72 masts.
- **The smallest sky** (2 × 2) and the largest (12 × 12): the same layout rule; the dial pitch is 1.30 … 5.86.
- **A memory warning or a lost GL context**: GPU copies are released and rebuilt from the CPU meshes on the next
  frame; the CPU scene is never lost.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2204-001**: The compiler MUST be a pure function of (level, setting, tier) that returns the snapshot of D6
  with the parts in the order of the table "Objects and primitives". It MUST NOT read time, a tick, random numbers,
  GPU state, UIKit, the play state or the curriculum's variety record.
- **FR-R03G2204-002**: World positions MUST follow the one layout of D1 and D5 for every level: sky point (x, y) at (x
  − (W − 1) ÷ 2, y − (H − 1) ÷ 2), layer k at z_k, column k of the console centred at (k − (n − 1) ÷ 2) · P.
- **FR-R03G2204-003**: `board`, `frame` and `marks` MUST depend on the level and the detail row only: one round ring
  per target, one four-cornered frame per forbidden point, one set of rails per layer.
- **FR-R03G2204-004**: `grating` k MUST hold exactly one bar per value v = a·x + b·y taken by a lit point of layer k,
  from the first to the last lit point of that line and 0.35 beyond both, one ball per lit point of `readout.lit[k]`,
  and the layer's glyph. `field` MUST hold one post per sky point, its height set by the number of layers that light
  it.
- **FR-R03G2204-005**: `dial` k MUST show the rotation (8 sectors, exactly one tall), the offset (p sectors, exactly
  one tall), the needle parallel to the bars of grating k, the layer's glyph, and a ball when the layer is free or a
  cube when it is locked.
- **FR-R03G2204-006**: `stars` MUST hold one mast per point of `readout.stars` and no other, each with a star cap on a
  target, a cube cap on a forbidden point and a ball cap otherwise. `tally` MUST show the allowance, the used part of
  it and, with one extra shape, that it is exceeded.
- **FR-R03G2204-007**: `verdict` MUST follow `physicalJudge` only: the bright frame for solved, a round hoop at the
  point of `missing`, a four-cornered hoop at the point of `forbidden`, no part for `strays`. The records MUST be the
  texts of D7, with `readoutHash` and the text of `judge`. No fact MUST be told by colour alone.
- **FR-R03G2204-008**: Each tier 0 … 3 MUST have a detail row, and the scene MUST fit the tier's "Wave mathematics"
  budget as planned by the shared batch planner. When it does not, the compiler MUST step down to the next row and
  record it, and MUST refuse with `.budget` when row 3 does not fit. Parts and shapes are never left out.
- **FR-R03G2204-009**: Every part MUST pass the shared mesh validation with closure required, and its vertex and
  triangle counts MUST equal the shared builders' formulas for its shapes. Shapes of one part MAY pass through each
  other (a ball sits in its bar) but MUST NOT share a position.
- **FR-R03G2204-010**: Level-only parts MUST be built once per row; gratings, dials, field and stars once per key of D11
  through the shared `MeshCache`, so an edit of layer k rebuilds at most grating k, dial k, field, stars, tally and
  verdict. A snapshot from the cache MUST equal one compiled without it. A probe suite MUST print the pieces, the rules
  bound, both curriculum scenes per level with their records digests, the witness key counts, the counterexample values
  and the dial distances of FR-R03G2204-011. The scene suite MUST print the five digests and the time of one compile.
- **FR-R03G2204-011**: The snapshot MUST let R03-G22-06 find every control without reading vertices: for each dial its
  centre, its outer radius, its layer and its kind (rotation or offset) as values of the layout. On a 390 × 844 view
  with the shared first view for that shape (`SphereFraming.authoredCamera(centre:radius:aspect:)`) the centres of any
  two dials MUST be at least 44 points apart for every legal sky and layer count (clarify Q1). Only dials of free layers
  are controls. Touch, focus order and spoken text are R03-G22-06's and R03-G22-07's.
- **FR-R03G2204-012**: Bad input MUST be refused with a typed error with the reason code `r3-g22.scene`, before
  anything is built, in this order: "tier" (outside 0 … 3), then the checks of `isBoard` in its order: "layers" (list
  lengths), per layer "dial <k>" (rotation or offset outside its dial), per locked layer "locked <k>" (a value other
  than the stored one). A builder's or budget's refusal MUST throw with its part and reason and leave no partial
  snapshot. Compiling and drawing MUST NOT change the play state. GPU copies MUST belong to the context that made
  them, through the shared `PartMeshDrawing`.
- **FR-R03G2204-013**: The star outline MUST be one shared function, `MeshOutline.star(points:outer:inner:)` (clarify
  Q4), that refuses fewer than 2 points and radii that are not finite and positive. Photon Orchard's leaf tuft and Color
  Vaults' dark star MUST forward to it in one commit and keep no loop of their own, with unedited pins and unchanged
  public declarations. The API baseline MUST change by this one line only. Because a shared source changes, the seven
  steps of the reference regression MUST pass on the forwarded sources: chunk 1 in the repository, chunk 2 in a clone
  that is proved to hold the same sources.

### Input schema

| Field | Type | Range |
|---|---|---|
| `level` | `MoireObservatoryLevel` | a checked level: W, H 2 … 12; 2 … 4 layers; period 2 … 6; 1 … 8 targets; 0 … 8 forbidden points; allowance 0 … 8; at most n − 1 locked layers; start not solved |
| `setting` | `MoireSetting` | a board of the level (`MoireObservatoryPuzzle.isBoard`) |
| `tier` | `Int` | 0 … 3 |

There is no tick, seed or view size among the inputs.

### Nonfunctional guardrails

- **Integer truth only.** Every record comes from the readout and the judgement. Numbers with fractions place shapes;
  they never decide a lit point, a star or a verdict.
- **Determinism.** Equal inputs give equal records in every build, and bit-equal meshes and digests in debug builds on
  the host and the simulators.
- **No hidden order.** No record, digest or part order depends on the iteration of a dictionary or set, or on which
  parallel sweep finishes first.
- **Bounded work.** At most 15 parts, 38,257 vertices and 52,820 triangles at row 0 (rules bound, drafting figure); at
  most 68 bars, 288 balls, 144 posts and 72 masts.
- **Manifold rules.** Every part is watertight after the validation's weld, with outward faces.
- **Context ownership.** The compiler holds no GL object. The drawing owns the GPU copies of one context and rebuilds
  them from the CPU snapshot.
- **Nothing foreign.** No new GLSL, asset, font, third-party code, network, purchase, tracking or advertising code.

### Key Entities

Public scene types take the prefix `Moire…`, as the Core does; the draft found no such type outside this game.

- **Scene part**: kind, index, mesh, colour role, records text.
- **Scene snapshot**: the value of D6.
- **Detail table**: the four rows of D10.
- **Grating line**: first and last lit point and the number of lit points of one bar.
- **Dial place**: layer, kind, centre and outer radius of one control (FR-R03G2204-011).
- **Scene cache**: the level-only parts per row and one `MeshCache` with the keys of D11.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G2204-001**: 100 % of the 100 curriculum levels compile at start and target on tiers 0 … 3 (800 scenes) with
  the model's part kinds, vertex counts and triangle counts, and all 491 witness settings compile on tier 3.
- **SC-R03G2204-002**: 100 % of these scenes fit their tier's budget without a step-down, each row has strictly fewer
  vertices than the row before, and the rules bound fits every tier.
- **SC-R03G2204-003**: 100 % of the parts validate as closed with no problem.
- **SC-R03G2204-004**: 100 % of the recorded lines, counts, stars, tallies, verdicts, readout hashes and judgements
  equal the rules at start and target of all 100 levels, and the digest over their 200 records texts equals the
  model's.
- **SC-R03G2204-005**: 5 pinned scene digests are equal on the host and iOS 27.2 in debug builds; the witnesses of the
  five still levels and `r03-g22-fx-small`'s four edits give one digest per setting, equal on a second compile; all
  391 witness edits change only the parts FR-R03G2204-010 allows.
- **SC-R03G2204-006**: 5 stills on iOS 27.2 meet the outline bounds (≥ 95 % covered within 1 px, ≤ 2 % stray); in each,
  leaving out the gratings changes at least 100 pixels and leaving out any other kind except `board` and `tally` at
  least 10; they are kept as PNG with their SHA-256.
- **SC-R03G2204-007**: at least 4 bad inputs are refused, one per reason of FR-R03G2204-012; 0 changes to the play
  fingerprint; the 3 counterexamples are caught as stated, the first on all five targets and 16 starts it names.
- **SC-R03G2204-008**: any two dial centres are at least 44 points apart in the 390 × 844 first view for all 363 legal
  combinations of sky size and layer count; the time of one tier-0 compile of the largest curriculum scene is printed
  by a release run and read against 50 ms, never asserted.
- **SC-R03G2204-009**: the star outline has 1 shared source and 3 callers; the API baseline grows by 1 line and loses 0;
  the ten scene pins of Photon Orchard and Color Vaults hold unedited; 7 of 7 reference steps pass.

## Model predictions

These figures are predictions, not measurements. They were drafted at specify by a Python script and computed again at
plan by a second one (research §1) that reads the committed curriculum, evaluates the rules from R03-G22-01's rule text,
counts vertices from the shared builders' documented formulas and builds twins of the meshes. Where the two differed,
this section holds the plan's figure. Closure of the Swift meshes and bit patterns are not predicted.

**Reproduced first:** the catalog digest `ab7c5836…`; the fingerprints of six fixed levels, among them
`r03-g22-fx-small` (`09694b5c…`) and `r03-g22-wide` (`4d541b13…`); and the two pinned readout hashes `f2ef54a9…` and
`299b1590…` of `r03-g22-fx-small` (MoireObservatorySkyTests.swift:43, :47). Every start is judged missing and every
target solved.

**Curriculum facts:** 2, 3 and 4 layers in 20, 60 and 20 levels; widths and heights 4 … 12; periods 3 … 6; 2 … 8
targets; at most 2 forbidden points; allowance 0 … 4, with 0 in 66 levels; one locked layer in 40 levels; 391 witness
edits over 491 settings. At start and target a layer has at most 11 bars and a sky at most 12 stars.

**Pieces** (vertices / triangles):

| Row | Ball on a bar | Ball (cap, lock) | Lock cube | Capsule | Round ring | Rotation dial, 8 | Offset dial, 6 | Offset dial, 3 |
|---|---|---|---|---|---|---|---|---|
| 0 | 37 / 60 | 145 / 264 | 380 / 588 | 44 / 72 | 125 / 192 | 672 / 416 | 504 / 312 | 252 / 156 |
| 1 | 37 / 60 | 101 / 180 | 212 / 300 | 44 / 72 | 125 / 192 | 480 / 288 | 360 / 216 | 180 / 108 |
| 2 | 17 / 24 | 65 / 112 | 212 / 300 | 22 / 32 | 65 / 96 | 384 / 224 | 288 / 168 | 144 / 84 |
| 3 | 17 / 24 | 37 / 60 | 92 / 108 | 22 / 32 | 65 / 96 | 288 / 160 | 216 / 120 | 108 / 60 |

On every row: a board, bar, post, needle, pip or cube cap 24 / 12; five-pointed star 60 / 36; four-cornered frame 25 /
32; glyph circle 72 / 44, triangle 18 / 8, square and diamond 24 / 12.

**Scenes** (vertices / triangles):

| Scene | Parts | Row 0 | Row 1 | Row 2 | Row 3 | Judgement |
|---|---|---|---|---|---|---|
| mo-001 target `4/1,0/0` (still) | 10 | 5,772 / 5,968 | 5,132 / 5,432 | 3,664 / 3,136 | 3,332 / 2,848 | solved:0 |
| mo-021 target `0/0,0/0,4/2` (still) | 12 | 7,849 / 8,172 | 6,901 / 7,376 | 4,857 / 4,188 | 4,365 / 3,760 | solved:0 |
| mo-041 target `0/1,3/3,0/2` (still) | 12 | 9,675 / 10,068 | 8,579 / 9,052 | 6,199 / 5,276 | 5,603 / 4,700 | solved:0 |
| mo-061 target `0/0,0/0,2/2` (still) | 13 | 11,070 / 12,040 | 9,990 / 10,992 | 7,052 / 6,184 | 6,476 / 5,600 | solved:3 |
| mo-081 target `6/1,4/2,4/2,7/3` (still) | 14 | 14,925 / 15,924 | 13,497 / 14,632 | 9,531 / 8,148 | 8,763 / 7,424 | solved:0 |
| mo-082 target `0/0,0/0,0/0,3/0` (largest) | 15 | 17,943 / 20,352 | 16,315 / 18,708 | 11,215 / 10,240 | 10,323 / 9,300 | solved:4 |
| mo-005 start `3/0,6/2` (least on rows 0 … 2) | 9 | 4,493 / 4,360 | 3,853 / 3,824 | 2,821 / 2,304 | 2,489 / 2,016 | missing:2.0 |
| mo-061 `0/0,0/0,6/2` | 13 | 10,798 / 11,532 | 9,762 / 10,568 | 6,948 / 5,988 | 6,400 / 5,456 | forbidden:3.1 |
| mo-019 `2/1,0/0` | 10 | 5,059 / 5,116 | 4,375 / 4,496 | 3,181 / 2,668 | 2,821 / 2,328 | strays:1 |
| `r03-g22-fx-small` start | 13 | 9,614 / 10,396 | 8,434 / 9,160 | 6,040 / 5,312 | 5,384 / 4,596 | missing:5.2 |
| `r03-g22-fx-small` `2/1,0/1,2/1` | 13 | 9,307 / 9,976 | 8,171 / 8,824 | 5,863 / 5,120 | 5,235 / 4,456 | solved:2 |
| `r03-g22-wide` start | 15 | 18,295 / 20,564 | 16,927 / 19,324 | 11,535 / 10,276 | 10,815 / 9,596 | missing:3.1 |
| rules bound | 15 | 38,257 / 52,820 | 33,197 / 44,928 | 21,545 / 24,540 | 18,653 / 19,528 | — |
| tier budget, vertices | — | 262,144 | 157,286 | 91,750 | 52,428 | — |

The rules bound adds the largest case of every part on a 12 × 12 sky with 4 layers, whether or not one level can reach
all of them at once. Its largest part is `stars` with 13,608 vertices and 24,192 triangles at row 0; the largest part
in the curriculum is a `field` of 3,456 vertices (144 posts).

- **Totals over the 200 start and target scenes:** 1,879,780, 1,665,900, 1,198,248 and 1,084,240 vertices on rows 0 …
  3; 9 … 15 parts per scene. The least scenes on row 3 are the starts of mo-004 and mo-015 (2,487). The digest over
  the 200 records texts, start before target in catalog order, is `0fd8ae84…`.
- **Witnesses on tier 3:** 491 scenes, 2,905,432 vertices, the largest again mo-082's target. Distinct keys per row:
  691 gratings, 691 dials, 491 fields and 333 star sets (324 distinct star texts), 2,206 in all and at most 33 in one
  level, so 132 cache
  entries on four rows.
- **Memory:** at 64 bytes per CPU vertex and 12 per triangle the rules bound at row 0 is 3,082,288 bytes and mo-082's
  target 1,392,576 bytes. The cache keeps its shared limit of 32 MiB, with 256 entries.
- **Records text** of `r03-g22-fx-small` at `2/1,0/1,2/1` (records digest `3ac3ff27…`; the readout line is the
  committed pin):

  ```text
  board 0 8,7,3
  frame 0 3
  marks 0 5.2,2.5|6.5
  field 0 01120202/10301120/02110301/20202110/01120202/10301120/02110301
  grating 0 2,2,1|1.0>0.1#2,3.0>0.3#4,5.0>0.5#6,7.0>1.6#7,7.2>3.6#5,7.4>5.6#3,7.6>7.6#1
  grating 1 3,0,1|2.0>2.6#7,5.0>5.6#7
  grating 2 4,2,1|3.0>0.3#4,7.0>1.6#7,7.4>5.6#3
  dial 0 2/8,1/2*
  dial 1 0/8,1/3
  dial 2 2/8,1/4
  stars 0 2.1s,5.2t,2.5t,5.6s
  tally 0 2/2
  verdict 0 solved:2
  readout 299b159023472fd16e0f4e760b7cb001f1d0496f5e43b4b9ae2d90f59dc8bdaa
  judgement solved:2
  ```

- **Dial distances** (390 × 844 points, shared first view, least distance of two dial centres): over all skies
  47.60, 45.76 and 44.70 points for 2, 3 and 4 layers; over the curriculum 49.67, 45.76 and 44.70. A phone held sideways
  does not
  reach 44 points with any of the options, so R03-G22-06 needs its panel controls there.
- **Scene digests** are unknown until the Swift compiler runs.

## Counterexamples (real cases the compiler must catch)

Found by the model in the committed curriculum. The scene tests reproduce them on the Swift compiler.

1. **A crossing that is no star.** At mo-066's target `6/3,2/3,2/3` (11 × 12) lines of all three layers meet at six
   places that are not sky points, for example (1/2, 3/2) and (11/2, 13/2), beside its seven stars. A compiler that
   puts a star where all drawn lines cross would show thirteen. Five of the 100 targets (mo-045, mo-049, mo-066,
   mo-077, mo-095) and 16 starts have such crossings. The compiler places masts on `readout.stars` only.
   - **Meaning of a crossing:** a point of the sky's rectangle that is no sky point and lies on a whole line of every
     layer, found with exact fractions. With the drawn bars, which end 0.35 past their last lit point, the five targets
     stay five and the starts become 14. All six of mo-066 lie on drawn bars; of mo-045's three only one does.
   - The test finds the crossings on its own at all five targets and 16 starts and requires that no mast, cap, ball or
     post is centred on one.
2. **The offset with the wrong sign.** A layer lights a·x + b·y + o ≡ 0, so its lines lie at −o, not at +o. At
   mo-001's target `4/1,0/0` the horizontal lines of layer 0 pass rows 2 and 5; with the sign turned they pass rows 1
   and 4, and the solved sky would look like `missing:0.2`. In 84 of the 100 targets the turned sign gives a sky that
   is not solved. The compiler groups the lit points of the readout and never works out a line from the offset.
3. **Every target lit, and still not solved.** One edit from mo-061's target, at `0/0,0/0,6/2`, all four targets are
   stars and the three strays are within the allowance, but the forbidden point 3.1 is a star too. At mo-019's
   `2/1,0/0` both targets are stars, but one stray exceeds the allowance of 0. A compiler that shows the bright frame
   when all targets are lit would show a win on both. The compiler follows `physicalJudge` only.

## Impossible states

A bar without a lit point, or a lit point without a ball; a ball off its layer's plane; a mast on a point that some
layer does not light, or a star without a mast; a cap of the wrong class; a post whose height differs from its count;
a dial with no tall sector or with two; a needle that is not parallel to its grating's bars; a locked layer with a
ball as its mark; two layers with one glyph; a bright frame on a sky that is not solved; a hoop at another point than
the judgement's; a readout line other than `readoutHash`; a setting that is no board; a scene above its tier's budget;
a part with a boundary edge; two debug builds with different digests for one input; a half-turned grating in a
snapshot.

## Replay strategy, invalid actions, UI and limits

- **Replay strategy.** A replay is a list of settings, each compiled on its own, so a replay shows the same scenes.
  Tested: the witnesses of the five still levels (1, 3, 4, 5 and 6 edits, 24 settings) and the four edits of
  `r03-g22-fx-small` (5 settings), 29 settings, compiled twice at tier 3. The step check covers all 391 witness edits.
  For the other 95 witnesses the bound is an argument: the compiler is a pure function without shared state, and the
  step check visits their settings once.
- **Response to an invalid action.** The rule kernel refuses it (`ActionRejected`, MoireObservatoryPlay.swift:54), the
  setting stays, and so does the scene. A setting that is no board is refused by the compiler (FR-R03G2204-012).
- **UI behaviour.** This feature has no controls, text or sound. It provides the places that R03-G22-06 makes
  touchable. The colour-free descriptions are the rule kernel's `describe` functions.
- **Hit targets for R03-G22-06.** Two per free layer: its rotation dial and its offset dial, at most 8, each a disc of
  radius 0.40 P. The lock mark, needle and glyph belong to their column and are no targets of their own. The gratings,
  masts and marks lie in front of the sky and are not controls.
- **Limits.** At most 15 parts, so 15 draw calls and 15 instances (one draw item per part) within the family's 48 and
  819.
- **Accessibility.** Layer, direction, shift, lock, target, forbidden point, star class, strays and verdict are told
  by shape, height, count and place. Reduce Motion needs nothing here: this scene has no clock.
- **Portability.** No new GLSL, uniform or attribute. The largest part has 13,608 vertices, within 32-bit indices.
- **Originality and paid content.** Every mesh comes from the level's numbers and the repository's own code. Access
  stays with the shared purchase controller; there is no advertising.
- **Limits of height as a cue.** In the first view on a 390 × 844 screen the raised sector stands out from its
  neighbours by 2.6 … 4.7 points and one step of a field post by 0.2 … 0.9 points (least at four layers). The needle
  repeats the direction and the balls repeat the count, but nothing repeats the offset. R03-G22-05 must make the raised
  sector stand out without colour alone, and R03-G22-07 must give the value in words.

## GL-still acceptance (code-only procedural art)

- Stills: mo-001, mo-021, mo-041, mo-061 and mo-081 (the first level of each band) at their target settings, tier 0,
  256 × 256, drawn off screen through the shared render host with `PartMeshDrawing`, black clear colour and
  `SphereFraming.authoredCamera`.
- The model's bounding radii are 6.845, 8.118, 9.032, 9.946 and 16.416, so one world unit is about 14.7 … 6.1 px and a
  bar 1.33 … 0.55 px wide. The coverage reference is the CPU projection of the same meshes (`ProjectedCoverage`).
- **What the coverage proves.** Mask and frame are unions of all parts, and the board fills nearly all of it. Without
  any grating the measure would still be at least 0.9997 in all five stills (research §2). So it proves the outline of
  the instrument and says nothing about bars, balls, masts or caps.
- **What proves that thin parts are drawn.** The second measure of US5: the frame with a kind left out differs in at
  least 100 pixels for `grating` (predicted 463 … 869) and at least 10 for the other kinds (predicted 18 for `stars` at
  mo-081, more elsewhere). `board` is left out of the rule because it is the outline, `tally` because only mo-061 has
  one. Every single bar covers at least 5 front pixels in the model; no such claim is made for single balls, posts or
  masts, of which many are hidden or thinner than a pixel. Their places are proved on the host from the meshes.
- Colour roles (linear RGBA, for this gate): board (0.08, 0.10, 0.16, 1), frame (0.45, 0.42, 0.36, 1), marks (0.95,
  0.80, 0.40, 1), field (0.30, 0.38, 0.55, 1), gratings (0.55, 0.75, 0.95, 1), dials (0.70, 0.66, 0.52, 1), stars
  (1.00, 0.95, 0.75, 1), tally (0.75, 0.60, 0.80, 1), verdict (1.00, 1.00, 0.90, 1).
- Evidence: the test prints `PROBE still <id> <runtime> sha256=<hex>` and
  `PROBE still-coverage <id> <runtime> covered <n> drawn <r> stray <r>`; with the stills folder exported it writes the
  PNGs, committed under `docs/apps/moire-observatory/stills/ios27/`. The `ios26` folder and the comparison of the two
  runtimes come at X-R03-G22. Simulator frames are never device evidence.

## Reasons that cannot fire on valid input (asserted)

| Reason | Argument | Test |
|---|---|---|
| `.budget` at tiers 0 … 3 | the rules bound of each row is below its tier's budget | `rulesBoundFitsEveryTier` |
| `.mesh` on a curriculum level | all 800 scenes compile closed | `everyCurriculumLevelCompiles`, `everyPartIsClosed` |
| extrusion refusals (bars, posts, boards, glyphs, stars) | 3 … 12 distinct points of positive area; bar length at least 0.70; depths at least 0.03 | `gratingsFollowTheReadout`, `fieldCountsTheLayers` |
| sector-ring refusals | 8 or p ≥ 2 sectors; depths 0.05 and max(0.16, 0.10 P); share 0.8; 0 < 0.24 P < 0.40 P | `dialsShowTheSetting` |
| frame refusals of `framed` and `aligned` | constant unit axes, right-handed; scale 1 | `layoutStandsUpright` |
| capsule, sphere and box refusals | constant positive radii and edges; P ≥ 1.30; segments at least 2; a mast is at least 0.46 long | `starsStandOnTheReadout` |
| band refusals | 0.30 < 0.38 and 0.40; constant heights; at least 4 segments | `marksShowThePattern` |
| `Mesh.beads` for a layer that lights nothing | called only with at least one lit point | `emptyLayerKeepsItsTag` |
| `Mesh.merged` over its limit | largest part 13,608 vertices, below the default mesh budget of 262,144 | `rulesBoundFitsEveryTier` |
| unknown budget | the tier is checked first; the table has tiers 0 … 3 | `budgetsExistForEveryTier` |
| cache eviction in a witness replay | 132 entries at most, below 256 | `cacheEqualsCompile` |

Reasons on bad input (tier, layers, dial, locked) are tested one by one with `refusals`.

## Rejection as a duplicate

This feature is rejected if it copies what exists: it must call the shared builders of the table "Objects and
primitives", the shared merge, validation, bounds, cache and batch planning, and `SceneMeshBuild`, `SceneRowPlan`,
`SphereFraming`, `ProjectedCoverage` and `PartMeshDrawing`. It is also rejected if `MoireObservatory` already held a
scene compiler (it does not: it holds `Core` and `CoreTests` only, checked 2026-12-26), if it evaluates the lattice
rule a second time instead of reading the readout, if it reuses another game's scene types, or if it keeps a helper
that another game already has (the star outline, clarify Q4).

**Identity against the other games:**

| Game | What it shows | What differs here |
|---|---|---|
| Wavefront Weaver (R03-G18) | wave sources in a 3D lattice with crest shells; ring and frame marks | no source or shell; straight gratings in front of an upright sky |
| Interference Orchard (R03-G15), Phase Prism (R03-G08) | emitters, light packets, trees and chambers | no emitter, path or light route |
| Polar Waveglass (R03-G09), Bessel Fountain (R03-G07) | one round disc or drum shaped by modes | no disc and no smooth surface; a stack of line gratings |
| Phase Garden (R03-G21), Pendulum Timeglass (R03-G19), Time-Lock Labyrinth (R03-G20) | timelines with a shown tick, ghost trails or stacks | no time at all; the stack is space, one plane per layer |
| Photon Orchard (R03-G17), Color Vaults (R03-G16) | colour beams and filters | no colour rule |

Shared builders give shared outlines, not a shared picture. The game is not a reskin: no other round-three rule is a
coincidence of integer line lattices.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- Run-checks go through `python3 scripts/migration_ledger.py run-check --gate R03-G22-04 --name <name> -- <argv>`. The
  plan holds the complete list; these are the core ones. `<base>` is the clarify commit; `<export>` is the relative
  path of the export of the commit.

| Name | Argv |
|---|---|
| `baseline` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/MoireObservatory` |
| `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatorySceneProbeTests` |
| `host-scene` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatorySceneTests --skip MoireObservatoryScenePinSetTests` |
| `host-scene-a2` | as `host-scene` (the second RECORD run) |
| `host-scene-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatorySceneTests` |
| `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryScenePinSetTests` |
| `host-core` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests` |
| `sim-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatorySceneTests MoireObservatoryExperienceTests --result-name r03g2204-sim-27-x` |
| `stills-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatoryExperienceTests/MoireObservatoryStillTests --result-name r03g2204-stills-27-x` |
| `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --no-parallel --filter 'MoireObservatorySceneTests.(probeCompileTimeOfTheLargestLevel\|recordsDigestOfTheCurriculum)'` (the release run also compares the records digest) |
| `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2204-mo-api.txt --update` (221 public declarations before this gate, 0 undocumented) |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| `ci-mirror-g` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhaseGarden\|MoireObservatory'` (the filter of ci.yml:344, read again at the run) |
| `docs` | `python3 scripts/validate_docs.py` |
| `script-tests-a`, `-b`, `-c` | `python3 scripts/test_scripts.py -k` with `'__main__.[A-L]*'`, `'__main__.[M-Z]*'` and `'tool_tests_*'`, each alone |
| `catalog` | `python3 scripts/build_catalog.py --check` (last) |

- By clarify Q4 the plan adds the VisualCore rows (shared tests, documented API, API baseline), the
  unchanged pins of Photon Orchard and Color Vaults, and the seven-step reference regression in two chunks. Otherwise
  VisualCore is unchanged.
- **Platforms:** the host and iOS 27.2 in this gate. iOS 26.5 (scene tests, stills and the comparison) belongs to
  X-R03-G22; no document states an iOS 26.5 result before that. No device before ImplementationLock-100.
- **Short tests:** no soak and no long replay. The compile-time probe prints a value; it asserts none.
- The gate is sealed and recorded with README.md and `docs/automatedtesting.md` updated.

## Files (proposed)

- `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatorySceneTypes.swift`: kinds, roles, part, detail
  table, errors, snapshot, dial places.
- `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatorySceneCompiler.swift`: layout, part builders,
  records, compiler.
- `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatorySceneCache.swift`: the cache on the shared
  `MeshCache`.
- `Packages/ExperiencesRound03/MoireObservatory/SceneTests/`: `MoireObservatorySceneFixtures.swift` (literal fixed
  levels, shared sweeps, the independent model), `MoireObservatorySceneTests.swift`,
  `MoireObservatorySceneProbeTests.swift`, `MoireObservatoryScenePinSetTests.swift`.
- `Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryGeometryDrawing.swift`: the iOS drawing on
  `PartMeshDrawing`.
- `Packages/ExperiencesRound03/MoireObservatory/ExperienceTests/MoireObservatoryStillTests.swift`: the stills (iOS
  only).
- `docs/apps/moire-observatory/stills/ios27/`: five PNGs and `SHA256SUMS`.
- By clarify Q4: `Packages/VisualCore/Sources/VisualCoreScenes/MeshOutline+Star.swift`, its test file, the API baseline,
  the
  VisualCore README and the two forwarding edits.
- Edits: `Packages/ExperiencesRound03/Package.swift` (targets `MoireObservatoryScene` and
  `MoireObservatoryExperience`, their test targets and products); `.github/workflows/ci.yml` only by the rule of clarify
  Q5;
  `README.md` and `docs/automatedtesting.md`.

## Assumptions

- The shared framing by the bounding sphere suits an upright instrument; the model used its first view for all
  distances.
- The dial distances come from the plan model's placed shapes; the scene test repeats them on the Swift layout.
- The shared Lambert drawing is enough to prove geometry; the look is R03-G22-05's.
- Showing how many layers light each point (the field) helps the player and gives away nothing that the gratings do
  not already show.
- R03-G22-03 is recorded before this gate is; its curriculum does not change until then.
- **Traceability:** builds on R03-G22-01 (rules), R03-G22-02 (board rule, witnesses, replay) and R03-G22-03
  (curriculum); its form follows R03-G21-04 and R03-G20-04.
